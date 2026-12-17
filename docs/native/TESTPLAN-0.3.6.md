# 0.3.6 (Build 45) – Installer: Watch-Icon in Assets.car

- Fehler aus 0.3.5: separate Icon-PNGs wurden zwingend vorausgesetzt, obwohl Xcode Icons auch ausschließlich in Assets.car ablegt.
- Masterdatei, SHA-256, Asset-Name ScoreWatchIconV035, Bundle-IDs, Layout und Matchlogik unverändert.
- Neuer Prüfpfad: assetutil --info (zuerst watchOS-SDK), exakter Icon-Name, AssetType Icon Image, plausible quadratische Pixelgröße. Kein Ersatz durch ein beliebiges Image-Set. Prüft den eingebetteten, signierten Watch-Build. Wenn lose Icon-PNGs existieren, bleibt deren Pixelvergleich Pflicht. Wenn ausschließlich CAR-Icon-Einträge vorhanden sind, ist nur die Struktur und nicht der Bildinhalt verifiziert. Kein Nachweis = Abbruch vor Installation.
- Diagnose: verification-summary.json, CAR-Report und SHA-256, Original-Master, optional Pixelreport. Fehlermeldung unterscheidet Abbruch vor und nach Installationsbeginn.
- Automatisierte Python-Tests simulieren CAR-only-Installation auf beiden Geräten, falsche Namen/Typen/Dimensionen, unlesbaren Katalog, fehlendes Icon, abweichende Pixel und Versionsabgleich. Kein echter macOS/Xcode-Build in dieser Umgebung.
- Praxistest: Beide-Apps-aktualisieren.command; auf Erfolgszeile 0.3.6/45 achten. Launcher-Icon visuell prüfen; bei erneutem Fehlschlag watch-icon-assets.json und verification-summary.json aus dem neuen Diagnoseordner sichern, keine App löschen.
