# 论文生产贡献请求

- Contribution ID；真实 Task ID（创建前为 `pending-launch`）；父角色（Paper Integrator 或 Visual Argument Lead）：
- Run 根、角色档案、本 REQUEST、唯一 RESULT/自然制品目录绝对路径：
- 请求锚点、cleared science gate、cleared handoff gate、当前 freeze mode/scientific Cut ID/version/basis/path、scientific freeze commit、版本化 PREWRITE ID/version/path、PREWRITE commit 和同 basis paper-phase 解锁回执：
- 父角色已核对的 Git blobs：scientific Cut blob / PREWRITE blob；孩子只读这些锚定输入，不读 `paper/PREWRITE.md` 路由页：
- 贡献类型：`chapter-draft-construction`、`chapter-material-coverage`、`source-lineage`、`abstract-construction` 或 Visual 的单一图件任务；同一请求只选一种：
- 唯一局部对象：一个薄Blueprint章节单元、一个已完成章节草稿的材料覆盖、引文谱系，或figure ID/version/语义契约：
- 为什么值得独立贡献；哪些观察会改变父角色的表达或图件判断：
- 必读本章Blueprint单元、`paper/chapter-drafts/CONTENTS.md`对应项、PAPER_SOURCEBOOK相关入口与精确生产者脚本/数据/结果/来源；首次任务另读题面，后续同basis章节只给delta。可见范围与禁止读取的Dossier/研究地形/旧Run/同题范文：
- 允许与禁止 claim、固定术语/符号/单位或视觉编码：
- 唯一输出、完成/允许失败条件和最晚有用时间：
- 稳定读集：同一Task、同一basis下已经读取且本请求不得重读的角色/Skill/题面/Sourcebook对象；本次只新增的delta路由：

若类型为`chapter-draft-construction`，对象由薄Blueprint章节单元界定。REQUEST必须先判断本章材料的`compact|deep`深度并说明理由。输出按`paper/chapter-drafts/_TEMPLATE/CHAPTER_DRAFT.md`形成详细建设草稿：另一位作者不重读研究森林也能恢复本章的现实—数学桥、推导、方案形成/固定重建、算法配置、比较、检验、表图、引用、答案和过渡。主体使用领域和数学语言，不能写成材料清单、审计报告或免责声明集合；决定性路由、未采用材料、无法定位/冲突和PREWRITE校准只放作者核验尾注。共同模型只写本章新增关系。

`chapter-material-coverage`不是固定第二步。只有核验尾注、父级抽查或相邻章节显示答案关键的生成链、来源、代码—数据—结果、候选关系或图证可能断裂时才触发。可见输入只限争议对象及必要原件和章节草稿；报告决定性差异及正文后果，并返回`chapter-draft-ready|scientific-content-gap|material-routing-gap|chapter-construction-failure`。没有触发条件时，父Integrator抽查后直接验收。

若类型为`abstract-construction`，可见输入只能是官方题面、Genre Profile、当前标题、canonical正文至参考文献、最终结果表、正式图/图注、结论和submission profile；显式禁读当前/旧摘要、Sourcebook、PREWRITE、Cut、gate、Blueprint、研究日志、旧稿/审计和同题范文。`ABSTRACT_WORKSHEET.md`须先按共享模型、依赖链或联合构造给出语义题组及分组依据；开篇总述后，每组独立成段，以加粗“针对问题X”或“针对问题X和问题Y”开头并直接进入方法，不复述题意。每组记录方案形成/选择或推断链、独立评价/验证、结果和现实含义；设计/优化/调度/估计问还要记录决定变量及控制分配/选择规则。固定方案评价/验证不得补位方案形成/选择；缺少后者时RESULT必须返回`upstream-content-gap`，即使同时提供诊断用部分候选。只有存在真实跨问结论或应用价值时才另写末段。唯一输出为该工作底稿、一个候选摘要/关键词和RESULT。此类型不填写或读取孩子侧Scientific Cut/PREWRITE blob；父Integrator在返回后自行做事实核验。

父角色写REQUEST；孩子单写指定章节草稿候选、条件式覆盖报告、来源映射、摘要工作底稿或RESULT。相邻章节优先follow-up同一Task；basis未变时REQUEST只给章节delta，不要求重读稳定角色/Skill/题面/整份Sourcebook。真正独立覆盖才建fresh任务。孩子不得修改Sourcebook、PREWRITE、MANUSCRIPT_BLUEPRINT、两个CURRENT、canonical LaTeX/Bib、其他图件或科学制品，也不得继续委派。
