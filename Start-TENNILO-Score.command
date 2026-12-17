#!/bin/bash
cd "$(dirname "$0")" || exit 1
printf '\nTENNILO Score 0.4.3 (49) – TestFlight-Projekt vorbereiten\n\n'
fail() { echo "$*"; read -r -p "Enter zum Beenden..." _; exit 1; }
version="$(/usr/bin/xcodebuild -version 2>/dev/null | /usr/bin/awk 'NR==1 {print $2}')"
major="${version%%.*}"
[[ "$major" =~ ^[0-9]+$ ]] && [[ "$major" -ge 26 ]] || fail "Bitte Xcode 26 oder neuer installieren und einmal öffnen (ggf. in Xcode > Settings > Locations auswählen)."
for sdk in iphoneos watchos; do
  sdk_version="$(/usr/bin/xcrun --sdk "$sdk" --show-sdk-version 2>/dev/null)"
  sdk_major="${sdk_version%%.*}"
  [[ "$sdk_major" =~ ^[0-9]+$ ]] && [[ "$sdk_major" -ge 26 ]] || fail "SDK $sdk 26 oder neuer fehlt. In Xcode unter Settings > Components/Platforms nachinstallieren."
  echo "$sdk: $sdk_version"
done
actual="$(/usr/bin/shasum -a 256 iPhone/DemoResources/index.html | /usr/bin/awk '{print $1}')"
[[ "$actual" == "f71b19373e6047a12c75012f8355b62d82c2fd7c5847caa66d94ecedecf979af" ]] || fail "Die mitgelieferte Demo ist unvollständig. ZIP neu entpacken."
/usr/bin/plutil -lint Shared/PrivacyInfo.xcprivacy TENNILOScoreNative.xcodeproj/project.pbxproj || fail "Projektdateien fehlerhaft."
echo "Projekt wird in Xcode geöffnet. Es wird nichts installiert oder hochgeladen."
open TENNILOScoreNative.xcodeproj || fail "Xcode-Projekt konnte nicht geöffnet werden."
