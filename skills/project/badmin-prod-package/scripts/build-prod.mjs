#!/usr/bin/env node
/**
 * 生产包：合并到 release -> build:prod -> 打成 badmin-prod-<时间戳>.zip -> 弹出文件夹
 *
 *   node build-prod.mjs               完整流程
 *   node build-prod.mjs --no-push     只本地合并，不推送 release
 *   node build-prod.mjs --no-merge    不合并，直接拿当前分支构建打 zip（应急）
 *   node build-prod.mjs --no-open     打完不弹资源管理器
 *   node build-prod.mjs --skip-build  复用现有 dist/
 *   node build-prod.mjs --commit      脏工作区先自动提交
 */
import { spawn, spawnSync } from 'node:child_process'
import { existsSync, mkdirSync, readFileSync, readdirSync, rmSync, statSync } from 'node:fs'
import { homedir } from 'node:os'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'
import { commitAll, currentBranch, dirtyFiles, mergeToTest, restoreBranch, syncBranch } from './_git.mjs'

const here = dirname(fileURLToPath(import.meta.url))
const skillRoot = resolve(here, '..')

const argv = process.argv.slice(2)
const flag = (...names) => names.some(n => argv.includes(n))
const opt = (name, dflt) => {
  const i = argv.indexOf(name)
  return i >= 0 && argv[i + 1] && !argv[i + 1].startsWith('--') ? argv[i + 1] : dflt
}

const OPT = {
  help: flag('-h', '--help'),
  noPush: flag('--no-push'),
  noMerge: flag('--no-merge'),
  noOpen: flag('--no-open'),
  skipBuild: flag('--skip-build'),
  commit: flag('--commit'),
  verbose: flag('--verbose', '-v'),
  outDir: opt('--out', ''),
}

const t0 = Date.now()
const elapsed = () => ((Date.now() - t0) / 1000).toFixed(0) + 's'
let stepNo = 0
const STEPS = 6
const step = msg => console.log('\n[' + ++stepNo + '/' + STEPS + '] ' + msg)
const info = msg => console.log('    ' + msg)

const pad = n => String(n).padStart(2, '0')
function stamp(d = new Date()) {
  return (
    d.getFullYear() + pad(d.getMonth() + 1) + pad(d.getDate()) + '_' +
    pad(d.getHours()) + pad(d.getMinutes()) + pad(d.getSeconds())
  )
}
const mb = b => (b / 1024 / 1024).toFixed(1) + 'MB'

function loadConfig() {
  const localPath = join(skillRoot, 'config', 'prod.local.json')
  let cfg = {}
  try {
    cfg = JSON.parse(readFileSync(localPath, 'utf8'))
  } catch (err) {
    if (err.code !== 'ENOENT') throw err
  }
  return {
    appDirName: process.env.PROD_APP_DIR || cfg.appDirName || 'badmin',
    gitReleaseBranch: process.env.PROD_GIT_RELEASE_BRANCH || cfg.gitReleaseBranch || 'release',
    gitRemote: process.env.PROD_GIT_REMOTE || cfg.gitRemote || 'origin',
    // 留空 = 就打在项目自己的 dist/ 里（下次构建会被 dist 一起清掉，不会越堆越多）
    outDir: OPT.outDir || process.env.PROD_OUT_DIR || cfg.outDir || '',
  }
}

function findProjectRoot(start) {
  let dir = start
  for (let i = 0; i < 6; i++) {
    const pkg = join(dir, 'package.json')
    if (existsSync(pkg)) {
      try {
        const json = JSON.parse(readFileSync(pkg, 'utf8'))
        if (json.scripts && json.scripts['build:prod']) return dir
      } catch {}
    }
    const parent = dirname(dir)
    if (parent === dir) break
    dir = parent
  }
  throw new Error('没找到项目根目录（需要包含带 build:prod 的 package.json）')
}

