---
name: findskills
displayName: "🔎 FindSkills — ClawHub 技能搜索（本地 CLI）"
description: >
  用本机已安装的 hgta23/findskills 开源 CLI 搜索 OpenClaw / ClawHub 技能库。
  当用户问「有没有能做 X 的技能」「帮我找个技能」「ClawHub 上有什么」，
  或需要中文关键词搜技能时使用。与 find-skills 技能的区别：find-skills 跨
  skills.sh / clawhub / GitHub 三个源做综合对比与安全扫描；本技能只查 ClawHub，
  但走本地 CLI、支持中英双语与标签/作者语法，适合快速试探 OpenClaw 生态。
emoji: "🔎"
license: MIT
---

# FindSkills（本地 CLI 版）

把开源项目 [hgta23/findskills](https://github.com/hgta23/findskills)（MIT）装在本机，
通过命令行搜索 ClawHub 技能库。

## 何时用

- 用户问「有没有能做 X 的技能」「帮我找个技能」「ClawHub 上有什么」
- 想用**中文关键词**搜 OpenClaw 技能
- 只是想快速看一眼某个方向有没有现成技能

**不要用**它做跨平台对比或安全审查 —— 那用 `find-skills` 技能（多源 + 扫 SKILL.md）。

## 运行方式

安装位置：`D:\code\web-ui\tools\findskills`（本机已 clone + npm install）

```powershell
# 推荐：走技能自带脚本
powershell -NoProfile -File "$env:USERPROFILE\.agents\skills\findskills\scripts\find.ps1" search "巡检"

# 等价于直接调 CLI
node D:\code\web-ui\tools\findskills\src\index.js search "巡检"
```

## 命令

| 命令 | 作用 |
|---|---|
| `search <关键词>` | 搜索技能（支持 `tag:xxx`、`author:xxx`） |
| `search-from <来源> <关键词>` | 指定来源（clawhub / github / base） |
| `info <技能名>` | 技能详情 |
| `related <技能名>` | 相关推荐 |
| `recommend <兴趣1> <兴趣2>` | 按兴趣推荐 |
| `popular` | 热门技能 |
| `sources` | 各来源可用状态 |
| `help` | 帮助 |

## 使用要点

1. **优先英文关键词**：`inspection`、`drone`、`pdf` 命中率明显高于中文；中文会先走语言检测再翻译。
2. **善用标签**：`search "data" tag:python` 比纯关键词准。
3. **主站为空会自动走镜像**，日志出现 `尝试从镜像站获取` 属正常。
4. **相关性一般**：结果按质量分排序而非语义，返回 10 条里可能只有 2–3 条相关，要给用户做二次筛选。
5. 安装命令形如 `clawhub install <slug>`，把 slug 和来源链接一并给用户。

## 输出处理

- CLI 输出为中文文本，直接摘录关键字段：名称 / 来源 / 描述 / 标签 / 质量评分 / 安装命令 / 链接。
- 结果为空或明显不相关时，换 2–3 个近义词再搜一次，仍没有就如实说「没找到」，不要硬凑。

## 故障排查

| 现象 | 处理 |
|---|---|
| `Cannot find module 'axios'` | `cd D:\code\web-ui\tools\findskills; npm install` |
| 中文乱码 | 用 `scripts\find.ps1`（已设 UTF-8） |
| 接口全空 | 换网络或稍后重试；ClawHub 接口变动时改 `src/sources/clawhub-source.js` |
| Windows 下异常 | 备选：https://github.com/spsz831/find-skills-windows |
