---
name: build-prod-package
description: 为 patrol-web（road-admin）构建生产环境前端 zip 包。只要用户说“生产包”“打生产包”“生产环境包”“构建生产包”“出一个生产包”“生产包给我”“打个生产 zip”等，就使用本 skill：执行 build:prod、校验生产 API、在项目 dist 目录生成 road-admin-prod_MMDD_HHmm.zip，并自动打开 dist 文件夹选中压缩包方便拖拽发送。不要用于测试环境部署。
---

# 生产包构建（road-admin）

## 何时使用

当用户要求生成**生产环境**前端压缩包、用于发给运维/客户/同事时，直接执行本流程。典型说法：

- “生产包”
- “打生产包”
- “生产环境包”
- “构建生产包”
- “出一个生产包”
- “生产包给我”
- “打个生产 zip”

不要和测试环境部署混淆：测试部署用另一个 skill（deploy-test-env）。

## 固定信息

| 项 | 值 |
| --- | --- |
| 项目 | D:/code/patrol-web（Vue 2 / eladmin-web） |
| 构建命令 | npm run build:prod |
| 生产 API | /bvr-gate/api（相对路径，.env.production） |
| 输出目录 | D:/code/patrol-web/dist |
| 文件名 | road-admin-prod_MMDD_HHmm.zip（例：road-admin-prod_1119_1801.zip） |
| zip 结构 | 根目录直接是 index.html、static、roadInfo.json，不带 road-admin 外层目录 |
| 压缩方式 | zip（deflate），包含 .gz 静态文件 |

zip 就放在项目自己打出来的 dist 目录下。每次重新执行 build:prod，Vue CLI 会先清空 dist，所以上一次的 zip 会自动删除，只会留下本次的新包。

参考样例格式：C:/Users/jiangyifan.DESKTOP-VN7HI4D/Downloads/road-admin-prod_1119_1801.zip

## 一键构建

在 PowerShell 中执行：

~~~powershell
$skill = Join-Path $env:USERPROFILE ".agents/skills/build-prod-package"
node "$skill/scripts/build-prod-package.mjs"
~~~

脚本会：

1. 检查项目、Git
2. 执行 production 构建到 dist（会清空旧的 dist，包括上一次的 zip）
3. 校验 index、静态资源、生产 API /bvr-gate/api，并拒绝包含测试 API 的产物
4. 在 dist 根目录生成 zip（自动排除旧 zip，避免把压缩包自己打进去）
5. 校验 zip 内 index.html 和 static/
6. 自动用资源管理器打开 dist 并选中 zip

构建通常 30 秒到 2 分钟。如果通过工具调用，建议用 run_in_background: true，再用 job_output 收集结果；不要中途 kill。

## 常用参数

~~~powershell
# 使用现有 dist 直接打包，不重新构建（旧 zip 不会被清理）
node "$skill/scripts/build-prod-package.mjs" --skip-build

# 打包但不自动打开文件夹
node "$skill/scripts/build-prod-package.mjs" --no-open

# 保留构建日志临时目录
node "$skill/scripts/build-prod-package.mjs" --keep-local

# 指定项目路径
node "$skill/scripts/build-prod-package.mjs" --project "D:/code/patrol-web"
~~~

## 完成后必须检查

脚本输出 === 生产包结果 === 和 REPORT_JSON=，确认：

- 状态：成功
- 文件：D:/code/patrol-web/dist/road-admin-prod_MMDD_HHmm.zip
- 条目：约 227
- 生产 API 校验通过（/bvr-gate/api）
- 已打开：是

把 zip 的完整路径和大小告诉用户。不要只说“打好了”而不给路径。

## 常见问题

- **产物里出现测试 API**：脚本会拒绝打包。确认用的是 npm run build:prod，不是 build:stage。
- **旧 zip 没被删掉**：只有重新执行构建（默认模式）才会清空 dist；用 --skip-build 不会清理旧包。
- **zip 结构有外层 road-admin 目录**：脚本会报错。zip 根目录必须直接是 index.html 和 static/。
- **打开文件夹失败**：在远程/无桌面会话中 explorer 可能无法弹出窗口；zip 仍然会正常生成，直接给用户路径即可。

## 禁止事项

- 不要把这个包直接部署到服务器；它只是给运维/客户的生产包。
- 不要用 build:stage 的产物冒充生产包。
- 不要修改 zip 内部结构（不要加 road-admin 外层目录）。
- 不要把生产包和测试包混在一起发。
