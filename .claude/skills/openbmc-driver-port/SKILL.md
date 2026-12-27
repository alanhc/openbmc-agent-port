---
name: openbmc-driver-port
description: 把 meta-agentdemo 的 agent-sensor driver、DTS patch 與 layer 設定 port 到新版 OpenBMC（新 kernel、新 Yocto series），並在 QEMU 開機驗證 dmesg。使用時機：拿到新的 specs/<version>.yaml，或使用者說「進版」「port 到 vN」。
---

# OpenBMC driver 進版 porting

輸入：一份 `specs/<version>.yaml`（目標 OpenBMC commit、driver rev、DT node 內容、預期 kmsg）。
輸出：layer 已改好並 commit、QEMU 驗證通過、`reports/<version>.md` 報告。

所有路徑相對於 layer 根目錄（`meta-agentdemo/`）。`S=.claude/skills/openbmc-driver-port/scripts`。

## 規則

- **所有 bitbake／驗證指令都透過 `$S/run.sh <version> '<指令>'` 執行**，它會記到 `reports/<version>.cmdlog`，報告的指令清單從這裡產生。讀檔、grep、編輯不用經過它。
- 只改 `meta-agentdemo/` 裡的檔案。不要改 OpenBMC worktree、不要改 kernel 原始碼。
- bitbake 常常超過 10 分鐘。**一律用 Bash 工具的背景執行（`run_in_background`）跑 `run.sh`**，等完成通知再看結果；不要用前景執行等到 timeout。等待期間可以先讀 kernel 原始碼、準備下一步的修改。
- 同一個版本同時只能有一個 bitbake 在跑（BitBake 會鎖住 build 目錄）。前一個還沒結束就不要再開新的。
- 編譯錯誤一次只修一類，修完就重編，不要一次猜很多改法。
- 不要為了讓 build 過而關掉 warning、加 `-Wno-*`、或用 `#if LINUX_VERSION_CODE` 讓舊寫法繼續存在。目標是乾淨地改成新 kernel 的寫法。

## 步驟

### 1. 讀規格、比對差異

讀 `specs/<version>.yaml`，再讀目前 layer 對應的上一版 spec（`git describe --tags --abbrev=0` 取得目前版本），列出：
- driver rev 的變化
- DT 屬性的新增、刪除、改名、改值
- 預期 kmsg 的變化

### 2. 準備 worktree，取得版本資訊

```bash
$S/prepare-worktree.sh specs/<version>.yaml
```

記下輸出的 `linux_version` 和 `yocto_series`。

### 3. Layer 相容性

若 `yocto_series` 不在 `conf/layer.conf` 的 `LAYERSERIES_COMPAT_agentdemo` 裡，改成新的 series。
接著檢查 recipe 語法是否還被新版 Yocto 接受：

```bash
$S/run.sh <version> 'bitbake -p'
```

有 parse error 就依錯誤訊息改 recipe（例如變數改名），直到 parse 通過。

### 4. 更新 DTS patch

依 spec 的 `dt:` 改寫 `recipes-kernel/linux/files/0001-*.patch` 裡的 `agent-sensor` node，**同時更新 hunk header 的行數**（`@@ -a,b +c,d @@` 的 `d`）與 diffstat。然後確認 patch 套得上新 kernel：

```bash
$S/run.sh <version> 'bitbake linux-aspeed -c patch'
```

套不上時，到 `~/agent-port/openbmc-<version>/build/evb-ast2600/tmp/work-shared/evb-ast2600/kernel-source/arch/arm/boot/dts/aspeed/aspeed-ast2600-evb.dts` 看新的 context，重寫 patch。

### 5. 更新 driver 並編譯

依 spec 改 `recipes-kernel/agent-sensor/files/agent-sensor.c`：`DRV_REV`、讀取的 DT 屬性、kmsg 格式與數值計算。kmsg 必須能產生 spec 的 `expect_kmsg` 每一行。

```bash
$S/run.sh <version> 'bitbake agent-sensor -c compile -f'
```

編不過時：
1. 先查 `references/kernel-api-migrations.md`，有對應的就照表改。
2. 表裡沒有，到 `~/agent-port/openbmc-<version>/build/evb-ast2600/tmp/work-shared/evb-ast2600/kernel-source/` 查證：舊 API 還在不在、新 API 的名稱和簽名是什麼（用 grep，有 git 歷史時加上 `git log -S`）。
3. 改好後**在對照表補一列**，「查證依據」寫你看到的檔案與行號或 commit。

### 6. Build image 並在 QEMU 驗證

```bash
$S/run.sh <version> 'bitbake obmc-phosphor-image'
$S/run.sh <version> '$SKILL_SCRIPTS/boot-check.py $BUILDDIR/tmp/deploy/images/evb-ast2600/obmc-phosphor-image-evb-ast2600.static.mtd $LAYER/reports/<version>-boot.log "<expect 1>" "<expect 2>"'
```

外層用單引號，`$SKILL_SCRIPTS`、`$BUILDDIR`、`$LAYER` 才會在 build 環境裡展開。`boot-check.py` 的 expect 參數逐字使用 spec 的 `expect_kmsg`。失敗就回到步驟 4 或 5。

### 7. 寫報告、commit

寫 `reports/<version>.md`，包含：
1. 版本資訊：OpenBMC commit、kernel 版本、Yocto series
2. 這一版的變更摘要：規格造成的變更、kernel API 造成的變更、Yocto 造成的變更，分開列
3. 完整指令：照 `reports/<version>.cmdlog` 的順序列出（含失敗的那幾次和結束碼），讓別人能照著重現
4. 每個編譯錯誤：錯誤訊息原文、原因、改法
5. `git diff` 摘要（driver、DTS patch、layer.conf）
6. 最終的 `agent-sensor.c` 全文與 DTS patch 全文
7. QEMU 驗證結果：`dmesg | grep agent-sensor` 的輸出

最後：

```bash
git add -A && git commit -m "<version>: port agent-sensor to OpenBMC <commit> (Linux <linux_version>)" && git tag <version>
```
