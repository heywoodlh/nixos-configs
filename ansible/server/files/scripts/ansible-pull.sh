#!/usr/bin/env bash

# Source nix
[ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ] && . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh

NIX_BIN="$(command -v nix 2>/dev/null || true)"
for candidate in /nix/var/nix/profiles/default/bin/nix /run/current-system/sw/bin/nix /usr/local/bin/nix /usr/bin/nix /home/heywoodlh/.nix-profile/bin/nix
do
  if [ -x "${candidate}" ]
  then
    NIX_BIN="${candidate}"
    break
  fi
done

# Add to path for pipx
export PATH="$HOME/.local/bin:$PATH"

export ansible_dir="/opt/ansible"

if [ -e /usr/bin/ubios-udapi-server ]
then
  export ansible_dir="/data/ansible"
fi

if grep -q "ID=debian" /etc/os-release || grep -q "ID_LIKE=debian" /etc/os-release
then
  apt update && apt install -y git curl
elif grep -q "ID=arch" /etc/os-release || grep -q "ID_LIKE=arch" /etc/os-release
then
  pacman -Sy --noconfirm git curl
elif grep -q "ID=alpine" /etc/os-release
then
  apk update && apk add --no-cache git curl
else
  printf 'Unsupported distribution\n' >&2
  exit 1
fi

if [ -n "${NIX_BIN}" ]
then
  "${NIX_BIN}" run "git+https://tangled.org/heywoodlh.io/nixos-configs/$(git ls-remote https://tangled.org/heywoodlh.io/nixos-configs | head -1 | awk '{print $1}')#ansible-server"
else
  mkdir -p ${ansible_dir}
  [[ -e "${ansible_dir}/install-ansible.sh" ]] || curl -L 'https://tangled.org/heywoodlh.io/nixos-configs/raw/main/ansible/server/files/scripts/install-ansible.sh' -o ${ansible_dir}/install-ansible.sh
  chmod +x ${ansible_dir}/install-ansible.sh
  command -v ansible &>/dev/null || ${ansible_dir}/install-ansible.sh # install ansible in case it's been removed for some reason
  curl --silent -L https://tangled.org/heywoodlh.io/nixos-configs/raw/main/ansible/requirements.yml -o ${ansible_dir}/requirements.yml
  ansible-galaxy install -r ${ansible_dir}/requirements.yml
  # Use system-wide python if it exists
  export EXTRA_ARGS=""
  [[ -e /usr/bin/python3 ]] && export EXTRA_ARGS="-e ansible_python_interpreter=/usr/bin/python3"
  repo="https://tangled.org/heywoodlh.io/nixos-configs"
  [[ -f /usr/bin/ubios-udapi-server ]] && repo="https://github.com/heywoodlh/nixos-configs"
  ansible-pull -U "${repo}" ansible/server/standalone.yml "${EXTRA_ARGS}"
fi
