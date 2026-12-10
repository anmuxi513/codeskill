<#
.SYNOPSIS
    A端(xiangsu-vr-admin) 生产包构建：build:prod -> 打成 aadmin-prod_MMdd_HHmm.zip -> 弹出文件夹。
.EXAMPLE
    build-prod.cmd
.EXAMPLE
    build-prod.cmd -SkipBuild
#>
[CmdletBinding()]
param(
    [string]$RepoRoot = '',
    [string]$OutDir = '',
    [string]$Prefix = '',
    [switch]$SkipBuild,
    [switch]$NoOpenExplorer
)

$ErrorActionPreference = 'Stop'

function Say($msg, $color = 'Gray') { Write-Host $msg -ForegroundColor $color }
function Step($msg) { Write-Host ''; Write-Host ('==> ' + $msg) -ForegroundColor Cyan }
function Ok($msg) { Write-Host ('[OK]   ' + $msg) -ForegroundColor Green }
function Warn($msg) { Write-Host ('[WARN] ' + $msg) -ForegroundColor Yellow }
function Fail($msg) { Write-Host ('[FAIL] ' + $msg) -ForegroundColor Red }

function Invoke-Native {
    param([string]$FilePath, [string[]]$ArgumentList)
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $lines = & $FilePath @ArgumentList 2>&1 | ForEach-Object { $_.ToString() }
        $code = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prev
    }
    return [pscustomobject]@{ ExitCode = $code; Lines = @($lines) }
}

# ---------- 配置 ----------
$SkillDir = Split-Path -Parent $PSScriptRoot
$CfgPath = Join-Path $SkillDir 'config/package.json'
if (-not (Test-Path $CfgPath)) { throw ('配置文件缺失: ' + $CfgPath) }
$cfg = Get-Content $CfgPath -Raw -Encoding UTF8 | ConvertFrom-Json

$BuildScript = $cfg.repo.buildScript
$DistDirName = $cfg.repo.distDir
if (-not $RepoRoot) { $RepoRoot = $cfg.repo.root }
if (-not $OutDir) { $OutDir = $cfg.package.outDir }
if (-not $Prefix) { $Prefix = $cfg.package.prefix }
$DateFmt = $cfg.package.dateFormat

function Test-Repo([string]$dir) {
    $pkg = Join-Path $dir 'package.json'
    if (-not (Test-Path $pkg)) { return $false }
    if (-not (Test-Path (Join-Path $dir 'vue.config.js'))) { return $false }
    $txt = Get-Content $pkg -Raw -Encoding UTF8
    return ($txt -match [regex]::Escape($BuildScript))
}

function Resolve-Repo([string]$hint) {
    $candidates = @()
    if ($hint) { $candidates += $hint }
    $candidates += (Get-Location).Path
    if ($cfg.repo.root) { $candidates += $cfg.repo.root }
    foreach ($c in $candidates) {
        $d = $c
        for ($i = 0; $i -lt 8 -and $d; $i++) {
            if (Test-Repo $d) { return (Resolve-Path $d).Path }
            $parent = Split-Path -Parent $d
            if (-not $parent -or $parent -eq $d) { break }
            $d = $parent
        }
    }
    return $null
}

$repo = Resolve-Repo $RepoRoot
if (-not $repo) {
    Fail '未能定位项目根目录（需要 package.json + vue.config.js + build:prod）'
    Fail '请用 -RepoRoot 指定，例如：-RepoRoot D:\code\xiangsu-vr-admin'
    exit 1
}

Say ''
Say ('项目   : ' + $repo)
Say ('构建   : npm.cmd run ' + $BuildScript)

# ---------- 构建 ----------
$dist = Join-Path $repo $DistDirName

if ($SkipBuild) {
    Step '跳过构建（-SkipBuild）'
    if (-not (Test-Path (Join-Path $dist 'index.html'))) { throw '没有可用的 dist，请先不带 -SkipBuild 运行一次' }
} else {
    Step ('构建生产包: npm.cmd run ' + $BuildScript)
    $npm = Get-Command npm.cmd -ErrorAction SilentlyContinue
    if (-not $npm) { $npm = Get-Command npm -ErrorAction SilentlyContinue }
    if (-not $npm) { throw '找不到 npm，请确认 Node.js 已安装' }
    Push-Location $repo
    try {
        $buildOut = Invoke-Native -FilePath $npm.Source -ArgumentList @('run', $BuildScript)
    } finally { Pop-Location }
    if ($buildOut.ExitCode -ne 0) {
        ($buildOut.Lines | Select-Object -Last 25) | ForEach-Object { Say ('  ' + $_) }
        throw ('构建失败，退出码 ' + $buildOut.ExitCode)
    }
    $warn = @($buildOut.Lines | Where-Object { $_ -match 'warning' }).Count
    Ok ('构建完成（warning 行数: ' + $warn + '）')
}

