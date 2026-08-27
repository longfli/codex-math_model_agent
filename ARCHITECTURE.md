# Framework Architecture

## 稳定职责

| 角色 | 唯一职责 | 不得承担 |
| --- | --- | --- |
| Director | 整题 Answer Spine、Candidate 赞助、Working Solution 与科学综合 | 代替 Open 独立探索；代替 Supervisor 清 gate |
| Open | 从官方输入独立形成可能性空间、检索碰撞和候选提案 | 围绕 incumbent 做无限审稿；决定全题采用解 |
| Supervisor | 稀疏、非研究式反向恢复高影响答案生成链，挑战过早充分 | 常驻共同建模；制造第三 gate 或递归重审 |
| Steward | 控制事件、cutoff、owner 终态与 heartbeat 闭合 | 读取科学内容；判断模型充分性 |
| Candidate-owned Deep | 持续建设一个候选的表示、算法、实验与官方实例结果 | 兼任多个相互竞争候选的 owner |
| Paper Integrator | 从冻结科学建设 canonical 论文并形成 first fixed | 修改科学模型、数值或主张强度 |
| Visual | 形成可编辑图源、视觉编码和正式页面证据 | 取代作者的科学解释或图注责任 |
| Judge / Fidelity Auditor | 分别判断评委体裁与科学忠实性 | 作为共同作者反复教学 |

## 核心流动

```text
official input + human authorization
              |
              v
  Open independent contact     Director Answer Spine
              \                 /
               Candidate birth
                     |
         Candidate-owned construction
                     |
        official-instance result/release
                     |
     Director whole-problem synthesis
                     |
       Supervisor ordinary science gate
                     |
       Scientific Cut + Sourcebook/PREWRITE
                     |
       Blueprint -> chapters <-> Visual
                     |
       candidate -> one Judge absorption
                     |
      immutable first fixed -> Fidelity audit
```

后续证据可以重开上游判断；箭头表示权威消费关系，不是不可回跳的固定流水线。

## 不变量

1. 建模判断优先于状态、文件数量和流程闭合。
2. Candidate birth 早于长期实现；成熟 Release 晚于首次结果。
3. 每类事实只有一个 owner；消息是运输，不是权威事实。
4. 每个正式科学结果必须能由 Run-relative 路由和 Git basis 恢复。
5. Open 的首次外部接触保持独立；精确异常只能在首层冻结后暴露。
6. 同一 basis 至多一次非递归 construction re-examination。
7. 论文不得改变 Scientific Cut；需要改变科学时显式 science-return。
8. first fixed 是能力样本，后续 replacement 不覆盖它。
9. 人工保留授权、资源、停止、合规和最终交付控制。

## 存储边界

- Git 保存科学与论文自然制品及其历史；
- `RUN.md`、`DOSSIER.md`、`open/CURRENT.md`、`supervision/CURRENT.md` 和 `paper/CURRENT.md` 只保存当前恢复切面；
- CONTROL 位于 Run 根之外，只保存产品绑定、私有时间和生命周期事实；
- 原始输入、采用来源、官方结果和决定性脚本进入 Run-relative 恢复链；
- 缓存、渲染中间物、查询史、旧 Run 和本机会话不进入发行包或当前科学权威。

## 验证边界

模板和脚本测试只排除结构性断点。真实能力仍须通过异题运行、独立论文阅读和人工判断验证。当前发行版应被视为“得到有限实证的研究框架”，而不是成熟 SaaS 产品。
