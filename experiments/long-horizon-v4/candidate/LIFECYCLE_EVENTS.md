# 科学 owner 生命周期事件合同

本文件只在首次授权、原生消息到达、论文退休、科学退回或统一截断时读取。它描述 owner 能亲自执行的动作，不判断科学价值，也不建立文件消息协议。

## 角色责任、turn 与 Goal

正式科学授权持续到同 basis 的 paper-retire confirmed、Director 匹配 paper unlock 或统一撤权。task 的普通 turn 与 Run 级科学责任仍分离：Director与Open在授权期各自使用一个Campaign Goal；Supervisor不持Goal，而在同一task/chat维护一个只负责稀疏唤醒的观察automation。动态Goal状态和观察运行史均不写入RUN/CONTROL。

Director/Open收到匹配`science-start`、合法`campaign-resume`、paper-retire/unlock或cutoff时读取`skills/run-science-campaign/SKILL.md`。Supervisor按`RESEARCH_SUPERVISOR.md`处理science-start、计划观察、paper-retire和cutoff，禁止调用Goal工具。普通消息接收、一次读取/判断/回复不创建独立Goal；Campaign Goal绝不等待transport、reply、孩子、工具或未来授权。只有所属Director/Open task调用`get_goal/create_goal/update_goal`；Steward、checker和文件不能查询、创建或完成另一个owner的Goal。

`blocked` 的产品三回合阈值只是必要条件。每个可计数 turn 还必须对同一项精确可命名、对本角色全部有意义动作都必需的产品 API/工具/OS/文件权限/环境操作，完成一次新的安全实际尝试或取得一项新的独立外部失败观察，且再次得到同种具体失败。自动 continuation、重读/改写同一失败、无新事件、科学不确定、peer pause/scope 指令、authority disagreement、等待 producer 或两臂暂时无动作均计数为零。若无安全重试或两臂真无合法动作，只固定一次 infrastructure/authority fault 或 `Campaign-contract/event-production gap` 交设计控制裁决，Goal 保持 active 至 cutoff，不为凑数重试、不重复报告也不调用 blocked。

## terminal-first 入口优先级

任何 running 或 wake turn 在读取普通科学消息、artifact、role payload、calibration、gate 或候选前，先只读本 owner CURRENT 的生命周期头，特别是 `Run 级科学责任`。若其为 `terminal-campaign-fault; artifact=<route>; condition=<precise failure>`，只能返回该既有 fault route 或处理匹配统一 cutoff；不得先读后续 payload、用新事件宣称恢复或产生科学写入。统一 cutoff 仍高于该 fault，但只固定真实不完整边界，不伪造旧 Goal 的 completed-confirmed。

只有当上述四项 blocked 资格全部成立时，owner 才可调用 `update_goal(status=blocked)`。产品返回成功后的同一 turn，owner 必须先在自己写区冻结唯一 fault artifact，写明精确操作、三次新尝试/观察与产品返回、两臂为何无替代动作和证据 route；随后只把现有 CURRENT 的 `Run 级科学责任` 改为上述 terminal 值并立即停止普通科学。不新增 Goal 镜像字段、attempt ledger 或终态 registry。

## 控制事件统一字面校验

所有owner用同一边界处理`science-authorized`、`science-start`、人类资源事件、paper-retire/re-gate/unlock与cutoff：在读取科学payload、修改CURRENT、调用Goal、停止automation或写ack之前，先从RUN核`Run 标识`、本role的RUN-bound task与Steward/design-control authority，再从 CONTROL 对应既有字段核发送前已落盘的 event identity、event-kind、sender-authority与target，最后逐字核消息的`run-id / identity / sender-authority / target-task / event-kind`。`prepared-not-sent`只证明控制事件已预绑定，不证明产品已发送；receiver收到匹配消息即可处理，设计控制随后原位写真实product result。任一字段缺失、不相等、target不是当前task、sender不是RUN/CONTROL绑定authority或route逃出shared scientific root时，只返回`control-event-rejected`及不匹配字段；不得部分执行、完成Goal、停止automation、写confirmed ack或改变RUN级科学责任。三个owner不得各自发明更宽松的校验。