function dirStats(dir, skip = () => false) {
  let files = 0
  let bytes = 0
  const walk = d => {
    for (const e of readdirSync(d, { withFileTypes: true })) {
      const p = join(d, e.name)
      if (e.isDirectory()) walk(p)
      else if (!skip(p)) {
        files++
        bytes += statSync(p).size
      }
    }
  }
  walk(dir)
  return { files, bytes }
}

function runNpm(cwd, args, extraEnv) {
  return new Promise(done => {
    const isWin = process.platform === 'win32'
    const env = { ...process.env, ...extraEnv }
    const cmd = 'npm ' + args
    const child = isWin
      ? spawn('cmd.exe', ['/d', '/s', '/c', cmd], { cwd, env, windowsHide: true })
      : spawn('sh', ['-c', cmd], { cwd, env })
    let out = ''
    const onData = d => {
      out += d.toString()
      if (OPT.verbose) process.stdout.write(d)
    }
    child.stdout.on('data', onData)
    child.stderr.on('data', onData)
    child.on('error', err => done({ code: -1, out: out + '\n' + err.message }))
    child.on('close', code => done({ code, out }))
  })
}

function missingDeps(projectRoot) {
  const pkg = JSON.parse(readFileSync(join(projectRoot, 'package.json'), 'utf8'))
  const all = { ...(pkg.dependencies || {}), ...(pkg.devDependencies || {}) }
  return Object.keys(all).filter(n => !existsSync(join(projectRoot, 'node_modules', ...n.split('/'))))
}

async function ensureDeps(projectRoot) {
  const missing = missingDeps(projectRoot)
  if (!missing.length) return
  info('node_modules 里缺少 ' + missing.length + ' 个依赖: ' + missing.join(', '))
  info('跑一次 npm install 补齐…')
  const r = await runNpm(projectRoot, 'install --no-audit --no-fund')
  if (r.code !== 0) {
    const tail = r.out.split(/\r?\n/).filter(Boolean).slice(-15).join('\n')
    throw new Error('npm install 失败，缺的依赖: ' + missing.join(', ') + '\n----- 末尾 -----\n' + tail)
  }
  const still = missingDeps(projectRoot)
  if (still.length) throw new Error('依赖还是没装上: ' + still.join(', ') + '（检查 .npmrc 里 @streamax 私有源 192.168.150.83:4873 是否可达，通常要连 VPN）')
  info('依赖已补齐')
}

async function buildProd(projectRoot) {
  const distDir = join(projectRoot, 'dist')
  if (OPT.skipBuild && existsSync(join(distDir, 'index.html'))) {
    info('复用现有 dist/（--skip-build）')
    return distDir
  }
  await ensureDeps(projectRoot)
  // Node 17+ 的 OpenSSL 3 会让 webpack4 的 md4 报错，直接带上 legacy provider
  const nodeMajor = Number(process.versions.node.split('.')[0])
  const env = nodeMajor >= 17 ? { NODE_OPTIONS: '--openssl-legacy-provider' } : {}
  console.log('    > npm run build:prod  (production 环境，输出 dist/)' + (nodeMajor >= 17 ? ' + openssl-legacy-provider' : ''))
  let r = await runNpm(projectRoot, 'run build:prod', env)
  if (r.code !== 0 && /ERR_OSSL_EVP_UNSUPPORTED|error:0308010C/.test(r.out)) r = await runNpm(projectRoot, 'run build:prod')
  if (r.code !== 0) {
    const tail = r.out.split(/\r?\n/).filter(Boolean).slice(-25).join('\n')
    throw new Error('构建失败 (exit ' + r.code + ')\n----- 构建日志末尾 -----\n' + tail)
  }
  if (!existsSync(join(distDir, 'index.html'))) throw new Error('构建结束但 dist/index.html 不存在')
  return distDir
}

