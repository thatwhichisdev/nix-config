{ pkgs, ... }:
let
  jdk = pkgs.jdk27_headless;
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
    JAVA_27_HOME = jdk.home;
    JAVA_25_HOME = pkgs.jdk25_headless.home;
  };
}
