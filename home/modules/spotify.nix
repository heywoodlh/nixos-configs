{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.heywoodlh.home.spotify;
  # aome510/spotify-player#1122: the bundled ncspot client id only accepts its own redirect URI.
  # Upstream from 0.25, so older releases need the substitution.
  redirectFix = optionalString (versionOlder pkgs.spotify-player.version "0.25") ''
    substituteInPlace spotify_player/src/client/mod.rs \
      --replace-fail 'configs.app_config.login_redirect_uri.clone()' '"http://127.0.0.1:8989/ncspot_login".to_string()'
  '';
in {
  options.heywoodlh.home.spotify = {
    enable = mkOption {
      default = false;
      description = "Enable spotify-player.";
      type = types.bool;
    };
    package = mkOption {
      default =
        if redirectFix == ""
        then pkgs.spotify-player
        else
          pkgs.spotify-player.overrideAttrs (old: {
            postPatch = (old.postPatch or "") + redirectFix;
          });
      defaultText = literalExpression "pkgs.spotify-player with the ncspot redirect URI fix";
      description = "spotify-player package. The default backports the ncspot redirect URI fix (aome510/spotify-player#1122) so the default client ID can authenticate.";
      type = types.package;
    };
  };

  config = mkMerge [
    (mkIf cfg.enable {
      home.packages = [cfg.package];
    })
    (mkIf config.heywoodlh.home.spotify-soloist.enable {
      heywoodlh.home.spotify.enable = mkDefault true;
    })
  ];
}
