# TENNILO Score – Release-Checkliste

Bei jeder neuen Version vor dem Push auf main:

- [ ] Bedienungsänderungen, neue Funktionen und Fehlerkorrekturen prüfen.
- [ ] Versionslogbuch DE/EN in `Shared/AppExtras.swift` aktualisieren.
- [ ] Watch-Kurzanleitung DE/EN in `Shared/AppExtras.swift` aktualisieren; auch bei unverändertem Ablauf Versionsstand prüfen.
- [ ] Beide A4-PDFs (ohne Bilder) in `iPhone/DemoResources/` auf die aktuelle Version bringen:
  - `TENNILO-Score-Kurzanleitung-A4.pdf`
  - `TENNILO-Score-Quick-Start-Guide-A4.pdf`
- [ ] PDF-Inhalt und zweiseitiges A4-Layout visuell prüfen; beide Sprachen fachlich abgleichen.
- [ ] Dieselben PDFs in `tennis-schiri/tennilo-website` unter `public/assets/` übernehmen; Downloads auf DE/EN-Score-Seiten aktuell halten. Dateiprüfsummen müssen übereinstimmen.
- [ ] Versions- und Buildnummer aller iPhone-/Watch-Targets prüfen.
- [ ] Relevante Tests durchführen; Push auf main startet Xcode Cloud.
- [ ] Buildstatus und TestFlight-Verfügbarkeit prüfen, sobald verfügbar.
- [ ] Website manuell bereitstellen: https://github.com/tennis-schiri/tennilo-website/actions/workflows/deploy.yml

Stand der Kurzanleitungen: 0.4.9, 20.12.2026.

Keine separaten App- und Website-Anleitungsstände pflegen.

## Geplante Funktion (zukünftiger Build)

- [ ] iPhone Duo integrieren; Funktionsumfang und Zielbuild noch festlegen. Nicht Bestandteil von 0.4.9.
