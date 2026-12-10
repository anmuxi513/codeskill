# 版本管理 — [项目名称]

> 规范迭代记录与更新说明

---

## 当前版本

**Version**: v1.0
**Date**: YYYY-MM-DD
**Status**: 草案 / 已发布 / 已废弃

---

## 版本号规则

采用 **SemVer 简化版**：`MAJOR.MINOR`

| 变更类型 | 版本 bump | 示例 |
|----------|----------|------|
| Breaking：删除/重命名 token、组件 API 变更 | MAJOR +1 | v1.2 → v2.0 |
| Feature：新增组件、新增 token、新增页面模板 | MINOR +1 | v1.0 → v1.1 |
| Fix：修正文档错误、微调色值（不影响 API） | MINOR 末尾追加说明 | v1.1（patch note） |

---

## 变更日志

### v1.2 — YYYY-MM-DD

**变更类型**：Feature

**变更内容**：
- 新增动效规范（visual-language.md Motion 章节）
- 新增 Banner 组件变体

**影响范围**：
- 03-components.md
- 05-visual-language.md

**迁移指南**：
- 现有 Banner 需补充 dismiss 行为标注

**负责人**：

---

### v1.1 — YYYY-MM-DD

**变更类型**：Feature

**变更内容**：
- 组件规范优化：Button 新增 loading 状态
- Tab 组件补充 segment 变体

**影响范围**：
- 03-components.md
- 代码组件 `Button.tsx`

**迁移指南**：
- 无需迁移，向后兼容

**负责人**：

---

### v1.0 — YYYY-MM-DD

**变更类型**：Initial

**变更内容**：
- 规范初版发布
- 包含：基础规则、组件规范、页面结构、视觉语言、AI Prompt 规则、案例库

**影响范围**：全部

**负责人**：

---

## 更新流程

每次规范变更必须：

1. **记录**：在本文件追加变更日志条目
2. **Bump 版本**：更新各 spec 文件头部的版本号
3. **标注影响**：列出受影响的文件和组件
4. **迁移指南**：Breaking 变更必须写迁移步骤
5. **同步**：
   - 代码模式 → 更新 tokens.css / 组件
   - Figma 模式 → 更新 Variable Collection / Component Set
6. **通知**：团队渠道发布变更摘要

---

## 文件版本对照

| 文件 | 当前版本 | 最后更新 |
|------|----------|----------|
| 00-brief.md | — | |
| 01-direction.md | v1.0 | |
| 02-spec.md | v1.0 | |
| 03-components.md | v1.0 | |
| 04-page-structure.md | v1.0 | |
| 05-visual-language.md | v1.0 | |
| 06-ai-prompt-rules.md | v1.0 | |
| 07-case-library.md | v1.0 | |
| CHANGELOG.md | v1.0 | |

---

## 废弃策略

| 废弃项 | 废弃版本 | 移除版本 | 替代方案 |
|--------|----------|----------|----------|
| | | | |

- 废弃项保留至少 1 个 MINOR 版本的兼容期
- 废弃时在 spec 中标注 `[DEPRECATED since vX.Y]`
