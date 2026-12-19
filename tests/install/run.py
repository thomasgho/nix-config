#!/usr/bin/env python3
"""test-install: follow docs/INSTALL.md using the blade configuration in a VM
(UEFI, an empty SATA disk, the installer on a USB stick) and check the
installed system. Needs KVM and the network.

INSTALL_LOG_DIR keeps the console transcripts; the disk image goes to TMPDIR
(default /var/tmp).
"""

import contextlib
import json
import os
import re
import shutil
import socket
import subprocess
import sys
import tempfile
import textwrap
import time
from pathlib import Path

import pexpect.fdpexpect

# Both are also typed as key presses. "@" sits on different keys of a UK and
# a US keyboard, so they only work if every prompt uses the same layout.
DISK_PASSPHRASE = "install test @ passphrase"
USER_PASSWORD = "install@test"

# Characters that are not their own key, as keys of a UK keyboard.
KEYS = {
    " ": ["spc"],
    "\n": ["ret"],
    "/": ["slash"],
    ">": ["shift", "dot"],
    "@": ["shift", "apostrophe"],
}

STATUS = re.compile(rb"<<rc=(\d+)>>")
ESCAPES = re.compile(r"\x1b\[[0-9;?]*[a-zA-Z]|\x1b[\]P].*?(\x07|\x1b\\)|\r")

# What the documented commands ask, and the answers.
CONFIRM = r"Type 'yes' to continue[^:\n]*: ?"
PASSPHRASE = r"Enter password for [^:\n]*: ?"
NEW_PASSWORD = r"New password: ?"
INSTALL_ANSWERS = [
    (CONFIRM, "yes"),
    (PASSPHRASE, DISK_PASSPHRASE),
    (NEW_PASSWORD, USER_PASSWORD),
    (r"Retype new password: ?", USER_PASSWORD),
]


def log(message):
    print(f"test-install: {message}", file=sys.stderr, flush=True)


class Failure(Exception):
    pass


class Qmp:
    """QEMU's control socket: key presses and screenshots."""

    def __init__(self, path):
        self.socket = socket.socket(socket.AF_UNIX)
        self.socket.connect(str(path))
        self.stream = self.socket.makefile("rwb")
        self.stream.readline()
        self.command("qmp_capabilities")

    def command(self, name, **arguments):
        request = {"execute": name, "arguments": arguments}
        self.stream.write(json.dumps(request).encode() + b"\n")
        self.stream.flush()
        while True:
            reply = json.loads(self.stream.readline())
            if "error" in reply:
                raise Failure(f"qemu refused {name}: {reply['error']['desc']}")
            if "return" in reply:
                return reply["return"]

    def type(self, text):
        for char in text:
            keys = [{"type": "qcode", "data": key} for key in KEYS.get(char, [char])]
            self.command("send-key", keys=keys)
            time.sleep(0.2)

    def screenshot(self, path):
        self.command("screendump", filename=str(path), format="png")


