{ inputs, ... }: {
  home-manager.sharedModules = [
    (
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        homeDir = config.home.homeDirectory;
        accounts = {
          personal = "thatwhichisdev";
          eager = "eagerware-dev";
        };
        githubUrl = "https://api.githubcopilot.com/mcp/";

        githubHeaders =
          account:
          pkgs.writeShellScript "codex-github-${account}" ''
            exec ${pkgs.jq}/bin/jq -eRs '
              rtrimstr("\n") |
              if . == "UNCONFIGURED" or . == "" then error("Set github/${account} in secrets/viva.yaml")
              else {Authorization: ("Bearer " + .)} end
            ' < "${config.sops.secrets."github/${account}".path}"
          '';
      in
      {
        sops.secrets = lib.genAttrs (map (name: "github/${name}") (builtins.attrValues accounts)) (_: {
          mode = "0400";
        });

        programs.codex = {
          enable = true;
          package = inputs.codex.packages.${pkgs.stdenv.hostPlatform.system}.default;
          mutableSettings = true;

          profiles = lib.mapAttrs (_: account: {
            mcp_servers.github = {
              enabled = true;
              url = githubUrl;
              http_headers_helper = "${githubHeaders account}";
            };
          }) accounts;

          settings = {
            model = "gpt-6.3-astra";
            model_reasoning_effort = "medium";
            approvals_reviewer = "auto_review";

            sandbox_mode = "workspace-write";
            # Allow config edits and atomic saves alongside the mutable config.
            sandbox_workspace_write.writable_roots = [ "${homeDir}/.codex" ];

            projects = {
              "${homeDir}/development" = {
                trust_level = "trusted";
              };

              "${homeDir}/.config/nix-config" = {
                trust_level = "trusted";
              };
            };

            mcp_servers = {
              github = {
                enabled = false;
                url = githubUrl;
              };

              fff = {
                command = "/run/current-system/sw/bin/fff-mcp";
              };

              konnect = {
                command = "/run/current-system/sw/bin/konnect";

                args = [
                  "--config"
                  "${homeDir}/.config/konnect/konnect.toml"
                  "--client"
                  "codex"
                ];

                default_tools_approval_mode = "approve";
              };
            };

            tui = {
              screen_reader_detection_done = true;
              theme = "ansi";
            };

            notice.hide_rate_limit_model_nudge = true;

            features = {
              memories = true;
              memory_tool = true;
            };
          };
        };
      }
    )
  ];
}
