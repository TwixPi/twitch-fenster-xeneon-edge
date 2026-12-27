# Twitch-Helfer fuers Xeneon-Edge-Widget.
# Hoert nur auf diesem PC (localhost). Startet Edge unsichtbar mit dem offiziellen Twitch-Player,
# solange das Widget zu sehen ist, und beendet ihn danach wieder.
param([switch]$Einrichten, [switch]$Entfernen, [switch]$Anmelden, [string]$Autostart = [Environment]::GetFolderPath('Startup'), [int]$Port = 38470, [string]$Daten = "$env:LOCALAPPDATA\XeneonTwitch")
$ErrorActionPreference = 'Stop'
$Basis = "http://localhost:$Port"

$Ziel = Join-Path $Daten 'helfer'; $Link = Join-Path $Autostart 'Twitch-Helfer Xeneon Edge.lnk'
$Aufruf = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$Ziel\Helfer.ps1`" -Daten `"$Daten`" -Port $Port"
function Stop-Helfer {
  Get-CimInstance Win32_Process -Filter "Name='powershell.exe' OR Name='msedge.exe' OR Name='chrome.exe'" |
    Where-Object { $_.ProcessId -ne $PID -and $_.CommandLine -and ($_.CommandLine.Contains("$Ziel\Helfer.ps1") -or $_.CommandLine.Contains((Join-Path $Daten 'edge'))) } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
}
if ($Einrichten) {
  Stop-Helfer
  New-Item -ItemType Directory -Force $Ziel | Out-Null
  Copy-Item (Join-Path $PSScriptRoot 'Helfer.ps1'), (Join-Path $PSScriptRoot 'quelle.html') $Ziel -Force
  $l = (New-Object -ComObject WScript.Shell).CreateShortcut($Link)
  $l.TargetPath = "$PSHOME\powershell.exe"; $l.Arguments = $Aufruf; $l.WindowStyle = 7; $l.Description = 'Twitch-Helfer fuer das Xeneon Edge'; $l.Save()
  Start-Process "$PSHOME\powershell.exe" -ArgumentList $Aufruf -WindowStyle Hidden
  foreach ($i in 1..20) { Start-Sleep -Milliseconds 500; try { Invoke-RestMethod "$Basis/quelle" -TimeoutSec 2 | Out-Null; Write-Host 'Fertig. Der Twitch-Helfer laeuft und startet kuenftig mit Windows.'; exit 0 } catch {} }
  Write-Host "Der Helfer ist nicht gestartet. Ist Port $Port belegt?"; exit 1
}
if ($Entfernen) {
  Stop-Helfer; Start-Sleep 1
  Remove-Item $Link -ErrorAction SilentlyContinue
  if ((Split-Path $Daten -Leaf) -eq 'XeneonTwitch' -and (Test-Path $Daten)) { Remove-Item $Daten -Recurse -Force }
  Write-Host 'Der Twitch-Helfer ist entfernt. Das Widget selbst loeschst du in iCUE.'; exit 0
}
if ($Anmelden) {
  try { Invoke-RestMethod "$Basis/anmelden" -Method Post -Body '{}' -TimeoutSec 15 | Out-Null; exit 0 }
  catch { Write-Host 'Der Helfer laeuft nicht. Bitte zuerst "1 Einrichten" starten.'; exit 1 }
}

$Profil = Join-Path $Daten 'edge'
New-Item -ItemType Directory -Force $Profil | Out-Null
$Browser = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
  "$env:ProgramFiles\Google\Chrome\Application\chrome.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
$Seite = [IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'quelle.html'))

$Sitzungen = @{}          # id -> @{ zeit; angebot; antwort }
$Kanal = ''; $Qualitaet = 'normal'; $Lage = 'aus'; $Fehler = ''; $Lauf = 0; $Info = $null
$Prozess = $null; $Fenster = $null; $StartZeit = [datetime]::MinValue; $QuelleZeit = [datetime]::MinValue

