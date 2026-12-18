# B48 helper for Windows: opens a URL in the default browser.
# Chrome Native Messaging host (started per message via b48-open-url.bat). Each message on
# stdin/stdout is a 4-byte little-endian length followed by that many bytes of UTF-8 JSON.
# Request: {"url":"https://..."}   Response: {"ok":true} or {"ok":false}
# Only http(s) URLs are opened. Nothing may be written to stdout except the reply.

$ErrorActionPreference = 'Stop'
$stdin = [Console]::OpenStandardInput()
$stdout = [Console]::OpenStandardOutput()

function Send-Reply([string]$json) {
  $body = [Text.Encoding]::UTF8.GetBytes($json)
  $stdout.Write([BitConverter]::GetBytes([int32]$body.Length), 0, 4)
  $stdout.Write($body, 0, $body.Length)
  $stdout.Flush()
}

function Read-Exactly([int]$count) {
  $buf = New-Object byte[] $count
  $read = 0
  while ($read -lt $count) {
    $n = $stdin.Read($buf, $read, $count - $read)
    if ($n -le 0) { break }
    $read += $n
  }
  if ($read -ne $count) { return $null }
  return $buf
}

# Best effort: bring the default browser forward (Windows may only flash it in the taskbar)
function Focus-DefaultBrowser {
  try {
    $progId = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\Shell\Associations\UrlAssociations\https\UserChoice' -ErrorAction Stop).ProgId
    $cmd = (Get-ItemProperty "Registry::HKEY_CLASSES_ROOT\$progId\shell\open\command" -ErrorAction Stop).'(default)'
    if ($cmd -match '^"([^"]+)"' -or $cmd -match '^(\S+)') {
      $name = [IO.Path]::GetFileNameWithoutExtension($Matches[1])
      Start-Sleep -Milliseconds 400
      $proc = Get-Process -Name $name -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
      if ($proc) { [void](New-Object -ComObject WScript.Shell).AppActivate($proc.Id) }
    }
  } catch { }
}

try {
  $lenBytes = Read-Exactly 4
  if ($null -eq $lenBytes) { exit 0 }
  $len = [BitConverter]::ToInt32($lenBytes, 0)
  if ($len -le 0 -or $len -ge 65536) { Send-Reply '{"ok":false}'; exit 0 }
  $body = Read-Exactly $len
  if ($null -eq $body) { Send-Reply '{"ok":false}'; exit 0 }
  $msg = [Text.Encoding]::UTF8.GetString($body) | ConvertFrom-Json

  if ($msg.ping) { Send-Reply '{"ok":true,"pong":true}'; exit 0 }

  $uri = $null
  if (-not [Uri]::TryCreate([string]$msg.url, [UriKind]::Absolute, [ref]$uri) -or ($uri.Scheme -ne 'http' -and $uri.Scheme -ne 'https')) {
    Send-Reply '{"ok":false}'; exit 0
  }
  # Start-Process with a URL hands it to the registered default browser
  Start-Process -FilePath $uri.AbsoluteUri
  Send-Reply '{"ok":true}'
  Focus-DefaultBrowser
} catch {
  try { Send-Reply '{"ok":false}' } catch { }
}
