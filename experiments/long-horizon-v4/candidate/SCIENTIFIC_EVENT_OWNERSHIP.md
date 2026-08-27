# 自然科学事件责任

本文件只治理少数会跨科学所有权边、改变全题判断或撤销冻结前提的自然事件。它不是事件总线、消息 registry、Candidate 状态机或周期提醒清单。

科学事件分为两层：

- **识别**：判断一个发现是否构成新对象、Candidate proposal、构造变化、成熟 Release、整题挑战或充分性变化；这是科学判断，不能由脚本保证。
- **发布与处置**：一旦 owner 已识别事件，保证它有冻结对象、精确 route、合法运输、耐久未闭合责任和内容级关闭；这一层不得再依赖长期聊天记忆。

未知依赖仍须由异质检索、Open、Deep、Verifier、Supervisor、后续小问和异常显露。结构一致性不能证明重要事件已经被发现。

## Deep turn续接不是科学事件

Codex task保存当前产品载体，一个Candidate Deep可以跨多个自然turn持续。同一task的turn完成本身不是Candidate退出、产品故障或需要Director内容吸收的事件。Deep准备结束turn时只允许三个出口：

1. 四类科学返回：首构造、构造变化/关系变化、成熟Release、scientific exit/derived proposal；
2. `DEEP-WORK-CONTINUATION | candidate=<id> | contribution=<id> | task=<same task> | exposition=<route> | result=<route> | delta-route=<new locatable originals> | next-action=<same invested construction problem> | director-decision=none`；
3. `DEEP-CARRIER-INTERRUPTED | candidate=<id> | contribution=<id> | task=<task> | exposition=<route> | completed-route=<route> | unfinished=<truthful boundary> | write-authority=<held/released> | recovery=<route or exact blocker>`。

第二类只在本turn已有新的可定位构造增量、下一动作无需Director改变Candidate投资/关系/整题判断时成立。Director只核identity、route、新增原件和`director-decision=none`，然后向同一task发送`DEEP-CONTINUE | candidate=<id> | contribution=<id> | task=<same task> | exposition=<route> | result=<route> | action=continue-current-building-question`；不读作科学事件、不更新Dossier历史、不发布Git。合法工作续接不设次数上限，但重复摘要、无新原件、普通限制或同一失败原样重报不成立。

不符合三类出口的返回只接受一次`DEEP-RETURN-CORRECTION`。一次合法续接或科学返回清除无效序列；连续第二次无效返回、follow-up调用失败、身份/basis/写权冲突或同一task真实不可服务才是Deep-carrier产品故障。task显示一次turn completed但仍能接受follow-up，不能作为不可服务证据。替代载体只在第三类边界或产品调用失败后、旧写权已明确终止时建立。

## 共同发布规则

1. 生产 owner 先在自己的自然写区形成可定位对象；跨 owner 对象必须绑定 identity、basis、潜在科学后果和决定性 route。
2. 直属孩子用原生 task return 唤醒父级；顶层 owner 间复用既有 native message 通道，不建文件 transport/receipt。
3. 生产 owner 在自己的 CURRENT/RESULT/Exposition 保留最小未闭合科学后果，直到收到内容处置；发送成功、已读或摘要不算关闭。
4. 消费 owner 被唤醒后先判断该对象是否可能改变 Answer Spine、Candidate 关系、跨问接口、当前 construction frontier、资源或充分性。高影响对象进入自己的当前科学面；低影响对象保留精确 route 到自然断点，不按到达顺序抢占。
5. 关闭必须给出科学 disposition 及其对模型、实验、答案、关系、资源或退出的后果。形式确认、限制文字和核心数字未变不能替代处置。
6. 若处置改变当前权威科学判断，生产owner先冻结原件但不操作Git index；消费者须在同一自然吸收动作调用`skills/publish-scientific-checkpoint/SKILL.md`，在自己的处置文件中为每个被消费的跨owner决定性原件写`RECOVERABLE-SCIENCE-ROUTE`，并用显式路径把这些原件、对应Exposition和消费者处置形成一个选择性Git检查点。发布器会扫描本次显式发布的Markdown并拒绝遗漏或仍漂移的route。不得另设生产owner发送前checkpoint，也不得先更新权威Working Solution/候选关系再把Git发布留作尾债；commit成功本身才使新判断取得权威身份。
7. 运输、Git发布或权限失败时，生产 owner 保留未闭合责任，消费者保留上一已发布权威判断并报告精确基础设施边界；不得把未送达、未发布解释为无科学 delta或据此进入quiescence/充分性。普通不改变判断的局部动作不要求检查点。

