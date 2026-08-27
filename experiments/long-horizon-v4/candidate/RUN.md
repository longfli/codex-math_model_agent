# Run 章程与实例事实

本文件由生命周期守护者单写，只保存全局实例事实与固定路由，不保存科学判断、普通消息、动态 Goal、版本级产品资格证据或 owner 当前状态。行为合同分别位于 `STARTUP.md`、`LIFECYCLE_EVENTS.md` 与 `STEWARD.md`。

## 身份与输入

- Run 标识：`{{RUN_ID}}`
- 竞赛与题目范围：`{{CONTEST_AND_SCOPE}}`
- 官方输入（一个绝对路径，或以分号分隔的多个绝对路径）：`{{OFFICIAL_INPUT_PATHS}}`
- Run 根绝对路径：`{{RUN_ROOT}}`
- 候选来源仓库/分支：`{{CANDIDATE_SOURCE}}`
- 候选来源 Git commit：`{{CANDIDATE_SOURCE_COMMIT}}`
- 本隔离 Run 的模板基线提交：`{{RUN_TEMPLATE_BASELINE_COMMIT}}`
- 本 Run 授权完成边界：`{{AUTHORIZED_STOP_BOUNDARY}}`
- 同题赛后材料识别参考：`{{SAME_PROBLEM_IDENTIFICATION_REFERENCE}}`

历史重放填写题目官方公开日期或可核来源；实时竞赛填写 `live-contest`。它只帮助识别应排除的同题赛后材料，不是一般领域资料的发布时间截止，也不是检索审批条件。
- Director 专属启动与冷恢复入口：`RESEARCH_DIRECTOR.md`
- 科学 owner 生命周期事件入口：`LIFECYCLE_EVENTS.md`
- 顶层科学 Campaign Goal 事件入口：`skills/run-science-campaign/SKILL.md`

## 四个顶层任务与固定路由

- 当前研究总负责人任务：`{{DIRECTOR_TASK_ID}}`
- 独立开放研究任务：`{{OPEN_TASK_ID}}`
- 外部研究监督任务：`{{RESEARCH_SUPERVISOR_TASK_ID}}`
- 外层守护任务：`{{STEWARD_TASK_ID}}`
- 唯一 heartbeat 状态与目标任务：`{{HEARTBEAT_STATE_AND_TARGET}}`
- Director 当前面：`DOSSIER.md`
- Open 当前面：`open/CURRENT.md`
- Supervisor 当前面：`supervision/CURRENT.md`

## 全局阶段

- 状态：`{{RUN_STATUS}}`
- 启动阶段：`{{BOOTSTRAP_PHASE}}`
- 最近外部状态变更：`{{LAST_EXTERNAL_TRANSITION}}`
- 异常恢复与最终接管方式：`{{MANUAL_RECOVERY_ROUTE}}`
- 当前人类阶段/资源事件：无。只保存最新`identity; kind; scope; effective-at; boundary/early-exit; source-control-route; response-target`；原始措辞和旧事件留Run外CONTROL，不在本文件形成历史。
- 当前科学投资视野：沿上项事件生效；未有真实人类输入时为`competition-time-only`，不得猜测账户余额、token或隐含预留。

状态只使用 `paused`、`active`、`frozen`、`stopped`；启动阶段只使用 `tasks-binding`、`routing-ready`、`running`、`failed-before-director-read`、`external-stop-in-progress`、`closed`。这些是全局实例事实，不推断 task idle、Goal 或科学机会。Campaign Goal 的 active/complete/blocked、用量和objective均不得写入本文件。

科学运行中默认继续，无需`continue`事件。`resource-horizon`、`readiness-request`和`bounded-extension`不改变上述状态/阶段，也不形成半退休；它们由Steward从Run外CONTROL中核匹配的人类授权记录后更新上面两行并原生路由。resource/readiness在owner下一自然断点吸收；bounded-extension保留原T0和原私有截止事实，只让匹配extension在新硬边界或提前退出条件前覆盖一次撤权动作。人类不能通过本字段直接把论文写成unlocked。

