# Registers the B48 helper with Chrome (and Edge / Chromium if installed) on Windows, so links
# from the Bitrix24 app window open in the default browser. No admin rights needed.
#   powershell -ExecutionPolicy Bypass -File native\windows\install.ps1
#   powershell -ExecutionPolicy Bypass -File native\windows\install.ps1 -Remove

param([switch]$Remove)
$ErrorActionPreference = 'Stop'

$name = 'com.b48.open_url'
$extId = 'jnmmhnpnfgcmjldifleldjklcakdfibn'
$dest = Join-Path $env:LOCALAPPDATA 'B48'
$manifestPath = Join-Path $dest "$name.json"
$keys = @(
  "HKCU:\Software\Google\Chrome\NativeMessagingHosts\$name",
  "HKCU:\Software\Chromium\NativeMessagingHosts\$name",
  "HKCU:\Software\Microsoft\Edge\NativeMessagingHosts\$name"
)

if ($Remove) {
  foreach ($k in $keys) { if (Test-Path $k) { Remove-Item $k -Force } }
  if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
  Write-Host 'B48 helper removed.'
  exit 0
}

New-Item -ItemType Directory -Force -Path $dest | Out-Null
Copy-Item (Join-Path $PSScriptRoot 'b48-open-url.ps1') $dest -Force
Copy-Item (Join-Path $PSScriptRoot 'b48-open-url.bat') $dest -Force

$manifest = [ordered]@{
  name            = $name
  description     = 'B48: open links from the Bitrix24 app window in the default browser'
  path            = (Join-Path $dest 'b48-open-url.bat')
  type            = 'stdio'
  allowed_origins = @("chrome-extension://$extId/")
} | ConvertTo-Json
# UTF-8 without BOM
[IO.File]::WriteAllText($manifestPath, $manifest, (New-Object Text.UTF8Encoding $false))

foreach ($k in $keys) {
  $browserKey = Split-Path (Split-Path $k)   # ...\Chrome, ...\Edge, ...\Chromium
  if ($k -like '*Google\Chrome*' -or (Test-Path $browserKey)) {
    # The key's default value points Chrome to the manifest
    New-Item -Path $k -Value $manifestPath -Force | Out-Null
    Write-Host "Registered: $k"
  }
}
Write-Host 'Done. Reload B48 on chrome://extensions.'
