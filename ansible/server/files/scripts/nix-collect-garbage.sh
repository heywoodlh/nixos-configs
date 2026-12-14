#!/usr/bin/env bash

[ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ] && . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh

NIX_BIN="$(command -v nix || true)"
for candidate in /nix/var/nix/profiles/default/bin/nix /run/current-system/sw/bin/nix /usr/local/bin/nix /usr/bin/nix /home/heywoodlh/.nix-profile/bin/nix
do
  if [ -x "${candidate}" ]
  then
    NIX_BIN="${candidate}"
    break
  fi
done

[ -n "${NIX_BIN}" ] || exit 1
"$(dirname "${NIX_BIN}")/nix-collect-garbage" --delete-old --delete-older-than 7d
