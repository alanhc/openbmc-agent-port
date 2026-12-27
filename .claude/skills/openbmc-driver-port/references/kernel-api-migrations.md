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
