<#
  Manager Barcode - launcher and self-update
  ------------------------------------------
  The program is installed in two channels:
    test  -> updates from the test release
    main  -> updates from the main release
  channel.txt (next to this script) says which channel this copy is on.
  version.json (next to this script) says which version is installed.

  On every start this script:
    1. reads version.json of its channel
    2. if the channel has a newer version, downloads the zip, checks the sha256,
       unpacks it next to the old program and swaps the folders (the old one is
       kept as app.old until the new one starts)
    3. starts the server and opens the browser when it answers

  If anything fails the program starts with the version already installed.
  User data lives outside this folder (Documents\Manager.io) and is never touched.

  Switches (used by the build test, not needed by the user):
    -CheckOnly    check for an update and report, then exit
    -UpdateOnly   update if needed, then exit without starting the server
    -VersionUrl / -ZipUrl   override the channel urls
#>
param(
  [switch]$CheckOnly,
  [switch]$UpdateOnly,
  [string]$VersionUrl = '',
  [string]$ZipUrl = ''
)

$ErrorActionPreference = 'Stop'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$appDir = Join-Path $root 'app'
$newDir = Join-Path $root 'app.new'
$oldDir = Join-Path $root 'app.old'
$manifest = Join-Path $root 'manifest.txt'
$versionFile = Join-Path $root 'version.json'
$channelFile = Join-Path $root 'channel.txt'
$logDir = Join-Path $root 'logs'
if (-not (Test-Path -LiteralPath $logDir)) { New-Item -ItemType Directory -Path $logDir -Force | Out-Null }
$logFile = Join-Path $logDir 'update.log'

function Write-Log([string]$message) {
  $line = '[' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + '] ' + $message
  Write-Host $line
  try { Add-Content -LiteralPath $logFile -Value $line -Encoding UTF8 } catch { }
}

function Get-VersionParts([string]$value) {
  $clean = ($value -replace '^[vV]', '').Trim()
  $parts = $clean -split '\.'
  $numbers = New-Object System.Collections.ArrayList
  foreach ($part in $parts) {
    $n = 0
    $digits = $part -replace '[^0-9].*$', ''
    if ([int]::TryParse($digits, [ref]$n)) { [void]$numbers.Add($n) } else { [void]$numbers.Add(0) }
  }
  while ($numbers.Count -lt 4) { [void]$numbers.Add(0) }
  return $numbers
}

function Test-Newer([string]$candidate, [string]$current) {
  if (-not $candidate) { return $false }
  $a = Get-VersionParts $candidate
  $b = Get-VersionParts $current
  for ($i = 0; $i -lt 4; $i++) {
    if ($a[$i] -gt $b[$i]) { return $true }
    if ($a[$i] -lt $b[$i]) { return $false }
  }
  return $false
}

function Get-InstalledVersion {
  if (Test-Path -LiteralPath $versionFile) {
    try {
      $data = Get-Content -LiteralPath $versionFile -Raw | ConvertFrom-Json
      if ($data.version) { return [string]$data.version }
    } catch { }
  }
  return '0.0.0'
}

function Save-InstalledVersion([string]$version, [string]$channel) {
  $data = [ordered]@{ version = $version; channel = $channel; installedAt = (Get-Date).ToString('yyyy-MM-ddTHH:mm:ss') }
  $data | ConvertTo-Json | Set-Content -LiteralPath $versionFile -Encoding UTF8
}

function Get-Channel {
  if (Test-Path -LiteralPath $channelFile) {
    $value = (Get-Content -LiteralPath $channelFile -Raw).Trim()
    if ($value) { return $value }
  }
  return 'main'
}

$channel = Get-Channel
if (-not $VersionUrl) { $VersionUrl = 'https://github.com/Alaakady23/manager-barcode/releases/download/' + $channel + '-channel/version.json' }
if (-not $ZipUrl) { $ZipUrl = 'https://github.com/Alaakady23/manager-barcode/releases/download/' + $channel + '-channel/manager-barcode-win64.zip' }

$installed = Get-InstalledVersion
Write-Log ('channel=' + $channel + ' installed=' + $installed)

$remote = $null
try {
  $response = Invoke-WebRequest -Uri $VersionUrl -UseBasicParsing -TimeoutSec 25 -Headers @{ 'Cache-Control' = 'no-cache'; 'Pragma' = 'no-cache' }
  $remote = $response.Content | ConvertFrom-Json
} catch {
  Write-Log ('update check failed: ' + $_.Exception.Message)
}

$didUpdate = $false
$previousVersion = $installed

