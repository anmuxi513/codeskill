# 页面结构 — [项目名称]

> 基于：[01-direction.md](../01-direction.md) + [02-spec.md](../02-spec.md)
> 版本：v1.0

## 页面层级

```
App
├── 一级页面（Primary Pages）
│   ├── Home / Dashboard
│   ├── [Feature A]
│   └── [Feature B]
├── 二级页面（Secondary Pages）
│   ├── [Detail View]
│   └── [Settings Sub-page]
└── 浮层（Overlays）
    ├── Modal / Dialog
    ├── Drawer
    └── Toast / Banner
```

| 层级 | 导航方式 | 面包屑 | 示例 |
|------|----------|--------|------|
| 一级 | 主导航直达 | 不需要 | Dashboard |
| 二级 | 主导航 → 子项 | 可选 | Settings / Profile |
| 三级 | 列表 → 详情 | 必须 | Project / Task / Detail |
| 浮层 | 触发器打开 | 不适用 | 编辑弹窗 |

---

## 信息结构（IA）

### 主导航

| 序号 | 标签 | 路径 | 优先级 | 说明 |
|------|------|------|--------|------|
| 1 | | `/` | P0 | |
| 2 | | | P0 | |
| 3 | | | P1 | |

### 信息分组原则

- **7±2 法则**：主导航项 ≤ 7 个
- **渐进披露**：高级功能放 Settings / More
- **任务导向**：按用户任务分组，非按部门/技术模块

---

## 栅格体系

### 基础栅格

| 断点 | 列数 | Gutter | Margin | Container Max |
|------|------|--------|--------|---------------|
| mobile (<768) | 4 | 16px | 16px | 100% |
| tablet (768–1023) | 8 | 24px | 24px | 720px |
| desktop (≥1024) | 12 | 24px | auto | 960px |
| wide (≥1280) | 12 | 32px | auto | 1200px |

### 布局模式

| 模式 | 结构 | 适用 |
|------|------|------|
| 单栏 | `[Content 12col]` | 表单、文章、详情 |
| 双栏 | `[Sidebar 3col][Content 9col]` | Dashboard、设置 |
| 三栏 | `[Nav 2col][List 4col][Detail 6col]` | 邮件、IM、项目管理 |
| 居中窄栏 | `[empty 3col][Content 6col][empty 3col]` | 登录、支付、阅读 |

### 区块间距

| 层级 | 间距 token | 说明 |
|------|-----------|------|
| 页面级 section 之间 | `--space-12` ~ `--space-16` | Hero → Content |
| 区块内组件之间 | `--space-6` ~ `--space-8` | Card grid gap |
| 组件内部 | `--space-3` ~ `--space-4` | Form fields |

---

## 单页结构模板

以 [页面名] 为例：

```
┌─────────────────────────────────────┐
│ Global Header (fixed/sticky)        │
├──────────┬──────────────────────────┤
│ Sidebar  │ Page Header              │
│ (opt)    │ ├─ Title + Actions       │
│          │ ├─ Tabs (opt)            │
│          │ ├─ Banner (opt)          │
│          │ └─ Main Content          │
│          │    ├─ Section A          │
│          │    └─ Section B          │
├──────────┴──────────────────────────┤
│ Footer (opt)                        │
└─────────────────────────────────────┘
```

### 内容层级（视觉权重）

1. 页面标题 / 主操作
2. 关键数据 / 状态
3. 主要内容区
4. 辅助信息 / 元数据
5. Footer / 法律信息

---

## 响应式行为

| 元素 | Desktop | Tablet | Mobile |
|------|---------|--------|--------|
| Sidebar | 固定 240px | 可折叠 | 抽屉 |
| 表格 | 全列 | 隐藏次要列 | 卡片化 |
| 多栏布局 | 保持 | 减列 | 单栏堆叠 |
