# 论文阶段事件入口

本文件规定冻结前材料预检、科学—论文交接和连续论文生产；不是状态文件、第二Dossier或论文内容。科学状态仍由RUN、Dossier与三个科学owner切面拥有。

## 1. 冻结前材料预检

只有RUN明确授权`paper-material-preflight`时，当Director已经形成answer-bearing Working Solution且`work/director/SOLUTION_EXPOSITION.md`与当前Candidate Exposition一致、但Scientific Cut尚未冻结，才可建立一个只含当前建设材料的clean `preflight-basis-commit`。Director的充分性proposal、Release齐全或kernel-only授权都不能隐含这项权限。完成一次低成本产品探针后，只创建独立Paper Integrator并投递`paper-material-preflight`；它只检查决定性科学源、推导、引用和图源缺口，不能生产Blueprint、章节、正式图、摘要或PDF，也不能作为science gate的充分性正证。Visual不在此时常驻；真正的复合证据或专业构图需求由后续Blueprint触发Visual任务。

该任务不进入Open/Supervisor/Director的T0、authorization、science-start、Campaign Goal或heartbeat裁决。它只读题面、preflight basis、Solution/Candidate Exposition及点名原件、图源和实际采用来源；PREWRITE、Genre Profile、旧稿/审计、legacy候选和未路由研究森林延迟或禁读：

- Integrator对共享模型和每种不同答案形成方式完成正向答案形成链、反向证据链与整题关系重建；
- Integrator同时核理解现实场景、时空/机制、候选差异和数据形状所需的原生对象与可确定性重绘来源是否存在，但不在预检阶段设计或制作正式图。

Integrator只写一份preflight报告；无阻断时只绑定basis和实际重建的答案形成族，不生成ready marker或逐项通过清单。有内容时只记录：

- `不可写断裂`：当前答案缺可复建的形成/估计动作、决定性证据或事实来源；
- `可诚实写但存在科学上限`：足以写固定构造、有限比较或条件结论，但不足以写生成算法、收敛、最优性或更强机制；
- `论文原生制作缺口`：科学对象已存在，只缺出版级重绘、图注、章节组织或引用落位。

每项只写断裂因果链、已有证据、不处理的原题/论文后果、责任owner和最晚有用动作。Director裁决为补路由、补科学建设、修订采用对象、接受较弱而准确的答案或非必要退出。预检可以用材料断裂撤销Director尚未冻结的整题充分性主张，但不能替Director提出该主张、选择高杠杆假设或宣布科学充分。若模型、答案、候选关系、决定性证据或作者路由变化，同一Integrator只对Git diff触及的链做delta preflight。预检不得写Blueprint、正文、正式图、build、audit、Goal或质量marker，不得改变模型或claim，也不是第三gate。

三处边界共享同一科学原件但问题不同：Director充分性proposal主张“哪些Model Release现在承担原题答案及为何采用”；Supervisor science gate通过一次fresh技术恢复独立裁决“这些模型是否真的建成且科学承诺成立”；paper preflight只裁决“作者接口、图源和来源索引是否足以把已建成模型写成竞赛论文”。后两者不得复制Director的研究取舍；preflight不得在freeze后发明模型形成链，也不能作为science gate的正证。

## 2. Scientific Cut 与 science gate

Director把Scientific Cut、同basis Solution Exposition、实际采用/比较的Candidate Exposition与决定性原件形成clean scientific freeze commit，再用owner-direct native message投递：

`SCIENTIFIC-FREEZE-REQUEST | id=<science-event> | freeze-mode=<ordinary|external-forced> | scientific-basis=<cut-id@version;basis> | scientific-cut=<path> | scientific-freeze-commit=<40-hex> [...]`

Supervisor只核全题覆盖、原题目标强度、高影响义务、公平综合、共同祖先风险、关键复算，以及当前整题充分性主张是否同时具有可恢复构造、高杠杆假设的答案后果处置和对当前具名高价值动作的合理投资取舍；不遍历全部假设、不要求复杂模型或无攻击点，也不评价文字/视觉、作者材料组织或重选模型。它单写：

