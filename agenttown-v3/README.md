# AgentTown V3 · 双屏工作室预览版

[黄昏预览](sunset.jpg) · [夜间预览](night.jpg) · 两张图均使用演示数据和指定时间。

- 将 `demo.html` 与 `agenttown-v3.html` 放在一起，双击前者查看演示。演示每 5 秒切换状态，不访问真实数据。
- 正式入口为独立文件 `agenttown-v3.html`，所有运行素材均已内嵌。浏览器直接打开时显示离线场景，工位为空。推荐使用 3840×1080 跨屏布局。
- 背景沿用 V2 的落日插画，人物、杯子、蒸汽及环境动画由 Canvas 绘制。清晨、白天、黄昏和夜间按本机时钟调色，未制作独立时段背景，太阳位置固定。
- 楼板和地面铭牌展示最近观测，s、m、h、d 表示距观测的秒、分、小时、天数。活跃、调用工具和请求审批来自近期 Hook 事件，最长保留 120 秒。文件活动与进程就绪只表示观察到的信号。离席与沙发休息为示意动作。公告板只列部分状态，数字不一定相加等于八。
- 默认忙碌时 30 FPS，空闲时上限 8 FPS，减少动态效果时 2 FPS。后台暂停绘制。

## 可选的独立接入

在 Lively 中新增导入 `agenttown-v3.html`，选择 Span 并定位新壁纸实际目录。不要覆盖 V2 或把 V2 镜像目录作为原始来源。将本目录的两个 PowerShell 脚本一起保存在固定位置，从脚本目录运行以下命令，把两个路径替换为实际目录。

```powershell
.\install-mirror.ps1 -SourceDirectory '原版写入状态的目录' -StateDirectory 'V3 实际目录'
```

专用任务名称以 `AgentTown-V3-StateMirror-` 开头。运行 `.\install-mirror.ps1 -Uninstall` 只移除 V3 任务。无需修改原版 Hook 或 V2 任务。状态读取依赖 WebView2 本地资源映射或本地 HTTP。工位配置可沿用 [V2 配置格式](../agenttown-v2/README.md#自定义八个工位)，将 `agenttown-config.json` 放在 V3 目录，重载页面并等待镜像任务下一轮启动。

## 验证范围

运行 `python build-wallpaper.py` 从模板和 scene.webp 生成 HTML，追加 `--check` 做一致性检查。浏览器测试 `python tests/test-wallpaper.py` 需要 Python Playwright 和 Chromium，支持 CHROMIUM_EXECUTABLE。Windows 下 `python tests/test-mirror.py` 仅操作临时目录。

已检查 Chrome 演示、模拟观测、工位边界、昼夜切换、离席和休息区逻辑、减少动态效果以及独立镜像脚本。尚未验收 Lively 实机跨屏、V3 计划任务、真实状态联动和长期资源占用。