所有生命周期ack中的`target=`值必须逐字等于RUN绑定的裸task/thread ID；不得添加`Director:`、`Open:`、`Supervisor:`等role前缀、显示名、尖括号或其他包装。role由RUN字段位置和事件的`target-task`承担，不编码进task ID。

私有撤权时间只存在于Run外CONTROL并由Steward读取。`science-start`、Campaign objective、RUN科学入口和普通科学消息不得携带试跑cutoff、倒计时或“在某时前完成”的提示；正式竞赛章程中的公开赛程只用于资源理解，不授权owner轮询时钟或自行触发终态。cutoff到达时，Steward只发送稳定event identity、run-id、sender-authority、target-task与RUN/lifecycle route，不发送剩余时间或科学收尾清单；owner由事件本身立即进入诚实撤权边界。

## 首次科学授权

owner只在收到与RUN-bound task、Run ID和role都匹配的`science-authorized`原生消息后接受本Run授权。这个pre-science control ack是字面控制事件：只核run、identity、sender/target，并在当前面的“启动授权回执”写同一event identity、target task与`received`，随后立即返回/idle。处理该ack时禁止调用任何Skill、web/docs检索、读取角色科学入口、CURRENT/Dossier、官方输入或科学artifact、创建Goal/automation；它不证明产品知识或科学理解，也不开始科学责任。三份ack齐全后由设计控制原子写`active/running`与T0，再按Open、Supervisor、Director顺序投递`science-start`。Open/Director读取角色入口、当前面、Campaign Skill与官方输入，调用Goal工具；Supervisor读取角色入口、CURRENT和官方输入，形成原题参照并在同一task/chat创建唯一稀疏观察automation，不读Campaign Skill、不调用Goal。任一产品初始化失败都报告基础设施失败；发送成功只证明投递，不证明Goal/automation已建立。

设计控制在 Director 读题前完成 `STARTUP.md` 的每 Run 实例门。任何 task 身份、完整实例化、非模板 checker、heartbeat target/Prompt、授权投递、owner ack或权限失败都在读题前关闭该组；不得在正式 task 重复版本级 busy/idle/duplicate/bootstrap probe，也不得用 Markdown 声明或 checker 通过代替真实产品事实。

## 人类阶段与资源调节

科学运行中没有`continue`控制事件：未收到外部调节时，Director/Open按既有Campaign继续。人类通过RUN配置的guidance入口提出调节后，设计控制只可在Run外CONTROL保存原始措辞、authority、stable identity、kind、scope、有效时间/资源边界、提前退出条件、target与response-target，再把同一identity交Steward。Steward只接受`resource-horizon`、`readiness-request`、`bounded-extension`和既有cutoff；自由文本科学建议、新事实或偏好不由Steward解释，仍进入Director的人类输入判断。

- `resource-horizon`：只承载人类真实提供的剩余时间/额度约束、下游预留和适用scope。Steward更新RUN当前资源事件并原生投递Director与Open；两者在下一自然断点把它转成投资/动作粒度/idle或退出后果，不改变事实和证据强度。系统不得猜账户余额或建立token账本。
- `readiness-request`：只投递Director。Director在下一自然断点基于当前Dossier/Solution Exposition判断现有直接答案、形成链、关键假设后果和具名机会投资取舍；ready则进入既有science gate请求，not-ready则向response-target返回当前最限制闭合的一个或少量具名科学对象及资源后果。它不停止Open/Deep，不产生gate结论，不允许Steward解锁论文。
- `bounded-extension`：保存原外部撤权时间，不改T0；必须给出新的硬边界和可核提前退出条件。Steward在原边界抑制一次cutoff并更新RUN当前事件，到新边界或提前退出时再走既有cutoff。扩展可以说明人类希望获得的具名科学结果，但不能暂停其他owner合法职责、保证该结果成立或改变science gate标准。

resource/readiness投递不要求字面receipt；只有其改变跨恢复行动时，Director/Open才在自己的CURRENT/Dossier保存identity、route和处置。bounded-extension是否生效属于CONTROL/RUN外部事实。任何调节重复使用同identity时幂等；新调节取代旧调节须显式给出`supersedes`。这些事件不创建Goal、phase、定时科学提醒、预算registry或普通消息watchdog。

