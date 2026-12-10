# 设计规范 — [项目名称]

> 基于：[01-direction.md](../01-direction.md)
> 版本：v1.0
> 设计体系：Element Plus / 自定义

---

## Element Plus 模式

**规范来源**：[Element Plus 设计体系](element-plus-design-system.md) · 本地框架 `frameworks/element-plus`

本项目**不重新定义 token**。只记录与库默认值的差异：

| 覆盖项 | CSS Variable | 默认值 | 项目值 |
|--------|--------------|--------|--------|
| 主色 | `--el-color-primary` | #409eff | |
| 页面背景 | `--el-bg-color-page` | #f2f3f5 | |

完整 Token 见 [element-plus-design-system.md](element-plus-design-system.md) 与官方[主题文档](https://element-plus.org/zh-CN/guide/theming.html)。

Figma：读 Element Plus UI Kit Variables（Light / Dark）。
代码：覆盖 `design/element-plus-theme.css` 中的 `--el-*`；组件从本地 `element-plus` import。

---

## 自定义模式

以下为自定义 token 模板（非 Element Plus 项目使用）：

```css
:root {
  /* Primary */
  --color-primary-50: ;
  --color-primary-100: ;
  --color-primary-500: ;
  --color-primary-600: ;
  --color-primary-700: ;

  /* Neutral */
  --color-neutral-0: ;
  --color-neutral-50: ;
  --color-neutral-100: ;
  --color-neutral-200: ;
  --color-neutral-500: ;
  --color-neutral-700: ;
  --color-neutral-900: ;

  /* Semantic */
  --color-success: ;
  --color-warning: ;
  --color-error: ;
  --color-info: ;
}
```

## Typography Scale

| Token | Size | Line Height | Weight | 用途 |
|-------|------|-------------|--------|------|
| `--text-xs` | 12px | 16px | 400 | 辅助标注 |
| `--text-sm` | 14px | 20px | 400 | 次要正文 |
| `--text-base` | 16px | 24px | 400 | 正文 |
| `--text-lg` | 18px | 28px | 500 | 小标题 |
| `--text-xl` | 20px | 28px | 600 | 区块标题 |
| `--text-2xl` | 24px | 32px | 600 | 页面标题 |
| `--text-3xl` | 30px | 36px | 700 | Hero 标题 |

## Spacing Scale

基准：4px

| Token | Value |
|-------|-------|
| `--space-1` | 4px |
| `--space-2` | 8px |
| `--space-3` | 12px |
| `--space-4` | 16px |
| `--space-6` | 24px |
| `--space-8` | 32px |
| `--space-12` | 48px |
| `--space-16` | 64px |

## Radius

| Token | Value | 用途 |
|-------|-------|------|
| `--radius-sm` | 4px | 小元素 |
| `--radius-md` | 8px | 按钮、输入框 |
| `--radius-lg` | 12px | 卡片 |
| `--radius-xl` | 16px | 模态框 |
| `--radius-full` | 9999px | 药丸形 |

## Shadow

| Token | Value | 用途 |
|-------|-------|------|
| `--shadow-sm` | | 轻微浮起 |
| `--shadow-md` | | 卡片默认 |
| `--shadow-lg` | | 下拉、popover |
| `--shadow-xl` | | 模态框 |

## Motion

| Token | Value |
|-------|-------|
| `--duration-fast` | 150ms |
| `--duration-normal` | 250ms |
| `--duration-slow` | 400ms |
| `--ease-default` | cubic-bezier(0.4, 0, 0.2, 1) |
| `--ease-in` | cubic-bezier(0.4, 0, 1, 1) |
| `--ease-out` | cubic-bezier(0, 0, 0.2, 1) |

## Breakpoints

| Name | Min Width | 列数 | Container |
|------|-----------|------|-----------|
| mobile | 0 | 4 | 100% |
| tablet | 768px | 8 | 720px |
| desktop | 1024px | 12 | 960px |
| wide | 1280px | 12 | 1200px |

## Component Defaults

| 组件 | 默认尺寸 | 默认变体 | 备注 |
|------|----------|----------|------|
| Button | md | primary | |
| Input | md | — | |
| Card | — | elevated | |
