#!/usr/bin/env python3
import argparse
import hashlib
import json
import os
import re
import shutil
import socket
import subprocess
import sys
import tempfile
from datetime import datetime, timezone

DEFAULT_HOST = os.environ.get("MODSYNC_REMOTE_HOST", "mods.barn-banana.ts.net")
DEFAULT_PORT = os.environ.get("MODSYNC_REMOTE_PORT", "2022")
DEFAULT_USER = os.environ.get("MODSYNC_REMOTE_USER", "mods")
DEFAULT_PATTERNS = [
    "mods/",
    "~mods/",
    "Mods/",
    "Content/Paks/~mods/",
    "*.asi",
    "dinput8.dll",
    "dsound.dll",
    "winmm.dll",
    "version.dll",
    "dxgi.dll",
    "d3d11.dll",
    "xinput1_3.dll",
    "bink2w64.dll",
]
MANIFEST = ".modsync"
ENV_FILE = ".env"
MTIME_TOLERANCE = 2
CONNECT_TIMEOUT = 10
RCLONE_FLAGS = ["--contimeout", "15s", "--timeout", "120s", "--low-level-retries", "2"]


def rclone_binary():
    configured = os.environ.get("MODSYNC_RCLONE")
    if configured:
        return configured
    found = shutil.which("rclone")
    if not found:
        sys.exit("modsync: rclone not found (set MODSYNC_RCLONE)")
    return found


def ssh_key():
    configured = os.environ.get("MODSYNC_SSH_KEY")
    if configured:
        return os.path.expanduser(configured)
    for name in ("id_ed25519", "id_ecdsa", "id_rsa"):
        candidate = os.path.expanduser(os.path.join("~/.ssh", name))
        if os.path.exists(candidate):
            return candidate
    return None


def remote(path=""):
    key = ssh_key()
    options = [
        f"host={DEFAULT_HOST}",
        f"port={DEFAULT_PORT}",
        f"user={DEFAULT_USER}",
    ]
    options.append(f"key_file={key}" if key else "key_use_agent=true")
    return ":sftp," + ",".join(options) + ":/" + path.lstrip("/")


def slug(value):
    cleaned = re.sub(r"[^a-z0-9._-]+", "-", value.strip().lower())
    return re.sub(r"-{2,}", "-", cleaned).strip("-") or "game"


def run(args, stdin_data=None, capture=True):
    try:
        result = subprocess.run(
            args,
            input=stdin_data,
            capture_output=capture,
            text=True,
        )
    except OSError as error:
        sys.exit(f"modsync: failed to run {args[0]}: {error}")
    return result


def check_hub():
    try:
        with socket.create_connection((DEFAULT_HOST, int(DEFAULT_PORT)), timeout=CONNECT_TIMEOUT):
            return
    except OSError as error:
        sys.exit(
            f"modsync: cannot reach the hub at {DEFAULT_HOST}:{DEFAULT_PORT} ({error})\n"
            "modsync: check the hub is running and that the tailnet ACL allows this port"
        )


def rclone(args, stdin_data=None, allow_fail=False, stream=False):
    result = run([rclone_binary(), *RCLONE_FLAGS, *args], stdin_data=stdin_data, capture=not stream)
    if result.returncode != 0 and not allow_fail:
        if result.stderr:
            sys.stderr.write(result.stderr)
        sys.exit(f"modsync: rclone {' '.join(args)} failed with exit {result.returncode}")
    return result


def read_manifest(path):
    try:
        with open(os.path.join(path, MANIFEST), "r", encoding="utf-8") as handle:
            lines = handle.read().splitlines()
    except OSError:
        return None
    entries = [line.strip() for line in lines if line.strip() and not line.strip().startswith("#")]
    return entries or None


def effective_patterns(patterns):
    resolved = list(patterns or DEFAULT_PATTERNS)
    if ENV_FILE not in resolved:
        resolved.append(ENV_FILE)
    return resolved