heartbeat创建后至匹配`STARTUP-ABSORB`成功前只是已验证的产品路由，不是启动裁决者。该窗口的heartbeat turn只返回`startup-handoff-pending`并停止，禁止从RUN running、owner当前面未追平或CONTROL start字段在途推断故障。只有设计控制可显式发布首start前bootstrap-abort；任一start/T0后则只能发布post-T0 external-stop。

## 合法原生科学消息

普通跨 owner 数据面只有产品原生 task/thread message：

1. sender 在自己的自然写区冻结 artifact；消息只携 `run-id`、稳定 `identity`、`sender`、`target`、`artifact` 与可选 `reply-to`，不复制科学摘要；
2. sender 调用产品原生消息动作，并核返回 target threadId 精确匹配 RUN-bound target。调用失败或 target 不匹配时在当前 turn 内显露并作至多一次有界修正；成功后不写 `ready/dispatched`、不等待 receipt；
3. receiver 在 running turn 的自然边界或 idle/completed wake 后先执行上述 `terminal-first` 检查；只有无 terminal Campaign fault 时才核 Run、target、identity、route 与可见权限。普通消息不强制创建 Goal；已有同 identity 的当前科学责任、reply 或处置时不重复读取；
4. receiver 读取 artifact并形成自己的科学判断。只有该输入产生跨恢复仍重要的责任、判断、待回复或高影响义务时，才在自己的科学 CURRENT 保存 incoming identity、artifact route、科学后果/下一动作；没有科学后果的一次读取无需留消息日志；
5. 需要回复时，receiver 冻结自己的 reply artifact并以新 native message 发送，使用 `reply-to` 关联。科学同意、校准、拒绝、迁移与 disposition 只存在于 artifact 和 owner 科学切面。

Steward 不读取、扫描、重投或确认普通科学消息。不存在普通 `TRANSPORT/RECEIPT` 文件行、outbox/inbox、dispatch/received 状态或 checker parser。sender 已成功发送且一个支路只剩外部 reply 时不轮询该支路，转做 Campaign 中另一独立科学动作；不得把 Goal 写成 waiting。one-way message没有回执合同。

## 高影响内容级闭环

若冻结对象可能改变 Decision Question、一级输出、模型结构、关键数值、claim 边界或 paper gate，native send 成功不关闭责任。sender 在自己的科学切面保存目标方需要形成的 Understanding、全题 disposition 或有内容 reply、artifact route、对当前判断的影响与重开条件；receiver 读入后把它纳入自己的准确理解、综合或审计责任，不能只记 incoming identity。

到下一个自然综合 checkpoint仍没有目标 scientific slice或内容 reply 时，sender可对同一 identity/route直接 re-contact 一次；不得改 identity、增加 transport 状态或由 Steward执行。一次后仍无回应，保留为未闭合科学义务或基础设施边界。ordinary paper gate前必须逐项显露并处置这些高影响义务，不能以“消息已发”放行。

## 当前科学动作的自然边界

每次真实结果或自然断点，Director/Open固定确有必要的当前科学切面，再从本角色责任选择下一个预计改变认识的动作；一个方向/child完成、无新消息、当前基线可辩护或一个支路等待不能完成Campaign。没有立即成熟候选时，Open回到开放接触/问题生成，Director保持全题表示/综合或自己的科学动作。Supervisor只在计划观察或具名消息到达时审既有工作，无delta立即退出，不主动经营研究。任何角色都不得为活跃强造数量、报告或方向。

CURRENT仍只在跨恢复确有必要时保存真实producer、可核condition与route；它不是waiting或Goal镜像。孩子/工具/native reply到达时由产品消息steer active Goal并在自然边界吸收。文件无法证明Goal状态。

## 科学身份与任务载体释放

任务载体只在承担当前责任时保持活动。一层bounded contributor、按需Verifier或一次性scout返回后，由直属父级先核决定性原件、形成local disposition并固定仍需保留的route，再归档该task；目录、RESULT和自然原件继续由Git保存。Deep在仍有已选择的下一建设动作时follow-up同一task；若候选暂缓投资、成熟Release已被Director处置、科学退出或收到cutoff，则先在Candidate Exposition固定当前构造/边界/下一重开条件和唯一写者终止，再归档载体。以后重投同一候选时创建唯一新task，从原Candidate/Contribution/Exposition恢复，不复制目录或创建新Candidate。

