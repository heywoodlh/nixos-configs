{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.heywoodlh.home.spotify;
  ncspotRedirectPatch = pkgs.writeText "spotify-player-ncspot-redirect.patch" ''
    diff --git a/spotify_player/src/client/mod.rs b/spotify_player/src/client/mod.rs
    index 4ed6cb7..ee65f3f 100644
    --- a/spotify_player/src/client/mod.rs
    +++ b/spotify_player/src/client/mod.rs
    @@ -123,7 +123,7 @@ pub fn new_api_client() -> Result<WebApiClient> {
             )?;
             let client = rspotify::AuthCodePkceSpotify::with_config(
                 rspotify::Credentials { id, secret: None },
    -            build_oauth(configs.app_config.login_redirect_uri.clone()),
    +            build_oauth(auth::NCSPOT_REDIRECT_URI.to_string()),
                 config,
             )
             .with_middleware(middleware);
  '';
in {
  options.heywoodlh.home.spotify = {
    enable = mkOption {
      default = false;
      description = "Enable spotify-player.";
      type = types.bool;
    };
    package = mkOption {
      default = pkgs.spotify-player.overrideAttrs (old: {
        patches = (old.patches or []) ++ [ncspotRedirectPatch];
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
