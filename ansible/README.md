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

Underlay runs Arch Linux ARM (`aarch64`) on Apple Silicon. Set the VM up with
the console (no desktop) option in Underlay's first run. Inside the VM the
workstation playbook detects the guest tools and applies the `underlay` Home
Manager profile, installs Niri with GDM, and leaves networking and the firewall
to Underlay. Every Arch package it installs exists in the Arch Linux ARM
repositories, and the keyring step adds `archlinuxarm-keyring` on `aarch64`.

Bootstrap Ansible inside the VM first; Nix is not available until the playbook
installs it:

```bash
sudo pacman -Syu --noconfirm --needed git
git clone https://tangled.org/heywoodlh.io/nixos-configs ~/opt/nixos-configs
sudo bash ~/opt/nixos-configs/ansible/server/files/scripts/install-ansible.sh
cd ~/opt/nixos-configs
sudo ansible-galaxy install -r ansible/requirements.yml
sudo ansible-playbook --connection=local ansible/workstation/workstation.yml
```

Reboot when it finishes. After the first run installs Nix, reapply with:

```bash
nix run ~/opt/nixos-configs#ansible-workstation
```

## Gravity Linux

Gravity Linux is the Fedora remix for Apple Silicon. The workstation playbook
detects Gravity Linux on an Apple Silicon device tree, installs Umbriel from the
Terra repository with GDM and its XDG portal, replaces firewalld with ufw, and
applies the `gravity-macbook` Home Manager profile instead of `heywoodlh`.
Portmaster publishes x86_64 Linux packages only, so the playbook skips it on
`aarch64` with a message instead of failing.

Bootstrap Ansible first; Nix is installed by the playbook. `ansible-switch`
installs Nix itself when `/nix` is missing:

```bash
sudo dnf install -y git
git clone https://tangled.org/heywoodlh.io/nixos-configs ~/opt/nixos-configs
sudo bash ~/opt/nixos-configs/ansible/server/files/scripts/install-ansible.sh
cd ~/opt/nixos-configs
sudo ansible-galaxy install -r ansible/requirements.yml
sudo ansible-playbook --connection=local ansible/workstation/workstation.yml
```

Reboot when it finishes and pick Umbriel at the login screen. After the first
run installs Nix, reapply with:

```bash
nix run ~/opt/nixos-configs#ansible-workstation
```
