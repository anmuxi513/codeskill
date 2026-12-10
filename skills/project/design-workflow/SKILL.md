---
name: design-workflow
description: >-
  全链路设计工作流：从需求到交付，覆盖设计风格定调、设计规范、组件库、页面布局与交互设计。
  默认集成 Element Plus 设计体系：Figma 侧引用官方 Element Plus Figma UI Kit，代码侧直接调用本地 frameworks/element-plus 中的 element-plus，禁止手写重建。
  支持两种交付模式——可运行代码（Vue 3 + Element Plus 优先）或 Figma 设计稿，用户可任选。
  触发方式：/design、/设计、/设计工作流，或用户提到「设计方向」「Element Plus」「风格定调」「设计规范」「组件库」「页面设计」「交互设计」「出设计稿」「做 Figma」等设计全流程需求时自动加载。
---

# Design Workflow — 全链路设计工作流

从模糊需求到可交付设计产物的完整流程。本 skill 负责**编排工作流**；具体实现委托给专项 skill（见下方路由表）。

## 本仓库锁定（saas-ui / frameworks/element-plus）

本仓库 **已经定调**，代码交付时 **禁止** 重新走「视觉语言另起炉灶」或另起平行皮肤。

| 项 | 路径 |
|----|------|
| **业务布局活文档** | `frameworks/element-plus/src/pages/style-spec/DesignSpec.vue`（唯一可复用视觉样板） |
| 规范样板页 | `pages/style-spec/`（DesignSpec / ComponentOverview / MapDemo / ChartPage） |
| Token / Shell | `styles/theme.css`、`App.vue`、`useTheme.ts` |
| 强制 Rule | `.cursor/rules/00-saas-ui-mandatory.mdc`；页面对照 `10-saas-ui-pages.mdc`；改样板页见 `40-style-spec-sync.mdc` |

有样板时必须复用：`.filter-bar` / `.filter-panel` / `.panel` / `.table-panel` 等，禁止同职责自创 class 皮肤。

**写代码前必须 Read（权威在 `.cursor/skills/`，`.claude` 仅为 stub）：**

| 场景 | Skill |
|------|--------|
| Token / 页面骨架 / 筛选 / 默认卡片 / 表格壳 | `saas-design-spec` |
| El* 组件 | `saas-components` |
| ECharts | `saas-charts` |
| 地图 | `amap`；粒子流 `amap-trail` |

与 `frontend-design` 冲突时：**以本仓 Rule + DesignSpec + 上述 skill 为准**（保留 B 端 EP + 现有 token，不套营销页审美）。`frontend-design` 对本仓业务页须 defer，不得重新定调。

改 `style-spec/` 任一文件后，同一会话必须同步对应 skill。业务页不得单独「事实上」定义新规范。

## 七大板块对照

完整的 design skill 必须覆盖以下 7 个板块，缺一不可：

| # | 板块 | 产出文件 | 模板 |
|---|------|----------|------|
| 1 | 基础规则 | `design/02-spec.md` | [spec-template.md](references/spec-template.md) |
| 2 | 组件规范 | `design/03-components.md` | [component-spec-template.md](references/component-spec-template.md) |
| 3 | 页面结构 | `design/04-page-structure.md` | [page-structure-template.md](references/page-structure-template.md) |
| 4 | 视觉语言 | `design/05-visual-language.md` | [visual-language-template.md](references/visual-language-template.md) |
| 5 | AI Prompt 规则 | `design/06-ai-prompt-rules.md` | [ai-prompt-rules.md](references/ai-prompt-rules.md) |
| 6 | 案例库 | `design/07-case-library.md` | [case-library.md](references/case-library.md) |
| 7 | 版本管理 | `design/CHANGELOG.md` | [version-changelog-template.md](references/version-changelog-template.md) |

前置文档（不在 7 板块内但必需）：
- `design/00-brief.md` — 需求澄清
- `design/01-direction.md` — 设计方向定调（Phase 1 门禁）

## Element Plus 集成（默认设计体系）

