#!/usr/bin/env node
/**
 * patrol-web 生产包构建
 *
 * 流程：production 构建 -> 校验 API 地址 -> 打成 zip -> 校验 zip -> 打开文件夹并选中
 * 默认输出到 Downloads，文件名 road-admin-prod_MMDD_HHmm.zip。
 */
import { spawn, spawnSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import {
  createWriteStream, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync,
  rmSync, statSync,
} from 'node:fs'
import os from 'node:os'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

const skillDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..')
const cfg = JSON.parse(readFileSync(path.join(skillDir, 'config', 'package.json'), 'utf8'))
const args = parseArgs(process.argv.slice(2))

if (args.help) {
  printHelp()
  process.exit(0)
}

const projectRoot = path.resolve(args.project || expandPath(cfg.projectRoot))
const distDir = path.join(projectRoot, cfg.build.outputDir)
const outDir = distDir
const tmpDir = mkdtempSync(path.join(os.tmpdir(), 'road-admin-prod-'))
const buildLog = path.join(tmpDir, 'build.log')

const state = {
  buildSeconds: 0,
  files: 0,
  size: 0,
  gzFiles: 0,
  git: {},
  zipPath: '',
  zipSize: 0,
  zipSha: '',
  zipEntries: 0,
  opened: false,
}

main().catch((err) => {
  console.error('')
  console.error('[失败] ' + err.message)
  process.exitCode = 1
}).finally(() => {
  if (!args.keepLocal) {
    try { rmSync(tmpDir, { recursive: true, force: true }) } catch { /* ignore */ }
  }
})

async function main() {
  console.log('')
  console.log('=== patrol-web 生产包构建 ===')
  console.log('项目:   ' + projectRoot)
  console.log('输出:   ' + outDir)
  console.log('模式:   ' + (args.skipBuild ? '使用现有 ' + cfg.build.outputDir : 'production 构建 + 打包'))
  console.log('')

  preflight()
  if (!args.skipBuild) await buildProject()
  else log('2/5', '跳过构建，使用现有 ' + cfg.build.outputDir)
  validateDist()
  makeZip()
  verifyZip()
  openFolder()
  printSummary()
}

function parseArgs(argv) {
  const out = { skipBuild: false, noOpen: false, keepLocal: false, project: '', help: false }
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i]
    if (a === '--skip-build') out.skipBuild = true
    else if (a === '--no-open') out.noOpen = true
    else if (a === '--keep-local') out.keepLocal = true
    else if (a === '--project') out.project = argv[++i] || ''
    else if (a === '--help' || a === '-h') out.help = true
    else throw new Error('未知参数: ' + a + '（用 --help 查看用法）')
  }
  return out
}

function printHelp() {
  console.log(`
patrol-web 生产包构建

用法:
  node build-prod-package.mjs              构建 production 并打 zip（推荐）
  node build-prod-package.mjs --skip-build 使用现有 dist 直接打 zip
  node build-prod-package.mjs --no-open    打包后不自动打开文件夹

可选:
  --keep-local     保留构建日志临时目录
  --project D:\\code\\patrol-web
  --help           显示帮助

说明:
  - 输出到项目 dist 目录，文件名 road-admin-prod_MMDD_HHmm.zip。
  - 每次重新构建会先清空 dist，因此上一次的 zip 会自动删除。
  - zip 根目录直接是 index.html / static / roadInfo.json，不带 road-admin 外层目录。
  - 打包完成后会自动打开 dist 文件夹并选中 zip，方便直接拖拽发送。
`)
}

function expandPath(p) {
  if (!p) return p
  let s = String(p)
  s = s.replace(/%([^%]+)%/g, (_, name) => process.env[name] || '')
  if (s === '~') return os.homedir()
  if (s.startsWith('~/') || s.startsWith('~\\')) return path.join(os.homedir(), s.slice(2))
  return s
}

function log(step, message) {
  console.log('[' + step + '] ' + message)
}

function formatBytes(n) {
  if (n < 1024) return n + ' B'
  if (n < 1024 * 1024) return (n / 1024).toFixed(1) + ' KB'
  return (n / 1024 / 1024).toFixed(2) + ' MB'
}

function sha256File(file) {
  return createHash('sha256').update(readFileSync(file)).digest('hex')
}

