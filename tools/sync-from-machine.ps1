<#
  sync-from-machine.ps1 — 把本机各地的 Agent 技能同步进 codeskill 仓库。

  用法：
    powershell -ExecutionPolicy Bypass -File .\tools\sync-from-machine.ps1
    powershell -ExecutionPolicy Bypass -File .\tools\sync-from-machine.ps1 -Prune
    powershell -ExecutionPolicy Bypass -File .\tools\sync-from-machine.ps1 -Build

  行为：
    1. 扫描 sources.json 里配置的每个技能目录（全局 / 项目）
    2. 按 data\exclude.json 的 glob 排除敏感技能（部署、数据库等）
    3. 复制到 skills\global 或 skills\project，同名只保留第一次出现的副本
    4. 同步 ~\.agents\.skill-lock.json 到 catalog\global-lock.json（来源追踪）
    5. -Prune 时删除本机已不存在的技能目录
    6. -Build 时顺带 docker compose build 重建镜像

  注意：仓库里的 skills\ 是技能全文副本，含本机路径。推远端前先确认排除名单足够。
#>
[CmdletBinding()]
param(
  [string]$SourcesFile,
  [string]$ExcludeFile,
  [string]$GlobalLock,
  [switch]$Prune,
  [switch]$Build
)

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
if (-not $SourcesFile) { $SourcesFile = Join-Path $root 'tools\sources.json' }
if (-not $ExcludeFile)  { $ExcludeFile  = Join-Path $root 'data\exclude.json' }
if (-not $GlobalLock)   { $GlobalLock   = Join-Path $env:USERPROFILE '.agents\.skill-lock.json' }

function Read-Json([string]$path) {
  if (-not (Test-Path $path)) { return $null }
  return Get-Content -Raw -Encoding UTF8 $path | ConvertFrom-Json
}

$cfg = Read-Json $SourcesFile
if (-not $cfg) { throw "找不到源配置：$SourcesFile" }

$patterns = @((Read-Json $ExcludeFile).exclude | Where-Object { $_ })

function Test-Excluded([string]$name) {
  foreach ($p in $patterns) { if ($name -like $p) { return $true } }
  return $false
}

$stats = @{ added = 0; updated = 0; skipped = 0; excluded = 0; dup = 0; removed = 0 }
$seen = @{}
$present = @{ global = @{}; project = @{} }

foreach ($group in @('global', 'project')) {
  $dest = Join-Path $root "skills\$group"
  New-Item -ItemType Directory -Force -Path $dest | Out-Null
  Get-ChildItem -Directory $dest -ErrorAction SilentlyContinue | ForEach-Object { $present[$group][$_.Name] = $true }

  $sources = @($cfg.$group | Where-Object { $_ })
  foreach ($src in $sources) {
    if ($src -like '~*') { $src = $src -replace '^~', $env:USERPROFILE }
    if (-not (Test-Path $src)) { Write-Host ("  跳过（不存在）: {0}" -f $src); continue }
    foreach ($dir in Get-ChildItem -Directory $src) {
      if (-not (Test-Path (Join-Path $dir.FullName 'SKILL.md'))) { continue }
      $name = $dir.Name
      if (Test-Excluded $name) { $stats.excluded++; continue }
      if ($seen.ContainsKey($name)) { $stats.dup++; continue }
      $seen[$name] = $true
      $target = Join-Path $dest $name
      if (Test-Path $target) {
        # 已存在：用内容哈希判断是否需要更新
        $oldHash = (Get-ChildItem -Recurse -File $target | Get-FileHash | Sort-Object Path | ForEach-Object { $_.Hash }) -join ''
        $newHash = (Get-ChildItem -Recurse -File $dir.FullName | Get-FileHash | Sort-Object Path | ForEach-Object { $_.Hash }) -join ''
        if ($oldHash -eq $newHash) { $stats.skipped++; continue }
        Remove-Item -Recurse -Force $target
        $stats.updated++
      } else {
        $stats.added++
      }
      Copy-Item -Recurse -Force $dir.FullName $target
    }
  }
}

if ($Prune) {
  foreach ($group in @('global', 'project')) {
    $dest = Join-Path $root "skills\$group"
    foreach ($dir in Get-ChildItem -Directory $dest -ErrorAction SilentlyContinue) {
      if (-not $seen.ContainsKey($dir.Name)) {
        Remove-Item -Recurse -Force $dir.FullName
        $stats.removed++
        Write-Host ("  移除已不存在: {0}/{1}" -f $group, $dir.Name)
      }
    }
  }
}

if (Test-Path $GlobalLock) {
  Copy-Item $GlobalLock (Join-Path $root 'catalog\global-lock.json') -Force
  Write-Host '  来源锁文件已同步 -> catalog\global-lock.json'
}

Write-Host ("同步完成：新增 {0}，更新 {1}，未变 {2}，排除 {3}，同名跳过 {4}，移除 {5}" -f `
  $stats.added, $stats.updated, $stats.skipped, $stats.excluded, $stats.dup, $stats.removed)

if ($Build) {
  Push-Location $root
  try { docker compose build } finally { Pop-Location }
}

Write-Host '下一步：docker compose up -d --build  →  http://127.0.0.1:8137'
