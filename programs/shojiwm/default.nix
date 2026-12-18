{
  lib,
  pkgs,
  osConfig,
  symlink,
  dotfiles,
  ...
}:
{
  home.packages = with pkgs; [
    (writeShellScriptBin "shojiwm-output-scale" ''
      # Deno requires --allow-all for access to Linux sysfs.
      exec ${deno}/bin/deno run --no-config --no-lock --allow-all \
        ${./output-scale.ts} "$@"
    '')
    brightnessctl
    cliphist
    wl-clipboard
    imagemagick
    bluez
    (writeShellScriptBin "shojiwm-screenshot" ''
      set -eu
      if [ "''${1:-}" = "--freeze" ]; then
        export SHOJIWM_FREEZE_PID=$$
        exec ${lib.getExe wayfreeze} --after-freeze-cmd "\"$0\""
      fi

      screenshot=$(mktemp)
      cleanup() {
        if [ -n "''${SHOJIWM_FREEZE_PID:-}" ]; then
          kill "$SHOJIWM_FREEZE_PID" 2>/dev/null || true
        fi
        rm -f "$screenshot"
      }
      trap cleanup EXIT

      geometry=$(${lib.getExe slurp}) || exit 0
      ${lib.getExe grim} -g "$geometry" "$screenshot"
      if [ -n "''${SHOJIWM_FREEZE_PID:-}" ]; then
        kill "$SHOJIWM_FREEZE_PID" 2>/dev/null || true
        unset SHOJIWM_FREEZE_PID
      fi
      ${lib.getExe swappy} -f "$screenshot"
    '')
    mpv
    playerctl

    xdg-utils
    pavucontrol
    thunar

    bibata-cursors

    firefox
    brave
    slack
    discord
    vscodium
  ];

  xdg.configFile = {
    "shojiwm/src".source = symlink "${dotfiles}/programs/shojiwm/src";
    "shojiwm/assets".source = symlink "${dotfiles}/programs/shojiwm/assets";
    "shojiwm/package.json".source = ./package.json;
    "shojiwm/tsconfig.json".source = ./tsconfig.json;
    "shojiwm/node_modules/shoji_wm".source =
      "${osConfig.programs.shojiwm.package}/lib/shojiwm/packages/shoji_wm";
  };

  services.batsignal = {
    enable = true;
    extraArgs = [
      "-w"
      "20"
      "-c"
      "10"
      "-d"
      "5"
      "-e"
    ];
  };

  dconf.settings."org/gnome/desktop/wm/preferences" = {
    button-layout = ":minimize,maximize,close";
  };

  gtk = {
    enable = true;
    colorScheme = "dark";
    theme = {
      name = "Adwaita-dark";
      package = pkgs.gnome-themes-extra;
    };
    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme;
    };
    font = {
      name = "Noto Sans";
      size = 11;
    };
  };

  systemd.user.sessionVariables = {
    _JAVA_AWT_WM_NONREPARENTING = "1";
  };
}
