#!/bin/bash
# install-basic.sh: lean radio-laptop install on top of Linux Mint
#
# Installs: base system, audio, hamlib, JS8Call, WSJT-X, Pat (Winlink)
#           with ARDOP and Mercury HF modems, BTECH UV-PRO Bluetooth
#           packet (et-uv-pro), packet BBS client (Paracon) and your own
#           node/BBS (LinBPQ), truSDX driver, et-* commands,
#           et-predict (offline HF propagation map, VOACAP), and
#           et-aircraft (RTL-SDR aircraft tracker), plus SDR++,
#           the conky status widget, and the ~/radio folder with
#           Start/Stop Radio desktop icons.
# Skips:    chattervox, APRS, Kiwix.
# Never writes the scripts inside ~/radio (start_radio.sh, stop_radio.sh,
# js8-tracker, JS8Spotter): copy those from your working laptop.
#
# Usage:  ./install-basic.sh

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec "$SCRIPT_DIR/bootstrap.sh" \
  --tags "base,audio,hamlib,ardop,mercury,wsjtx,js8call,pat,uvpro,linbpq,paracon,voacap,predict,aircraft,sdrpp,trusdx,glue,radioicons,conky" "$@"
