## heywoodlh\.apple-silicon\.enable



Enable heywoodlh apple-silicon configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/asahi\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/asahi.nix)



## heywoodlh\.apple-silicon\.cachefile

Asahi Linux cache file name in ` /boot `\.



*Type:*
unspecified value



*Default:*

```nix
""
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/asahi\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/asahi.nix)



## heywoodlh\.apple-silicon\.firmwarefile



Asahi Linux peripheral firmware file name in ` /boot `\.



*Type:*
unspecified value



*Default:*

```nix
"firmware.cpio"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/asahi\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/asahi.nix)



## heywoodlh\.apple-silicon\.hash



Hashes for firmware files\.



*Type:*
submodule



*Default:*

```nix
{ }
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/asahi\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/asahi.nix)



## heywoodlh\.apple-silicon\.hash\.cache



Hash for kernel cache\.
Retrieve with ` nix hash convert --hash-algo sha256 $(nix-prefetch-url /boot/asahi/<cachefile>) `\.



*Type:*
string



*Default:*

```nix
""
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/asahi\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/asahi.nix)



## heywoodlh\.apple-silicon\.hash\.firmware



Hash for firmware file\.
Retrieve with ` nix hash convert --hash-algo sha256 $(nix-prefetch-url /boot/vendorfw/firmware.cpio) `\.



*Type:*
string



*Default:*

```nix
""
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/asahi\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/asahi.nix)



## heywoodlh\.apple-silicon\.steam



Enable Asahi Steam configuration\.



*Type:*
submodule

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/asahi\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/asahi.nix)



## heywoodlh\.apple-silicon\.steam\.enable



Enable Steam for Asahi\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/asahi\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/asahi.nix)



## heywoodlh\.apple-silicon\.steam\.memory



Memory allowed for Steam\. Set to 6144 for 8GB machines\.



*Type:*
signed integer



*Default:*

```nix
0
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/asahi\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/asahi.nix)



## heywoodlh\.apple-silicon\.steam\.user



User for Steam configuration\.



*Type:*
string



*Default:*

```nix
"heywoodlh"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/asahi\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/asahi.nix)



## heywoodlh\.backup\.enable



Enable heywoodlh backup client configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/backups\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/backups.nix)



## heywoodlh\.backup\.publicKeys



List of public keys to use for backups\.



*Type:*
list of (optionally newline-terminated) single-line string



*Default:*

```nix
[
  "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJszbIpuxux7oAANlLC+RphqlEW4Ak1128QMvkI06TiY root@homelab"
]
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/backups\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/backups.nix)



## heywoodlh\.backup\.server



Enable heywoodlh backup server (duplicati) configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/backups\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/backups.nix)



## heywoodlh\.backup\.username



Username for backups over SSH\.



*Type:*
string



*Default:*

```nix
"backups"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/backups\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/backups.nix)



## heywoodlh\.cloudflared



Enable heywoodlh cloudflared configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/cloudflared\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/cloudflared.nix)



## heywoodlh\.console



Enable heywoodlh console configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/console\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/console.nix)



## heywoodlh\.cosmic



Enable heywoodlh cosmic desktop configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/cosmic\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/cosmic.nix)



## heywoodlh\.darwin\.choose-launcher\.enable



Enable heywoodlh choose-launcher configuration (offline-only Spotlight replacement)\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/choose-launcher\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/choose-launcher.nix)



## heywoodlh\.darwin\.choose-launcher\.skhd



Integrate choose-launcher with SKHD\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/choose-launcher\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/choose-launcher.nix)



## heywoodlh\.darwin\.choose-launcher\.user



Which user to enable choose-launcher for\.



*Type:*
string



*Default:*

```nix
"heywoodlh"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/choose-launcher\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/choose-launcher.nix)



## heywoodlh\.darwin\.linux-builder\.enable



Enable the nix-darwin Linux builder VM\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/linux-builder\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/linux-builder.nix)



## heywoodlh\.darwin\.linux-builder\.cores



vCPUs for the builder VM and the number of concurrent jobs it accepts\.



*Type:*
positive integer, meaning >0



*Default:*

```nix
2
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/linux-builder\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/linux-builder.nix)



## heywoodlh\.darwin\.linux-builder\.diskSize



Disk size in MiB for the builder VM\. Changing it recreates the image\.



*Type:*
positive integer, meaning >0



*Default:*

```nix
40960
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/linux-builder\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/linux-builder.nix)



## heywoodlh\.darwin\.linux-builder\.ephemeral



Wipe the builder’s filesystem on every restart instead of keeping its store\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/linux-builder\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/linux-builder.nix)



## heywoodlh\.darwin\.linux-builder\.memory



RAM in MiB for the builder VM\. The nix-darwin default of 3072 is too small for many Linux closures\.



*Type:*
positive integer, meaning >0



*Default:*

```nix
6144
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/linux-builder\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/linux-builder.nix)



## heywoodlh\.darwin\.raycast\.enable



Enable heywoodlh Raycast configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/raycast\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/raycast.nix)



## heywoodlh\.darwin\.raycast\.user



Which user to change Cmd+Space shortcut for Spotlight to Ctrl+Shift+Space\.
If unset, does not change shortcut\.
Reboot required for Spotlight shortcut to apply\. Sometimes doesn’t work, change manually if needed\.



*Type:*
string



*Default:*

```nix
"heywoodlh"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/raycast\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/raycast.nix)



## heywoodlh\.darwin\.sketchybar\.enable



Enable heywoodlh nord-themed sketchybar\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/sketchybar\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/sketchybar.nix)



## heywoodlh\.darwin\.stage-manager\.enable



Enable heywoodlh Stage Manager config\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/stage-manager\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/stage-manager.nix)



## heywoodlh\.darwin\.yabai\.enable



Enable heywoodlh Yabai and SKHD for keyboard shortcuts and window tiling\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/yabai\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/yabai.nix)



## heywoodlh\.darwin\.yabai\.extraSkhdConfig



Extra SKHD conf to append to heywoodlh\.darwin\.yabai\.



*Type:*
string



*Default:*

```nix
""
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/yabai\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/yabai.nix)



## heywoodlh\.darwin\.yabai\.extraYabaiConfig



Extra Yabai conf to append to heywoodlh\.darwin\.yabai\.



*Type:*
string



*Default:*

```nix
""
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/yabai\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/yabai.nix)



## heywoodlh\.defaults\.enable



Enable heywoodlh defaults\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/defaults\.nix](/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/defaults.nix)



## heywoodlh\.defaults\.audio



Enable heywoodlh audio configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/defaults\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/defaults.nix)



## heywoodlh\.defaults\.bluetooth



Enable heywoodlh bluetooth configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/defaults\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/defaults.nix)



## heywoodlh\.defaults\.dock



Enable heywoodlh defaults for the dock\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/defaults\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/defaults.nix)



## heywoodlh\.defaults\.finder



Enable heywoodlh defaults for Finder\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/defaults\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/defaults.nix)



## heywoodlh\.defaults\.hostname



Hostname for system\.



*Type:*
string



*Default:*

```nix
"nixos"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/defaults\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/defaults.nix)



## heywoodlh\.defaults\.interface



Enable heywoodlh defaults for UI\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/defaults\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/defaults.nix)



## heywoodlh\.defaults\.keyboard



Enable heywoodlh defaults for the keyboard\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/defaults\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/defaults.nix)



## heywoodlh\.defaults\.keyring



Enable heywoodlh keyring configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/defaults\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/defaults.nix)



## heywoodlh\.defaults\.networkmanager



Enable heywoodlh network manager\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/defaults\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/defaults.nix)



## heywoodlh\.defaults\.quietBoot



Suppress boot output\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/defaults\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/defaults.nix)



## heywoodlh\.defaults\.security



Enable heywoodlh defaults for security\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/defaults\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/defaults.nix)



## heywoodlh\.defaults\.syncthing



Enable heywoodlh syncthing configuration\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/defaults\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/defaults.nix)



## heywoodlh\.defaults\.tailscale



Enable heywoodlh tailscale configuration\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/defaults\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/defaults.nix)



## heywoodlh\.defaults\.timezone



Set system timezone\.



*Type:*
string



*Default:*

```nix
"America/Denver"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/defaults\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/defaults.nix)



## heywoodlh\.defaults\.trackpad



Enable heywoodlh defaults for trackpad\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/defaults\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/darwin/modules/defaults.nix)



## heywoodlh\.defaults\.user



User for heywoodlh configuration\.



*Type:*
submodule

*Declared by:*
 - [/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/defaults\.nix](/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/defaults.nix)



## heywoodlh\.defaults\.user\.description



Full name of user for heywoodlh defaults\.



*Type:*
string



*Default:*

```nix
"Spencer Heywood"
```

*Declared by:*
 - [/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/defaults\.nix](/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/defaults.nix)



## heywoodlh\.defaults\.user\.homeDir



Home directory for user for heywoodlh defaults\.



*Type:*
absolute path



*Default:*

```nix
"/home/heywoodlh"
```

*Declared by:*
 - [/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/defaults\.nix](/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/defaults.nix)



## heywoodlh\.defaults\.user\.icon



Icon for user (unused on MacOS)\.



*Type:*
string



*Default:*

```nix
""
```

*Declared by:*
 - [/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/defaults\.nix](/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/defaults.nix)



## heywoodlh\.defaults\.user\.name



Username for heywoodlh defaults\.



*Type:*
string



*Default:*

```nix
"heywoodlh"
```

*Declared by:*
 - [/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/defaults\.nix](/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/defaults.nix)



## heywoodlh\.defaults\.user\.uid



UID for user for heywoodlh defaults\.



*Type:*
signed integer



*Default:*

