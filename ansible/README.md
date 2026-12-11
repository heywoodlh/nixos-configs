## Nix installation

Desktop

```
nix run git+https://tangled.org/heywoodlh.io/nixos-configs#ansible-workstation
```

Server

```
nix run git+https://tangled.org/heywoodlh.io/nixos-configs#ansible-server
```

## UDM installation

As root

```bash
apt update && apt install -y git pipx
dpkg -r ansible &>/dev/null || true
pipx install ansible
export PATH="/root/.local/bin:$PATH"
/root/.local/bin/ansible-pull -U https://github.com/heywoodlh/nixos-configs ansible/server/standalone.yml
```

## Underlay

Inside an Underlay VM the workstation playbook detects the guest tools and
applies the `underlay` Home Manager profile instead of `heywoodlh`, then
installs Niri with GDM. Networking and the firewall are left to Underlay.

```bash
nix run git+https://tangled.org/heywoodlh.io/nixos-configs#ansible-workstation
```
