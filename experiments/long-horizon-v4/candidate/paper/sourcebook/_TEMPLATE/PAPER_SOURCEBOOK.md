# 论文建设材料母本（正式版本模板）

本模板由 Research Director 在 scientific freeze gate cleared 后复制到 `paper/sourcebook/<SOURCEBOOK-ID>-v<正整数>.md`。正式 Sourcebook 从冻结Solution Exposition的原题—模型拓扑、各Model Release的`MODEL_CONSTRUCTION.md`及其自然原件重构作者材料链；它不重新遍历研究森林，也不在freeze后补造模型。它不是论文草稿、研究史、文件清单、第二 PREWRITE 或 claim ledger。

作者首次恢复采用解时，只读“作者首读建设面”及其点名科学原件，不读取 paired PREWRITE。身份区可以绑定 PREWRITE，但首读建设面不得把 PREWRITE 条目当作科学来源、章节顺序或叙事依据。

## 冻结与交接身份

- 状态：`not-ready`
- scientific Cut ID / version / basis：尚无。
- scientific Cut artifact path：尚无。
- scientific freeze commit：尚无。
- frozen Solution Exposition path：尚无；必须是scientific freeze commit中的Run-relative路径。
- frozen Solution Exposition blob：尚无；必须与上述路径在scientific freeze commit中的Git blob一致。
- PAPER_SOURCEBOOK ID / version：尚无；必须与正式文件名一致。
- paired PREWRITE ID / version / path：尚无。
- handoff commit：由 handoff gate 外部绑定；必须同时包含本 Sourcebook 与 paired PREWRITE。
- cleared science gate / handoff event：尚无。

以下三行在正式版本中各保留且仅保留一次，blob必须来自共同handoff commit。它们只固定母本编译时的三方内容边界，不把CURRENT当作论文来源：

`HANDOFF-CAPITAL-ROUTE | owner=Director | route=DOSSIER.md | blob=<handoff-commit-blob>`

`HANDOFF-CAPITAL-ROUTE | owner=Open | route=open/CURRENT.md | blob=<handoff-commit-blob>`

`HANDOFF-CAPITAL-ROUTE | owner=Supervisor | route=supervision/CURRENT.md | blob=<handoff-commit-blob>`

## 作者首读建设面

以下各节只保存正向建设材料、当前采用关系和冻结科学原件路由。不得逐卡重复“不能证明什么”、claim 等级、审计结论或 PREWRITE 路径；科学上限只在“当前可用建设范围”中准确说明一次。

## 全题建设主线

从题目对象出发说明现实困难、共同表示、关键约化、各问新增的决策/约束/评价对象、真正的跨问依赖，以及当前 Working Solution 是单一路线、组合还是条件并存。逐条沿冻结原题—模型拓扑进入Model Construction；共享机制只说明一次。Component只作为模型输入或验证接口出现，不能被整理成答案模型。

## 共同数学核与关键约化

说明状态、变量、几何/统计/优化表示怎样从现实对象产生，哪些约化使问题可计算，以及公共输入、输出和观测关系怎样连接各问。只路由承担这些关系的冻结推导、代码、数据和原生结果。

## 逐问建设材料

先按Model Construction中已经存在的真实形成方式分组，再映射到原题各问。例如：方案生成或搜索、参数估计、固定构造复评、候选比较、验证与后果传播。每个实际形成族连接：

`现实任务 → 数学动作 → 输入与配置 → 方案/估计/固定对象怎样获得 → 决定性计算或实验 → 比较/采用依据 → 标题性结果 → 现实答案`

不得把固定对象的复评写成不存在的生成算法，也不得为不适用环节建立空栏。共享形成链不按题号重复；每个公式、数字、实验和结果入口给出精确冻结科学路由及其有限作用。

## 模型关系与结果解释

说明采用、组合、条件并存和决定性拒绝对象之间的关系；哪些异常、比较或后果探针真正改变了选择；结果为何呈现当前数量级、形状或权衡。只保存能帮助作者解释模型和答案的二阶科学材料，不用免责声明代替建设。

