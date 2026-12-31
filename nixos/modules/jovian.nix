{
  inputs,
  ...
}: {
  # Jovian's aggregate module asserts NixOS >= 27.05; import its submodules so
  # 26.11 hosts keep the option definitions without that version assertion.
  imports = [
    (inputs.jovian-nixos + "/modules/decky-loader.nix")
    (inputs.jovian-nixos + "/modules/devices")
    (inputs.jovian-nixos + "/modules/hardware")
    (inputs.jovian-nixos + "/modules/jovian")
    (inputs.jovian-nixos + "/modules/steam")
    (inputs.jovian-nixos + "/modules/steamos")
  ];
}
