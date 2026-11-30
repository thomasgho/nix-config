import json
import os
import shlex
import time
from collections import Counter

from PIL import Image

RUN = "/run/user/1000"
SSH_KEY = "@sshPrivateKey@"
ANSI_CHECK = "@ansiCheck@"
UV_PYTHON = "@uvPython@"
CONFIG = "@config@"
THEME, MODE = "@defaultTheme@", "@defaultMode@"
OTHER_THEME = "gruvbox"
OTHER_MODE = "dark" if MODE == "light" else "light"
ENV = (
    f"export XDG_RUNTIME_DIR={RUN} WAYLAND_DISPLAY=wayland-1 "
    f"DBUS_SESSION_BUS_ADDRESS=unix:path={RUN}/bus "
    f"NIRI_SOCKET=$(ls {RUN}/niri.*.sock 2>/dev/null | head -1); "
)


def alice(cmd, m=None, check=False):
    m = m or desk
    rc, out = m.execute("su - alice -c " + shlex.quote(ENV + cmd) + " 2>&1")
    if check and rc != 0:
        raise AssertionError(f"failed ({rc}): {cmd}\n{out}")
    return out


def wait_for(what, fn, timeout=30, interval=0.2):
    start = time.time()
    while True:
        try:
            value = fn()
        except (ValueError, LookupError):
            value = None
        if value:
            return time.time() - start
        if time.time() - start > timeout:
            raise TimeoutError(f"timed out after {timeout}s waiting for {what}")
        time.sleep(interval)


def put(m, path, body):
    m.succeed(
        f"mkdir -p $(dirname {path}) && cat > {path} <<'EOS'\n{body}\nEOS\nchmod 755 {path}; chown -R alice $(dirname {path})"
    )


def palette(name, mode):
    return json.loads(alice(f"cat ~/.local/share/theme/rendered/{name}/{mode}/palette.json"))


def shot(name):
    desk.screenshot(name)
    image = Image.open(os.path.join(str(desk.out_dir), name + ".png")).convert("RGB")
    return Counter(image.get_flattened_data() if hasattr(image, "get_flattened_data") else image.getdata())


def px(counter, colour):
    h = colour.lstrip("#")
    return counter.get(tuple(int(h[i : i + 2], 16) for i in (0, 2, 4)), 0)


def wait_pixels(name, colour, at_least, timeout=20):
    start = time.time()
    while True:
        counter = shot(name)
        if px(counter, colour) >= at_least:
            return counter
        if time.time() - start > timeout:
            raise AssertionError(f"{name}: expected >= {at_least} px of {colour}, got {px(counter, colour)}")
        time.sleep(0.3)


def window_id(title):
    for w in json.loads(alice("niri msg --json windows")):
        if w["title"] == title:
            return w["id"]
    return None


def socks():
    return sorted(alice(f"ls {RUN}/kitty-* 2>/dev/null").split())


def kat(sock, args):
    return alice(f"kitten @ --to unix:{sock} {args}")


def kitty_windows(sock):
    return [w["id"] for osw in json.loads(kat(sock, "ls")) for tab in osw["tabs"] for w in tab["windows"]]


def kitty_matches(sock, wid, pal):
    out = kat(sock, f"get-colors --match id:{wid}")
    c = {l.split()[0]: l.split()[1] for l in out.splitlines() if len(l.split()) == 2}
    return c.get("background") == pal["slots"][0] and all(
        c.get(f"color{i}") == pal["slots"][i] for i in range(22)
    )


def all_kitty_match(pal):
    return all(kitty_matches(s, w, pal) for s in socks() for w in kitty_windows(s))


def spawn_kitty():
    before = set(socks())
    alice("niri msg action spawn -- kitty")
    wait_for("new kitty socket", lambda: set(socks()) - before, 60)
    sock = min(set(socks()) - before)
    wait_for("kitty answering", lambda: kitty_windows(sock), 30)
    return sock


def launch(sock, title, cmd):
    kat(sock, f"launch --type=os-window --os-window-title {title} {cmd} >/dev/null")


start_all()
desk.wait_for_unit("multi-user.target")
desk.wait_until_succeeds(f"ls {RUN}/niri.*.sock", timeout=240)
# What niri-session does when niri is started by the greeter.
alice(
    "systemctl --user set-environment WAYLAND_DISPLAY=wayland-1 XDG_CURRENT_DESKTOP=niri "
    "XDG_SESSION_TYPE=wayland NIRI_SOCKET=$NIRI_SOCKET; "
    "dbus-update-activation-environment WAYLAND_DISPLAY=wayland-1 XDG_CURRENT_DESKTOP=niri XDG_SESSION_TYPE=wayland; "
    "systemctl --user start test-graphical-session"
)
wait_for("noctalia", lambda: alice("noctalia msg theme-mode-get").strip() in ("dark", "light"), 180)

