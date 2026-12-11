[![built with nix](https://builtwithnix.org/badge.svg)](https://builtwithnix.org)

[![Nix configuration builds](https://github.com/heywoodlh/nixos-configs/actions/workflows/nix-builds.yml/badge.svg)](https://github.com/heywoodlh/nixos-configs/actions/workflows/nix-builds.yml)

## NixOS Configs

This repo stores my NixOS and Nix on Darwin setup. Primary development happens at https://tangled.org/heywoodlh.io/nixos-configs.

NixOS configs are here: [./nixos](./nixos)

Nix-Darwin configs: [./darwin](./darwin)

Home-Manager configs: [./home](./home)

Shared packages: [./pkgs](./pkgs)

Run bundled tools directly, e.g.:

```
nix run .#tmux
nix run .#helix
nix run .#fish
```

## Using custom modules

> Note: I don't plan to support external usage of my modules, but instead have it publicly available for reference.

My custom modules expose a `heywoodlh` configuration parameter. Here's an incomplete example snippet for using my modules in a flake:

```
{
  description = "heywoodlh nix config";
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    darwin.url = "github:LnL7/nix-darwin/master";
    heywoodlh-configs.url = "git+https://tangled.org/heywoodlh.io/nixos-configs";
  };

  outputs = inputs@{ self, nixpkgs, darwin, heywoodlh-configs, ... }: {

    darwinConfigurations = {
      "my-macbook" = darwin.lib.darwinSystem {
        system = "aarch64-darwin";
        specialArgs = inputs;
        modules = [
          heywoodlh-configs.darwinModules.heywoodlh.darwin
          {
            networking.hostName = "my-macbook";

            heywoodlh.darwin.sketchybar.enable = true;
            heywoodlh.darwin.yabai.enable = true;
            system.stateVersion = 4;
          }
        ];
      };
    };
  };
}
```

Documentation for module options can be viewed here: [options.md](./docs/options.md)

## How to Use

Check out the outputs for this flake with this command:

```
nix flake show "git+https://tangled.org/heywoodlh.io/nixos-configs"
```

For some reason, the `darwinConfigurations` outputs aren't shown properly, so you'll have to manually check out `./flake.nix` to figure out what MacOS outputs are available.

### NixOS:

An installer ISO with SSH, Tailscale, Attic, etc. is available. Build it like so (on Linux):

```
nix build .#iso
```

After booting, enable Tailscale:

```
sudo tailscale up --qr --hostname="nixos-installer" --advertise-tags="tag:adminworkstation,tag:sshd"
```

Remember to `sudo tailscale logout` before exiting (or manually remove the host from the Tailscale UI).

That will allow SSH, Attic, and other Tailnet services to be available during the install.

To install a NixOS configuration, let's assume the `nixos-desktop-intel` output, go through the NixOS graphical installer and then run the following commands:

```
# Initial config to setup Attic cache, enable Tailscale and enable unconfigured Neovim
sudo nixos-rebuild switch --accept-flake-config --impure --flake "git+https://tangled.org/heywoodlh.io/nixos-configs#nixos-init"

# Tailscale for Attic cache
sudo tailscale up --qr --advertise-tags="tag:adminworkstation"
```

Then deploy the desired configuration:

```
sudo nixos-rebuild switch --accept-flake-config --flake "git+https://tangled.org/heywoodlh.io/nixos-configs#nixos-desktop-intel"
```

<details>

#### Underlay:

Underlay installs Arch Linux ARM on Apple Silicon. During its first-run setup,
choose `heywoodlh` as the user and the console (no desktop) option. After it
boots, log in and bootstrap the playbooks:

```bash
sudo pacman -Syu --noconfirm --needed git
git clone https://tangled.org/heywoodlh.io/nixos-configs ~/opt/nixos-configs
sudo bash ~/opt/nixos-configs/ansible/server/files/scripts/install-ansible.sh
cd ~/opt/nixos-configs
sudo ansible-galaxy install -r ansible/requirements.yml
sudo ansible-playbook --connection=local ansible/workstation/workstation.yml
```

The playbook detects the Underlay guest tools, applies the `underlay`
Home Manager profile, and installs Niri with GDM itself. It leaves networking
and the firewall to Underlay. Reboot when it completes.

After the first run installs Nix, update with:

```bash
nix run ~/opt/nixos-configs#ansible-workstation
```


#### UTM VMs:

Use the following settings when setting up the VM:

Virtualize > Use Apple Virtualization > Enable Rosetta (x86_64 Emulation)

> On older UTM installations, use the `copy-to-ram` install option, then run through the graphical installer.

After the install, run the following command:

```
sudo nixos-rebuild switch --flake "git+https://tangled.org/heywoodlh.io/nixos-configs#nixos-utm" --impure
```

</details>

### MacOS:

First, install Nix normally (not Determinate Nix):

```
sh <(curl --proto '=https' --tlsv1.2 -L https://nixos.org/nix/install)
```

To install a MacOS configuration, let's assume the `m4-macbook-air` output, do the following:

```
sudo rm -rf /etc/ssh/ssh_config # conflicts with a file in nix-darwin
sudo nix run "github:LNL7/nix-darwin#packages.aarch64-darwin.darwin-rebuild" -- switch --flake "git+https://tangled.org/heywoodlh.io/nixos-configs#m4-macbook-air" --impure
```

### Other Linux distributions:

Run the following command to use the Home Manager implementation on any Linux distribution with `nix` installed:

```
nix --extra-experimental-features 'nix-command flakes' run "git+https://tangled.org/heywoodlh.io/nixos-configs#homeConfigurations.heywoodlh.activationPackage" --impure
```

For headless Linux machines:

```
nix --extra-experimental-features 'nix-command flakes' run "git+https://tangled.org/heywoodlh.io/nixos-configs#homeConfigurations.heywoodlh-server.activationPackage" --impure
```