**跨项目通用，不绑定任何 demo。** Vue 3 B 端默认使用 [Element Plus](https://element-plus.org/zh-CN/)。

| 维度 | Figma | 代码 |
|------|-------|------|
| 权威来源 | [Element Plus Figma UI Kit](references/element-plus-design-system.md)（官方资源页收录） | **本地** `frameworks/element-plus` → `element-plus` |
| Token | Figma Variables（Light / Dark / Dark Alpha） | CSS `--el-*` |
| 组件 | **导入库实例**，禁止手绘 | **直接 import 本地包**，禁止重写 |
| 项目登记 | `design/element-plus-source.md` | `frameworks/element-plus/package.json` |

| 原则 | 说明 |
|------|------|
| 设计原则 | 一致 / 反馈 / 效率 / 可控（官方 [设计](https://element-plus.org/zh-CN/guide/design.html)） |
| Figma 组件 | `search_design_system` → `importComponentByKeyAsync`，不 `createComponent` |
| 代码组件 | 从本地已安装的 `element-plus` import（根目录：`frameworks/element-plus`） |
| 主题定制 | Figma 改变量值 / 代码覆盖 `--el-*`，不魔改组件 |
| 详细规范 | [element-plus-design-system.md](references/element-plus-design-system.md) · [element-plus-integration.md](references/element-plus-integration.md) |
| **用户使用指南** | [element-plus-user-guide.md](references/element-plus-user-guide.md) |

### 本地框架（强制）

| 项 | 路径 |
|----|------|
| 框架根目录 | `frameworks/element-plus/` |
| 依赖 | `frameworks/element-plus/node_modules/element-plus` |
| 入口示例 | `frameworks/element-plus/src/app/entries/main.ts` |
| 说明 | `frameworks/element-plus/README.md` |

**Phase 8 写代码时**：组件必须来自该本地安装（或版本与其 `package.json` 对齐的业务项目依赖），禁止 CDN、禁止手写等价组件。

Element Plus 模式下：
- Phase 2：`02-spec.md` **只记录项目覆盖项**，默认值来自 Element Plus `--el-*` / Figma Variables
- Phase 3：`03-components.md` 产出**映射表**（设计概念 → Figma 组件名 → `El*` Vue 组件）
- 每个新项目复制 [element-plus-source-template.md](references/element-plus-source-template.md) → `design/element-plus-source.md`

### 用户使用指南（给用户看）

**不需要单独调用 Element Plus skill。** 说 `/设计`、`/design`，或用自然语言描述设计需求即可。

| 你想做什么 | 怎么说 |
|------------|--------|
| 新项目从零开始 | `/设计 做一个 Vue3 运营后台，用 Element Plus，先出 brief 和设计方向` |
| 只要设计规范文档 | `/设计 基于 Element Plus 产出 02-spec 和 03-components` |
| 在 Figma 搭页面 | `/设计 在设计规范 Figma 里用 Element Plus 库搭列表页` + Figma URL |
| 写可运行后台 | `/设计 用 Element Plus 搭带侧边栏、表格的运营看板，要可运行` |
| 只改品牌色 | `品牌色改成 #E6A23C，同步 Figma 变量和代码 --el-color-primary` |
| 查本地框架 | `检查 frameworks/element-plus 是否已安装，能 import 哪些组件` |

**何时自动用 Element Plus**：Vue 3 B 端/中后台、提到 Element Plus/设计系统/Figma 组件库、走 design-workflow 全流程。

**何时不用**：纯后端、明确说不用 Element Plus、与 design 无关的小修小补。

**一次性准备**：① 业务 Figma 启用 Element Plus UI Kit 库 ② 复制 `element-plus-source-template.md` → `design/element-plus-source.md` ③ 确保 `frameworks/element-plus` 已 `npm install`（若走代码交付）。

完整说明见 [element-plus-user-guide.md](references/element-plus-user-guide.md)。

---

## 第一步：确认交付模式

在开始任何设计工作前，先确认交付模式。若用户未明确，用 AskQuestion 或简短提问：

| 模式 | 适用场景 | 委托 |
|------|----------|------|
| **代码 (Element Plus)** | Vue 3 B 端/中后台（默认） | [element-plus-integration.md](references/element-plus-integration.md) + 本地 `frameworks/element-plus` |
| **代码 (自定义)** | 营销页、强品牌差异化、非 Vue 栈 | `frontend-design` |
| **Figma (Element Plus)** | 设计稿、引用 Element Plus Figma UI Kit | [element-plus-design-system.md](references/element-plus-design-system.md) + figma-generate-design |
| **混合** | 先定调文档 → 再分别出代码和 Figma | 两者并行，以定调文档为单一真相源 |

用户说「都可以」「你看着办」时，根据上下文推断：
- Vue 3 / B 端 / 中后台 / Element Plus → **代码 (Element Plus)**
- 提到 Figma URL、设计系统、组件库 → Figma
- 提到 React/Vue/部署/跑起来 → 代码
- 全新项目且无偏好 → 默认先产出**设计方向文档**，再询问交付模式

---

## 工作流阶段

按顺序推进，每阶段产出落盘到项目目录（默认 `design/` 子目录，用户指定路径时从其指定）。

```
Task Progress:
- [ ] Phase 0: 需求澄清 → 00-brief.md
- [ ] Phase 1: 设计方向定调 → 01-direction.md
- [ ] Phase 2: 基础规则 → 02-spec.md
- [ ] Phase 3: 组件规范 → 03-components.md
- [ ] Phase 4: 页面结构 → 04-page-structure.md
- [ ] Phase 5: 视觉语言 → 05-visual-language.md
- [ ] Phase 6: AI Prompt 规则 → 06-ai-prompt-rules.md
- [ ] Phase 7: 案例库 → 07-case-library.md
- [ ] Phase 8: 页面/交互实现 → 可运行代码或 Figma
- [ ] Phase 9: 版本管理与交付 → CHANGELOG.md
```

用户只需其中某阶段时，从对应 Phase 切入，但 Phase 1 的方向定调不可跳过（除非用户提供了现成的风格板）。

---

### Phase 0: 需求澄清

收集以下信息（已有则跳过）：

1. **产品/项目**：是什么？给谁用？
2. **范围**：整站 / 单页 / 单组件 / 设计系统？
3. **约束**：技术栈、品牌色、已有资产、无障碍要求
4. **设计体系**：是否使用 Element Plus（Vue 3 B 端默认是）
5. **参考**：竞品、灵感链接、用户喜欢的/讨厌的风格
6. **交付模式**：代码 (Element Plus) / 代码 (自定义) / Figma / 混合

产出：`design/00-brief.md`（一页以内）

---

### Phase 1: 设计方向定调

**目标**：确定一个清晰、可执行的视觉方向——不是「好看」，而是「记住什么」。

执行步骤：

1. 从 brief 中提取 3–5 个关键词（调性、受众、差异化）
2. 选定一个**明确的美学方向**（不要中庸）：参考 `references/direction-options.md` 中的风格谱系
3. 确定核心视觉决策：
   - 调性（1 句话）
   - 主色 + 强调色 + 中性色（含 hex）
   - 字体配对（display + body，含 fallback）
   - 空间感（紧凑 / 呼吸 / 极端留白）
   - 标志性元素（1 个让人记住的细节）
4. 明确**禁止项**（避免 AI 通用审美：Inter/Roboto、紫渐变白底、千篇一律的 card grid）

产出：`design/01-direction.md`

模板见 [references/direction-template.md](references/direction-template.md)

**门禁**：方向文档完成且用户确认后，才进入 Phase 2。

---

### Phase 2: 基础规则（板块 1）

将方向文档**翻译**为可复用的 token 和规范。

产出 `design/02-spec.md`，包含：**颜色、圆角、阴影、间距、字体**。

| 类别 | 内容 |
|------|------|
| Color | 色板（primary/secondary/accent/neutral/semantic），含 hex 和用途 |
| Typography | 字号阶梯、行高、字重、字体栈 |
| Spacing | 间距 scale（如 4px 基准） |
| Radius | 圆角 scale |
| Shadow | 阴影层级 |

**Element Plus 模式**：以 [Element Plus 设计体系](references/element-plus-design-system.md) 为规范来源，**禁止新建 token collection**。`02-spec.md` 只记录项目覆盖项。

模板：[spec-template.md](references/spec-template.md)

**Figma 模式**：
- 读 UI Kit 内 Variables（Light / Dark）
- 用 `get_variable_defs` 读取实际变量值
- 业务文件启用 Element Plus 库后，变量自动可用

**代码模式**：同步记录 `design/element-plus-theme.css` 覆盖项（如有）；组件从 `frameworks/element-plus` 调用。

---

### Phase 3: 组件规范（板块 2）

**Element Plus 模式**（默认）：
- **禁止在业务 Figma 文件手绘或重建组件**
- 产出 `design/03-components.md` 为**三方映射表**（设计概念 → Figma 库组件名 → Vue `El*` 组件名）
- Figma 实现：`search_design_system` → `importComponentByKeyAsync`
- 组件完整列表见 [element-plus-design-system.md](references/element-plus-design-system.md)
- 代码实现：从本地 `element-plus` 直接 `import`（见 [element-plus-integration.md](references/element-plus-integration.md)）

**自定义模式**（非 Element Plus）：
基于 spec 定义每个组件的详细规则。核心组件：Button / Card / Tab / Banner / Input / Modal / Navigation / Table。

每个组件记录：变体、状态、尺寸、anatomy、token 引用、用法约束（✅/❌）。
模板：[component-spec-template.md](references/component-spec-template.md)

**实现**：
- Element Plus Figma → 导入库组件实例
- Element Plus 代码 → 本地 `frameworks/element-plus` + `element-plus`
- 自定义代码 → `design/components/` 目录

---

### Phase 4: 页面结构（板块 3）

定义宏观信息架构与布局体系。

产出 `design/04-page-structure.md`，包含：
- **页面层级**：一级/二级/浮层
- **信息结构（IA）**：主导航、分组原则
- **栅格体系**：列数、gutter、margin、container
- **布局模式**：单栏/双栏/三栏/居中窄栏
- **单页结构模板** + 响应式行为

模板：[page-structure-template.md](references/page-structure-template.md)

**Element Plus 模式**：布局使用 `el-container` / `el-header` / `el-aside` / `el-main` / `el-row` / `el-col`。详见 [element-plus-integration.md](references/element-plus-integration.md)。

---

### Phase 5: 视觉语言（板块 4）

定义品牌「看起来/感觉像什么」——超越 token 数值。

产出 `design/05-visual-language.md`，包含：
- **品牌气质** + 氛围关键词（简洁/温暖/科技/信任…）
- **插画规范**：风格、色彩、使用场景、禁止项
- **图标规范**：风格、尺寸、库选择
- **动效原则**：人格、标准动效、禁止项
- **摄影/图像** + 质感/氛围元素

模板：[visual-language-template.md](references/visual-language-template.md)

---

### Phase 6: AI Prompt 规则（板块 5）

统一 AI 生成资产的 prompt 前缀与风格描述。

产出 `design/06-ai-prompt-rules.md`，包含：
- **全局 Prompt 前缀**（mood + color + style + avoid）
- **分类模板**：空状态、Hero 背景、功能图标、错误页、头像占位
- **关键词库**：推荐使用 / 禁止使用
- **生成后验收** checklist

模板：[ai-prompt-rules.md](references/ai-prompt-rules.md)

---

### Phase 7: 案例库（板块 6）

提供正确/错误/场景示例，防止风格漂移。

产出 `design/07-case-library.md`，包含：
- **✅ 正确案例**：色彩、组件、布局的标准做法
- **❌ 错误案例**：常见 mistakes + 原因
- **📋 场景示例**：表单页、空状态、Dashboard、Settings、通知

模板：[case-library.md](references/case-library.md)

每次项目迭代中发现典型做法，追加到案例库。

---

### Phase 8: 页面/交互实现

基于 Phase 2–7 的规范，产出可交付物。

**页面实现**：
- Element Plus Figma → 读 [element-plus-design-system.md](references/element-plus-design-system.md)，`figma-generate-design` 组装（导入库实例）
- Element Plus 代码 → [element-plus-integration.md](references/element-plus-integration.md)，**组件来源：`frameworks/element-plus`**
- 自定义代码 → `frontend-design`

**交互规格**（写入页面注释或独立标注）：
- 页面转场、微交互、表单校验、空/错/加载三态

**Figma 路由**：
- Web 应用 → 并行 `generate_figma_design` + `use_figma`
- 含外部图片 → 必须走并行 capture 工作流

---

### Phase 9: 版本管理与交付（板块 7）

产出 `design/CHANGELOG.md`，记录规范迭代。

模板：[version-changelog-template.md](references/version-changelog-template.md)

**更新流程**：记录 → bump 版本 → 标注影响 → 迁移指南 → 同步代码/Figma → 通知团队

**完整交付清单**：

```
design/
├── 00-brief.md
├── 01-direction.md
├── 02-spec.md              # 板块 1: 基础规则
├── 03-components.md        # 板块 2: 组件规范
├── 04-page-structure.md    # 板块 3: 页面结构
├── 05-visual-language.md   # 板块 4: 视觉语言
├── 06-ai-prompt-rules.md   # 板块 5: AI Prompt 规则
├── 07-case-library.md      # 板块 6: 案例库
├── CHANGELOG.md            # 板块 7: 版本管理
├── element-plus-source.md  # Element Plus 模式：项目库登记
├── element-plus-theme.css (Element Plus 模式，可选)
├── tokens.css (自定义模式)
└── components/ (仅自定义模式)

frameworks/element-plus/    # 本地组件框架（强制）
├── package.json
├── node_modules/element-plus
└── src/main.ts
```

**验收标准**：
- [ ] 7 大板块文档齐全
- [ ] 视觉方向与 Phase 1 一致，无风格漂移
- [ ] Element Plus 模式：基础 UI 全部来自本地 `element-plus`，无自建替代品
- [ ] Element Plus 模式：主题差异仅通过 `--el-*` CSS Variables 覆盖
- [ ] 自定义模式：所有颜色/间距来自 spec token，无硬编码
- [ ] 组件变体完整（default + hover + disabled）
- [ ] 案例库包含 ≥3 个场景示例
- [ ] CHANGELOG 记录 v1.0 发布
- [ ] 响应式三断点可用 + 无障碍达标
- [ ] 代码可运行 / Figma 链接可访问

---

## Skill 路由表

| 任务 | 加载 skill / 参考 | MCP 工具 |
|------|-----------|----------|
| Vue 3 + Element Plus 代码实现 | [element-plus-integration.md](references/element-plus-integration.md) + 本地 `frameworks/element-plus` | — |
| 自定义代码实现 | `frontend-design` | — |
| UI/UX 参考（色板、字体配对、无障碍） | `ui-ux-pro-max` | — |
| Figma 任意写入 | `figma-use` | `use_figma` |
| Figma 页面/视图组装 | `figma-generate-design` | `use_figma`, `search_design_system`, `generate_figma_design` |
| Figma 组件/变量/设计系统 | `figma-generate-library` | `use_figma`, `create_new_file` |
| 新建 Figma 文件 | `figma-create-new-file` | `create_new_file` |

**Figma MCP 调用前必须加载对应 skill**（`figma-use` 是硬性前置）。

---

## 决策速查

**用户只要「定个风格」** → Phase 0 + Phase 1，产出 direction.md

**用户给了 Figma 链接要改** → 确认 fileKey，从 Phase 4 切入，加载 figma-generate-design

**用户要从零搭设计系统** → Phase 1→2→3 全流程，Figma 模式，figma-generate-library

**用户要 landing page 代码** → Phase 1（简版）→ Phase 4 代码模式，frontend-design

**用户说「像 XX 产品」** → Phase 0 提取参考特征，Phase 1 中明确「借鉴什么、不借鉴什么」

---

## 反模式（避免）

- 跳过方向定调直接画页面 → 风格漂移、返工
- 代码和 Figma 各用一套 token → 以 `02-spec.md` 为单一真相源
- 每个组件硬编码颜色 → 必须引用 token/variable
- Element Plus 模式下自建 Button/Input/Table（代码或 Figma）→ 应从本地 `element-plus` import
- 用 CDN / 远程脚本代替本地 `frameworks/element-plus` → 禁止
- 在业务 Figma 文件 `createVariable` / `createComponent` 重建 Element Plus 体系 → 禁止
- Figma 不加载 figma-use 就调 use_figma → 高概率失败
- 所有项目都用 Inter + 紫渐变 → 违反 Phase 1 禁止项

---

## 参考文件

| 文件 | 对应板块 |
|------|----------|
| [direction-template.md](references/direction-template.md) | 前置：设计方向 |
| [direction-options.md](references/direction-options.md) | 前置：美学方向谱系 |
| [spec-template.md](references/spec-template.md) | 板块 1：基础规则 |
| [component-spec-template.md](references/component-spec-template.md) | 板块 2：组件规范 |
| [page-structure-template.md](references/page-structure-template.md) | 板块 3：页面结构 |
| [visual-language-template.md](references/visual-language-template.md) | 板块 4：视觉语言 |
| [ai-prompt-rules.md](references/ai-prompt-rules.md) | 板块 5：AI Prompt 规则 |
| [case-library.md](references/case-library.md) | 板块 6：案例库 |
| [version-changelog-template.md](references/version-changelog-template.md) | 板块 7：版本管理 |
| [element-plus-design-system.md](references/element-plus-design-system.md) | Element Plus 设计体系（原则+Token+Figma+组件） |
| [element-plus-user-guide.md](references/element-plus-user-guide.md) | Element Plus 使用指南 |
| [element-plus-source-template.md](references/element-plus-source-template.md) | 项目设计源登记模板 |
| [element-plus-integration.md](references/element-plus-integration.md) | Element Plus 代码集成（本地框架） |
| [figma-integration.md](references/figma-integration.md) | Figma 集成（MCP OAuth + REST PAT） |
