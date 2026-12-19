"""Run Executor against an isolated SwiftPM package and disposable signing keychain."""
import os
from pathlib import Path
import re
import shlex
import shutil
import signal
import subprocess
import sys
import tempfile
import uuid

ROOT = Path(__file__).resolve().parent
EXECUTOR = Path(os.environ.get("EXECUTOR_BIN", ROOT / "../../../.build/release/executor")).resolve()
SECURITY = "/usr/bin/security"
MATCH = ["AWS_ACCESS_KEY_ID", "AWS_SECRET_ACCESS_KEY", "AWS_REGION", "AWS_BUCKET_NAME",
         "AWS_S3_ENDPOINT", "TEAM_APPLE_ID", "ENCRYPTION_SECRET", "P12_PASSWORD"]
APPLE = ["APP_STORE_CONNECT_API_KEY_ISSUER_ID", "APP_STORE_CONNECT_API_KEY_KEY_ID",
         "APP_STORE_CONNECT_API_KEY_KEY", "APP_STORE_CONNECT_API_KEY_IS_KEY_CONTENT_BASE64"]


def environment(keys=()):
    keep = ["PATH", "HOME", "USER", "TMPDIR", "LANG", "DEVELOPER_DIR", *keys]
    return {key: os.environ[key] for key in keep if key in os.environ}


def search_list():
    raw = subprocess.check_output([SECURITY, "list-keychains", "-d", "user"], text=True)
    paths = shlex.split(raw)
    if not paths or any(not Path(path).is_absolute() for path in paths):
        sys.exit("Cannot read the user keychain search list.")
    return paths


def select(paths):
    subprocess.run([SECURITY, "list-keychains", "-d", "user", "-s", *paths], check=True)
    if search_list() != paths:
        sys.exit("Could not verify the keychain search list.")


def interrupt(signum, frame):
    raise SystemExit(128 + signum)


def main(build, version):
    if not re.fullmatch(r"[0-9]+", build) or not re.fullmatch(r"[0-9]+(\.[0-9]+){2}", version):
        sys.exit("Use a numeric build number and a version like 1.0.0.")
    missing = [key for key in MATCH + APPLE if not os.environ.get(key)]
    if missing:
        sys.exit("Missing settings in .env: " + ", ".join(missing))
    if sys.platform != "darwin" or not EXECUTOR.is_file():
        sys.exit("Run mise run setup on macOS with Xcode installed.")
    for tool in ["notarytool", "stapler", "swift"]:
        subprocess.run(["xcrun", "--find", tool], check=True, stdout=subprocess.DEVNULL)

    output = ROOT / ".deploy"
    output.mkdir(mode=0o700, exist_ok=True)
    stage = Path(tempfile.mkdtemp(prefix=f"{version}-{build}-", dir=output))
    shutil.copyfile(ROOT / "Package.swift", stage / "Package.swift")
    shutil.copytree(ROOT / "Sources", stage / "Sources")
    print(f"Working directory: {stage}", flush=True)

    original = search_list()
    name = "executor-notary-" + uuid.uuid4().hex
    keychain = Path.home() / "Library/Keychains" / (name + ".keychain-db")
    team = os.environ["TEAM_APPLE_ID"]
    signal.signal(signal.SIGTERM, interrupt)
    signal.signal(signal.SIGHUP, interrupt)
    try:
        with tempfile.TemporaryDirectory(dir=stage) as assets:
            subprocess.run([
                EXECUTOR, "security", "match", "certs", "remote-storage",
                "--team-id", team, "--type", "Notary", "--platform", "macOS",
                "--keychain", name, "--directory", assets
            ], cwd=stage, env=dict(environment(MATCH), KEYCHAIN_PASSWORD=uuid.uuid4().hex), check=True)
        identities = subprocess.check_output(
            [SECURITY, "find-identity", "-v", "-p", "basic", keychain], text=True)
        for role in ["Application", "Installer"]:
            matches = [line for line in identities.splitlines() if f"Developer ID {role}:" in line]
            if len(matches) != 1 or f"({team})" not in matches[0]:
                sys.exit(f"Expected one valid Developer ID {role} identity for the configured team.")
        # The SPM deploy command discovers both identities via the user search list.
        select([str(keychain), *original])
        # Keep the stage private, but make the installed executable usable by every user.
        os.umask(0o022)
        subprocess.run([
            EXECUTOR, "deploy", "notarize", "spm", build, version, "--scheme", "notary-hello",
            "--credentials-source", "apple-developer-token", "--deploy-type", "pkg",
            "--bundle-id", "fr.intech-consulting.fixture", "--export-archive-path", stage
        ], cwd=stage, env=environment(APPLE), check=True)
    finally:
        try:
            if search_list() != original:
                select(original)
        finally:
            if keychain.exists():
                subprocess.run([SECURITY, "delete-keychain", keychain], check=True)
    pkg = stage / "exports/notary-hello.pkg"
    subprocess.run(["bash", ROOT / "verify.sh", pkg], env=environment(), check=True)
    print(f"Installer: {pkg}")


if __name__ == "__main__":
    try:
        main(*sys.argv[1:])
    except subprocess.CalledProcessError as error:
        sys.exit(f"{Path(error.cmd[0]).name} failed with status {error.returncode}.")