```nix
1000
```

*Declared by:*
 - [/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/defaults\.nix](/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/defaults.nix)



## heywoodlh\.desktop\.enable



Whether to enable common desktop system services\.



*Type:*
boolean



*Default:*

```nix
false
```



*Example:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/desktop\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/desktop.nix)



## heywoodlh\.fprintLid\.enable



Whether to enable skipping fprint auth while the laptop lid is closed\.



*Type:*
boolean



*Default:*

```nix
false
```



*Example:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/fprint-lid\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/fprint-lid.nix)



## heywoodlh\.fprintLid\.path



Path to the lid state file\.



*Type:*
string



*Default:*

```nix
"/proc/acpi/button/lid/LID/state"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/fprint-lid\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/fprint-lid.nix)



## heywoodlh\.gnome



Enable heywoodlh gnome configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/gnome\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/gnome.nix)



## heywoodlh\.helix



Enable heywoodlh Helix configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/helix\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/helix.nix)



## heywoodlh\.home\.aerc\.enable



Enable heywoodlh aerc configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/aerc\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/aerc.nix)



## heywoodlh\.home\.aerc\.accounts



Accounts added to ` programs.aerc.extraAccounts `\.



*Type:*
attribute set of attribute set of anything



*Default:*

```nix
{ }
```



*Example:*

```nix
{
  work = {
    source = "maildir://~/Maildir/work";
  };
}
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/aerc\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/aerc.nix)



## heywoodlh\.home\.applications



List of custom applications to create\.



*Type:*
list of attribute set of string



*Default:*

```nix
[ ]
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/applications\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/applications.nix)



## heywoodlh\.home\.autostart



List of custom applications to autostart\.



*Type:*
list of attribute set of string



*Default:*

```nix
[ ]
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/linux-autostart\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/linux-autostart.nix)



## heywoodlh\.home\.bluetuith



Enable heywoodlh Vim-keybindings bluetuith configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/bluetuith\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/bluetuith.nix)



## heywoodlh\.home\.btop



Enable heywoodlh btop nord configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/btop\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/btop.nix)



## heywoodlh\.home\.cava



Enable heywoodlh cava configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/cava\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/cava.nix)



## heywoodlh\.home\.cosmic



Enable heywoodlh cosmic configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/cosmic\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/cosmic.nix)



## heywoodlh\.home\.darwin\.defaults\.enable



Configure MacOS defaults\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/darwin-defaults\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/darwin-defaults.nix)



## heywoodlh\.home\.darwin\.defaults\.privacy



Configure MacOS defaults for better privacy\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/darwin-defaults\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/darwin-defaults.nix)



## heywoodlh\.home\.darwin\.defaults\.screenshotDir



Destination directory for screenshots



*Type:*
string



*Default:*

```nix
"~/Pictures/screenshots"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/darwin-defaults\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/darwin-defaults.nix)



## heywoodlh\.home\.darwin\.defaults\.security



Configure MacOS defaults for better security\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/darwin-defaults\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/darwin-defaults.nix)



## heywoodlh\.home\.darwin\.defaults\.ux



Configure MacOS defaults for a better UX\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/darwin-defaults\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/darwin-defaults.nix)



## heywoodlh\.home\.darwin\.disable-spotlight



Change Spotlight keyboard shortcut to Ctrl + Shift + Space\.
Reboot is required to apply this change\. Sometimes doesn’t work, change manually if needed\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/disable-spotlight\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/disable-spotlight.nix)



## heywoodlh\.home\.darwin\.nord-terminal



Enable heywoodlh Terminal\.app Nord configuration\.
Warning: will overwrite existing settings\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/nord-terminal\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/nord-terminal.nix)



## heywoodlh\.home\.darwin\.protondrive



Symlink ProtonDrive accounts to $HOME/mnt/protondrive-\*



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/darwin-protondrive-link\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/darwin-protondrive-link.nix)



## heywoodlh\.home\.defaults



Enable heywoodlh home-manager defaults\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/base\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/base.nix)



## heywoodlh\.home\.docker-credential-1password\.enable



Install 1password credential helper and configure docker client to use it\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/1password-docker-helper\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/1password-docker-helper.nix)



## heywoodlh\.home\.dockerBins\.enable



Add heywoodlh docker executables to home\.packages\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/docker\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/docker.nix)



## heywoodlh\.home\.ghostty\.enable



Enable heywoodlh vicinae configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/ghostty\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/ghostty.nix)



## heywoodlh\.home\.ghostty\.package



Ghostty package to install; foreign-distro hosts point this at the system build\.



*Type:*
package



*Default:*

```nix
pkgs.ghostty
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/ghostty\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/ghostty.nix)



## heywoodlh\.home\.ghostty\.command



Ghostty default command\.



*Type:*
string



*Default:*

```nix
"/nix/store/q46g0cnzsgzzjrcvi2j45smrpjpmxmdf-tmux/bin/tmux"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/ghostty\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/ghostty.nix)



## heywoodlh\.home\.ghostty\.extraSettings



Extra settings to append to ghostty home-manager configuration\.



*Type:*
attribute set



*Default:*

```nix
{ }
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/ghostty\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/ghostty.nix)



## heywoodlh\.home\.ghostty\.fontSize



Ghostty font size\.



*Type:*
signed integer



*Default:*

```nix
14
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/ghostty\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/ghostty.nix)



## heywoodlh\.home\.ghostty\.quickTerminalKeybind



Keybinding for Quick Terminal\.



*Type:*
string



*Default:*

```nix
"global:ctrl+grave_accent=toggle_quick_terminal"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/ghostty\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/ghostty.nix)



## heywoodlh\.home\.git\.enable



Enable heywoodlh git configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/git\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/git.nix)



## heywoodlh\.home\.git\.email



Email for git operations\.



*Type:*
string



*Default:*

```nix
"git@heywoodlh.io"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/git\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/git.nix)



## heywoodlh\.home\.git\.name



Name for git operations\.



*Type:*
string



*Default:*

```nix
"Spencer Heywood"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/git\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/git.nix)



## heywoodlh\.home\.github-cli



Enable heywoodlh home-manager GitHub CLI configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/gh\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/gh.nix)



## heywoodlh\.home\.gnome



Enable heywoodlh gnome configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/gnome\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/gnome.nix)



## heywoodlh\.home\.guake



Enable heywoodlh guake configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/guake\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/guake.nix)



## heywoodlh\.home\.helix\.enable



Enable heywoodlh helix configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/helix\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/helix.nix)



## heywoodlh\.home\.helix\.ai



Enable machine learning tooling with lsp-ai (local Ollama and GitHub Copilot)\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/helix\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/helix.nix)



## heywoodlh\.home\.helix\.local



Prefer local vs cloud ai\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/helix\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/helix.nix)



## heywoodlh\.home\.helix\.model



Default Ollama model to use for llama chat\.



*Type:*
string



*Default:*

```nix
"llama3:8b"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/helix\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/helix.nix)



## heywoodlh\.home\.hermes\.enable



Enable heywoodlh hermes-agent configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.hermes\.dashboard



Hermes dashboard configuration\.



*Type:*
submodule



*Default:*

```nix
{ }
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.hermes\.dashboard\.enable



Enable the hermes-agent web dashboard\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.hermes\.dashboard\.address



Address for the dashboard to bind to\. Passed to hermes as
` --host `\. Required if the dashboard is enabled\.
Example: “nixos-ops\.barn-banana\.ts\.net”\.



*Type:*
string



*Default:*

```nix
""
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.hermes\.dockerDir



Directory to use for ` docker compose ` project for Hermes\.



*Type:*
unspecified value



*Default:*

```nix
"~/Documents/hermes"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.hermes\.environment



Extra environment vars to pass to services\.hermes-agent\.environment\.



*Type:*
attribute set



*Default:*

```nix
{ }
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.hermes\.environmentFiles

Environment files to provide hermes services\.



*Type:*
list of string



*Default:*

```nix
[ ]
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.hermes\.extraPlugins



Extra plugins to pass to services\.hermes-agent\.extraPlugins\.



*Type:*
list of package



*Default:*

```nix
[ ]
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.hermes\.model



Model configuration\.



*Type:*
attribute set



*Default:*

```nix
{
  default = "deepseek/deepseek-v4-flash-0731";
  provider = "openrouter";
}
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.hermes\.remote



Remote Hermes dashboard and OpenAI-compatible API configuration\.



*Type:*
submodule



*Default:*

```nix
{ }
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.hermes\.remote\.enable



Expose the Hermes dashboard and API server to remote Tailscale clients\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.hermes\.remote\.apiPort



Port for the OpenAI-compatible Hermes Agent API server\.



*Type:*
16 bit unsigned integer; between 0 and 65535 (both inclusive)



*Default:*

```nix
8642
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.hermes\.remote\.credentialsFile



Runtime environment file containing remote dashboard and API credentials\.



*Type:*
string



*Default:*

```nix
"~/.config/hermes/remote.env"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.hermes\.remote\.dashboardPort



Port for the remote Hermes dashboard\.



*Type:*
16 bit unsigned integer; between 0 and 65535 (both inclusive)



*Default:*

```nix
9119
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.hermes\.remote\.host



Tailscale DNS name used to bind and access the remote Hermes endpoint\.



*Type:*
string



*Default:*

```nix
""
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.hermes\.settings



Extra settings to pass to services\.hermes-agent\.settings\.



*Type:*
attribute set



*Default:*

```nix
{ }
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.hermes\.signal



Enable heywoodlh hermes-agent signal-cli configuration\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.hypr-rdp



