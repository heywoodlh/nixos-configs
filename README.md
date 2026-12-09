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

#### Local desktop VM:

Run a desktop NixOS VM (the same workstation configuration as the physical hosts) straight from the flake on Apple Silicon macOS, x86_64 Linux, or aarch64 Linux:

```
nix run .#nixos
```

The guest closure and disk image are built on first run and cached in the store; the disk lives in `$XDG_DATA_HOME/nixos-vm` (`~/.local/share/nixos-vm`) and can be reset with:

```
nix run .#nixos -- --reset
```

QEMU arguments are passed through after the flags (`nix run .#nixos -- -display sdl`), and `QEMU_OPTS`, `QEMU_KERNEL_PARAMS`, `NIXOS_VM_STATE_DIR`, and `NIXOS_VM_DISK` are honored. Desktop home-manager profiles also get a `nixos-desktop` command that runs the same VM from the flake they were built from; when the VM is not in the store yet it starts the build in the background and shows a notification with its PID.

The VM uses HVF on macOS and KVM on Linux, auto-logs in as `heywoodlh` with passwordless `sudo`, runs Niri on a 1920x1080 virtio display with audio, and forwards SSH to `127.0.0.1:2222`:

```
ssh -p 2222 heywoodlh@127.0.0.1
```

The guest is `aarch64-linux`, so macOS cannot build it. CI builds both guest architectures and pushes them to the Attic cache, so `nix run .#nixos` normally only downloads the system and starts the VM. `heywoodlh.darwin.nixos-vm.linuxBuilder` is enabled by default, so an uncached revision is built on nix-darwin's local `nix.linux-builder` VM — that is the only case where a second VM is needed. The builder defaults to 2 vCPU / 6 GiB (`linuxBuilderCores`, `linuxBuilderMemory`); nix-darwin's own 1 vCPU / 3 GiB default is too small and gets builds killed by the OOM killer. It builds one derivation at a time (`max-jobs` and `cores` are pinned to 1), runs zram for compressed swap, and takes an optional swap file via `linuxBuilderSwap`. The builder image enables `auto-allocate-uids`, which normally leaves `nixbld` empty, so it also creates eight build users for the derivations that fall back to them — without those, such a build dies with `the build users group 'nixbld' has no members`. Changing any of these rebuilds the builder image, so let it boot once first.

The guest mounts its store from an erofs image that is generated at startup, which keeps the guest closure identical on every host platform (so the cache applies) at the cost of roughly a minute of preparation per boot.

On macOS the QEMU window only receives keys macOS does not reserve (`Cmd+Tab`, `Cmd+Space`, `Cmd+Q` and friends go to the host). `--full-grab` (on by default in the `NixOS VM` app) installs a global event tap so every key reaches the guest once the mouse is grabbed (`Ctrl+Alt+G` or clicking into the window); it needs Accessibility permission for the QEMU binary in System Settings → Privacy & Security → Accessibility. Without that permission QEMU warns and falls back to normal input.

It defaults to 4 GiB of RAM, 4 vCPUs, and a 40 GiB sparse disk image. Change that per run with flags or environment variables:

```
nix run .#nixos -- --memory 8192 --cores 8
nix run .#nixos -- --reset --disk-size 100 # disk size only applies to a new image
NIXOS_VM_MEMORY=2048 NIXOS_VM_CORES=2 nixos-desktop
```

The flags map to `NIXOS_VM_MEMORY` (MiB), `NIXOS_VM_CORES`, and `NIXOS_VM_DISK_SIZE` (GiB); the packaged defaults live in [vm-desktop.nix](./nixos/machine-types/vm-desktop.nix).

On nix-darwin hosts, `heywoodlh.darwin.nixos-vm` installs a `NixOS VM` app (copied into `~/Applications/Home Manager Apps`) that boots the VM with its own `memory`, `cores`, and `diskSize` settings.

#### VMWare VMs:

Then run the install on the virtual machine:

```
sudo nixos-rebuild switch --flake "git+https://tangled.org/heywoodlh.io/nixos-configs#nixos-vmware" --impure
```

Make the following settings changes to the VM in VMWare Fusion:

Display:
  - [x] Accelerate 3D Graphics
    - Shared graphics memory => maximum
  - [x] Use full resolution for Retina display

Keyboard and Mouse:
  - Disable all host keybindings

> Note to self: the below is required or else the VM will fail to start

Sharing:
  - [x] Enable Shared Folders
    - Add MacOS `$HOME`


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
