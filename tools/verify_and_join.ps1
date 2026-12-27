param(
  [string]$Dir = (Split-Path -Parent $PSScriptRoot),
  [string]$Output = "T733_ColorOS16_P9T2_fix53_AP_super_sparse.tar.md5"
)

$ErrorActionPreference = "Stop"
$expectedHash = "86de254e125faaf27e318b6db4005d87e8677b71947f96c77718d8d97abb6745"
$expectedSize = 4649533520
$parts = @(
  "T733_fix53_AP.tar.md5.partaa",
  "T733_fix53_AP.tar.md5.partab",
  "T733_fix53_AP.tar.md5.partac"
)

$partPaths = @()
$total = 0L
foreach ($name in $parts) {
  $path = Join-Path $Dir $name
  if (-not (Test-Path -LiteralPath $path)) {
    throw "Missing part: $name (expected in $Dir)"
  }
  $length = (Get-Item -LiteralPath $path).Length
  $total += $length
  $partPaths += $path
}

if ($total -ne $expectedSize) {
  throw "Part size mismatch: total=$total expected=$expectedSize"
}

$outPath = Join-Path $Dir $Output
if (Test-Path -LiteralPath $outPath) {
  Remove-Item -LiteralPath $outPath -Force
}

$bufferSize = 8MB
$buffer = New-Object byte[] $bufferSize
$outStream = [System.IO.File]::Open(
  $outPath,
  [System.IO.FileMode]::CreateNew,
  [System.IO.FileAccess]::Write,
  [System.IO.FileShare]::None
)

try {
  foreach ($path in $partPaths) {
    $inStream = [System.IO.File]::OpenRead($path)
    try {
      while (($read = $inStream.Read($buffer, 0, $buffer.Length)) -gt 0) {
        $outStream.Write($buffer, 0, $read)
      }
    } finally {
      $inStream.Dispose()
    }
  }
} finally {
  $outStream.Dispose()
}

$outSize = (Get-Item -LiteralPath $outPath).Length
if ($outSize -ne $expectedSize) {
  throw "Output size mismatch: got=$outSize expected=$expectedSize"
}

$actualHash = (Get-FileHash -LiteralPath $outPath -Algorithm SHA256).Hash.ToLowerInvariant()
if ($actualHash -ne $expectedHash) {
  throw "SHA-256 mismatch: got=$actualHash expected=$expectedHash"
}

Write-Host "OK: joined and verified"
Write-Host "File: $outPath"
Write-Host "Size: $outSize"
Write-Host "SHA-256: $actualHash"