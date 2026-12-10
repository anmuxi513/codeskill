# Element Plus 设计体系（权威来源）

> **所有设计与代码中的基础 UI，以 Element Plus 为唯一真相源。禁止在业务文件中手写重建 token 或组件。**  
> 代码侧本地根目录：`frameworks/element-plus/`

## 官方入口

| 类型 | 链接 |
|------|------|
| 设计原则 | https://element-plus.org/zh-CN/guide/design.html |
| 组件总览 | https://element-plus.org/zh-CN/component/overview.html |
| 主题 / Token | https://element-plus.org/zh-CN/guide/theming.html |
| 暗黑模式 | https://element-plus.org/zh-CN/guide/dark-mode.html |
| 设计资源 | https://element-plus.org/zh-CN/resource/index.html |
| Figma UI Kit（官方收录 Variables 版） | https://www.figma.com/community/file/1256091634199852065 |
| 本地组件包 | `frameworks/element-plus/node_modules/element-plus` |

每个新项目在 `design/element-plus-source.md` 登记 **libraryKey**（若用 Figma）和业务 fileKey。

---

## 一、设计原则

官方四原则（必须在 Phase 1 / 5 中体现，不可与之冲突）：

| 原则 | 要点 |
|------|------|
| **一致 Consistency** | 与现实流程一致；界面内样式/图标/文案/位置一致 |
| **反馈 Feedback** | 操作有样式与动效反馈；页面状态变化清晰 |
| **效率 Efficiency** | 流程简洁；文案明确；界面可识别而非依赖记忆 |
| **可控 Controllability** | 给建议但不替用户决策；可撤销/回退/终止 |

---

## 二、设计 Token（代码 `--el-*`）

与 Figma Variables / 主题文档对齐。Phase 2 **只记项目覆盖项**。

### 2.1 色彩

| 语义 | CSS Variable | 默认（Light） |
|------|-------------|---------------|
| Primary | `--el-color-primary` | `#409eff` |
| Success | `--el-color-success` | `#67c23a` |
| Warning | `--el-color-warning` | `#e6a23c` |
| Danger | `--el-color-danger` | `#f56c6c` |
| Info | `--el-color-info` | `#909399` |
| 主文字 | `--el-text-color-primary` | `#303133` |
| 常规文字 | `--el-text-color-regular` | `#606266` |
| 次要文字 | `--el-text-color-secondary` | `#909399` |
| 边框 | `--el-border-color` | `#dcdfe6` |
| 页面背景 | `--el-bg-color-page` | `#f2f3f5` |
| 基础背景 | `--el-bg-color` | `#ffffff` |

**定制**：只覆盖语义变量（如 `--el-color-primary`），不新建 collection、不改组件源码。

### 2.2 字体 / 圆角 / 间距

| 类别 | 代表变量 | 说明 |
|------|----------|------|
| 字体 | `--el-font-family`、`--el-font-size-base` | 默认约 14px 正文 |
| 圆角 | `--el-border-radius-base` | 默认 4px |
| 组件尺寸 | large / default / small | 与 `size` prop 对应 |
| 边框 | `--el-border-width`、`--el-border-color*` | 层级边框 |

以本地 `theme-chalk` 与官方主题文档为准。

---

## 三、Figma UI Kit

| 项 | 值 |
|----|-----|
| 推荐社区文件 | Element Plus Design System for Figma UI Kit |
| 社区链接 | https://www.figma.com/community/file/1256091634199852065 |
| 主题 | Light / Dark / Dark Alpha Variables |
| 资源索引 | https://element-plus.org/zh-CN/resource/index.html |

### fileKey vs libraryKey

| 用途 | 标识 |
|------|------|
| 读规范 | 社区 Duplicate 后的 fileKey |
| 导入组件/变量 | 业务文件启用库后的 **libraryKey**（`lk-...`） |

**规则**：
- Figma：`search_design_system` → `importComponentByKeyAsync`，禁止 `createComponent` 重建
- 不新建与官方重复的 Variable Collection

---

## 四、组件库映射（代码优先）

命名：模板用 `el-*`，脚本用 `El*`。完整列表见[组件总览](https://element-plus.org/zh-CN/component/overview.html)。

### 4.1 Basic

| 设计概念 | Vue | 说明 |
|----------|-----|------|
| Button | `ElButton` | type / size / plain / text / link |
| Border | — | 设计参考页 |
| Color | — | 设计参考页 |
| Container | `ElContainer` 等 | 布局容器 |
| Icon | `@element-plus/icons-vue` | 图标 |
| Layout | `ElRow` / `ElCol` | 24 栅格 |
| Link | `ElLink` | 文字链接 |
| Space | `ElSpace` | 间距 |
| Text | `ElText` | 文本 |
| Scrollbar | `ElScrollbar` | 滚动条 |
| Splitter | `ElSplitter` | 分隔面板 |
| Typography | — | 排版参考 |

### 4.2 Form

`ElForm` / `ElInput` / `ElSelect` / `ElCheckbox` / `ElRadio` / `ElSwitch` / `ElDatePicker` / `ElTimePicker` / `ElUpload` / `ElCascader` / `ElTransfer` / …

### 4.3 Data

`ElTable` / `ElPagination` / `ElTag` / `ElCard` / `ElTree` / `ElEmpty` / `ElSkeleton` / `ElAvatar` / `ElBadge` / `ElDescriptions` / `ElStatistic` / …

### 4.4 Navigation

`ElMenu` / `ElTabs` / `ElBreadcrumb` / `ElDropdown` / `ElSteps` / `ElPageHeader` / `ElAffix` / `ElBacktop` / `ElAnchor`

### 4.5 Feedback

`ElAlert` / `ElDialog` / `ElDrawer` / `ElMessage` / `ElMessageBox` / `ElNotification` / `ElTooltip` / `ElPopover` / `ElPopconfirm` / `ElLoading`

---

## 五、Agent 工作方式

| 阶段 | 做什么 |
|------|--------|
| Phase 0/8 | 读 `design/element-plus-source.md`；确认 `frameworks/element-plus` 已安装 |
| Phase 2 | Token 只记覆盖项（`--el-*`） |
| Phase 3 | 映射表：设计概念 → Figma 名 → `El*` |
| Phase 4 | Container + Row/Col |
| Phase 8 代码 | `import { ElX } from 'element-plus'`（本地包） |
| Phase 8 Figma | 导入 UI Kit 实例 |

**拒绝**：手写 Button、新建色板 collection、CDN 引入、复制组件源码魔改。
