# Builds the CurseForge uploads, each with the PortalForever folder at its root (the layout WoW wants in
# Interface\AddOns):
#   .release\PortalForever-<version>.zip         WoW Forever and Classic Era (PortalForever\)
#   .release\PortalForever-<version>-retail.zip  retail WoW (retail\PortalForever\)
# Run from anywhere: powershell -File tools\package.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$out = Join-Path $root '.release'
New-Item -ItemType Directory -Force $out | Out-Null
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

function Build-Zip($addon, $suffix) {
	$toc = Get-Content -Encoding UTF8 (Join-Path $addon 'PortalForever.toc')
	$version = ($toc | Where-Object { $_ -match '^## Version:\s*(\S+)' } | ForEach-Object { $Matches[1] }) | Select-Object -First 1
	if (-not $version) { throw "No ## Version in $addon\PortalForever.toc" }
	$zip = Join-Path $out "PortalForever-$version$suffix.zip"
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
}

Build-Zip (Join-Path $root 'PortalForever') ''
Build-Zip (Join-Path $root 'retail\PortalForever') '-retail'
