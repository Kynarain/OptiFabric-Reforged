# Checks that the same source produces the same jar: builds the project twice (clean in between) and compares the
# SHA-256 of the main artifact.
#
# The build script sets preserveFileTimestamps = false and reproducibleFileOrder = true for every Jar task, which is
# what makes this pass; this script is the check that the settings are still in effect. CI runs it on every push to a
# line branch, so "the release is reproducible" is a verified statement rather than a paragraph in a document.
param(
    [string]$GradleArgs = ''
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

function Invoke-Build {
    Push-Location $root
    try {
        $out = & cmd /c "gradlew.bat clean build $GradleArgs --console=plain 2>&1"
        $code = $LASTEXITCODE
    }
    finally {
        Pop-Location
    }
    if ($code -ne 0) {
        $out | Select-Object -Last 30 | ForEach-Object { Write-Host "    $_" }
        throw "gradlew build failed with exit code $code"
    }
    $jar = Get-ChildItem (Join-Path $root 'build\libs') -Filter '*.jar' -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -notmatch 'sources' } | Select-Object -First 1
    if (-not $jar) { throw "no jar was produced in build/libs" }
    [pscustomobject]@{
        Name = $jar.Name
        Size = $jar.Length
        Sha  = (Get-FileHash $jar.FullName -Algorithm SHA256).Hash.ToLower()
    }
}

$suffix = ''
if (-not [string]::IsNullOrWhiteSpace($GradleArgs)) { $suffix = ' (' + $GradleArgs.Trim() + ')' }
Write-Host ('reproducible jar: building twice' + $suffix)
$first = Invoke-Build
Write-Host "  first : $($first.Name)  $($first.Size) B  $($first.Sha)"
$second = Invoke-Build
Write-Host "  second: $($second.Name)  $($second.Size) B  $($second.Sha)"

if ($first.Name -ne $second.Name) {
    Write-Host "reproducible jar: FAIL - the artifact name changed between two builds of the same tree"
    exit 1
}
if ($first.Sha -ne $second.Sha) {
    Write-Host "reproducible jar: FAIL - two builds of the same tree produced different bytes"
    Write-Host "  one of preserveFileTimestamps / reproducibleFileOrder is no longer set, or a task writes a timestamp"
    exit 1
}
Write-Host "reproducible jar: OK - $($first.Name) is byte-identical across two clean builds"