class Machine:
    """A running virtual machine: its serial console, keyboard and screen."""

    def __init__(self, name, work, logs, arguments):
        self.name = name
        self.logs = logs
        self.asked = []
        self.resources = contextlib.ExitStack()
        serial, control = work / f"{name}.serial", work / f"{name}.qmp"
        self.process = subprocess.Popen(
            [
                "qemu-system-x86_64",
                *arguments,
                *("-serial", f"unix:{serial},server=on,wait=off"),
                *("-qmp", f"unix:{control},server=on,wait=off"),
            ]
        )
        deadline = time.time() + 30
        while not (serial.exists() and control.exists()):
            if self.process.poll() is not None or time.time() > deadline:
                raise Failure(f"qemu did not start the {name} machine")
            time.sleep(0.1)
        self.socket = self.resources.enter_context(socket.socket(socket.AF_UNIX))
        self.socket.connect(str(serial))
        self.console = pexpect.fdpexpect.fdspawn(self.socket.fileno(), timeout=600)
        transcript = open(logs / f"{name}.console", "wb")  # noqa: SIM115
        self.console.logfile_read = self.resources.enter_context(transcript)
        self.qmp = Qmp(control)

    def __enter__(self):
        return self

    def __exit__(self, *error):
        if self.process.poll() is None:
            self.process.kill()
            self.process.wait()
        self.resources.close()

    def expect(self, pattern, timeout=600):
        self.console.expect(pattern, timeout=timeout)

    def send(self, text):
        self.console.sendline(text)

    def run(self, command, answers=(), timeout=600, check=True):
        """Type COMMAND at the shell, answer what it asks, return its output."""
        self.send(f'echo "<<out>>"; {command}; echo "<<rc=$?>>"')
        patterns = [STATUS] + [re.compile(question.encode()) for question, _ in answers]
        output = b""
        while True:
            index = self.console.expect(patterns, timeout=timeout)
            output += self.console.before
            if index == 0:
                break
            self.asked.append(answers[index - 1][0])
            self.send(answers[index - 1][1])
        status = int(self.console.match.group(1))
        # The shell echoes the command, quotes and all; its output starts
        # after the line that holds the marker alone.
        text = ESCAPES.sub("", output.decode(errors="replace"))
        text = re.split(r"^<<out>>$", text, flags=re.MULTILINE)[-1].strip()
        if check and status != 0:
            raise Failure(f"`{command}` failed with status {status}:\n{text}")
        return text

    def wait_for_screen(self, pattern, label, timeout=600):
        """Wait until the screen shows text matching PATTERN; keep the screenshot."""
        image = self.logs / f"{self.name}-{label}.png"
        deadline = time.time() + timeout
        while time.time() < deadline:
            self.qmp.screenshot(image)
            text = subprocess.run(["tesseract", image, "stdout"], capture_output=True, text=True, check=False)
            if re.search(pattern, text.stdout, re.IGNORECASE):
                return
            time.sleep(3)
        raise Failure(f"the screen of the {self.name} machine never showed /{pattern}/")

    def power_off(self, answers=()):
        """Power off, answering what sudo may ask."""
        self.send("sudo poweroff")
        questions = [re.compile(question.encode()) for question, _ in answers]
        # The console is read to its end: a machine that cannot write its
        # last messages does not finish shutting down.
        deadline = time.time() + 300
        while self.process.poll() is None:
            if time.time() > deadline:
                raise Failure(f"the {self.name} machine did not power off")
            index = self.console.expect([pexpect.EOF, pexpect.TIMEOUT, *questions], timeout=2)
            if index == 0:
                break
            if index >= 2:
                self.send(answers[index - 2][1])
        try:
            self.process.wait(60)
        except subprocess.TimeoutExpired as error:
            raise Failure(f"the {self.name} machine did not power off") from error


def documented_commands(document):
    """The commands of the install steps of INSTALL.md, in order."""
    section = document.split("\n## ", 1)[0]
    commands = []
    for block in re.findall(r"^[ \t]*```sh\n(.*?)^[ \t]*```", section, re.MULTILINE | re.DOTALL):
        text = textwrap.dedent(block).replace("\\\n", " ")
        commands += [" ".join(line.split()) for line in text.splitlines() if line.strip()]
    return commands


@contextlib.contextmanager
def served_repository(source, work):
    """Serve SOURCE with the reduced blade configuration over git and yield its URL."""
    served = work / "served"
    repo = served / "nix-config"
    shutil.copytree(source, repo, symlinks=True, ignore=shutil.ignore_patterns(".git"))
    subprocess.run(["chmod", "-R", "u+w", repo], check=True)
    blade = repo / "hosts/blade"
    (blade / "default.nix").rename(blade / "full.nix")
    shutil.copy(repo / "tests/install/host.nix", blade / "default.nix")

    def git(*arguments):
        identity = ["-c", "user.name=test-install", "-c", "user.email=test-install@localhost"]
        subprocess.run(["git", "-C", repo, *identity, *arguments], check=True)

    git("init", "--quiet", "--initial-branch=main")
    git("add", "--all")
    git("commit", "--quiet", "--message=The repository as the install test installs it")

    with socket.socket() as probe:
        probe.bind(("127.0.0.1", 0))
        port = probe.getsockname()[1]
    daemon = subprocess.Popen(
        [
            *("git", "daemon", "--reuseaddr", "--export-all"),
            *(f"--base-path={served}", "--listen=127.0.0.1", f"--port={port}", served),
        ]
    )
    try:
        # QEMU's user network reaches the host at 10.0.2.2.
        yield f"git://10.0.2.2:{port}/nix-config"
    finally:
        daemon.kill()
        daemon.wait()


def installer_boot(iso, work):
    """Kernel, initrd and kernel command line of the first boot entry of a NixOS installer image."""

    def extract(*files):
        subprocess.run(["bsdtar", "-xf", iso, "-C", work, *files], check=True)

    extract("isolinux/isolinux.cfg")
    menu = (work / "isolinux/isolinux.cfg").read_text()
    entry = {
        key: re.search(rf"^\s*{key} (.*)$", menu, re.MULTILINE).group(1).strip()
        for key in ("LINUX", "INITRD", "APPEND")
    }
    kernel, initrd = (os.path.normpath(entry[key]).lstrip("/") for key in ("LINUX", "INITRD"))
    extract(kernel, initrd)
    return work / kernel, work / initrd, entry["APPEND"]


