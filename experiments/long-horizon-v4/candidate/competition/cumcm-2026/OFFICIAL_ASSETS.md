# 官方格式资产与自制母版边界

- `official/format2025.doc` 是从项目既有官方输入中逐字节复制的 2025 年 Word 格式文件，只作格式溯源，不由 Agent 修改，也不作为 2026 年官方 LaTeX 模板宣称。
- 官方 2026 格式入口由 `submission-profile.json` 保存。比赛前必须人工核对官网是否更新规则、格式或附件，并据此替换 profile。
- `template/` 是项目自制、可替换的 XeLaTeX 母版，不是官方资产。其 `main.tex` 只固定版式与输入接口，不固定通用正文栏目；每个隔离 Run 在工作副本中编辑摘要、分章 `paper/sections/*.tex`、仅含章节输入的 `paper/body.tex`、披露和参考文献，不得回写本目录。
- 2025 Word 原件只在确需人工核对版式时读取；不把二进制原件加载进科学角色上下文。

当前原件来源：`experiments/pilot-001/input/official/extracted/format2025.doc`。