/** 用 bsdtar 打 zip：把 dist 的一级子项显式列出来，避免出现 "./" 前缀 */
function makeZip(distDir, zipPath) {
  // 排除 .zip：--skip-build 重打包时 dist 里可能躺着上一次的包，别套娃
  const entries = readdirSync(distDir).filter(n => !n.toLowerCase().endsWith('.zip'))
  if (!entries.length) throw new Error('dist/ 是空的，没法打包')
  return new Promise((res, rej) => {
    const child = spawn('tar', ['-caf', zipPath, '-C', distDir, ...entries], { stdio: 'ignore', windowsHide: true })
    child.on('error', rej)
    child.on('close', code => (code === 0 ? res() : rej(new Error('tar 打包 zip 失败 exit ' + code))))
  })
}

/** 读 zip 里的条目名：bsdtar 能直接列出 zip */
function listZip(zipPath) {
  const r = spawnSync('tar', ['-tf', zipPath], { encoding: 'utf8', windowsHide: true })
  if (r.status !== 0) throw new Error('读不了 zip: ' + (r.stderr || '').trim())
  return r.stdout.split(/\r?\n/).map(s => s.trim()).filter(Boolean)
}

function openInExplorer(filePath) {
  if (process.platform !== 'win32' || OPT.noOpen) return false
  spawn('explorer.exe', ['/select,' + filePath], { detached: true, stdio: 'ignore' }).unref()
  return true
}