`SCIENTIFIC-FREEZE-GATE | id=<science-event> | state=<cleared|returned> | freeze-mode=<ordinary|external-forced> | scientific-basis=<cut-id@version;basis> | scientific-cut=<path> | scientific-freeze-commit=<40-hex> | owner=Supervisor [| authority-event=<event>]`

science gate不得包含Sourcebook或PREWRITE字段。Cut、关键原件或disposition改变即使旧gate失效；handoff gate不能重选科学。

ordinary gate还必须审no-delta/readiness的因果来源：peer制造的全局静默、`science-inert`或只等退休不得作为完成证据；若它进入冻结basis且缺少receiver-owned scope correction与恢复后的自然前沿，必须`returned`。这不要求用活动数量证明研究充分。

## 3. PAPER_SOURCEBOOK、PREWRITE 与 handoff gate

science gate cleared后，Director先读取同一科学边界下的`DOSSIER.md`、`open/CURRENT.md`和`supervision/CURRENT.md`，收束已经返回且会改变作者理解、答案边界、形成链、重开条件或正式答案对象的科学资本。需要采用的对象先按既有科学发布边界完成内容处置与选择性Git发布；未处置或未跟踪对象仍存在时不得启动编译。这不是要求Open穷尽可能性、停止正常科学责任或收编缓存/研究森林。随后Director才可顺序使用有界`science-handoff-compiler`从冻结Solution Exposition的原题—模型拓扑、各Model Construction和自然原件恢复需求链、技术链、来源链和视觉原生链，并亲自裁决收编和缺口。它只重组既有科学资本，不重新穿越研究森林或补造模型。随后同时形成：

- `paper/sourcebook/<SOURCEBOOK-ID>-vN.md`：作者首读面按整题结构、共同数学核和真实答案形成族连接现实对象、表示、推导、算法/固定构造、比较/诊断、图表原生数据、来源与现实答案；
- `paper/prewrite/<PREWRITE-ID>-vN.md`：只核答案、数字、公式、单位、条件、来源、复算、图源与claim边界。

Sourcebook身份区可以绑定paired PREWRITE，但作者首读建设面不得逐卡引用PREWRITE、重复“不能证明什么”或以claim校准作为主结构；已经接受的科学上限只在“当前可用建设范围”中正面说明一次。二者在同一个handoff commit提交，互不复制。Sourcebook还必须以三条`HANDOFF-CAPITAL-ROUTE`绑定该commit中的Dossier、Open CURRENT和Supervisor CURRENT精确blob；这些当前面只证明编译消费了同一三方内容边界，不成为论文叙事来源。Director从每个中心判断反向核对：

`题目要求 → 表示 → 推导 → 算法 → 输入 → 代码 → 原生输出 → 比较/诊断 → 图表数据 → 现实答案 → 来源`

决定性科学对象不存在且不能确定性恢复时必须science-return；只缺出版级重绘或索引时在交接前闭合。题面要求工作簿、表单、数据文件、图片或其他文件型答案对象时，官方输入复现必须生成并审计该对象，或消费Git内完整payload与确定性转换器形成同等对象；只复算标题数字、核模板表头或验证冻结JSON不能替代。Director以不同event投递`PREWRITE-HANDOFF-REQUEST`。Supervisor只审材料闭包、事实忠实、全题/claim覆盖及决定性证据/图源/复算/来源路由。cleared前必须在独立临时checkout运行`tools/check_paper_ready_specimen.ps1`：它递归跟随author-bearing、handoff-capital和正式recoverable route，拒绝机器绝对路径，并实际运行Sourcebook中的`REPRODUCE-FROM-OFFICIAL-INPUTS`。只核直接blob、在原工作树复算或只验证冻结结果不得通过。Supervisor单写：

`PREWRITE-HANDOFF-GATE | id=<handoff-event> | state=<cleared|returned> | science-gate=<route> | freeze-mode=<...> | scientific-basis=<...> | scientific-cut=<path> | scientific-freeze-commit=<40-hex> | sourcebook=<id@version;versioned-path> | sourcebook-commit=<40-hex> | prewrite=<id@version;versioned-path> | prewrite-commit=<same-40-hex> | owner=Supervisor [...]`