## 图表与页面原生材料

路由场景/几何/机制对象、逐点数据、预测与残差、参数轨迹、profile、fold、窗口/分支、候选比较、敏感性/鲁棒性长表、生成代码与固定参数。写清单位、坐标/事件、列/维度语义、许可/来源和允许的确定性变换；不得从摘要量重建不存在的科学对象。

## 来源与引用谱系

只收实际支撑当前方法、定义、参数语义、数值处理、验证标准或科学判断的来源。每项保留作者/机构、标题、日期/版本、原始入口、页/节/式/表定位、Bib 字段、有限证据角色及对应正文对象。事后核验标为 `method/exposition` 或 `external-consistency`，不得伪称驱动原 Campaign。

## 当前可用建设范围

用正面、一次性的方式说明冻结材料实际能够建设到什么强度，以及哪些更强叙事没有形成。例如可准确说明“现有原件支持对给定构造的重建、比较和复评，未形成生成该构造的搜索链”。本节不预写论文免责声明；具体数字、条件、精度和禁止升级由 paired PREWRITE 在 P1 事实校准时处理。

## 复建入口与材料闭包

- 标题性结果的输入、程序、环境、命令/入口和原生输出路由：尚无。
- 正文正式图的确定性重绘入口：尚无。
- 冻结对象一致性验证（可选）：`VERIFY-FROZEN-RESULTS | id=<stable-id> | route=<run-relative-pwsh-script>`；只能证明冻结结果/图源与预期一致，不支持“可复现母本”结论。
- 官方输入复现入口（必需）：至少一条 `REPRODUCE-FROM-OFFICIAL-INPUTS | id=<stable-id> | route=<run-relative-pwsh-script>`；脚本必须从自身Git checkout读取官方输入，运行决定性生产链，重建答案承载数字、表图数据和必要诊断，并输出同ID的`OFFICIAL-INPUT-REPRODUCTION | id=<stable-id> | state=pass | outputs=<nonempty>`。题面要求工作簿、表单、数据文件、图片或其他文件型答案对象时，脚本还须在隔离输出位置生成并审计该对象，或运行Git内完整payload与确定性转换器形成同等对象，并在`outputs`中点名；不得下载、读取原Run工作树、只核模板表头或只对冻结JSON/CSV作一致性检查。
- 已确认的科学缺口：尚无；若会改变 Cut 或阻断原题答案，必须 science-return。
- 已确认的索引/整理缺口：尚无；须在 handoff 前闭合。
- 非必要或明确退出的材料：尚无；给出与当前正文判断无关的理由，不复制文件清单。

## 采用对象的作者路由

逐字复用冻结 `work/director/SOLUTION_EXPOSITION.md` 中全部且仅有的 `ADOPTED-AUTHOR-ROUTE` 身份行。它们只覆盖会直接承担正文数字、表、图或采用结论的对象；不得把 superseded 候选、相邻 CSV 或事后整理结果替换进来：

`ADOPTED-AUTHOR-ROUTE | id=<stable-object-id> | route=<run-relative-path> | blob=<scientific-freeze-blob>`

## Director 验收声明

- 已从每个中心判断反向核到表示、推导、算法、输入、代码、原生输出、比较/诊断、图表数据、现实答案与来源：尚未声明。
- 决定性路由及其递归`RECOVERABLE-SCIENCE-ROUTE`均存在于 scientific freeze 或同一 handoff Git tree；handoff checker已在独立临时checkout运行上述官方输入复现入口，没有工作树外绝对依赖：尚未声明。
- 三条`HANDOFF-CAPITAL-ROUTE`与handoff commit中的Dossier、Open CURRENT和Supervisor CURRENT blob一致；编译后至请求前没有未处置的高影响科学或作者资本delta：尚未声明。
- Sourcebook 的作者首读面负责建设性恢复且不依赖 PREWRITE；paired PREWRITE 只核事实与 claim，二者没有互相复制或掩盖缺口：尚未声明。
