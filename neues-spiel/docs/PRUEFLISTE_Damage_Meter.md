# Prüfliste Damage-Meter (PRD_Damage_Meter, 06.12.2026)

Branch `feat/damage-meter` (nicht gepusht, nicht gemergt). Alle 8 Etappen plus zwei Nachbesserungen sind umgesetzt; `tools/check.ps1` grün (nur die zwei bekannten Stab-Tests in `test_reference_builds.gd` rot, wie vorher). Details je Etappe: `docs/migration/NOTES.md` (Abschnitte „Damage-Meter Etappe 1–8“), Haken in `docs/migration/PLAN.md`.

**Godot-Editor:** Er war während der Arbeit offen. Bitte bei der Frage „neu laden“ zustimmen (geändert u. a. `dungeon_world.tscn`, `boss_arena.tscn`, `settings_window.tscn`, `pause_menu.tscn`, beide Ergebnisbildschirme, `theme.tres`, `project.godot`).

## 1. Im Spiel prüfen

### Live-Meter
1. Dungeon starten: Oben rechts (unter der Lebens-/EXP-Leiste) steht das Meter „Schaden“, vor dem ersten Treffer mit Hinweistext.
2. Mit Feuerball, dann Karten Feuerwelle und Flammenmantel: je eine Zeile, nach DPS sortiert, mit DPS, Gesamt und Anteil. Eine spät gewählte Karte springt nicht sofort nach oben (Anlaufzeit 10 s).
3. **T** blendet ein/aus, ebenso das ✕. Nach Spielneustart bleiben Sichtbarkeit und Position erhalten.
4. Ziehen an der Kopfzeile verschiebt; über den Bildschirmrand hinaus geht nicht; nach Ändern von Fenster- oder UI-Größe bleibt es im Bild.
5. Rechtsklick auf die Kopfzeile: Menü „Position zurücksetzen“ / „Ausblenden“ – erscheint es an der Maus (auch im Fenstermodus und bei UI 130 %)? Einstellungen → Darstellung → „Position zurücksetzen“.
6. Boss-Kampf (alle vier Bosse, auch Übungsziel im Debug): Meter zählt; **ein Klick oder Ziehen auf dem Meter feuert keinen Zauber.** Der System-Mauszeiger ist im Boss-Kampf versteckt – stört das beim Verschieben?
7. Debug-Build: In der Editor-Ausgabe darf während Dungeon und Boss-Kampf keine Warnung `DAMAGE_METER_UNATTRIBUTED` erscheinen, und im Meter keine Zeile „Sonstiges“. Wenn doch: Meldung kopieren, dann ist eine Trefferstelle noch ohne Quelle.

### Auswertung
8. Ergebnisbildschirm (Sieg, Niederlage, Aufgeben) in Dungeon und Boss-Kampf: Knopf **„Schaden anzeigen“** öffnet die Schadensauswertung. Die Zahlen passen zum Live-Meter.
9. Pausenmenü (Esc) → „Schaden anzeigen“: Stand des laufenden Kampfes. Esc schließt zuerst nur die Auswertung, ein zweites Esc spielt weiter.
10. Reiter **Schaden**: Spalten sortierbar (Klick auf Kopf), Quellen mit mehreren Teilen aufklappbar (Feuerball → Direkttreffer, Explosion, Brand, Splitter …). Karten zeigen ihre Stufe/Wandlung. Bei UI 130 % gibt es einen waagrechten Scrollbalken – ok?
11. Reiter **Verlauf**: geglättete DPS-Linien (Mittel über 10 s), eigene gut unterscheidbare Linienfarben, Kartenwahlen als senkrechte Striche, Hover zeigt Werte. Weitere Linien unter dem Diagramm zuschaltbar.
12. Reiter **Karten**: alle gewählten Karten mit Zeit, Seltenheit, Stufe; Verschmelzungen und Wandlungen markiert.
13. Reiter **Heilung**: Heilung je Quelle (Lebensraub, Regeneration, …) mit Summe und HPS, Absorb der Barriere.
14. „Mehr in der Enzyklopädie“ im Auswertungsfenster öffnet die Seite „Schadensstatistik“ (nicht im Pausenmenü und nicht vor dem Abholen der Boss-Beute, weil die Enzyklopädie die Szene verlässt).
15. „Nochmal“ beginnt bei 0.

