#!/bin/bash
# usage: source obmc-env.sh <version>
# 進入 ~/agent-port/openbmc-<version> 的 build 環境：
# 共用 downloads／sstate、開 rm_work，並把 meta-agentdemo 加進 bblayers。
V=${1:?usage: source obmc-env.sh <version>}
ROOT=${AGENT_PORT_ROOT:-$HOME/agent-port}
cd "$ROOT/openbmc-$V" || return 1
. ./setup evb-ast2600 build/evb-ast2600 >/dev/null || return 1
if ! grep -q "agent-port lab" conf/local.conf; then
cat >> conf/local.conf <<EOC

# --- agent-port lab ---
DL_DIR = "$ROOT/cache/downloads"
SSTATE_DIR = "$ROOT/cache/sstate"
INHERIT += "rm_work"
BB_NUMBER_THREADS = "24"
PARALLEL_MAKE = "-j 24"
EOC
fi
# Host 相容性：Ubuntu 24.04 的 GNU tar 1.35 會呼叫 openat2()，pseudo 1.9.3 之前不認得，
# 所有 do_package 都會失敗（"got *at() syscall for unknown directory"）。
# 遇到舊版 pseudo 就釘到 1.9.8（patch 清單相同，只換 SRCREV）。
if grep -q '^PV = "1.9.0+git"' ../../meta/recipes-devtools/pseudo/pseudo_git.bb 2>/dev/null &&
   ! grep -q "pseudo host fix" conf/local.conf; then
cat >> conf/local.conf <<'EOC'
# --- pseudo host fix (openat2) ---
SRCREV:pn-pseudo-native = "823895ba708c63f6ae4dcbfc266210f26c02c698"
PV:pn-pseudo-native = "1.9.8"
EOC
fi
grep -q meta-agentdemo conf/bblayers.conf ||
    bitbake-layers add-layer "$ROOT/meta-agentdemo" >/dev/null
