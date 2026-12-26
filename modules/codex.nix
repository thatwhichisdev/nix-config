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
        hooksFile = "${homeDir}/.codex/hooks.json";
        contextMode = "${pkgs.context-mode}/lib/context-mode";
        # nixpkgs wraps the MCP server only. Run the plugin hooks with Bun's built-in SQLite.
        contextHook = event: {
          hooks = [
            {
              type = "command";
              command = "${lib.getExe pkgs.bun} ${contextMode}/hooks/codex/${event}.mjs";
            }
          ];
        };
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
        home.packages = with pkgs; [
          context-mode
          tokscale
          rtk
        ];

        # The writable root must exist before Codex starts its first sandbox.
        xdg.dataFile."rtk/.keep".text = "";

        sops.secrets = lib.genAttrs (map (name: "github/${name}") (builtins.attrValues accounts)) (_: {
          mode = "0400";
        });

        programs.codex = {
          enable = true;
          package = inputs.codex.packages.${pkgs.stdenv.hostPlatform.system}.default;
          mutableSettings = true;

          # SessionStart supplies Context Mode's routing instructions.
          context = ''
            Use Context Mode for large outputs and repeated searches. Keep shell commands
            unprefixed so RTK can condense supported commands automatically. If output is
            incomplete or inconsistent, use rtk bypass <command> to inspect the original.

            For any file search or grep in the current git-indexed directory, use fff tools.
            Include the known directory or module in the first search. Use definitions_only
            for declarations. Read more source only when the returned lines need context.
          '';

          skills = "${contextMode}/skills";

          hooks = {
            SessionStart = [ (contextHook "sessionstart") ];
            UserPromptSubmit = [ (contextHook "userpromptsubmit") ];
            PreToolUse = [
              (
                (contextHook "pretooluse")
                // {
                  matcher = "local_shell|shell|shell_command|exec_command|Bash|Shell|apply_patch|Edit|Write|grep_files|ctx_execute|ctx_execute_file|ctx_batch_execute|ctx_fetch_and_index|ctx_search|ctx_index|mcp__";
                }
              )
              {
                matcher = "Bash";
                hooks = [
                  {
                    type = "command";
                    command = "${lib.getExe pkgs.rtk} hook codex";
                  }
                ];
              }
            ];
            PostToolUse = [ (contextHook "posttooluse") ];
            PreCompact = [ (contextHook "precompact") ];
            Stop = [ (contextHook "stop") ];
          };

          profiles = lib.mapAttrs (_: account: {
            mcp_servers.github = {
              enabled = true;
              url = githubUrl;
              http_headers_helper = "${githubHeaders account}";
            };
          }) accounts;

          settings = {
            model = "gpt-6.2-sol";
            model_reasoning_effort = "medium";
            approvals_reviewer = "auto_review";

            # Pin reviewed hooks/list hashes in the shared config for all profiles.
            # Keys end in event:matcher index:handler index. Recheck after package updates.
            hooks.state = {
              "${hooksFile}:session_start:0:0".trusted_hash =
                "sha256:e6923af02635cf39cfd4ee0f7f325599034287d862e03b353731142ab4428964";
              "${hooksFile}:user_prompt_submit:0:0".trusted_hash =
                "sha256:96ecaf635b06a2cfcacc2e5cc6cdbc4f75b644e7cf5fd00f047a9e148d5b1125";
              "${hooksFile}:pre_tool_use:0:0".trusted_hash =
                "sha256:37621dfe56fe73ad2775fdcdceba0f99a829023237a5a7772b0dba95b0919143";
              "${hooksFile}:pre_tool_use:1:0".trusted_hash =
                "sha256:0d8f44221935e3d89be808a5dcbd9afdf0df34f7715361e461fbaa729d26e7d8";
              "${hooksFile}:post_tool_use:0:0".trusted_hash =
                "sha256:67a0b7604713fc7e26b8e9e84b5b1d40088c87ea55a62997305c8df4e00f182f";
              "${hooksFile}:pre_compact:0:0".trusted_hash =
                "sha256:43d895ae141c53282005adde4ba42b79bebe81c2ab54eb5b73b35b4b3b5d1451";
              "${hooksFile}:stop:0:0".trusted_hash =
                "sha256:5c827db7b58b0e51ff8590a92bb1e80fdb8f6852056739e65685f5361dbed02c";
            };

            sandbox_mode = "workspace-write";
            sandbox_workspace_write.writable_roots = [
              "${homeDir}/.codex"
              "${config.xdg.dataHome}/rtk" # SQLite history for rtk gain
            ];

            projects = {
              "${homeDir}/development" = {
                trust_level = "trusted";
              };

              "${homeDir}/.config/nix-config" = {
                trust_level = "trusted";
              };
            };

            mcp_servers = {
              context-mode = {
                command = lib.getExe pkgs.context-mode;
                env.CONTEXT_MODE_PLATFORM = "codex";
              };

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
              hooks = true;
              memories = true;
              memory_tool = true;
            };
          };
        };
      }
    )
  ];
}
