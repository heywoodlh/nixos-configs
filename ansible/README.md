## Nix installation

Desktop

```
nix run git+https://tangled.org/heywoodlh.io/nixos-configs#ansible-workstation
```

Server

```
nix run git+https://tangled.org/heywoodlh.io/nixos-configs#ansible-server
```

## New non-NixOS machine

On a fresh install of any supported distribution, Ansible has to exist before
the playbooks can install Nix. Create the user, then bootstrap Ansible from a
checkout:

```bash
git clone https://tangled.org/heywoodlh.io/nixos-configs ~/opt/nixos-configs
sudo bash ~/opt/nixos-configs/ansible/server/files/scripts/install-ansible.sh
cd ~/opt/nixos-configs
sudo ansible-galaxy install -r ansible/requirements.yml
sudo ansible-playbook --connection=local ansible/workstation/workstation.yml
```

The workstation playbook installs Nix, installs the packages and desktop
sessions the distribution needs, and applies the Home Manager profile for the
detected platform. Reboot when it finishes, then reapply with the checkout:

```bash
nix run ~/opt/nixos-configs#ansible-workstation
```

`ansible-switch` wraps the same run and installs Nix first when `/nix` is
missing, so it also works as the bootstrap command on a fresh machine.

## UDM installation

As root

```bash
apt update && apt install -y git pipx
dpkg -r ansible &>/dev/null || true
pipx install ansible
export PATH="/root/.local/bin:$PATH"
/root/.local/bin/ansible-pull -U https://github.com/heywoodlh/nixos-configs ansible/server/standalone.yml
```