def filter_file(directory, patterns):
    rules = []
    for pattern in patterns:
        entry = pattern.strip().lstrip("/")
        if not entry or entry.startswith("#"):
            continue
        if entry.endswith("/"):
            rules.append(f"+ /{entry}**")
        elif entry.endswith("/**"):
            rules.append(f"+ /{entry}")
        else:
            rules.append(f"+ /{entry}")
    rules.append("- **")
    handle = tempfile.NamedTemporaryFile("w", suffix=".rclone-filter", delete=False, dir=directory)
    handle.write("\n".join(rules) + "\n")
    handle.close()
    return handle.name


def parse_mtime(value):
    if not value:
        return 0.0
    try:
        return datetime.fromisoformat(value.replace("Z", "+00:00")).timestamp()
    except ValueError:
        return 0.0


def listing(root, filters, missing_ok=False):
    result = rclone(
        ["lsjson", "-R", "--files-only", "--no-mimetype", "--filter-from", filters, root],
        allow_fail=missing_ok,
    )
    if result.returncode != 0:
        return {}
    try:
        entries = json.loads(result.stdout or "[]")
    except ValueError:
        return {}
    return {
        entry["Path"]: {"size": entry.get("Size", 0), "mtime": parse_mtime(entry.get("ModTime"))}
        for entry in entries
    }


def local_md5(path):
    digest = hashlib.md5()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def remote_md5(path):
    result = rclone(["md5sum", path], allow_fail=True)
    if result.returncode != 0 or not result.stdout.strip():
        result = rclone(["md5sum", "--download", path], allow_fail=True)
    if result.returncode != 0 or not result.stdout.strip():
        return None
    return result.stdout.split()[0]


def conflicts(local_root, remote_root, local_files, remote_files):
    found = []
    for path in sorted(set(local_files) & set(remote_files)):
        local_entry = local_files[path]
        remote_entry = remote_files[path]
        if local_entry["size"] != remote_entry["size"]:
            found.append((path, "size differs", local_entry["size"], remote_entry["size"]))
        elif abs(local_entry["mtime"] - remote_entry["mtime"]) > MTIME_TOLERANCE:
            local_hash = local_md5(os.path.join(local_root, path))
            remote_hash = remote_md5(remote(remote_root + "/" + path))
            if remote_hash and local_hash != remote_hash:
                found.append((path, "content differs", local_entry["size"], remote_entry["size"]))
    return found


def report_conflicts(found):
    sys.stdout.flush()
    print(f"modsync: {len(found)} conflicting file(s):", file=sys.stderr)
    for path, reason, local_size, remote_size in found:
        print(f"  {path}  ({reason}: local {local_size} B, hub {remote_size} B)", file=sys.stderr)
    print("modsync: nothing transferred. Re-run with --force to overwrite.", file=sys.stderr)


def summarize(changes, prefix):
    added = [path for path, state in changes if state == "new"]
    updated = [path for path, state in changes if state == "changed"]
    removed = [path for path, state in changes if state == "removed"]
    print(f"{prefix}: {len(added)} new, {len(updated)} updated, {len(removed)} removed")
    for label, paths in (("new", added), ("updated", updated), ("removed", removed)):
        for path in paths[:40]:
            print(f"  {label}: {path}")
        if len(paths) > 40:
            print(f"  {label}: ... {len(paths) - 40} more")


def diff(local_files, remote_files, pulling=False):
    changes = []
    for path in sorted(set(local_files) | set(remote_files)):
        if path not in remote_files:
            changes.append((path, "removed" if pulling else "new"))
        elif path not in local_files:
            changes.append((path, "new" if pulling else "removed"))
        elif (
            local_files[path]["size"] != remote_files[path]["size"]
            or abs(local_files[path]["mtime"] - remote_files[path]["mtime"]) > MTIME_TOLERANCE
        ):
            changes.append((path, "changed"))
    return changes


def resolve(args, create=False):
    path = os.path.abspath(args.path or os.getcwd())
    if not os.path.isdir(path):
        if create:
            os.makedirs(path, exist_ok=True)
            print(f"modsync: created {path}")
        else:
            sys.exit(f"modsync: {path} is not a directory")
    game = slug(args.game) if args.game else slug(os.path.basename(path.rstrip("/")))
    return path, game