### Regeln-Fenster / Enzyklopädie
16. Regeln-Fenster (Esc → Dungeon-Regeln): Seite „Schadensstatistik“ mit Erklärung und vier „i“-Begriffen (DPS seit Erhalt, Effektiver Schaden, Overkill, Absorb). Enzyklopädie: eigenes Kapitel, Taste T unter „Erste Schritte“.

## 2. Von Claude Code entschieden (bitte bestätigen oder ändern)

- **Zuordnung:** Brand, Splitter, Widerhall, Funkenkette, Nachzucken usw. zählen beim auslösenden Zauber als Teil. Eigene Zeilen: Feuertod, Scherbenregen, Funkenseelen, Phönixasche, Relikte (z. B. Herz des Vulkans), jedes Kunstwerk, Todesfunke, Gewitterzelle. Der Zweitzauber zählt in der Zeile seines Zaubers. Vollständige Tabelle: PRD Anhang A.
- **Nicht gezählt:** das Zerreißen der Deathknight-Kette beim Blinken (kein Spielerschaden im eigentlichen Sinn); Treffer mit 0 Schaden; die Balancing-Simulation.
- **Kills im Boss-Kampf:** Schildträger, Seelen, Boss und Übungsziel sind Kills; Kettenglied, Käfig, Anker nicht.
- **Takte:** Nur Brand-artiger Schaden (Brand, Pfützen, Boden) ist ein „Takt“ und nie kritisch; Strahl-Takte zählen als Treffer, damit ihre Krits sichtbar sind.
- **Gnadenstoß:** eigener Teil „Gnadenstoß“ mit dem genommenen Restleben und dem Kill.
- **Heilung:** nur tatsächlich wiederhergestelltes Leben; Überfluss in die Barriere ist keine Heilung.
- **Aktive Zeit:** Relikte, Kunstwerke und Regeln gelten ab Laufbeginn; Karten ab Wahl; eine Verschmelzung beendet die Zeit ihrer Teile. Anlaufzeit 10 s gilt auch für „DPS Lauf“.
- **Meter:** 520 px breit (die Namen passen ganz; längere bekommen einen Tooltip), Standardplatz oben rechts unter den Leisten; Position/Sichtbarkeit in eigenem Abschnitt der Einstellungen (der Knopf „Standard“ verschiebt das Meter nicht); am Laufende bleibt das Meter mit den Endzahlen stehen.
- **Auswertung:** vier Reiter; kurze Spaltenköpfe („DPS Lauf“, „Max.“, „Ø“) mit vollem Begriff im Tooltip; „Treffer“ zählt Treffer und Takte; Diagramm mit eigener Linienpalette statt Akzentfarben (sonst wäre fast alles orange).
- **CHANGELOG:** Eintrag unter 0.1.8.

## 3. Offene Fragen an Daniel

1. Soll das Live-Meter am Laufende ausgeblendet werden (heute bleibt es unter dem Ergebnisbildschirm stehen)? Wäre eine Zeile.
2. Im Boss-Kampf ist die Seite „Schadensstatistik“ während des Kampfes nicht erreichbar (Boss-Regeln zeigen nur Mechaniken) – ok?
3. Im Debug-Build kann das Dev-Panel (H) oben rechts das Meter überdecken – egal?

## 4. Bekannte Lücken in den Tests

- Kein Test schickt jeden echten Start-Zauber, jedes Runenwort und jedes Kunstwerk durch Dungeon und Arena und prüft „Sonstiges = 0“ – deshalb Punkt 7 oben.
- „Nochmal“ ist über zwei neu gebaute Welten getestet, nicht über den echten Neustart in `main.gd`; ohne Boss-Variante.
- Platzbudget: `boss_arena.gd` 978/1000 Zeilen (20 öffentliche Funktionen), `dungeon_world.gd` 966/1000.
