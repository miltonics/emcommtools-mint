#!/bin/bash
# tests/run-test-suite.sh — post-install validation for emcommtools-mint
# Tests that key tools are installed, services are present, and state is valid.

PASS=0
FAIL=0
WARN=0
SKIP=0
STATE=/etc/hamradio/state

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

pass() { echo -e "${GREEN}  PASS${NC}  $1"; ((PASS++)); }
fail() { echo -e "${RED}  FAIL${NC}  $1"; ((FAIL++)); }
warn() { echo -e "${YELLOW}  WARN${NC}  $1"; ((WARN++)); }
skip() { echo -e "${YELLOW}  SKIP${NC}  $1"; ((SKIP++)); }

# On a machine whose kernel leaves out the extra modules (GitHub's test
# machines), CI sets ET_TEST_NO_KERNEL_EXTRAS=1 so missing kernel modules
# are warnings there. On a real laptop they stay failures.
kernel_extra_missing() {
  if [ -n "$ET_TEST_NO_KERNEL_EXTRAS" ]; then warn "$1 (expected: this kernel has no extra modules)"; else fail "$1"; fi
}

section() {
  echo ""
  echo "── $1 ──────────────────────────────────────"
}

# ── Optional extras ──────────────────────────────────────────────────────────
# install-basic.sh leaves some roles out. An extra counts as installed when
# any file its role puts in place is there; then all of its checks run below,
# and a missing piece is a real failure. When none of its files are there,
# its checks are skipped (SKIP), not failed.
# ET_TEST_ALL_EXTRAS=1 treats every extra as installed (CI does a full install).
section "Optional extras"

EXTRA_USER="${SUDO_USER:-$USER}"
EXTRA_HOME="$(getent passwd "$EXTRA_USER" | cut -d: -f6)"
declare -A HAS

extra() {   # extra TAG FILE...
  local tag=$1 f; shift
  HAS[$tag]=0
  if [ -n "$ET_TEST_ALL_EXTRAS" ]; then
    HAS[$tag]=1
  else
    for f in "$@"; do
      if [ -e "$f" ]; then HAS[$tag]=1; break; fi
    done
  fi
  if [ "${HAS[$tag]}" = 1 ]; then
    echo "  INFO  $tag installed, checked below"
  else
    skip "$tag not installed (optional; add it with: ansible-playbook site.yml -K --tags $tag)"
  fi
}
has() { [ "${HAS[$1]}" = 1 ]; }

extra direwolf  /etc/systemd/system/direwolf.service /etc/hamradio/direwolf/direwolf.conf
extra fldigi    /usr/bin/fldigi /usr/bin/flrig
extra qttermtcp /usr/local/bin/QtTermTCP /usr/local/bin/et-qttermtcp
extra fcclookup /usr/local/bin/fcc-lookup /opt/fcc-lookup/FCC_Lookup.py
extra wwv       /usr/local/bin/et-wwv /usr/local/sbin/et-wwv-sync /etc/sudoers.d/hamradio-wwv
extra modem73   /usr/local/bin/modem73 /usr/local/bin/et-modem73 /etc/systemd/system/modem73@.service /etc/sudoers.d/hamradio-modem73
extra lora      "$EXTRA_HOME/.local/bin/rnodeconf" /etc/udev/rules.d/76-et-lora.rules /usr/local/bin/et-rnode-flash-heltec-v4 /usr/local/bin/et-rnode-flash-rak4631
extra reticulum "$EXTRA_HOME/.local/bin/lxmd" "$EXTRA_HOME/.local/bin/nomadnet" "$EXTRA_HOME/.local/bin/partyline" /usr/local/bin/et-reticulum /usr/local/bin/et-meshchat /usr/local/bin/et-partyline-server

# ── Binaries ─────────────────────────────────────────────────────────────────
section "Binaries"

