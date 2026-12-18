{ lib, pkgs, ... }:
let
  session = "${pkgs.uwsm}/bin/uwsm start -g -1 shojiwm-uwsm.desktop";
in
{
  programs.uwsm = {
    enable = true;
    waylandCompositors = {
      shojiwm = {
        prettyName = "ShojiWM";
        comment = "ShojiWM managed by UWSM";
        binPath = "/run/current-system/sw/bin/shoji_wm";
        extraArgs = [
          "--tty"
          "--log-off"
        ];
      };
    };
  };

  services.greetd = {
    enable = true;
    settings = {
      initial_session = {
        command = session;
        user = "blackade";
      };
      default_session = {
        command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --cmd '${session}'";
        user = "greeter";
      };
    };
  };

  systemd.services.greetd.serviceConfig = {
    Type = lib.mkForce "simple";
    StandardInput = "tty";
    StandardOutput = "tty";
    StandardError = "journal";
    TTYReset = true;
    TTYVHangup = true;
    TTYVTDisallocate = true;
  };
}
