{
  fetchurl,
  lib,
  stdenv,
  ...
}: let
  buildFirefoxXpiAddon = lib.makeOverridable ({
    pname,
    version,
    addonId,
    url,
    hash,
    meta,
  }:
    stdenv.mkDerivation {
      name = "${pname}-${version}";

      inherit meta;

      src = fetchurl {inherit url hash;};

      preferLocalBuild = true;
      allowSubstitutes = true;

      passthru = {inherit addonId;};

      buildCommand = ''
        dst="$out/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}"
        mkdir -p "$dst"
        install -v -m644 "$src" "$dst/${addonId}.xpi"
      '';
    });

  packages = {
    inherit buildFirefoxXpiAddon;

    heywoodlh-container = let
      version = "1.6.4";
    in
      buildFirefoxXpiAddon {
        pname = "heywoodlh-container";
        inherit version;
        addonId = "@heywoodlh-container";
        url = "https://github.com/heywoodlh/firefox-container/releases/download/${version}/heywoodlh_container-${version}.zip";
        hash = "sha256-xeg1T6OstWNKoL3GpllwpUogk7Pl2spz+OPlYIoLB5k=";
        meta = with lib; {
          homepage = "https://github.com/heywoodlh/firefox-container";
          description = "Isolate multiple services in one extension with Firefox Containers.";
          license = licenses.mpl20;
          platforms = platforms.all;
        };
      };
  };
in
  packages
