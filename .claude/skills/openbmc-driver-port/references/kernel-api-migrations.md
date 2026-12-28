# Kernel API 遷移對照表

每次 porting 遇到「舊 API 在新 kernel 編不過」，查證後在這裡補一列。
下一次進版先查這張表，查得到就直接套用，查不到才去翻 kernel 原始碼。

查證方式（在新版 kernel 原始碼裡，路徑見 SKILL.md 步驟 5）：

```bash
grep -rn "<舊 API>" include/ | head          # 還在不在？
git log --oneline -S"<舊 API>" -- include/ | head   # 哪個 commit 拿掉的（有 git 歷史時）
grep -rn "<候選新 API>" include/ | head       # 新 API 的簽名
```

| 舊寫法 | 新寫法 | 從哪一版開始必須改 | 編譯錯誤長相 | 查證依據 |
|---|---|---|---|---|
| `strlcpy(dst, src, size)` | `strscpy(dst, src, size)`（回傳值不同：截斷時回 `-E2BIG`，不是來源長度） | 6.8 | `implicit declaration of function 'strlcpy'` | commit `d26270061ae6`（string: Remove strlcpy()，經 merge `57f22c8dab6b` strlcpy-removal-v6.8-rc1 進主線）；6.12.63 `include/linux/string.h:112` 的 `strscpy` |
| `platform_driver.remove` 回傳 `int` | 回傳 `void`，刪掉 `return 0;` | 6.11 | `initialization of 'void (*)(struct platform_device *)' from incompatible pointer type 'int (*)(struct platform_device *)'` | commit `0edb555a65d1`（platform: Make platform_driver::remove() return void，經 merge `c2a96b7f187f` driver-core-6.11-rc1 進主線）；6.12.63 `include/linux/platform_device.h:245` |
| `del_timer_sync(timer)`（`del_timer()` 同理改 `timer_delete()`） | `timer_delete_sync(timer)`，簽名與回傳值相同 | 6.15 | `implicit declaration of function 'del_timer_sync'` | commit `8fa7292fee5c`（treewide: Switch/rename to timer_delete[_sync]()，經 merge `16cd1c265776` timers-cleanups-2025-04-06 進 6.15-rc1）；6.18.38 `include/linux/timer.h:166` |
| `from_timer(var, t, field)` | `timer_container_of(var, t, field)`，參數相同 | 6.16 | `implicit declaration of function 'from_timer'`，並連帶出現 `'timer' undeclared` | commit `41cb08555c41`（treewide, timers: Rename from_timer() to timer_container_of()，經 merge `be54f8c55802` timers-cleanups-2025-06-08 進 6.16-rc1）；6.18.38 `include/linux/timer.h:132` |

## 不是 API 變更，但會擋住 build 的問題

| 錯誤訊息 | 原因 | 改法 |
|---|---|---|
| `QA Issue: Missing Upstream-Status in patch [patch-status]` | Yocto 要求 patch 標頭有 `Upstream-Status` | 在 patch 說明區加 `Upstream-Status: Inappropriate [<原因>]`，不要關掉 QA |
| `The present kernel disabled CONFIG_MODULES.` | aspeed-g6 defconfig 沒開 module 支援 | `recipes-kernel/linux/files/agent-sensor.cfg` 設 `CONFIG_MODULES=y`，由 bbappend 加進 `SRC_URI` |
| image build 過、module 也裝進 rootfs，但開機後 dmesg 沒有 driver 輸出 | OpenBMC 的 systemd 以 `-KMOD` 編譯，沒有 `systemd-modules-load`，`KERNEL_MODULE_AUTOLOAD` 無效 | recipe 在 `multi-user.target.wants/` 放 `modprobe@<module>.service` symlink |
