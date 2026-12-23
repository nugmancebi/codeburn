# CodeBurn (nugmancebi fork) Windows installer.
#
#   irm https://raw.githubusercontent.com/nugmancebi/codeburn/main/install.ps1 | iex
#
# Why this exists: the desktop installer is not code-signed, and a browser download of an
# unsigned .exe raises Windows SmartScreen. A file fetched by this script carries no
# "downloaded from the internet" mark, so it installs without that prompt. The installer is
# still checked against the SHA-512 the release publishes before it is run.
#
# Installs for the current user (no admin). The desktop app offers the tray app, which
# asks for admin once because its MSI installs per machine.

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$repo = 'nugmancebi/codeburn'
$feedUrl = "https://github.com/$repo/releases/download/update-feeds/latest.yml"

function Fail($message) { Write-Host "CodeBurn install failed: $message" -ForegroundColor Red; return }

if ($env:OS -ne 'Windows_NT') { return Fail 'this installer is for Windows.' }
if (-not [Environment]::Is64BitOperatingSystem) { return Fail 'a 64-bit Windows is required.' }

Write-Host 'Reading the latest CodeBurn release...'
# GitHub serves the feed as raw bytes, which PowerShell hands back as a byte array.
try {
  $feed = (Invoke-WebRequest -UseBasicParsing -Uri $feedUrl).Content
  if ($feed -is [byte[]]) { $feed = [Text.Encoding]::UTF8.GetString($feed) }
} catch { return Fail "could not read $feedUrl ($($_.Exception.Message))" }

$version = [regex]::Match($feed, '(?m)^version:\s*''?([\w.+-]+)''?\s*$').Groups[1].Value
$url = [regex]::Match($feed, '(?m)^\s*-\s*url:\s*(https://github\.com/' + [regex]::Escape($repo) + '/releases/download/\S+\.exe)\s*$').Groups[1].Value
$sha512 = [regex]::Match($feed, '(?m)^\s+sha512:\s*(\S+)\s*$').Groups[1].Value
if (-not $version -or -not $url -or -not $sha512) { return Fail 'the release feed is not in the expected format.' }

$installer = Join-Path ([IO.Path]::GetTempPath()) "CodeBurn-Setup-$version-$([guid]::NewGuid().ToString('N').Substring(0,8)).exe"
try {
  Write-Host "Downloading CodeBurn $version..."
  Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $installer

  $actual = [Convert]::ToBase64String([Security.Cryptography.SHA512]::Create().ComputeHash([IO.File]::ReadAllBytes($installer)))
  if ($actual -ne $sha512) { return Fail 'the download does not match the published checksum; it was not run.' }

  # Only this user's own running copy: another signed-in user's process cannot (and must not) be stopped.
  $ownDir = Join-Path $env:LOCALAPPDATA 'Programs\CodeBurn'
  Get-Process -Name 'CodeBurn' -ErrorAction SilentlyContinue |
    Where-Object { $_.Path -and $_.Path.StartsWith($ownDir, [StringComparison]::OrdinalIgnoreCase) } |
    Stop-Process -Force -ErrorAction SilentlyContinue
  Write-Host 'Installing...'
  $proc = Start-Process -FilePath $installer -ArgumentList '/S', '/currentuser' -Wait -PassThru
  if ($proc.ExitCode -ne 0) { return Fail "the installer exited with code $($proc.ExitCode)." }
} finally {
  Remove-Item -LiteralPath $installer -Force -ErrorAction SilentlyContinue
}

$exe = Join-Path $env:LOCALAPPDATA 'Programs\CodeBurn\CodeBurn.exe'
if (-not (Test-Path $exe)) { return Fail "installed, but $exe was not found." }
Write-Host "CodeBurn $version installed. Starting it..." -ForegroundColor Green
Start-Process $exe
