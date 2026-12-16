$ErrorActionPreference = 'Stop'

$Root    = Split-Path -Parent $PSScriptRoot
$TsvPath = Join-Path $PSScriptRoot 'wordlist.tsv'
if (-not (Test-Path -LiteralPath $TsvPath)) { throw "wordlist.tsv not found: $TsvPath" }

$rows = @()
foreach ($line in (Get-Content -LiteralPath $TsvPath -Encoding UTF8)) {
    if ([string]::IsNullOrWhiteSpace($line)) { continue }
    if ($line.TrimStart().StartsWith('#')) { continue }
    $p = $line -split "`t"
    if ($p.Count -lt 2) { continue }
    if ($p[0].Length -eq 0 -or $p[1].Length -eq 0) { continue }
    $rows += , @($p[0], $p[1])
}

$libDir = Join-Path $Root 'lib'
$files = Get-ChildItem -LiteralPath $libDir -Recurse -Filter *.dart |
    Where-Object { $_.Name -notlike '*.g.dart' }
$texts = @{}
foreach ($f in $files) {
    $texts[$f.FullName] = [IO.File]::ReadAllText($f.FullName, [Text.Encoding]::UTF8)
}

$total = 0
$miss = @()
foreach ($r in $rows) {
    $old = $r[0]
    $new = $r[1]
    $hit = 0
    $variants = @($old)
    if ($old.Contains("'")) { $variants += $old.Replace("'", "\'") }
    foreach ($v in $variants) {
        foreach ($q in @("'", '"')) {
            $pat = $q + $v + $q
            $rep = $q + $new + $q
            foreach ($k in @($texts.Keys)) {
                $n = ([regex]::Matches($texts[$k], [regex]::Escape($pat))).Count
                if ($n -gt 0) {
                    $texts[$k] = $texts[$k].Replace($pat, $rep)
                    $hit += $n
                }
            }
        }
    }
    if ($hit -eq 0) { $miss += $old } else { $total += $hit }
}

$utf8 = New-Object Text.UTF8Encoding($false)
foreach ($k in $texts.Keys) { [IO.File]::WriteAllText($k, $texts[$k], $utf8) }

Write-Host "zh-CN patch: $($rows.Count) entries, $total replacements applied"
if ($miss.Count -gt 0) {
    Write-Host "zh-CN patch: $($miss.Count) entries not found in source"
    foreach ($m in $miss) { Write-Host "  - $m" }
}
if ($total -eq 0) {
    Write-Host "zh-CN patch: nothing was replaced, aborting"
    exit 1
}
exit 0
