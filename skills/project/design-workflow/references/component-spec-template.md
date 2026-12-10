# 组件规范 — [项目名称]

> 基于：[02-spec.md](../02-spec.md)
> 版本：v1.0
> 设计体系：Element Plus / 自定义

---

## Element Plus 模式

**组件来源**：[Element Plus 设计体系](element-plus-design-system.md) + 本地 `frameworks/element-plus` → `element-plus`

产出**三方映射表**。禁止在业务 Figma 文件手绘组件。禁止 CDN。

| 设计概念 | Figma 库组件名 | Vue 组件 | 关键 props |
|----------|---------------|----------|-----------|
| 主按钮 | Button | `ElButton` | type="primary" |
| 输入框 | Input | `ElInput` | placeholder, disabled |
| 数据表格 | Table | `ElTable` | data, columns via `ElTableColumn` |
| 侧边导航 | Menu | `ElMenu` | collapse, default-active |
| 选项卡 | Tabs | `ElTabs` | v-model |
| 卡片 | Card | `ElCard` | shadow |
| 标签 | Tag | `ElTag` | type |
| 警告 | Alert | `ElAlert` | type, title |
| 对话框 | Dialog | `ElDialog` | v-model |
| 分页 | Pagination | `ElPagination` | total |
| 空状态 | Empty | `ElEmpty` | description |

Figma 实现：`search_design_system` → `importComponentByKeyAsync`  
代码实现：从本地框架 import，见 [element-plus-integration.md](element-plus-integration.md)

完整组件列表见 [组件总览](https://element-plus.org/zh-CN/component/overview.html)。

---

## 自定义模式

以下为自建组件规范模板（非 Element Plus 项目使用）：

---

## Button

### 变体

| 变体 | 背景 | 文字 | 边框 | 用途 |
|------|------|------|------|------|
| primary | `--color-primary-500` | white | none | 主操作，每区域最多 1 个 |
| secondary | transparent | `--color-primary-500` | `--color-primary-500` | 次要操作 |
| ghost | transparent | `--color-neutral-700` | none | 低优先级 |
| destructive | `--color-error` | white | none | 删除/不可逆操作 |

### 状态

| 状态 | 变化 |
|------|------|
| default | 基准样式 |
| hover | 背景加深 10% 或 shadow-sm |
| active | 背景加深 15%，scale(0.98) |
| disabled | opacity 0.5，cursor not-allowed |
| loading | spinner 替换 label，disabled 交互 |

### 尺寸

| 尺寸 | 高度 | 水平 padding | 字号 |
|------|------|-------------|------|
| sm | 32px | `--space-3` | `--text-sm` |
| md | 40px | `--space-4` | `--text-base` |
| lg | 48px | `--space-6` | `--text-lg` |

### 用法

- ✅ 表单提交、确认操作
- ❌ 导航跳转（用 Link/TextButton）
- ❌ 同一视图多个 primary

---

## Card

### 变体

| 变体 | 背景 | 阴影 | 边框 |
|------|------|------|------|
| elevated | `--color-neutral-0` | `--shadow-md` | none |
| outlined | `--color-neutral-0` | none | 1px `--color-neutral-200` |
| filled | `--color-neutral-50` | none | none |

### Anatomy

```
┌─────────────────────────┐
│ [Media] (optional)      │
├─────────────────────────┤
│ Title (--text-lg)       │
│ Description (--text-sm)│
│ [Actions] (optional)    │
└─────────────────────────┘
```

- padding: `--space-4`（compact）/ `--space-6`（default）
- radius: `--radius-lg`
- 标题与描述间距: `--space-2`

---

## Tab

### 变体

| 变体 | 指示器 | 用途 |
|------|--------|------|
| underline | 底部 2px accent 线 | 页面级切换 |
| pill | 圆角背景高亮 | 内容过滤 |
| segment | 整体容器 + 选中块 | 少量互斥选项（≤5） |

### 状态

- default / hover / active / disabled
- active 项：字重 600，accent 色

### 规则

- 标签文字 ≤ 4 字为佳，最多 8 字
- Tab 数量建议 ≤ 7，超出改 dropdown
- 切换不刷新整页（SPA 行为）

---

## Banner

### 变体

| 变体 | 背景 | 用途 |
|------|------|------|
| info | `--color-info` 10% | 通知、提示 |
| success | `--color-success` 10% | 操作成功 |
| warning | `--color-warning` 10% | 需注意 |
| error | `--color-error` 10% | 错误/阻断 |
| promo | `--color-primary-50` | 营销/升级引导 |

### Anatomy

```
┌──────────────────────────────────────────┐
│ [Icon]  Title + Description    [Action] [×]│
└──────────────────────────────────────────┘
```

- 高度：auto，min 48px
- padding: `--space-3` `--space-4`
- 可关闭（×）时记录 dismiss 行为
- 全宽 Banner 固定在页面顶部或区块顶部

### 用法

- ✅ 全局通知、版本更新、付费引导
- ❌ 表单字段级错误（用 Input error state）
- ❌ 长期常驻（超过 7 天改 Settings 入口）

---

## Input

（按项目需要展开，结构同 Button）

## Modal / Dialog

（按项目需要展开）

## Navigation

（Navbar / Sidebar / Breadcrumb，按项目需要展开）

---

## 组件清单

| 组件 | 优先级 | 状态 | 备注 |
|------|--------|------|------|
| Button | P0 | ☐ | |
| Card | P0 | ☐ | |
| Tab | P0 | ☐ | |
| Banner | P1 | ☐ | |
| Input | P0 | ☐ | |
| Modal | P1 | ☐ | |
| Navbar | P0 | ☐ | |
