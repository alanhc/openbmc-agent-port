#!/bin/bash
# usage: run.sh <version> <command...>
# 在 <version> 的 OpenBMC build 環境裡執行一條指令，並把「指令、結束碼、耗時」
# 記到 reports/<version>.cmdlog。報告裡的「完整指令」就從這份紀錄產生。
V=${1:?usage: run.sh <version> <command...>}; shift
HERE=$(cd "$(dirname "$0")" && pwd)
LAYER=$(cd "$HERE/../../../.." && pwd)
LOG="$LAYER/reports/$V.cmdlog"
mkdir -p "$LAYER/reports"

start=$(date +%s)
(
    # 指令裡可用的變數：$LAYER（layer 根目錄）、$SKILL_SCRIPTS（本目錄）、
    # $BUILDDIR（由 OpenBMC setup 匯出，指令執行時的工作目錄）
    export LAYER SKILL_SCRIPTS="$HERE"
    source "$HERE/obmc-env.sh" "$V" || exit 1
    eval "$@"
)
rc=$?
printf '%s\t%s\t%ss\t%s\n' "$(date -Is)" "$rc" "$(( $(date +%s) - start ))" "$*" >> "$LOG"
exit $rc