任一版本路径不在共同commit、三方capital route/blob不匹配、工作树blob漂移、commit不同、祖先错误、使用模板路径或缺口被掩盖都必须returned。该gate不是第三科学选择。gate若实际使用author route和正式复现入口以外的决定性对象来关闭blocker或确认答案映射，必须在gate正文声明`GATE-CONSUMED-ROUTE | id=<stable-id> | route=<run-relative-path> | basis=<40-hex>`；对象不在该basis且不能由basis内正式入口重建时不得cleared。

其中，冻结Solution Exposition须只为会直接承担正文数字、表、图或采用结论的对象声明`ADOPTED-AUTHOR-ROUTE | id=... | route=... | blob=...`；正式Sourcebook必须逐字复用全部且仅有的同组身份，并声明至少一个`REPRODUCE-FROM-OFFICIAL-INPUTS | id=... | route=<run-relative-pwsh-script>`。handoff checker核对象ID、route、freeze blob、Git祖先、递归恢复闭包、位置无关并实际运行官方输入复现；`VERIFY-FROZEN-RESULTS`可选但不能替代。它拒绝仍存在但已被取代的相邻材料；不判断模型是否应采用、搜索是否充分或科学数值是否正确。

## 4. Retirement 与解锁

两gate cleared后，Director再次核三个当前面相对handoff commit是否出现新的高影响科学或作者资本delta。存在时旧handoff失效并返回上述收束；只有纯生命周期字段变化不使母本失效。确认冻结后增量已处置时，Director才在Dossier单写：

`PAPER-PHASE-REQUEST | id=<handoff-event> | science-event=<science-event> | owner=Director | state=ready | paper-output-mode=<body-evaluation|competition-delivery> | freeze-mode=<...> | scientific-basis=<...> | scientific-cut=<path> | scientific-freeze-commit=<40-hex> | sourcebook=<id@version;versioned-path> | sourcebook-commit=<40-hex> | prewrite=<id@version;versioned-path> | prewrite-commit=<same-40-hex> | science-gate=<route> | handoff-gate=<route> | director-internal-science=settled | internal-boundary=<routes> [...]`

Open/Supervisor按同basis retirement：Open吸收已返回对象、固定最终切面并完成Campaign Goal；Supervisor完成当前观察、固定审计边界并停止自己的观察automation。有高影响delta则返回Director并使旧request失效；无delta才分别发送Goal-confirmed与observation-disabled-confirmed的唯一post-finalization ack。Director随后固定内部科学边界、完成science Campaign Goal并写finalization ack。

Steward只核request、双gate与三个owner终结事实，不复判科学内容。成立后RUN进入`unlocked`，并向完成preflight的相同Paper Integrator发送`paper-production-start`。task替换、preflight缺失、basis漂移或material-gap未处置均不得解锁。Paper任务idle/completed不得被heartbeat解释为科学owner故障。

## 5. 连续论文生产

固定母本论文实验使用`paper-experiment-start`窄入口。它必须绑定版本化实验`BOUNDARY.md`中的`specimen-commit`、`paper-system-source-repository/commit`、`paper-system-install-commit`、Sourcebook/PREWRITE身份和禁读范围，并在起笔前核当前HEAD包含母本与安装提交、工作树clean、输入均位于Git tree。source commit只在独立设计仓库核对象存在，不要求进入实验仓库或成为实验HEAD祖先；运行实际只消费install commit中的Git内副本。该入口只替代live Run的同Task preflight、双gate退休与unlock控制事实；不会伪造science owner或RUN状态，也不放宽冻结科学、作者输入隔离、连续生产、一次Judge/一次吸收和首个fixed为主样本的约束。探针失败必须在正文或正式图件生产前停止，不能空跑。

上述Git身份核验只检查仓库根、提交对象/祖先、绑定路径/blob和clean工作树；Git作者配置不代表角色权力，不要求`user.name/user.email`与Paper Integrator名称一致，也不得为探针改写配置。任务身份由Task、角色档案和事件边界拥有。

