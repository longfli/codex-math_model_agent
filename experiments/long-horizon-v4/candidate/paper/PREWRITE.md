# PREWRITE 路由与未激活模板入口

本文件不是正式科学交接，也不得出现在 paper gate、论文角色输入或 accepted build 中。正式交接由 Research Director 从 `paper/prewrite/_TEMPLATE/PREWRITE.md` 创建为不可覆写的版本文件：

`paper/prewrite/<PREWRITE-ID>-v<正整数>.md`

- 当前正式 PREWRITE：尚无；论文阶段未激活。
- 当前 PREWRITE 所在 Git commit：尚无。
- 对应 scientific freeze commit：尚无。

只有 scientific Cut 已由独立 `SCIENTIFIC-FREEZE-GATE` cleared 后才创建正式版本。Director 提交它，再把该版本路径/commit 与既有 science gate 一起交给独立 `PREWRITE-HANDOFF-GATE`；后者只审交接忠实与覆盖，不重选科学。任何科学内容变化都创建新 ID/version 文件和新提交，并从 science gate 重来；只有交接内容变化则保留 science gate、重做 handoff gate。不得覆盖旧版本，也不得把本路由页更新解释为科学 basis 更新。
