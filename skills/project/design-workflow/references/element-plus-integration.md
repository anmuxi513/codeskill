# Element Plus 集成规范

> 代码侧入口：本地框架 [`frameworks/element-plus`](../../../frameworks/element-plus) · 官方文档 [Element Plus](https://element-plus.org/zh-CN/)  
> 设计侧入口：[element-plus-design-system.md](element-plus-design-system.md)

**核心原则：组件从本地已安装的 `element-plus` 直接调用，禁止重写。Figma 与代码共用 `--el-*` / Figma Variables 语义。**

---

## 本地框架（强制）

| 项 | 值 |
|----|-----|
| 根目录 | `frameworks/element-plus/` |
| 包名 | `@design/element-plus-framework` |
| 组件包 | `element-plus`（在该目录 `node_modules`） |
| 图标包 | `@element-plus/icons-vue` |
| 冒烟入口 | `npm run dev`（在框架目录内） |

执行 Phase 8 代码任务前先确认：

```bash
cd frameworks/element-plus
# 若无 node_modules：npm install
dir node_modules\element-plus   # Windows
```

业务项目写页面时：

1. **优先**在当前交付目录安装与本地框架 **同版本** 的 `element-plus` / `@element-plus/icons-vue`（读 `frameworks/element-plus/package.json`）
2. 或通过 Vite alias 指向 `frameworks/element-plus/node_modules/element-plus`

---

## 何时启用 Element Plus 模式

满足以下任一条件，默认走 Element Plus 模式：

- 技术栈为 **Vue 3** 且做 B 端 / 企业级 / 中后台
- 用户明确提到 Element Plus
- 项目已存在 `frameworks/element-plus` 或已安装 `element-plus`
- 需要快速交付、强调一致性与可维护性

仍走自定义规范：营销落地页、强品牌差异化、非 Vue 栈。

---

## 安装与初始化

```bash
# 本地框架（仓库已含）
cd frameworks/element-plus && npm install

# 业务项目（版本对齐 frameworks/element-plus/package.json）
npm i element-plus @element-plus/icons-vue
```

```ts
// frameworks/element-plus/src/app/entries/main.ts — 所有入口统一走 createSpa
import { createSpa } from '@/app/bootstrap/create-app'
import router from '@/router'
import App from '@/App.vue'

createSpa({ root: App, router, icons: 'all' })
```

> 入口内禁止直接 `createApp` / `app.use(ElementPlus)` / 手动 import Element Plus CSS；
> Element Plus 文案、vue-i18n、Pinia、图标、全局样式均由 `createSpa` 统一安装。

按需引入（生产推荐）：

```ts
import { ElButton, ElForm, ElInput, ElTable, ElContainer } from 'element-plus'
import 'element-plus/dist/index.css'
```

官方文档索引：
- [组件总览](https://element-plus.org/zh-CN/component/overview.html)
- [设计原则](https://element-plus.org/zh-CN/guide/design.html)
- [自定义主题](https://element-plus.org/zh-CN/guide/theming.html)
- [暗黑模式](https://element-plus.org/zh-CN/guide/dark-mode.html)
- [设计资源](https://element-plus.org/zh-CN/resource/index.html)

---

## Design Token

Element Plus 使用 **CSS Variables**（`--el-*`），与 SCSS 变量体系兼容。

**定制主题**：只覆盖语义 CSS Variables，不修改组件源码：

```css
:root {
  --el-color-primary: #409eff;
  --el-color-success: #67c23a;
  --el-color-warning: #e6a23c;
  --el-color-danger: #f56c6c;
  --el-color-info: #909399;
}
```

**禁止**：
- ❌ 复制 Element Plus 组件源码到项目内修改
- ❌ 业务代码硬编码 hex，绕过 `--el-*`
- ❌ 用 `!important` 覆盖组件内部样式
- ❌ 用 CDN 代替本地 `frameworks/element-plus`

**允许**：
- ✅ 通过 CSS Variables 覆盖语义 token
- ✅ 通过 SCSS `@forward` 覆盖 `theme-chalk` 变量后编译
- ✅ 用 `el-container` / `el-row` / `el-space` 做布局

---

## 板块 1：基础规则 → Element Plus Token 映射

Phase 2 产出 `02-spec.md` 时，**引用 Element Plus 默认值**，只记覆盖项。

### 颜色（浅色默认）

| 语义 | CSS Variable | 默认值 |
|------|-------------|--------|
| 主色 | `--el-color-primary` | `#409eff` |
| 成功 | `--el-color-success` | `#67c23a` |
| 警告 | `--el-color-warning` | `#e6a23c` |
| 危险 | `--el-color-danger` | `#f56c6c` |
| 信息 | `--el-color-info` | `#909399` |
| 主文字 | `--el-text-color-primary` | `#303133` |
| 常规文字 | `--el-text-color-regular` | `#606266` |
| 次要文字 | `--el-text-color-secondary` | `#909399` |
| 占位符 | `--el-text-color-placeholder` | `#a8abb2` |
| 边框 | `--el-border-color` | `#dcdfe6` |
| 页面背景 | `--el-bg-color-page` | `#f2f3f5` |
| 基础背景 | `--el-bg-color` | `#ffffff` |

主色会自动派生 `--el-color-primary-light-3` ~ `light-9`、`--el-color-primary-dark-2` 等。

### 字体 / 圆角 / 阴影 / 间距

| 语义 | CSS Variable | 典型默认 |
|------|-------------|---------|
| 字体族 | `--el-font-family` | system / Helvetica Neue / PingFang SC 等 |
| 基础字号 | `--el-font-size-base` | 14px |
| 圆角 | `--el-border-radius-base` | 4px |
| 大圆角 | `--el-border-radius-round` | 20px |
| 基础间距 | `--el-component-size` 等 | large / default / small |

完整变量以本地 `node_modules/element-plus/theme-chalk` 与[主题文档](https://element-plus.org/zh-CN/guide/theming.html)为准。

---

## 板块 2：组件规范 → 直接调用本地组件

**禁止自建 Button/Input/Table。** 查官方文档确认 props 后从 `element-plus` import。

### 通用组件映射

| 设计概念 | Element Plus | 文档 |
|----------|--------------|------|
| Button | `ElButton` / `el-button` | [button](https://element-plus.org/zh-CN/component/button.html) |
| Input | `ElInput` | [input](https://element-plus.org/zh-CN/component/input.html) |
| Select | `ElSelect` | [select](https://element-plus.org/zh-CN/component/select.html) |
| Checkbox | `ElCheckbox` | [checkbox](https://element-plus.org/zh-CN/component/checkbox.html) |
| Card | `ElCard` | [card](https://element-plus.org/zh-CN/component/card.html) |
| Tab | `ElTabs` / `ElTabPane` | [tabs](https://element-plus.org/zh-CN/component/tabs.html) |
| Alert | `ElAlert` | [alert](https://element-plus.org/zh-CN/component/alert.html) |
| Message | `ElMessage` | [message](https://element-plus.org/zh-CN/component/message.html) |
| Notification | `ElNotification` | [notification](https://element-plus.org/zh-CN/component/notification.html) |
| Dialog | `ElDialog` | [dialog](https://element-plus.org/zh-CN/component/dialog.html) |
| Drawer | `ElDrawer` | [drawer](https://element-plus.org/zh-CN/component/drawer.html) |
| Table | `ElTable` / `ElTableColumn` | [table](https://element-plus.org/zh-CN/component/table.html) |
| Form | `ElForm` / `ElFormItem` | [form](https://element-plus.org/zh-CN/component/form.html) |
| Menu | `ElMenu` / `ElMenuItem` | [menu](https://element-plus.org/zh-CN/component/menu.html) |
| Breadcrumb | `ElBreadcrumb` | [breadcrumb](https://element-plus.org/zh-CN/component/breadcrumb.html) |
| Pagination | `ElPagination` | [pagination](https://element-plus.org/zh-CN/component/pagination.html) |
| Upload | `ElUpload` | [upload](https://element-plus.org/zh-CN/component/upload.html) |
| DatePicker | `ElDatePicker` | [date-picker](https://element-plus.org/zh-CN/component/date-picker.html) |
| Switch | `ElSwitch` | [switch](https://element-plus.org/zh-CN/component/switch.html) |
| Tag | `ElTag` | [tag](https://element-plus.org/zh-CN/component/tag.html) |
| Tooltip | `ElTooltip` | [tooltip](https://element-plus.org/zh-CN/component/tooltip.html) |
| Loading | `v-loading` / `ElLoading` | [loading](https://element-plus.org/zh-CN/component/loading.html) |
| Empty | `ElEmpty` | [empty](https://element-plus.org/zh-CN/component/empty.html) |
| Avatar | `ElAvatar` | [avatar](https://element-plus.org/zh-CN/component/avatar.html) |
| Dropdown | `ElDropdown` | [dropdown](https://element-plus.org/zh-CN/component/dropdown.html) |
| Tree | `ElTree` | [tree](https://element-plus.org/zh-CN/component/tree.html) |
| Steps | `ElSteps` | [steps](https://element-plus.org/zh-CN/component/steps.html) |

### Button 用法

```vue
<el-button type="primary">主按钮</el-button>
<el-button>次要</el-button>
<el-button text>文字按钮</el-button>
<el-button type="danger">危险操作</el-button>
```

`type`: primary / success / warning / danger / info  
`size`: large / default / small

### 组件选型流程

1. 在 [组件总览](https://element-plus.org/zh-CN/component/overview.html) 或本地 `node_modules/element-plus/es/components` 确认组件存在
2. 阅读示例 + API
3. 直接使用，仅通过 props / 外层布局调整
4. 无合适组件 → 用 Container + 原生 HTML 组合，样式引用 `--el-*`

---

## 板块 3：页面结构 → Container / Layout

| 组件 | 用途 |
|------|------|
| `ElContainer` / `ElHeader` / `ElAside` / `ElMain` / `ElFooter` | 经典后台布局 |
| `ElRow` / `ElCol` | 24 栅格 |
| `ElSpace` | 组件间距 |
| `ElDivider` | 分割线 |

```vue
<el-container>
  <el-aside width="200px"><el-menu /></el-aside>
  <el-container>
    <el-header><!-- 顶栏 --></el-header>
    <el-main><!-- 主内容 --></el-main>
  </el-container>
</el-container>
```

```vue
<el-row :gutter="16">
  <el-col :span="6">侧边</el-col>
  <el-col :span="18">内容</el-col>
</el-row>
```

---

## 板块 4：视觉语言

Element Plus 默认气质对齐官方四原则：**一致、反馈、效率、可控**。

| 维度 | 默认 | 项目定制 |
|------|------|----------|
| 气质 | 企业级、清晰、克制 | Phase 1 定调补充品牌差异 |
| 图标 | `@element-plus/icons-vue` | 直接注册或按需 import |
| 动效 | 组件内置 transition | 不随意覆盖 |
| 深色模式 | `html.dark` + dark css-vars | 见官方暗黑模式文档 |

---

## 板块 5：AI Prompt 规则

```
Element Plus enterprise design style:
- Mood: clean, professional, efficient, controllable
- Colors: primary #409eff, success #67c23a, warning #e6a23c, danger #f56c6c, neutral grays
- Style: flat, B-end SaaS, clear hierarchy
- Avoid: purple gradient, overly playful, consumer-app flashy
```

---

## 板块 6：案例库补充

### ✅ 正确

```vue
<script setup>
import { ElForm, ElFormItem, ElInput, ElButton } from 'element-plus'
</script>

<template>
  <el-form :model="form" @submit.prevent="onSubmit">
    <el-form-item label="用户名">
      <el-input v-model="form.username" />
    </el-form-item>
    <el-form-item>
      <el-button type="primary" native-type="submit">提交</el-button>
    </el-form-item>
  </el-form>
</template>
```

```css
:root {
  --el-color-primary: #337ecc;
}
```

### ❌ 错误

```vue
<button class="my-custom-btn primary">提交</button>
```

```css
.my-card { background: #f5f5f5; color: #333; }
```

---

## Phase 8 代码实现检查清单

- [ ] `frameworks/element-plus` 已 `npm install`，本地可解析 `element-plus`
- [ ] 已引入 `element-plus/dist/index.css`（或按需样式）
- [ ] 所有基础 UI 来自 Element Plus，无自建替代品
- [ ] 布局使用 Container / Row / Col / Space
- [ ] 主题差异通过 `--el-*` 覆盖
- [ ] 图标使用 `@element-plus/icons-vue`
- [ ] 空状态用 `ElEmpty`，加载用 `v-loading` / `ElLoading`
