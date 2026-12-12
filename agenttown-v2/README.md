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

脚本先镜像一次，再注册当前用户的专用任务，每分钟运行约 55 秒，每 2 秒检查，禁止并发；无需重配原 Hook。若已安装 P0 镜像任务，将新版 `mirror-state.ps1` 替换到原任务指向的脚本位置即可，也可重新执行安装命令。若下载脚本被 Windows 标记为来自网络，请先审查，再仅对这两个文件执行 `Unblock-File`，不要全局降低执行策略。

卸载只删除 V2 镜像任务：

```powershell
.\install-mirror.ps1 -Uninstall
```

`file://` 普通浏览器为静态预览，不读取 JSON。真实状态依赖 Lively WebView2 本地资源映射或本地 HTTP；无需 Node 服务，不关闭浏览器安全设置。

## 真实状态与人物动作

| 观测来源 | 默认 Agent | 表现 |
|---|---|---|
| Hook | Codex、Claude Code | 执行/工具：独立人物轻微操作动画、屏幕抽象数据线；等待：人物停顿、暖色提示；结束/中断：由工位走向旁边待机位置 |
| 文件/进程 | Orca、Pi、OMP、DSH | 近期文件活动：人物缓慢动作，不播放确认执行动画；进程存在：待机；无近期活动：工位为空 |
| 可选 Hook 或探测 | Hermes、WorkBuddy | 默认未接入，无人物和工作灯光；提供已确认信号后才显示 |

状态文件过期（Hook 15 分钟、采集 120 秒）、不可读或未知时，工位为空。动作是观测信号的视觉隐喻，不是真实任务内容、任务完成度或会话总数。屏幕抽象线条不读取任何代码或提示词。

## 动画帧率

默认 30 FPS。可在实际壁纸目录的 `agenttown-config.json` 中设置 `"fps": 12`、`30` 或 `60`，例如 `{"version":1,"fps":60,"slots":[]}`，重新加载壁纸后生效。12 FPS 为省资源模式，60 FPS 为高流畅模式；实际帧率取决于显示器刷新率、浏览器及硬件。普通 file:// 预览使用默认帧率；系统减少动态效果设置下为 2 FPS。

## 自定义八个工位

将 `agenttown-config.example.json` 复制为 V2 实际目录下的 `agenttown-config.json`，调整 `id`、`name`、`source`、`enabled`，重新加载壁纸。允许部分覆盖默认分配；`enabled: false` 隐藏该工位的牌和角色。工位几何位置固定（`upper-1` 至 `upper-4`、`lower-1` 至 `lower-4`）；增加第九个物理工位需要新增美术场景。Agent ID 使用小写字母、数字、连字符或下划线，必须唯一。配置非法时回到默认并提示。

- `hook` / `optional`：从原版状态目录镜像符合 version=1 的 `<id>.json`，或由真实适配器直接写入 V2 目录。字段为 `version`、`source`、`state`、`updatedAt`；不复制其他内容。
- `poll`：从原版 `agents.json` 的 `sources[id]` 读取，不改变原采集器。
- `probe`：由 V2 镜像任务读取用户明确配置的本地进程名和/或会话目录，独立写入 `probe-agents.json`；不刷新旧版 `agents.json` 的时间戳。每 10 秒探测一次，目录只检查当前层、最多 512 个文件的修改时间，不读取文件内容。文件近期活动只代表观察信号，进程存在只代表就绪。

例如，已在本机核实某个 Agent 的进程名称及会话目录后，可以按以下形式替换一个工位（名称、路径均为示例，必须换成你实际核实的值）：

```json
{"version":1,"slots":[{"slot":"upper-3","id":"myagent","name":"My Agent","source":"probe","processName":"已核实的进程名","sessionDirectory":"%USERPROFILE%\\实际会话目录"}]}
```

Hermes、WorkBuddy 的具体路径及 Hook 尚未实机核实，默认不自动探测。需要时按上述机制配置，避免硬编码猜测路径。

## 源文件与验收

`wallpaper.template.html` 是可编辑源代码；`scene.webp`、`actors.webp`、`walkers.webp` 是底图和两组透明人物素材。`python build-wallpaper.py` 重新生成独立 HTML，`python build-wallpaper.py --check` 验证输出一致。

`python tests/test-wallpaper.py` 可在安装 Python Playwright 和 Chromium 后运行；也可以用环境变量 `CHROMIUM_EXECUTABLE` 指定 Chromium。使用实际 HTML 与内存状态夹具，不向真实 Agent 发送任务。检查状态、配置、八个工位、内嵌素材、屏幕接缝、状态切换及无脚本错误。实际 Windows 计划任务、Lively 文件读取及 GPU/CPU 占用尚待实机确认；动画默认上限 30 FPS，可配置 12/30/60 FPS，后台页面暂停绘制，减少动态效果设置下为 2 FPS。