## 触发所有权表

| 自然事件 | 主要观察/生产者 | 分类边界与发布载体 | 未闭合责任持有者 | 消费者 | 内容关闭证据 |
| --- | --- | --- | --- | --- | --- |
| bounded contributor 返回 | 对应孩子；父 owner 负责最终局部分类型 | 孩子完成真实动作并保存原件后，以直属 task return + `RESULT.md` 返回 | 父 owner 的当前接触/建设动作；孩子自然目录保留原件 | Open/Deep/Verifier/Supervisor/Director 中的直属父级 | 父级核原件、碰撞并形成局部 disposition；必要时发布下一行事件，否则明确继续/退出/no-gain |
| Candidate birth proposal | 最先形成独立命题的 Open/Deep/Verifier/Director | 来源对象具潜在原题后果、可执行建设/判别动作、失败出口和 basis 时立即形成，早于完整模型/代码；持续实现、优化、参数细化或多轮实验开始前必须跨过此边界。顶层用 native message，直属 Deep 用 task return | 来源 owner CURRENT/RESULT；Director Dossier只保留到达后的高影响义务 | Director | `sponsor / probe-return / defer-capacity / reject`之一及科学依据；sponsor须真实建立Candidate、REQUEST与专属Deep。Supervisor审计中出现的新线索只中性路由Open，不自行proposal |
| Deep 首个构造/构造变化 | Candidate-owned Deep | 当前 answer-producing object 或模型/答案/关系实质变化时，以直属 task return；普通局部工作为local-only | Deep 的 Candidate Exposition/RESULT；到达后由Director Dossier持有整题后果 | Director | 继续原Deep、修订整题、条件并存、派生Candidate或有据退出；改变权威判断时发布含生产原件、Exposition与Director处置的科学Git检查点 |
| 成熟 Candidate Release | Candidate-owned Deep | Exposition正向成熟边界成立并冻结Release后，以直属 task return；明确`component | model`，Model同时绑定`MODEL_CONSTRUCTION.md`和官方实例结果。Release是局部科学主张，不自授整题答案身份 | Deep Release/Exposition/Model Construction（如适用）；Director Dossier保留未处置义务 | Director | 从官方输出反向重建实际生成器、答案改变型选择、决定性推导/比较与官方输入，并经Deep校准；把对象判为完整答案生成器、条件分支、组件或尚未建成，再形成候选关系与adoption worlds。新综合达到birth门槛时建立Synthesis Candidate/Deep；采纳/条件化/拒绝若改变当前判断则形成科学Git检查点 |
| scientific exit / derived proposal | 当前Candidate的Deep | 候选有据退出，或派生对象跨表示/观测/estimand/机制/答案结构达到proposal门槛时，以直属task return | Deep RESULT/Exposition | Director | 接受/纠正退出，或按proposal四类处置；不得静默改派原Deep |
| high-impact Direction / whole-problem / common-ancestor challenge | Open或Supervisor；也可由Director本地发现 | 对象、真实张力、潜在原题后果、可执行建设/判别动作和原件route形成后，用既有顶层native message | 来源 CURRENT；Director Dossier保存已到达高影响对象 | Director | 改写/保持construction frontier并给出共同basis判别、资源变化、条件结论或有据科学no-delta；处置返回来源owner |
| first answer-bearing Working Solution去锚定 | Director | 首个能直接回答主要原题输出的Working Solution形成时，恰好一次冻结中性机会景观并native send | Director Dossier保留已触发义务；Open CURRENT持有fresh episode | Open，随后Director消费返回 | Open完成隔离fresh接触和父级碰撞；Director内容处置返回。缺少此链不能用Open静默支持ordinary freeze |
| 整题充分性proposal及撤销 | Director提出；任何成熟Release、挑战、答案改变证据、生成链断裂或高价值判别可显露撤销 | construction frontier合法转向充分性时只写`sufficiency proposal`；Dossier唯一“当前 science authority”字段保持`science-authority=not-cleared`。首次请求固定一个ordinary gate identity与自然artifact route；returned、修订basis和cleared只原位更新该artifact，不建立后继Gate。proposal不授权preflight或论文阶段。冻结前preflight须由RUN另行显式授权，且不能支持proposal；撤销对象按其原通道返回 | Director Dossier；gate期间Supervisor CURRENT与同一gate artifact | Supervisor独立裁决；新对象则回Director建设中心 | Supervisor逐个官方义务反向恢复现实答案、比较/目标/聚合与控制/耦合、实际生成器和官方输入；任一具体未建设答案分叉即可在同一Gate内cleared或具名返回不足，新答案改变型对象自动使proposal失效。详细返回历史由Git保存，不用`gate-002/003`编号保存尝试 |
| construction re-examination request | Supervisor在ordinary gate内提出；Run设计控制实例化新Open载体 | gate首次发现具体、可执行、答案相关且当前basis无owner承担的生成断口，且同basis未重审时，以同一`returned` gate附带一次中性request；不含incumbent公式/数值/排名/范文/拟定修法 | Supervisor gate/CURRENT保留唯一identity与basis；新Open CURRENT持有盲层和独立答案架构route | 新Open先独立返回，随后Director消费Cut/proposal；设计控制只执行层转换 | Open首层形成逐问答案架构并真实检索碰撞后，才接收精确异常；Director按普通proposal/challenge通道建设和发布。每个basis至多一次且非递归；之后缺口只回既有Director/Candidate/Deep，不新增Gate或第三Open重盲 |

