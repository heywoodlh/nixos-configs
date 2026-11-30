{
  pkgs,
  helix-src,
  ...
}: let
  myConfig = pkgs.writeText "config.toml" ''
    theme = "base16_transparent"

    [editor.cursor-shape]
    insert = "bar"
    normal = "block"

    [editor.whitespace.render]
    space = "trailing"
    tab = "trailing"
    nbsp = "trailing"
    nnbsp = "trailing"

    [editor.whitespace.characters]
    space = '·'
    tab = '┆'

    [editor.lsp]
    display-inlay-hints = true

    [editor]
    auto-pairs = false
  '';

  # grammars.nix fetches grammars with a hashless fetchTree, so evaluation hits
  # the network; a Codeberg outage then breaks every eval. Pin them by hash.
  codebergGrammar = args:
    pkgs.fetchgit (
      {
        name = "source";
      }
      // args
    );

  helixPkg = helix-src.packages.${pkgs.stdenv.hostPlatform.system}.helix.override {
    grammarOverlays = [
      # helix-src's grammars still use deprecated stdenv.isLinux; re-set fixupPhase without it
      (_final: prev:
        pkgs.lib.mapAttrs
        (_: drv:
          if pkgs.lib.isDerivation drv
          then drv.overrideAttrs (_: {
            fixupPhase = pkgs.lib.optionalString pkgs.stdenv.hostPlatform.isLinux ''
              runHook preFixup
              $STRIP $out/$SHARED_LIB
              runHook postFixup
            '';
          })
          else drv)
        prev)
      (_final: prev: {
        perl = prev.perl.overrideAttrs (old: {
          FLAGS = old.FLAGS ++ ["-std=gnu17"];
        });
        cylc = prev.cylc.overrideAttrs {
          src = pkgs.fetchFromGitHub {
            owner = "heywoodlh-bot";
            repo = "tree-sitter-cylc";
            rev = "53d051db1d527debe905f5ad1a7c05d2fb393bd6";
            hash = "sha256-Mllpfigv2i0sG1nQ55/ooR1q4HS3bJPIgjN9XyZC3Ec=";
          };
        };
        go-format-string = prev.go-format-string.overrideAttrs {
          src = codebergGrammar {
            url = "https://codeberg.org/kpbaks/tree-sitter-go-format-string";
            rev = "06587ea641155db638f46a32c959d68796cd36bb";
            hash = "sha256-Em9uodgqj1TXyZieLuwrYouth5r4UvZoBFSSbzAqJE0=";
          };
        };
        lua-format-string = prev.lua-format-string.overrideAttrs {
          src = codebergGrammar {
            url = "https://codeberg.org/kpbaks/tree-sitter-lua-format-string";
            rev = "b667c8cab109df307e1b4d56b0b43f5c4a353533";
            hash = "sha256-fP1c2F/nn4BsmO1u0JAGbECQfv0J9TCZWqiwu6W+JvM=";
          };
        };
        prolog = prev.prolog.overrideAttrs {
          src = codebergGrammar {
            url = "https://codeberg.org/foxy/tree-sitter-prolog";
            rev = "d8d415f6a1cf80ca138524bcc395810b176d40fa";
            hash = "sha256-SEqqmkfV/wsr1ObcBN5My29RY9TWfxnQlsnEEIZyR18=";
          };
        };
        mail = prev.mail.overrideAttrs {
          src = codebergGrammar {
            url = "https://codeberg.org/ficd/tree-sitter-mail";
            rev = "8e60f38efbae1cc5f22833ae13c5500dd0f3b12f";
            hash = "sha256-qdqswVQeThHDQahUr1HNF/TIP+1X0eMWch1SfBvXQA0=";
          };
        };
        shellcheckrc = prev.shellcheckrc.overrideAttrs {
          src = codebergGrammar {
            url = "https://codeberg.org/kpbaks/tree-sitter-shellcheckrc";
            rev = "ad3da4e8f7fd72dcc5e93a6b89822c59a7cd10ff";
            hash = "sha256-ag8xIRd66owaOMjH05eqZtRRYhViWP/OkLX3cWP1BJU=";
          };
        };
        gnuplot = prev.gnuplot.overrideAttrs {
          src = codebergGrammar {
            url = "https://codeberg.org/maribu/tree-sitter-gnuplot";
            rev = "21a3a3929facb964b3592daeb69119294ff84cf2";
            hash = "sha256-2Z0CDtLOZ7LWffFboxO+tE0VWEkzNNodFMXr5PHQkoo=";
          };
        };
      })
    ];
  };

  helixConf = pkgs.stdenv.mkDerivation {
    name = "config.toml";
    builder = pkgs.bash;
    args = ["-c" "${pkgs.coreutils}/bin/cp ${myConfig} $out"];
  };
in {
  helix-config = helixConf;
  helix-wrapper = pkgs.writeShellScriptBin "hx" ''
    PATH="${pkgs.nix}/bin:${pkgs.nil}/bin:$PATH"
    mkdir -p ~/.config/helix/themes
    cp -f ${./themes/heywoodlh.toml} ~/.config/helix/themes
    ${helixPkg}/bin/hx -c ${helixConf} $@
  '';
  helix = helixPkg;
}
