# 候选建设切面

本文件从 Candidate birth 起由专属 Deep 单写，是候选短小的当前建设面，不是实验日志、RESULT 副本、累计技术说明、论文草稿或冻结前补写的档案。开头只保留 `Candidate ID / source Cut / current basis / dedicated Deep`。每次启动、续接或压缩恢复先读“当前建模主张”和“当前建设问题与下一判别”；模型、答案生成、答案后果、Release角色或候选关系实质变化时才重写当前切面。若候选承担原题答案，累计科学形成链只写入同目录唯一`MODEL_CONSTRUCTION.md`，本文件只给当前主张和精确路由。

## 当前建模主张（modeling thesis，恢复先读）

用一至两段连贯文字恢复当前候选：题面要求回答什么、要求到何种强度，它认为哪个现实结构控制该输出，选择了什么抽象并获得何种数学杠杆，现在哪个数学对象实际产生答案，以及哪个可信观察会迫使这项选择修订。尚未形成杠杆、生成器或判别规则时如实写明，不用稳健性和限制绕开。若为派生候选，引用父候选冻结 route，只说明新增命题和不同后果。本节是当前科学主张，不是字段摘要。

## 当前科学作用与建设权威

说明当前预期Release角色是`component | model | undecided`、有限科学作用域和“建成”定义。组件说明它会被哪个答案路径以何种接口消费；模型点名直接承担的原题输出，并路由同目录唯一`MODEL_CONSTRUCTION.md`。Candidate身份不永久定型：同一Candidate可先发布组件，后经真实建设发布模型；角色变化须来自科学责任变化。

`MODEL-CONSTRUCTION-AUTHORITY | role=<component|model|undecided> | route=<run-relative-MODEL_CONSTRUCTION.md|none>`

当`role=model`时，紧邻写一条与上行同route的`RECOVERABLE-SCIENCE-ROUTE`；该文件与本Exposition进入同一选择性科学检查点后，才可成为已发布模型权威。纯组件候选使用`route=none`，不得创建空技术文档表演完整性。

在初步构造判断后，按检索Skill保存本Candidate首个外部科学依赖的唯一处置行；后续只保留仍解释当前构造的依赖。检索实际发生时只能是`adopted-source / lead-only / no-adopt`，没有触发则诚实写`not-triggered-self-contained`。查询过程和普通未采用来源不进入本切面；采用来源和仍活跃线索的胶囊留在自然目录。浏览只启发了由本地推导/实验承担的结论时必须写`lead-only + mixed`，不得把模型自己的推导伪装成来源证据。

`EXTERNAL-DEPENDENCY-DISPOSITION | id=<stable-local-id> | outcome=<adopted-source|lead-only|no-adopt|not-triggered-self-contained> | effect=<construction|boundary|mixed|none> | source-key=<stable-key|none> | route=<run-relative-source-capsule|none>`

- 反事实科学收益或自包含依据：若采用来源，说明没有该来源时本Candidate会在哪项表示、实现、验证或答案上不同；若自包含，给出可检查的本地推导/实验route及它没有覆盖的外部边界。只有“帮助理解”“提供依据”或泛化领域常识不成立。

## 当前构造与答案接口

只用一段说明当前数学对象实际输出什么、输入/输出接口是什么、现在最限制它成为组件或答案模型的环节是什么。详细表示、假设、推导、生成/求解、比较、验证、结果和现实解释不在这里复制：answer-bearing候选写入`MODEL_CONSTRUCTION.md`，纯组件留在自然原件并给少量决定性route。

若作用域涉及行动而状态不能唯一识别，说明现有信息是否仍允许选择行动、采用何种有现实依据的准则、比较了哪些条件/稳健策略以及什么新信息会改变选择。若尚未形成，把唯一当前行动构造依赖写入下一节；不可识别本身不能关闭答案生成。

随后用自然语言指出当前答案生成闭包中最高影响的一项选择责任：一个合理替代是否会改变官方输出、答案强度、候选关系、跨问接口或现实行动；若会，它现在是由题面/可靠事实给定、由模型生成或估计、作为条件/分支/稳健集合显露，还是仍未闭合。这里只保留当前一项责任及精确route，不建立目标、阈值、分组、参数或算法字段表。

