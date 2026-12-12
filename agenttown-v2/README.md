# AgentTown V2 · 分层研发中心（预览）

独立于 `agenttown/`，保留原版及其 Hook、采集器。方案 C 八工位：Codex、Claude Code、Hermes、Pi、DSH、OMP、WorkBuddy、Orca。其中六种已有采集来源；Hermes、WorkBuddy 预留，未接入时不模拟执行。当前为静态人物、状态驱动屏幕和灯光的预览版。

## 下载与预览

- [下载独立 HTML](https://raw.githubusercontent.com/z7ping/dual-screen-wallpapers/main/agenttown-v2/agenttown-v2.html)（右键另存为）。美术已内嵌，单文件即可离线打开；`scene.webp` 是保留的美术源文件，无需单独安装。
- 双击 HTML 即可预览；地址末尾加 `?demo=1` 查看明确标记的演示状态。
- 推荐 3840×1080，Lively 选择 Span（跨屏）。3:1 源图在 32:9 下等比裁切上下边缘，保留八个工位；窄屏按比例完整显示。屏幕接缝与人物分层仍待下一批视觉优化。

## 并存安装（Windows / Lively WebView2）

1. 原 AgentTown 不需要卸载或更换配置。单独导入 V2 HTML，选择跨屏 Span；右键壁纸定位 Lively 实际使用的文件夹，确认包含 `agenttown-v2.html`。
2. 下载本目录的 `install-mirror.ps1` 和 `mirror-state.ps1` 到同一固定位置（例如项目目录），在 PowerShell 中执行下列命令。源目录填原 AgentTown 实际写入 `codex.json`、`claude.json`、`agents.json` 的位置；目标填 V2 实际 HTML 目录。两者不能相同。

```powershell
.\install-mirror.ps1 -SourceDirectory '原壁纸状态目录' -StateDirectory 'V2 实际目录'
```

脚本先镜像一次，再创建当前用户的 V2 专用计划任务（每分钟运行约 55 秒，每 2 秒检查，禁止并发）。不修改原 Hook，不启动 Node 服务。下载脚本若被 Windows 标记为来自网络，请先审查，再对这两个文件执行 `Unblock-File`；不要全局降低执行策略。

卸载仅删除 V2 镜像任务：

```powershell
.\install-mirror.ps1 -Uninstall
```

手工测试一次状态镜像仍可直接执行 `mirror-state.ps1 -SourceDirectory ... -StateDirectory ...`。`file://` 普通浏览器为静态预览；实际状态依赖 Lively WebView2 的本地资源映射或本地 HTTP 预览。不要关闭浏览器安全设置。

## 状态说明

- Codex / Claude Code：现有 version=1 单 Agent JSON，15 分钟过期。
- Orca / Pi / OMP / DSH：现有 agents.json，采集超过 120 秒显示过期；文件活动仅是“近期活动”，进程存在不代表正在执行。
- Hermes / WorkBuddy：预留兼容 JSON，未接入时如实显示；不统计并发会话或任务完成度。
- 目前工位映射在 HTML 的 `slots` 中；固定八个美术位置。
- 原文件删除或采集停止后，V2 使用已有时间戳判定过期，不把旧状态当成实时数据。

## 验收边界

P0：自包含美术、离线预览、八工位与状态映射可在 Chromium 验证。Windows PowerShell 计划任务及实际 Lively 实机验收待完成。12 FPS 动画上限，实际资源占用待测。P1：人物分层、真实状态动作和工位视觉仍待完善。
