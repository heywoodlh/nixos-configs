{pkgs, ...}:
pkgs.writeShellScriptBin "modsync" ''
  export MODSYNC_RCLONE="${pkgs.rclone}/bin/rclone"
  exec ${pkgs.python3}/bin/python3 ${./modsync/modsync.py} "$@"
''
