# AI Prompt 规则 — [项目名称]

> 基于：[01-direction.md](../01-direction.md) + [visual-language.md](../05-visual-language.md)
> 版本：v1.0

统一 AI 生成资产（插画、背景、封面、营销图）的关键词与风格描述，确保输出一致。

---

## 全局 Prompt 前缀

每次 AI 生图/生成视觉资产时，**必须**附加此前缀：

```
[项目名] design system style:
- Mood: [氛围关键词，如 clean, warm, tech, trustworthy]
- Color palette: primary [hex], accent [hex], background [hex]
- Style: [风格描述，如 flat illustration, minimal, soft gradients]
- Avoid: [禁止项，如 purple gradient, generic stock photo, 3D glossy]
```

### 示例

```
Acme SaaS design system style:
- Mood: clean, professional, trustworthy
- Color palette: primary #2563EB, accent #F59E0B, background #F8FAFC
- Style: flat illustration with 2px outlines, geometric shapes, no faces
- Avoid: purple gradient, photorealistic, cluttered, childish
```

---

## 分类 Prompt 模板

### 空状态插画

```
Empty state illustration for [场景描述].
[全局前缀]
Composition: centered, single focal object, generous whitespace.
Size: square 1:1, simple background.
No text in image.
```

### Hero / Banner 背景

```
Abstract background for [产品类型] landing page hero section.
[全局前缀]
Composition: wide 16:9, subtle gradient mesh or geometric pattern.
No text, no people, no logos.
```

### 功能图标 / 小插图

```
Feature icon illustration for [功能名].
[全局前缀]
Composition: 1:1, single object, minimal detail, readable at 64px.
```

### 错误 / 404 页

```
Error page illustration for [错误类型].
[全局前缀]
Mood: slightly playful but not alarming.
Composition: centered character or object, light tone.
```

### 用户头像占位

```
Abstract avatar placeholder.
[全局前缀]
Style: geometric initials or abstract shape, not realistic face.
Colors from brand palette only.
```

---

## 关键词库

### 推荐使用

| 类别 | 关键词 |
|------|--------|
| 风格 | minimal, clean, modern, soft, high-quality, refined |
| 构图 | centered, generous whitespace, balanced, flat lay |
| 色彩 | muted tones, brand colors, limited palette (3-4 colors) |
| 技术 | vector-style, flat illustration, 2D, geometric |

### 禁止使用

| 类别 | 关键词 |
|------|--------|
| 风格 | photorealistic, 3D render, glossy, neon cyberpunk (unless brand direction) |
| 色彩 | purple gradient on white, rainbow, oversaturated |
| 质量 | low quality, blurry, pixelated, watermark |
| 内容 | text overlay, logo, watermark, stock photo cliché |

---

## 生成后验收

AI 生成资产必须通过以下检查才可用：

- [ ] 色调与品牌色板一致（可用取色器验证主色）
- [ ] 风格与 UI 组件/插画规范一致
- [ ] 小尺寸下仍可识别（缩至 64px 检查）
- [ ] 无意外文字/水印/logo
- [ ] 背景可透明或与页面背景融合（如需要）
- [ ] 文件格式正确（SVG 优先，PNG 备选）

---

## 工具路由

| 需求 | 工具/skill |
|------|-----------|
| 网文封面 | `story-cover` |
| 通用 UI 插图 | GenerateImage / GPT-Image |
| Figma 内图像 | `generate_figma_design` capture 或复制 imageHash |
| 品牌 Logo | 单独流程，不在此模板范围 |
