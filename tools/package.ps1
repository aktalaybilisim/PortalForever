# Builds the CurseForge upload, .release\PortalForever-<version>.zip, with the PortalForever folder at its root (the
# layout WoW wants in Interface\AddOns). One zip for all three games: WoW Forever and Classic Era read
# PortalForever.toc, retail reads PortalForever_Standard.toc (the Retail folder). CurseForge's "Install with
# CurseForge app" button always hands out one file, the one with the highest game version, so a retail zip of its own
# left WoW Forever and Classic Era players with the retail build.
# Run from anywhere: powershell -File tools\package.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$addon = Join-Path $root 'PortalForever'
$out = Join-Path $root '.release'
New-Item -ItemType Directory -Force $out | Out-Null
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

function Get-TocVersion($name) {
	$toc = Get-Content -Encoding UTF8 (Join-Path $addon $name)
	$version = ($toc | Where-Object { $_ -match '^## Version:\s*(\S+)' } | ForEach-Object { $Matches[1] }) | Select-Object -First 1
	if (-not $version) { throw "No ## Version in $name" }
	return $version
}

$version = Get-TocVersion 'PortalForever.toc'
$retail = Get-TocVersion 'PortalForever_Standard.toc'
if ($version -ne $retail) { throw "PortalForever.toc is $version but PortalForever_Standard.toc is $retail" }

$zip = Join-Path $out "PortalForever-$version.zip"
if (Test-Path $zip) { Remove-Item $zip }
$archive = [System.IO.Compression.ZipFile]::Open($zip, 'Create')
try {
	Get-ChildItem $addon -Recurse -File | ForEach-Object {
		# forward slashes inside the zip: some unzip tools mishandle backslashes
		$entry = 'PortalForever/' + $_.FullName.Substring($addon.Length + 1).Replace('\', '/')
		[System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $_.FullName, $entry, 'Optimal') | Out-Null
	}
} finally {
	$archive.Dispose()
}
Write-Output "$zip ($([math]::Round((Get-Item $zip).Length / 1KB)) KB)"