解锁后由完成preflight的同一Paper Integrator在自身Task创建paper-production Goal并确认active；Director不再拥有论文Goal或canonical正文。Integrator先读题面建立问题世界，再读取Solution Exposition并以Sourcebook定位采用解和共享对象。批量恢复技术材料之前，先建立薄`MANUSCRIPT_BLUEPRINT`与`paper/chapter-drafts/CONTENTS.md`，确定自然章节、题问覆盖、对象传递和每章预期建设。随后一次只恢复和建设一章，不再形成跨章节技术森林或独立`TECHNICAL_SYNTHESIS`。PREWRITE和最终结果对象只在该章自然叙事形成后按片段校准数字、单位、精度、条件和claim强度；不得改变章节主体与Blueprint结构。若校准迫使整题关系、方案形成链或中心解释结构性变化，必须返回handoff/Director。薄骨架完成后读取Genre Profile查漏并继续：

`薄MANUSCRIPT_BLUEPRINT分章＋持续Visual启动 → 风险自适应逐章建设草稿＋条件式缺口审查＋Visual增量协作 → 跨章协调 → canonical section逐章重构 → 全篇综合 → 结论/参考文献 → 有界摘要构造 → 完整candidate PDF → 一次Judge返回吸收 → 首个fixed PDF → 科学忠实性审计`

普通写作、来源、图表、语言和版面问题不得退出宏阶段或等待人类切换。只有改变Cut、缺决定性科学源或不可恢复产品/权限故障返回设计控制。

Integrator读取`.codex/agents/paper-integrator.toml`并单写paper CURRENT、薄章节目录、Blueprint、章节建设草稿、`paper/sections/*.tex`和canonical论文。Integrator可顺序复用同一贡献Task；同basis相邻章节只发该章Blueprint单元与新增原件delta，不重读稳定角色/Skill/题面/整份Sourcebook。章内材料按`compact|deep`自适应恢复，只有生成链、来源、代码—数据—结果、候选关系或图证出现答案关键风险时才启动独立覆盖。Blueprint只保存章节边界、对象传递、动作、预期载体与答案，不复制草稿技术细节。首版薄Blueprint形成时必须创建同一Visual Task；Visual先完成一次全篇视觉扫描，随后只按Blueprint/章节草稿/section delta持续工作，并单写figures CURRENT、sidecar与图源。

每次自然续接先从`paper/CURRENT.md`恢复当前宏阶段、进入该层的自然制品提交、唯一活跃章节和下一动作；跨层前必须先固定上一层制品及其Git提交。`paper/main.tex`是唯一编译入口，`paper/body.tex`只允许按Blueprint顺序`\input`已完成的`paper/sections/<domain>.tex`，不能承载正文。章节数量、名称和边界随题目变化，不由通用模板预设；单文件官方交付只可由构建工具确定性展开，不改变模块化作者源。

作者理解必须用领域和数学语言恢复问题世界、共同数学核、采用关系与结果解释。`paper/chapter-drafts/CONTENTS.md`在批量恢复技术前按自然章节投影题问、共享对象和依赖；固定输入复算且无形成争议的章内内容用compact，搜索/估计/调度/候选选择、多目标关系、来源断裂或高影响异常用deep。每份`paper/chapter-drafts/<domain>.md`都完整建设本章的现实—数学桥、推导、形成/重建过程、配置、比较、检验、表图、引用、答案和过渡；决定性路由、未采用材料及疑点只写末尾作者核验尾注。Integrator抽查决定性路由与标题性结果；只在答案关键风险存在时创建独立覆盖。缺口不得延迟到摘要或Judge。

薄Blueprint先裁决共享对象传递、替代/互补/派生/组合和真实冲突，再为每章保存继承对象、新困难/数学动作、预期载体、直接答案和下游输出；不复制精确数字、配置、事实边界或内部警告。每章建设草稿完成后立即反查：是否真正展开方案形成、推导/配置、比较、检验、图证和答案，是否改变章节边界或跨章对象；有变化只原位更新同一Blueprint。全部草稿可用后只做一次跨章去重、定义前置、详略和平滑过渡，再由Integrator逐章重构`paper/sections/<domain>.tex`，不得拼接贡献者文字或把核验尾注带入正文。`paper/body.tex`只装配完成章节。