heywoodlh hypr-rdp (RDP server for Hyprland) configuration\. When enabled,
the hypr-rdp server runs as a systemd user service (` hypr-rdp.service `)
tied to graphical-session\.target\. All runtime settings (credentials,
bind address, output to mirror, H\.264 backend, etc\.) are read from
~/\.config/hypr-rdp/config\.toml, which can be generated by running the
` hypr-rdp-setup ` script installed by this module\. Restart the service
(` systemctl --user restart hypr-rdp `) after editing config\.toml, since
hypr-rdp only reads it at startup\.



*Type:*
submodule



*Default:*

```nix
{ }
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/hypr-rdp\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/hypr-rdp.nix)



## heywoodlh\.home\.hypr-rdp\.enable



Whether to enable hypr-rdp (RDP server for Hyprland)\.



*Type:*
boolean



*Default:*

```nix
false
```



*Example:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/hypr-rdp\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/hypr-rdp.nix)



## heywoodlh\.home\.hypr-rdp\.package



hypr-rdp package to use\. Defaults to a package built directly with
the correct cargo vendor hash and the cursor-overlay fix\.



*Type:*
package



*Default:*
the hypr-rdp package with a corrected cargo vendor hash

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/hypr-rdp\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/hypr-rdp.nix)



## heywoodlh\.home\.hyprland



Enable heywoodlh hyprland configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/hyprland\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/hyprland.nix)



## heywoodlh\.home\.hyprland-windows-mode\.enable



Add a “Windows Mode (Undercover)” app that temporarily makes Hyprland look like Windows 11\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/hyprland-windows-mode\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/hyprland-windows-mode.nix)



## heywoodlh\.home\.kde-windows\.enable



Configure KDE to look like Windows 11\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/kde-windows\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/kde-windows.nix)



## heywoodlh\.home\.kde-windows\.active



Set Windows 11 as the default theme\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/kde-windows\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/kde-windows.nix)



## heywoodlh\.home\.keyring\.autoUnlock



Prompt for the login keyring passphrase and unlock it at login\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/keyring\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/keyring.nix)



## heywoodlh\.home\.keyring\.autostartCommand



Session autostart command for the keyring prompt, when auto-unlock is enabled\.



*Type:*
null or string *(read only)*



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/keyring\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/keyring.nix)



## heywoodlh\.home\.kiwix\.enable



Enable heywoodlh Kiwix configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/kiwix\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/kiwix.nix)



## heywoodlh\.home\.kiwix\.cron



Five-field cron expression (minute hour day-of-month month
day-of-week) controlling when ZIM files are downloaded\. Supports ` * `,
lists, ranges and steps\. Translated into a systemd timer on Linux and
a launchd calendar interval on macOS\. Day-of-month and day-of-week
restrictions are combined (AND), unlike classic cron\.



*Type:*
string



*Default:*

```nix
"0 * * * *"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/kiwix\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/kiwix.nix)



## heywoodlh\.home\.kiwix\.dir



Directory ZIM files are downloaded to and read from by Kiwix and the
TUI reader\. Shell variables such as $HOME are expanded at runtime\.



*Type:*
string



*Default:*

```nix
"$HOME/Documents/kiwix"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/kiwix\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/kiwix.nix)



## heywoodlh\.home\.kiwix\.urls



ZIM file URLs to download periodically\. Files already downloaded with
a matching size are skipped\.



*Type:*
list of string



*Default:*

```nix
[ ]
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/kiwix\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/kiwix.nix)



## heywoodlh\.home\.librewolf\.enable



Enable heywoodlh LibreWolf configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/librewolf\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/librewolf.nix)



## heywoodlh\.home\.librewolf\.default



Make default browser\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/librewolf\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/librewolf.nix)



## heywoodlh\.home\.librewolf\.search



Search engine to use in non-private windows – DDG is default for private\.



*Type:*
string



*Default:*

```nix
"duckduckgo"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/librewolf\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/librewolf.nix)



## heywoodlh\.home\.librewolf\.socks



User for heywoodlh configuration\.



*Type:*
submodule

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/librewolf\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/librewolf.nix)



## heywoodlh\.home\.librewolf\.socks\.noproxy



SOCKS proxy no proxy string\.



*Type:*
null or string



*Default:*

```nix
"localhost,127.0.0.1,10.0.0.0/8,172.16.0.0/12,192.168.0.0/16,100.64.0.0/10,.ts.net,.svc.cluster.local"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/librewolf\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/librewolf.nix)



## heywoodlh\.home\.librewolf\.socks\.port



SOCKS proxy port\.



*Type:*
signed integer



*Default:*

```nix
1080
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/librewolf\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/librewolf.nix)



## heywoodlh\.home\.librewolf\.socks\.proxy



SOCKS proxy address\.



*Type:*
null or string



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/librewolf\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/librewolf.nix)



## heywoodlh\.home\.lima\.enable



Enable Lima for Virtual Machines\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/lima\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/lima.nix)



## heywoodlh\.home\.lima\.docker



Lima Docker configuration\.



*Type:*
submodule

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/lima\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/lima.nix)



## heywoodlh\.home\.lima\.docker\.enable



Configure Docker Lima VM\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/lima\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/lima.nix)



## heywoodlh\.home\.lima\.docker\.context



Configure Lima VM Docker context automatically\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/lima\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/lima.nix)



## heywoodlh\.home\.lima\.nixos



Run a NixOS Lima VM\.



*Type:*
submodule

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/lima\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/lima.nix)



## heywoodlh\.home\.lima\.nixos\.enable



Enable NixOS Lima VM\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/lima\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/lima.nix)



## heywoodlh\.home\.lima\.nixos\.memory



NixOS VM RAM\.



*Type:*
signed integer



*Default:*

```nix
4
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/lima\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/lima.nix)



## heywoodlh\.home\.lima\.nixos\.nixos-rebuild



Enable ` nixos-rebuild ` wrapper in Lima\.
Likely should not be enabled on NixOS\.



*Type:*
unspecified value



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/lima\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/lima.nix)



## heywoodlh\.home\.llm\.enable



Enable heywoodlh llm configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm.nix)



## heywoodlh\.home\.llm\.agentsFile



Generated agent context file, installed for every coding harness this
module configures and available to modules that provide their own\.



*Type:*
package *(read only)*



*Default:*

```nix
"the generated AGENTS.md"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm.nix)



## heywoodlh\.home\.llm\.apfel



Enable Apple Foundation Models through Apfel on macOS\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm.nix)



## heywoodlh\.home\.llm\.codex



Enable Codex configuration\.



*Type:*
submodule



*Default:*

```nix
{ }
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm.nix)



## heywoodlh\.home\.llm\.codex\.enable



Configure Codex\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm.nix)



## heywoodlh\.home\.llm\.codex\.extraConf



Extra configuration of ` programs.codex.settings `\.



*Type:*
attribute set



*Default:*

```nix
{ }
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm.nix)



## heywoodlh\.home\.llm\.context



Extra agent instructions added to the shared agent context files used
by coding harnesses\.



*Type:*
string



*Default:*

```nix
""
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm.nix)



## heywoodlh\.home\.llm\.memos



Local Memos instance for agent memory\.



*Type:*
submodule



*Default:*

```nix
{ }
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm.nix)



## heywoodlh\.home\.llm\.memos\.enable



Run a localhost-only Memos instance for agent memory\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm.nix)



## heywoodlh\.home\.llm\.memos\.package



Memos package to run\.



*Type:*
package



*Default:*

```nix
pkgs.memos
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm.nix)



## heywoodlh\.home\.llm\.memos\.address



Address for the local Memos instance to bind to\.



*Type:*
string



*Default:*

```nix
"127.0.0.1"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm.nix)



## heywoodlh\.home\.llm\.memos\.agentContext



Extra agent instructions appended to the built-in local Memos
guidance\.



*Type:*
string



*Default:*

```nix
""
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm.nix)



## heywoodlh\.home\.llm\.memos\.builtinContext



Built-in agent instructions for the local Memos instance and the
shared agent memory it mirrors\.



*Type:*
string *(read only)*



*Default:*

```nix
""
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm.nix)



## heywoodlh\.home\.llm\.memos\.context



Built-in and extra Memos agent instructions, joined for interpolation
into shared agent context files\.



*Type:*
string *(read only)*



*Default:*

```nix
""
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm.nix)



## heywoodlh\.home\.llm\.memos\.dataDir



Data directory for the local Memos instance\.



*Type:*
string



*Default:*

```nix
"~/.local/share/memos"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm.nix)



## heywoodlh\.home\.llm\.memos\.port



Port for the local Memos instance\.



*Type:*
16 bit unsigned integer; between 0 and 65535 (both inclusive)



*Default:*

```nix
5230
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm.nix)



## heywoodlh\.home\.llm\.memos\.remoteUrl



Shared Memos instance to mirror public memos from\. Empty disables
remote mirroring, leaving the local instance standalone\.



*Type:*
string



*Default:*

```nix
""
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm.nix)



## heywoodlh\.home\.llm\.opencode



Enable local OpenCode configuration\.



*Type:*
submodule



*Default:*

```nix
{ }
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm.nix)



## heywoodlh\.home\.llm\.opencode\.enable



Configure OpenCode\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm.nix)



## heywoodlh\.home\.llm\.opencode\.extraConf



Extra configuration of ` programs.opencode.settings `\.



*Type:*
attribute set



*Default:*

```nix
{ }
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm.nix)



## heywoodlh\.home\.llm\.unsloth



Unsloth Desktop configuration\.



*Type:*
submodule



*Default:*

```nix
{ }
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm.nix)



## heywoodlh\.home\.llm\.unsloth\.enable



Install Unsloth Desktop (Linux only; installed with Homebrew on macOS)\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm.nix)



## heywoodlh\.home\.marp\.enable



