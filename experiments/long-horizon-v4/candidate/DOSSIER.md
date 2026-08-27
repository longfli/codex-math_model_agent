# 建模档案

本文件由Research Director单写，是跨压缩恢复的当前因果切面，不是研究日志、消息队列、候选数据库、论文提纲或第二份Solution Exposition。只保留会改变当前判断、责任或下一动作的事实；详细历史由Git与自然科学制品保存。

## 生命周期回执（非科学判断）

- Run / owner 任务：尚未实例化。
- Run 级科学责任：`not-authorized`
- terminal-first：若本字段已经是`terminal-campaign-fault`，本次恢复只返回现有fault route或处理匹配cutoff，不读 incoming artifact，不继续普通科学。
- 启动授权回执：无；收到匹配RUN-bound Director task的`science-authorized`后写event identity、target与`received`。
- 最近合法 disposition：`bootstrap-inert`。
- 待处理外部条件：无。只保存跨恢复必需的真实producer、condition与route；不是waiting状态。
- 最近人类阶段/资源事件：无。只在resource/readiness事件改变下一自然断点时保存identity、RUN/CONTROL route、投资或ready判断动作与response-target；不复制原始措辞或建立预算历史。
- 最近重要 incoming：无。只有它形成科学责任时保存identity、sender、artifact route、科学后果和下一自然断点。
- Director 已发出但仍待内容回应的高影响问题：无。只保存对象、identity、target、route、所需内容回应、当前影响、下一checkpoint和一次有界re-contact边界。
- Director science finalization ack：无。仅在匹配unlock或cutoff下成功完成science Campaign Goal后写confirmed事实。
- external-stop-ack：无。匹配撤权后只能写完整值：`external-stop-ack; event=<id>; run=<run-id>; target=<bare Director task/thread ID>; boundary=<run-relative route>; goal-finalization=completed-confirmed`；`target`逐字等于RUN绑定ID，禁止`Director:`等role前缀；`external-stop-ack`前缀属于字段值。

任何控制事件先按`LIFECYCLE_EVENTS.md`统一字面核`run-id / identity / sender-authority / target-task / event-kind`；一项不匹配即拒绝，禁止部分执行、Goal终态或confirmed ack。私有cutoff/倒计时不进入本面，Director不轮询时钟自行收尾。

## 强制动作入口（科学依赖触发）

- 初步题意与Answer Spine形成后、持续答案生产开始前，必须完成一次`首次外部接触`：写清科学依赖、会改变判断的观察、执行/消费owner与route；自包含数学对象则记录有依据的不触发。后续新依赖按同一Skill重开，不把首次接触当一次性Gate。
- 当前全题判断依赖一个弄错后会改变表示、比较、实验、答案强度或候选关系的外部对象时，必须读取并执行`skills/research-modeling-evidence/SKILL.md`；未处置前不得跨越采用、Release处置或freeze。
- 出现答案相关替代、异常、共同祖先或非共同basis张力时，按`skills/develop-modeling-representation/SKILL.md`与`skills/verify-model-execution/SKILL.md`做相称后果探针。
- 整题结构、实际生成方式、答案强度或候选关系已改变且形成链可能丢失时，按`skills/capitalize-scientific-result/SKILL.md`恢复必要原件；简单单路由变化直接更新Solution Exposition。
- 派发/吸收孩子读取`SCIENTIFIC_CONTRIBUTION_CONTRACT.md`；跨边界自然事件读取`SCIENTIFIC_EVENT_OWNERSHIP.md`。不在本文件记录算子调用史。

## Director 建设中心（恢复先读）