def install(machine, commands, url):
    machine.expect(rb"nixos@nixos:~\]\$", timeout=900)
    machine.run("stty cols 250; sudo dmesg --console-off")
    machine.run("until curl -sfI https://cache.nixos.org >/dev/null; do sleep 2; done")
    for fact in machine.run("nix --version; lsblk -dno NAME,SIZE,TRAN").splitlines():
        log(f"installer: {fact}")

    for command in commands:
        log(f"$ {command}")
        machine.run(command.replace("<url>", url), INSTALL_ANSWERS, timeout=7200)

    for question, what in [
        (CONFIRM, "ask before erasing the disk"),
        (PASSPHRASE, "ask for a disk passphrase"),
        (NEW_PASSWORD, "ask for the account's password"),
    ]:
        if question not in machine.asked:
            raise Failure(f"the documented commands did not {what}")

    # The installer's screen must use the keyboard layout of the installed
    # system, or a password typed on it now is other keys later.
    machine.qmp.type("echo x@y > /tmp/keys\n")
    time.sleep(3)
    if "x@y" not in machine.run("cat /tmp/keys", check=False):
        raise Failure("the installer's screen does not use the keyboard layout of the installed system")

    machine.power_off()


def check_installed(machine, user, commands):
    """Unlock the disk, log in and check the system. Returns what failed."""
    failures = []
    sudo = [(rf"\[sudo\] password for {user}: ?", USER_PASSWORD)]

    def check(what, passed, evidence):
        print(f"{'ok  ' if passed else 'FAIL'}  {what}: {' | '.join(evidence.splitlines())}", flush=True)
        if not passed:
            failures.append(what)

    machine.wait_for_screen(r"passphrase", "passphrase")
    machine.qmp.type(DISK_PASSPHRASE + "\n")
    machine.expect(rb"login: ", timeout=900)
    check("the disk passphrase unlocks the disk", True, "asked on the screen, typed on its keyboard")

    machine.send(user)
    machine.expect(rb"Password: ")
    machine.send(USER_PASSWORD)
    machine.expect(rb"@[^\n]*\$ ", timeout=60)
    machine.run("stty cols 250")
    check("the account's password logs in", True, machine.run("id"))

    out = machine.run("findmnt -no SOURCE,FSTYPE /; lsblk -lno NAME,TYPE /dev/sda")
    check(
        "the root file system is encrypted", "/dev/mapper/crypted ext4" in out and "crypted crypt" in out, out
    )
    out = machine.run("command cat /etc/vconsole.conf")
    layout = re.search(r"loadkeys (\S+)", "\n".join(commands))
    check(
        "the installer was given the system's keyboard layout",
        bool(layout) and f"KEYMAP={layout[1]}" in out,
        out,
    )

    machine.wait_for_screen(r"niri-session", "greeter", timeout=120)
    out = machine.run("systemctl is-active greetd")
    check("the greeter is on the screen", out == "active", out)
    machine.qmp.type(f"{user}\n")
    time.sleep(3)
    machine.qmp.type(f"{USER_PASSWORD}\n")
    opened = f"journalctl -b -o cat -g 'greetd.*session opened for user {user}' | command grep -q ."
    machine.run(f"for _ in $(seq 30); do {opened} && break; sleep 2; done", check=False)
    out = machine.run(
        f"journalctl -b --no-pager -o cat -g 'greetd.*session opened for user {user}'", check=False
    )
    check("the greeter accepts the password", "session opened" in out, out)
    running = "pgrep -u $USER -f '[n]octalia' >/dev/null"
    out = machine.run(
        f"for _ in $(seq 30); do {running} && break; sleep 2; done;"
        f" systemctl --user is-active niri.service; {running} && echo noctalia",
        check=False,
    )
    if out.split() != ["active", "noctalia"]:
        out += "\n" + machine.run("journalctl --user -b --no-pager -o cat -u niri | tail -n 15", check=False)
    check("the greeter starts niri, which starts Noctalia", out.split() == ["active", "noctalia"], out)

    out = machine.run("systemctl is-system-running --wait; systemctl --failed --no-legend", check=False)
    check("no unit has failed", out == "running", out)
    out = machine.run(
        "systemctl --user is-system-running --wait; systemctl --user --failed --no-legend", check=False
    )
    check("no unit of the account has failed", out == "running", out)

    out = machine.run("stat -c '%U:%G' ~/nix-config ~/nix-config/.git; git -C ~/nix-config status --short")
    check("the repository is in the home directory", out.startswith(f"{user}:users\n{user}:users"), out)
    out = machine.run("readlink -f ~/.config/niri ~/.config/nvim ~/.bashrc")
    expected = [
        f"/home/{user}/nix-config/config/{path}" for path in ("niri", "nvim", "bash/home/bashrc.bash")
    ]
    check("configuration links into the repository", out.split() == expected, out)
    out = machine.run("alias rebuild")
    check("the rebuild alias names the repository", f"--flake /home/{user}/nix-config" in out, out)
    out = machine.run(
        "nix eval --raw ~/nix-config#nixosConfigurations.blade.config.system.build.toplevel.outPath"
        " 2>/dev/null; echo; readlink /run/current-system",
        timeout=3600,
    )
    check("the repository builds the system that is running", len(set(out.split())) == 1, out)
    out = machine.run(
        "sudo nixos-rebuild dry-build --flake ~/nix-config >/dev/null 2>&1 && echo evaluates",
        sudo,
        timeout=3600,
        check=False,
    )
    check(
        "root can rebuild from the repository", out.endswith("evaluates"), out.splitlines()[-1] if out else ""
    )

    out = machine.run("sudo stat -c '%a %U' /var/lib/nix-config/deploy.key", sudo)
    check("the deploy key is private", out.endswith("600 root"), out)
    out = machine.run(
        "nix path-info --sigs $(nix build --no-link --print-out-paths --impure --expr"
        ' \'derivation { name = "probe"; system = builtins.currentSystem; builder = "/bin/sh";'
        ' args = [ "-c" "echo probe > $out" ]; }\' 2>/dev/null)'
    )
    check("the Nix daemon signs what it builds", "nix-config-deploy-1:" in out, out)

    out = machine.run("swapon --noheadings --show=NAME")
    check("swap is on zram", out == "/dev/zram0", out)
    out = machine.run("systemctl is-active firewall sshd; ss -ltnH | wc -l", check=False)
    check("the firewall is on, sshd is off, nothing listens", out.split() == ["active", "inactive", "0"], out)
    out = machine.run("sudo passwd --status root", sudo)
    check("root has no password", out.split()[1:2] == ["L"], out)

    machine.power_off(sudo)
    return failures


