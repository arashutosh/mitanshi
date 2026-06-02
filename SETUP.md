# MITANSHI — Setup Guide

> **M**ulti-node **I**ntelligent **T**opology for **A**utonomous **N**etworking,
> **S**erver **H**armonization, and **I**nter**C**onnectivity.

Turn your always-on Acer laptop into a private, central "home cloud" that your MacBook and
phone can reach **from anywhere**, with no files exposed to the public internet.

**What you get**
- A central drive (`C:\Data` on the Acer) you can browse and pull files from on any device.
- Automatic phone photo/video backup into that drive.
- Smooth media streaming (Jellyfin) to phone, laptop, or TV.
- All of it private — devices talk over an encrypted Tailscale mesh, no router port-forwarding.

**The three pieces**
| Piece | Role | Cost |
|-------|------|------|
| Tailscale | Private network linking all your devices over the internet | Free (personal) |
| SMB share (`C:\Data`) | The central drive itself (built into Windows) | Free |
| Jellyfin | Media streaming with proper apps | Free |

> Do the steps **in order**: Acer first (it's the home base), then MacBook, then phone.

---

## Part 1 — Acer laptop (the home base)

### 1.1 Run the setup script
1. Copy `mitanshi-setup.ps1` (next to this guide) onto the Acer.
2. Open **PowerShell as Administrator** (Start → type "PowerShell" → right-click → *Run as administrator*).
3. Allow the script to run this once, then run it:
   ```powershell
   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
   cd <folder where you copied it>
   .\mitanshi-setup.ps1
   ```
   This installs Tailscale + Jellyfin, creates and shares `C:\Data`, restricts the share to
   Tailscale, and sets the laptop to never sleep while plugged in.

> **If `winget` is missing:** install **App Installer** from the Microsoft Store, then re-run.

### 1.2 Sign in to Tailscale
After the script finishes:
```powershell
& 'C:\Program Files\Tailscale\tailscale.exe' up
```
A browser opens — log in (Google/Microsoft/GitHub all work). **Remember which account you use;
every device must use the same one.** Then note the Acer's Tailscale address:
```powershell
& 'C:\Program Files\Tailscale\tailscale.exe' ip -4
```
You'll see something like `100.x.y.z`. Also note the device name shown in the Tailscale admin
console (https://login.tailscale.com/admin/machines) — e.g. `acer-laptop`. Either the name or
the `100.x.y.z` IP works as the address in later steps.

### 1.3 Finish Jellyfin
1. Open **http://localhost:8096** on the Acer.
2. Create the admin username/password.
3. Add a library → type **Movies** (or Shows) → folder = `C:\Data\Media`.
4. Finish the wizard. (You'll connect to it remotely from your other devices later.)

### 1.4 Keep it on
- Leave the laptop **plugged in**. It won't sleep, but the screen turning off is fine.
- It can sit with the lid closed — the script set "lid close = do nothing."
- If someone fully shuts it down, remote access just pauses until it's powered back on.

✅ **Acer done.**

---

## Part 2 — MacBook

### 2.1 Install Tailscale
- Download from **https://tailscale.com/download/mac** (or `brew install --cask tailscale`).
- Open it, **sign in with the same account** you used on the Acer.
- Confirm both machines appear: menu-bar Tailscale icon → you should see the Acer listed.

### 2.2 Mount the central drive
In Finder: **Go → Connect to Server…** (`⌘K`), then enter:
```
smb://acer-laptop/Data
```
(replace `acer-laptop` with the Acer's Tailscale name, or use `smb://100.x.y.z/Data`).
Enter the Acer's Windows username and password when asked. Tick **"Remember this password"**
and optionally drag the mounted `Data` into Finder's sidebar / Login Items so it remounts
automatically.

You can now drag files in and out of `Data` — they live on the Acer; the Mac just reads/writes
them on demand.

### 2.3 (Optional) Watch media
Open **http://acer-laptop:8096** in a browser, or install the **Jellyfin Media Player** desktop
app and point it at that address.

✅ **MacBook done.**

---

## Part 3 — Smartphone

### 3.1 Install + sign in to Tailscale
- iPhone: App Store → **Tailscale**. Android: Play Store → **Tailscale**.
- Sign in with the **same account**. Toggle the VPN **on**.

### 3.2 Browse the central drive
- **iPhone:** open the **Files** app → tap the **⋯** (top right) → **Connect to Server** →
  `smb://acer-laptop/Data` → enter the Acer's Windows username/password.
- **Android:** install **Files by Google** (or **CX File Explorer**) → add a network/SMB
  location → host `acer-laptop` (or `100.x.y.z`), share `Data`, with the same credentials.

### 3.3 Auto-backup your photos
1. Install **PhotoSync** (iOS/Android).
2. In PhotoSync, add a transfer target → **SMB / Windows Share** → host = `acer-laptop`
   (or `100.x.y.z`), share = `Data`, subfolder = `Photos`, with the Acer's credentials.
3. Enable **Autotransfer** (background upload of new photos/videos) and run a first manual sync.

> Tailscale must be ON for backups to reach home. PhotoSync only uploads when connected.

### 3.4 Stream media
Install the **Jellyfin** app → Add Server → `http://acer-laptop:8096` → sign in with the
Jellyfin account from step 1.3.

✅ **Phone done.**

---

## Part 4 — Protect your data (important!)

Everything now lives in **one place** (the Acer's disk). If that disk dies, it's all gone.
Add a second copy:

1. Plug a USB external drive into the Acer (say it shows up as `E:`).
2. Create a scheduled mirror of `C:\Data` to it. Quick version — run in an **admin** PowerShell:
   ```powershell
   # One-off mirror now:
   robocopy C:\Data E:\DataBackup /MIR /R:2 /W:5

   # Schedule it nightly at 2am:
   $action  = New-ScheduledTaskAction -Execute "robocopy.exe" `
                -Argument "C:\Data E:\DataBackup /MIR /R:2 /W:5"
   $trigger = New-ScheduledTaskTrigger -Daily -At 2am
   Register-ScheduledTask -TaskName "PDC-Backup-Data" -Action $action -Trigger $trigger `
                -RunLevel Highest -Description "Nightly mirror of C:\Data to USB backup"
   ```
   `/MIR` keeps `E:\DataBackup` an exact mirror of `C:\Data`.
3. (Optional, later) Add an off-site copy to a cloud backup for fire/theft protection.

---

## Verification checklist (do this once, end-to-end)

Run from your MacBook while on a **different** network (e.g. your phone's hotspot) to prove
"from anywhere" really works:

- [ ] **Reach home:** `tailscale status` lists the Acer; `ping acer-laptop` replies.
- [ ] **Central files:** create a test file in the mounted `Data` on the Mac → it appears on
      the Acer and in the phone's files app. Delete it from the phone → gone everywhere
      (proves there's a single central copy).
- [ ] **Photos:** take a new photo → within PhotoSync's window it lands in `C:\Data\Photos`.
- [ ] **Streaming:** drop a video into `C:\Data\Media`, refresh the Jellyfin library, play it
      from the phone over Tailscale.
- [ ] **Backup:** confirm `E:\DataBackup` mirrors `C:\Data` (run the robocopy line, or wait for
      the 2am task) .

---

## Troubleshooting

| Symptom | Fix |
|---------|-----|
| Can't see the Acer in Tailscale | Same login account on all devices? VPN toggled on? Acer powered on & online? |
| `smb://` won't connect | Use the `100.x.y.z` IP instead of the name. Confirm the Windows username/password. Check the Acer is awake. |
| Connection drops when away | Make sure the Acer is plugged in and not shut down; confirm it still shows "Connected" in the Tailscale admin console. |
| Jellyfin won't load remotely | Use `http://<tailscale-name>:8096` (not `localhost`). Tailscale on, Jellyfin service running. |
| Photos not backing up | Open PhotoSync, ensure Tailscale is on, background app refresh enabled, run a manual sync once. |

---

## Want the fancier "Google-Drive-style" web UI later?

If the Acer turns out to have ≥8 GB RAM and free disk, you can upgrade the file layer to
**Nextcloud** (web interface, built-in photo timeline, sharing links) using the optional
`docker-compose.yml` in this folder. It runs alongside everything above. See the comments in
that file. For an old/modest laptop, the lightweight stack in this guide is the more reliable
choice — don't bother unless you specifically want the web UI.