function Stop-Quelle {
  # Nur Browser mit unserem eigenen Profilordner, nie den normalen Edge
  Get-CimInstance Win32_Process -Filter "Name='msedge.exe' OR Name='chrome.exe'" |
    Where-Object { $_.CommandLine -and $_.CommandLine.Contains($Profil) } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
  $script:Prozess = $null; $script:Lage = 'aus'
  foreach ($s in $script:Sitzungen.Values) { $s.angebot = ''; $s.antwort = '' }
}
function Start-Quelle {
  if (-not $Browser) { $script:Fehler = 'Microsoft Edge fehlt'; return }
  Remove-Item (Join-Path $Profil 'DevToolsActivePort') -ErrorAction SilentlyContinue
  $script:Prozess = Start-Process $Browser -PassThru -WindowStyle Hidden -ArgumentList @('--headless=new', "--user-data-dir=`"$Profil`"",
    '--edge-skip-compat-layer-relaunch', '--no-first-run', '--no-default-browser-check', '--disable-audio-output', '--window-size=1400,900', '--remote-debugging-port=0', '--block-new-web-contents',
    '--autoplay-policy=no-user-gesture-required', '--auto-accept-this-tab-capture', '--disable-features=WebRtcHideLocalIpsWithMdns', "$Basis/quelle")
  $script:StartZeit = Get-Date; $script:QuelleZeit = Get-Date; $script:Lage = 'start'; $script:Lauf++
}
# Fingertipp vom Widget an den echten Player weitergeben (z. B. "Anschauen" bei Kanaelen mit Hinweis)
function Send-Tipp([double]$x, [double]$y) {
  $datei = Join-Path $Profil 'DevToolsActivePort'
  if (-not (Test-Path $datei)) { return }
  $tor = @(Get-Content $datei)[0]
  $ziel = (Invoke-RestMethod "http://127.0.0.1:$tor/json/list" -TimeoutSec 2) | Where-Object { $_.type -eq 'page' -and $_.url -eq "$Basis/quelle" } | Select-Object -First 1
  if (-not $ziel) { return }
  $ws = New-Object Net.WebSockets.ClientWebSocket; $ab = New-Object Threading.CancellationTokenSource 3000
  try {
    $ws.ConnectAsync([uri]$ziel.webSocketDebuggerUrl, $ab.Token).Wait()
    $px = [int]($x * 1280); $py = [int]($y * 720); $nr = 0
    foreach ($e in 'mouseMoved', 'mousePressed', 'mouseReleased') {
      $nr++; $b = @{ type = $e; x = $px; y = $py }
      if ($e -ne 'mouseMoved') { $b.button = 'left'; $b.clickCount = 1 }
      $bytes = [Text.Encoding]::UTF8.GetBytes((ConvertTo-Json @{ id = $nr; method = 'Input.dispatchMouseEvent'; params = $b } -Compress))
      $ws.SendAsync((New-Object ArraySegment[byte] (, $bytes)), 'Text', $true, $ab.Token).Wait()
      $puffer = New-Object byte[] 4096; $ws.ReceiveAsync((New-Object ArraySegment[byte] (, $puffer)), $ab.Token).Wait()
    }
  } finally { $ws.Dispose() }
}
function Send-Antwort($k, [int]$code, [byte[]]$inhalt, [string]$art) {
  $k.Response.StatusCode = $code; $k.Response.ContentType = $art; $k.Response.Headers['Cache-Control'] = 'no-store'
  $k.Response.ContentLength64 = $inhalt.Length
  if ($inhalt.Length) { $k.Response.OutputStream.Write($inhalt, 0, $inhalt.Length) }
  $k.Response.Close()
}
function Send-Json($k, $wert) { Send-Antwort $k 200 ([Text.Encoding]::UTF8.GetBytes((ConvertTo-Json $wert -Depth 5 -Compress))) 'application/json; charset=utf-8' }

function Invoke-Anfrage($k) {
  $q = $k.Request; $weg = $q.Url.AbsolutePath; $her = $q.Headers['Origin']
  # Webseiten aus dem Internet duerfen den Helfer nicht ansprechen, nur das Widget (file/null) und dieser PC
  if ($her -and $her -ne 'null' -and $her -notmatch '^(file:|qrc:|http://localhost(:\d+)?$)') { Send-Antwort $k 403 @() 'text/plain'; return }
  if ($her) {
    $k.Response.Headers['Access-Control-Allow-Origin'] = $her; $k.Response.Headers['Access-Control-Allow-Headers'] = 'Content-Type'
    $k.Response.Headers['Access-Control-Allow-Private-Network'] = 'true'
  }
  if ($q.HttpMethod -eq 'OPTIONS') { Send-Antwort $k 204 @() 'text/plain'; return }
  if ($weg -eq '/quelle' -and $q.HttpMethod -eq 'GET') { Send-Antwort $k 200 $Seite 'text/html; charset=utf-8'; return }
  if ($q.HttpMethod -ne 'POST' -or $q.ContentLength64 -gt 200000) { Send-Antwort $k 404 @() 'text/plain'; return }
  $leser = New-Object IO.StreamReader($q.InputStream, [Text.Encoding]::UTF8); $d = $leser.ReadToEnd() | ConvertFrom-Json

  if ($weg -eq '/widget') {
    if ("$($d.id)" -notmatch '^[a-z0-9]{8,40}$') { Send-Antwort $k 400 @() 'text/plain'; return }
    if ($d.ende) { $Sitzungen.Remove($d.id); Send-Json $k @{ ok = $true }; return }
    if (-not $Sitzungen.ContainsKey($d.id)) { if ($Sitzungen.Count -ge 4) { Send-Antwort $k 429 @() 'text/plain'; return }; $Sitzungen[$d.id] = @{ angebot = ''; antwort = '' } }
    $s = $Sitzungen[$d.id]; $s.zeit = Get-Date
    if ("$($d.kanal)" -match '^[a-z0-9_]{2,25}$') { $script:Kanal = $d.kanal }
    if ($d.qualitaet -in 'sparsam', 'normal', 'fluessig') { $script:Qualitaet = $d.qualitaet }
    if ($d.tipp -and $Prozess) { $tx = [double]$d.tipp.x; $ty = [double]$d.tipp.y; if ($tx -ge 0 -and $tx -le 1 -and $ty -ge 0 -and $ty -le 1) { try { Send-Tipp $tx $ty } catch {} } }
    if ($d.antwort) { $s.antwort = "$($d.antwort)" }
    Send-Json $k @{ kanal = $Kanal; lage = $(if ($Fenster) { 'anmelden' } else { $Lage }); fehler = $Fehler; angebot = $s.angebot; lauf = $Lauf; info = $Info }
  }
  elseif ($weg -eq '/quelle-stand' -and $her -in $null, $Basis) {
    $script:QuelleZeit = Get-Date; $script:Lage = "$($d.lage)"; $script:Fehler = "$($d.fehler)"; $script:Info = $d.info
    if ($d.kanal -and $d.kanal -ne $Kanal) { $script:Lage = 'laedt' }
    foreach ($a in $d.angebote.PSObject.Properties) { if ($Sitzungen.ContainsKey($a.Name)) { $Sitzungen[$a.Name].angebot = $a.Value } }
    $liste = @($Sitzungen.Keys | ForEach-Object { @{ id = $_; antwort = $Sitzungen[$_].antwort } })
    Send-Json $k @{ kanal = $Kanal; qualitaet = $Qualitaet; sitzungen = $liste }
  }
  elseif ($weg -eq '/anmelden' -and -not $her) {
    Stop-Quelle
    $script:Fenster = Start-Process $Browser -PassThru -ArgumentList @("--user-data-dir=`"$Profil`"", '--edge-skip-compat-layer-relaunch', '--no-first-run', '--no-default-browser-check', 'https://www.twitch.tv/login')
    Send-Json $k @{ ok = $true }
  }
  else { Send-Antwort $k 404 @() 'text/plain' }
}

