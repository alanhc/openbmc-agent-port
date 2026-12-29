# openbmc-agent-port

A minimal OpenBMC out-of-tree driver, ported across three real OpenBMC releases
(Linux 6.6 → 6.12 → 6.18) by an AI agent using a Claude Code skill — with no
human in the loop. Every version is verified by booting the image in QEMU and
checking `dmesg`.

Full write-up (Traditional Chinese), with every command and the driver source
for each version:
https://alanhc.github.io/til/docs/BMC/agent-skill-openbmc-driver-porting

## What's in here

This repository is a Yocto layer (`meta-agentdemo`) plus the skill that ports it.

```
conf/layer.conf
recipes-kernel/agent-sensor/        # the driver (platform driver + timer) and its recipe
recipes-kernel/linux/               # DTS patch adding the agent-sensor node, kernel config fragment
recipes-phosphor/images/            # installs the module into obmc-phosphor-image
specs/{v1,v2,v3}.yaml               # per-release requirements: OpenBMC commit, DT content, expected kmsg
reports/                            # what the agent produced for v2 and v3: report, command log, boot log
.claude/skills/openbmc-driver-port/
├── SKILL.md                        # the porting workflow (written in Traditional Chinese)
├── references/kernel-api-migrations.md   # API migration table the agent grows on every port
└── scripts/                        # env setup, worktree prep, command logger, QEMU boot check
```

## The history is the experiment

| Tag | OpenBMC | Linux | Yocto | Who wrote it |
|---|---|---|---|---|
| `v1` | `a8aeb80556` | 6.6.106 | walnascar | hand-written baseline (does **not** build — see below) |
| `v1.1` | `a8aeb80556` | 6.6.106 | walnascar | `v1` + three build/boot fixes the agent found while porting v2; driver unchanged |
| `v2` | `0d81f69fba` | 6.12.63 | walnascar | agent |
| `v3` | `ab101d8e06` | 6.18.38 | blacksail | agent |

```bash
git diff v1 v2 -- recipes-kernel     # what the agent changed for 6.12
git diff v2 v3 -- recipes-kernel     # what the agent changed for 6.18
```

What each port ran into:

- **v1 → v2**: `strlcpy()` removed (6.8); `platform_driver.remove` returns `void` (6.11);
  DT property renamed per spec. Plus three bugs in the baseline: missing
  `Upstream-Status` in the patch, `CONFIG_MODULES` off in the aspeed-g6 defconfig,
  and `KERNEL_MODULE_AUTOLOAD` silently doing nothing because OpenBMC's systemd is
  built without kmod (fixed with `modprobe@agent-sensor.service`).
- **v2 → v3**: `del_timer_sync()` removed (6.15); `from_timer()` renamed to
  `timer_container_of()` (6.16); `LAYERSERIES_COMPAT` moved to `blacksail`;
  new required DT property per spec.

## Running it

Tested on Ubuntu 24.04 with `qemu-system-arm` (machine `ast2600-evb`) and
`python3-pexpect`. The scripts expect this layout (override with
`AGENT_PORT_ROOT` and `OPENBMC_REPO`):

```
~/openbmc                      # upstream OpenBMC clone
~/agent-port/meta-agentdemo    # this repository
~/agent-port/openbmc-<ver>     # one worktree per release, created by prepare-worktree.sh
~/agent-port/cache/            # shared downloads/ and sstate/
```

```bash
sudo apt-get install -y chrpath lz4
# Ubuntu 24.04 blocks unprivileged user namespaces, which BitBake needs (resets on reboot)
sudo sysctl -w kernel.apparmor_restrict_unprivileged_userns=0

git clone https://github.com/openbmc/openbmc ~/openbmc
mkdir -p ~/agent-port/cache/{downloads,sstate}
git clone https://github.com/alanhc/openbmc-agent-port ~/agent-port/meta-agentdemo
cd ~/agent-port/meta-agentdemo
# start from v2 and let the agent port to v3 itself
git checkout -b my-port v2
git tag -d v3        # the agent tags its result as v3

claude -p "把這個 layer 進版到 specs/v3.yaml。照 openbmc-driver-port skill 的步驟全部做完，包含 QEMU 驗證、報告與 commit/tag。" \
  --allowedTools "Bash,Read,Edit,Write,Glob,Grep,Skill" \
  --output-format stream-json --verbose > agent-v3.jsonl
```

Each port takes roughly 80 minutes on a 28-core machine, most of it in
`bitbake obmc-phosphor-image`.

`obmc-env.sh` also pins `pseudo` to 1.9.8 on the older releases: Ubuntu 24.04's
GNU tar calls `openat2()`, which pseudo 1.9.0 doesn't understand, and every
`do_package` fails otherwise.

## Limitations

- The skill is written for this driver: machine, DTS path and image name are hard-coded.
- The driver touches no hardware, so QEMU boot is a complete check here; a real
  device driver needs real hardware or a QEMU device model.
- `remove()` is only compile-tested; the module is never unloaded in QEMU.

## License

- `recipes-kernel/agent-sensor/files/agent-sensor.c` and the DTS patch:
  GPL-2.0-only (see `LICENSES/GPL-2.0-only.txt`), as required for a Linux kernel module.
- Everything else (skill, scripts, recipes, specs, reports): MIT (see `LICENSE`).
