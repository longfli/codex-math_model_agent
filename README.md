# Mathematical Modeling Agent Framework

本发行包提供一个可恢复、Git 优先的数学建模多 Agent 框架。它不是模型菜单，也不是“一键保证获奖”的流水线；它要求各科学 owner 对表示、候选、实验、证据和官方答案承担内容责任。

## 包含内容

- `experiments/long-horizon-v4/candidate/`：Run 模板、角色职责、Agent 配置、Skills、论文模板和结构工具；
- `experiments/long-horizon-v4/CONTROL_TEMPLATE.md`：与 candidate 相邻保存、实际运行时必须复制到科学 Run 根之外的控制面模板；
- `experiments/long-horizon-v4/tools/initialize_isolated_run.ps1`：从固定提交建立隔离 Run 的初始化器；
- `ARCHITECTURE.md`：最小职责和运行拓扑；
- `LICENSE`：框架自身的 Apache-2.0 许可证。

发行包不包含历史 Run、旧论文、同题范文、用户输入、凭据、会话记录、缓存或实验审计森林。

## 环境

基础要求：

- Windows 10/11；
- PowerShell 7 (`pwsh`)；
- Git；
- 能创建相互独立任务、发送原生任务消息、使用 Goal 和 automation 的 Codex 环境。

按需能力：

- Python 与题目所需科学计算库；
- TeX 引擎，用于论文构建；
- Poppler (`pdfinfo`, `pdftotext`, `pdftoppm`)，用于 PDF 检查；
- 浏览器或检索连接器，用于外部证据接触。

## 安装与自检

解压后在包根执行：

```powershell
$framework = 'experiments/long-horizon-v4/candidate'
pwsh "$framework/tools/check_run.ps1" -Template
pwsh "$framework/tools/test_resolve_scheduled_cutoff.ps1"
pwsh "$framework/tools/test_publish_scientific_checkpoint.ps1"
pwsh "$framework/tools/test_paper_ready_specimen.ps1"
```

这些测试不访问历史 Run，也不要求竞赛题目。全部通过后，只能说明发行包结构、关键生命周期投影和可恢复发布接口在当前机器可用。

## 创建真实 Run

1. 在解压后的发行包根初始化 Git 并提交发行内容；初始化器要求候选来源是一个固定、洁净的 Git commit。
2. 使用 `experiments/long-horizon-v4/tools/initialize_isolated_run.ps1`，把 `candidate/` 导出为新的 Run 根，并同时把 CONTROL 写到 Run 根之外。不要直接在发行模板上运行。
3. 初始化器将官方题面、附件和规则复制到隔离 Run 的 `inputs/official/`，并记录候选来源；随后填写唯一 Run ID、四个顶层任务绑定、heartbeat 和私有 cutoff。
4. 依照隔离 Run 的 `STARTUP.md` 创建 Director、Open、Supervisor、Steward 四个顶层任务。不要让四个角色共享同一个任务或科学写区。
5. 完整实例化 `RUN.md`、三个 owner 当前面和 CONTROL；先运行 template checker，再运行带 `-ControlPath` 的实例 checker。
6. 只有 checker 通过、授权回执齐全、同一 T0 已写入 RUN/CONTROL 后，才依次发送 Open、Supervisor、Director 的 `science-start`。

当前发行版没有把 Codex 任务创建、用户授权或外部 cutoff 隐藏在一个不透明脚本中。这些是产品级事实，必须由运行者在真实环境中绑定和核验。

## 论文阶段

论文系统只能消费已经冻结并可恢复的科学对象。没有 Scientific Cut、Sourcebook/PREWRITE、双 gate 或明确 fixed-specimen 实验边界时，不得把 kernel-only Run 伪装成已获得论文权限。

`framework/tools/build_paper.ps1` 支持 `body-evaluation` 与 `competition-delivery`，但当届格式、AI 声明、页数和提交材料必须重新核对；仓库内的 CUMCM profile 只是已验证样本，不是永久规则。

## 已知限制

- 目前最强证据集中于中文数学建模竞赛和 Windows/Codex 环境；
- 多任务创建、消息、Goal 和 automation 仍依赖宿主产品，不是纯命令行调度器；
- 外部来源的许可与可访问性由每个 Run 自行处置；
- 运行成本可能很高，尤其是深度建模与整篇论文生产；
- 结构 checker 不评价科学品位、模型正确性、图表语义或自然写作质量；
- 使用者应保留人工最终控制，并为竞赛合规、医疗/法律等高风险结论承担独立审查责任。
