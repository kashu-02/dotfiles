{
  config,
  inputs,
  pkgs,
  ...
}:

let
  servers = pkgs.unstable.extend inputs.mcp-servers-nix.overlays.default;

  # 上流の mcp-server-{fetch,git} は mcp<2 を要求するが nixpkgs の mcp は 2.x
  relaxMcp =
    drv:
    drv.overridePythonAttrs (old: {
      pythonRelaxDeps = (old.pythonRelaxDeps or [ ]) ++ [ "mcp" ];
      # mcp-servers-nix はモノレポのタグ (例: 2.9.0) を version に使うが、
      # Python サーバーの METADATA は独自の日付版 (例: 2026.12.18) なので
      # pythonMetadataCheckPhase が失敗する。中身は正しいのでチェックを外す。
      dontCheckPythonMetadata = true;
    });

  # mcp-nixos は fastmcp を mcp_1 でビルドするが、この組み合わせは
  # cache.nixos.org に無く、手元でビルドすると以下のテストが落ちる
  # (mcp_1 とのバージョン差異 / サンドボックス内のタイムアウト)。
  # 実行時の機能には関係ないテストだけを個別に無効化する。
  mcp-nixos = pkgs.unstable.mcp-nixos.override {
    python3Packages = pkgs.unstable.python3Packages.overrideScope (
      _final: prev: {
        # 同じ理由で再ビルドされる anthropic も、macOS サンドボックスで
        # 接続拒否の扱いが異なるテストが 1 件落ちる。
        anthropic = prev.anthropic.overridePythonAttrs (old: {
          disabledTests = (old.disabledTests or [ ]) ++ [
            "test_aiohttp_refused_connection_is_not_a_timeout"
          ];
        });
        fastmcp = prev.fastmcp.overridePythonAttrs (old: {
          disabledTests = (old.disabledTests or [ ]) ++ [
            "test_storage_data_structure"
            "test_stateless_proxy"
            "test_component_import_works_in_fresh_interpreter"
          ];
        });
      }
    );
  };

  mcpEval = inputs.mcp-servers-nix.lib.evalModule pkgs.unstable {
    programs = {
      context7.enable = true;

      fetch = {
        enable = true;
        package = relaxMcp servers.mcp-server-fetch;
      };

      filesystem = {
        enable = true;
        args = [ config.home.homeDirectory ];
      };

      git = {
        enable = true;
        package = relaxMcp servers.mcp-server-git;
      };
      nixos = {
        enable = true;
        package = mcp-nixos;
      };
    };
  };
in
{
  programs.mcp = {
    enable = true;
    servers = mcpEval.config.settings.servers;
  };
}
