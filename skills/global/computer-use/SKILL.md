---
name: computer-use
description: 在本机 Windows 桌面上"看屏幕 + 动手"：先截图再用 read_image 读图识别界面，然后用鼠标点击/拖拽/滚轮、键盘输入/快捷键完成操作。当用户说"帮我打开某个软件/在界面上点一下/自动化操作桌面/截图看看现在屏幕/控制我的电脑/演示一下怎么点/computer use/电脑操作"时使用；也用于 GUI 验证、填表、批量点按钮、排查界面问题。纯文件读写、命令行能完成的任务不要用。
---

# 电脑操作（Windows Computer Use）

这套东西就是 Cursor / Claude Computer Use 的同类能力，只是把"模型"换成当前 Agent：
**截图 → 读图定位 → 合成鼠标键盘事件 → 再截图复核**。

## 位置与调用

脚本固定在这里，不要复制到别处：

```text
%USERPROFILE%\.agents\skills\computer-use\scripts\cu.ps1
```

一律这样调用（每个动作都是独立进程，走 pwsh 工具）：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\.agents\skills\computer-use\scripts\cu.ps1" <命令> [-参数 值 ...]
```

输出是**单行 JSON**，成功 `"ok":true`，失败 `"ok":false,"error":"..."` 且退出码 1。

## 核心循环（必须遵守）

1. `shot` 截图 → 用 **read_image** 打开 PNG（不读图等于闭眼操作）。
2. 在图里找目标，换算成**物理像素坐标**。
3. 执行 `click` / `type` / `key` / `drag` / `scroll`。
4. **再 `shot` 一次复核**。没生效就换坐标或换方法，别重复盲点。
5. 每步只做一个动作；批量操作之间留 200~500ms。

## 命令表

| 命令 | 作用 | 关键参数 |
| --- | --- | --- |
| `info` | 屏幕尺寸、DPI、光标、前台窗口 | — |
| `shot` | 截图存 PNG | `-path`、`-grid 100`、`-maxwidth 1280`、`-x -y -w -h` |
| `move` | 移动光标 | `-x -y` |
| `click` | 点击 | `-x -y`（省略=当前位置）、`-button left/right/middle`、`-count 2` |
| `drag` | 拖拽 | `-x1 -y1 -x2 -y2`、`-button`、`-steps 24` |
| `scroll` | 滚轮 | `-delta 3`（正=上，负=下）、可带 `-x -y` |
| `type` | 输入文本（支持中文） | `-text "..."`、`-paste`（走剪贴板，最稳）、`-interval 1` |
| `key` | 快捷键/单键 | `-keys "ctrl+s"`、`"alt+tab"`、`"enter"`、`"f5"` |
| `windows` | 列窗口 | `-filter 标题片段`、`-process 进程名` |
| `focus` | 激活窗口到前台 | `-hwnd 123` 或 `-title "记事本"` |
| `active` | 当前前台窗口 | — |
| `launch` | 启动程序 | `-path notepad`、`-arguments "..."` |
| `wait` | 等待 | `-ms 800` |

示例：

```powershell
$cu = "$env:USERPROFILE\.agents\skills\computer-use\scripts\cu.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -File $cu shot -path "$env:TEMP\cu\1.png" -grid 100
powershell -NoProfile -ExecutionPolicy Bypass -File $cu click -x 742 -y 312
powershell -NoProfile -ExecutionPolicy Bypass -File $cu type -text "你好，世界" -paste
powershell -NoProfile -ExecutionPolicy Bypass -File $cu key -keys "ctrl+s"
powershell -NoProfile -ExecutionPolicy Bypass -File $cu windows -filter 记事本
```

## 坐标规则

- 坐标是**屏幕物理像素**，原点在虚拟桌面左上角（单屏时就是屏幕左上角）。脚本已做 per-monitor DPI 感知，别自己再换算缩放。
- `shot` 返回 `image.width/height` 与 `screen.width/height`。默认不缩放，两者相等；带 `-maxwidth` 时按 `image.width / screen.width` 反算。
- 读图时图片可能被客户端二次缩小显示，**按比例估坐标**：物理x = 图上x / 图上宽 * screen.width。
- 拿不准就用 `-grid 100` 截图：绿线标的是**物理像素坐标**，直接读线旁的数字。
- 点击前把光标挪过去看一眼再点更稳：`move` → `shot` → `click`。

## 焦点与安全

- **输入前必须确认焦点**：先 `active` 或 `windows` 看窗口标题，必要时 `focus -hwnd`，再 `type`。否则字会打进别的窗口（包括用户正在聊天的窗口）。
- 用户正在操作同一台电脑时，**先问一句再抢焦点**。抢焦点前记下原前台窗口 `hwnd`，结束后 `focus` 还回去。
- 截图会拍到屏幕上的一切（聊天记录、密码框、邮件）。别把截图内容复述给无关的人，也别把含敏感信息的 PNG 留在公网目录；用完删掉。
- 以下动作**必须先问用户**：删除/覆盖文件、发送消息或邮件、付款下单、修改系统设置、安装软件、关闭未保存的工作。
- UAC 提权窗口、登录界面（安全桌面）收不到注入事件，只能让用户自己点。
- 不要把手输密码当成默认方案；必须输入时让用户自己敲。

## 常见故障

| 现象 | 处理 |
| --- | --- |
| `ok:false, no matching window` | 标题要精确片段；先 `windows` 看实际标题 |
| 点了没反应 | 可能被遮挡或没激活；先 `focus`，再点；自绘控件改用键盘操作 |
| 中文输入乱码 | 改用 `-paste`（剪贴板模式） |
| 双击变单击 | 用 `-count 2`，间隔已内置 60ms |
| 拖拽失败 | 调大 `-steps`（如 40），或改用键盘（Shift+方向键） |
| 截图全黑 | 锁屏、UAC 安全桌面、或受保护的视频层；让用户解锁 |
| 坐标偏移 | 多屏/缩放环境先跑 `info` 核对 `screen` 与 `monitors` |
| 窗口坐标是 -32000 | 该窗口已最小化；先 `focus` 再重新 `windows` / `shot` |

## 收尾

- 操作完把窗口和光标恢复到用户原样（必要时 `focus` 回原窗口）。
- 临时截图删掉：`Remove-Item "$env:TEMP\cu\*.png"`。
- 汇报时只说结论和结果，不要贴大段截图内容。
