# MITANSHI

**M**ulti-node **I**ntelligent **T**opology for **A**utonomous **N**etworking,
**S**erver **H**armonization, and **I**nter**C**onnectivity.

Turn an always-on **Acer Windows laptop** into a private **central home cloud** that your
**MacBook** and **phone** can reach **from anywhere** — store files in one place and pull them
on any device, auto-backup phone photos, and stream media. Everything stays private: devices
talk over an encrypted [Tailscale](https://tailscale.com) mesh, with **nothing exposed to the
public internet** and no router port-forwarding.

This isn't custom software — it assembles proven, free tools so it *just works* and stays
reliable on modest/old hardware.

## 👉 Start here: [SETUP.md](SETUP.md)

Follow it in order — **Acer first** (the home base), then MacBook, then phone.

## What's in this folder

| File | What it's for |
|------|---------------|
| [SETUP.md](SETUP.md) | The full step-by-step guide for all three devices + verification |
| [mitanshi-setup.ps1](mitanshi-setup.ps1) | Run **once** on the Acer (as Administrator) to install & configure everything |
| `docker-compose.yml` + `.env.example` | **Optional** Nextcloud upgrade path — only if the Acer is beefy (≈8 GB+ RAM) and you want a Google-Drive-style web UI |

## How it works (1-minute version)

```
   Tailscale private mesh (encrypted, over the internet, no open ports)
   ┌───────────────┬──────────────────┬───────────────────┐
 Acer (home base)  MacBook            Phone
 • central C:\Data • mounts the drive • browses the drive
 • Jellyfin server • streams media    • auto-backs-up photos + streams
```

- **Tailscale** — links all your devices into one private network, wherever they are.
- **`C:\Data` shared over SMB** — the central drive (built into Windows; light on old laptops).
- **Jellyfin** — media streaming with real apps for phone/laptop/TV.
- **PhotoSync** (phone) — automatic camera-roll backup into `C:\Data\Photos`.

## ⚠️ One thing you must not skip: backups

Your data will live in **one place** — the Acer's disk. If it fails, everything is lost.
[SETUP.md → Part 4](SETUP.md#part-4--protect-your-data-important) sets up a nightly mirror to a
cheap USB drive. Do it.

## Keep the Acer reachable

Leave it **plugged in** and powered on. The setup stops it from sleeping (screen can still turn
off, lid can stay closed). If it's shut down or fully drained, remote access just pauses until
it's back on.

---

<sub>*MITANSHI — dedicated to Mitanshi.*</sub>