check_bin() {
  if command -v "$1" >/dev/null 2>&1 || [ -x "/usr/local/bin/$1" ]; then
    pass "$1 found"
  else
    fail "$1 not found"
  fi
}

check_bin js8call
check_bin wsjtx
check_bin rigctld
check_bin pat
check_bin paracon
check_bin voacapl
check_bin sdrpp
check_bin mercury
check_bin jq
check_bin linbpq
has direwolf  && check_bin direwolf
has fldigi    && { check_bin fldigi; check_bin flrig; }
has qttermtcp && check_bin QtTermTCP
has wwv       && check_bin et-wwv
if has fcclookup; then
  check_bin fcc-lookup
  if /usr/bin/python3 -c 'import ast, sys, tkinter; ast.parse(open(sys.argv[1], encoding="utf-8").read())' /opt/fcc-lookup/FCC_Lookup.py 2>/dev/null; then
    pass "FCC Lookup program file and its window toolkit are in place"
  else
    fail "FCC Lookup can't start (rerun the playbook with --tags fcclookup)"
  fi
fi
has modem73   && check_bin modem73

if command -v js8call >/dev/null 2>&1 || [ -x "/usr/local/bin/js8call" ]; then
  pass "js8call executable"
else
  fail "js8call not executable"
fi

# ── et-* commands ─────────────────────────────────────────────────────────────
section "et-* Commands"

ET_CMDS="et-user et-radio et-mode et-info et-time et-trusdx et-winlink et-uv-pro et-kill-bt start-mercury et-bbs-server et-paracon"
has qttermtcp && ET_CMDS="$ET_CMDS et-qttermtcp"
has lora      && ET_CMDS="$ET_CMDS et-rnode-flash-heltec-v4 et-rnode-flash-rak4631"
has reticulum && ET_CMDS="$ET_CMDS et-reticulum et-partyline-server et-meshchat"
has modem73   && ET_CMDS="$ET_CMDS et-modem73"
for cmd in $ET_CMDS; do
  if [ -x "/usr/local/bin/$cmd" ]; then
    pass "$cmd installed"
  else
    fail "$cmd missing"
  fi
done

# ── State file ────────────────────────────────────────────────────────────────
section "State File (/etc/hamradio/state)"

if [ -f "$STATE" ]; then
  pass "state file exists"
else
  fail "state file missing — run et-user"
fi

source "$STATE" 2>/dev/null

if [ -n "$CALLSIGN" ] && [ "$CALLSIGN" != "N0CALL" ]; then
  pass "CALLSIGN set: $CALLSIGN"
else
  warn "CALLSIGN not set or still placeholder — run et-user"
fi

if [ -n "$GRIDSQUARE" ] && [ "$GRIDSQUARE" != "AA00aa" ]; then
  pass "GRIDSQUARE set: $GRIDSQUARE"
else
  warn "GRIDSQUARE not set or still placeholder — run et-user"
fi

if [ -n "$OPERATOR_NAME" ]; then
  pass "OPERATOR_NAME set: $OPERATOR_NAME"
else
  warn "OPERATOR_NAME not set — run et-user"
fi

RADIO_VAL=$(grep "^RADIO=" "$STATE" 2>/dev/null | cut -d= -f2- | tr -d '"')
if [ -n "$RADIO_VAL" ] && [ "$RADIO_VAL" != "none" ]; then
  pass "RADIO set: $RADIO_VAL"
else
  warn "RADIO not set — run et-radio"
fi

RADIO_PORT_VAL=$(grep "^RADIO_PORT=" "$STATE" 2>/dev/null | cut -d= -f2 | tr -d '"')
if [ -n "$RADIO_PORT_VAL" ] && [ "$RADIO_PORT_VAL" != "none" ]; then
  pass "RADIO_PORT set: $RADIO_PORT_VAL"
else
  warn "RADIO_PORT not set — run et-radio"
fi

# ── Config files ──────────────────────────────────────────────────────────────
section "Config Files"

