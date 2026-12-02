"""验证无系统文件的 chroot 中，双栈回环探测能够收到响应。"""

import os
from pathlib import Path
import shutil
import socket
import subprocess
import sys
import tempfile


def run(root, *args, unprivileged=False):
    def enter_chroot():
        os.chroot(root)
        os.chdir("/")
        if unprivileged:
            os.setgroups([])
            os.setgid(65534)
            os.setuid(65534)

    result = subprocess.run(
        ["/traceroute", *args], env={"LC_ALL": "C"}, preexec_fn=enter_chroot,
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=10,
    )
    if result.returncode != 0:
        raise SystemExit(f"{result.args}: exit {result.returncode}\n{result.stdout}")
    return result.stdout


def check_probe(root, af, address, *options, unprivileged=False):
    output = run(root, af, "-n", "-m", "1", "-q", "1", "-w", "2", *options, address,
                 unprivileged=unprivileged)
    # traceroute 在探测超时（*）时也可能以 0 退出，必须确认第一跳地址和 RTT。
    hops = [line.split() for line in output.splitlines()[1:] if line.strip()]
    if len(hops) != 1 or hops[0][:2] != ["1", address] or hops[0][-1] != "ms":
        raise SystemExit(f"{af} {options or 'UDP'} {address}: 未收到预期的第一跳响应\n{output}")
    print(f"PASS {af} {' '.join(options) or 'UDP (UID 65534)'}: {output.splitlines()[-1].strip()}")


with tempfile.TemporaryDirectory(prefix="traceroute-test-") as temporary:
    root = Path(temporary)
    root.chmod(0o755)
    shutil.copy2(sys.argv[1], root / "traceroute")
    expected = f"Modern traceroute for Linux, version {sys.argv[2]}"
    output = run(root, "--version")
    if output.splitlines()[:1] != [expected]:
        raise SystemExit(f"版本不符，预期 {expected!r}，实际输出：\n{output}")
    print(f"PASS {expected}")

    for af, family, address in (("-4", socket.AF_INET, "127.0.0.1"), ("-6", socket.AF_INET6, "::1")):
        check_probe(root, af, address, unprivileged=True)
        check_probe(root, af, address, "-I", "-O", "raw")
        with socket.socket(family, socket.SOCK_STREAM) as listener:
            listener.bind((address, 0))
            listener.listen()
            check_probe(root, af, address, "-T", "-p", str(listener.getsockname()[1]))
