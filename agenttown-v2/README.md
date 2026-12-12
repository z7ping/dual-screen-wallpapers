# AgentTown V2 · 分层研发中心

独立于 `agenttown/`，不修改原版、原 Hook 和原采集器。延续方案 C：双层办公室、八个工位、城市落日、楼梯和休息区。中央柱子对准双屏接缝；人物、屏幕与状态牌独立绘制，底图没有写死的 Agent、任务进度或工作人物。

## 下载与使用

- [下载独立 HTML](https://raw.githubusercontent.com/z7ping/dual-screen-wallpapers/main/agenttown-v2/agenttown-v2.html)（右键另存为）。背景及人物素材已内嵌，无需额外美术文件，单文件可离线预览。
- 双击 HTML 查看场景；地址末尾添加 `?demo=1` 查看明确标注的演示动画。
- 推荐两块 1920×1080 显示器，Lively 选择 Span（跨屏）。原画为 2172×724，32:9 按宽度等比裁切上下边缘，中央柱子位于接缝。较窄屏幕完整显示场景。

## 并存安装（Windows / Lively WebView2）

1. 保留原壁纸和已有采集任务。独立导入 V2 HTML，选择 Span；右键定位 V2 实际使用的文件夹，确认包含 `agenttown-v2.html`。
2. 下载本目录的 `install-mirror.ps1`、`mirror-state.ps1` 到同一固定位置。源目录为原版实际写入 `codex.json`、`claude.json`、`agents.json` 的目录；目标为 V2 实际 HTML 目录。两者不能相同。

```powershell
.\install-mirror.ps1 -SourceDirectory '原壁纸状态目录' -StateDirectory 'V2 实际目录'
```

升级本版时同时替换 HTML 和 `mirror-state.ps1`；旧 HTML 不支持新快照。已有任务下一次执行新脚本时自动生效，或重新执行安装命令。新 HTML 在快照尚未生成时兼容旧 JSON，快照存在但过期或损坏时不会回退旧数据。若停用镜像改用直接适配器，配置 `source: "local"`。

脚本先镜像一次，再注册当前用户的专用任务，每分钟运行约 55 秒，每 2 秒检查，禁止并发；无需重配原 Hook。若已安装 P0 镜像任务，将新版 `mirror-state.ps1` 替换到原任务指向的脚本位置即可，也可重新执行安装命令。若下载脚本被 Windows 标记为来自网络，请先审查，再仅对这两个文件执行 `Unblock-File`，不要全局降低执行策略。

卸载只删除 V2 镜像任务：

```powershell
.\install-mirror.ps1 -Uninstall
```

`file://` 普通浏览器为静态预览，不读取 JSON。真实状态依赖 Lively WebView2 本地资源映射或本地 HTTP；无需 Node 服务，不关闭浏览器安全设置。

## 真实状态与人物动作

| 观测来源 | 默认 Agent | 表现 |
|---|---|---|
| Hook | Codex、Claude Code | 最近任务/工具事件：短时人物操作动画；最近审批事件：暖色提示；轮次结束/中断事件：示意人物离开工位。均不是整个 Agent 的实时运行状态 |
| 文件/进程 | Orca、Pi、OMP、DSH | 近期文件活动：人物缓慢动作，不播放确认执行动画；进程存在：待机；无近期活动：工位为空 |
| 可选 Hook 或探测 | Hermes、WorkBuddy | 默认未接入，无人物和工作灯光；提供已确认信号后才显示 |

Hook 的任务活动、工具和审批事件在 120 秒后过期；其他事件在 15 分钟后过期。镜像快照及文件采集结果在 120 秒后过期。源文件缺失、损坏或读取失败分别显示无数据、未知或不可读，不再使用旧镜像继续播放工作动画。长任务可能超过 120 秒无新事件，此时显示过期而非断言空闲。原版 Hook 每种 Agent 只保留最后一次事件，无法汇总并发会话，也无法保证审批仍待处理。动作是观测信号的视觉隐喻，不是真实任务内容、任务完成度或会话总数。屏幕抽象线条不读取任何代码或提示词。

## 工位信息

铭牌第一行显示 Agent 名称和信号来源；第二行显示最近观测状态和真实时间戳（例如 `最近工具调用 · 事件 18秒前`、`近期文件活动 · 文件 30秒前`、`检测到进程 · 检测 刚刚`）。进程检测时间与任务开始时间无关。镜像过期显示镜像时间；无可信时间戳不虚构时间。演示模式只显示“演示”，未知工位不播放工作动画。两行铭牌与公告板均复用原有场景锚点；人物缩小并添加接触阴影，减少整体摇摆，不更改背景或帧率。未采集任务摘要、会话数量；工具名称仅支持可选白名单字段，旧 Hook 不自动提供。

## 场景动态与工具细节

- 默认开启 `ambient` 和 `dayCycle`，可在 `agenttown-config.json` 分别设为 `false`。本地时间驱动柔和的明暗/色彩变化；保留原落日底图，并非真实换景或太阳移动。窗内云雾、城市微光、环境光与 Agent 状态无关，减少动态效果模式停止云雾/城市微光动画。
- 活动工位拥有不同的柔和屏幕反光；人物淡入及返回/离开工位使用平滑过渡，仍复用现有单帧人物素材，不是逐帧打字或步态。休息区仅在明确标注的演示模式下展示（真实空闲信号尚未接入）；缺失、过期、未知时立即清除人物。
- 兼容可选 `toolName`：数据源真实提供白名单内的工具名称时，例如 `{"version":1,"source":"codex","state":"tool","updatedAt":"<真实事件时间>","toolName":"apply_patch"}`，铭牌显示“调用 · 修改文件”，不展示参数、路径、提示词或任务摘要。旧 Hook 不提供此字段，仍显示“最近工具调用”，不自动猜测工具或任务。需要新版镜像脚本才能转发该可选字段。

## 动画帧率

默认 30 FPS。可在实际壁纸目录的 `agenttown-config.json` 中设置 `"fps": 12`、`30` 或 `60`，例如 `{"version":1,"fps":60,"slots":[]}`，重新加载壁纸后生效。12 FPS 为省资源模式，60 FPS 为高流畅模式；实际帧率取决于显示器刷新率、浏览器及硬件。普通 file:// 预览使用默认帧率；系统减少动态效果设置下为 2 FPS。

## 自定义八个工位

将 `agenttown-config.example.json` 复制为 V2 实际目录下的 `agenttown-config.json`，调整 `id`、`name`、`source`、`enabled`，重新加载壁纸。允许部分覆盖默认分配；`enabled: false` 隐藏该工位的牌和角色。工位几何位置固定（`upper-1` 至 `upper-4`、`lower-1` 至 `lower-4`）；增加第九个物理工位需要新增美术场景。Agent ID 使用小写字母、数字、连字符或下划线，必须唯一。配置非法时回到默认并提示。

- `hook` / `optional`：从原版状态目录读取符合 version=1 的 `<id>.json`；镜像任务将观测和文件健康状态原子写入 `mirror-observations.json`。字段为 `version`、`source`、`state`、`updatedAt`，不采集任务内容。
- `local`：真实适配器直接写入 V2 目录时使用此来源，绕过镜像（仍校验事件格式和过期时间）。
- `poll`：从原版 `agents.json` 的 `sources[id]` 读取，不改变原采集器。
- `probe`：由 V2 镜像任务读取用户明确配置的本地进程名和/或会话目录，独立写入 `probe-agents.json`；不刷新旧版 `agents.json` 的时间戳。每 10 秒探测一次，目录只检查当前层、最多 512 个文件的修改时间，不读取文件内容。文件近期活动只代表观察信号，进程存在只代表就绪。

网页和镜像脚本都按 `slot` 继承默认值。例如 `{"slot":"upper-3","source":"probe","processName":"已核实的进程名"}` 会沿用 Hermes 的 ID 和名称。配置变更后，重新加载网页，并等待镜像任务下一次启动以读取新配置。

例如，已在本机核实某个 Agent 的进程名称及会话目录后，可以按以下形式替换一个工位（名称、路径均为示例，必须换成你实际核实的值）：

```json
{"version":1,"slots":[{"slot":"upper-3","id":"myagent","name":"My Agent","source":"probe","processName":"已核实的进程名","sessionDirectory":"%USERPROFILE%\\实际会话目录"}]}
```

Hermes、WorkBuddy 的具体路径及 Hook 尚未实机核实，默认不自动探测。需要时按上述机制配置，避免硬编码猜测路径。

## 源文件与验收

Windows 下运行 `python tests/test-mirror.py`，可在临时目录验证工位继承、禁用和配置错误回退。测试不注册计划任务。

`wallpaper.template.html` 是可编辑源代码；`scene.webp`、`actors.webp`、`walkers.webp` 是底图和两组透明人物素材。`python build-wallpaper.py` 重新生成独立 HTML，`python build-wallpaper.py --check` 验证输出一致。

`python tests/test-wallpaper.py` 可在安装 Python Playwright 和 Chromium 后运行；也可以用环境变量 `CHROMIUM_EXECUTABLE` 指定 Chromium。使用实际 HTML 与内存状态夹具，不向真实 Agent 发送任务。检查状态、配置、八个工位、内嵌素材、屏幕接缝、状态切换及无脚本错误。实际 Windows 计划任务、Lively 文件读取及 GPU/CPU 占用尚待实机确认；动画默认上限 30 FPS，可配置 12/30/60 FPS，后台页面暂停绘制，减少动态效果设置下为 2 FPS。