RADIO_USER="${SUDO_USER:-$USER}"
RADIO_HOME="/home/$RADIO_USER"

check_config() {
  if [ -f "$1" ]; then
    pass "$2 config exists"
  else
    warn "$2 config missing: $1"
  fi
}

check_config "$RADIO_HOME/.config/JS8Call.ini"        "JS8Call"
# JS8Call and WSJT-X only read [Configuration]; anywhere else is ignored
check_ini_section() {
  if [ -f "$1" ] && awk '/^\[/ { on = ($0 == "[Configuration]") } on && /^MyCall=/ { ok = 1 } END { exit !ok }' "$1"; then
    pass "$2 callsign is where $2 reads it"
  else
    warn "$2 has no callsign setting in the [Configuration] part of $1"
  fi
}
check_ini_section "$RADIO_HOME/.config/JS8Call.ini" "JS8Call"
check_ini_section "$RADIO_HOME/.config/WSJT-X.ini" "WSJT-X"
check_config "$RADIO_HOME/.config/WSJT-X.ini"          "WSJT-X"
has direwolf && check_config "/etc/hamradio/direwolf/direwolf.conf"    "Direwolf"
check_config "$RADIO_HOME/linbpq/bpq32.cfg"           "LinBPQ"
check_config "$RADIO_HOME/.config/pat/config.json"    "Pat"
check_config "$RADIO_HOME/.config/paracon/paracon.cfg" "Paracon"

# ── ~/radio (Start Radio / Stop Radio) ────────────────────────────────────────
section "Start Radio / Stop Radio"

for f in start_radio.sh stop_radio.sh; do
  if [ -x "$RADIO_HOME/radio/$f" ] && bash -n "$RADIO_HOME/radio/$f"; then
    pass "~/radio/$f ready"
  else
    fail "~/radio/$f missing or broken (add it with: ansible-playbook site.yml -K --tags radioicons)"
  fi
done
if [ -x "$RADIO_HOME/radio/js8-tracker/venv/bin/python3" ]; then
  pass "JS8-tracker set up"
else
  fail "JS8-tracker not set up in ~/radio/js8-tracker"
fi
# JS8-tracker's own check covers all three tools; ldd shows the decoder can start
TRACKER="$RADIO_HOME/radio/js8-tracker"
if [ -f "$TRACKER/setup_sdr.py" ]; then
  if [ -x "$TRACKER/sdr_tools/js8" ] && ! ldd "$TRACKER/sdr_tools/js8" 2>&1 | grep -q "not found" &&
     (cd "$TRACKER" && PYTHONDONTWRITEBYTECODE=1 venv/bin/python -c 'import sys, sdr; sys.exit(1 if sdr.missing_tools() else 0)' 2>/dev/null); then
    pass "JS8-tracker's online SDR decoder ready (listening is off until you switch it on)"
  elif [ -n "$ET_TEST_ALL_EXTRAS" ]; then
    fail "JS8-tracker's online SDR decoder missing"
  else
    warn "JS8-tracker's online SDR decoder missing (add it with: ansible-playbook site.yml -K --tags radioicons)"
  fi
fi
SPOTTER=$(find "$RADIO_HOME/radio" -maxdepth 4 -name js8spotter.py 2>/dev/null | head -1)
if [ -n "$SPOTTER" ]; then
  pass "JS8Spotter found: $SPOTTER"
else
  warn "JS8Spotter not found under ~/radio (Start Radio skips it)"
fi

# ── Systemd services ──────────────────────────────────────────────────────────
section "Systemd Services"

check_service() {
  if systemctl list-unit-files "$1" 2>/dev/null | grep -q "$1"; then
    pass "$1 unit present"
  else
    fail "$1 unit missing"
  fi
}

has direwolf && check_service direwolf.service
check_service linbpq.service
check_service ardopc.service
check_service mercury.service
check_service trusdx.service

# ── Winlink (Pat) ─────────────────────────────────────────────────────────────
section "Winlink (Pat)"

