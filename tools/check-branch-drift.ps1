# Checks that the two maintained lines have not drifted where they are supposed to share code.
#
# `26.x` and `1.21.x` are separate source trees on purpose - different mappings, different Fabric API, different
# OptiFine builds - but most of the patch pipeline is the same code, and a fix that only lands on one line is the
# kind of drift this repository has to notice. Files that are *expected* to differ are listed, with the reason, in
# tools/branch-drift-allow.txt; everything else under src/ and tools/ must be byte-identical.
#
# Exits non-zero on: a shared file that differs and is not allowed to, or an allow-listed file that no longer
# differs (a stale entry hides the next real drift).
param(
    [string]$LineA = "",
    [string]$LineB = ""
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$allowPath = Join-Path $PSScriptRoot 'branch-drift-allow.txt'

if (-not $LineA -or -not $LineB) {
    $current = (& git -C $root rev-parse --abbrev-ref HEAD 2>$null).Trim()
    if ($current -eq '26.x') { $LineA = '26.x'; $LineB = '1.21.x' }
    elseif ($current -eq '1.21.x') { $LineA = '1.21.x'; $LineB = '26.x' }
    else {
        Write-Host "branch drift: not on a line branch ($current); nothing to compare"
        exit 0
    }
}

$allow = @{}
foreach ($entry in (Get-Content -LiteralPath $allowPath -ErrorAction SilentlyContinue)) {
    $trimmed = $entry.Trim()
    if ($trimmed -eq '' -or $trimmed.StartsWith('#')) { continue }
    # "path    reason" - the reason is free text, only the first token is the path
    $path = ($trimmed -split '\s+')[0]
    if ($path) { $allow[$path] = $true }
}

# Both trees have to be present locally. CI checks out one branch shallowly, so fetch the other one by name.
foreach ($branch in @($LineA, $LineB)) {
    & git -C $root rev-parse --verify --quiet "origin/$branch" 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) {
        & git -C $root fetch --quiet --depth 1 origin "refs/heads/${branch}:refs/remotes/origin/${branch}" 2>$null
        if ($LASTEXITCODE -ne 0) { throw "cannot fetch origin/$branch for the comparison" }
    }
}

$prefixes = @('src/main/java', 'src/test/java', 'tools')
$problems = 0
$matching = 0
$allowedDiff = @()
$shared = 0
foreach ($prefix in $prefixes) {
    $a = @(& git -C $root ls-tree -r --name-only "origin/$LineA" -- $prefix 2>$null)
    $b = @(& git -C $root ls-tree -r --name-only "origin/$LineB" -- $prefix 2>$null)
    foreach ($file in $a) {
        if ($b -notcontains $file) { continue }   # line-specific file: expected, not drift
        $shared++
        $ha = (& git -C $root rev-parse "origin/${LineA}:$file" 2>$null).Trim()
        $hb = (& git -C $root rev-parse "origin/${LineB}:$file" 2>$null).Trim()
        $same = ($ha -eq $hb)
        $isAllowed = $allow.ContainsKey($file)
        if ($same -and $isAllowed) {
            Write-Host "  STALE    $file : listed as allowed to differ, but the two lines are identical now"
            $problems++
        }
        elseif (-not $same -and -not $isAllowed) {
            Write-Host "  DRIFT    $file : differs between $LineA and $LineB and is not in branch-drift-allow.txt"
            $problems++
        }
        elseif ($same) {
            $matching++
        }
        else {
            $allowedDiff += $file
        }
    }
}

Write-Host "branch drift: $LineA vs $LineB"
Write-Host "  shared files                    : $shared"
Write-Host "  identical                       : $matching"
Write-Host "  different on purpose            : $(@($allowedDiff).Count)"
$allowedDiff | ForEach-Object { Write-Host "    $_" }

if ($problems -gt 0) {
    Write-Host ""
    Write-Host "branch drift: $problems problem(s)"
    Write-Host "  Either port the change to the other line, or add the file to tools/branch-drift-allow.txt with the"
    Write-Host "  reason it is expected to differ (and remove entries that no longer differ)."
    exit 1
}
Write-Host "branch drift: OK"
