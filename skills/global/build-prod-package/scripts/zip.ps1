param(
  [Parameter(Mandatory = $true)][string]$SourceDir,
  [Parameter(Mandatory = $true)][string]$ZipPath
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

if (Test-Path -LiteralPath $ZipPath) {
  Remove-Item -LiteralPath $ZipPath -Force
}

$source = (Resolve-Path -LiteralPath $SourceDir).Path
$source = $source.TrimEnd([System.IO.Path]::DirectorySeparatorChar)

# Take the file list before creating the zip. The zip lives inside dist,
# so it must not include itself or any older production zip.
$files = @(
  Get-ChildItem -LiteralPath $source -Recurse -File |
    Where-Object { $_.Extension -ine '.zip' } |
    Sort-Object FullName
)

$zip = [System.IO.Compression.ZipFile]::Open($ZipPath, [System.IO.Compression.ZipArchiveMode]::Create)
$count = 0

try {
  foreach ($file in $files) {
    $relative = $file.FullName.Substring($source.Length + 1).Replace('\', '/')
    [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
      $zip,
      $file.FullName,
      $relative,
      [System.IO.Compression.CompressionLevel]::Optimal
    ) | Out-Null
    $count++
  }
}
finally {
  $zip.Dispose()
}

Write-Output "ZIP_OK=$ZipPath"
Write-Output "ZIP_ENTRIES=$count"
