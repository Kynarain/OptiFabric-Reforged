# NOTE: keep this file UTF-8 WITH BOM. Windows PowerShell reads .ps1 as ANSI when there is no BOM, and the
# Chinese text below then mis-parses (a trailing quote gets eaten and the whole file fails to load).
<#
    把 dist/ 里那个 jar 发到三个平台。逐版一个发布条目,版本号就是 <版本>+mc<MC版本>(当前是 2.2.3+mc26.2)。

    用法:
      # 先看要执行什么(不联网、不改远端)
      .\release\publish.ps1 -DryRun
      # 只发某一个版本
      .\release\publish.ps1 -Version 26.2
      # 真发(需要下面的凭据)
      .\release\publish.ps1

    凭据(用环境变量,不要写进文件):
      GitHub      : gh auth login 之后即可(或设 GITHUB_TOKEN)
      Modrinth    : $env:MODRINTH_TOKEN   (modrinth.com/settings/account 里创建 PAT,需 create versions 权限)
                    $env:MODRINTH_PROJECT_ID
      CurseForge  : $env:CURSEFORGE_TOKEN (curseforge.com/account/api-tokens)
                    $env:CURSEFORGE_PROJECT_ID

    说明:Modrinth 与 CurseForge 的提交都用 curl.exe 发 multipart(Windows 自带 PowerShell 5.1 没有 -Form 参数),
    元数据 JSON 会先写到 release\tmp\ 里,方便你看清楚究竟提交了什么。
#>
[CmdletBinding()]
param(
	[string]$Version = "all",
	[switch]$DryRun
)

$ErrorActionPreference = "Stop"
# A red documentation gate means the documents do not describe what is about to be shipped; refuse to publish then.
$docsGate = Join-Path $PSScriptRoot 'tools\check-docs.ps1'
if (-not (Test-Path -LiteralPath $docsGate)) { $docsGate = Join-Path (Split-Path -Parent $PSScriptRoot) 'tools\check-docs.ps1' }
if (Test-Path -LiteralPath $docsGate) {
	& powershell -NoProfile -ExecutionPolicy Bypass -File $docsGate
	if ($LASTEXITCODE -ne 0) { Write-Host "  发布前检查未通过:tools\check-docs.ps1 报了问题,先修好再发布。"; exit 1 }
}
$root = Split-Path -Parent $PSScriptRoot
# 本仓库只有 26.x 一条发布线(见 release\MANUAL_RELEASE.md)。
# 版本基数:$defaultModVersion 是这一线**当前在发**的那个产物的版本号 —— 26.2 那一份。
$versions = @("26.1.2", "26.2", "26.3")
$defaultModVersion = "2.2.13"
# 逐 MC 版本的例外值:某个版本单独升过版就写在这里。26.1.2 曾在 2.0.0 上发布,2.2.6 起它与 26.2 一起升版
# (两个 jar 的内容同源),所以这张表是空的 —— 与 1.21.x 线一样:值等于基数的条目是多余的,还会在整线升版时
# 被落在后面。万一以后只给某一个 MC 版本升版,-Mc 会把值写回这里,另一条仍用上面的基数;整条线一起升版用
# -Kind / -Set(见 docs\VERSIONING.md 第五节)。
$modVersions = @{ "26.1.2" = "2.2.13"; "26.2" = "2.2.13" }
# 产物名与显示名也是这一线自己的:mod id 是 optifabric_reforged(见根目录 build.gradle),
# 所以 jar 名与显示名与另一条线(1.21.x,在自己的分支上)不同。下面几张逐版本覆盖表现在都是空的 ——
# 只有某个 MC 版本要用别的产物名 / 显示名 / tag 分支时才往里加一条。
$defaultArtifact = "OptiFabric-Reforged"
$modArtifacts = @{}
# The display name follows the artifact: this line renamed itself, see the root build.gradle.
$defaultModName = "OptiFabric Reforged"
$modNames = @{}
# 本仓库的开发与发布分支:26.x 的修复开发与 tag 都在 26.x 分支上(见 docs\PUBLISHING.md)。
$defaultTagTarget = "26.x"
$modTagTargets = @{}
# 逐 MC 版本的 tag 后缀。**同一版本号出两个 jar 时必须有这张表**:裸标签只能被一个条目占用,26.1.2 那一份
# 要用 `v<版本>+mc<MC版本>`(与已发的 `v2.2.0+mc26.1.2` / `v2.2.1+mc26.1.2` / `v2.2.2+mc26.1.2` 一致),
# 否则两个条目抢同一个 tag,第二个 `gh release create` 会因为 tag 已存在而失败(2.2.4 之前这条一直是手工
# 绕过的,见 release\MANUAL_RELEASE.md 文首)。26.2 那一份继续用裸标签(仓库的 Latest 徽章归它)。
$defaultTagSuffix = ""
$modTagSuffixes = @{ "26.1.2" = "+mc26.1.2"; "26.2" = "+mc26.2" }