PAT_CFG="$RADIO_HOME/.config/pat/config.json"
if [ -f /var/lib/hamradio/pat-config.base.json ] && jq -e . /var/lib/hamradio/pat-config.base.json >/dev/null 2>&1; then
  pass "stock Pat config present and valid"
else
  fail "stock Pat config missing or invalid — re-run with --tags pat"
fi
if [ -f "$PAT_CFG" ]; then
  if jq -e . "$PAT_CFG" >/dev/null 2>&1; then
    pass "Pat config is valid JSON"
  else
    fail "Pat config is not valid JSON: $PAT_CFG"
  fi
  PAT_CALL=$(jq -r .mycall "$PAT_CFG" 2>/dev/null)
  if [ -n "$PAT_CALL" ] && [ "$PAT_CALL" != "N0CALL" ]; then
    pass "Pat callsign set: $PAT_CALL"
  else
    warn "Pat callsign still placeholder — run et-user, then et-winlink config"
  fi
  if jq -e '.ax25_linux.port and .varahf.addr' "$PAT_CFG" >/dev/null 2>&1; then
    pass "Pat config has current AX.25 and Mercury (varahf) settings"
  else
    warn "Pat config is in the old layout — run: et-winlink config"
  fi
fi
if command -v pat >/dev/null 2>&1; then
  pass "pat version: $(pat version 2>/dev/null | head -1)"
fi

# ── Mercury HF modem ──────────────────────────────────────────────────────────
section "Mercury HF modem"

if /usr/local/bin/mercury -V >/dev/null 2>&1; then
  pass "mercury runs: $(/usr/local/bin/mercury -V 2>/dev/null | sed 's/\x1b\[[0-9;]*m//g' | tail -1)"
else
  fail "mercury does not run — re-run with --tags mercury"
fi

# ── et-wwv (clock from WWV) ──────────────────────────────────────────────────
section "et-wwv"

if has wwv; then
  if /usr/local/bin/et-wwv -f /usr/local/src/et-wwv/sample/wwv-capture.wav 2>/dev/null | grep -q "candidate_count=2"; then
    pass "et-wwv finds both minute tones in its sample recording"
  else
    fail "et-wwv sample check failed — re-run with --tags wwv"
  fi
  [ -x /usr/local/sbin/et-wwv-sync ] && pass "et-wwv-sync installed" || fail "et-wwv-sync missing — re-run with --tags wwv"
  [ -f /etc/sudoers.d/hamradio-wwv ] && pass "sudo rule for et-wwv-sync installed" || fail "sudo rule for et-wwv-sync missing — re-run with --tags wwv"
else
  echo "  (not installed, skipped)"
fi

# ── modem73 (HF modem for Reticulum) ─────────────────────────────────────────
section "modem73"

if has modem73; then
  if /usr/local/bin/modem73 --help 2>&1 | grep -q -- "--control-port"; then
    pass "modem73 runs"
  else
    fail "modem73 does not run — re-run with --tags modem73"
  fi
  [ -f /etc/systemd/system/modem73@.service ] && pass "modem73@ service installed" || fail "modem73@.service missing — re-run with --tags modem73"
  [ -f /etc/sudoers.d/hamradio-modem73 ] && pass "sudo rule for the modem73 service installed" || fail "sudo rule for modem73 missing — re-run with --tags modem73"
  [ -f "$RADIO_HOME/.reticulum/interfaces/Modem73Interface.py" ] && pass "Reticulum Modem73Interface installed" || fail "Modem73Interface.py missing in ~/.reticulum/interfaces — re-run with --tags modem73"
  [ -f "$RADIO_HOME/.reticulum/config.blueprint.modem73-only-node" ] && pass "modem73 Reticulum blueprint installed" || fail "modem73 blueprint missing — re-run with --tags modem73"
else
  echo "  (not installed, skipped)"
fi

# ── LoRa / RNode ──────────────────────────────────────────────────────────────
section "LoRa / RNode"