Supervisor的普通`supervision-observation`不是新的跨owner科学事件：它只纠正Director/Open已经可见的角色退化，不要求ack或专门返回。只有形成上表的whole-problem/common-ancestor challenge、gate结论或硬故障时，才进入跨恢复发布—持有—消费边界。Supervisor自主观察由自己的automation唤醒，不依赖被监督者发布事件。

paper-ready handoff复用上述所有权回路。science gate cleared后，Director在编译前读取三个现有当前面，先处置并发布已经返回且会改变作者理解、答案边界、形成链、重开条件或正式答案对象的资本；Open不需要为readiness穷尽研究空间。正式Sourcebook以三条`HANDOFF-CAPITAL-ROUTE`绑定同一handoff commit中的Dossier、Open CURRENT和Supervisor CURRENT。handoff后、PAPER-PHASE-REQUEST前形成的新高影响科学或作者资本delta使旧handoff失效；纯生命周期ack不反向改变母本。

Supervisor清除gate时，实际用于关闭blocker或确认答案映射的额外对象必须存在于声明basis或由其中正式入口确定性重建；超出author route/正式复现入口的决定性对象以`GATE-CONSUMED-ROUTE`定位。未跟踪工作簿、临时render、聊天摘要或原工作树缓存不能取得gate证据身份。题面要求文件型答案对象时，官方输入复现须生成并审计该对象或Git内完整payload/转换链，不能只复算标题数字。

## 长时恢复与兜底

每个长期 owner 的 CURRENT/Dossier 靠前只路由与自己有关的未闭合事件及下一动作，不复制本表。每次 continuation 从当前科学对象恢复；事件相关方法在事件发生时读取，不常驻全部角色 Prompt。

唯一 heartbeat 只处理异常 completed、blocked、权限/基础设施、错误 gate/basis、污染和终态等产品事实。它不定时提示“继续思考”“多检索”“重新审视模型”或“是否可冻结”，也不把 owner 静默当作科学 no-delta。

已登记事件的身份、basis、route、唯一写者和freeze绕行可以结构检查；事件是否应该被识别、建设动作是否有品位、科学处置是否正确只能由内容重建与未来真实Run验证。

## 可采纳性与非权威旁路

Director可为赞助、共同basis或必要交叉核查做小型scratch，但它不拥有Candidate答案生产。任何Director个人脚本、临时数值、工作簿、hash manifest、完成审计或未跟踪科学树，在Candidate owner按自己的basis重建并走完上述内容处置—Git发布之前，都不能进入Working Solution、支持整题充分性或ordinary freeze。该边界保护Director的建模taste，同时使亲自包办不再成为最短晋升路径。
