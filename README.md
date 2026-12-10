# codeskill · 开源能力库

把本机与开源社区里的 Agent 技能（`SKILL.md`）、工具和开源项目汇总进一个仓库，长期维护，并能一键渲染成一页可浏览的技能大全。

- 站点：http://127.0.0.1:8137
- 镜像：`codeskill:local`（nginx:alpine，纯静态）
- 数据：构建时扫描 `skills/` 生成，运行时不挂载宿主机路径

## 仓库结构

| 路径 | 说明 |
|---|---|
| `skills/global/` | 全局技能副本（来自 `~/.agents/skills`、`~/.claude/skills`，去重后统一存放） |
| `skills/project/` | 项目专属技能副本（来自各项目 `.claude/.agents/.cursor/skills`） |
| `catalog/global-lock.json` | 技能来源记录：GitHub 仓库、commit、安装时间（开源溯源用） |
| `build/generate.py` | 扫描 `skills/`，生成分类、统计与页面数据 |
| `data/copy.zh.json` | 技能中文标题与一句话介绍 |
| `data/exclude.json` | 排除名单：部署 / 数据库类敏感技能不入库、不上页 |
| `data/builtin.json` | DSH 内置技能（本机目录里没有的） |
| `data/examples.json` | 页面上的效果示例条目 |
| `public/` | 静态站点（Liquid Glass 风格） |
| `tools/sync-from-machine.ps1` | 从本机各技能目录同步到 `skills/` |
| `tools/sources.json` | 技能来源目录清单（换机器时改这里） |
| `docs/` | 规范与规划文档：中文化规范、[软件开发团队规划](docs/软件开发团队规划.md) |

## 快速开始

```powershell
cd D:\open-code-skill\codeskill

# 1. 从本机同步技能（幂等，可反复跑）
powershell -ExecutionPolicy Bypass -File .\tools\sync-from-machine.ps1

# 2. 构建镜像并启动
docker compose up -d --build
start http://127.0.0.1:8137
```

```powershell
docker compose ps          # healthy = 正常
docker compose logs -f
docker compose down
```

## 日常维护

| 场景 | 做法 |
|---|---|
| 本机新装了技能 | 跑 `sync-from-machine.ps1`，再 `docker compose up -d --build` |
| 技能内容更新 | 同上（脚本按内容哈希判断，只复制变化的目录） |
| 技能被卸载 | 跑 `sync-from-machine.ps1 -Prune` 删除仓库里已不存在的副本 |
| 只想重建索引 | `docker compose build`（构建阶段重新扫描 `skills/`） |
| 改中文名称 / 介绍 | 编辑 `data/copy.zh.json`，重建 |
| 调整分类 | 编辑 `build/generate.py` 里的 `CATEGORY_RULES`，重建 |
| 新增技能来源目录 | 编辑 `tools/sources.json` |

同步脚本会打印：新增 / 更新 / 未变 / 排除 / 同名跳过 / 移除 的数量。

## 中文化要求（硬性）

所有进入本库的技能、工具、项目条目，必须在 `data/copy.zh.json` 里同时有中文 `title` 和 `blurb`。没有中文说明的条目不允许合并、不允许上线。

- 规范原文：`docs/中文化规范.md`
- 校验命令：`node tools/check-zh.mjs`（有遗漏时退出码 1，可直接接 CI）
- 构建时：`generate.py` 会打印「未中文化 N 个」及清单

新增条目时按「同步技能 → 补 `copy.zh.json` → 构建确认零遗漏」三步走。

## 三类条目

页面数据里每个条目带 `kind` 字段，分三类：

| kind | 含义 | 判定 |
|---|---|---|
| `tool` | 工具 | 内置工具、自带 `bin/` 或 `cli/` 的技能、明确的 CLI / MCP 类技能 |
| `project` | 项目专属 | 来自各项目 `.claude/.agents/.cursor/skills` 的技能 |
| `skill` | 通用技能 | 其余全局技能 |

## 数据与隐私

`skills/` 里是技能全文副本，可能含本机路径、内网地址。默认排除名单在 `data/exclude.json`，用 glob 匹配技能名：

```json
{
  "exclude": ["deploy-*", "maintain-saas-deploy*", "maintain-saas-db", "maintain-saas-dev"]
}
```

部署 / 数据库类技能通常含服务器地址、SSH 和口令，所以默认不入库、不上页。排除逻辑同时作用在同步（`sync-from-machine.ps1`）和生成（`generate.py`）两层。要收录某个被排除的技能，把对应模式删掉后重新 sync + 重建。

> 注意：`public/data/skills.json` 里是技能全文。不要把生成后的这个文件单独发给别人或放进公网目录。

## 设计语言

页面按 iOS 26 Liquid Glass 做：彩色壁纸 + 毛玻璃面板 + 悬浮胶囊；右侧是一个会跟着鼠标转头、会眨眼的 3D 机器人，周围一圈光点对应全部技能。

| 细节 | 做法 |
|---|---|
| 滚动条 | 原生滚动条整条隐藏，右侧自绘 5px 圆角滑块 |
| 顶部进度 | 2.5px 渐变进度条，只在滚动后出现 |
| 回到顶部 | 滚过 420px 出现玻璃圆钮，外圈是滚动进度环 |
| 固定栏 | 滚动后导航 / 工具栏变实并出现投影 |
| 减少动态 | `prefers-reduced-motion` 下动画只播一帧 |

## 来源

最初版本来自 [anmuxi513/skills-hub](https://github.com/anmuxi513/skills-hub)：一个把本机技能渲染成清单页的独立 Docker 项目。codeskill 在此基础上把技能全文纳入仓库管理，并扩展了全量同步、来源追踪与分类体系。

各技能的 License 与源仓库记录见 `catalog/global-lock.json` 和每个 `skills/*/SKILL.md` 的 frontmatter。