if (-not (Test-Path (Join-Path $dist 'index.html'))) { throw ('构建产物缺失: ' + $dist + '\index.html') }
if (-not (Test-Path (Join-Path $dist 'static'))) { throw ('构建产物缺少 static 目录: ' + $dist) }

# 默认输出到项目自己的 dist，下次构建时随 dist 一起被清掉
if (-not $OutDir) { $OutDir = $dist }
if (-not [IO.Path]::IsPathRooted($OutDir)) { $OutDir = Join-Path $repo $OutDir }
if (-not (Test-Path $OutDir)) { New-Item -ItemType Directory -Force -Path $OutDir | Out-Null }
$oldPkgs = @(Get-ChildItem -Path $OutDir -Filter ($Prefix + '_*.zip') -File -ErrorAction SilentlyContinue)
if ($oldPkgs.Count -gt 0) {
    $oldPkgs | ForEach-Object { Remove-Item $_.FullName -Force }
    Say ('  已删除上次的生产包: ' + (($oldPkgs | ForEach-Object { $_.Name }) -join ', '))
}
Ok ('输出目录: ' + $OutDir)

$files = @(Get-ChildItem -Path $dist -Recurse -File)
$sizeMB = [math]::Round((($files | Measure-Object -Property Length -Sum).Sum / 1MB), 2)
Ok ('dist: ' + $files.Count + ' 个文件, ' + $sizeMB + ' MB')

# ---------- 打包 ----------
Step '压缩为 zip'
if (-not (Test-Path $OutDir)) { New-Item -ItemType Directory -Force -Path $OutDir | Out-Null }
$stamp = Get-Date -Format $DateFmt
$zipName = $Prefix + '_' + $stamp + '.zip'
$zipPath = Join-Path $OutDir $zipName
if (Test-Path $zipPath) { Remove-Item $zipPath -Force }

Add-Type -AssemblyName System.IO.Compression.FileSystem
$tmpZip = Join-Path $env:TEMP ('prodzip-' + $stamp + '.zip')
if (Test-Path $tmpZip) { Remove-Item $tmpZip -Force }
$zipArchive = [IO.Compression.ZipFile]::Open($tmpZip, 'Create')
try {
    $basePath = (Resolve-Path $dist).Path.TrimEnd('\') + '\'
    foreach ($f in $files) {
        $rel = $f.FullName.Substring($basePath.Length).Replace('\', '/')
        $entry = $zipArchive.CreateEntry($rel, [IO.Compression.CompressionLevel]::Optimal)
        $entryStream = $entry.Open()
        try {
            $src = [IO.File]::OpenRead($f.FullName)
            try { $src.CopyTo($entryStream) } finally { $src.Dispose() }
        } finally { $entryStream.Dispose() }
    }
} finally { $zipArchive.Dispose() }
Move-Item -Path $tmpZip -Destination $zipPath -Force

# ---------- 校验 ----------
Step '校验 zip'
$z = [IO.Compression.ZipFile]::OpenRead($zipPath)
try {
    $entryCount = $z.Entries.Count
    $names = @($z.Entries | ForEach-Object { $_.FullName })
} finally { $z.Dispose() }

if (-not ($names -contains 'index.html')) { throw 'zip 根目录缺少 index.html' }
if (-not ($names | Where-Object { $_ -like 'static/*' })) { throw 'zip 根目录缺少 static/' }
if ($entryCount -ne $files.Count) { Warn ('条目数不一致: dist ' + $files.Count + ' / zip ' + $entryCount) }

$zipItem = Get-Item $zipPath
$sha = (Get-FileHash $zipPath -Algorithm SHA256).Hash.ToLower()

# ---------- 弹窗 ----------
$opened = $false
if (-not $NoOpenExplorer) {
    try {
        Start-Process -FilePath 'explorer.exe' -ArgumentList ('/select,' + $zipPath) | Out-Null
        $opened = $true
    } catch {
        try { Start-Process -FilePath 'explorer.exe' -ArgumentList $OutDir; $opened = $true } catch { }
    }
}

Say ''
Write-Host '==================== 生产包完成 ====================' -ForegroundColor Green
Say ('  文件   : ' + $zipPath)
Say ('  大小   : ' + [math]::Round($zipItem.Length / 1MB, 2) + ' MB (' + $files.Count + ' 个文件)')
Say ('  sha256 : ' + $sha)
Say ('  已弹窗 : ' + $(if ($opened) { '是（资源管理器已定位到该压缩包）' } else { '否' }))
Write-Host '=====================================================' -ForegroundColor Green
