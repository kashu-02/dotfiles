{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.orca;
  package = pkgs.llm-agents.orca;
in
{
  imports = [
    ./ssh.nix
    ./gpg.nix
    ./llm/t3code.nix
  ];

  options.services.orca = {
    enable = lib.mkEnableOption "the Orca remote server";
    port = lib.mkOption {
      type = lib.types.port;
      default = 6768;
      description = "Loopback port for the Orca server.";
    };
    dataDirectory = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Separate Orca data directory for the server, if set.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ package ];

    systemd.user.services.orca = {
      Unit.Description = "Orca remote server";
      Service = {
        Environment = [
          "PATH=${config.home.profileDirectory}/bin:/run/current-system/sw/bin"
        ]
        ++ lib.optional (cfg.dataDirectory != null) "ORCA_USER_DATA_PATH=${cfg.dataDirectory}";
        ExecStart = "${package}/bin/orca serve --supervise --no-pairing --bind 127.0.0.1 --port ${toString cfg.port} --pairing-address 127.0.0.1";
        Restart = "on-failure";
        RestartSec = "10s";
      };
      Install.WantedBy = [ "default.target" ];
    };
  };
}
