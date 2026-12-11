<#
.SYNOPSIS
  Adds a named Host entry to %USERPROFILE%\.ssh\config for OpenSSH on Windows.

.DESCRIPTION
  - Generates an ed25519 key pair for the new host when no -IdentityFile is given
    and the key file does not exist yet.
  - Backs up the existing config (config.bak-yyyyMMdd-HHmmss) before editing.
  - Refuses to overwrite an existing Host entry with the same name.
  - Inserts the new block before a trailing "Host *" block when one exists.
  - Prints the public key so it can be added on the server / provider panel.
  - -Test runs "ssh <Name> whoami" after writing the config.

.EXAMPLE
  .\Add-SshHost.ps1 -Name vps6 -HostName 203.0.113.10 -User ubuntu -Test

.EXAMPLE
  .\Add-SshHost.ps1 -Name vps6 -HostName 203.0.113.10 -User root -Port 2222 -IdentityFile "$HOME\.ssh\mykey" -DryRun
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[A-Za-z0-9._-]+$')]
    [string]$Name,

    [Parameter(Mandatory = $true)]
    [string]$HostName,

    [string]$User = 'ubuntu',

    [ValidateRange(1, 65535)]
    [int]$Port = 22,

    [string]$IdentityFile,

    [switch]$DryRun,
    [switch]$Test
)

$ErrorActionPreference = 'Stop'

$sshDir     = Join-Path $HOME '.ssh'
$configPath = Join-Path $sshDir 'config'

if (-not $IdentityFile) {
    $IdentityFile = Join-Path $sshDir "${Name}_ed25519"
}

# --- refuse duplicates -------------------------------------------------------
$existing = @()
if (Test-Path $configPath) {
    $existing = Get-Content $configPath
    $pattern  = '^\s*Host\s+' + [regex]::Escape($Name) + '(\s+|$)'
    if ($existing | Where-Object { $_ -match $pattern }) {
        throw "Host '$Name' already exists in $configPath. Edit it manually or choose another name."
    }
}

# --- the block to add --------------------------------------------------------
$block = @(
    ''
    "Host $Name"
    "HostName $HostName"
    "Port $Port"
    "User $User"
    "IdentityFile $IdentityFile"
    'IdentitiesOnly yes'
)

if ($DryRun) {
    Write-Host "Dry run - nothing written."
    Write-Host "Key file would be: $IdentityFile"
    Write-Host ($block -join "`n")
    return
}

# --- key pair ----------------------------------------------------------------
New-Item -ItemType Directory -Force -Path $sshDir | Out-Null
if (-not (Test-Path $IdentityFile)) {
    Write-Host "Generating ed25519 key pair: $IdentityFile"
    & ssh-keygen -t ed25519 -f $IdentityFile -N '""' -C $Name
    if ($LASTEXITCODE -ne 0) { throw "ssh-keygen failed with exit code $LASTEXITCODE" }
    Write-Host "`nAdd this public key on the server (provider panel or authorized_keys):"
    Get-Content "$IdentityFile.pub"
}

# --- backup + insert ---------------------------------------------------------
if (Test-Path $configPath) {
    $backup = "$configPath.bak-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
    Copy-Item $configPath $backup
    Write-Host "Config backup: $backup"
}

$starIndex = -1
for ($i = 0; $i -lt $existing.Count; $i++) {
    if ($existing[$i] -match '^\s*Host\s+\*\s*$') { $starIndex = $i; break }
}

if ($starIndex -ge 0) {
    $newLines = @()
    if ($starIndex -gt 0) { $newLines += $existing[0..($starIndex - 1)] }
    $newLines += $block
    $newLines += ''
    $newLines += $existing[$starIndex..($existing.Count - 1)]
} else {
    $newLines = @($existing) + $block
}

[System.IO.File]::WriteAllLines($configPath, $newLines)
Write-Host "`nAdded to $configPath :"
Write-Host ($block -join "`n")

if ($Test) {
    Write-Host "`nTesting: ssh $Name whoami"
    & ssh -o BatchMode=yes -o ConnectTimeout=10 $Name 'whoami'
    if ($LASTEXITCODE -ne 0) { throw "ssh test failed with exit code $LASTEXITCODE" }
    Write-Host "Connection OK. From now on just run: ssh $Name"
}
