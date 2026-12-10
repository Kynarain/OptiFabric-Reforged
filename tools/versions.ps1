# Prints the release targets of this line, in the order release/publish.ps1 lists them.
#
# This exists so nothing copies that list a second time: the CI build matrix (and anything else that needs the
# targets) reads it here, and a release added to release/publish.ps1 is built by CI without another edit. A
# copied list is exactly how the 26.x matrix ended up building 26.2 and 26.1.2 while the default target, 26.3,
# was never built at all.
param(
    [switch]$Json
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$publish = Join-Path $root 'release/publish.ps1'
$text = [IO.File]::ReadAllText($publish, [Text.Encoding]::UTF8)
$match = [regex]::Match($text, '(?m)^\$versions\s*=\s*@\(([^)]*)\)')
if (-not $match.Success) {
    throw "release/publish.ps1 has no `$versions = @(...) line, so the release targets cannot be read from it"
}
$list = @([regex]::Matches($match.Groups[1].Value, '"([^"]+)"') | ForEach-Object { $_.Groups[1].Value })
if ($list.Count -eq 0) {
    throw "the `$versions list in release/publish.ps1 is empty"
}
if ($Json) {
    # -InputObject keeps a one-element list an array; piping would unwrap it and emit a bare string.
    Write-Output (ConvertTo-Json -InputObject $list -Compress)
}
else {
    Write-Output ($list -join ' ')
}