$Ohr = New-Object Net.HttpListener; $Ohr.Prefixes.Add("$Basis/")
try { $Ohr.Start() } catch { Write-Host "Laeuft schon, oder Port $Port ist belegt."; exit 0 }
Write-Host "Twitch-Helfer bereit auf $Basis"
try {
  Stop-Quelle
  $warte = $Ohr.GetContextAsync()
  while ($true) {
    if ($warte.Wait(1000)) {
      $k = $warte.Result; $warte = $Ohr.GetContextAsync()
      try { Invoke-Anfrage $k } catch { try { $k.Response.Abort() } catch {} }
    }
    $jetzt = Get-Date
    foreach ($id in @($Sitzungen.Keys)) { if (($jetzt - $Sitzungen[$id].zeit).TotalSeconds -gt 12) { $Sitzungen.Remove($id) } }
    if ($Fenster) { if ($Fenster.HasExited) { $Fenster = $null } else { continue } }
    $gebraucht = $Sitzungen.Count -gt 0 -and $Kanal
    if ($gebraucht -and -not $Prozess) { Start-Quelle }
    elseif ($Prozess -and -not $gebraucht) { Stop-Quelle }
    elseif ($Prozess -and ($Prozess.HasExited -or ($jetzt - $QuelleZeit).TotalSeconds -gt 25)) { Stop-Quelle }
  }
}
finally { Stop-Quelle; $Ohr.Close() }
