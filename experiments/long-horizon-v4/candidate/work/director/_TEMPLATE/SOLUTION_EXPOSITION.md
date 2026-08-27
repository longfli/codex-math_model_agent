# 整题方案建设切面

本文件由 Research Director 单写。首次形成可执行整题架构时复制到 `work/director/SOLUTION_EXPOSITION.md`；只有整题表示、候选/组件接口、跨问信息流、共同口径、模型/算法组合、可执行答案或建设缺口实质改变时才重写。它不是 Dossier、Decision Workspace、Scientific Cut、PREWRITE、论文提纲或版本日志。

## 整题方案的科学基础

说明本方案服务的原题输出、采用的稳定表示与科学basis，并路由当前Dossier中的Working Solution身份。不要在这里复制当前version、construction frontier、下一动作或readiness；这些易变事实只由Dossier拥有。本文件只保存已经接受的整题结构及其形成链。

## 整体现实—数学结构

用领域对象和数学对象连贯说明现实问题怎样被表示，观测/数据怎样进入，决策或估计对象是什么，关键约化、约束和评价怎样连接。只保留决定整题架构的内容；详细公式、推导、代码和数据给冻结自然制品路由。

## 原题—模型拓扑与跨问接口

按原题输出说明由哪个经Director反向重建的答案生成器直接承担，哪些Release只是Component、条件分支、判别器、算法部件、边界、情景生成器或验证工具，以及模型之间是共享基础、上下游、替代、条件并存还是独立。每条原题答案路径必须终止于具名答案生成器；Model Release和官方实例数字只是必要证据，不自动取得该身份。若组合引入新目标、约束、状态、估计量、权衡、选择、优化、预测或行动逻辑，它必须已有自己的Synthesis Candidate/Deep与Model Release；Director只可直接做不产生新科学命题的确定性接线、代入、单位换算和报告转换。

每个实际承担原题答案的模型各写一条权威绑定；`id`必须等于Dossier中的官方输出答案义务ID，route必须指向含`role=model`、released状态和有效`MODEL-CONSTRUCTION-AUTHORITY`的Candidate Exposition，其Model Construction还必须含同ID的`OFFICIAL-INSTANCE-RESULT`。紧邻自然段须反向说明官方答案怎样由实际生成器、答案改变型选择、决定性推导/比较和官方输入形成；合理替代若仍改变答案，只能作为显式条件分支或未闭合责任存在。它不是候选清单，只列当前Working Solution实际消费的answer-bearing模型：

`ANSWER-BEARING-AUTHORITY | id=<stable-answer-object> | kind=model-release | route=<run-relative-CANDIDATE_EXPOSITION.md>`

## 方案如何形成与为何采用

按科学因果说明当前整题结构由哪些候选碰撞、建设假设和共同basis动作形成，哪些探针、异常、反例或来源真正改变了模型、实验、答案、候选接口或资源。只保留塑造当前方案或重要条件分支的处置；普通no-delta和未采用对象留在对应Decision Workspace/Dossier route。新机制、预测、决策逻辑或答案结构必须路由到独立Synthesis Candidate/Deep及其Model Construction，不能作为本文件中的未实现设想吸收。

## 可执行整题答案

逐小问说明题面动作词、当前达到的答案强度、直接结果或策略、必要条件、单位、跨问依赖和现实含义。可行构造、best-found、局部结果、带界/近似保证、全局结果与不可判别不得互换；未完成义务继续留在当前建设前沿。

## 决定性科学载体

按原题动作路由当前整题架构实际依赖的Candidate Exposition、推导、代码/输入、原生输出、诊断/比较、plotting-native数据及`scientific-decisive`或`method/exposition`来源，并让后续Sourcebook能够恢复方案怎样形成和为什么采用。不得复制原件、审计矩阵、消息、gate、Sourcebook或论文页内安排；缺失的决定性建设链必须在freeze前显露。

凡会直接承担论文数字、表、图或采用结论的当前对象，在本节写一条严格身份行；`id`是稳定科学对象，`route`是Run-relative冻结原件，`blob`是scientific freeze commit中的Git blob：

`ADOPTED-AUTHOR-ROUTE | id=<stable-object-id> | route=<run-relative-path> | blob=<40-hex>`

只声明真正author-bearing的采用对象，不为所有研究文件建清单；正式freeze至少有一条。Sourcebook只能逐字引用这些身份，不得自行从旧候选或相邻CSV猜测“最新版本”。

## 有效边界与重开依据

说明当前整题结构依赖的高杠杆现实假设经过何种后果探针后被保留、校准、修订、条件化、鲁棒化、替换或判为当前不可区分，以及哪些新证据会使本方案结构或答案失效。紧凑主模型与参考仿真/高保真模型若并存，说明各自承担的决策、解释或检验作用；不强造复杂度，也不把不可识别复杂模型当作进步。不得在本节复制Dossier的一次性充分性状态、投资取舍、当前机会或下一动作，也不得写成“已无反例、已无风险、已无更多研究”的否定性证书。

只保留会改变整题结构、答案、答案强度或决定性证据的失效与重开触发。普通限制、论文表达缺口、当前投资安排、抽象可研究空间和已经退出的研究史不进入本文件；Git保存旧架构。
