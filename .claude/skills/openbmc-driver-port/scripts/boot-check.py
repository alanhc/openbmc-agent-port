#!/usr/bin/env python3
"""Boot an OpenBMC evb-ast2600 image in QEMU and check dmesg for expected lines.

usage: boot-check.py <image.static.mtd> <log-file> <expect> [<expect> ...]
exit 0 when every <expect> substring appears in `dmesg`, 1 otherwise.
"""
import shutil
import subprocess
import sys
import tempfile

import pexpect

LOGIN_PROMPT = r"login:"
SHELL_PROMPT = r"root@[\w-]+:~# "
USER, PASSWORD = "root", "0penBmc"


def main():
    if len(sys.argv) < 4:
        sys.exit(__doc__)
    image, log_path, expects = sys.argv[1], sys.argv[2], sys.argv[3:]

    # QEMU 會寫入 flash 映像，複製一份避免弄髒 deploy 目錄
    work = tempfile.mkdtemp(prefix="bootcheck-")
    mtd = shutil.copy(image, f"{work}/flash.mtd")

    cmd = (
        "qemu-system-arm -M ast2600-evb -m 1G -nographic "
        f"-drive file={mtd},if=mtd,format=raw "
        "-net nic -net user"
    )
    print(f"$ {cmd}")
    with open(log_path, "w") as log:
        child = pexpect.spawn(cmd, encoding="utf-8", timeout=600, logfile=log)
        try:
            child.expect(LOGIN_PROMPT)
            child.sendline(USER)
            child.expect("Password:")
            child.sendline(PASSWORD)
            child.expect(SHELL_PROMPT)
            # 每行加上 "@@ " 前綴，才能和命令本身的回顯分開
            child.sendline("dmesg | grep agent-sensor | sed 's/^/@@ /'")
            child.expect(SHELL_PROMPT)
            dmesg = "\n".join(
                line[3:] for line in child.before.splitlines()
                if line.startswith("@@ ")
            )
        finally:
            child.terminate(force=True)
            shutil.rmtree(work, ignore_errors=True)

    print("---- dmesg | grep agent-sensor ----")
    print(dmesg.strip())
    print("-----------------------------------")
    missing = [e for e in expects if e not in dmesg]
    for e in expects:
        print(("MISS " if e in missing else "OK   ") + e)
    sys.exit(1 if missing else 0)


if __name__ == "__main__":
    main()