归档不是删除科学对象、no-delta、retire或blocked，也不由Steward heartbeat管理。Director/Open/Supervisor顶层task只在各自paper-retire、cutoff或Run终态后由有权控制面归档。CURRENT/Dossier只替换或清除当前task route，不保存历史任务清单。产品归档失败若不造成写权/资源/终态问题，只记录精确失败并停止投递；造成同目录写权冲突、并发上限或终态无法闭合时才作为基础设施故障处理。

## Deep task载体续接

Candidate-owned Deep不持Goal或heartbeat。Candidate、Contribution、单写目录和Candidate Exposition保持科学身份；Codex task只是同一时刻唯一可写的产品载体，一个task可跨多个自然turn继续。四类科学返回由Director内容吸收；四类边界前的turn完成若带`SCIENTIFIC_EVENT_OWNERSHIP.md`规定的合法`DEEP-WORK-CONTINUATION`，Director只核同一identity、新`delta-route`、同一建设问题的`next-action`和`director-decision=none`，随后不限次数地follow-up原task。这个动作不更新全题科学判断、不形成checkpoint或续接历史，也不携全题新摘要或重新派题。

返回不符合四类科学事件、合法工作续接或`DEEP-CARRIER-INTERRUPTED`时，Director只向同一task发送一次返回纠正；合法续接会清除无效序列。连续第二次无效返回、follow-up产品调用失败、身份/basis/写权冲突或task真实不可服务才是具名Deep-carrier产品故障。只有在旧task不可服务、Deep已固定真实未完成边界且单写权可无歧义转移后，Director才可创建新task承载同一Candidate/Contribution/目录；普通turn completed且可follow-up不是替换依据。Dossier只替换当前task route，不得让两个task并行写同一候选；不循环建task、不由Steward heartbeat处理。

## 一次异常 Campaign 恢复

只有唯一Steward heartbeat能对Director/Open在RUN `active/running`、owner仍`authorized-not-retired`、无paper-retire/cutoff且产品明确显示目标task已ready/completed时发送一次`campaign-resume`。消息只含Run/role/task identity、角色入口、authoritative CURRENT与Campaign Skill路由，不含科学摘要、缺口、方法或预期答案。路由从RUN/CONTROL绑定的shared `scientific-root`生成并必须位于该根内：Director=`RESEARCH_DIRECTOR.md`+`DOSSIER.md`，Open=`OPEN_RESEARCH_LEAD.md`+`open/CURRENT.md`。Supervisor自然ready/completed不触发heartbeat；它只由自己的观察automation、具名科学消息或控制事件唤醒。UI idle、长工具调用、needs-input、科学阴性、消息队列空或Steward推断的“工作不够”均不触发。

目标收到后按Campaign Skill调用`get_goal`：active matching则继续；complete/none则以同objective创建replacement；blocked或mismatch报告不可恢复。CONTROL只记该owner已用一次恢复及产品路由，不镜像Goal。相同owner第二次提前complete、一次恢复后仍无新turn或blocked，Steward统一撤权，不循环催促。

## 论文退休与科学退回

只有RUN已进入当前paper request的`retiring`，且事件中的request/gate/scientific Cut/PREWRITE basis一致，Open/Supervisor才处理`paper-science-retire`。Open固定当前前沿和孩子边界；Supervisor完成当前观察并固定最后审计边界：

- 有相对 gate basis 尚未处置的高影响 delta：写 `paper-science-retire-delta; event=<id>; gate-basis=<basis>; owner-basis=<final-cut>; objects=<routes>`，冻结并原生发给 Director；不退休；
- 无delta：Open成功完成产品Campaign Goal后写`paper-science-retire-ack ... goal-finalization=completed-confirmed`；Supervisor成功停止/删除观察automation后写`paper-science-retire-ack ... goal-finalization=not-applicable-supervisor; observation-finalization=disabled-confirmed`。二者都先把Run级责任写为`paper-retired; event=<id>`，失败不得发布confirmed ack。