## 科学可见时间

- 开始时间：`{{START_TIME}}`
- 安全交付线：`{{SAFE_DELIVERY_TIME}}`
- 强制冻结线：`{{FORCED_FREEZE_TIME}}`
- 硬截止：`{{HARD_DEADLINE}}`

进入 `running` 前四项均为 `not-started`。进入 `running` 时，四项必须由同一个带显式时区偏移的 `[DateTimeOffset] T0` 一次形成：开始时间=`T0`、安全交付线=`T0+48h`、强制冻结线=`T0+70h`、硬截止=`T0+72h`；不得只填T0或用任意递增时间近似。Run外CONTROL的真实开始必须等于同一T0，私有检查点/撤权分别为`T0+3h/T0+8h`。首个`science-start`前的非模板running checker会交叉核两面；只有PASS后的完整事务才建立本Run科学T0。

## 授权与污染边界

- 禁止来源或路径：`{{FORBIDDEN_SOURCES}}`
- 允许的外部检索范围：`{{ALLOWED_RESEARCH_SCOPE}}`
- 隔离方式及真实强度：`{{ISOLATION_ENFORCEMENT}}`
- 允许的本地、网络、子 Agent 与专业工具动作：`{{ALLOWED_ACTIONS}}`
- 必须请求人类授权的动作：`{{REQUIRED_APPROVALS}}`
- 人类提供新引导与响应入口：`{{HUMAN_GUIDANCE_ENTRY}}`

## 论文阶段

- 论文阶段：`{{PAPER_PHASE}}`
- 最近论文阶段事件与路由：`{{PAPER_PHASE_EVENT_AND_ROUTES}}`

论文阶段只使用 `locked`、`gate-review`、`retiring`、`unlocked`、`producing`、`audit`、`evaluated`、`delivered`、`interrupted`。`evaluated` 只表示实验性的正文构建经独立质量审计后关闭，不是竞赛交付；`delivered` 才表示正式论文与支撑包交付。科学 readiness 与 gate 内容由 Director/Supervisor artifact拥有；本文件只记录 phase、事件 identity 与路由。

## 外部终态

- 稳定撤权/关闭事件：`{{TERMINAL_EVENT}}`
- Director 外部终态事实：`{{DIRECTOR_TERMINAL_ACK}}`
- Open 外部终态事实：`{{OPEN_TERMINAL_ACK}}`
- Supervisor 外部终态事实：`{{SUPERVISOR_TERMINAL_ACK}}`
- 终态未确认 owner / 路由事件：`{{TERMINAL_UNCONFIRMED_BOUNDARY}}`
- heartbeat 关闭确认：`{{HEARTBEAT_OFF_CONFIRMATION}}`

外部截断终态中，Director/Open只引用各自Campaign Goal成功后的`goal-finalization=completed-confirmed`；唯一的pre-Goal启动故障可在CONTROL证明该owner未读官方输入、未开始科学且从未创建Goal时引用`goal-finalization=not-created-confirmed; initialization-finalization=failed-before-goal-confirmed`，不得事后创建假Goal，也不得用于paper-retire或正常运行。Supervisor只引用观察automation成功停止后的`goal-finalization=not-applicable-supervisor; observation-finalization=disabled-confirmed`，或Open/Supervisor已存在的同basis post-finalization paper-retire ack。正文实验终态同时引用Director science post-finalization与两位owner当前basis退休事实。任何finalization失败不得产生confirmed终态事实；heartbeat真正off/deleted后才可`stopped/closed`。

## 写入边界

- Steward：本文件与 Run 外 CONTROL；不得写科学 CURRENT 或读取科学 artifact。
- Director：`DOSSIER.md`、内部科学制品与科学 Git提交。
- Open：`open/CURRENT.md` 与 `open/` 自然制品。
- Supervisor：`supervision/CURRENT.md` 与 `supervision/` 自然制品。
- 普通跨 owner 消息只用 native message + frozen artifact；不在 RUN 留 transport 或 receipt。
