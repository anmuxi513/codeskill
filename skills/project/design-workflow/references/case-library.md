# 案例库 — [项目名称]

> 版本：v1.0
> 用途：为 AI 和团队成员提供正确/错误/场景示例，减少风格漂移。

---

## 使用方式

- 设计或开发前：浏览「场景示例」确认该场景的标准做法
- 产出验收时：对照「正确 vs 错误」检查
- 新增案例：每次发现典型正确/错误做法，追加到对应分类

---

## 正确案例 ✅

### 色彩

**✅ 正确**：所有颜色引用 token/variable

```css
.button-primary {
  background: var(--color-primary-500);
  color: var(--color-neutral-0);
}
```

**✅ 正确**：语义色用于对应场景

- Success 绿 → 操作成功 toast
- Error 红 → 表单校验失败

### 组件

**✅ 正确**：Button 层级清晰

```
[Primary: 保存]  [Secondary: 取消]  [Ghost: 了解更多]
```

**✅ 正确**：Card 内间距统一使用 token

```
padding: var(--space-6);
gap: var(--space-4);
border-radius: var(--radius-lg);
```

### 布局

**✅ 正确**：Dashboard 使用双栏 + 12 列栅格

```
[Sidebar 240px fixed] [Content area max 960px, 12col grid]
```

---

## 错误案例 ❌

### 色彩

**❌ 错误**：硬编码颜色

```css
/* 不要这样 */
.card { background: #f5f5f5; border: 1px solid #e0e0e0; }
```

**❌ 错误**：同一视图 3 个 primary button

```
[保存 Primary] [提交 Primary] [确认 Primary]  ← 用户不知道点哪个
```

### 组件

**❌ 错误**：Banner 用于表单字段错误

```
Email: [invalid@]
┌─────────────────────────────────┐
│ ⚠ 邮箱格式不正确，请重新输入     │  ← 应该用 Input inline error
└─────────────────────────────────┘
```

**❌ 错误**：Tab 超过 7 个不换方案

```
[Tab1][Tab2][Tab3][Tab4][Tab5][Tab6][Tab7][Tab8][Tab9]  ← 改 dropdown
```

### 布局

**❌ 错误**：Mobile 不处理 Sidebar

```
Desktop: [Sidebar][Content]  →  Mobile: [Sidebar 240px 仍然占位]  ← 应改 drawer
```

### AI 审美

**❌ 错误**：Generic AI 风格

- Inter/Roboto 作 display 字体
- 紫渐变 + 白底 hero
- 三列等宽 card grid，无视觉层级
- 每个页面相同 layout 模板

---

## 场景示例 📋

### 场景 1：表单提交页

**标准结构**：
```
Page Header (Title + Description)
Form Card (fields + validation)
Action Bar (Primary 提交 + Secondary 取消)
```

**注意**：
- 提交按钮在表单底部右对齐（LTR）或底部全宽（Mobile）
- 必填字段标记一致（* 或「必填」标签）
- 提交中显示 loading，禁用重复提交

### 场景 2：空状态

**标准结构**：
```
[Illustration 200×200]
[Title: 还没有 XXX]
[Description: 一句话引导]
[Primary Action: 创建第一个 XXX]
```

**注意**：
- 插画风格遵循 visual-language.md
- 有且仅有 1 个 primary action

### 场景 3：Dashboard 首页

**标准结构**：
```
Global Header
[Sidebar] [Page Content]
  ├─ KPI Cards (3–4 个)
  ├─ Chart Section
  └─ Recent Activity Table
```

**注意**：
- KPI 卡片等宽，使用 Card elevated 变体
- 数据加载用 skeleton，非 spinner 占满整页

### 场景 4：Settings 页

**标准结构**：
```
[Sidebar Nav: 设置子项] [Content Panel: 当前设置表单]
```

**注意**：
- 设置分组用 Section + Divider
- 危险操作（删除账户）放在底部，用 destructive button

### 场景 5：Toast / Banner 通知

| 类型 | 组件 | 持续时间 | 可关闭 |
|------|------|----------|--------|
| 操作成功 | Toast success | 3s 自动消失 | 可选 |
| 系统维护 | Banner warning | 手动关闭 | 必须 |
| 版本升级 | Banner promo | 手动关闭 | 必须 |

---

### ❌ 错误：Element Plus 模式下自建基础组件

```vue
<!-- 不要这样 — 应从本地 element-plus 用 el-button -->
<button class="btn-primary">提交</button>
```

```vue
<!-- 不要 copy 修改 Element Plus 源码 -->
<!-- components/ElButtonClone.vue -->
```

### ✅ 正确：Element Plus 模式（本地框架）

```vue
<script setup>
import { ElButton, ElTable, ElTableColumn, ElAlert } from 'element-plus'
</script>

<template>
  <el-button type="primary" @click="handleSubmit">提交</el-button>
  <el-table :data="list">
    <el-table-column prop="name" label="名称" />
  </el-table>
  <el-alert title="系统将于今晚维护" type="info" :closable="false" />
</template>
```

```css
/* 主题定制：覆盖 CSS Variable，不修改组件 */
:root {
  --el-color-primary: #337ecc;
}
```

---

## 项目专属案例

> 在此追加本项目特有的正确/错误/场景示例。

### ✅ [案例标题]

[描述 + 截图/代码引用]

### ❌ [案例标题]

[描述 + 原因]

### 📋 [场景标题]

[描述 + 标准结构]