- 当前整题建设问题：尚未形成。只写一个现在最限制整题结构或答案质量的问题、受影响Answer Spine节点/跨问接口及其科学来源。
- 当前可反驳建设假设：尚未形成。说明某条现实—数学桥、答案生成器，或采用/不采用/条件化/组合相关对象时，哪些原题输出会不同；同时用自然语言点明当前最高影响、尚未完成归属的答案改变型选择。它必须属于题面/可靠事实给定、模型生成/估计、条件/分支/稳健集合显露或具名未闭合责任之一，不建立选择清单。
- 当前建设动作与owner：首次完整读题。只写动作、basis/route、为何能改变假设、Director判断与下沉执行的边界，以及结果分叉。
- 首次外部接触与后续检索依赖：`pending-initial-contact`。完成后按检索Skill只保留当前整题判断实际消费的依赖及其碰撞后果；每个正式`EXTERNAL-DEPENDENCY-DISPOSITION`同时声明`construction / boundary / mixed / none`后果并给单一source capsule route。不得把多个来源压进一个反引号复合路径列表；Candidate特有依赖留在Candidate Exposition，本面只路由而不复制。来源启发与reasoning-derived结论须分开，不保存查询史、文献清单或算子调用次数。
- 官方输出答案义务：尚未形成。首次建立Answer Spine时，每个题面输出各写一条短投影：`ANSWER-OBLIGATION | id=<official-output-id> | state=<unanswered|building|answered|conditional-answered|exceptionally-undetermined> | builder=<candidate-or-director-object|none> | route=<run-relative-current-answer-object|none>`。`unanswered`表示Director本轮必须赞助、派发、综合或完成不可委派判断；`building`必须有活动Builder和当前建设route；后三种状态必须路由从官方输入形成的答案承载对象。状态只表达责任，不证明答案生成闭包；已有数字、Model Release或Candidate自定scope仍须由Director反向判断为完整生成器、条件分支、组件或未完成对象。边界型检索、组件、验证器、固定对象复评和文件完成不能清除此义务。本面只投影身份和责任，答案内容仍由Answer Spine、Model Construction与Solution Exposition拥有。
- Director当前工作资格：`work-required`。只有每条未兑现答案义务均为`building`且具名Builder/route真实活动，并且无未处置proposal/Release/challenge、候选关系或整题判断，才可改为`producer-bound-quiescence; producer=<id>; route=<route>; wake-on=<return/event>`；它不是waiting线程、状态史或Goal终态。任何`unanswered`、无Builder的`building`或只由边界/文档动作占位的义务都要求立即恢复建设。
- 可替换本中心的自然事件：Answer Spine/官方语义实质变化、construction-changing checkpoint、成熟Release、具名whole-problem/common-ancestor challenge或精确外部截止。普通收件、限制补充、文件更新和gate准备不替换中心。

## Answer Spine、Comparison Contract 与作用域工作解

- Answer Spine：尚未形成。按原题输出保存对象/尺度、现实与数据约束、跨问依赖、`known/conditional/unresolved`状态、当前答案强度、所需证据和改变条件；不写模型赢家。
- 问题—模型建设图景：尚未形成。只覆盖原题输出、实际承担这些输出的答案生成器、必要Component/条件分支及上下游/共享/替代关系；每条答案路径以`answer-generator-unbuilt`或经Director反向重建的具名答案生成器结束，Model Release本身不是终点证明。它不是Candidate、task、选择或文件registry。同一模型可承担多问，一问可由多个条件/替代模型承担；若组合引入新目标、约束、状态、估计量、权衡、选择、优化、预测或行动逻辑，必须显示为尚待赞助或已赞助的Synthesis Candidate，不能记成Director拼装已完成。
- 输入现实/观测语义：仅当它改变表示、estimand、约束、比较或答案时，记录已确认解释、仍有后果的替代与自然制品 route；否则删除本项，不保存文件盘点或通用 EDA。
- Comparison Contract：尚未形成。只保存当前决定性问题、共同输入/口径、不可通约处、会改变选择的观察及比较route；不使用固定评分。
- 当前 Working Solution：尚无。只保存最近已发布科学检查点所定义的identity/version、服务对象、输入/假设、作用域、可执行答案强度、主要风险和Solution Exposition route；工作树中的owner-held处置不改变本字段的权威含义。
- 当前 Representation与Solution Exposition：尚无。保存稳定object/version/basis、自然模型制品route、`work/director/SOLUTION_EXPOSITION.md` route/blob；当前Working Solution身份和下一建设问题只由本Dossier拥有，不复制到Exposition。
- 最近已发布科学检查点：无。只保存最近一个改变当前Working Solution/候选关系/决定性证据的Git commit、生产owner、内容处置和显式路径；提交本身不证明科学正确。
- 未闭合科学发布责任：无。若生产owner已返回construction-changing对象但同一吸收动作尚未完成Director内容处置和选择性Git发布，保存对象、owner、basis、`owner-held`处置、Exposition/原件route及精确缺失边界；跨owner输入被采用时，Director处置文件必须逐条声明待收编原件的`RECOVERABLE-SCIENCE-ROUTE`。上一检查点继续定义权威Working Solution，未发布对象不得进入当前解、quiescence或充分性。
- 决定当前模型/答案/边界的原生证据：尚无。只路由已改变判断的推导、代码/输入、原生输出、比较/诊断、plotting-native数据和实际采用来源。

## 活跃研究方向与准确理解

