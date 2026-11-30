import shlex

CHECK = "@check@"
SAMPLE = "@sample@"


def alice(cmd, timeout=900):
    return machine.succeed("su - alice -c " + shlex.quote(cmd) + " 2>&1", timeout=timeout)


machine.wait_for_unit("multi-user.target")
machine.wait_until_succeeds("curl -sfI https://release.lean-lang.org >/dev/null", timeout=120)

with subtest("elan installs a toolchain"):
    alice("elan default stable")
    assert "Lean (version 4." in alice("lean --version")

with subtest("lake builds a program, and the program runs"):
    alice("lake new hello && cd hello && lake build")
    assert alice("hello/.lake/build/bin/hello").strip() == "Hello, world!"

with subtest("neovim shows goals, results and hover with the placed configuration"):
    alice(f"mkdir samples && cp {SAMPLE} samples/sample.lean")
    print(alice(f"cd samples && SAMPLES=$PWD nvim --headless -c 'luafile {CHECK}'"))

with subtest("a Mathlib project gets its toolchain and the prebuilt library"):
    alice("lake new maths math", timeout=3600)
    alice(
        "printf 'import Mathlib.Tactic\\n\\nexample : (2 : ℝ) + 2 = 4 := by norm_num\\n' > maths/Maths/Basic.lean"
    )
    alice("cd maths && lake build Maths", timeout=1800)
