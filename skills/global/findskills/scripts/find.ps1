$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$cli = 'D:\code\web-ui\tools\findskills\src\index.js'
if (-not (Test-Path $cli)) {
  Write-Output "findskills CLI not found: $cli"
  Write-Output "clone it first: git clone https://github.com/hgta23/findskills D:\code\web-ui\tools\findskills"
  exit 1
}
$node = 'C:\nvm4w\nodejs\node.exe'
if (-not (Test-Path $node)) { $node = 'node' }
& $node $cli @args
