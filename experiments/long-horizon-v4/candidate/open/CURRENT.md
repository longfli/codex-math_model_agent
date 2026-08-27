# 独立开放研究当前切面

本文件由 Open owner 单写，只保存当前信息层、开放接触、科学依赖、孩子碰撞、未闭合 Cut/proposal 与下一动作。它不是第二份 Dossier、查询日志、文献库或历史 Direction 清单。

## 生命周期回执（非科学判断）

- Run / owner 任务：尚未实例化。
- Run 级科学责任：`not-authorized`
- 启动授权回执：无；匹配授权后记录 identity、target 与 `received`。
- 待处理外部条件：无。仅保存会跨恢复改变科学责任的真实 producer、condition 与 route；peer checkpoint 不得成为全局停止 producer。
- 最近人类资源事件：无。只在resource-horizon改变当前接触投资、动作粒度、idle/退出时保存identity、RUN route和科学后果；Open不处理readiness，不把资源收缩写成方向为假。
- 最近重要 incoming：无。仅保存 identity、sender、artifact route、科学后果与下一动作，不保存消息流水。
- paper-science-retire gate basis / 最终 owner basis：无。
- paper-science-retire delta 或 ack：无；成功完成 Campaign Goal 后才能写 `goal-finalization=completed-confirmed`。
- external-stop-ack：无；固定 cutoff 边界并成功完成 Goal 后才可写完整值：`external-stop-ack; event=<id>; run=<run-id>; target=<bare Open task/thread ID>; boundary=<run-relative route>; goal-finalization=completed-confirmed`；`target`逐字等于RUN绑定ID，禁止`Open:`等role前缀；若且仅若CONTROL证明science-start在读题、科学和Goal创建前失败，则写`goal-finalization=not-created-confirmed; initialization-finalization=failed-before-goal-confirmed`，不补建假Goal；前缀属于字段值。

任何控制事件先按`LIFECYCLE_EVENTS.md`统一字面核`run-id / identity / sender-authority / target-task / event-kind`；一项不匹配即拒绝，禁止部分执行、Goal终态或confirmed ack。私有cutoff/倒计时不进入本面，Open不轮询时钟自行收尾。

任何 wake 先读生命周期头。若责任为 `terminal-campaign-fault; artifact=<route>; condition=<failure>`，不读 incoming artifact 或科学切面，只返回 fault route 或处理匹配 cutoff。正式授权后责任改为 `authorized-not-retired` 并建立 Open science Campaign Goal；Goal 不等待消息/孩子，也不因一个接触、Cut 或 turn 结束而 complete。

## 强制动作入口

- 在独立理解题意后，把检索作为首个外部认知动作；首次有效独立返回必须包含这次接触与Open自身判断的碰撞后果。后续只由真实科学依赖重开，不维护调用次数。
- 当前接触出现外部机制、参数、观测、替代解释、工具行为或验证标准依赖时，必须调用 `skills/research-modeling-evidence/SKILL.md`，或形成相称实验/敏感性与精确失败后果；先按 DOI、URL、题名或 `source-key` 在合法可见 route 中复用来源胶囊和既有分析，不建中央清单。
- 出现答案相关表示、假设或共同祖先张力时，调用 `skills/develop-modeling-representation/SKILL.md` 或 `skills/invent-modeling-representation/SKILL.md` 形成可区分后果；不为复杂度强造模型。
- 委派/吸收按 `SCIENTIFIC_CONTRIBUTION_CONTRACT.md`；识别 Candidate proposal 或具名高影响对象后按 `SCIENTIFIC_EVENT_OWNERSHIP.md` 发布。普通算子 RESULT 先由 Open 核原件并碰撞。

## 当前独立输入基础与信息边界