Enable heywoodlh marp configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/marp\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/marp.nix)



## heywoodlh\.home\.niri\.enable



Whether to enable the Niri desktop environment\.



*Type:*
boolean



*Default:*

```nix
false
```



*Example:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/niri\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/niri.nix)



## heywoodlh\.home\.niri\.idleScreenOff



Blank the display after Noctalia’s idle screen-off timeout\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/niri\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/niri.nix)



## heywoodlh\.home\.niri\.lockScreen



Enable the Noctalia lock screen, idle auto-lock and lock keybind\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/niri\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/niri.nix)



## heywoodlh\.home\.noctalia\.enable



Enable the Noctalia shell: bar, launcher, lock screen and idle handling\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia.nix)



## heywoodlh\.home\.noctalia\.batteryWidget



Show the battery widget in the Noctalia bar\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia.nix)



## heywoodlh\.home\.noctalia\.fingerprint



Show fingerprint unlock on the Noctalia lock screen\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia.nix)



## heywoodlh\.home\.noctalia\.hotkeyCommand



Command the bar’s hotkeys widget runs to show the compositor’s keybind cheatsheet\.



*Type:*
string



*Default:*

```nix
""
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia.nix)



## heywoodlh\.home\.noctalia\.idleLock



Lock the screen after Noctalia’s idle timeout\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia.nix)



## heywoodlh\.home\.noctalia\.idleScreenOff



Blank the display after Noctalia’s idle screen-off timeout\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia.nix)



## heywoodlh\.home\.noctalia\.lockLabel



Label shown under the Noctalia lock screen clock\.



*Type:*
string



*Default:*

```nix
"heywoodlh"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia.nix)



## heywoodlh\.home\.noctalia\.lockScreen



Enable the Noctalia lock screen, idle auto-lock and lock keybind\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia.nix)



## heywoodlh\.home\.noctalia\.plugins



Extra Noctalia plugins to enable, as ` <author>/<plugin> ` ids\. These are
combined with the plugins the module always enables\.



*Type:*
list of string



*Default:*

```nix
[ ]
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia.nix)



## heywoodlh\.home\.noctalia\.runtime



Noctalia package the session starts and calls over IPC\.



*Type:*
package



*Default:*

```nix
config.programs.noctalia.package
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia.nix)



## heywoodlh\.home\.noctalia\.screenOffCommand



Command that powers the display off when idle\. Set it on a compositor without
wlr-output-power-management; the screen-off behavior then runs it instead of the
native action\.



*Type:*
null or string



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia.nix)



## heywoodlh\.home\.noctalia\.screenOffResumeCommand



Command that restores display power when activity resumes\.



*Type:*
null or string



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/noctalia.nix)



## heywoodlh\.home\.onepassword\.enable



Enable heywoodlh 1password GUI configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/onepassword\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/onepassword.nix)



## heywoodlh\.home\.onepassword\.package



1Password GUI package to use\.



*Type:*
package



*Default:*

```nix
<derivation 1password-8.12.44>
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/onepassword\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/onepassword.nix)



## heywoodlh\.home\.onepassword\.extraArgs



Extra arguments to pass 1Password GUI executable\.



*Type:*
string



*Default:*

```nix
""
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/onepassword\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/onepassword.nix)



## heywoodlh\.home\.onepassword\.gpu



Enable GPU acceleration for 1Password GUI\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/onepassword\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/onepassword.nix)



## heywoodlh\.home\.onepassword\.wrapper



1Password GUI wrapper to reference throughout heywoodlh configurations\.



*Type:*
package



*Default:*

```nix
<derivation 1password-gui-wrapper>
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/onepassword\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/onepassword.nix)



## heywoodlh\.home\.onepassword\.x11



Run 1Password on Xwayland so key repeat stays server-side\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/onepassword\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/onepassword.nix)



## heywoodlh\.home\.pandoc



Enable heywoodlh pandoc tooling\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/pandoc\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/pandoc.nix)



## heywoodlh\.home\.search-tui\.enable



Whether to enable heywoodlh search-tui configuration\.



*Type:*
boolean



*Default:*

```nix
false
```



*Example:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/search-tui\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/search-tui.nix)



## heywoodlh\.home\.search-tui\.settings



Extra settings merged into ` search-tui/config.toml `\.

Credentials are not configured here; use search-tui’s ` :login `
command, which stores them outside the Nix store\.



*Type:*
TOML value



*Default:*

```nix
{ }
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/search-tui\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/search-tui.nix)



## heywoodlh\.home\.skills-mcp\.enable



Serve agent skills from Memos as a stdio MCP server and accept proposed
new skills for review\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/skills-mcp\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/skills-mcp.nix)



## heywoodlh\.home\.skills-mcp\.context



Agent instructions describing the shared skill library\.



*Type:*
string *(read only)*



*Default:*

```nix
""
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/skills-mcp\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/skills-mcp.nix)



## heywoodlh\.home\.skills-mcp\.memosUrl



Memos instance used as the shared skill library\. Defaults to the local
instance; set this to a remote instance to read remote skills first and
keep the local instance as a fallback\.



*Type:*
string



*Default:*

```nix
"http://127.0.0.1:5230"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/skills-mcp\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/skills-mcp.nix)



## heywoodlh\.home\.spotify\.enable



Enable spotify-player\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/spotify\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/spotify.nix)



## heywoodlh\.home\.spotify\.package



spotify-player package\. The default backports the ncspot redirect URI fix (aome510/spotify-player\#1122) so the default client ID can authenticate\.



*Type:*
package



*Default:*

```nix
pkgs.spotify-player with the ncspot redirect URI fix
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/spotify\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/spotify.nix)



## heywoodlh\.home\.spotify-soloist\.enable



Enable Spotify Soloist as a Spotify Connect device\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/spotify-soloist\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/spotify-soloist.nix)



## heywoodlh\.home\.spotify-soloist\.package



Soloist package\. Defaults to null on Darwin because only the Homebrew cask ships a macOS build; the Homebrew binary at /opt/homebrew/bin/soloist is used instead\.



*Type:*
null or package



*Default:*

```nix
if pkgs.stdenv.hostPlatform.isLinux then nixpkgs-edge.legacyPackages.${pkgs.stdenv.hostPlatform.system}.soloist else null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/spotify-soloist\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/spotify-soloist.nix)



## heywoodlh\.home\.spotify-soloist\.credentialsFile



File holding the Soloist API key; the service stays stopped until it exists\.



*Type:*
string



*Default:*

```nix
"${config.home.homeDirectory}/.local/share/spotify-soloist/password.txt"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/spotify-soloist\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/spotify-soloist.nix)



## heywoodlh\.home\.stylix\.enable



Whether to enable Stylix theming from home-manager\.



*Type:*
boolean



*Default:*

```nix
false
```



*Example:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/stylix\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/stylix.nix)



## heywoodlh\.home\.stylix\.theme



Stylix theme\.



*Type:*
string



*Default:*

```nix
"catppuccin-macchiato"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/stylix\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/stylix.nix)



## heywoodlh\.home\.syncthing



Enable heywoodlh syncthing configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/syncthing\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/syncthing.nix)



## heywoodlh\.home\.t3\.enable



Run the T3 Code web UI as a user service\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.t3\.package



T3 Code package to use\.



*Type:*
package



*Default:*

```nix
nixpkgs-edge.legacyPackages.${system}.t3code
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.t3\.address



Address for the T3 Code web UI to bind to\.



*Type:*
string



*Default:*

```nix
"0.0.0.0"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.t3\.hermes\.enable



Enable Hermes ACP as a local T3 Code provider\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.t3\.notifications\.ntfy\.enable



Send T3 Code thread notifications to an ntfy topic\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.t3\.notifications\.ntfy\.clickTarget

Where notification clicks open the thread: the T3 Code web UI or the T3 Code iOS app\.



*Type:*
one of “web”, “ios”



*Default:*

```nix
"web"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.t3\.notifications\.ntfy\.pollInterval



Seconds between T3 Code shell snapshot polls\.



*Type:*
positive integer, meaning >0



*Default:*

```nix
10
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.t3\.notifications\.ntfy\.tokenFile



Optional file containing an ntfy access token for a protected topic\.



*Type:*
null or string



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.t3\.notifications\.ntfy\.url



ntfy topic URL to publish notifications to\.



*Type:*
string



*Default:*

```nix
""
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.t3\.port



Port for the T3 Code web UI\.



*Type:*
16 bit unsigned integer; between 0 and 65535 (both inclusive)



*Default:*

```nix
3773
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/llm-agents.nix)



## heywoodlh\.home\.umbriel\.enable



Whether to enable the Umbriel desktop environment\.



*Type:*
boolean



*Default:*

```nix
false
```



*Example:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/umbriel\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/umbriel.nix)



## heywoodlh\.home\.umbriel\.package



Umbriel package to install and configure\.



*Type:*
package



*Default:*

```nix
pkgs.umbriel
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/umbriel\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/umbriel.nix)



## heywoodlh\.home\.umbriel\.outputs



Umbriel ` [output.<name>] ` sections, keyed by connector or monitor identity\.



*Type:*
attribute set of (TOML value)



*Default:*

```nix
{ }
```



*Example:*

```nix
{
  eDP-1 = {
    scale = 2;
  };
}
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/umbriel\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/umbriel.nix)



## heywoodlh\.home\.vicinae\.enable



Enable heywoodlh vicinae configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/vicinae\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/vicinae.nix)



## heywoodlh\.hyprland



Enable heywoodlh hyprland configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/hyprland\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/hyprland.nix)



## heywoodlh\.intel-mac



Enable configuration for Intel-based Macs\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/intel-mac\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/intel-mac.nix)



