{ pkgs, ... }:
let
  jdk = pkgs.jdk25_headless;
  maven = pkgs.maven.override { jdk_headless = jdk; };
in
{
  environment.systemPackages = [
    jdk
    maven
    pkgs.jdt-language-server
    pkgs.quarkus
    pkgs.intellij-idea
    pkgs.jetbrains.jdk
    pkgs.datagrip
  ];

  environment.variables = {
    JAVA_HOME = jdk.home;
    # Keep JDK 27 available without putting its binaries on PATH.
    JAVA_27_HOME = pkgs.jdk27_headless.home;
  };
}
