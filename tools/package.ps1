# Builds the CurseForge upload: .release\PortalForever-<version>.zip with the PortalForever folder at its root
# (the layout WoW wants in Interface\AddOns). Run from anywhere: powershell -File tools\package.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$addon = Join-Path $root 'PortalForever'
$toc = Get-Content -Encoding UTF8 (Join-Path $addon 'PortalForever.toc')
$version = ($toc | Where-Object { $_ -match '^## Version:\s*(\S+)' } | ForEach-Object { $Matches[1] }) | Select-Object -First 1
if (-not $version) { throw 'No ## Version in PortalForever.toc' }

$out = Join-Path $root '.release'
New-Item -ItemType Directory -Force $out | Out-Null
$zip = Join-Path $out "PortalForever-$version.zip"
if (Test-Path $zip) { Remove-Item $zip }

Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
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
