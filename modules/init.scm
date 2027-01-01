(require "helix/keymaps.scm")
(require "xit/xit.scm")
(require "helix-file-watcher/file-watcher.scm")
(require "tree/tree.scm")
(require "mermaid/mermaid.scm")

;; Yank Flash writes its theme on the first yank and expects this directory to exist.
(require (only-in "helix/static.scm" get-init-scm-path))
(create-directory! (string-append (trim-end-matches (get-init-scm-path) "init.scm") "themes/yank_flash"))
(require "yank-flash/yank-flash.scm")

(keymap (global)
  (normal
    (space
      (o ":tree")
      (x ":Git"))))

(mermaid-configure!
  (hash 'provider '("mercat" "--format" "plain" "--width" width)
        'trim-start #t
        'min-width 20
        'max-width 120
        'mode 'inline
        'auto-render #f
        'debounce-ms 400))

(spawn-watcher)
