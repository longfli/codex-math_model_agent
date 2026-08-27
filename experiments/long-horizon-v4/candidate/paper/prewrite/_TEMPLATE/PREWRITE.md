# 论文前科学交接（正式版本模板）

本模板由 Research Director 复制到 `paper/prewrite/<PREWRITE-ID>-v<正整数>.md` 后填写。正式文件只保存事实、数字、单位、条件、来源、图源、复算和claim边界的精确核查路由；建设性作者材料属于同handoff commit的版本化`PAPER_SOURCEBOOK`。PREWRITE不复制Sourcebook、Solution/Candidate Exposition，也不决定章节顺序、叙事弧、段落主语或摘要信息选择。

所有决定性原件 route 都是 Run-relative path，并由论文角色以本页 `scientific freeze commit` 调用 `tools/read_frozen_artifact.ps1` 消费对应 blob；不得把工作树同路径视为冻结证据。文本使用 `-AsText`，二进制只导出到 `outputs/` 下的新只读副本。

## 冻结与解锁身份

- 状态：`not-ready`
- freeze mode：尚无。只允许 `ordinary` 或绑定精确授权事件的 `external-forced`。
- scientific Cut ID / version / basis：尚无。
- scientific Cut artifact path：尚无。
- scientific freeze commit：尚无；必须是包含上述 Cut 的完整 40 位 Git commit。
- PREWRITE ID / version：尚无；必须与正式文件名一致。
- paired PAPER_SOURCEBOOK ID / version / path：尚无；必须与本PREWRITE位于同一handoff commit。
- external-forced authority event / 未完成义务与收窄 claim route：不适用。
- 已 cleared `SCIENTIFIC-FREEZE-GATE` artifact / science event：尚无；本 PREWRITE 只能在其后创建。
- 对应 `PREWRITE-HANDOFF-GATE` / handoff event / `PAPER-PHASE-REQUEST`：尚无；PREWRITE commit 由该 gate 外部绑定。
- 若上游重开：受影响对象、失效范围与下一 PREWRITE version：无。

正式 PREWRITE 不吸收生命周期回执。其自身所在 commit 由 readiness request 和 gate 外部绑定，因为文件不能可靠包含自己的提交哈希。科学对象、关键数值、允许 claim 或题目答案改变时创建新的版本文件并重新提交/gate；普通论文措辞或排版不得修改正式 PREWRITE。

## 最终采用的科学对象

- Working Solution ID/version、服务的题目输出与精确科学路由：尚无。
- 冻结 `work/director/SOLUTION_EXPOSITION.md` route/blob及其与Scientific Cut的一致性：尚无。
- 采用、条件并存、组件、决定性拒绝或共同basis比较所涉及的正式候选 `CANDIDATE_EXPOSITION.md` route及其freeze blob：尚无；只列真正改变全题论证的候选，不复制其内容。
- 估计/决策对象、尺度和现实含义：尚无。
- 关键假设、适用条件、不可识别边界与禁止替代的代理量：尚无。

## 各小问的直接回答

- 尚无。逐小问写题面动作词、所要求与当前达到的答案强度、直接回答、对象、单位、条件和决定性结果路由；较弱结果须保留未完成原题义务，不能在论文期缩窄为完成条件。

## 逐小问事实与决定性证据核查

- 尚无。按实际作用路由现实/物理表示与关键推导、实际预处理/求解配置、页内数据证据、会改变答案或采用依据的替代路线及公平比较、诊断/误差/失效后果、现实解释和必要来源；不为不适用镜头建空栏。每项只写需要保持的公式/数值/单位/条件、最有判别力的正面或失败证据、可用页内载体与精确原件路由。阻断可辩护回答且无法由冻结原件补路由时标记 `science-return-required`。
- 关键计算复建：尚无。只列标题性结果实际依赖的输入/预处理、参数或材料来源、搜索/离散范围、目标/约束/误差处理、验证方向与采用准则。任何certificate、严格界或全局/近似保证另路由类型相称证明，覆盖关键空间/时间域、域缩减依据、离散与数值误差；否则只按有限数值检查交接。

## 绘图与页面载体的冻结输入

- 决定 disposition 或解释整题结构的绘图数据：尚无。路由科学 owner 自然制品中的问题/几何/机制对象、候选生成或搜索过程、实际观测与逐点预测/残差、profile、fold、窗口/分支响应、共同 basis、生成代码/参数，写清格式、单位和列/维度/坐标/事件语义。论文层可在冻结定义内确定性换算、排布、标注、组合或表格化，不得重新拟合、调参、选择有利窗口或从摘要量反推缺失曲线。
- 必要表图请求：尚无。每项使用稳定需求ID，写支撑的科学对象、冻结输入、必须显示的条件/单位及不可误读边界；最终页内故事板和图形形式由MANUSCRIPT_BLUEPRINT/Visual决定，不在PREWRITE预写读者路线。

## Claim 边界

- 可直接写入：尚无。
- 只有附带明确条件才能写入：尚无。
- 禁止升级或禁止写入：尚无。

## 关键符号、公式、数值与来源

- 尚无。每项给单位、精确科学制品路径和必要生成代码/数据路由。

## 论文证据与参考文献路由

- `scientific-decisive`与`method/exposition`来源，以及实例数据/验证来源：尚无。每项须有完整书目信息、原始入口、精确定位、有限作用和可进入`paper/references.bib`的字段；未采用浏览不进入。
- 引用边界或不可用来源：尚无。

## 可复算与交付路由

- 关键结果复算入口、程序、数据和环境说明：尚无。
- 应进入支撑材料的不可再生制品与来源：尚无。

## Director 交接声明

- 已覆盖原题全部要求；`ordinary` 下相关高影响全题义务均已 disposition，或 `external-forced` 下未完成义务、授权事件、受影响答案和收窄 claim 均已显露：尚未声明。
- 已以paired Sourcebook恢复逐问建设链，并核对本PREWRITE中的事实、数字、单位、条件、来源、图源、复算与claim边界；缺失项已按科学或索引责任退回：尚未声明。
- 已从 scientific Cut、冻结Solution Exposition及全部中心 disposition 反向核对本 PREWRITE；决定性源缺失者已退回科学阶段：尚未声明。
- 本交接允许论文角色表达但不允许修改的科学边界：尚未声明。
