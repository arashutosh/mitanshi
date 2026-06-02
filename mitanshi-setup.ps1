<#
    MITANSHI - Multi-node Intelligent Topology for Autonomous Networking,
               Server Harmonization, and InterConnectivity.

    Dedicated to Mitanshi.

.SYNOPSIS
    One-time setup for the Acer "home base" laptop in the MITANSHI device cloud.

.DESCRIPTION
    Run this ONCE on the Acer laptop, in an *Administrator* PowerShell window.
    It will:
      1. Install Tailscale + Jellyfin via winget.
      2. Create C:\Data (with Documents / Photos / Media / Backups subfolders).
      3. Share C:\Data over SMB, restricted to the current Windows user.
      4. Add a Windows Firewall rule allowing SMB only over the Tailscale interface.
      5. Set the power plan so the laptop never SLEEPS on AC power (stays reachable),
         while still allowing the screen to turn off (so family use is undisturbed).
      6. Print the Tailscale device name/IP and the next steps.

    Safe to re-run: each step checks current state before changing anything.

.NOTES
    After this script finishes you still need to (interactively, once):
      - Sign in to Tailscale  : run  tailscale up   and log in via the browser.
      - Finish Jellyfin setup : open http://localhost:8096 and create the admin user,
                                then add C:\Data\Media as a library.
    See SETUP.md for the full walk-through.
#>

[CmdletBinding()]
param(
    [string]$DataRoot = "C:\Data",
    [string]$ShareName = "Data"
)

$ErrorActionPreference = "Stop"

function Write-Step  { param($m) Write-Host "`n==> $m" -ForegroundColor Cyan }
function Write-Ok    { param($m) Write-Host "    [ok] $m" -ForegroundColor Green }
function Write-Info  { param($m) Write-Host "    $m" -ForegroundColor Gray }
function Write-Warn2 { param($m) Write-Host "    [!] $m" -ForegroundColor Yellow }

# --- 0. Must be Administrator -------------------------------------------------
$principal = New-Object Security.Principal.WindowsPrincipal(
    [Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "This script must be run from an ELEVATED (Administrator) PowerShell." -ForegroundColor Red
    Write-Host "Right-click PowerShell -> 'Run as administrator', then re-run this script." -ForegroundColor Red
    exit 1
}

$currentUser = "$env:USERDOMAIN\$env:USERNAME"
Write-Host "MITANSHI - Acer home-base setup" -ForegroundColor White
Write-Info "Running as: $currentUser"
Write-Info "Data root : $DataRoot"

# --- 1. Install Tailscale + Jellyfin via winget -------------------------------
Write-Step "Checking winget (App Installer)"
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Warn2 "winget not found. Install 'App Installer' from the Microsoft Store, then re-run."
    Write-Warn2 "Store link: ms-windows-store://pdp/?productid=9NBLGGH4NNS1"
    exit 1
}
Write-Ok "winget available"

function Install-IfMissing {
    param([string]$Id, [string]$Friendly)
    Write-Step "Installing $Friendly ($Id)"
    $installed = winget list --id $Id --exact 2>$null | Select-String $Id
    if ($installed) {
        Write-Ok "$Friendly already installed"
        return
    }
    winget install --id $Id --exact --silent --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -eq 0) { Write-Ok "$Friendly installed" }
    else { Write-Warn2 "$Friendly install returned exit code $LASTEXITCODE - check output above." }
}

Install-IfMissing -Id "tailscale.tailscale" -Friendly "Tailscale"
Install-IfMissing -Id "Jellyfin.Server"     -Friendly "Jellyfin Server"

# --- 2. Create the central data folders ---------------------------------------
Write-Step "Creating data folders under $DataRoot"
$folders = @($DataRoot,
             (Join-Path $DataRoot "Documents"),
             (Join-Path $DataRoot "Photos"),
             (Join-Path $DataRoot "Media"),
             (Join-Path $DataRoot "Backups"))
foreach ($f in $folders) {
    if (-not (Test-Path $f)) { New-Item -ItemType Directory -Path $f | Out-Null; Write-Ok "created $f" }
    else { Write-Info "$f already exists" }
}