## heywoodlh\.laptop



Enable heywoodlh laptop configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/laptop\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/laptop.nix)



## heywoodlh\.luks\.enable



Configure LUKS\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/luks\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/luks.nix)



## heywoodlh\.luks\.fido



Use FIDO device decryption\.
Setup with: ` sudo systemd-cryptenroll /dev/nvme0n1p2 --fido2-device=auto --fido2-with-user-presence=yes --fido2-with-client-pin=no `

Note: YubiKeys (and any FIDO2 authenticator implementing the hmac-secret
extension) always enforce a touch/user-presence check at the hardware
level, regardless of --fido2-with-user-presence\. This is mandated by the
CTAP2 spec, not configurable, and not something NixOS or systemd can
override\. If you need fully unattended decryption, use ` keyfile ` below
instead\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/luks\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/luks.nix)



## heywoodlh\.luks\.keyfile



Automatic internal-keyfile decryption\. See
` heywoodlh.luks.keyfile.enable ` for the full explanation and setup
steps\.



*Type:*
submodule



*Default:*

```nix
{ }
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/luks\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/luks.nix)



## heywoodlh\.luks\.keyfile\.enable



Enable fully-automatic decryption via a keyfile stored on an
internal, already-mounted-at-boot partition (e\.g\. the EFI System
Partition), with fallback to the password/FIDO2 slots if the
keyfile is ever unreadable\. No touch/interaction required, unlike
` fido `\.

Security note: since the keyfile lives unencrypted on the same
physical disk as the LUKS volume, this gives no protection against
someone stealing the disk/machine and reading it directly – only
against remote/software access without ever booting this OS\. Don’t
enable this if physical theft is a real threat model for this
machine\.

Setup:
read passphrase
echo -n $passphrase | sudo tee /etc/luks-admin-key \&>/dev/null
sudo chmod 400 /etc/luks-admin-key
sudo nixos-rebuild switch …

The activation script uses /etc/luks-admin-key to authorize
enrolling a new keyfile (systemd-cryptenroll has no plain-keyfile
mode, so this uses ` cryptsetup luksAddKey `), then deletes
/etc/luks-admin-key once enrolled\. Re-stage that file before
switching again if you need to re-enroll\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/luks\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/luks.nix)



## heywoodlh\.luks\.keyfile\.path



Where that same filesystem is mounted in the running system
(matching ` uuid `)\. Used by the activation script to read/write the
keyfile directly, since it’s already mounted there – no separate
mount/unmount needed\.



*Type:*
string



*Default:*

```nix
"/boot"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/luks\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/luks.nix)



## heywoodlh\.luks\.keyfile\.timeout



Seconds to wait for the keyfile’s partition during boot before
falling back to the other enrolled decryption methods\.



*Type:*
signed integer



*Default:*

```nix
10
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/luks\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/luks.nix)



## heywoodlh\.luks\.keyfile\.uuid



Filesystem UUID of the partition that stores the keyfile (not the
LUKS device)\. Must be a partition systemd stage 1 can mount
on its own, e\.g\. the EFI System Partition already used for
` fileSystems."/boot" `\. Obtain with ` sudo blkid `\.



*Type:*
string



*Default:*

```nix
""
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/luks\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/luks.nix)



## heywoodlh\.luks\.name



LUKS device name\.



*Type:*
string



*Default:*

```nix
"luks"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/luks\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/luks.nix)



## heywoodlh\.luks\.tpm2



Use TPM2 decryption (requires Secure Boot so PCR 7 is meaningful)\.
Setup with: ` sudo systemd-cryptenroll --wipe-slot=tpm2 --tpm2-device=auto --tpm2-pcrs=7 /dev/nvme0n1p2 `
Falls back to the passphrase if the TPM refuses to unseal\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/luks\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/luks.nix)



## heywoodlh\.luks\.uuid



LUKS block device UUID\.
Obtain with ` sudo blkid `\.



*Type:*
string



*Default:*

```nix
""
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/luks\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/luks.nix)



## heywoodlh\.niri\.enable



Whether to enable the Niri Wayland compositor\.



*Type:*
boolean



*Default:*

```nix
false
```



*Example:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/niri\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/niri.nix)



## heywoodlh\.nix-llama\.enable



Enable nix-llama, a self-hosted llama\.cpp server\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/nix-llama\.nix](/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/nix-llama.nix)



## heywoodlh\.nix-llama\.acceleration



llama\.cpp backend\. ` auto ` infers it from the system configuration\.



*Type:*
one of “auto”, “none”, “cuda”, “rocm”, “vulkan”, “metal”



*Default:*

```nix
"auto"
```

*Declared by:*
 - [/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/nix-llama\.nix](/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/nix-llama.nix)



## heywoodlh\.nix-llama\.contextSize



Context window in tokens\. ` null ` lets nix-llama size it (capped at 32768)\.



*Type:*
null or (positive integer, meaning >0)



*Default:*

```nix
null
```

*Declared by:*
 - [/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/nix-llama\.nix](/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/nix-llama.nix)



## heywoodlh\.nix-llama\.extraConf



Extra configuration of ` services.nix-llama `\.



*Type:*
attribute set



*Default:*

```nix
{ }
```

*Declared by:*
 - [/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/nix-llama\.nix](/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/nix-llama.nix)



## heywoodlh\.nix-llama\.host



Address nix-llama listens on\.



*Type:*
string



*Default:*

```nix
"127.0.0.1"
```

*Declared by:*
 - [/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/nix-llama\.nix](/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/nix-llama.nix)



## heywoodlh\.nix-llama\.model



Model to serve\. ` null ` uses nix-llama’s default 7B model\.



*Type:*
null or absolute path or package



*Default:*

```nix
null
```

*Declared by:*
 - [/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/nix-llama\.nix](/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/nix-llama.nix)



## heywoodlh\.nix-llama\.opencode\.enable



Add the local nix-llama instance as an OpenCode provider\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/nix-llama\.nix](/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/nix-llama.nix)



## heywoodlh\.nix-llama\.opencode\.name



Provider name in OpenCode\.



*Type:*
string



*Default:*

```nix
"nix-llama-local"
```

*Declared by:*
 - [/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/nix-llama\.nix](/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/nix-llama.nix)



## heywoodlh\.nix-llama\.opencode\.outputTokens



Value for ` limit.output ` of the model in OpenCode\.



*Type:*
positive integer, meaning >0



*Default:*

```nix
8192
```

*Declared by:*
 - [/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/nix-llama\.nix](/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/nix-llama.nix)



## heywoodlh\.nix-llama\.port



Port nix-llama listens on\.



*Type:*
16 bit unsigned integer; between 0 and 65535 (both inclusive)



*Default:*

```nix
8080
```

*Declared by:*
 - [/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/nix-llama\.nix](/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/nix-llama.nix)



## heywoodlh\.nixos\.cachyos-kernel\.enable



Enable heywoodlh cachyos-kernel configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/cachyos-kernel\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/cachyos-kernel.nix)



## heywoodlh\.nixos\.cachyos-kernel\.kernel



Desired CachyOS kernel version\.



*Type:*
string



*Default:*

```nix
"linuxPackages-cachyos-latest-zen4"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/cachyos-kernel\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/cachyos-kernel.nix)



## heywoodlh\.nixos\.cachyos-kernel\.trimDrivers



Trim unused drivers from the kernel config (requires a local rebuild)\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/cachyos-kernel\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/cachyos-kernel.nix)



## heywoodlh\.nixos\.gaming\.enable



Enable heywoodlh gaming configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/gaming\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/gaming.nix)



## heywoodlh\.nixos\.gaming\.console



Enable heywoodlh dedicated console-like gaming configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/gaming\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/gaming.nix)



## heywoodlh\.nixos\.gaming\.soloist



Allow LAN clients to reach the Spotify Soloist Connect port\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/gaming\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/gaming.nix)



## heywoodlh\.nixos\.gaming\.soulframe



Enable tooling around SoulFrame as a non-Steam game\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/gaming\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/gaming.nix)



## heywoodlh\.nixos\.gaming\.user



User for heywoodlh configuration\.



*Type:*
string



*Default:*

```nix
"heywoodlh"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/gaming\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/gaming.nix)



## heywoodlh\.nixos\.k3s\.enable



Run this host as a k3s server\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.package



k3s package to run\.



*Type:*
package



*Default:*

```nix
<derivation k3s-1.36.5+k3s1>
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.cascade\.enable



Park unprioritized workloads (and any annotated
heywoodlh\.io/cascade=always) at 0 replicas when the host shuts
down; when k3s starts, wait for dependencies, then restore them one
at a time, highest PriorityClass first\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.cascade\.calmTimeout



Seconds to wait for node metrics and for CPU/memory to calm before moving on anyway\.



*Type:*
unsigned integer, meaning >=0



*Default:*

```nix
300
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.cascade\.dependencies



Workloads that must be ready before any parked workload is restored\.



*Type:*
list of (submodule)



*Default:*

```nix
[ ]
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.cascade\.dependencies\.\*\.kind



Workload kind of the dependency\.



*Type:*
one of “deployment”, “statefulset”, “daemonset”



*Default:*

```nix
"deployment"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.cascade\.dependencies\.\*\.name



Name of the dependency\.



*Type:*
string

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.cascade\.dependencies\.\*\.namespace



Namespace of the dependency\.



*Type:*
string

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.cascade\.dependencyTimeout



Total seconds to wait for dependencies before restoring anyway\.



*Type:*
unsigned integer, meaning >=0



*Default:*

```nix
600
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.cascade\.drainTimeout



Seconds the stop hook waits for parked pods to exit before k3s stops\.



*Type:*
unsigned integer, meaning >=0



*Default:*

```nix
240
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.cascade\.excludeNamespaces



