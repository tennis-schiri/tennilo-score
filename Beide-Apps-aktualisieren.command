#!/bin/bash
cd "$(dirname "$0")" || exit 1
printf '\nTENNILO Score 0.4.3 - lokale Entwicklerinstallation (kein TestFlight-Upload)\n'
/usr/bin/xcrun python3 Tools/install_pair.py
status=$?
if [ "$status" -ne 0 ]; then
  printf '\nInstallation nicht vollstaendig bestaetigt. Bitte die obige Fehlermeldung sichern.\n'
fi
read -r -p 'Enter zum Schliessen...' _
exit "$status"