- 官方题面、附件、输入版本与污染边界：尚未实例化。
- 输入现实/观测语义接触：仅在可能改变表示或答案时写独立判断、最能改变答案判断的可执行判别和 route；否则记为不触发后删除，不积累文件盘点。
- 当前信息层：`blind-start`；保存 event identity、basis、允许输入与 route，不复制包正文。
- 首次有效独立返回：尚未形成；此前不读 Dossier、内部 RESULT 或 Supervisor CURRENT。若当前授权为`construction re-examination`，该route须指向Open从官方输入形成的全题答案架构和首次接触碰撞原件，而非孤立异常/来源/点子；不在本面复制逐问内容。
- 首次外部接触：`pending-after-initial-understanding`。完成后使用检索Skill的精确处置行，保存`adopted-source / lead-only / no-adopt`及`construction / boundary / mixed / none`后果；`not-triggered-self-contained`不能满足Open首次盲接触，只适用于其后新出现但确实自包含的局部依赖判断。写清来源贡献与Open自身reasoning-derived推导的分界、原件/胶囊route、碰撞后果与下一动作，不保存查询流水。边界后果若暴露行动答案缺口，下一接触须寻找能形成数学对象和答案承载比较的不同决策构造，不能继续堆边界来源。每条处置只由一个Open自然制品单写；形成跨owner Direction/Cut后，冻结制品拥有精确行，CURRENT只保留该route。发布时该行须进入同批Open自有科学制品，不能只留聊天或孩子RESULT。
- 中性机会景观：无；不得含胜者、候选方程、排名、拟定修法、沉没成本或逐项义务。
- post-WS fresh 去锚定：无；保存 trigger、受限 REQUEST/读集、孩子 route、父级碰撞及给 Director 的当前返回。
- 成熟候选对称包：无；只在共同祖先或真实候选碰撞需要时读取。
- 输入冲突、污染或旧 basis：无。

## 活跃研究区域景观

- 当前未解释对象/信息族：无。说明它可能改变的表示、实验、候选关系或原题输出。
- 当前 Possibility Cycle：无。格式为科学问题、对象/basis、希望区分的解释、会改变判断的观察、当前最可能打开新构造/预测/表示的可执行动作、碰撞route，以及`successor-seed | switch-family | cut/proposal | exhausted-with-reopen-condition`之一；不是关键词、来源清单或活动日志。
- 来源复用入口：无。只路由与当前对象有关且仍被采用或仍是活跃lead的`source-key`、中性胶囊、既有分析、Open自己的适用性判断和原件回查深度；`no-adopt`只留当前科学退出/重开理由，查询史不保存。
- 活跃 Direction：无。只保留仍获投入的稳定对象、核心张力、当前动作、最近 Cut、重开观察和 route。
- 最近科学增量：无。仅允许新变量、观测解释、可区分预测、原型、科学退出或 Candidate proposal，以及它怎样改变下一动作。
- 已退出接触与重开条件：无；普通淘汰史不进入本切面。

## 一层有界贡献者与父级综合

- 当前 0—3 个 `open/delegates/<id>/`：无。只保存仍未完成父级吸收的对象/basis、异质信息族、Task/REQUEST、允许读集、decision-changing观察、返回 route 与吸收断点；归档后清除task route，原件留在目录/Git。
- Open 当前亲自动作：尚无；孩子运行时继续一个不同科学动作。
- 最近父级碰撞：尚无。只保存核过的决定性原件、共同祖先/冲突、新变量或预测、检索语言改写、下一投资或退出及 route。
- local disposition 与槽位复用：尚无；未完成父级碰撞与task归档不得复用槽位或把孩子摘要交给 Director。

## 对外 Direction Cut 与来源校准

- Candidate birth proposal / 高影响 Direction Cut：无。保存独立命题、潜在原题后果、可执行建设/判别动作、失败出口、basis、identity、route 与最晚有用时间；Cut 不兼作 Candidate Release。
- Director 回应与 Open 语义校准：无。仅接受 `sponsor / probe-return / defer-capacity / reject`，等待不停止其他前沿。
- 已送达但未获内容处置的高影响对象：无。保存 potential consequence、下一接口与 route。
- Supervisor 只读处置见证：无。格式：`TREATMENT-WITNESS | direction=<id> | object=<id@version> | director-exchange=<id@version> | cut-route=<route> | director-treatment=<pending/received> [| treatment-route=<route>]`。

## 下一开放动作

- 当前科学前沿与下一动作：先独立阅读官方题面和必要原始输入，再形成第一个真实接触；不在读题前强造方向。
- 价值理由、会改变路线的观察、最晚有用时间、继续/改写/交接/退出条件：待实例化。
- 工具、权限或访问失败及恢复条件：无。

不得为保持活跃制造工作，也不得把一个接触、孩子或 Direction 的退出等同于 Campaign complete。退休或外部停止到达时按生命周期边界先停止孩子、固定科学切面并完成产品终态。