with subtest("the session renders in the default theme"):
    k1 = spawn_kitty()
    start = palette(THEME, MODE)
    wait_for("default theme", lambda: alice("theme current").strip() == f"{THEME} {MODE}", 30)
    counter = wait_pixels("session", start["base16"]["base0D"], 1000, 40)
    assert px(counter, start["base16"]["base00"]) > 50000, "terminal background missing"
    assert "config is valid" in alice("niri validate 2>&1")

with subtest("theme set switches niri, Noctalia and every kitty window"):
    kat(k1, "launch --type=os-window --os-window-title second >/dev/null")
    k2 = spawn_kitty()
    assert sum(len(kitty_windows(s)) for s in socks()) >= 3
    target = palette(OTHER_THEME, MODE)
    alice(f"theme set {OTHER_THEME}", check=True)
    wait_for("kitty windows", lambda: all_kitty_match(target), 20)
    counter = wait_pixels("theme-set", target["base16"]["base0D"], 1000, 20)
    assert px(counter, start["base16"]["base0D"]) == 0, "old border colour still on screen"
    assert alice("noctalia msg color-scheme-get").strip() == f"custom {OTHER_THEME}"

with subtest("theme mode switches light and dark through Noctalia"):
    target = palette(OTHER_THEME, OTHER_MODE)
    alice(f"theme mode {OTHER_MODE}", check=True)
    wait_for("mode", lambda: alice("theme current").strip() == f"{OTHER_THEME} {OTHER_MODE}", 20)
    wait_for("kitty windows", lambda: all_kitty_match(target), 20)
    wait_pixels("theme-mode", target["base16"]["base00"], 50000, 20)
    assert alice("dconf read /org/gnome/desktop/interface/color-scheme").strip() == f"'prefer-{OTHER_MODE}'"
    assert alice("ls ~/.config/kitty").split() == ["kitty.conf"]

with subtest("kitty cannot be driven through the terminal"):
    desk.succeed(f"install -D -m 600 -o alice {SSH_KEY} /home/alice/.ssh/id_ecdsa")
    remote.wait_for_unit("sshd.service")
    alice("ssh -o BatchMode=yes remote true", check=True)
    put(
        desk,
        "/home/alice/t/local.sh",
        "env -u KITTY_LISTEN_ON timeout --foreground 20 kitten @ ls > ~/local.txt 2>&1; echo rc=$? >> ~/local.txt; touch ~/local.done",
    )
    put(
        desk,
        "/home/alice/t/far.sh",
        "ssh -t remote 'timeout --foreground 20 kitten @ ls > far.txt 2>&1; echo rc=$? >> far.txt; touch far.done'",
    )
    launch(k1, "rc-local", "sh /home/alice/t/local.sh")
    wait_for("local attempt", lambda: "local.done" in alice("ls ~"), 60)
    launch(k1, "rc-far", "sh /home/alice/t/far.sh")
    wait_for("remote attempt", lambda: "far.done" in alice("ls ~", m=remote), 90)
    assert "rc=0" not in alice("cat ~/local.txt")
    assert "rc=0" not in alice("cat ~/far.txt", m=remote)
    assert alice(f"stat -c %a {RUN}").strip() == "700"

with subtest("terminal programs use only the palette"):
    put(
        desk,
        "/home/alice/t/repo.sh",
        """
mkdir -p ~/repo && cd ~/repo && git init -q . && git config user.email a@b && git config user.name a
printf 'def f(x):\\n    return x + 1  # comment\\nprint(f"{f(2)}")\\n' > a.py; git add a.py; git commit -qm one
printf 'def f(x, y=2):\\n    return x + y  # changed\\nprint(f"{f(2)}")\\nimport os\\n' > a.py
printf '# Title\\n\\n- [ ] task\\n\\n> [!note] hi\\n\\n`code` and **bold**\\n' > note.md
""",
    )
    alice("sh /home/alice/t/repo.sh", check=True)
    check = f"cd ~/repo && {ANSI_CHECK}"
    cases = {
        "bat": "3 '' -- bat --color=always --paging=never a.py",
        "delta": "3 '' -- sh -c 'git diff'",
        "fzf": "3 '\\x1b' -- bash -ic 'ls /etc | fzf'",
        "lazygit": "6 q -- lazygit",
        "yazi": "5 q -- yazi /etc",
        "bottom": "5 q -- btm",
        "lsd": "3 '' -- lsd -la --color=always --icon=always /etc",
        "markdown": "3 '' -- yazi-md-render 80 note.md",
        "nvim": "6 ':qa!\\r' -- nvim a.py",
    }
    failures = []
    for app, rest in cases.items():
        result = json.loads(alice(f"{check} {app} {rest}").strip().splitlines()[-1])
        print("PALETTE", json.dumps(result))
        if not result["theme_only"] or result["bytes"] < 100:
            failures.append(result)
    assert not failures, failures

