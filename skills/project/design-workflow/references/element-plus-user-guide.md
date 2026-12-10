# Element Plus 使用指南（给用户）

> Agent 在 Phase 0 确认使用 Element Plus 后读取本文件，向用户说明如何触发工作流。  
> 规范见 [element-plus-design-system.md](element-plus-design-system.md) · 代码见 [element-plus-integration.md](element-plus-integration.md)。

## 你怎么用

**不需要单独调用 Element Plus skill。** 说 `/设计`、`/design`，或用自然语言描述设计需求即可；`design-workflow` 会自动加载 Element Plus 参考，并从本地框架调用组件。

### 常用指令

| 你想做什么 | 怎么说 |
|------------|--------|
| 新项目从零开始 | `/设计 做一个 Vue3 运营后台，用 Element Plus，先出 brief 和设计方向` |
| 只要设计规范文档 | `/设计 基于 Element Plus 产出 02-spec 和 03-components` |
| 在 Figma 搭页面 | `/设计 在设计规范 Figma 里用 Element Plus 库搭列表页` + Figma URL |
| 写可运行后台 | `/设计 用 Element Plus 搭带侧边栏、表格的运营看板，要可运行` |
| 只改品牌色 | `品牌色改成 #E6A23C，同步 Figma 变量和 --el-color-primary` |
| 查本地框架 | `检查 frameworks/element-plus 是否已安装` |

## 什么时候会自动用上 Element Plus

- Vue 3 B 端 / 中后台（默认）
- 提到 Element Plus、设计系统
- Figma 设计稿 + 组件库
- 设计规范、组件映射、页面布局、风格定调（走 design-workflow 全流程）

**不会自动用：**

- 纯后端 / 业务逻辑
- 明确说「不用 Element Plus」「完全自定义设计系统」
- 与 design 无关的小修小补

## 各阶段 Agent 会读什么

| 阶段 | Element Plus 相关内容 |
|------|----------------------|
| Phase 0 | 确认是否 Element Plus → `design/element-plus-source.md` |
| Phase 2 | 读 `--el-*` → 写 `02-spec.md`（**只记覆盖项**） |
| Phase 3 | 写 `03-components.md`（**映射表**） |
| Phase 4 | Container / Row / Col |
| Phase 8 Figma | `search_design_system` + `importComponentByKeyAsync` |
| Phase 8 代码 | **本地** `frameworks/element-plus` → `import from 'element-plus'` |

## 每个项目一次性准备

1. Figma 业务文件：Assets → Libraries 启用 Element Plus UI Kit（社区 Duplicate 后 Publish）
2. 复制 [element-plus-source-template.md](element-plus-source-template.md) → `design/element-plus-source.md`
3. 代码：确保仓库内 `frameworks/element-plus` 已执行 `npm install`
4. 验证：`import { ElButton } from 'element-plus'` 可解析；Figma 能搜到按钮组件

## Agent 应拒绝的做法

| ❌ | ✅ |
|----|-----|
| 业务 Figma 手写 Button | 导入 Element Plus UI Kit 实例 |
| 新建 color token collection | 用官方 Variables / `--el-*` |
| 重写 el-button 样式逻辑 | `import { ElButton } from 'element-plus'` |
| CDN / 远程脚本 | 本地 `frameworks/element-plus` |
| 跳过方向定调直接画页 | 先 Phase 1 定调 |
