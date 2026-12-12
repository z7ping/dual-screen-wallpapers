# 双屏动态壁纸

把两台显示器拼成一个鱼缸，展开一幅青绿山水长卷，或看看太空空间站来往的飞船。三款壁纸都用 WebGL 实时绘制，图片已嵌入 HTML，下载后可以离线运行。

**[下载三款壁纸（ZIP）](https://raw.githubusercontent.com/z7ping/dual-screen-wallpapers/main/dual-screen-wallpapers.zip)**

## 怎么用

1. 在 Windows 电脑上解压下载包，双击任意一个 HTML 文件，用浏览器预览。
2. 按 Win + P 选择「扩展」，在系统显示设置里按实际位置左右排列两块屏幕。
3. 打开 [Lively Wallpaper](https://github.com/rocksdanister/lively)，添加解压后的 HTML 文件，在显示器布局中选择跨屏显示（Span）。

制作时用的是两台并排的 1920 × 1080 显示器。其他比例下画面可能会有裁切或拉伸。如果只看到静态画面或空白，请先检查浏览器是否支持 WebGL。

## 黑尾大勾水族箱

选择 `aquarium.html`。48 条鱼分成三群，在沉木和水草之间来回游动。鱼的外形由 AI 参考黑尾大勾绘制。

![鱼群穿过双屏水族箱](preview/aquarium-wide.gif)

## 千里江山图

选择 `landscape.html`。飞鸟掠过山间，江面上有一条缓缓移动的帆船。这是一幅 AI 辅助创作的青绿山水场景。

![山间飞鸟和江上帆船](preview/landscape-wide.gif)

## 太空空间站

选择 `space-station.html`（V3）。空间站的圆环横跨两块屏幕，飞船沿不同航线从圆环前后经过。留意右侧的停靠口，还能看到飞船进出。

![太空空间站与来往的飞船](preview/station-wide.gif)

## [清明上河图](qingming-scroll/README.md)

五艘船沿汴河往返，虹桥上的行人遇雨撑伞，入夜后酒楼和船舱次第亮灯。默认 15 分钟走过一昼夜。

[下载独立壁纸](https://raw.githubusercontent.com/z7ping/dual-screen-wallpapers/main/qingming-scroll/qingming-scroll.html) · [查看四种场景和交互预览说明](qingming-scroll/README.md)。本作单独下载，未包含在上方三款壁纸的 ZIP 中。

![汴河夜市与船灯](qingming-scroll/preview/night.jpg)

## AgentTown · AI Agent 动态壁纸

- [原版 AgentTown](agenttown/README.md)：原有版本，继续独立使用。
- [AgentTown V2 · 分层研发中心（预览）](agenttown-v2/README.md)：方案 C 的八工位，兼容原状态协议；[独立 HTML 下载](https://raw.githubusercontent.com/z7ping/dual-screen-wallpapers/main/agenttown-v2/agenttown-v2.html)。

两版互不覆盖，不包含在上方三款壁纸的原有 ZIP 中。
