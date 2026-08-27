# Run 私有外部控制面

本文件只供设计控制主任务与生命周期守护 task读取，必须位于科学 Run 根之外。它保存真实产品观察和私有外部时间，不保存科学判断、普通科学消息或 owner 动态 Goal 镜像。

## 实例绑定

- Run 标识：`{{RUN_ID}}`
- Run 根绝对路径：`{{RUN_ROOT}}`
- 候选来源 Git commit：`{{CANDIDATE_SOURCE_COMMIT}}`
- Director thread / host / 宿主根：`{{DIRECTOR_TASK_BINDING}}`
- Open thread / host / 宿主根：`{{OPEN_TASK_BINDING}}`
- Open scientific-root：`{{OPEN_SCIENTIFIC_ROOT}}`
- Supervisor thread / host / 宿主根：`{{SUPERVISOR_TASK_BINDING}}`
- Supervisor scientific-root：`{{SUPERVISOR_SCIENTIFIC_ROOT}}`
- Steward thread / host / 宿主根：`{{STEWARD_TASK_BINDING}}`
- Steward scientific-root：`{{STEWARD_SCIENTIFIC_ROOT}}`
- 唯一 heartbeat automation ID：`{{HEARTBEAT_AUTOMATION_ID}}`
- heartbeat 目标 Steward task：`{{HEARTBEAT_TARGET_TASK_ID}}`

## 私有时间

- 真实科学授权开始时间：`{{PRIVATE_START_TIME}}`
- T+3 控制面检查点：`{{PRIVATE_T3_CHECKPOINT_TIME}}`
- T+8 外部撤权：`{{PRIVATE_T8_CUTOFF_TIME}}`
- 计划 cutoff：`{{SCHEDULED_CUTOFF}}`
- 生效 cutoff 事件：`{{EFFECTIVE_CUTOFF_EVENT}}`

未来事实发生前不得进入 Run、Git 或科学消息。科学侧只见 RUN 中的竞赛时间。
三个私有时间必须与 RUN 的四个科学时间来自同一个 `[DateTimeOffset] T0`：本面依次为 `T0/T0+3h/T0+8h`，RUN依次为`T0/T0+48h/T0+70h/T0+72h`，全部保留同一显式时区偏移。`paused/routing-ready`时两面所有时间均为`not-started`；进入`running`时不得只填T0或任意递增时间。

`计划 cutoff`只保存尚未生效的`scheduled-cutoff; identity=<id>; kind=cutoff; authority=<authority>; effective-at=<explicit-offset time>; targets=<bound owners>; state=scheduled`。`生效 cutoff 事件`在边界前必须为`none`，只能由Steward调用`tools/resolve_scheduled_cutoff.ps1 -Materialize`后写成同identity的`effective-cutoff`；Steward不得把计划行本身当作控制事件。私有T+3/T+8或短试跑cutoff不得复制到`science-start`、Campaign Goal objective、RUN科学CURRENT或普通消息；owner不得依据墙钟自行终止。

## 每 Run 实例门证据

- 当前 phase：`{{CONTROL_PHASE}}`
- 四任务身份、绝对路径、权限与角色入口探针：`{{TASK_AND_PERMISSION_PROBES}}`
- paused preflight 及 start-release running checker 的命令、CONTROL 绝对路由与结果：`{{PREFLIGHT_RECEIPT}}`
- heartbeat automation 产品 view/read 的 target、完整 Prompt 与唯一性：`{{AUTOMATION_VIEW_D}}`
- Open science authorization 投递与 owner 回执路由：`{{OPEN_AUTHORIZATION}}`
- Supervisor science authorization 投递与 owner 回执路由：`{{SUPERVISOR_AUTHORIZATION}}`
- Director science authorization、owner 回执与读题前次序：`{{DIRECTOR_AUTHORIZATION}}`
- Campaign Goal 产品资格原始证据路由：`{{CAMPAIGN_GOAL_PRODUCT_QUALIFICATION}}`
- Campaign liveness 一次恢复使用：`{{CAMPAIGN_LIVENESS_RECOVERY}}`
- 人类阶段/资源事件：`{{HUMAN_STAGE_RESOURCE_EVENTS}}`

允许 phase 仅为 `draft`、`tasks-binding`、`routing-ready`、`running`、`failed-before-director-read`、`checkpoint-recorded`、`cutoff-in-progress`、`closed`。三个非 Director scientific-root 必须都实例化为上方同一 `Run 根绝对路径`，不能使用各自 projectless host-root；heartbeat/resume 的 role/CURRENT/Skill 绝对路由只从该 shared scientific-root 生成。本面不保存普通消息或 owner 动态 Goal 镜像；Campaign资格字段只路由专用无科学产品验收的原始证据，liveness字段只保存每个owner是否已使用唯一恢复及产品调用结果。人类事件字段只保存设计控制核过的原始措辞、authority、identity、kind、scope、有效边界、目标和产品投递结果；不保存科学处置，不把readiness/resource/extension改成新phase。automation事实必须来自产品view。三个授权ack都只作字面control事件处理，不调用Skill/web/docs、不读科学输入且不创建Goal。三ack后只允许由同一T0完整写入两面时间和`active/running`，紧接着以本文件绝对路径运行非模板checker；原始PASS写入上方既有receipt前不得发送首个`science-start`。checker FAIL由设计控制显式发布首start前bootstrap-abort，不能补填后继续。每次`science-start`产品结果立即写入对应owner authorization既有字段；三次成功后以既有`STARTUP-ABSORB`向Steward交权，吸收前heartbeat只no-op且不得写本面。完整release checker PASS或任一start成功后，T0及全部派生时间不可倒写，后续失败必须向全部已授权owner发送同事件撤权、核Goal边界后再关闭。

## 论文与外部生命周期证据

- Director PAPER-PHASE-REQUEST 与 Supervisor gate 路由：`{{PAPER_PHASE_REQUEST}}`
- paper-retire / re-gate 控制事件、一次重投与 owner ack/delta：`{{PAPER_LIFECYCLE_EVENTS}}`
- paper-phase unlock / evaluated / delivered / interrupted 产品投递：`{{PAPER_PHASE_RESULT}}`
- T+3 Run HEAD、精确工作树和四 task 可恢复性：`{{T3_CHECKPOINT_FACTS}}`
- T+8 稳定撤权事件与首次投递：`{{T8_CUTOFF_DELIVERY}}`
- cutoff 控制事件一次重投与 owner ack/未确认边界：`{{CUTOFF_ACK_BOUNDARY}}`
- heartbeat 禁用/删除的产品确认：`{{HEARTBEAT_DISABLED_CONFIRMATION}}`
- 归档与人工恢复入口：`{{ARCHIVE_AND_MANUAL_RECOVERY_ROUTE}}`

Steward 只对自己发送的 authorization、paper 与 cutoff 控制事件保留至多一次重投证据。普通科学 native message、incoming identity、artifact 内容和科学 reply 不进入 CONTROL。
所有终态都复用本节既有字段：外部撤权在三个owner完整ack与heartbeat删除确认后写`closed`；正文实验关闭记录 Director `PAPER-EVALUATION-COMPLETE` 的 build/manifest/audit及`evaluated/closed`；正常交付记录 `DELIVERY-COMPLETE` 的 build、四个路由、support hash及`delivered/closed`。`HEARTBEAT_DISABLED_CONFIRMATION`记录产品off/deleted。RUN写`stopped/closed`前，当前phase必须已经是`closed`；任一终态失败不得保留CONTROL closed。evaluation不得冒充delivery，不新增终态字段、不发送cutoff，也不改标题或字段标签。