if ($Version -ne "all") {
	if ($versions -notcontains $Version) { throw "未知版本: $Version(可选:" + ($versions -join ", ") + ")" }
	$versions = @($Version)
}

$tmp = Join-Path $root "release\tmp"
New-Item -ItemType Directory -Force $tmp | Out-Null

# 构建自身有缺陷、默认不推荐发布的 MC 版本;26.x 这一线没有这样的版本,所以是空表(要临时跳过某版就加进来)
$unsupported = @()

function Update-NotesDigest([string]$notesPath, [string]$jarName, [long]$bytes, [string]$sha) {
	# Keeps the size/SHA row in release/notes/mc<mc>.md in step with the jar that is about to be uploaded: the
	# row is what DOWNLOAD_INTEGRITY.md and the release page tell users to check, so it cannot be maintained by hand.
	$text = [IO.File]::ReadAllText($notesPath, [Text.Encoding]::UTF8)
	$pattern = '(?m)^\| `' + [regex]::Escape($jarName) + '` \|[^\r\n]*'
	$row = '| `' + $jarName + '` | `' + $bytes + '` | `' + $sha + '` |'
	if ($text -notmatch $pattern) {
		Write-Warning "release notes have no row for $jarName; add one like: $row"
		return
	}
	# MatchEvaluator, not a replacement string: a replacement string would read the `$` in `$sha` as a group reference.
	$text = [regex]::Replace($text, $pattern, { param($m) $row })
	[IO.File]::WriteAllText($notesPath, $text, (New-Object Text.UTF8Encoding($false)))
}

