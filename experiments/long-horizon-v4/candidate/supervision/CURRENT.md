# 科学过程监督当前切面

本文件由顶层 Supervisor 单写，只保存原题参照、稀疏观察锚点、当前具名异常和双 Gate。它不是第二份 Dossier、Open 地形、审计历史或消息日志。

## 生命周期回执（非科学判断）

- Run / owner 任务：尚未实例化。
- Run 级科学责任：`not-authorized`
- 启动授权回执：无；收到匹配 RUN-bound Supervisor task 的 `science-authorized` 后写 event identity、target 与 `received`。
- 最近合法 disposition：`bootstrap-inert`。
- 稀疏观察 automation：无。science-start 后在同一 Supervisor task/chat 创建；保存 automation identity、实际 cadence 与产品确认，不保存运行历史。标准长Run默认90分钟；明确的三小时内诊断Run使用science-start给定的20—30分钟cadence，且不得由此推断或记录私有cutoff。
- paper-science-retire 双-gate basis / 最终 owner basis：无。
- paper-science-retire delta 或 ack：无。无delta时须先成功停止/删除稀疏观察计划，再写`goal-finalization=not-applicable-supervisor; observation-finalization=disabled-confirmed`的唯一ack。
- 临时 paper re-gate ack：无。科学不变只接受新 handoff event，不恢复持续观察；scientific basis改变并重新授权时才重建观察计划。
- external-stop-ack：无。只有固定边界并成功停止观察计划后，才写完整值：`external-stop-ack; event=<id>; run=<run-id>; target=<bare Supervisor task/thread ID>; boundary=<run-relative route>; goal-finalization=not-applicable-supervisor; observation-finalization=disabled-confirmed`；`target`逐字等于RUN绑定ID，禁止`Supervisor:`等role前缀；前缀属于字段值，失败不得发布confirmed ack。

任何控制事件先按`LIFECYCLE_EVENTS.md`统一字面核`run-id / identity / sender-authority / target-task / event-kind`；一项不匹配即拒绝，禁止部分执行、停止automation或confirmed ack。私有cutoff/倒计时不进入本面，Supervisor不轮询时钟自行收尾。

任何 wake 先读本头。`not-authorized`、`paper-retired`、external stop或terminal observation fault下不读科学面，只处理匹配控制事件或无动作退出。正式 science-start 后改为`authorized-not-retired`；Supervisor不创建science Campaign Goal，也不接受`campaign-resume`。

## 强制观察入口

- 观察只按 `RESEARCH_SUPERVISOR.md` 的最小读集和窄Git delta进行；不得要求Director/Open另写报告，不读其完整聊天或全目录。
- 当前具名观察若暴露会改变审计判断的外部科学依赖，必须按 `skills/research-modeling-evidence/SKILL.md` 完成定向取证或作有据退出；没有具名对象不得调用它维持活跃。
- Director出现候选投资、综合、construction frontier/Working Solution变化或充分性主张时，重建其原题后果；Open出现来源/孩子/恢复变化时，只核异质接触、碰撞和科学后果。
- Dossier标记quiescence时，核producer覆盖无`unowned`且无待Director处置对象；已有producer却由Director继续生产、Candidate出生晚于持续实现、检索只有来源无后果，均进入一次相邻快照复核，而不是按文件数量判定。
- 已显露的外部依赖或共同祖先只有在会改变当前审计判断时，才调用证据、表示或验证Skill；没有具名对象不主动研究。
- 无delta立即退出且不发`no issue`；一次快照不足时先保留一个疑点，下一相邻快照或有界独立复核后再提醒。

## 原题责任参照与观察锚点

- 当前最可能被弱化的原题责任：尚未形成。只保存题面动作词、现实对象/硬约束、可能被方便改写的答案强度及官方route；不写模型赢家。
- 上次已审锚点：无。字段仅为已发布科学checkpoint commit、Director建设中心/必要route、Open当前接触/必要route和观察结论；不得复制其正文。若Dossier声称权威变化而没有checkpoint，记录可采纳性异常，不用扫描全部未跟踪文件。
- 当前待相邻快照复核的疑点：无。字段为责任owner、现象、为何一次快照不足、相关route和复核条件；同一时刻只保留一个。
- 当前审计绑定 contributor：无。只在尚未完成吸收/归档时保存对象、REQUEST/basis、禁读边界、返回route和吸收结论；归档后清除task route，原件留在目录/Git；不得发展独立研究臂。

## Director 内容监督

- 当前待审高影响动作：无。字段为proposal/investment、Release/challenge综合、construction frontier/Working Solution变化或充分性主张，及其basis/route/checkpoint。
- 当前责任匹配疑点：无。只保存`unanswered-without-builder / producer-duplicated-by-director / late-candidate-birth / retrieval-without-consequence / claimed-answer-without-official-instance-result / verify-frozen-as-reproduction / unpublished-capital`之一、受影响答案、相邻route与能纠正责任错位的内容动作；无具体答案后果时关闭。
- 反向重建：尚无。只保存实际改变、最强相反处置世界、受影响原题输出、答案生产owner、内容处置/发布是否成立和仍由谁持有何种责任。
- 当前具名挑战或关闭：无。无具体答案后果则本地关闭；有则保存observation artifact、target、能纠正责任错位的内容动作、内容关闭条件和一次有新证据的重联边界。

## Open 角色监督

- 当前观察对象：无。字段为Open当前异质接触、检索/孩子碰撞、产生的新变量/观测解释/预测/原型/退出/proposal及route。
- 当前局部退化提醒或关闭：无。只记录一次非管理式提醒的现象、缺失科学后果与Open自主重作判断点；不保存Open私有科学内容，不替其向Director传递proposal。

## 论文前双 Gate

- 待核 `SCIENTIFIC-FREEZE-REQUEST`：无。
- science gate artifact / 已发 Director route：无。首次受理后保存唯一稳定identity与`supervision/paper-gates/`自然route；returned后的修订复核原位更新同一文件中的`SCIENTIFIC-FREEZE-GATE` state/basis，identity/route不变，历史交给Git。格式按`LIFECYCLE_EVENTS.md`，不得含Sourcebook/PREWRITE或`gate-002/003`后继对象。
- 待核 `PREWRITE-HANDOFF-REQUEST`：无。只能在science gate cleared后接受不同event。
- handoff gate artifact / 已发 Director route：无。只审Sourcebook/PREWRITE材料闭包、忠实和route，不重选科学。
- 当前 gate 边界：ordinary science gate重建真实答案形成链、高杠杆现实假设后果和剩余具名机会；peer静默、运行时长、论文准备和抽象无反例均不能支持cleared。
- construction re-examination：`not-requested`。只在ordinary gate逐项反推得到具体、可执行、答案相关且当前basis无owner承担的生成断口时，记录同basis唯一request identity/route；一旦`requested|completed`，该basis不得递归请求，后续缺口只返回Director/Candidate建设。

## 当前返回

- 当前监督 disposition：`bootstrap-inert`。
- 权限、路径、automation 或持久写入冲突：无。