function stripAnsi(text) {
  return String(text || '').replace(/\x1B\[[0-?]*[ -/]*[@-~]/g, '')
}

function tailFile(file, lines = 100) {
  if (!existsSync(file)) return ''
  const text = stripAnsi(readFileSync(file, 'utf8'))
  return text.split(/\r?\n/).slice(-lines).join('\n')
}

function walkFiles(dir) {
  const out = []
  const stack = [dir]
  while (stack.length) {
    const cur = stack.pop()
    for (const entry of readdirSync(cur, { withFileTypes: true })) {
      const p = path.join(cur, entry.name)
      if (entry.isDirectory()) stack.push(p)
      else if (entry.isFile()) out.push(p)
    }
  }
  return out
}

function preflight() {
  log('1/5', '本地预检')
  if (!existsSync(path.join(projectRoot, 'package.json'))) {
    throw new Error('找不到 ' + path.join(projectRoot, 'package.json'))
  }
  const pkg = JSON.parse(readFileSync(path.join(projectRoot, 'package.json'), 'utf8'))
  if (pkg.name !== 'eladmin-web') log('1/5', '警告: package.json name=' + pkg.name + '，预期 eladmin-web')

  const branch = spawnSync('git', ['-C', projectRoot, 'branch', '--show-current'], { encoding: 'utf8' })
  const head = spawnSync('git', ['-C', projectRoot, 'rev-parse', '--short', 'HEAD'], { encoding: 'utf8' })
  const dirty = spawnSync('git', ['-C', projectRoot, 'status', '--porcelain'], { encoding: 'utf8' })
  state.git = {
    branch: (branch.stdout || '').trim(),
    head: (head.stdout || '').trim(),
    dirty: Boolean((dirty.stdout || '').trim()),
  }
  log('1/5', 'Git: ' + (state.git.branch || '?') + '@' + (state.git.head || '?') + (state.git.dirty ? '（工作区有未提交修改）' : ''))
  if (args.skipBuild && !existsSync(path.join(distDir, 'index.html'))) {
    throw new Error('没有可用的 dist 产物，请去掉 --skip-build 重新构建')
  }
  log('1/5', '本地预检通过')
}

async function buildProject() {
  log('2/5', '构建 production: ' + cfg.build.command)
  rmSync(distDir, { recursive: true, force: true })
  const env = { ...process.env }
  env.NODE_OPTIONS = [cfg.build.nodeOptions, process.env.NODE_OPTIONS].filter(Boolean).join(' ')

  const started = Date.now()
  const child = process.platform === 'win32'
    ? spawn(process.env.ComSpec || 'cmd.exe', ['/d', '/s', '/c', cfg.build.command], {
        cwd: projectRoot, env, stdio: ['ignore', 'pipe', 'pipe'],
      })
    : spawn('bash', ['-lc', cfg.build.command], {
        cwd: projectRoot, env, stdio: ['ignore', 'pipe', 'pipe'],
      })

  const stream = createWriteStream(buildLog)
  child.stdout.pipe(stream)
  child.stderr.pipe(stream)
  const timer = setInterval(() => {
    log('2/5', '构建中... ' + Math.round((Date.now() - started) / 1000) + 's')
  }, 15000)

  let code
  try {
    code = await new Promise((resolve, reject) => {
      child.on('error', reject)
      child.on('close', resolve)
    })
  } finally {
    clearInterval(timer)
    await new Promise((resolve) => stream.end(resolve))
  }
  state.buildSeconds = Math.round((Date.now() - started) / 1000)

  if (code !== 0) {
    console.error(tailFile(buildLog, 120))
    throw new Error('production 构建失败，退出码 ' + code + '，完整日志: ' + buildLog)
  }
  log('2/5', '构建完成，用时 ' + state.buildSeconds + 's')
}

function validateDist() {
  log('3/5', '校验 production 产物')
  const indexFile = path.join(distDir, 'index.html')
  if (!existsSync(indexFile)) throw new Error('构建产物缺少 index.html')
  if (!existsSync(path.join(distDir, 'static'))) throw new Error('构建产物缺少 static 目录')

  const index = readFileSync(indexFile, 'utf8')
  if (!index.includes('static/')) throw new Error('index.html 未引用 static 资源')

  const refs = [...new Set([...index.matchAll(/static\/[^"'()<>\s]+/g)].map((m) => m[0]))]
  const missing = refs.filter((ref) => {
    if (ref.endsWith('/')) return false
    return !existsSync(path.join(distDir, ref))
  })
  if (missing.length) throw new Error('index.html 引用的文件不存在: ' + missing.slice(0, 5).join(', '))

  const files = walkFiles(distDir).filter((f) => !/\.zip$/i.test(f))
  const size = files.reduce((sum, f) => sum + statSync(f).size, 0)
  if (files.length < 20) throw new Error('产物文件数异常: ' + files.length)

  const jsFiles = files.filter((f) => f.endsWith('.js'))
  let hasExpected = false
  let hasForbidden = false
  for (const f of jsFiles) {
    const text = readFileSync(f, 'utf8')
    if (text.includes(cfg.build.expectedApiBase)) hasExpected = true
    if (text.includes(cfg.build.forbiddenApiBase)) hasForbidden = true
    if (hasExpected && hasForbidden) break
  }
  if (!hasExpected) {
    throw new Error('产物中未找到生产 API 地址 ' + cfg.build.expectedApiBase + '，可能构建模式不对')
  }
  if (hasForbidden) {
    throw new Error('产物中包含测试环境 API 地址 ' + cfg.build.forbiddenApiBase + '，拒绝打包')
  }

  state.files = files.length
  state.size = size
  state.gzFiles = files.filter((f) => f.endsWith('.gz')).length
  log('3/5', '产物校验通过: ' + files.length + ' 个文件, ' + formatBytes(size) + ', 生产 API ' + cfg.build.expectedApiBase)
}

function makeZip() {
  log('4/5', '生成 zip')
  if (!existsSync(outDir)) mkdirSync(outDir, { recursive: true })
  const now = new Date()
  const p = (n) => String(n).padStart(2, '0')
  const stamp = p(now.getMonth() + 1) + p(now.getDate()) + '_' + p(now.getHours()) + p(now.getMinutes())
  let zipPath = path.join(outDir, cfg.package.namePrefix + stamp + '.zip')
  let seq = 2
  while (existsSync(zipPath)) {
    zipPath = path.join(outDir, cfg.package.namePrefix + stamp + '-' + seq + '.zip')
    seq++
  }

  const zipScript = path.join(skillDir, 'scripts', 'zip.ps1')
  if (!existsSync(zipScript)) throw new Error('缺少 zip 脚本: ' + zipScript)

  const powershell = powershellPath()
  const res = spawnSync(powershell, [
    '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass',
    '-File', zipScript,
    '-SourceDir', distDir,
    '-ZipPath', zipPath,
  ], { encoding: 'utf8', timeout: 180000, maxBuffer: 16 * 1024 * 1024 })

  if (res.error) throw new Error('zip 生成失败: ' + res.error.message)
  if (res.status !== 0) {
    throw new Error('zip 生成失败（退出码 ' + res.status + '）\n' + (res.stderr || '').trim() + '\n' + (res.stdout || '').trim())
  }
  if (!existsSync(zipPath)) throw new Error('zip 文件未生成: ' + zipPath)

  state.zipPath = zipPath
  state.zipSize = statSync(zipPath).size
  state.zipSha = sha256File(zipPath)
  const m = String(res.stdout || '').match(/ZIP_ENTRIES=(\d+)/)
  state.zipEntries = m ? Number(m[1]) : 0
  log('4/5', 'zip 已生成: ' + path.basename(zipPath) + ' (' + formatBytes(state.zipSize) + ')')
}

function verifyZip() {
  log('5/5', '校验 zip 结构')
  const tar = spawnSync('tar', ['-tf', state.zipPath], {
    encoding: 'utf8', timeout: 60000, maxBuffer: 32 * 1024 * 1024,
  })
  if (tar.error) throw new Error('读取 zip 失败: ' + tar.error.message)
  if (tar.status !== 0) throw new Error('读取 zip 失败（退出码 ' + tar.status + '）\n' + (tar.stderr || '').trim())

  const entries = String(tar.stdout || '').trim().split(/\r?\n/).filter(Boolean)
  if (!entries.includes('index.html')) throw new Error('zip 根目录缺少 index.html')
  if (!entries.some((e) => e.startsWith('static/'))) throw new Error('zip 根目录缺少 static/')
  if (entries.some((e) => e.startsWith('road-admin/'))) throw new Error('zip 不应包含 road-admin 外层目录')
  if (entries.length !== state.files) {
    log('5/5', '警告: zip 条目数 ' + entries.length + ' 与文件数 ' + state.files + ' 不一致')
  }
  state.zipEntries = entries.length
  log('5/5', 'zip 结构正确: 根目录 index.html + static，' + entries.length + ' 个条目')
}

function openFolder() {
  if (args.noOpen || !cfg.package.openFolder) {
    log('打开', '已跳过自动打开文件夹')
    return
  }
  if (process.platform !== 'win32') {
    log('打开', '非 Windows 环境，跳过自动打开文件夹')
    return
  }
  try {
    const child = spawn('explorer.exe', ['/select,' + state.zipPath], {
      detached: true, stdio: 'ignore',
    })
    child.unref()
    state.opened = true
    log('打开', '已打开文件夹并选中: ' + path.basename(state.zipPath))
  } catch (err) {
    log('打开', '警告: 自动打开文件夹失败: ' + err.message)
  }
}

function printSummary() {
  console.log('')
  console.log('=== 生产包结果 ===')
  console.log('状态:   ' + (state.zipPath ? '成功' : '失败'))
  console.log('文件:   ' + state.zipPath)
  console.log('大小:   ' + formatBytes(state.zipSize))
  console.log('条目:   ' + state.zipEntries)
  console.log('sha256: ' + state.zipSha)
  console.log('构建:   ' + (args.skipBuild ? '跳过' : state.buildSeconds + 's'))
  console.log('Git:    ' + (state.git.branch || '?') + '@' + (state.git.head || '?') + (state.git.dirty ? '（含未提交修改）' : ''))
  console.log('已打开: ' + (state.opened ? '是' : '否'))
  console.log('')
  console.log('REPORT_JSON=' + JSON.stringify({
    ok: Boolean(state.zipPath),
    zip: state.zipPath,
    name: path.basename(state.zipPath),
    size: state.zipSize,
    entries: state.zipEntries,
    files: state.files,
    sha256: state.zipSha,
    buildSeconds: state.buildSeconds,
    git: state.git,
    apiBase: cfg.build.expectedApiBase,
    opened: state.opened,
  }))
}

function powershellPath() {
  const root = process.env.SystemRoot || 'C:\\Windows'
  const p = path.join(root, 'System32', 'WindowsPowerShell', 'v1.0', 'powershell.exe')
  return existsSync(p) ? p : 'powershell.exe'
}
