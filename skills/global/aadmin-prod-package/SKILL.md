---
name: aadmin-prod-package
description: 把 xiangsu-vr-admin（A端 后台）构建成生产环境前端包，打包成与 aadmin-prod_MMdd_HHmm.zip 完全一致的 zip（dist 内容平铺在压缩包根目录），产物直接放在项目自己的 dist 目录（下次构建会自动清掉上一版），打包完自动弹出资源管理器窗口定位到该压缩包，方便直接拖拽发给别人。只要用户说「生产包」「打个生产包」「生产环境包」「出个生产 zip」「构建生产版本」「打个包给运维/部署」「prod 包」，就立即执行本技能，不要反问构建命令或输出目录；也用于重新构建、确认包内容。本技能只负责构建 zip 交付物，不负责上传服务器。
---

# A端 生产包构建

用户说「生产包」= 现在就用 `build:prod` 构建生产版本，打成指定格式的 zip，并弹出文件夹窗口，方便拖给别人。**直接执行，不要反问**。

## 一条命令

```bat
"C:\Users\jiangyifan.DESKTOP-VN7HI4D\.claude\skills\aadmin-prod-package\scripts\build-prod.cmd"
```

产物直接落在项目 `dist` 里：`D:\code\xiangsu-vr-admin\dist\aadmin-prod_<MMdd_HHmm>.zip`。

> 不要直接 `powershell -File build-prod.ps1`：本机执行策略禁止运行脚本，会报 UnauthorizedAccess。用 `.cmd`。

## 产物格式（必须与参照包一致）

参照：`C:\Users\jiangyifan.DESKTOP-VN7HI4D\Downloads\aadmin-prod_1119_1801.zip`（早期放在 Downloads，现在统一放 `dist`）

- 位置：`项目根/dist/aadmin-prod_<MMdd>_<HHmm>.zip`
- 文件名：`<aadmin-prod>_<MMdd>_<HHmm>.zip`，日期时间是**本次构建时间**
- `dist` 是构建产物目录，`build:prod` 每次会清空它，上一版 zip 随之消失；脚本另外也会在打包前主动删掉 `dist` 里残留的 `aadmin-prod_*.zip`，所以 `dist` 里永远只有最新一版
- 内容：`dist` 里的东西**平铺在压缩包根目录**，没有外层文件夹
- 根目录固定有 `index.html`、`favicon.ico`、`static/`
- 典型条目数 57 个左右，体积 0.8~1 MB

```
aadmin-prod_1120_1523.zip
├─ index.html
├─ favicon.ico
└─ static/
   ├─ css/…
   ├─ js/…
   ├─ fonts/…
   └─ img/…
```

## 脚本做的事

1. 定位项目根目录（`package.json` + `vue.config.js` + `build:prod`）
2. `npm.cmd run build:prod`（**生产模式**，接口地址取 `.env.production`，不要用 `build:stage`）
3. 校验 `dist/index.html`、`dist/static/` 存在
4. 先删掉 `dist` 里上一版的 `aadmin-prod_*.zip`，再压到临时文件、最后搬进 `dist`（避免把 zip 自己打进包里）
5. 校验 zip：条目数、根目录必须有 `index.html` 和 `static/`
6. `explorer.exe /select` 打开 `dist` 目录并选中该 zip

## 参数

```bat
build-prod.cmd                  :: 标准：build:prod + 打包 + 弹窗
build-prod.cmd -SkipBuild       :: 复用已有 dist，不重新构建
build-prod.cmd -NoOpenExplorer  :: 不弹窗
build-prod.cmd -OutDir D:\tmp   :: 换个输出目录（默认 dist）
```

## 注意

- **生产包 ≠ 测试包**：`build:prod` 用 `.env.production`（`/bvr-gate/api/admin` 相对路径），`build:stage` 用 `.env.staging`，两者域名配置不同，别混。
- 构建会覆盖仓库里的 `dist/`；如果同时有人要发测试包，让他先发或重新构建，`dist` 只保留最后一次构建结果。
- 压缩包只包含 `dist` 内容，不带源码、不带 sourcemap（`productionSourceMap: false` 已关闭）。
- 弹窗可能被资源管理器复用已有窗口，属正常现象。

## 向用户报告

只报三样：zip 完整路径、大小 / 文件数、是否已弹窗。需要交付说明时再补一句“根目录是 index.html + static，可直接解压覆盖”。
