#!/bin/bash
# usage: prepare-worktree.sh <spec.yaml>
# 依 spec 的 openbmc_commit 建立 ~/agent-port/openbmc-<version> worktree，
# 並印出這一版的 kernel 版本與 Yocto series，供後續步驟使用。
set -euo pipefail
SPEC=${1:?usage: prepare-worktree.sh <spec.yaml>}
ROOT=${AGENT_PORT_ROOT:-$HOME/agent-port}
UPSTREAM=${OPENBMC_REPO:-$HOME/openbmc}

V=$(awk '/^version:/{print $2}' "$SPEC")
C=$(awk '/^openbmc_commit:/{print $2}' "$SPEC")
WT="$ROOT/openbmc-$V"

[ -d "$WT" ] || git -C "$UPSTREAM" worktree add -q --detach "$WT" "$C"
[ "$(git -C "$WT" rev-parse --short=10 HEAD)" = "$C" ] ||
    { echo "worktree $WT 不在 $C" >&2; exit 1; }

KREC="$WT/meta-aspeed/recipes-kernel/linux/linux-aspeed_git.bb"
echo "version=$V"
echo "worktree=$WT"
echo "kbranch=$(sed -n 's/^KBRANCH ?= "\(.*\)"/\1/p' "$KREC")"
echo "linux_version=$(sed -n 's/^LINUX_VERSION ?= "\(.*\)"/\1/p' "$KREC")"
echo "yocto_series=$(sed -n 's/^LAYERSERIES_COMPAT_core = "\(.*\)"/\1/p' "$WT/meta/conf/layer.conf")"