foreach ($mc in $versions) {
	$modVersion = if ($modVersions.ContainsKey($mc)) { $modVersions[$mc] } else { $defaultModVersion }

	$artifact = if ($modArtifacts.ContainsKey($mc)) { $modArtifacts[$mc] } else { $defaultArtifact }
	$modName = if ($modNames.ContainsKey($mc)) { $modNames[$mc] } else { $defaultModName }
$jar = Join-Path $root "dist\$artifact-$modVersion+mc$mc.jar"
	$notes = Join-Path $root "release\notes\mc$mc.md"
	# Tag shape follows the releases this repo already has (v1.2.0, v2.0.0): the version number alone, and the MC
	# version stays in the artifact name and in the release title. The *only* exception is a second jar on the same
	# version: it takes the suffix from $modTagSuffixes above, because two entries cannot share one tag.
	$tagSuffix = if ($modTagSuffixes.ContainsKey($mc)) { $modTagSuffixes[$mc] } else { $defaultTagSuffix }
	$tag = "v$modVersion$tagSuffix"
	$title = "$modName $modVersion+mc$mc"
	# Which branch the tag is made on. gh would otherwise tag the default branch (main), which is not where this
	# release line lives - the first 26.x release was tagged through the web UI and ended up pointing at main.
	# This line is released from 26.x (see the branch section of docs\PUBLISHING.md); mc1.21.x is the old
	# single-project layout and is kept as history only.
	$tagTarget = if ($modTagTargets.ContainsKey($mc)) { $modTagTargets[$mc] } else { $defaultTagTarget }

	# Preflight: refuse to publish an artifact whose notes, version string or tag do not line up. A release that
	# goes out with a stale notes row or from the wrong commit cannot be corrected without deleting the tag.
	$artifactVersion = "$modVersion+mc$mc"
	$expectedJarName = "$artifact-$artifactVersion.jar"

	if (-not (Test-Path $notes)) { throw "missing release notes: $notes (expected release/notes/mc<mc>.md)" }
	if (-not (Test-Path $jar)) {
		if ($DryRun) { Write-Warning "would publish $mc, but the jar is not built: $jar"; continue }
		throw "missing artifact: $jar (build it first: .\gradlew build)"
	}
	if ((Split-Path $jar -Leaf) -ne $expectedJarName) { throw "artifact name $((Split-Path $jar -Leaf)) does not match $expectedJarName" }

	# The version inside the jar is what the mod list shows; it has to be the version this release claims.
	Add-Type -AssemblyName System.IO.Compression.FileSystem | Out-Null
	$zip = [IO.Compression.ZipFile]::OpenRead($jar)
	try {
		$entry = $zip.GetEntry('fabric.mod.json')
		if (-not $entry) { throw "fabric.mod.json is not in $jar" }
		$reader = New-Object IO.StreamReader($entry.Open())
		try { $modJson = ($reader.ReadToEnd() | ConvertFrom-Json) } finally { $reader.Dispose() }
	}
	finally { $zip.Dispose() }
	if ($modJson.version -ne $artifactVersion) { throw "the jar says version $($modJson.version) but this release is $artifactVersion" }

	# An existing tag has to point at the commit being released, otherwise the release attaches to the wrong tree.
	$existing = (& git -C $root rev-parse --verify --quiet "refs/tags/$tag" 2>$null)
	if ($existing) {
		$head = (& git -C $root rev-parse HEAD 2>$null).Trim()
		if ($existing.Trim() -ne $head) {
			$msg = "tag $tag already exists at $($existing.Trim()), HEAD is $head"
			if ($DryRun) { Write-Warning "$msg (fine for a dry run; a real publish would refuse this)" }
			else { throw "$msg; move or delete it first" }
		}
	}

	$size = (Get-Item $jar).Length
	$sha = (Get-FileHash $jar -Algorithm SHA256).Hash.ToLower()
	if ($DryRun) { Write-Host "  [notes]      would record $size B / $sha for $expectedJarName" }
	else { Update-NotesDigest $notes $expectedJarName $size $sha; Write-Host "  [notes]      recorded $size B / $sha" }

	if ($unsupported -contains $mc) { Write-Warning "$mc 属于不推荐的版本(OptiFine 构建自身缺陷),仍会按你指定的版本号发布" }

	Write-Host "=== $title ==="

	#GitHub

# -DryRun prints the command it would run, and that command carries an API token. Console logs get pasted into
# issues, so what is printed has the secret taken out. Only a non-empty value is replaced: String.Replace with
# an empty pattern would put the replacement between every character.
function Protect-Secrets([string]$command) {
	
foreach ($secret in @($env:MODRINTH_TOKEN, $env:CURSEFORGE_TOKEN)) {
	
	
if ($secret) { $command = $command.Replace($secret, '<token>') }
	
}

	
return $command
}
	$gh = "gh release create `"$tag`" `"$jar`" --title `"$title`" --notes-file `"$notes`" --target `"$tagTarget`""
	if ($DryRun) { Write-Host "  [github]     $gh" }
	else {
		git -C $root push origin $tagTarget
		Invoke-Expression $gh
		$verifyDir = Join-Path $tmp ("verify-" + $tag)
		if (Test-Path $verifyDir) { Remove-Item $verifyDir -Recurse -Force }
		New-Item -ItemType Directory $verifyDir -Force | Out-Null
		& gh release download $tag --pattern $expectedJarName --dir $verifyDir
		$downloaded = Join-Path $verifyDir $expectedJarName
		if (-not (Test-Path $downloaded)) { throw "the uploaded asset $expectedJarName could not be downloaded back" }
		$gotSize = (Get-Item $downloaded).Length
		$gotSha = (Get-FileHash $downloaded -Algorithm SHA256).Hash.ToLower()
		if ($gotSize -ne $size -or $gotSha -ne $sha) {
			throw "the uploaded asset does not match: downloaded $gotSize B / $gotSha, expected $size B / $sha"
		}
		Write-Host "  [github]     verified upload: $gotSize B / $gotSha"
		Remove-Item $verifyDir -Recurse -Force

	}

	#Modrinth
	$mrMeta = Join-Path $tmp "modrinth-$mc.json"
	$payload = [ordered]@{
		name           = $title
		version_number = "$modVersion+mc$mc"
		changelog      = [System.IO.File]::ReadAllText($notes, [System.Text.Encoding]::UTF8)
		dependencies   = @()
		game_versions  = @($mc)
		version_type   = "release"
		loaders        = @("fabric")
		client_side    = "required"       # OptiFabric 是客户端模组:OptiFine 本身只在客户端
		server_side    = "unsupported"
		featured       = $false
		project_id     = $env:MODRINTH_PROJECT_ID
		file_parts     = @("file")
		primary_file   = "file"
	}
	[System.IO.File]::WriteAllText($mrMeta, ($payload | ConvertTo-Json -Depth 5), (New-Object System.Text.UTF8Encoding($false)))
	$mrArgs = @('-sS', '-X', 'POST', 'https://api.modrinth.com/v2/version', 		'-H', "Authorization: $env:MODRINTH_TOKEN", 		'-F', "data=@$mrMeta;type=application/json", 		'-F', "file=@$jar")
	if ($DryRun) { Write-Host "  [modrinth]   metadata -> $mrMeta"; Write-Host "               " + (Protect-Secrets ($mrArgs -join ' ')) }
	else {
		if (-not $env:MODRINTH_TOKEN -or -not $env:MODRINTH_PROJECT_ID) { Write-Warning "  缺 MODRINTH_TOKEN / MODRINTH_PROJECT_ID,跳过 Modrinth" }
		else { & curl.exe @mrArgs }
	}

	#CurseForge
	$cfMeta = Join-Path $tmp "curseforge-$mc.json"
	$meta = [ordered]@{
		changelog     = [System.IO.File]::ReadAllText($notes, [System.Text.Encoding]::UTF8)
		changelogType = "markdown"
		displayName   = $title
		releaseType   = "release"
		gameVersions  = @($mc, "Fabric")
	}
	[System.IO.File]::WriteAllText($cfMeta, ($meta | ConvertTo-Json -Depth 5), (New-Object System.Text.UTF8Encoding($false)))
	$cfArgs = @('-sS', '-X', 'POST', 		"https://minecraft.curseforge.com/api/projects/$env:CURSEFORGE_PROJECT_ID/upload", 		'-H', "X-Api-Token: $env:CURSEFORGE_TOKEN", 		'-F', "metadata=@$cfMeta;type=application/json", 		'-F', "file=@$jar")
	if ($DryRun) { Write-Host "  [curseforge] metadata -> $cfMeta"; Write-Host "               " + (Protect-Secrets ($cfArgs -join ' ')) }
	else {
		if (-not $env:CURSEFORGE_TOKEN -or -not $env:CURSEFORGE_PROJECT_ID) { Write-Warning "  缺 CURSEFORGE_TOKEN / CURSEFORGE_PROJECT_ID,跳过 CurseForge" }
		else { & curl.exe @cfArgs }
	}
}

Write-Host ""
Write-Host "完成。逐版备注在 release\notes\,元数据留档在 release\tmp\。"
if ($DryRun) { Write-Host "这是 -DryRun:刚才什么都没发。" }