Namespaces whose workloads are never parked\.



*Type:*
list of string



*Default:*

```nix
[
  "kube-system"
  "kube-public"
  "kube-node-lease"
]
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.cascade\.failFast



Give up on a restore once its pods stay in a crash loop or image/config error this many seconds (0 disables)\.



*Type:*
unsigned integer, meaning >=0



*Default:*

```nix
120
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.cascade\.maxCpu



Wait for node CPU at or below this percent before each restore (0 disables)\.



*Type:*
integer between 0 and 100 (both inclusive)



*Default:*

```nix
70
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.cascade\.maxInflight



Restored workloads allowed to be rolling out at once (1 restores one at a time)\.



*Type:*
positive integer, meaning >0



*Default:*

```nix
4
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.cascade\.maxMemory



Wait for node memory at or below this percent before each restore (0 disables)\.



*Type:*
integer between 0 and 100 (both inclusive)



*Default:*

```nix
85
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.cascade\.nodeResources



Extended resources a node must advertise before any parked workload is restored\.



*Type:*
list of string



*Default:*

```nix
[ ]
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.cascade\.parkOnBoot



Also park workloads at boot, so a start after a crash (which skips the stop hook) is cascaded too\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.cascade\.parkOnStop



When the stop hook parks workloads: only when the host shuts down or
reboots (k3s restarts leave containers running), on every k3s stop,
or never\.



*Type:*
one of “shutdown”, “always”, “never”



*Default:*

```nix
"shutdown"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.cascade\.rolloutTimeout



Rollout timeout per restored workload\.



*Type:*
string



*Default:*

```nix
"10m"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.cascade\.settle



Seconds to pause after starting each restored workload\.



*Type:*
unsigned integer, meaning >=0



*Default:*

```nix
0
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.cleanupFailedAdmission



Every 5 minutes, delete pods stuck in UnexpectedAdmissionError or Unknown (device plugin races)\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.clusterCidr



Pod network CIDR\.



*Type:*
null or string



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.clusterInterface



Interface other cluster nodes connect over; it is trusted and gets the k3s cluster ports\.



*Type:*
null or string



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.disable



Packaged k3s components to disable (e\.g\. traefik)\.



*Type:*
list of string



*Default:*

```nix
[ ]
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.extraFlags



Additional flags passed to k3s\.



*Type:*
list of string



*Default:*

```nix
[ ]
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.kubeconfigUser



User who gets a copy of the admin kubeconfig at /opt/k3s/config\.



*Type:*
null or string



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.kubelet



KubeletConfiguration settings, merged over the module defaults\.



*Type:*
YAML 1\.1 value



*Default:*

```nix
{ }
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.nodeCidrMaskSize



Size of the pod CIDR assigned to each node\.



*Type:*
null or (positive integer, meaning >0)



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.nodeIp



IP address the node advertises\.



*Type:*
null or string



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.nofileLimit



Open file limit for every login session\.



*Type:*
null or (positive integer, meaning >0)



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.registries



Contents of /etc/rancher/k3s/registries\.yaml (mirrors, rewrites, auth); k3s restarts when it changes\.



*Type:*
YAML 1\.1 value



*Default:*

```nix
{ }
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.serviceCidr



Service network CIDR\.



*Type:*
null or string



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.shutdownGracePeriodByPodPriority



Graceful node shutdown groups; logind waits for their total\.



*Type:*
list of (submodule)



*Default:*

```nix
[ ]
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.shutdownGracePeriodByPodPriority\.\*\.priority



Lowest pod priority in this shutdown group\.



*Type:*
signed integer

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.shutdownGracePeriodByPodPriority\.\*\.seconds



Grace period for pods in this group during node shutdown\.



*Type:*
unsigned integer, meaning >=0

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.k3s\.tlsSans



Extra hostnames or IPs for the API server certificate\.



*Type:*
list of string



*Default:*

```nix
[ ]
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/k3s.nix)



## heywoodlh\.nixos\.kde\.enable



Enable heywoodlh KDE configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/kde\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/kde.nix)



## heywoodlh\.nixos\.kde\.user



User for heywoodlh configuration\.



*Type:*
string



*Default:*

```nix
"heywoodlh"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/kde\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/kde.nix)



## heywoodlh\.nixos\.kde\.windows



Configure KDE to look and feel like Windows\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/kde\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/kde.nix)



## heywoodlh\.nixos\.lancacheDns\.enable



Whether to enable lancache as the primary resolver\.



*Type:*
boolean



*Default:*

```nix
false
```



*Example:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/lancache-dns\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/lancache-dns.nix)



## heywoodlh\.nixos\.lancacheDns\.ignoreDhcpDns



Ignore DHCP-provided DNS so the static nameservers stay authoritative\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/lancache-dns\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/lancache-dns.nix)



## heywoodlh\.nixos\.lancacheDns\.server



Address of the lancache DNS server\.



*Type:*
string



*Default:*

```nix
"100.80.187.50"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/lancache-dns\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/lancache-dns.nix)



## heywoodlh\.nixos\.libvirtd\.enable



Enable libvirt virtualization\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/libvirtd\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/libvirtd.nix)



## heywoodlh\.nixos\.libvirtd\.username



Non-root user that will run libvirt\.



*Type:*
string



*Default:*

```nix
"heywoodlh"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/libvirtd\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/libvirtd.nix)



## heywoodlh\.nixos\.moonlight\.enable



Install Moonlight-QT Flatpak for\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/moonlight\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/moonlight.nix)



## heywoodlh\.nixos\.moonlight\.user



User to install Moonlight-QT Flatpak for\.



*Type:*
string



*Default:*

```nix
"heywoodlh"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/moonlight\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/moonlight.nix)



## heywoodlh\.nixos\.nvidia-hang-watchdog\.enable



Reboot the host after the NVIDIA driver wedges on its RM API lock,
which otherwise leaves the graphical session in D state until a
physical power cycle\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/nvidia-hang-watchdog\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/nvidia-hang-watchdog.nix)



## heywoodlh\.nixos\.nvidia-hang-watchdog\.interval



How often to scan for tasks blocked inside the NVIDIA driver\.



*Type:*
string



*Default:*

```nix
"1min"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/nvidia-hang-watchdog\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/nvidia-hang-watchdog.nix)



## heywoodlh\.nixos\.nvidia-hang-watchdog\.panicOnHungTask



Panic when a task stays uninterruptible past the hung-task timeout,
so the host reboots itself even when userland can no longer run\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/nvidia-hang-watchdog\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/nvidia-hang-watchdog.nix)



## heywoodlh\.nixos\.nvidia-hang-watchdog\.panicOnOops



Treat a kernel Oops as fatal\. An Oops in the NVIDIA driver has left
the RM API lock held, which no recovery short of a reboot survives\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/nvidia-hang-watchdog\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/nvidia-hang-watchdog.nix)



## heywoodlh\.nixos\.nvidia-hang-watchdog\.rebootAfterChecks



Consecutive scans that must observe a wedged task before rebooting\.



*Type:*
signed integer



*Default:*

```nix
5
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/nvidia-hang-watchdog\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/nvidia-hang-watchdog.nix)



## heywoodlh\.nixos\.nvidia-hang-watchdog\.rebootDelay



Seconds the kernel waits after a panic before rebooting\.



*Type:*
signed integer



*Default:*

```nix
10
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/nvidia-hang-watchdog\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/nvidia-hang-watchdog.nix)



## heywoodlh\.nixos\.nvidia-patch



Enable heywoodlh nvidia-patch configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/nvidia-patch\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/nvidia-patch.nix)



## heywoodlh\.nixos\.portmaster\.enable



Enable the Portmaster application firewall\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/portmaster\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/portmaster.nix)



## heywoodlh\.nixos\.portmaster\.dns



DNS servers to use\. If using Tailscale set to something like:
\[
“dot://1\.1\.1\.1:853?verify=cloudflare-dns\.com\&name=Cloudflare\&blockedif=zeroip”
“dot://1\.0\.0\.1:853?verify=cloudflare-dns\.com\&name=Cloudflare\&blockedif=zeroip”
“dns://100\.100\.100\.100?name=TailscaleDNS\&search=CHANGEME\.ts\.net\&search-only”
]



*Type:*
list of string



*Default:*

```nix
[
  "dot://1.1.1.1:853?verify=cloudflare-dns.com&name=Cloudflare&blockedif=zeroip"
  "dot://1.0.0.1:853?verify=cloudflare-dns.com&name=Cloudflare&blockedif=zeroip"
]
```



*Example:*

```nix
[
  "dot://9.9.9.9:853?verify=dns.quad9.net&name=Quad9&blockedif=empty"
]
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/portmaster\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/portmaster.nix)



## heywoodlh\.nixos\.portmaster\.extraConf



Extra configuration merged into ` services.portmaster `\.



*Type:*
attribute set



*Default:*

```nix
{ }
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/portmaster\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/portmaster.nix)



## heywoodlh\.nixos\.portmaster\.profilePrefix



Prefix added to the display name of every declarative Portmaster profile\.



*Type:*
string



*Default:*

```nix
"[NixOS] "
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/portmaster\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/portmaster.nix)



## heywoodlh\.nixos\.printers\.enable

Whether to enable the office printer configuration in CUPS\.



*Type:*
boolean



*Default:*

```nix
true
```



*Example:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/workstation\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/workstation.nix)



## heywoodlh\.nixos\.scrutiny\.enable



Enable heywoodlh scrutiny monitoring configuration\.
Remember to run ` sudo systemctl start scrutiny-collector.timer ` for initial dashboard population\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/scrutiny\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/scrutiny.nix)



## heywoodlh\.nixos\.scrutiny\.ntfy



URL for NTFY notifications\.



*Type:*
string



*Default:*

```nix
""
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/scrutiny\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/scrutiny.nix)



