# emcommtools-mint

Ansible playbook to set up a full emcomm ham radio station on Linux Mint 22 (Ubuntu Noble base).
Forked from thetechprepper/emcomm-tools-os-community but being reimplemented cleanly for Mint 22.
GitHub: https://github.com/miltonics/emcommtools-mint

## Station
- Operator: Milton KE8SWO, EN82
- Radios: QRP Labs QMX+ (hamlib model 2052, /dev/ttyQMX), truSDX, BTECH UV-PRO (Bluetooth KISS TNC)
- Radio laptop: Dell Latitude 5420
- OS: Linux Mint 22 Cinnamon, Ubuntu Noble base

## Current Status
Playbook runs clean: ok=92, failed=0, ignored=1 (chattervox — abandoned upstream)
CAT control working: rigctld@2052 confirmed at 7.078 MHz

Nov 2026: added roles uvpro (et-uv-pro) and mercury, and et-winlink in the pat role.
Sandbox-tested (roles run clean, Pat drives Mercury's TNC, keying via rigctld).
NOT yet tested on real hardware: Bluetooth pairing/rfcomm, on-air packet, on-air Mercury.

The launcher role is disabled in site.yml on purpose. The radioicons role adds
start_radio.sh, stop_radio.sh, js8-tracker and JS8Spotter to ~/radio only when they
are missing. It must never change ones that exist.
~/radio/js8-tracker (its own git repo) is open for work: edit and commit there as asked.
Still ask before touching the start_radio.sh, stop_radio.sh or JS8Spotter on a laptop, and leave the
launcher role disabled.

## Reimplementation Order
1. et-* commands (et-user, et-radio, et-mode, et-info, et-time) — DONE
2. conky desktop widget — IN PROGRESS
3. fldigi suite
4. JS8Call-improved
5. xara (Winlink HF/FM soundcard modem, added in ETC R7)
6. ETC R7 catch-up: see the "Catch up with ETC R7" TODO in README.md
7. Remaining roles TBD

## Pinned decisions
- Mercury stays at the latest upstream (v1.9.25), even though ETC R7 ships
  1.9.22 and the two cannot connect. Do not downgrade to match ETC.

## Key Files
- site.yml — master playbook
- group_vars/all.yml — all variables
- roles/glue/templates/et-radio.j2 — radio selection, rigctld startup
- roles/glue/templates/et-mode.j2 — operating mode switcher
- roles/hamlib/ — rigctld service + wrapper script
- roles/pat/templates/et-winlink.j2 — points Pat at uvpro/mercury/ardop/packet/telnet
- roles/uvpro/templates/et-uv-pro.j2 — UV-PRO Bluetooth pair/connect
- roles/mercury/templates/start-mercury.j2 — builds Mercury settings from state
- tests/run-test-suite.sh — post-install validation

## Run Commands
- Full install: ansible-playbook site.yml -K
- Test: sudo tests/run-test-suite.sh
- Tags: ansible-playbook site.yml --tags js8call -K

## Rules for Claude
- One role or one et-* script at a time
- Always check against original ETC for feature parity before marking done
- Test with ansible-playbook --check before applying changes
- Commit after each working change
- Never break the clean playbook run
