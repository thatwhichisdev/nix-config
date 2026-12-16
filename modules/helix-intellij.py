"""Bridge IntelliJ's archive locations to file URIs understood by Helix."""

import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import threading
from urllib.parse import unquote, urlsplit
from zipfile import BadZipFile, ZipFile

cache = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache")
sources = cache / "jetbrains-intellij-lsp" / "sources"
originals = {}


def local_source(uri):
    archive, separator, member = uri.partition("!/")
    url = urlsplit(archive.removeprefix("jar:") if archive.startswith("jar:file:") else archive)
    if not separator or url.netloc or not url.path.startswith("/"):
        return uri
    member = unquote(member)
    if not member.endswith((".java", ".kt", ".kts")):
        return uri

    # Never extract archive paths directly. Cache one file per version and entry.
    path = Path(unquote(url.path))
    key = hashlib.sha256(f"{uri}:{path.stat().st_mtime_ns}".encode()).hexdigest()
    target = sources / key / Path(member).name
    if not target.exists():
        with ZipFile(path) as jar:
            if jar.getinfo(member).file_size > 16 * 1024 * 1024:
                return uri
            data = jar.read(member)
        target.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
        with tempfile.NamedTemporaryFile(dir=target.parent, delete=False) as tmp:
            tmp.write(data)
        os.chmod(tmp.name, 0o400)
        os.replace(tmp.name, target)
    originals[target.as_uri()] = uri
    return target.as_uri()


def to_helix(obj):
    for field in ("uri", "targetUri"):
        uri = obj.get(field)
        if isinstance(uri, str) and uri.startswith("jar:"):
            try:
                obj[field] = local_source(uri)
            except (OSError, BadZipFile, KeyError, ValueError, RuntimeError) as error:
                print(f"Cannot open {uri}: {error}", file=sys.stderr)
    return obj


def to_intellij(obj):
    # Follow-up requests from a cached document refer to the original library.
    uri = obj.get("uri")
    if isinstance(uri, str) and uri in originals:
        obj["uri"] = originals[uri]
    return obj


def forward(reader, writer, translate, marker):
    with writer:
        while True:
            headers = {}
            while line := reader.readline():
                if not line.strip():
                    break
                name, value = line.split(b":", 1)
                headers[name.lower()] = value.strip()
            if not line:
                return
            body = reader.read(int(headers[b"content-length"]))
            if marker in body:
                message = json.loads(body, object_hook=translate)
                body = json.dumps(message, separators=(",", ":")).encode()
            writer.write(f"Content-Length: {len(body)}\r\n\r\n".encode())
            writer.write(body)
            writer.flush()


if __name__ == "__main__":
    with subprocess.Popen(sys.argv[1:], stdin=subprocess.PIPE, stdout=subprocess.PIPE) as server:
        threading.Thread(
            target=forward,
            args=(open(0, "rb"), server.stdin, to_intellij, b"jetbrains-intellij-lsp/sources/"),
            daemon=True,
        ).start()
        forward(server.stdout, sys.stdout.buffer, to_helix, b"jar:")
        sys.exit(server.wait())