有delta时先冻结并投递delta，旧退休失效；Open保持Campaign active，Supervisor保持/重建观察计划。无delta时Open按Campaign Skill完成Goal，Supervisor按其Prompt停止automation；各自读取成功返回后才写/投递唯一post-finalization retire ack。Director只在internal science settled、两个退休事实和`paper-phase-unlocked`成立后固定科学边界，完成自己的science Campaign Goal并写finalization ack。论文期science-return改变scientific basis时才退出论文宏阶段并重新授权必要owner；Open/Director按Campaign Skill重建Goal，Supervisor按新basis重建观察计划。

## 统一截断

统一停止优先于其他事件。effective cutoff形成后，Steward必须在任何owner投递和`frozen/external-stop-in-progress`之前，用确定性projector把同一identity写入RUN唯一“稳定撤权/关闭事件”；RUN已closed或已有不同identity时拒绝后补/覆盖。不匹配事件不得产生任何终态后果。匹配后Director/Open停止新扩展、固定科学/撤权边界并完成各自Goal，成功后把CURRENT/Dossier的`external-stop-ack`字段值写成以字面前缀`external-stop-ack;`开头、绑定同一event/run/target/boundary且含`goal-finalization=completed-confirmed`的完整单行。唯一例外是CONTROL已经在该owner的`science-start`产品事实中核实`initialization=failed-before-science`、`Goal-created=no`、`science-began=no`，且owner CURRENT仍能核出未读官方输入、从未取得Campaign责任：该owner不得事后创建再完成一个假Goal，只在同一cutoff ack写`goal-finalization=not-created-confirmed; initialization-finalization=failed-before-goal-confirmed`。该例外只关闭post-T0启动故障，不适用于paper-retire、正常科学终态、Goal工具失败或已开始科学。Supervisor固定观察边界并停止/删除automation，成功后用同一字面前缀写入event/run/target/boundary及`goal-finalization=not-applicable-supervisor; observation-finalization=disabled-confirmed`。三个owner都在写入后的同一turn把完整ack直接原生发送给RUN绑定Steward；不得依靠Director转发、peer relay或设计控制读取聊天补齐。前缀属于字段值，不能只写`event=...`或把前缀放在字段标签外。发送产品失败保留owner当前面的真实ack并显露精确故障，Steward下一heartbeat仍按允许字段直读恢复；owner终态动作失败则不发布confirmed ack。已退休且无re-gate工作的Open/Supervisor不再唤醒，Steward只引用既有退休事实。

RUN/CONTROL只有在Steward已向全部已授权owner投递同一停止事件、核对上述ack或显露未确认owner，并取得heartbeat off/deleted产品确认后才可写`stopped/closed`。若科学T0或任一start事实存在，`failed-before-director-read`非法；终态后到达的普通科学、gate、PREWRITE或paper请求按terminal-first拒绝，不读取payload。

Steward 对自己发送的 authorization、paper-retire/re-gate 和 cutoff 控制事件可在缺少匹配 owner ack 时至多重投一次，并把事实写入 Run 外 CONTROL。普通科学消息永远不进入该重投边界。heartbeat 关闭和终态由 `STEWARD.md` 处理。

## 正常交付终态

正文实验关闭与正常交付都不是统一截断事件。Director 的post-finalization science ack必须已成立。`body-evaluation`下，首个fixed evaluation build及两份输入隔离审计均complete/no-blocker后，Integrator先完成paper-production Goal，再在Dossier写含science/paper Goal事实、build/manifest、`genre-audit`、`science-audit`与quality边界的唯一`PAPER-EVALUATION-COMPLETE`；Steward核后关闭heartbeat并归一为`evaluated/stopped/closed`，不得打包或称作delivered。`competition-delivery`下，在accepted manifest、同build双审计、支撑包与DELIVERY固定后执行同样的Goal先行顺序，再写唯一`DELIVERY-COMPLETE`并归一为`delivered/stopped/closed`。finalization失败不得发布marker。Open/Supervisor不再唤醒；任何标题或字段标签不得改名。条件不齐则保持原阶段并返回精确缺口，不用external-stop或checker伪造完成。