def main():
    source, iso, user = (os.environ[name] for name in ("INSTALL_SOURCE", "INSTALL_ISO", "INSTALL_USER"))
    work = Path(tempfile.mkdtemp(prefix="test-install.", dir=os.environ.get("TMPDIR", "/var/tmp")))
    logs = Path(os.environ.get("INSTALL_LOG_DIR") or work / "logs")
    logs.mkdir(parents=True, exist_ok=True)
    started = time.time()

    try:
        commands = documented_commands(Path(source, "docs/INSTALL.md").read_text())
        kernel, initrd, command_line = installer_boot(iso, work)
        disk, firmware = work / "disk.qcow2", work / "firmware-variables"
        subprocess.run(["qemu-img", "create", "-q", "-f", "qcow2", disk, "64G"], check=True)
        shutil.copyfile(os.environ["OVMF_VARS"], firmware)
        hardware = [
            *("-machine", "q35,accel=kvm", "-cpu", "host", "-smp", "4", "-m", "6144"),
            *("-drive", f"if=pflash,format=raw,readonly=on,file={os.environ['OVMF_CODE']}"),
            *("-drive", f"if=pflash,format=raw,file={firmware}"),
            *("-drive", f"id=disk,if=none,format=qcow2,file={disk}"),
            *("-device", "ide-hd,drive=disk,bus=ide.0"),
            *("-netdev", "user,id=net0", "-device", "virtio-net-pci,netdev=net0"),
            *("-display", "none", "-vga", "std"),
        ]
        stick = [
            *("-drive", f"id=stick,if=none,format=raw,readonly=on,file={iso}"),
            *("-device", "qemu-xhci", "-device", "usb-storage,drive=stick"),
            *("-kernel", kernel, "-initrd", initrd),
            *("-append", f"{command_line} console=ttyS0,115200"),
        ]

        with served_repository(source, work) as url:
            log("booting the installer")
            with Machine("installer", work, logs, hardware + stick) as machine:
                install(machine, commands, url)
        log("booting the installed system")
        with Machine("installed", work, logs, hardware) as machine:
            failures = check_installed(machine, user, commands)
    except (Failure, pexpect.ExceptionPexpect) as error:
        failures = [str(error).splitlines()[0]]
        log(f"FAIL: {error}")
    finally:
        shutil.rmtree(work)

    minutes = (time.time() - started) / 60
    if failures:
        log(f"FAIL after {minutes:.0f} minutes: {'; '.join(failures)}")
        sys.exit(1)
    print(f"PASS: docs/INSTALL.md installs a working system ({minutes:.0f} minutes)")


if __name__ == "__main__":
    main()
