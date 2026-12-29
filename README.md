# Ham Radio Mint Setup

A re-deployable Ansible-based installer for ham radio digital communications
software on **Linux Mint 21.x / 22.x** (or Ubuntu 22.04/24.04).

Functionally equivalent to [EmComm Tools Community](https://community.emcommtools.com/)
but targeting Mint instead of Ubuntu 22.10, and adding support for the
[(tr)uSDX transceiver](https://github.com/miltonics/truSDX-Linux).

---

## Quick Start

### 1. Fresh Mint install — first time

```bash
git clone https://github.com/miltonics/emcommtools-mint.git
cd emcommtools-mint

# No pre-editing needed — run the bootstrap directly.
# Your callsign, grid, and Winlink password are set interactively by et-user
# after the install completes.
chmod +x bootstrap.sh
./bootstrap.sh
```

After the playbook finishes:

1. Log out and back in so group changes (dialout, audio, plugdev) take effect.
2. Run `et-user` to set your callsign, grid and Winlink password.
3. Plug in the radio and run `et-radio`.
4. Click **Start Radio** on the desktop. It works for any username.

### 2. Re-deploying to a new machine

```bash
git clone https://github.com/miltonics/emcommtools-mint.git
cd emcommtools-mint
./bootstrap.sh
```

No editing needed: callsign, grid and Winlink password are not in git. Run
`et-user` after the install (or restore them with `et-user-restore` from an
`et-user-backup` made on the old machine).

### 3. Adding a single role to an existing install

```bash
ansible-playbook site.yml --tags trusdx -K
ansible-playbook site.yml --tags pat -K
```

### 4. Dry run (check what would change, don't apply)

```bash
ansible-playbook site.yml --check -K
```

---

## Configuration

**`group_vars/all.yml`** controls install options — you don't need to edit it for a standard install. Your callsign, grid, and Winlink password are set at runtime by `et-user`.

Key options worth reviewing:

| Variable | Description | Default |
|---|---|---|
| `js8call_install_method` | `"appimage"` (fast) or `"build"` (fixes dark-mode glitches) | `appimage` |
| `trusdx_install` | Install the (tr)uSDX driver | `true` |
| `audio_use_pipewire_virtuals` | Create PipeWire virtual radio sink/source | `true` |
| `sdrpp_install_method` | `"ppa"` (actually the GitHub release .deb) or `"build"` (not scripted yet) | `ppa` |
| `offline_map_state` | US state for offline Navit map (e.g. `WA`) | empty |
| `vara_install` | Install WINE+VARA (manual license required) | `false` |

---

## Daily Use — the et-* Commands

These are the only commands you need to operate:

| Command | What it does |
|---|---|
| `et-user` | Set callsign, grid square, name, Winlink password |
| `et-radio` | Select radio model, auto-detect USB port and audio card |
| `et-mode` | Choose operating mode (JS8Call, WSJT-X, Winlink, APRS, etc.) |
| `et-winlink` | Point Pat (Winlink) at UV-PRO, Mercury, ARDOP, packet or telnet |
| `et-uv-pro` | Pair / connect the BTECH UV-PRO over Bluetooth |
| `et-paracon` | Packet BBS client (UV-PRO or Direwolf) |
| `et-bbs-server` | Your own packet node and BBS (LinBPQ) |
| `et-info` | Show current system status (callsign, radio, mode, CAT) |
| `et-time` | Show GPS/NTP time sync status |
| `et-modem73 <mode>` | Run the modem73 HF modem (KISS on TCP 8001) on the radio from et-radio. Modes: reliability, balanced, fast, faster, fastest |
| `et-wwv-sync` | Set the clock's seconds from the WWV minute tone (et-mode 16; radio on AM) |
| `et-audio` | List available audio devices |
| `et-trusdx` | Start/stop/status the (tr)uSDX driver service |
| `et-user-backup` | Back up all ham radio configs and Winlink mail |
| `et-user-restore` | Restore from a backup |

### Typical session

```bash
et-radio       # select your radio (only needed when changing radios)
et-mode        # pick JS8Call, Winlink, APRS, etc.
et-info        # confirm everything is connected
```

---

## Supported Radios

### Full CAT control (Tier 1)

| Radio | Interface |
|---|---|
| Yaesu FT-817ND / FT-818ND | DigiRig Mobile + Yaesu FT-8xx cables |
| Yaesu FT-857D / FT-897D | DigiRig Mobile + Yaesu FT-8xx cables |
| Yaesu FT-991A | USB cable |
| Icom IC-705 | USB cable |
| Icom IC-7100 | USB cable |

### Most features (Tier 2)

| Radio | Interface |
|---|---|
| Icom IC-7200 / IC-7300 | USB cable |
| Elecraft KX2 | DigiRig + Elecraft KX cables |
| QRP Labs QMX | USB cable (JS8Call, HF only) |
| Lab599 TX-500MP | DigiRig TX-500 config |
| Xiegu G90 | DigiRig + G90 cables |
| BG2FX FX-4CR | USB |

### truSDX (this project adds)

| Radio | Interface |
|---|---|
| (tr)uSDX / uSDX | USB (CH340/CH341), full driver via trusdx service |

### VHF/UHF audio-only

| Radio | Interface |
|---|---|
| Quansheng UV-K5 Pro | Audio interface via headphone/mic jack; use with Direwolf for APRS/packet |

### Dumb radios (audio only)

Any radio with DigiRig Mobile or DigiRig Lite. No CAT — set freq/mode on radio manually.

---

## Operating Modes

| Mode | What runs |
|---|---|
| JS8Call | JS8Call (auto-configured callsign, grid, CAT + audio) |
| WSJT-X (FT8 / FT4) | WSJT-X (auto-configured callsign, grid, CAT + audio) |
| Fldigi | fldigi (+ flmsg, flamp) |
| APRS Client | Direwolf TNC → YAAC |
| BBS Client | UV-PRO (through LinBPQ) or Direwolf TNC → Paracon |
| BBS Server | UV-PRO Bluetooth or Direwolf TNC → LinBPQ node |
| Chat | Direwolf TNC → Chattervox |
| APRS Digipeater | Direwolf (SSID -4) |
| Packet Digipeater | Direwolf (SSID -2) |
| Winlink VHF/UHF | Direwolf TNC → Pat |
| Winlink HF ARDOP | ardopc modem → Pat |
| Winlink HF Mercury | Mercury modem → Pat (VARA-style TNC) |
| Winlink UV-PRO | UV-PRO Bluetooth KISS TNC → kernel AX.25 → Pat |

---

## Software Installed

| Package | Source |
|---|---|
| Direwolf | apt |
| Hamlib / rigctld | apt |
| WSJT-X | apt |
| JS8Call (improved) | GitHub release AppImage or build from source |
| fldigi / flmsg / flamp | apt |
| Pat (Winlink) | GitHub release |
| ardopc | ardopcf (pflarue) GitHub release |
| Mercury | Rhizomatica, built from source |
| LinBPQ | G8BPQ, built from source (github.com/g8bpq/linbpq) |
| Paracon | GitHub release (.pyz zipapp, no deb) |
| Chattervox | npm |
| YAAC | ka2ddo.org |
| SDR++ | GitHub release .deb (AlexandreRouma/SDRPlusPlus, Ubuntu Noble build) |
| VOACAP (voacapl) | Built from source (github.com/jawatson/voacapl) |
| Kiwix | kiwix-tools static binary from download.kiwix.org |
| truSDX driver | Git clone of miltonics/truSDX-Linux (main branch), Python venv |
| ET API (used by et-predict / et-aircraft) | GitHub release .jar (thetechprepper/et-api-java) |
| et-predict app | GitHub release .deb (thetechprepper/et-predict-app) |
| et-aircraft app | GitHub release .deb (thetechprepper/et-aircraft-app) |
| dump1090 | Built from source (thetechprepper/dump1090 fork) |
| ETC scripts and data (et-voacap etc.) | Raw files from the ETC R7 repo at a pinned commit |

---

## Project Structure

```
hamradio-mint-setup/
├── bootstrap.sh          # Run this on a fresh Mint install
├── site.yml              # Master Ansible playbook
├── group_vars/all.yml    # YOUR SETTINGS — edit before first run
├── roles/
│   ├── base/             # apt update, groups, udev rules
│   ├── audio/            # ALSA loopback + PipeWire virtual devices
│   ├── hamlib/           # rigctld + systemd service template
│   ├── direwolf/         # AX.25 TNC
│   ├── ardop/            # HF soundcard modem
│   ├── wsjtx/            # WSJT-X
│   ├── js8call/          # JS8Call
│   ├── fldigi/           # fldigi + flmsg + flamp
│   ├── pat/              # Winlink client + et-winlink
│   ├── uvpro/            # BTECH UV-PRO Bluetooth KISS TNC (et-uv-pro)
│   ├── linbpq/           # Packet node + BBS (et-bbs-server)
│   ├── paracon/          # Packet BBS client (et-paracon)
│   ├── qttermtcp/        # Packet/Mercury BBS client 2 (et-qttermtcp)
│   ├── lora/             # Heltec V4 / RAK4631: /dev/et-lora, rns, et-rnode-flash-*
│   ├── reticulum/        # lxmd, NomadNet, MeshChat, Partyline, et-reticulum
│   ├── modem73/          # modem73 HF modem, et-modem73, Reticulum interface
│   ├── wwv/              # et-wwv: set the clock from the WWV minute tone
│   ├── mercury/          # Mercury HF modem
│   ├── chattervox/       # AX.25 chat
│   ├── yaac/             # APRS client
│   ├── sdrpp/            # SDR++
│   ├── voacap/           # Propagation prediction
│   ├── kiwix/            # Offline content
│   ├── fcclookup/        # FCC Lookup: offline callsign lookup, US and Canada
│   ├── trusdx/           # (tr)uSDX driver
│   ├── glue/             # et-user, et-radio, et-mode, et-info, etc.
│   └── radioicons/       # ~/radio: Start/Stop Radio, JS8-tracker, JS8Spotter (adds only what is missing)
└── docs/
    └── ARDOP_NOTES.md    # Kernel tuning notes for ARDOP
```

---

## Differences from EmComm Tools Community

| Feature | ETC | This project |
|---|---|---|
| Base OS | Ubuntu 22.10 (frozen) | Mint 21.x/22.x (LTS-based, updatable) |
| truSDX support | Dumb radio only | Full driver with CAT emulation |
| Deployment | Cubic ISO build (hour+) | `git clone && ./bootstrap.sh` |
| Re-deployment | Rebuild ISO | Re-run playbook |
| GUI | Conky desktop widget | Conky desktop widget + `et-info` CLI |
| VARA | Experimental add-on | Same (unsupported, manual) |
| Offline maps | Navit (US states) | Planned (see TODO) |

---

## TODO

- [ ] Navit offline maps (US state selection) not yet automated
- [ ] VARA FM/HF Wine integration not automated (manual, same as ETC)
- [x] BTECH UV-PRO Bluetooth TNC (`et-uv-pro`, see docs/GUIDE.md); needs on-air test
- [x] Mercury HF modem + Pat (`et-winlink mercury`); needs on-air test
- [x] Packet BBS client (Paracon) and own node/BBS (LinBPQ, built 64-bit from source), UV-PRO or Direwolf; needs on-air test
- [ ] Radio picker for Start Radio (roles/launcher is disabled; roles/radioicons never changes existing scripts)
- [ ] Direwolf MYCALL and PTT are not yet written by et-mode (sound card packet modes)
- [x] `et-predict` ported (HF propagation map, see docs/GUIDE.md)
- [x] `et-aircraft` ported (RTL-SDR aircraft tracker, see docs/GUIDE.md)
- [ ] Offline map tiles for et-predict (mbtileserver on port 1982, US/world .mbtiles from ETC)
- [ ] Fix ansible_env deprecation in group_vars/all.yml before Ansible 2.24
- [ ] SDR++ `build` method not yet scripted (use PPA for now)
- [ ] GPS chrony integration needs testing with real hardware
- [ ] Other Bluetooth TNC radios (VR-N76, TH-D74) not yet implemented (no hardware to test; low priority)

### Catch up with ETC R7 (2026.11.26.R7)

Decision: stay on Mercury v1.9.25 (latest upstream). ETC R7 ships 1.9.22,
which cannot connect to 1.9.25, so Mercury links to stock R7 stations
will not work until ETC updates.

Broken now:
- [x] `linbpq_html_url` in group_vars/all.yml pointed at cantab.net (HTTP 403); now uses the copy in the ETC R7 GitHub release (PR #2)
- [x] et-mode offers QtTermTCP (option 6) but no role installs it; now the `qttermtcp` role installs the 32-bit binary from the R7 GitHub release

New roles:
- [x] `reticulum` role: rnsd 1.6.0 (lora role), lxmd, MeshChat, NomadNet, `et-reticulum` (start a shared instance)
- [x] `et-rnode-flash-heltec-v4` (offline RNode flashing; also RAK4631) and Heltec V4 plug-and-play: `lora` role
- [x] Heltec V4 udev rule: ETC's `76-et-lora.rules` (USB 303a:1001, makes `/dev/et-lora`); LilyGO line disabled because it shares the truSDX's USB id
- [x] Partyline voice app and `et-partyline-server`
- [ ] `xara` role (Winlink HF/FM modem, 0.1.x) with `winlink-xara-hf` and `winlink-xara-fm` in et-mode and et-winlink; include R7's VOX workaround
- [x] `et-wwv` and a `time-wwv` et-mode entry (sync clock from WWV/WWVH, off-grid time source): `wwv` role, et-mode 16
- [x] modem73 (TTP fork) and `et-modem73`, with Reticulum support: `modem73` role, `modem73@<mode>` service
- [x] modem73 as a Reticulum interface in `et-reticulum` (modem73-only-node blueprint)
- [ ] Mercury as a Reticulum interface in `et-reticulum`

Parity fixes:
- [x] Mercury HF in QtTermTCP (BBS client 2): `et-qttermtcp mercury`
- [x] base role: disable the `algif_aead` kernel module (CVE-2026-31431)
- [x] linbpq: set retry count to 10 on the 1200 baud packet port (`RETRIES=10` already in et-bbs-server)
- [x] et-user-backup: add `~/.local/share/JS8Call/` (ALL.TXT, DIRECTED.TXT, inbox.db3)
- [x] et-user-backup: add `~/.reticulum`, `~/.lxmd`, `~/.reticulum-meshchat`, `~/.nomadnetwork`, `~/.config/partyline`
- [ ] Refresh offline data sets (FCC, SSN, Winlink RMS) to the November 2026 versions
- [ ] Canadian callsign lookup (R7 data set and et-api)
- [ ] Offline reference docs added in R7: 2025 NIFOG, NWS FTPmail, Reticulum 1.6.0 manual, Heltec V4 datasheet
- [ ] Optional: `mercury-stats` 0.2.2 (in R7's scripts, not its release notes)
- [ ] Man pages for et-* commands (R7 added them for et-mode, et-radio, et-user, et-user-backup, et-user-restore, et-reticulum, et-index)
- [ ] `et-index` (list and rebuild offline indices), once Kiwix/offline reference is in the basic install

Already covered (no work needed): Pat 1.0.0 (the pat role installs the latest
release), `winlink-mercury` and `winlink-telnet` modes (et-mode 13 and 15),
R7's Bluetooth TNC fixes (the uvpro role is separate code).

Not porting (appliance polish Mint already covers): Thunderbird, VLC, Min
browser, screen brightness/dark mode defaults, branding, et-user-app GUI.
Artemis was removed upstream.

---

## License

MIT. See LICENSE file. Ham radio software included by this installer retains
its own respective licenses.
