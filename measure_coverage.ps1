$path = Join-Path $PSScriptRoot 'coverage\lcov.info'
if (-not (Test-Path $path)) {
    throw 'Missing coverage/lcov.info. Run flutter test --coverage first.'
}
$lines = 0L
$covered = 0L
foreach ($line in Get-Content $path) {
    if ($line -match '^LF:(\d+)$') { $lines += [long]$Matches[1] }
    if ($line -match '^LH:(\d+)$') { $covered += [long]$Matches[1] }
}
if ($lines -eq 0) { throw 'No executable lines reported in LCOV.' }
$percentage = 100.0 * $covered / $lines
Write-Host ('Covered lines: {0} / {1}' -f $covered, $lines)
Write-Host ('Line coverage: {0:F2}%' -f $percentage)
