# AgentTown V2 · 分层研发中心（预览）

独立于 `agenttown/`，不修改现有 Hook、采集器或旧壁纸。已确认方案 C 的八工位：Codex、Claude Code、Hermes、Pi、DSH、OMP、WorkBuddy、Orca。前六种现有采集来源为 Codex/Claude/Orca/Pi/OMP/DSH；Hermes 与 WorkBuddy 预留，不自动采集。现有美术为固定人物，首版只实现屏幕与灯光动态，独立人物动画尚未实现。

## 预览

保留 `agenttown-v2.html`、`scene.webp` 在同一个目录。双击 HTML 可静态预览；在地址末尾添加 `?demo=1` 预览模拟状态（明确显示演示模式）。推荐双屏 3840×1080。原概念图比例 3:1，实际渲染等比铺满并上下裁切。

## 并存安装（Windows / Lively WebView2）

1. 保留原 AgentTown 壁纸及配置。V2 独立导入，选 Span；确认 Lively 实际使用目录包含 V2 HTML 与 scene.webp，不要覆盖旧文件。
2. 若 V2 与旧状态目录相同，无需镜像。若为不同目录，先测试单次镜像（`SourceDirectory` 为旧壁纸实际 JSON 目录；`StateDirectory` 为 V2 实际 HTML 目录）：

```powershell
.\mirror-state.ps1 -SourceDirectory '旧壁纸实际目录' -StateDirectory 'V2 实际目录'
```

3. 确认后可在 Windows 任务计划程序中每分钟调用一次上述命令，并加 `-LoopSeconds 55 -IntervalSeconds 2`（禁止并行实例）。不需要改原来的 Hook；已有采集器继续写旧目录。V2 读取同目录状态文件。停止该任务即可关闭镜像。

`file://` 浏览器预览不会读取 JSON；真实状态仍依赖 Lively WebView2 的本地资源映射，与旧版相同。请勿关闭浏览器全局安全设置。

## 状态说明

- Codex / Claude Code：现有 version=1 的单 Agent JSON；15 分钟过期。
- Orca / Pi / OMP / DSH：现有 agents.json；采集超过 120 秒显示过期，文件活动仅显示“近期活动”，不是确认正在执行。进程存在不代表忙碌。
- Hermes / WorkBuddy：可选兼容 JSON（source 分别为 hermes / workbuddy）；未提供则显示未接入。
- 只显示每种 Agent 最近观测信号，不统计并发会话或任务完成度。无 Node 服务，无任务内容采集。
- `slots` 是配置入口，可调整 8 个工位的来源、名称、位置和屏幕区域。更多工位需要新的对应美术场景。

## 验收边界

Chromium 3840×1080 夹具已核对八工位、真实格式状态解码、采集过期及图像显示。夹具替换网络读取与美术加载，不代表真实 Lively、PowerShell 镜像或 Agent Hook 已验证。12 FPS 动画上限；实际资源占用待测。美术资源须与代码同目录；正式仓库待提交完整 scene.webp。