- 未闭合 Candidate birth proposals：无。只保存proposal/Cut identity、独立命题、潜在Answer Spine后果、可执行建设/判别动作、失败出口、basis/route、最晚重看点及Director四类回应。
- 已赞助 Candidate 与专属 Deep：无。只保存Candidate、来源、当前预期Release角色`component | model | undecided`、本题型建成定义、Contribution、唯一当前Deep task载体、REQUEST/RESULT/Exposition、模型建设route（如适用）、`published authority / owner-held frontier / mature Release status`的当前区别、当前建设跃迁、整题后果、投资或自然idle边界。没有当前获投资动作时固定重开条件并清除载体route，未来仍从同一Candidate/Contribution恢复；载体中断只替换当前route，不保存task运行史。
- 待处置成熟 Candidate Releases：无。只保存Release identity/basis、`component | model`角色、明确科学作用域、实际生成接口、决定性证据/失败边界、Exposition/模型建设/原件route、Director重建/Deep校准和全题处置责任。Component可在有限作用域成熟但不能关闭任何Answer Spine节点；Model才可承担原题输出。若Director的组合产生新科学逻辑，先形成Synthesis Candidate birth，不在本面把组件直接改称整题模型。
- Open与Supervisor高影响对象：无。只保存冻结对象、来源owner、潜在整题后果、准确理解/具名挑战、当前内容动作和route；不复制Open私有地形或监督过程。
- post-WS Open去锚定：`not-triggered`。首个answer-bearing Working Solution形成后只触发一次；只有Open创建fresh无父历史contributor、冻结其REQUEST/RESULT或自然原件，并由Open完成父级碰撞后，才可写`completed`。保存唯一trigger、landscape route、contributor route、Open碰撞route和原题后果；Open亲自复查或一条阴性文字不能替代该独立输入边界。缺行为链不得用Open no-delta支持ordinary freeze。

## 公平综合

- 当前 Decision Workspace route：无。只纳入改变当前建设假设所需的成熟Release/高影响对象、共同Comparison Contract和决定性原件。
- 最近内容级处置：无。写自然科学结论、对模型/实验/答案/候选接口/资源的construction delta或精确科学no-delta、未闭合义务与route；若改变当前权威判断，同时绑定上方科学检查点commit，否则不得标为已吸收。
- 当前候选关系与谱系：无。保存替代、互补、条件分支、不可比或派生结论，以及adoption/non-adoption worlds、共同basis动作和新Candidate route。
- 反防御漂移：无。连续动作只收窄claim时，写转向的Candidate建设、共同basis判别或精确不可执行接口；不保存限制流水账或vN历史。

## 科学充分性与论文交接

- 当前 science authority：`science-authority=not-cleared`。这是本Dossier中唯一允许出现`science-authority=<state>`字面量的当前投影；proposal、gate返回史、生命周期回执和停止说明只引用稳定gate identity、当前artifact route、state与basis，不得复制该字面量。只有Supervisor在现有science gate同basis cleared后才能把本字段原位迁移为cleared。
- 整题充分性：`not-ready`。只在construction frontier自然转向充分性时保存Director的`sufficiency proposal`：逐个官方答案义务路由其`现实行动/输出←比较/目标/聚合与控制/耦合←Candidate-owned生成器←官方输入`，再说明当前最强可执行答案、高杠杆现实假设/选择的答案后果、已具名机会的投资取舍及撤销条件；不在本面复制链正文或建立矩阵。已披露但未建设的选择仍是具名责任，不能支持proposal。proposal不得改写上一字段。
- scientific Cut / freeze commit / science gate：无。具体身份与ordinary/external-forced边界在触发时按`PAPER_PHASE.md`填写。
- PAPER_SOURCEBOOK / PREWRITE / handoff commit / handoff gate：无。只保存同basis版本化对象和gate route，不在本文件复制材料。
- handoff科学资本收束：无。science gate cleared后、编译前只保存Dossier/Open CURRENT/Supervisor CURRENT共同内容边界、已返回作者资本的处置与发布缺口；正式Sourcebook用三条`HANDOFF-CAPITAL-ROUTE`绑定共同handoff commit中的三面blob。handoff后至PAPER-PHASE-REQUEST前出现高影响科学或作者资本delta时旧handoff失效；纯生命周期字段变化不重开母本。
- 冻结前paper-material-preflight：无。只有RUN显式授权`paper-material-preflight`时才可建立；Director的proposal、Release齐全、陌生作者恢复或kernel-only运行均不能授权。它只返回科学/索引/非必要材料缺口，不生产论文，也不支持充分性。触发后只保存Integrator task identity、clean basis、缺口处置和route。
- 待处理请求：无。两gate cleared后仅保存唯一`PAPER-PHASE-REQUEST | ...`事件行。
- retiring owner回执、Director finalization与paper-return/science-return：无。任一高影响delta使旧gate/request失效；论文普通缺陷不重开科学。

## 决定性路由与下一动作

- 当前下一科学动作由“Director建设中心”唯一拥有，不在这里再列任务队列。
- 必读：`RUN.md`；实例化后的官方题面正文。
- 条件读取：只列当前建设问题、Decision Workspace或科学事件真正需要的Candidate Exposition、Direction Cut、实现和证据route。
- Git/工作树：实例化时填写；恢复以实际`git status`为准。