## heywoodlh\.nixos\.scrutiny\.port



Port for scrutiny web service\.



*Type:*
signed integer



*Default:*

```nix
3050
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/scrutiny\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/scrutiny.nix)



## heywoodlh\.nixos\.selkies\.enable



Stream a user’s Umbriel session over VNC and Selkies\.
The password is read from ` passwordFile `; services are skipped until it exists\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies.nix)



## heywoodlh\.nixos\.selkies\.address



Address services listen on\.



*Type:*
string



*Default:*

```nix
"127.0.0.1"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies.nix)



## heywoodlh\.nixos\.selkies\.alignedResolution



Force the display resolution to a multiple of 16 pixels\. Odd sizes give H\.264 a
partial macroblock at the right and bottom edges, which some decoders paint as
glitches; aligning costs at most 15 pixels of desktop\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies.nix)



## heywoodlh\.nixos\.selkies\.container\.enable



Run the session services in a NixOS container instead of on the host\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies.nix)



## heywoodlh\.nixos\.selkies\.container\.name



Name of the container that runs the session services\.



*Type:*
string



*Default:*

```nix
"selkies"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies.nix)



## heywoodlh\.nixos\.selkies\.cssScaling



Stream Selkies at the browser’s CSS resolution instead of its device pixels, so HiDPI clients such as Retina Macs get a lower resolution that the browser scales up\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies.nix)



## heywoodlh\.nixos\.selkies\.dualMode



Let clients switch streaming mode from the UI\. Turn this off to pin the deployment to
` mode ` and keep clients off a transport that cannot carry video here\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies.nix)



## heywoodlh\.nixos\.selkies\.encoder



Video encoder handed to Selkies (` --encoder `), e\.g\. ` h264enc `, ` h264enc-striped ` or ` jpeg `\.



*Type:*
null or string



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies.nix)



## heywoodlh\.nixos\.selkies\.framerate



Selkies framerate range handed to ` --framerate `, e\.g\. ` 30 ` or ` 30-60 `\.



*Type:*
null or string



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies.nix)



## heywoodlh\.nixos\.selkies\.headless\.enable



Run Umbriel nested in Selkies’ virtual Wayland compositor as a system service, without a display manager or physical output\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies.nix)



## heywoodlh\.nixos\.selkies\.headless\.compositor



Compositor for the nested session\. Niri renders through smithay’s GLES renderer
instead of SceneFX, and composites a nested session of its own; Umbriel’s shm-only
parent path is the one that has been tearing\.



*Type:*
one of “umbriel”, “niri”



*Default:*

```nix
"umbriel"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies.nix)



## heywoodlh\.nixos\.selkies\.headless\.renderDevice



Render node the nested session renders on when ` softwareRenderer ` is off\. SceneFX
only picks a node by itself when the parent backend advertises dmabuf, which the
shm-only parent does not, so this has to be named\. Left null, the unit picks the
first render node whose driver is not ` nvidia ` and falls back to llvmpipe if none\.



*Type:*
null or string



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies.nix)



## heywoodlh\.nixos\.selkies\.headless\.softwareRenderer



Render the nested session with llvmpipe instead of the GPU\. The parent compositor
offers no dmabuf, so frames reach it through shared memory either way; turning this
off moves the renderer itself onto the render node\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies.nix)



## heywoodlh\.nixos\.selkies\.keyframeInterval



Seconds between recovery keyframes\. Selkies keeps an infinite GOP by default, so a
client that misses a reference frame shows stale regions until it reconnects\.



*Type:*
null or (nonnegative integer or floating point number, meaning >=0)



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies.nix)



## heywoodlh\.nixos\.selkies\.mode



Streaming mode handed to Selkies (` --mode `): ` webrtc ` or ` websockets `\. Upstream defaults
to websockets, which routes video through MSE and is far less forgiving than WebRTC\.
WebRTC has no media path through a Cloudflare tunnel (no UDP, no TURN), so a client that
switches to it gets a black stream\.



*Type:*
null or one of “webrtc”, “websockets”



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies.nix)



## heywoodlh\.nixos\.selkies\.passwordFile



File containing the VNC and Selkies basic-auth password\.



*Type:*
string



*Default:*

```nix
"/opt/remote-desktop/password"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies.nix)



## heywoodlh\.nixos\.selkies\.rateControlMode



Rate control handed to Selkies (` --rate-control-mode `)\. Upstream defaults to ` cbr ` at
8000 kbps, which starves large screen updates and leaves stale macroblocks on the client\.



*Type:*
null or one of “cbr”, “crf”



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies.nix)



## heywoodlh\.nixos\.selkies\.selkiesPort



Port Selkies listens on\.



*Type:*
16 bit unsigned integer; between 0 and 65535 (both inclusive)



*Default:*

```nix
8082
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies.nix)



## heywoodlh\.nixos\.selkies\.uid



UID of the streamed user\.



*Type:*
signed integer



*Default:*

```nix
config.heywoodlh.defaults.user.uid
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies.nix)



## heywoodlh\.nixos\.selkies\.useCpu



Force software video encoding\. Set this off to let Selkies probe the render node and
encode with VA-API, falling back to the software encoder when the probe fails\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies.nix)



## heywoodlh\.nixos\.selkies\.user



User whose Umbriel session is streamed\.



*Type:*
string



*Default:*

```nix
config.heywoodlh.defaults.user.name
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies.nix)



## heywoodlh\.nixos\.selkies\.videoBitrate



Selkies video bitrate handed to ` --video-bitrate `, in kbps\.



*Type:*
null or string



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/selkies.nix)



## heywoodlh\.nixos\.spotify-soloist\.enable



Allow LAN clients to reach the Spotify Soloist Connect port\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/spotify-soloist\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/spotify-soloist.nix)



## heywoodlh\.nixos\.spotify-soloist\.ports



TCP port range Spotify Soloist may bind its Connect endpoint to\.



*Type:*
submodule



*Default:*

```nix
{ }
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/spotify-soloist\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/spotify-soloist.nix)



## heywoodlh\.nixos\.spotify-soloist\.ports\.from



First TCP port of the allowed range\.



*Type:*
16 bit unsigned integer; between 0 and 65535 (both inclusive)



*Default:*

```nix
32768
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/spotify-soloist\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/spotify-soloist.nix)



## heywoodlh\.nixos\.spotify-soloist\.ports\.to



Last TCP port of the allowed range\.



*Type:*
16 bit unsigned integer; between 0 and 65535 (both inclusive)



*Default:*

```nix
60999
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/spotify-soloist\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/spotify-soloist.nix)



## heywoodlh\.nixos\.spotifyd\.enable



Enable Spotify Connect playback through spotifyd\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/spotifyd\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/spotifyd.nix)



## heywoodlh\.nixos\.spotifyd\.ports



Network ports used for Spotify Connect discovery\.



*Type:*
submodule



*Default:*

```nix
{ }
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/spotifyd\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/spotifyd.nix)



## heywoodlh\.nixos\.spotifyd\.ports\.mdns



UDP port used for mDNS service advertisement\.



*Type:*
16 bit unsigned integer; between 0 and 65535 (both inclusive)



*Default:*

```nix
5353
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/spotifyd\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/spotifyd.nix)



## heywoodlh\.nixos\.spotifyd\.ports\.zeroconf



TCP port used for Spotify Connect discovery\.



*Type:*
16 bit unsigned integer; between 0 and 65535 (both inclusive)



*Default:*

```nix
1234
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/spotifyd\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/spotifyd.nix)



## heywoodlh\.nixos\.steam-deck\.enable



Enable heywoodlh Steam Deck configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/steam-deck\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/steam-deck.nix)



## heywoodlh\.nixos\.steam-deck\.user



User for heywoodlh configuration\.



*Type:*
string



*Default:*

```nix
"heywoodlh"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/steam-deck\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/steam-deck.nix)



## heywoodlh\.nixos\.sunshine\.enable



Enable heywoodlh sunshine configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/sunshine\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/sunshine.nix)



## heywoodlh\.nixos\.sunshine\.dynamic



Automatically adjust resolution based on the connecting client’s resolution\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/sunshine\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/sunshine.nix)



## heywoodlh\.nixos\.sunshine\.extraConfig



Extra settings for Sunshine to be placed in ` services.sunshine.settings `\.



*Type:*
attribute set



*Default:*

```nix
{ }
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/sunshine\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/sunshine.nix)



## heywoodlh\.nixos\.sunshine\.user



User for heywoodlh configuration\.



*Type:*
string



*Default:*

```nix
"heywoodlh"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/sunshine\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/sunshine.nix)



## heywoodlh\.nixos\.tailscaleAcceptDns



Force tailscaled accept-dns (true enables MagicDNS); null keeps the module default\.



*Type:*
null or boolean



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/defaults\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/defaults.nix)



## heywoodlh\.nixos\.tether\.enable



Enable Tether iPhone integration, reachable only over Tailscale\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/tether\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/tether.nix)



## heywoodlh\.nixos\.tether\.package



Tether package to use\.



*Type:*
package



*Default:*

```nix
tether.packages.${system}.default
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/tether\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/tether.nix)



## heywoodlh\.nixos\.tether\.allowedAddresses



Tailscale addresses allowed to reach tetherd; all other tailnet peers are refused\.



*Type:*
list of string



*Default:*

```nix
[ ]
```



*Example:*