async function main() {
  if (OPT.help) {
    console.log('用法: node build-prod.mjs [选项]\n\n' +
      '  --no-push          合并到 release 但不推送远端\n' +
      '  --no-merge         跳过 git 合并，直接拿当前分支构建\n' +
      '  --commit           工作区有未提交改动时先自动提交再合并\n' +
      '  --skip-build       复用现有 dist/，只重新打 zip\n' +
      '  --no-open          打完不弹资源管理器\n' +
      '  --out <目录>        输出目录，默认用户目录下的 Downloads\n' +
      '  --verbose, -v      打印构建原始输出')
    return
  }

  const cfg = loadConfig()
  const projectRoot = findProjectRoot(skillRoot)
  const ts = stamp()
  const outDir = cfg.outDir || join(projectRoot, 'dist')
  const zipName = cfg.appDirName + '-prod-' + ts + '.zip'
  const zipPath = join(outDir, zipName)

  console.log('生产包构建 -> ' + cfg.appDirName + '-prod-' + ts + '.zip')
  console.log('  输出目录: ' + outDir)

  let originalBranch = ''
  let syncNote = ''
  let testHead = ''
  let distDir = ''
  let stats = { files: 0, bytes: 0 }

  try {
    /* 1. 合并到 release */
    if (OPT.noMerge) {
      step('跳过 git 合并（--no-merge 应急模式）')
      info('注意：这个包不在 ' + cfg.gitReleaseBranch + ' 分支上，不好回溯')
    } else {
      step('合并代码到 ' + cfg.gitReleaseBranch + ' 分支')
      const dirty = dirtyFiles(projectRoot)
      if (dirty.length) {
        if (!OPT.commit) {
          throw new Error(
            '工作区还有未提交的改动，没法合并到 ' + cfg.gitReleaseBranch + ' 分支：\n  ' +
              dirty.slice(0, 10).join('\n  ') + (dirty.length > 10 ? '\n  ... 共 ' + dirty.length + ' 处' : '') +
              '\n\n先提交再打包，或者加 --commit 让脚本替你自动提交。'
          )
        }
        info('已自动提交 ' + dirty.length + ' 处改动 -> ' + commitAll(projectRoot, 'chore: 打生产包前自动提交本地改动 ' + ts))
      }
      const sourceBranch = currentBranch(projectRoot)
      originalBranch = sourceBranch
      const res = mergeToTest(projectRoot, {
        testBranch: cfg.gitReleaseBranch,
        remote: cfg.gitRemote,
        sourceBranch,
        push: !OPT.noPush,
        log: info,
      })
      testHead = res.head
      info(cfg.gitReleaseBranch + ' 现在指向 ' + res.head + (res.merged ? '' : '（本来就是最新的）'))
    }

    /* 2. 构建 */
    step('构建生产包 (npm run build:prod)')
    distDir = await buildProd(projectRoot)
    // 统计产物体积时别把 dist 里已有的 zip 算进去（--skip-build 时它会躺在里面）
    stats = dirStats(distDir, p => p.toLowerCase().endsWith('.zip'))
    info('产物 ' + stats.files + ' 个文件 / ' + mb(stats.bytes) + '，耗时 ' + elapsed())
  } finally {
    // 不管构建成功失败都切回原分支，并把它同步到远端
    if (originalBranch) {
      try {
        if (restoreBranch(projectRoot, originalBranch)) console.log('\n（已切回原来的分支 ' + originalBranch + '）')
        if (!OPT.noPush) {
          const r = syncBranch(projectRoot, cfg.gitRemote, originalBranch)
          if (r.pushed) {
            syncNote = '已顺手把 ' + originalBranch + ' 的 ' + r.count + ' 个提交推到 ' + cfg.gitRemote
            console.log('（' + originalBranch + ' 有 ' + r.count + ' 个提交没推送，已同步到 ' + cfg.gitRemote + '）')
          } else if (r.reason) {
            syncNote = r.reason
          }
        }
      } catch (err) {
        syncNote = '源分支自动同步失败，需要手动 git push'
        console.error('\n[注意] 切回/同步分支 ' + originalBranch + ' 失败（不影响本次打包）: ' + err.message)
        console.error('        手动跑一下: git checkout ' + originalBranch + ' && git push ' + cfg.gitRemote + ' ' + originalBranch)
      }
    }
  }

  /* 3. 打 zip */
  step('打成 zip 压缩包')
  mkdirSync(outDir, { recursive: true })
  const html = readFileSync(join(distDir, 'index.html'), 'utf8')
  await makeZip(distDir, zipPath)
  const zipSize = statSync(zipPath).size
  info(zipName + '  ' + mb(zipSize))

  // 只留最新一版：--skip-build 重打包时不会把旧 zip 越堆越多
  const stale = readdirSync(outDir).filter(
    f => f.startsWith(cfg.appDirName + '-prod-') && f.toLowerCase().endsWith('.zip') && f !== zipName
  )
  for (const f of stale) rmSync(join(outDir, f), { force: true })
  if (stale.length) info('已清掉 ' + stale.length + ' 个旧包: ' + stale.join(', '))

  /* 4. 校验 zip */
  step('校验压缩包')
  const entries = listZip(zipPath)
  if (!entries.includes('index.html')) throw new Error('zip 根目录里没有 index.html，包打错了')
  if (!entries.some(e => e.startsWith('static/'))) throw new Error('zip 里没有 static/ 目录，包不完整')
  const asset = (html.match(/static\/js\/app\.[0-9a-zA-Z]+\.js/) || [])[0]
  info('条目 ' + entries.length + ' 个，index.html 和 static/ 都在根目录' + (asset ? '，入口资源 ' + asset : ''))

  /* 5. 弹出文件夹 */
  step('打开文件夹')
  const opened = openInExplorer(zipPath)
  info(opened ? '已在资源管理器中选中该压缩包' : '（--no-open 或非 Windows，跳过弹窗）')

  console.log('\n' + '='.repeat(64))
  console.log(' 生产包完成  用时 ' + elapsed())
  if (testHead) console.log(' 发布分支 : ' + cfg.gitReleaseBranch + ' @ ' + testHead + (OPT.noPush ? '  (未推送)' : '  (已推送)'))
  if (originalBranch) console.log(' 源分支   : ' + originalBranch + (syncNote ? '（' + syncNote + '）' : ''))
  console.log(' 产物     : ' + stats.files + ' 个文件 / ' + mb(stats.bytes))
  console.log(' 压缩包   : ' + zipPath)
  console.log(' (dist/ 下次构建会整个清空，所以旧包不用管)')
  console.log(' 大小     : ' + mb(zipSize) + '，' + entries.length + ' 个条目')
  console.log('='.repeat(64))
  console.log('解压后把 index.html / static / dist / logo.png / favicon.ico 放到 nginx 站点根目录即可。')
}

main().catch(err => {
  console.error('\n[生产包失败] ' + err.message)
  process.exit(1)
})
