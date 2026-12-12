{
  inputs,
  pkgs,
  lib,
  ...
}:
let
  settings = {
    editing_model = "helix";
    theme = "truecolors-dark.json";
    relative_line_numbers = true;
    wrap = false;
    picker.input_position = "top";
    disabled_plugins = [
      "barbecue"
      "indent_guides"
    ];

    cursor = {
      normal = "steady_block";
      insert = "steady_bar";
      visual = "steady_underscore";
      visual_line = "steady_underscore";
      visual_block = "steady_underscore";
    };

    statusline = {
      left = [
        "mode"
        "filename"
        "read_only"
      ];
      # Red orders the right-hand fields from the edge toward the center.
      # Helix's selection count is already part of Red's mode label.
      right = [
        "position"
        "diagnostics"
      ];
      icons = {
        style = "none";
        color = false;
      };
    };
  };

  tomlFormat = pkgs.formats.toml { };
in
{
  environment.systemPackages = [
    inputs.rededitor.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  home-manager.sharedModules = [
    (
      { config, ... }:
      let
        # Reuse Helix's actual theme so palette changes stay in sync.
        helixTheme = config.programs.helix.themes.truecolors-dark;
        palette = helixTheme.palette;
        color = name: palette.${name};
        token =
          scope: helixScope:
          let
            value = helixTheme.${helixScope};
            style = if builtins.isString value then { fg = value; } else value;
          in
          {
            inherit scope;
            settings = {
              foreground = color style.fg;
              fontStyle = lib.concatStringsSep " " (style.modifiers or [ ]);
            };
          };
        theme = {
          name = "Truecolors Dark (Helix)";
          type = "dark";
          colors = {
            "editor.background" = color "base00";
            "editor.foreground" = color "base05";
            "editorLineNumber.background" = color "base00";
            "editorLineNumber.foreground" = color "base09";
            "editorLineNumber.activeForeground" = color "base04";
            "editor.lineHighlightBackground" = color "base01";
            "editor.selectionBackground" = color "base02";
            "editor.selectionForeground" = color "base05";
            "editorCursor.foreground" = color "base05";
            "editorCursor.background" = color "base00";
            "editorBracketMatch.foreground" = color "base05";
            "editorBracketMatch.background" = color "base02";
            "editorWhitespace.foreground" = color "base01";
            "editorInlayHint.foreground" = color "base03";
            "editorInlayHint.background" = color "base00";
            # Identical segment colors make Red's fixed powerline joins disappear.
            "statusBar.foreground" = color "base04";
            "statusBar.background" = color "base01";
            "statusBarItem.prominentForeground" = color "base04";
            "statusBarItem.prominentBackground" = color "base01";
            "editorWidget.foreground" = color "base05";
            "editorWidget.background" = color "base01";
            "list.activeSelectionForeground" = color "base01";
            "list.activeSelectionBackground" = color "base04";
            "editorError.foreground" = color "base08";
            "editorWarning.foreground" = color "base09";
            "editorInfo.foreground" = color "base0D";
            "editorHint.foreground" = color "base03";
            "gitDecoration.addedResourceForeground" = color "base0B";
            "gitDecoration.modifiedResourceForeground" = color "base09";
            "gitDecoration.deletedResourceForeground" = color "base08";
          };
          # Red accepts Tree-sitter scopes as well as VS Code token scopes.
          tokenColors = lib.mapAttrsToList token {
            attribute = "attribute";
            comment = "comment";
            constant = "constant";
            "constant.builtin" = "constant";
            constructor = "constructor";
            escape = "constant.character.escape";
            function = "function";
            keyword = "keyword";
            label = "label";
            namespace = "namespace";
            module = "namespace";
            operator = "operator";
            property = "variable.other.member";
            punctuation = "ui.text";
            string = "string";
            tag = "tag";
            type = "type";
            variable = "variable";
            "variable.builtin" = "variable";
            "variable.parameter" = "variable";
          };
        };
      in
      {
        xdg.configFile."red/config.toml".source = tomlFormat.generate "red-config.toml" settings;
        xdg.configFile."red/themes/truecolors-dark.json".source =
          (pkgs.formats.json { }).generate "red-truecolors-dark.json"
            theme;
      }
    )
  ];
}