with subtest("a replaced command is the replacement at the prompt and itself in other code"):
    assert alice("bash -ic 'ls --version' 2>/dev/null").startswith("lsd")
    assert "GNU" in alice("bash -ic 'f() { ls --version; }; f' 2>/dev/null")
    assert "git" in alice("bash -ic '_comp_load git && complete -p git' 2>/dev/null")
    launch(k1, "kitten-ssh", "bash -ic 'type -t ssh > ~/ssh.txt; ssh remote true; echo rc=$? >> ~/ssh.txt'")
    wait_for("ssh from kitty", lambda: "rc=" in alice("cat ~/ssh.txt"), 60)
    assert alice("cat ~/ssh.txt").split() == ["function", "rc=0"]

with subtest("Python comes from uv, and a CPython it downloads runs"):
    assert alice("bash -ic 'type -P python python3' 2>/dev/null").strip() == ""
    alice(f"mkdir ~/py && tar -xzf {UV_PYTHON} -C ~/py", check=True)
    alice("cd ~/repo && uv venv --offline --python ~/py/python/bin/python3", check=True)
    out = alice("cd ~/repo && .venv/bin/python -c 'import ssl, sqlite3, zlib; print(ssl.OPENSSL_VERSION)'")
    assert "OpenSSL" in out, out

with subtest("secrets are decrypted for the account only"):
    assert alice("bash -lc 'echo $TEST_TOKEN'").strip() == "from-sops"
    assert alice("stat -L -c '%U %a' ~/.profile.local").strip() == "alice 400"
    assert alice("bash -lc 'cat $OPENCODE_CONFIG'").strip() == "{}"
    assert desk.succeed("readlink -f /home/alice/.profile.local").startswith("/run/secrets")

with subtest("neovim starts cleanly from the placed configuration"):
    for m in (desk, remote):
        out = alice("nvim --headless '+lua io.stdout:write(vim.v.errmsg)' +qa 2>&1; echo rc=$?", m=m).strip()
        assert out == "rc=0", out

with subtest("rnvim attaches the local interface to neovim on the remote"):
    launch(k1, "rnvim", "rnvim remote")
    sock = f"{RUN}/nvim.sock"
    wait_for(
        "remote server",
        lambda: (
            alice(f"nvim --headless --server {sock} --remote-expr 'len(nvim_list_uis())'", m=remote).strip()
            == "1"
        ),
        60,
    )
    assert alice(f"nvim --headless --server {sock} --remote-expr 'hostname()'", m=remote).strip() == "remote"
    assert alice(f"stat -c %a {RUN}", m=remote).strip() == "700"

with subtest("a yank to the + register under rnvim reaches the local clipboard"):
    alice(f"nvim --headless --server {sock} --remote-expr \"setreg('+', 'from the remote')\"", m=remote)
    wait_for("the clipboard", lambda: alice("wl-paste -n").strip() == "from the remote", 15)

with subtest("yazi previews markdown and binary files"):
    alice("head -c 64 /dev/urandom > ~/repo/blob.bin")
    for name, expected in (("note.md", "Title"), ("blob.bin", "00000030")):
        alice(f"cd ~/repo && tmux new-session -d -x 150 -y 30 'yazi {name}'", check=True)
        wait_for(
            f"preview of {name}", lambda expected=expected: expected in alice("tmux capture-pane -p"), 20
        )
        alice("tmux kill-server")

with subtest("files open in the programs named in defaults.toml"):
    assert alice("xdg-mime query default text/markdown").strip() == "kitty-open.desktop"
    assert alice("xdg-mime query default inode/directory").strip() == "kitty-open.desktop"
    assert alice("xdg-mime query default image/png").strip() == "org.gnome.Loupe.desktop"
    desk.succeed("test -e /run/current-system/sw/share/applications/org.gnome.Loupe.desktop")

with subtest("no program wrote into the checkout"):
    desk.succeed(f"diff -r {CONFIG} /home/alice/nix-config/config")

with subtest("an edit in the checkout takes effect at once; generated files are read-only"):
    alice("printf '\\nworkspace \"livetest\"\\n' >> ~/nix-config/config/niri/config.kdl")
    wait_for("live edit", lambda: "livetest" in alice("niri msg workspaces"), 15)
    fragment = alice("readlink -f ~/.local/state/theme/current/niri.kdl").strip()
    assert fragment.startswith("/nix/store/"), fragment

with subtest("the recovery entry uses the configuration of the last rebuild, not the checkout"):
    link = "readlink -f /home/alice/.config/niri/config.kdl"
    assert desk.succeed(link).startswith("/home/alice/nix-config/")
    desk.succeed("/run/current-system/specialisation/recovery/bin/switch-to-configuration test")
    assert desk.succeed(link).startswith("/nix/store/")
    desk.succeed("/run/booted-system/bin/switch-to-configuration test")
    assert desk.succeed(link).startswith("/home/alice/nix-config/")
