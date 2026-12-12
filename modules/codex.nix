{ inputs, ... }: {
  home-manager.sharedModules = [
    (
      { config, pkgs, ... }:
      let
        homeDir = config.home.homeDirectory;
      in
      {
        programs.codex = {
          enable = true;
          package = inputs.codex.packages.${pkgs.stdenv.hostPlatform.system}.default;
          mutableSettings = true;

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
                url = "https://api.githubcopilot.com/mcp/";
              };

              fff = {
                command = "/run/current-system/sw/bin/fff-mcp";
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

          profiles = {
            meetme = {
              mcp_servers = {
                atlassian = {
                  url = "https://mcp.atlassian.com/v2/mcp";
                };
                dash0 = {
                  url = "https://api.eu-west-1.aws.dash0.com/mcp";
                };
              };
            };

            dev = {
              mcp_servers = {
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
            };
          };
        };
      }
    )
  ];
}