if ($remote -and $remote.version) {
  if (Test-Newer ([string]$remote.version) $installed) {
    Write-Log ('update available: ' + $installed + ' -> ' + $remote.version)
    if ($CheckOnly) {
      Write-Host 'STATUS: update-available'
      exit 0
    }
    try {
      $tmpZip = Join-Path $env:TEMP ('manager-barcode-' + $remote.version + '.zip')
      Write-Log ('downloading ' + $ZipUrl)
      Invoke-WebRequest -Uri $ZipUrl -OutFile $tmpZip -UseBasicParsing -TimeoutSec 1800
      if ($remote.sha256) {
        $actual = (Get-FileHash -LiteralPath $tmpZip -Algorithm SHA256).Hash.ToLower()
        if ($actual -ne ([string]$remote.sha256).ToLower()) {
          throw ('hash mismatch: expected ' + $remote.sha256 + ' got ' + $actual)
        }
      }
      if (Test-Path -LiteralPath $newDir) { Remove-Item -LiteralPath $newDir -Recurse -Force }
      Expand-Archive -LiteralPath $tmpZip -DestinationPath $newDir -Force
      if (-not (Test-Path -LiteralPath (Join-Path $newDir 'ManagerServer.exe'))) {
        throw 'downloaded package is missing ManagerServer.exe'
      }
      if ((Test-Path -LiteralPath $appDir) -and (Test-Path -LiteralPath $manifest)) {
        $known = @{}
        foreach ($line in Get-Content -LiteralPath $manifest) {
          $name = $line.Trim()
          if ($name) { $known[$name.ToLower()] = $true }
        }
        foreach ($item in (Get-ChildItem -LiteralPath $appDir -Force)) {
          if (-not $known.ContainsKey($item.Name.ToLower())) {
            $target = Join-Path $newDir $item.Name
            if (-not (Test-Path -LiteralPath $target)) {
              Write-Log ('keeping data that was inside app: ' + $item.Name)
              Move-Item -LiteralPath $item.FullName -Destination $target -Force
            }
          }
        }
      }
      if (Test-Path -LiteralPath $oldDir) { Remove-Item -LiteralPath $oldDir -Recurse -Force }
      if (Test-Path -LiteralPath $appDir) { Move-Item -LiteralPath $appDir -Destination $oldDir -Force }
      Move-Item -LiteralPath $newDir -Destination $appDir -Force
      Save-InstalledVersion ([string]$remote.version) $channel
      $didUpdate = $true
      Remove-Item -LiteralPath $tmpZip -Force -ErrorAction SilentlyContinue
      Write-Log ('updated to ' + $remote.version)
    } catch {
      Write-Log ('update failed, keeping the installed version: ' + $_.Exception.Message)
      if (Test-Path -LiteralPath $newDir) { Remove-Item -LiteralPath $newDir -Recurse -Force -ErrorAction SilentlyContinue }
      if ((-not (Test-Path -LiteralPath $appDir)) -and (Test-Path -LiteralPath $oldDir)) {
        Move-Item -LiteralPath $oldDir -Destination $appDir -Force
        Save-InstalledVersion $previousVersion $channel
      }
    }
  } else {
    Write-Log 'already up to date'
  }
}

if ($CheckOnly) { Write-Host 'STATUS: up-to-date'; exit 0 }
if ($UpdateOnly) { exit 0 }

$port = 5000
$url = 'http://localhost:' + $port

function Test-ServerUp {
  try {
    $r = Invoke-WebRequest -Uri ($url + '/') -UseBasicParsing -TimeoutSec 3
    if ($r.StatusCode -ge 200) { return $true }
    return $false
  } catch {
    return $false
  }
}

if (Test-ServerUp) {
  Write-Log 'server already running'
  Start-Process $url
  exit 0
}

function Start-Server {
  $exe = Join-Path $appDir 'ManagerServer.exe'
  if (-not (Test-Path -LiteralPath $exe)) { throw ('missing ' + $exe) }
  $proc = Start-Process -FilePath $exe -ArgumentList '--urls', $url -WorkingDirectory $appDir -NoNewWindow -PassThru
  for ($i = 0; $i -lt 120; $i++) {
    Start-Sleep -Seconds 1
    if ($proc.HasExited) { break }
    if (Test-ServerUp) { return $proc }
  }
  return $proc
}

$proc = $null
try {
  $proc = Start-Server
} catch {
  Write-Log ('start failed: ' + $_.Exception.Message)
}

if ($proc -and -not $proc.HasExited -and (Test-ServerUp)) {
  Write-Log 'server is up, opening the browser'
  Start-Process $url
  Wait-Process -Id $proc.Id
  exit 0
}

if ($proc -and -not $proc.HasExited) { try { Stop-Process -Id $proc.Id -Force } catch { } }

if ($didUpdate -and (Test-Path -LiteralPath $oldDir)) {
  Write-Log 'the new version did not start, going back to the previous one'
  try {
    if (Test-Path -LiteralPath $appDir) { Remove-Item -LiteralPath $appDir -Recurse -Force }
    Move-Item -LiteralPath $oldDir -Destination $appDir -Force
    Save-InstalledVersion $previousVersion $channel
    $proc = Start-Server
    if ($proc -and -not $proc.HasExited -and (Test-ServerUp)) {
      Write-Log 'previous version is running'
      Start-Process $url
      Wait-Process -Id $proc.Id
      exit 0
    }
  } catch {
    Write-Log ('rollback failed: ' + $_.Exception.Message)
  }
}

Write-Log 'the program could not start. See logs\update.log'
Write-Host ''
Write-Host 'The program did not start. Please send this file:'
Write-Host (Join-Path $logDir 'update.log')
Read-Host 'Press Enter to close'
exit 1