章节建设草稿的主体从第一次成形就必须用具体领域对象、数学动作、比较和现实后果推进。后台Candidate、claim、gate、证书等级、材料恢复、读者路线、复核接口和作者提醒只留核验尾注；限制只在改变相邻结果解释时自然出现一次。Integrator在canonical阶段亲自重构并统一作者声音，不能直接拼接草稿。全篇完成后才调用`write-scientific-prose`做事实保持的连贯性审校；它不得用禁词替换、故意口语化或多轮humanize掩盖缺失的推导、形成链、图表或章节逻辑。

Visual从Blueprint阶段持续承担场景导向、模型解释、复合证据和专业构图的发现与建设。它先扫描全篇哪些科学关系仅靠现有文字/公式/表格仍不可见，以及看见后改变哪个判断，再将对象分为无需新增、作者普通量化、双方复合证据或Visual专业构图。它不接管普通表图，也不得从模型名或固定图型菜单猜图。数据/证据图只用冻结输入与确定性脚本；真实照片只有在改善场景理解且来源/许可可处理时采用；生成图不得承载科学证据。基础层无法忠实表达地图、网络、复杂三维或体场等对象时，Visual只返回精确`visual-capability-gap`并等待有界工具切片，不在正式Run静默安装或用廉价图替代。

Visual只交付图件资产及其最小科学语义：可编辑源、PDF/PNG、建议宽度/面板、冻结血缘、视觉编码、直接可见关系和非canonical图注草案，不交付章节论证包。Integrator独占正文与canonical LaTeX，以领域化文件名和唯一`fig:`标签自行完成“图前科学疑问与首次引用→图/图注→图后可见模式及其答案后果”。图号、正式图注、章节标题和解释段不得画入图源。插入后Integrator核论证，Visual只核最终尺寸、编码可读性、浮动位置和图形损坏；单独PNG/SVG通过不能进入candidate。

正文、正式图表、结论和参考文献稳定后，Integrator用现有贡献者槽位创建一个不继承先前论文贡献历史的fresh `abstract-construction` task。该贡献者完整读取`skills/compose-contest-abstract/SKILL.md`，只用题面、Genre Profile、当前标题、canonical正文、最终结果表、正式图/图注、结论/参考文献和submission profile形成`ABSTRACT_WORKSHEET.md`与一个候选摘要/关键词；禁止读取当前/旧摘要、Sourcebook、PREWRITE、Cut、gate、Blueprint、研究日志、旧稿/审计和同题范文，也不得写canonical LaTeX。工作底稿先按共享模型、依赖链或联合构造建立语义题组。开篇总述后，每组独立成段，以加粗“针对问题X”或“针对问题X和问题Y”开头并直接进入实际方法，不复述题意。设计、优化、调度或估计问须忠实显露正文已经成立的科学强度：有真实形成/选择链时写决定变量与分配/选择规则；冻结科学只支持固定可行构造、有限候选比较或条件结论时，就明确写采用的控制组织、重建方式与评价结果，不得由摘要阶段临时要求一个不存在的生成器。只有正文声称生成、优化或选择，却无法恢复相应方法，或者在既定科学强度下仍不能诚实回答原题时，才返回`upstream-content-gap`。

Integrator核正文依据后亲自写canonical摘要，再用Sourcebook、最终结果对象和PREWRITE只核遗漏、数字精度、单位、条件与claim，不得让后台顺序或语言重写摘要。发现正文遗漏先返正文，不能只塞摘要。开篇应交代对象、困难和总体路线；语义题组按上述题号入口各自成段。末段只有在增加真实跨问结论、统一贡献或应用价值时存在，不得以约束核验、网格稳定、证书边界或“不证明最优”收尾。写入后先直接读取TeX检查段落、加粗入口和措辞；只有确有标题换行、溢出、分页等版式风险时才渲染首页。不再创建单独首页读者；完整candidate的fresh Judge必须在全篇语境中明确检查摘要。摘要构造不创建Goal、Gate、状态文件或重复循环。

