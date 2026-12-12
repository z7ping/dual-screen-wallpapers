# AgentTown MVP（实验版）

独立的双屏 Agent 办公室壁纸。**没有 AgentLens、Node 服务、数据库或常驻采集进程**，仅使用 Windows PowerShell 原生 Hook 和 HTML Canvas。

## 安装（Windows + Lively WebView2）

1. 下载本目录文件，保留 `agenttown.html`、`codex.json`、`claude.json` 在同一目录。脚本 `write-state.ps1` 和 `generate-hooks.ps1` 放在稳定的用户目录。
2. 在 Lively 设置中选择 WebView2，导入 `agenttown.html`，选择 Span。Lively 可能复制导入文件；在 Lively 库中打开该壁纸所在文件夹，确认真正被使用的 HTML 路径，并将两个初始 JSON 复制到该文件夹。
3. 在 PowerShell 执行 `.\generate-hooks.ps1 -StateDirectory "实际壁纸目录"`。生成两份配置片段，不修改已有配置。
4. 将 Codex 片段的 hooks 合并到用户 `~/.codex/hooks.json`（如设置了 CODEX_HOME 则使用其目录），将 Claude 片段的 hooks 合并到 `~/.claude/settings.json`。保留已有 hooks，避免重复注册；重启/重新加载 Agent，Codex 用 /hooks 审查并信任新增 Hook。若 PowerShell 执行策略阻止脚本，先检查并按自己的安全策略处理，不要求全局关闭执行策略。
5. 发起一个真实任务，观察壁纸状态变化。每 2 秒读取文件；只有收到 Hook 才展示相应活动。

## 最小验收

先不改 Agent 配置，使用以下命令测试读写链路（**仅验收，不代表真实 Agent 执行**）：

```powershell
'{"hook_event_name":"UserPromptSubmit"}' | powershell.exe -NoProfile -File .\write-state.ps1 -Source codex -StateDirectory "实际壁纸目录"
'{"hook_event_name":"Stop"}' | powershell.exe -NoProfile -File .\write-state.ps1 -Source codex -StateDirectory "实际壁纸目录"
```

应分别显示收到任务与当前轮次已结束，删除状态文件应显示等待数据。测试后恢复初始 JSON，再验证真实 Hook。普通浏览器直接打开 file:// 可能因浏览器安全限制无法读取 JSON；不要关闭全局浏览器安全设置。当前方案以 Lively WebView2 同目录映射为前提。

## 边界

- 每种 Agent 只展示最近一次 Hook 事件；并发会话不汇总，不能据此断言所有会话都空闲。超过 15 分钟未收到事件显示状态未知（长时间执行也可能变未知）；不会模拟繁忙、完成或失败。
- 不保存原始 prompt、工具参数、路径、会话标识或输出；只写来源、状态和 UTC 时间。无远程访问，无控制能力。
- Canvas 960×270、12 FPS 上限，状态轮询 2 秒；资源占用须实机测量。
- Windows PowerShell、真实 Codex / Claude 以及 Lively 导入后实时读取仍待实机验收。本版不修改原有三款壁纸和下载 ZIP。

参考：[Lively WebView2](https://github.com/lively-community/lively/wiki/Web-Player)、[Codex Hooks](https://developers.openai.com/codex/hooks)、[Claude Code Hooks](https://code.claude.com/docs/en/hooks)。