LORA_HOME="$(getent passwd "${SUDO_USER:-$USER}" | cut -d: -f6)"
if has lora; then
  if [ -x "$LORA_HOME/.local/bin/rnodeconf" ]; then
    pass "rnodeconf installed: $("$LORA_HOME/.local/bin/rnsd" --version 2>/dev/null)"
  else
    fail "rnodeconf missing — re-run with --tags lora"
  fi
  [ -f /etc/udev/rules.d/76-et-lora.rules ] && pass "LoRa udev rule present" || fail "LoRa udev rule missing"
  FW_COUNT=$(ls "$LORA_HOME"/.config/rnodeconf/update/*/rnode_firmware_*.zip 2>/dev/null | wc -l)
  if [ "$FW_COUNT" -ge 2 ]; then
    pass "offline RNode firmware cached ($FW_COUNT files)"
  else
    fail "offline RNode firmware missing — re-run with --tags lora"
  fi
  if [ -e /dev/et-lora ]; then
    pass "LoRa board detected at /dev/et-lora"
  else
    warn "No LoRa board plugged in (/dev/et-lora) — plug in a Heltec V4 to test"
  fi
else
  echo "  (not installed, skipped)"
fi
if has reticulum; then
  for app in lxmd nomadnet partyline partyline-server; do
    if [ -x "$LORA_HOME/.local/bin/$app" ]; then
      pass "$app installed"
    else
      fail "$app missing — re-run with --tags reticulum"
    fi
  done
  ls /opt/meshchat/ReticulumMeshChat-*.AppImage >/dev/null 2>&1 && pass "MeshChat AppImage present" || fail "MeshChat missing — re-run with --tags reticulum"
else
  echo "  (not installed, skipped)"
fi

# ── UV-PRO Bluetooth packet ───────────────────────────────────────────────────
section "UV-PRO Bluetooth packet"

for b in bluetoothctl rfcomm kissattach kissparms axcall expect; do
  if command -v "$b" >/dev/null 2>&1 || [ -x "/usr/sbin/$b" ]; then
    pass "$b found"
  else
    fail "$b not found — re-run with --tags uvpro"
  fi
done

for mod in ax25 mkiss rfcomm; do
  if modinfo "$mod" >/dev/null 2>&1; then
    pass "kernel module available: $mod"
  else
    kernel_extra_missing "kernel module missing: $mod (install linux-modules-extra-$(uname -r))"
  fi
done

if systemctl is-active --quiet bluetooth 2>/dev/null; then
  pass "bluetooth service running"
else
  warn "bluetooth service not running — sudo systemctl start bluetooth"
fi

# timeout: with no Bluetooth adapter, bluetoothctl can wait forever for one
if timeout 5 bluetoothctl show 2>/dev/null | grep -q "Controller"; then
  pass "Bluetooth adapter present"
else
  warn "no Bluetooth adapter seen (check: rfkill list)"
fi

if [ -f /etc/sudoers.d/hamradio-uvpro ]; then
  pass "sudo rules for rfcomm/kissattach installed"
else
  fail "sudo rules for rfcomm/kissattach missing — re-run with --tags uvpro"
fi

if [ -f /etc/ax25/axports ] && [ "$(stat -c %G /etc/ax25/axports)" = "$RADIO_USER" ]; then
  pass "/etc/ax25/axports writable by $RADIO_USER"
else
  warn "/etc/ax25/axports not owned by group $RADIO_USER — re-run with --tags uvpro"
fi

UVPRO_CONF="$RADIO_HOME/.config/hamradio/uvpro.conf"
if [ -f "$UVPRO_CONF" ] && grep -q "^UVPRO_MAC=..:" "$UVPRO_CONF"; then
  pass "UV-PRO paired address saved: $(grep ^UVPRO_MAC= "$UVPRO_CONF" | cut -d= -f2)"
else
  warn "UV-PRO not paired yet — run: et-uv-pro pair"
fi

# ── Audio ─────────────────────────────────────────────────────────────────────
section "Audio"

if aplay -l 2>/dev/null | grep -qi "loopback"; then
  pass "ALSA loopback device present"
else
  kernel_extra_missing "ALSA loopback not found — check audio role"
fi

if lsmod | grep -q snd_aloop; then
  pass "snd_aloop kernel module loaded"
else
  warn "snd_aloop not loaded — may need reboot"
fi

if command -v pw-cli >/dev/null 2>&1; then
  pass "PipeWire present"
else
  warn "PipeWire not found"
fi

# ── Hamlib ────────────────────────────────────────────────────────────────────
section "Hamlib"

if rigctld --version >/dev/null 2>&1; then
  pass "rigctld runs"
else
  fail "rigctld failed to run"
fi

# Test with dummy rig (model 1) — use port 4533 to avoid conflicting with live rigctld@4532
rigctld -m 1 -t 4533 >/dev/null 2>&1 &
RIGPID=$!
sleep 1
if kill -0 $RIGPID 2>/dev/null; then
  pass "rigctld dummy rig starts"
  kill $RIGPID 2>/dev/null
else
  fail "rigctld dummy rig failed to start"
fi

# ── QMX+ specific ─────────────────────────────────────────────────────────────
section "QMX+ (plug in to test)"

if grep -q 'ID_MM_DEVICE_IGNORE' /etc/udev/rules.d/99-hamradio.rules 2>/dev/null; then
  pass "ModemManager is told to leave the QMX alone"
else
  fail "ModemManager can upset the QMX's radio control (fix with: ansible-playbook site.yml -K --tags base)"
fi

if lsusb 2>/dev/null | grep -qi "0483:a34c\|0483:a34f\|QRP Labs\|QMX"; then
  pass "QMX+ detected on USB"
  if [ -e /dev/ttyQMX ]; then
    pass "QMX+ serial port present: /dev/ttyQMX is $(readlink -f /dev/ttyQMX)"
  else
    warn "QMX+ USB detected but no /dev/ttyQMX — unplug and replug it, then check udev rules"
  fi
else
  warn "QMX+ not detected — plug in to test USB detection"
fi

# ── truSDX specific ───────────────────────────────────────────────────────────
section "truSDX (plug in to test)"

if lsusb 2>/dev/null | grep -qi "1a86:7523\|CH340\|CH341"; then
  pass "truSDX CH340/CH341 USB chip detected"
  if ls /dev/ttyUSB* 2>/dev/null | head -1 | grep -q ttyUSB; then
    pass "truSDX serial port present"
  else
    warn "CH340 detected but no ttyUSB — check udev/driver"
  fi
else
  warn "truSDX not detected — plug in to test USB detection"
fi

# ── User groups ───────────────────────────────────────────────────────────────
section "User Groups"

RADIO_USER="${SUDO_USER:-$USER}"
for grp in dialout audio plugdev; do
  if id "$RADIO_USER" 2>/dev/null | grep -q "$grp"; then
    pass "$RADIO_USER in group: $grp"
  else
    fail "$RADIO_USER not in group: $grp — may need relogin"
  fi
done

# ── Summary ───────────────────────────────────────────────────────────────────
echo ""
echo "════════════════════════════════════════════"
echo " Results: ${PASS} passed  ${WARN} warnings  ${FAIL} failed  ${SKIP} skipped"
echo "════════════════════════════════════════════"
echo ""

if [ "$FAIL" -gt 0 ]; then
  echo "Some tests failed. Review output above and re-run the playbook."
  exit 1
elif [ "$WARN" -gt 0 ]; then
  echo "All critical tests passed. Review warnings above."
  [ "$SKIP" -gt 0 ] && echo "Skipped: optional extras that are not installed (see the Optional extras section)."
  exit 0
else
  echo "All tests passed. System ready."
  exit 0
fi
