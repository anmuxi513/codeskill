# Figma 集成规范

> 设计工作流 Figma 交付模式的接入说明

## 两种接入方式

| 方式 | 用途 | 认证 |
|------|------|------|
| **Figma MCP**（推荐） | Agent 读写设计稿、`use_figma`、Code Connect | OAuth（Cursor 插件） |
| **REST API** | 脚本批量导出、CI、自定义工具 | Personal Access Token |

**不要**把 PAT 写入 `mcp.json` 的 headers——官方 Remote MCP 使用 OAuth，PAT 会破坏握手。

---

## Figma MCP（Cursor）

### 配置

项目已配置 `.cursor/mcp.json`：

```json
{
  "mcpServers": {
    "figma": {
      "type": "http",
      "url": "https://mcp.figma.com/mcp"
    }
  }
}
```

### 认证

1. Cursor → `Ctrl+Shift+P` → **Cursor: Open MCP Settings**
2. 找到 `figma` → **Connect / Authenticate**
3. 浏览器登录 Figma → Allow

验证：调用 MCP 工具 `whoami`，应返回当前账号信息。

### MCP 调用前置 Skill

| 操作 | 必须加载 |
|------|----------|
| 任意 `use_figma` | `figma-use` |
| 组装页面/视图 | `figma-generate-design` |
| 创建组件/变量 | `figma-generate-library` |
| 新建文件 | `figma-create-new-file` |

---

## REST API（Personal Access Token）

### 配置

1. 复制 `.env.example` → `.env`
2. 填入 `FIGMA_ACCESS_TOKEN`（从 Figma Settings → Security 生成）
3. `.env` 已在 `.gitignore`，**禁止提交**

### 验证

```powershell
$headers = @{ "X-Figma-Token" = $env:FIGMA_ACCESS_TOKEN }
Invoke-RestMethod -Uri "https://api.figma.com/v1/me" -Headers $headers
```

### 常用端点

| 端点 | 用途 |
|------|------|
| `GET /v1/files/:key` | 获取文件 JSON |
| `GET /v1/files/:key/nodes?ids=` | 获取指定节点 |
| `GET /v1/files/:key/images` | 导出图片 |
| `GET /v1/me` | 验证 token |

文档：https://developers.figma.com/docs/rest-api/

---

## design-workflow 中的 Figma 模式

Phase 8 选择 Figma 交付时：

1. 确认 MCP 已 Connect（`whoami` 通过）
2. 读 [element-plus-design-system.md](element-plus-design-system.md) — **规范与组件的唯一来源**
3. 业务文件启用 Element Plus UI Kit（`get_libraries` → 添加库）
4. `search_design_system` 搜组件 → `importComponentByKeyAsync` 导入实例
5. 布局使用 Container / Row / Col 对应组件实例
6. **禁止**在业务文件手写 token 或组件

社区 UI Kit：https://www.figma.com/community/file/1256091634199852065  
资源索引：https://element-plus.org/zh-CN/resource/index.html  
代码侧本地框架：`frameworks/element-plus`

---

## 安全

- PAT 等同于密码，不要写入代码、skill、或 git 仓库
- 聊天中泄露的 token 应在 Figma Settings 中**撤销并重新生成**
- MCP OAuth token 由 Cursor 管理，无需手动配置