## 当前决定性变化与外部依赖

只保留最近仍决定当前主张、角色或下一判别的科学变化与外部依赖处置；历史累计因果链由`MODEL_CONSTRUCTION.md`或组件自然原件承担。实际采用来源在此写稳定`source-key`、当前有限作用和胶囊route，不复制书目信息或查询史。

路由承担判断的逐点原生输出、敏感性/鲁棒性、profile/fold/window/branch、候选比较与 plotting-native 数据；不得从摘要统计反推不存在的图源。

凡本切面明确声称跨checkout可恢复、并承担当前形成链、答案、决定性比较、失败控制、图源或采用来源的原件，各写一条：

`RECOVERABLE-SCIENCE-ROUTE | id=<stable-object-id> | route=<run-relative-path>`

这里只列少量缺失后会歪曲当前候选的原件，不列日志、缓存、普通调参、可再生临时输出或整个目录。尚只存在于owner工作树、未进入科学Git检查点的对象不得使用该标记；可在正文中如实写`owner-local; not-checkpoint-recoverable`，直到与本Exposition一起由选择性发布收编。该标记不证明科学正确、充分或论文可用。

## 当前建设问题与下一判别（恢复先读）

只保留当前最值得解除的建模主张弱点、当前最可能实质推进原题答案/模型形成/候选关系的建设或判别动作、会导致保留/修订/派生/退出的观察，以及下一建设、自然 idle、科学退出或派生 proposal 条件。不得把最便宜、最低成本或最容易形成可检查文件作为默认选择；明确资源期限、风险和最晚有用时间只作次级取舍。下一动作若只能增加同basis复算、无决策作用的敏感性、来源数量、限制或更窄claim，就不能冒充建设问题；应回到答案生成、现实—数学桥、可信替代判别或精确不可执行接口。

成熟 Component Release 只须在有限组件作用域内形成可消费接口、决定性依据和可恢复原件，但不能结束任何原题答案路径。Deep可以提出成熟 Model Release：它必须让陌生读者从`MODEL_CONSTRUCTION.md`及其Git内原件恢复本题型答案生成闭包，并由至少一条与Dossier答案义务同ID的`OFFICIAL-INSTANCE-RESULT`获得直接原题答案；所有会改变该答案的选择已经有诚实归属或仍明确条件化。这个Release仍只是候选owner的有限作用域主张；Director须在整题吸收中把它判为完整答案生成器、条件分支、组件或尚未建成，结构检查器只验证身份与route。

## 已发布权威部分

只保留最近一个实际包含本Candidate原件的科学Git检查点、该检查点采纳的精确科学范围，以及对应恢复route；尚无则写`none`。这里明确写该检查点是可被整题方案有条件消费的`published component authority`，还是已经冻结的成熟Release；组件被采用不自动使整个Candidate成熟。这里不保存版本历史，也不能把task final、消息送达、摘要、manifest或复算成功写成已发布。

## 当前 owner-held 建设边界

只保留尚未进入上述检查点、但会改变后续建设或恢复的当前对象：决定性原件、当前科学后果、直属父级尚需作出的内容处置，以及下一动作或重开条件。明确写`owner-held; not-admissible-to-working-solution`。若当前没有这样的对象写`none`；不得把已经发布的权威部分再次写成pending，也不保留普通调参、缓存或流水历史。cutoff时只保存会改变未来动作/恢复的失败或未完成边界，不批量收编研究森林。

## 成熟 Candidate Release 状态

先写当前Release角色、有限作用域，再写当前basis下`not-ready / ready-for-release / released`之一及内容理由。Component可成熟但不能承担原题答案；Model须闭合其本题型的现实问题、表示与假设、机制/推导、求解/生成、比较/验证和现实解释。`ready-for-release`仍须由owner冻结正式Release；`released`给出唯一Release route与basis。该行不是生命周期状态机，不保存历史版本。

本节最后保留唯一机器可核身份行；`scope`使用稳定短ID，`release`在released前为`none`，released后指向本Candidate目录内的正式Release或本冻结Exposition：

`CANDIDATE-RELEASE-STATUS | state=<not-ready|ready-for-release|released> | role=<component|model|undecided> | scope=<stable-scope-id> | release=<run-relative-route|none>`
