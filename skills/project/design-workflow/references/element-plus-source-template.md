# Element Plus 设计源 — 项目登记

> 每个新项目复制此文件为 `design/element-plus-source.md`，登记设计体系来源。Agent 在 Phase 0/8 优先读取。

## 权威来源

| 类型 | 来源 | 链接 |
|------|------|------|
| **设计原则** | Element Plus 设计 | https://element-plus.org/zh-CN/guide/design.html |
| **Figma UI Kit** | Element Plus Design System (Variables) | https://www.figma.com/community/file/1256091634199852065 |
| **代码组件库（本地）** | `frameworks/element-plus` → `element-plus` | 仓库内本地安装 |
| **主题 / Token** | CSS `--el-*` | https://element-plus.org/zh-CN/guide/theming.html |

## 本地框架

| 项 | 值 |
|----|-----|
| 路径 | `frameworks/element-plus/` |
| 已 npm install | ☐ 是 / ☐ 否 |
| element-plus 版本 | （读 `frameworks/element-plus/package.json`） |

## Figma 库信息

| 项 | 值 |
|----|-----|
| 库名称（Assets → Libraries） | Element Plus Design System… |
| libraryKey | （`get_libraries` 返回，形如 `lk-...`） |
| Variables | Light / Dark / Dark Alpha |
| 版本 | |

> **注意**：社区 fileKey 与团队 Publish 后的 libraryKey 不同。MCP 导入用 **libraryKey**。

## 本项目 Figma 业务文件

| 项 | 值 |
|----|-----|
| 业务文件 URL | （项目创建后填写） |
| fileKey | |
| 已启用 Element Plus 库 | ☐ 是 / ☐ 否 |

## 项目级覆盖（如有）

| Token | 默认值 | 本项目值 | 原因 |
|-------|--------|----------|------|
| --el-color-primary | #409eff | | |

无覆盖则留空，完全使用库默认值。

## 交付模式

- [ ] 代码 (Element Plus 本地框架)
- [ ] Figma（引用库实例）
- [ ] 混合