def upload_manifest(directory, game, patterns):
    body = "\n".join(patterns) + "\n"
    rclone(["rcat", remote(f"{game}/manifest")], stdin_data=body)
    local = os.path.join(directory, MANIFEST)
    if not os.path.exists(local):
        with open(local, "w", encoding="utf-8") as handle:
            handle.write(body)
        print(f"modsync: wrote {local}")


def upload_meta(game, patterns):
    meta = {
        "title": game.replace("-", " ").title(),
        "updated": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "source_host": socket.gethostname(),
        "manifest": patterns,
    }
    rclone(["rcat", remote(f"{game}/meta.json")], stdin_data=json.dumps(meta, indent=2) + "\n")


def cmd_list(args):
    result = rclone(["lsf", "--dirs-only", remote("")])
    games = sorted(line.strip() for line in result.stdout.splitlines() if line.strip())
    if not games:
        print("no games on the hub yet")
        return 0
    print(f"{DEFAULT_HOST}:{DEFAULT_PORT}")
    for game in games:
        print(f"  {game}")
    return 0


def cmd_status(args):
    directory, game = resolve(args)
    patterns = effective_patterns(read_manifest(directory))
    filters = filter_file(directory, patterns)
    try:
        local_files = listing(directory, filters)
        remote_files = listing(remote(f"{game}/files"), filters, missing_ok=True)
        summarize(diff(local_files, remote_files), f"{game} vs hub")
        found = conflicts(directory, f"{game}/files", local_files, remote_files)
        if found:
            report_conflicts(found)
            return 2
    finally:
        os.unlink(filters)
    return 0


def cmd_push(args):
    directory, game = resolve(args)
    patterns = effective_patterns(read_manifest(directory))
    filters = filter_file(directory, patterns)
    try:
        local_files = listing(directory, filters)
        remote_files = listing(remote(f"{game}/files"), filters, missing_ok=True)
        if not local_files and remote_files and not args.force:
            sys.exit(
                f"modsync: no mod files matched in {directory}; refusing to empty the hub copy. "
                "Check the manifest or pass --force."
            )
        found = conflicts(directory, f"{game}/files", local_files, remote_files)
        if found and not args.force:
            report_conflicts(found)
            return 2
        summarize(diff(local_files, remote_files), f"{game}: local -> hub")
        verb = "copy" if args.no_delete else "sync"
        rclone(
            [verb, "-P", "--filter-from", filters, directory, remote(f"{game}/files")]
            + (["--dry-run"] if args.dry_run else []),
            stream=True,
        )
        if not args.dry_run:
            upload_manifest(directory, game, patterns)
            upload_meta(game, patterns)
        print(f"modsync: {len(local_files)} file(s) on the hub at {DEFAULT_HOST}:{DEFAULT_PORT}/{game}")
    finally:
        os.unlink(filters)
    return 0


def hub_games():
    result = rclone(["lsf", "--dirs-only", remote("")], allow_fail=True)
    return [line.strip().rstrip("/") for line in result.stdout.splitlines() if line.strip()]


