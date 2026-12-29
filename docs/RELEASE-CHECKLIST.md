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

Stand der Kurzanleitungen: 1.0, 29.12.2026 (Release Candidate).

Konkrete 1.0-Abnahme und vorbereitete App-Store-Texte: [RELEASE-1.0.md](RELEASE-1.0.md).

Keine separaten App- und Website-Anleitungsstände pflegen.

## Geplante Funktion (zukünftiger Build)

- [ ] iPhone Duo integrieren; Funktionsumfang und Zielbuild noch festlegen. Nicht Bestandteil des Release Candidate 1.0.
