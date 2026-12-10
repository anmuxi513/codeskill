import { spawnSync } from 'node:child_process'

/**
 * 部署前的 git 处理：把当前分支合并进 test 分支并推送。
 *
 * 为什么必须走 git 而不是直接拿工作区打包：测试环境是大家共用的，
 * 线上跑的东西必须能在 test 分支上找到对应提交，否则出问题没法回溯到底发的哪份代码。
 */

const ENV = {
  ...process.env,
  // 远端是 http 地址，万一没存凭据会弹账号密码框把脚本挂死，这里直接让 git 失败
  GIT_TERMINAL_PROMPT: '0',
  // 合并提交别弹编辑器
  GIT_MERGE_AUTOEDIT: 'no',
  GIT_EDITOR: 'true',
}

/** 跑一条 git 命令；allowFail=true 时把失败交回调用方判断 */
export function git(cwd, args, { allowFail = false } = {}) {
  const r = spawnSync('git', args, { cwd, encoding: 'utf8', env: ENV, timeout: 180000 })
  const out = (r.stdout || '').trim()
  const err = (r.stderr || '').trim()
  if (r.error) throw new Error('git ' + args.join(' ') + ' 执行失败: ' + r.error.message)
  if (r.status !== 0 && !allowFail) {
    throw new Error('git ' + args.join(' ') + ' 失败:\n' + (err || out || 'exit ' + r.status))
  }
  return { code: r.status, out, err }
}

export function currentBranch(cwd) {
  return git(cwd, ['rev-parse', '--abbrev-ref', 'HEAD']).out
}

export function dirtyFiles(cwd) {
  const out = git(cwd, ['status', '--porcelain']).out
  return out ? out.split('\n') : []
}

function hasLocalBranch(cwd, branch) {
  return git(cwd, ['rev-parse', '--verify', '--quiet', 'refs/heads/' + branch], { allowFail: true }).code === 0
}

/**
 * 把 sourceBranch 合并进 testBranch 并推送。
 * 返回 { testBranch, sourceBranch, head, merged: boolean }
 */
export function mergeToTest(cwd, { testBranch, remote, sourceBranch, push, log = () => {} }) {
  if (!sourceBranch || sourceBranch === 'HEAD') {
    throw new Error('当前是 detached HEAD，无法确定要合并哪个分支；请先 git checkout 到你的开发分支')
  }

  // 只 fetch 一个分支名不会建立 remote-tracking ref，必须显式写 refspec，
  // 否则后面 origin/test 是"不存在的提交"（本地从没拉过 test 时就会踩到）
  log('拉取 ' + remote + '/' + testBranch)
  const refspec = '+refs/heads/' + testBranch + ':refs/remotes/' + remote + '/' + testBranch
  const fetched = git(cwd, ['fetch', remote, refspec], { allowFail: true })
  if (fetched.code !== 0) {
    throw new Error(
      '拉取 ' + remote + '/' + testBranch + ' 失败（远端没有这个分支？网络或权限问题？）:\n' + (fetched.err || fetched.out)
    )
  }

  const remoteRef = remote + '/' + testBranch
  if (hasLocalBranch(cwd, testBranch)) {
    log('切换到已有的本地 ' + testBranch + ' 分支')
    git(cwd, ['checkout', testBranch])
    // 先尽量快进到远端；本地 test 有额外提交时再做一次普通合并
    const ff = git(cwd, ['merge', '--ff-only', remoteRef], { allowFail: true })
    if (ff.code !== 0) git(cwd, ['merge', '--no-edit', remoteRef])
  } else {
    log('本地还没有 ' + testBranch + ' 分支，从 ' + remoteRef + ' 建一个')
    git(cwd, ['checkout', '-b', testBranch, remoteRef])
  }

  let merged = false
  if (sourceBranch !== testBranch) {
    log('合并 ' + sourceBranch + ' -> ' + testBranch)
    const m = git(cwd, ['merge', '--no-edit', sourceBranch], { allowFail: true })
    if (m.code !== 0) {
      git(cwd, ['merge', '--abort'], { allowFail: true })
      throw new Error(
        '合并 ' + sourceBranch + ' 到 ' + testBranch + ' 有冲突，已中止合并（工作区已还原）。\n' +
          '请手动解决后重试：\n  git checkout ' + testBranch + '\n  git merge ' + sourceBranch + '\n\n' +
          (m.out || '') + '\n' + (m.err || '')
      )
    }
    merged = !/Already up to date/i.test(m.out + m.err)
  }

  const head = git(cwd, ['log', '-1', '--format=%h %s']).out

  if (push) {
    log('推送 ' + testBranch + ' 到 ' + remote)
    git(cwd, ['push', remote, testBranch])
  }

  return { testBranch, sourceBranch, head, merged }
}

/** 部署结束后切回原来的分支，别把用户晾在 test 上 */
export function restoreBranch(cwd, branch) {
  if (!branch) return false
  const cur = currentBranch(cwd)
  if (cur === branch) return false
  git(cwd, ['checkout', branch])
  return true
}

export function commitAll(cwd, message) {
  git(cwd, ['add', '-A'])
  git(cwd, ['commit', '-m', message])
  return git(cwd, ['log', '-1', '--format=%h %s']).out
}
/** 分支比上游多几个提交；没有上游时返回 null */
export function aheadOfUpstream(cwd) {
  const r = git(cwd, ['rev-list', '--count', '@{u}..HEAD'], { allowFail: true })
  if (r.code !== 0) return null
  return Number(r.out.trim() || 0)
}

/**
 * 把当前分支同步到远端。
 * 为什么要这一步：部署/打包时会把你的分支合并进 test/release 并推送，
 * 但你自己的分支本身还停在本地的提交上，IDE 一直显示"同步更改 N 个"，
 * 看起来像是脚本把仓库改乱了。部署完顺手把源分支推掉，工作区才是真的干净。
 */
export function syncBranch(cwd, remote, branch) {
  const ahead = aheadOfUpstream(cwd)
  if (ahead === null) return { pushed: false, count: 0, reason: '当前分支没有上游分支，跳过同步' }
  if (ahead === 0) return { pushed: false, count: 0 }
  git(cwd, ['push', remote, branch])
  return { pushed: true, count: ahead }
}

