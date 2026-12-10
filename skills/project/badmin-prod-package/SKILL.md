---
name: badmin-prod-package
description: 为 vehicle-road-admin（D:\code\vehicle-road-admin，车路协同管理后台 badmin）构建生产环境 zip 包：先把当前分支合并进 release 分支并推送，再执行 npm run build:prod，打成 badmin-prod-YYYYMMDD_HHMMSS.zip **放在项目自己的 dist 目录**（下次构建会随 dist 一起清掉，不会越堆越多），最后自动弹出资源管理器并选中压缩包，方便直接拖给别人。只要用户说"生产包""打个生产包""生产环境包""构建生产包""出个生产包""生产包给我""打个生产 zip""发个生产版本"等，就使用本 skill。不要用于测试环境部署（那是 deploy-test），也不要和 patrol-web/road-admin、saas-patrol 的生产包 skill 混用。
---

# 生产包（vehicle-road-admin → badmin-prod-<时间戳>.zip）

## 一句话概括

**先把当前分支合并进 `release` 分支并推送** → `npm run build:prod` → 把 `dist/` 的内容打成 `badmin-prod-YYYYMMDD_HHMMSS.zip` 放回项目自己的 `dist/`（下次构建自动清掉旧包）→ 弹出资源管理器选中它。

一条命令跑完，**不要自己拼 git merge / 压缩命令**：

```bash
node .agents/skills/badmin-prod-package/scripts/build-prod.mjs
```

在项目根目录 `D:\code\vehicle-road-admin` 下执行。

## 为什么先合并 release

生产包是要交到别人手上、装到现场环境的东西，必须能对应到 `release` 分支上的一个提交。这样现场出问题能立刻定位"这包是哪版代码"，也能随时按 `release` 重新打一个一模一样的包。所以工作区必须是干净的，不能拿未提交的代码打生产包。

## 产物长什么样

- 文件名：`badmin-prod-YYYYMMDD_HHMMSS.zip`（例：`badmin-prod-20261119_183706.zip`）
- 位置：`D:\code\vehicle-road-admin\dist\badmin-prod-<时间戳>.zip`（就在构建产物目录里；下次 `build:prod` 清空 dist 时上一版自动没了，脚本每次也会顺手删掉 dist 里其它同名旧包，永远只有最新一个）
- 结构：**dist 的内容直接铺在 zip 根目录**，不带外层目录：
  ```
  index.html
  favicon.ico
  logo.png
  static/css/...  static/js/...
  dist/js/...     （streamap 地图引擎，构建时自动拷进去的）
  ```
- 大小：约 21MB / 500 个条目
- 现场用法：解压后把里面的东西丢到 nginx 站点根目录

## 流程（5 步）

1. **合并到 release**：检查工作区 → `git fetch` → 切到 `release`（缺则从 `origin/release` 建）→ 合并当前分支 → `git push origin release`。有冲突会自动 `merge --abort` 并退出。
2. **构建**：先按 `package.json` 补齐 `node_modules` 缺的依赖，再跑 `build:prod`（读 `.env.production`），产物在 `dist/`。构建完立刻切回你原来的分支，**并把你分支上没推的提交推掉**（否则 IDE 会一直显示"同步更改 N 个"，看着像脚本把仓库改乱了）。
3. **打 zip**：用 bsdtar 把 `dist/` 的一级子项显式打包（跳过 `.zip` 自身，避免套娃），避免出现 `./` 前缀，条目名和参考包一致；打完顺手清掉 dist 里其它 `badmin-prod-*.zip`。
4. **校验**：重新读一遍 zip，确认根目录有 `index.html`、有 `static/`，条目数正常。
5. **弹窗**：`explorer /select,<zip>` 打开文件夹并选中压缩包，直接拖走即可。

## 失败处理

| 现象 | 处理 |
| --- | --- |
| 工作区有未提交改动 | 脚本列出文件并中止。让用户先提交，或加 `--commit`（脚本用 `chore: 打生产包前自动提交本地改动 <ts>` 提交） |
| 合并有冲突 | 脚本已 `merge --abort`。把冲突文件贴给用户，让他手动 `git checkout release && git merge <分支>` |
| 推送失败 | 脚本中止（本地已合并）。检查 GitLab 1.13.192.155 可达性与凭据；急用可 `--no-push`，但要说明 release 没同步 |
| 构建失败 | 贴日志末尾。缺依赖会自动 `npm install`；卡在 `@streamax` 私有源（`192.168.150.83:4873`）就是没连 VPN |
| zip 校验不过 | 说明 dist 不完整或打包失败，别把这个包给用户，重跑一次 |
| 没弹出窗口 | 可能被系统窗口策略拦了，直接把 zip 的完整路径发给用户 |

## 常用变体

```bash
# 标准生产包
node .agents/skills/badmin-prod-package/scripts/build-prod.mjs

# 只本地合并 release，不推送（内网 GitLab 抽风时）
node .agents/skills/badmin-prod-package/scripts/build-prod.mjs --no-push

# 工作区有没提交的改动，让脚本先自动提交
node .agents/skills/badmin-prod-package/scripts/build-prod.mjs --commit

# 只是重新打一次 zip，不合并也不构建
node .agents/skills/badmin-prod-package/scripts/build-prod.mjs --skip-build --no-merge

# 打完不弹窗；或临时换个输出目录（默认就打在项目 dist/ 里）
node .agents/skills/badmin-prod-package/scripts/build-prod.mjs --no-open
node .agents/skills/badmin-prod-package/scripts/build-prod.mjs --out D:\临时
```

## 汇报模板

```
生产包已生成 ✅
- 源分支：<branch> @ <commit>
- 发布分支：release @ <commit>（已合并并推送 origin）
- 产物：501 个文件 / 43.4MB
- 压缩包：D:\code\vehicle-road-admin\dist\badmin-prod-20261120_153000.zip（21.7MB，508 个条目）
- 已为你打开文件夹并选中压缩包，直接拖走即可
```

用了 `--no-push` / `--no-merge` 时必须在汇报里点明。

## 不要做的事

- 不要跳过合并 release 直接打包（除非用户明确要 `--no-merge` 应急）。
- 不要用 `build:stage` 打生产包——那是测试环境用的（`deploy-test` skill 管）。
- 不要 `git push -f release`，不要改写 release 历史。
- 不要手工删 `dist/` 之外的构建产物；`dist/` 是构建输出，可以覆盖。
- 不要动 `.env.production` 里的 API 地址去"适配"某个现场——要改先问用户。
- 不要把包直接放到服务器上（这个 skill 只出包，不发版）。

## 配置

`config/prod.local.json`（可选，缺省值就够用）：

| 字段 | 含义 |
| --- | --- |
| `appDirName` | 包名前缀，默认 `badmin` → `badmin-prod-<ts>.zip` |
| `gitReleaseBranch` | 发布分支，默认 `release` |
| `gitRemote` | 远端名，默认 `origin` |
| `outDir` | 输出目录，留空 = 项目的 `dist/`（推荐留空，旧包会被自动清掉） |

环境变量覆盖：`PROD_APP_DIR`、`PROD_GIT_RELEASE_BRANCH`、`PROD_GIT_REMOTE`、`PROD_OUT_DIR`。

> 注意：`dist/` 在 `.gitignore` 里，所以包不会进版本库；但 `dist/` 每次构建都会被清空，**要长期留档就自己另存一份**。