`body-evaluation`只生产标题、摘要/关键词、正文、正文AI简短声明、参考文献、正式图和PDF；到参考文献结束，不生成附录、AI详情附件、support包或delivery marker。`competition-delivery`须另有明确参赛授权。

## 6. 完整 candidate PDF、Judge 与首个fixed

candidate PDF完整渲染后创建一次fresh Judge Reader，显式使用Terra/medium。输入仅为本角色档案、官方题面/附件、Genre Profile、candidate PDF/hash和唯一写区；禁止Sourcebook、PREWRITE、Cut、gate、CURRENT、Dossier、Blueprint、论文源、sidecar、旧稿/审计与同题范文。

Judge只返回一次合并报告。Integrator对每项作`页内修复|以PDF页内证据证明误读|material/science-return`之一的内容处置，并只进行一次整体吸收；内部basis不能反驳评委真实无法恢复。仍需第二轮全篇教学即`paper-system-failure`。随后形成首个fixed PDF；它是能力主样本，后续修订不能倒推其成功。

## 7. fixed 后科学忠实性审计

首个fixed后只创建一个fresh、无父历史、只读的Scientific Fidelity Auditor。它读取fixed manifest/PDF、Sourcebook/PREWRITE、Cut、gate、必要冻结原件和sidecar，写`paper/audits/<id>-science.md`，裁决事实、数字、claim、来源、图文和Git basis忠实。评委/体裁轴已经由candidate前fresh Judge承担；fixed作为实验样本还可由用户或设计控制评价，但不再创建内容重复的Genre Auditor。任一Judge未处置的blocker或science blocker都阻止完成。

同basis局部问题最多允许一次合并paper-return和一个replacement build；必须改变Cut则science-return；全篇结构、摘要、视觉或体裁仍需宽泛重构则`paper-system-failure`。replacement fixed创建一个新的Scientific Fidelity Auditor；不重新开启Judge教学。

## 8. 构建与终态

构建工具只验证结构、Git basis、编译和渲染，不判断论文质量。`body-evaluation`可发布`outputs/current-evaluation.json`、`outputs/paper-evaluation.pdf`与`PAPER-EVALUATION-BUILD`，其quality始终pending-audit。

只有candidate Judge返回已完成一次内容处置、Scientific Fidelity audit为`state=complete; blockers=none`、Integrator paper Goal成功complete且无未处置返回时，Integrator才可在Director单写的Dossier中请求记录`PAPER-EVALUATION-COMPLETE`或正式`DELIVERY-COMPLETE`；Director只核科学finalization身份与写区，不重写论文质量结论。marker必须绑定同一fixed build/manifest、Judge route/hash和science audit route/hash；Steward只核结构和owner终结事实，不代签或复判质量。

## 9. 输入隔离与恢复

- W04必须从同一P1a新工作树派生，禁止读取W03正文、Brief、Map、PDF、审计或生产历史。
- 运行期作者、持续Visual、Judge和Scientific Fidelity Auditor不得读取同题范文；设计控制只在成稿后冷审。
- 论文角色读取决定性科学route时使用`tools/read_frozen_artifact.ps1`与绑定commit，禁止把工作树同路径当冻结证据。
- paper CURRENT只保存当前事件、Sourcebook/PREWRITE/Blueprint路由、当前动作、Judge处置和science audit状态；详细材料与历史留在自然制品和Git。
- 结构检查通过、文件多、页数接近目标或两个audit完成都不能单独证明建模或论文质量。

从既有只读specimen反复做论文实验时，不伪造完整Run的T0、Campaign、heartbeat或owner状态。实验在`work/system-experiments/<id>/BOUNDARY.md`绑定specimen commit、通用paper-system source commit和本工作树paper-system install commit，并明确禁止旧W尝试与同题范文；构建使用`-PaperExperimentBoundary`验证这些身份、Sourcebook/PREWRITE共同handoff和Git祖先。该窄入口不能用于普通Run，也不能跳过Sourcebook/PREWRITE或科学freeze校验。