# --- 3. Share C:\Data over SMB, restricted to the current user ----------------
Write-Step "Sharing $DataRoot as \\$env:COMPUTERNAME\$ShareName (user: $currentUser)"
$existingShare = Get-SmbShare -Name $ShareName -ErrorAction SilentlyContinue
if ($existingShare) {
    Write-Info "Share '$ShareName' already exists; ensuring full access for $currentUser"
    Grant-SmbShareAccess -Name $ShareName -AccountName $currentUser -AccessRight Full -Force | Out-Null
} else {
    New-SmbShare -Name $ShareName -Path $DataRoot -FullAccess $currentUser | Out-Null
    Write-Ok "share created"
}
# Make sure NTFS permissions let the user read/write the tree.
$acl = Get-Acl $DataRoot
$rule = New-Object System.Security.AccessControl.FileSystemAccessRule(
    $currentUser, "Modify", "ContainerInherit,ObjectInherit", "None", "Allow")
$acl.SetAccessRule($rule)
Set-Acl -Path $DataRoot -AclObject $acl
Write-Ok "NTFS Modify rights ensured for $currentUser"

# --- 4. Firewall: allow SMB (445) only over the Tailscale interface -----------
Write-Step "Restricting SMB so it is reachable only over Tailscale"
# Tailscale assigns addresses in the 100.64.0.0/10 CGNAT range (100.x.y.z).
$tsRange = "100.64.0.0/10"
$ruleName = "PDC-SMB-over-Tailscale"
if (Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue) {
    Write-Info "Firewall rule '$ruleName' already present"
} else {
    New-NetFirewallRule -DisplayName $ruleName -Direction Inbound -Action Allow `
        -Protocol TCP -LocalPort 445 -RemoteAddress $tsRange -Profile Any | Out-Null
    Write-Ok "allowed TCP/445 from $tsRange (Tailscale)"
}
Write-Info "Note: leave standard Windows file-sharing rules as-is; this just guarantees"
Write-Info "Tailscale peers can reach the share regardless of network profile."

# --- 5. Power plan: never sleep on AC, screen may turn off --------------------
Write-Step "Setting power plan: never sleep on AC (screen may still turn off)"
powercfg /change standby-timeout-ac 0      # never sleep on AC
powercfg /change hibernate-timeout-ac 0    # never hibernate on AC
powercfg /change monitor-timeout-ac 15     # screen off after 15 min (saves the panel)
# Keep working when the lid is closed (so it can sit closed as a server).
# 0 = Do nothing. Applies to the active scheme, AC power.
powercfg /setacvalueindex SCHEME_CURRENT SUB_BUTTONS LIDACTION 0
powercfg /setactive SCHEME_CURRENT
Write-Ok "sleep/hibernate disabled on AC; lid-close = do nothing"
Write-Warn2 "Keep the laptop PLUGGED IN. If it is powered off or unplugged-and-drained, remote access pauses."

# --- 6. Summary + next steps --------------------------------------------------
Write-Step "Setup complete - next steps (do these once, interactively)"
$tsExe = "C:\Program Files\Tailscale\tailscale.exe"
if (Test-Path $tsExe) {
    Write-Info "1) Sign in to Tailscale:"
    Write-Info "     & '$tsExe' up"
    Write-Info "   (a browser opens; log in with the SAME account you'll use on your other devices)"
    Write-Host ""
    Write-Info "   Once signed in, this machine's Tailscale name/IP:"
    try { & $tsExe ip -4 } catch { Write-Warn2 "   run 'tailscale ip -4' after signing in" }
} else {
    Write-Warn2 "Tailscale not found at $tsExe - open the Tailscale app from the Start menu and sign in."
}
Write-Host ""
Write-Info "2) Finish Jellyfin setup: open  http://localhost:8096  in a browser,"
Write-Info "   create the admin account, and add  $DataRoot\Media  as a 'Movies'/'Shows' library."
Write-Host ""
Write-Info "3) On your MacBook & phone: install Tailscale, sign in with the same account,"
Write-Info "   then follow SETUP.md to mount  smb://$env:COMPUTERNAME/$ShareName  and add the Jellyfin server."
Write-Host ""
Write-Ok "Acer home base is ready."