```nix
[
  "100.65.159.82"
]
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/tether\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/tether.nix)



## heywoodlh\.nixos\.tether\.bluetooth



Enable Tether’s Bluetooth integration for messages, notifications and calls\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/tether\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/tether.nix)



## heywoodlh\.nixos\.tor\.enable



Enable heywoodlh Tor client configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/tor\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/tor.nix)



## heywoodlh\.nixos\.tor\.entryNodes



Entry node countries\. Set to US for speed (but less privacy)\.



*Type:*
string



*Default:*

```nix
"{US} StrictNodes 1"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/tor\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/tor.nix)



## heywoodlh\.nixos\.tor\.exitNodes



Exit node countries\. Set to US for speed (but less privacy)\.



*Type:*
string



*Default:*

```nix
"{US} StrictNodes 1"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/tor\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/tor.nix)



## heywoodlh\.nixos\.tv\.enable



Enable heywoodlh TV configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/tv\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/tv.nix)



## heywoodlh\.nixos\.tv\.remote



Enable Makima configuration for Air Mouse Remote MX3 Pro\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/tv\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/tv.nix)



## heywoodlh\.nixos\.tv\.user



User for heywoodlh configuration\.



*Type:*
string



*Default:*

```nix
"heywoodlh"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/tv\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/tv.nix)



## heywoodlh\.nixos\.vmware-workstation



Enable heywoodlh VMWare host configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/vmware-workstation\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/vmware-workstation.nix)



## heywoodlh\.nixos\.wayvnc\.enable



Expose a Wayland session over VNC with TLS and password authentication\.
The password is read from ` passwordFile `; the service is skipped until it exists\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc.nix)



## heywoodlh\.nixos\.wayvnc\.address



Address wayvnc listens on\.



*Type:*
string



*Default:*

```nix
"127.0.0.1"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc.nix)



## heywoodlh\.nixos\.wayvnc\.after



Units the service starts after\.



*Type:*
list of string



*Default:*

```nix
[ ]
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc.nix)



## heywoodlh\.nixos\.wayvnc\.displayFile



File publishing the Wayland display name to capture\. When unset, the first Wayland
socket in ` runtimeDir ` is used\.



*Type:*
null or string



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc.nix)



## heywoodlh\.nixos\.wayvnc\.openFirewall



Allow ` port ` on the Tailscale interface\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc.nix)



## heywoodlh\.nixos\.wayvnc\.passwordFile



File containing the VNC password\.



*Type:*
string



*Default:*

```nix
"/opt/remote-desktop/password"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc.nix)



## heywoodlh\.nixos\.wayvnc\.port



Port wayvnc listens on\.



*Type:*
16 bit unsigned integer; between 0 and 65535 (both inclusive)



*Default:*

```nix
5900
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc.nix)



## heywoodlh\.nixos\.wayvnc\.requires



Units the service requires\.



*Type:*
list of string



*Default:*

```nix
[ ]
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc.nix)



## heywoodlh\.nixos\.wayvnc\.resizeBridge\.enable



Wrap wayvnc so a client-requested resize is forwarded to Selkies\.



*Type:*
boolean



*Default:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc.nix)



## heywoodlh\.nixos\.wayvnc\.resizeBridge\.selkiesPort



Selkies port the resize bridge talks to\.



*Type:*
16 bit unsigned integer; between 0 and 65535 (both inclusive)



*Default:*

```nix
8082
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc.nix)



## heywoodlh\.nixos\.wayvnc\.resizeBridge\.selkiesUser



Selkies basic-auth user the resize bridge authenticates as\.



*Type:*
string



*Default:*

```nix
config.heywoodlh.nixos.wayvnc.user
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc.nix)



## heywoodlh\.nixos\.wayvnc\.runtimeDir



` XDG_RUNTIME_DIR ` the service runs in\. Defaults to ` /run/user/<uid> `; set it to a
per-session directory when a headless session must not share the seat’s sockets\.



*Type:*
null or string



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc.nix)



## heywoodlh\.nixos\.wayvnc\.tlsHostname



Hostname in the generated certificate’s common name and subject alternative name\.



*Type:*
string



*Default:*

```nix
"${config.networking.hostName}.barn-banana.ts.net"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc.nix)



## heywoodlh\.nixos\.wayvnc\.uid



UID of the captured user\.



*Type:*
signed integer



*Default:*

```nix
config.heywoodlh.defaults.user.uid
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc.nix)



## heywoodlh\.nixos\.wayvnc\.user



User whose session is captured\.



*Type:*
string



*Default:*

```nix
config.heywoodlh.defaults.user.name
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/wayvnc.nix)



## heywoodlh\.rayhunter\.enable



Enable heywoodlh rayhunter ntfy reverse proxy configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/rayhunter\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/rayhunter.nix)



## heywoodlh\.rayhunter\.interface



RayHunter USB interface name\.



*Type:*
string



*Default:*

```nix
""
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/rayhunter\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/rayhunter.nix)



## heywoodlh\.rayhunter\.ntfy



NTFY URL to proxy\.



*Type:*
string



*Default:*

```nix
""
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/rayhunter\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/rayhunter.nix)



## heywoodlh\.rayhunter\.port



Reverse proxy port\.



*Type:*
signed integer



*Default:*

```nix
6767
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/rayhunter\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/rayhunter.nix)



## heywoodlh\.rayhunter\.user



User to run the reverse proxy\.



*Type:*
string



*Default:*

```nix
"rayhunter"
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/rayhunter\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/rayhunter.nix)



## heywoodlh\.server



Enable heywoodlh server configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/server\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/server.nix)



## heywoodlh\.sshd\.enable



Enable heywoodlh ssh configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/sshd\.nix](/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/sshd.nix)



## heywoodlh\.sshd\.cloudflare\.enable



Accept Cloudflare Access short-lived certificates from the browser SSH terminal\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/sshd\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/sshd.nix)



## heywoodlh\.sshd\.cloudflare\.ca



Cloudflare SSH CA public key for the Access application, from Zero Trust → Access
controls → Service credentials → SSH\.



*Type:*
null or strings concatenated with “\\n”



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/sshd\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/sshd.nix)



## heywoodlh\.sshd\.cloudflare\.tmuxSession



Put browser logins straight into this tmux session, creating it when it is absent\.



*Type:*
null or string



*Default:*

```nix
null
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/sshd\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/sshd.nix)



## heywoodlh\.sshd\.duo



Allow Duo approval when an SSH key is unavailable\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/sshd\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/sshd.nix)



## heywoodlh\.sshd\.mfa



Require an SSH key and Duo approval\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/sshd\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/sshd.nix)



## heywoodlh\.sshd\.tailscale



Restrict SSH to Tailscale\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/sshd\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/sshd.nix)



## heywoodlh\.stylix\.enable



Enable heywoodlh Stylix configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/stylix\.nix](/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/stylix.nix)



## heywoodlh\.stylix\.theme



Stylix theme\.



*Type:*
string



*Default:*

```nix
"catppuccin-macchiato"
```

*Declared by:*
 - [/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/stylix\.nix](/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/stylix.nix)



## heywoodlh\.stylix\.username



Username to apply home-manager configs to\.



*Type:*
string



*Default:*

```nix
"heywoodlh"
```

*Declared by:*
 - [/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/stylix\.nix](/nix/store/dd89axm538b3s5r3ws802yg7j14fhr9g-source/base/stylix.nix)



## heywoodlh\.umbriel\.enable



Whether to enable the Umbriel Wayland compositor\.



*Type:*
boolean



*Default:*

```nix
false
```



*Example:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/umbriel\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/umbriel.nix)



## heywoodlh\.vm



Enable heywoodlh virtual machine configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/vm\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/vm.nix)



## heywoodlh\.workstation



Enable heywoodlh workstation configuration\.



*Type:*
boolean



*Default:*

```nix
false
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/workstation\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/nixos/modules/workstation.nix)



## programs\.search-tui\.enable



Whether to enable search-tui, a terminal client for web and code search engines\.



*Type:*
boolean



*Default:*

```nix
false
```



*Example:*

```nix
true
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/search-tui\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/search-tui.nix)



## programs\.search-tui\.package



The search-tui package to install\.



*Type:*
package



*Default:*

```nix
search-tui.packages.${pkgs.stdenv.hostPlatform.system}.default
```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/search-tui\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/search-tui.nix)



## programs\.search-tui\.settings



Configuration written to ` $XDG_CONFIG_HOME/search-tui/config.toml `\.
Every key of the TOML config file is supported; run
` search --example-config ` for a documented example\.

Do not put secrets here (they would end up in the Nix store); use the
` *_command `, ` *_file ` or ` *_env ` variants of ` api_key `, ` token `,
` password ` and ` cx ` instead\.



*Type:*
TOML value



*Default:*

```nix
{ }
```



*Example:*

```nix
{
  default_engine = "kagi";
  default_code_engine = "github";
  results = 15;
  browser = "firefox";
  low_power = false;
  summary.sentences = 4;
  ui = {
    layout = "auto";
    theme = "tokyo-night";
    colors.accent = "#7aa2f7";
  };
  keys = {
    open = [ "o" "enter" ];
    details = [ "l" "right" "space" ];
  };
  bangs = {
    nw = "https://wiki.nixos.org/w/index.php?search={query}";
  };
  engines = {
    kagi.token_file = "~/.config/kagi/session-token";
    github.token_command = "gh auth token";
    work = {
      type = "gitlab";
      base_url = "https://gitlab.example.com";
      token_command = "pass show work/gitlab";
      bangs = [ "work" ];
    };
  };
}

```

*Declared by:*
 - [https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/search-tui\.nix](https://tangled.org/heywoodlh.io/nixos-configs/blob/main/home/modules/search-tui.nix)