def cmd_pull(args):
    directory = os.path.abspath(args.path or os.getcwd())
    game = slug(args.game) if args.game else slug(os.path.basename(directory.rstrip("/")))
    if not args.game:
        available = hub_games()
        if game not in available:
            hint = ", ".join(available) if available else "none"
            sys.exit(f"modsync: '{game}' is not on the hub (available: {hint}); pass the game name")
    if not os.path.isdir(directory):
        os.makedirs(directory, exist_ok=True)
        print(f"modsync: created {directory}")
    local_manifest = read_manifest(directory)
    remote_manifest = rclone(["cat", remote(f"{game}/manifest")], allow_fail=True)
    hub_patterns = None
    if remote_manifest.returncode == 0 and remote_manifest.stdout.strip():
        hub_patterns = [
            line.strip()
            for line in remote_manifest.stdout.splitlines()
            if line.strip() and not line.strip().startswith("#")
        ]
    patterns = effective_patterns(local_manifest or hub_patterns)
    if hub_patterns is None and local_manifest is None:
        print("modsync: no manifest on the hub; using built-in defaults", file=sys.stderr)
    filters = filter_file(directory, patterns)
    try:
        local_files = listing(directory, filters)
        remote_files = listing(remote(f"{game}/files"), filters, missing_ok=True)
        if not remote_files:
            sys.exit(f"modsync: no files on the hub for {game}")
        found = conflicts(directory, f"{game}/files", local_files, remote_files)
        if found and not args.force:
            report_conflicts(found)
            return 2
        summarize(diff(local_files, remote_files, pulling=True), f"{game}: hub -> local")
        verb = "sync" if args.delete else "copy"
        rclone(
            [verb, "-P", "--filter-from", filters, remote(f"{game}/files"), directory]
            + (["--dry-run"] if args.dry_run else []),
            stream=True,
        )
        if not args.dry_run:
            local = os.path.join(directory, MANIFEST)
            if not os.path.exists(local):
                with open(local, "w", encoding="utf-8") as handle:
                    handle.write("\n".join(patterns) + "\n")
                print(f"modsync: wrote {local}")
        if ENV_FILE in remote_files and not args.dry_run:
            print(f"modsync: pulled {ENV_FILE}; source it from Steam launch options with:")
            print("  sh -c 'set -a; . ./.env; set +a; exec \"$@\"' sh %command%")
        print(f"modsync: {len(remote_files)} file(s) pulled into {directory}")
    finally:
        os.unlink(filters)
    return 0


def cmd_init(args):
    directory, game = resolve(args, create=True)
    target = os.path.join(directory, MANIFEST)
    if os.path.exists(target) and not args.force:
        sys.exit(f"modsync: {target} already exists (use --force to rewrite)")
    body = [
        "# Paths relative to the game directory that belong to mods.",
        "# Directories recurse; globs are allowed. Only these paths are ever synced.",
        f"# {ENV_FILE} is always synced in addition to these paths.",
        *DEFAULT_PATTERNS,
    ]
    with open(target, "w", encoding="utf-8") as handle:
        handle.write("\n".join(body) + "\n")
    print(f"modsync: wrote {target} for game '{game}'")
    print("modsync: edit it if the mods live elsewhere, then run: modsync push " + game)
    return 0


def main():
    parser = argparse.ArgumentParser(
        prog="modsync",
        description="Push or pull only a game's mod files through the modsync hub.",
    )
    parser.add_argument("--version", action="version", version="modsync")
    subparsers = parser.add_subparsers(dest="command", required=True)

    def common(sub, delete_flags=False):
        sub.add_argument("game", nargs="?", help="hub name for the game (default: derived from the directory)")
        sub.add_argument("--path", help="game directory to work from (default: $PWD)")
        sub.add_argument("--force", action="store_true", help="overwrite conflicting files")
        sub.add_argument("--dry-run", action="store_true", help="show what would transfer")

    subparsers.add_parser("list", help="list games on the hub").set_defaults(func=cmd_list)

    push = subparsers.add_parser("push", help="local -> hub")
    common(push)
    push.add_argument("--no-delete", action="store_true", help="never delete files on the hub")
    push.set_defaults(func=cmd_push)

    pull = subparsers.add_parser("pull", help="hub -> local")
    common(pull)
    pull.add_argument("--delete", action="store_true", help="delete local mod files missing from the hub")
    pull.set_defaults(func=cmd_pull)

    status = subparsers.add_parser("status", help="show changes and conflicts without transferring")
    status.add_argument("game", nargs="?")
    status.add_argument("--path")
    status.set_defaults(func=cmd_status, force=False, dry_run=True)

    init = subparsers.add_parser("init", help="write a starter .modsync manifest")
    init.add_argument("game", nargs="?")
    init.add_argument("--path")
    init.add_argument("--force", action="store_true")
    init.set_defaults(func=cmd_init)

    args = parser.parse_args()
    if args.command != "init":
        check_hub()
    return args.func(args)


if __name__ == "__main__":
    sys.exit(main())
