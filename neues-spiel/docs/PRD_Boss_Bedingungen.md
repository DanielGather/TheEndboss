# PRD: Bosse mit einer Stufe und Bedingungen

Stand: 16.12.2026. Status: entschieden (Abschnitt 8), alle vier Etappen fertig, Daniels Spieltest steht aus.

## 1. Ziel

Die Bosse sind zu leicht. Jeder Boss hat künftig genau eine, deutlich schwerere Grundform statt vier Stufen. Vor dem Kampf kann man Bedingungen zuschalten; jede macht den Kampf schwerer und die Beute besser.

Von Daniel entschieden (16.12.2026):

- keine Boss-Stufen mehr, dafür zuschaltbare Bedingungen mit mehr Beute
- ein Kampf mit passender Ausrüstung dauert 2 bis 3 Minuten
- Berufungspunkte, Rasterzeilen und der übrige Fortschritt hängen an der Zahl der Bedingungen beim besten Sieg

## 2. Ausgangslage (Simulation vom 16.12.2026, 40 Kämpfe je Feld, Stufe 1)

| Figur | Warlock | Deathknight | Seelenhirte |
|---|---|---|---|
| Viel gegrindet | 30 %, 32 s | 5 %, 77 s | 0 % |
| Mittleres Gear | 98 %, 30 s | 18 %, 88 s | 0 % |
| Deathknight-Gear | 100 %, 11 s | 100 %, 46 s | 100 %, 43 s |
| Endgear | 100 %, 11 s | 100 %, 53 s | 100 %, 46 s |

Siegquote und mittlere Kampfdauer. Die simulierte Figur spielt nach festen Annahmen, vermutlich schlechter als Daniel.

## 3. Grundform

Zielwerte je Boss ohne Bedingung, gemessen mit `tools/measure_ladder.gd` (40 Kämpfe):

| Boss | Referenzfigur | Siegquote | Kampfdauer (Median) |
|---|---|---|---|
| Warlock | Viel gegrindet | 40 bis 70 % | 120 bis 180 s |
| Deathknight | Mittleres Gear | 40 bis 70 % | 120 bis 180 s |
| Seelenhirte | Deathknight-Gear | 40 bis 70 % | 120 bis 180 s |
| Archivar | Endgear | 40 bis 70 % | 120 bis 180 s |

- Gestellt werden Leben und Schaden. Beim Warlock heißt das vermutlich viel mehr Leben, aber weniger Schaden je Treffer: Die Referenzfigur stirbt heute schon nach rund 30 s.
- Das Leben ist fest. Wer stärker ausgerüstet wiederkommt, gewinnt schneller; dafür gibt es die Bedingungen.
- Phasen, Schilde und Pausen bleiben, wie sie sind. Ausnahme (Entscheidung von Daniel, Etappe 4): Das Schild des Deathknight sinkt von 120 auf 90. Mit 120 entschied fast nur der Flächenzauber, und die Ziele waren mit Leben und Schaden allein nicht zu erreichen.

Stand nach Etappe 4 (40 Kämpfe, `tests/domain/balancing/test_boss_base_form_targets.gd` prüft die Ziele):

| Boss | Zielstärke | Leben | Siegquote | Kampfdauer (Median) |
|---|---|---|---|---|
| Warlock | 215 | 350 | 48 % | 140 s |
| Deathknight | 385 | 400 | 55 % | 128 s |
| Seelenhirte | 630 | 2000 | 60 % | 148 s |
| Archivar | 900 | 500 | 48 % | 123 s |

- Die Heilung bei Fehlschuss zählt in Prozent des Lebens. Beim Warlock sinkt sie von 2 auf 0,5 %, damit ein Fehlschuss etwa gleich viel heilt wie vorher.
- Leben und Geschosse des Archivars wachsen nicht mehr mit der Ausrüstung. Über Sieg oder Niederlage entscheiden bei ihm vor allem die tödlichen Mechaniken: Mehr als rund 50 % Siege schafft die simulierte Figur mit keinem Leben und keinem Schaden.

## 4. Bedingungen

Die sechs vorhandenen Boss-Affixe (`boss_affixes.tres`) werden zu Bedingungen. Man wählt sie im Detailfenster der Boss-Auswahl, beliebig kombiniert.

| Bedingung | Wirkung | Beute | Boss |
|---|---|---|---|
| Gepanzert | +40 % Leben | +20 % | alle |
| Wütend | +25 % Schaden | +20 % | alle |
| Hastig | 15 % schneller | +20 % | alle |
| Seelenkälte | Regeneration und Lebensraub halbiert | +15 % | alle außer Seelenhirte (seine Grundform halbiert schon) |
| Ungeduldig | ab 150 s jede Sekunde +2 % Schaden | +15 % | alle |
| Zäh | verfehlte Feuerbälle heilen den Boss doppelt | +10 % | Warlock, Deathknight (nur sie heilen sich so) |

„Ungeduldig“ beginnt heute nach 90 s. Bei 2 bis 3 Minuten Kampf wäre das fast immer aktiv, darum 150 s.

## 5. Beute

- **Prozent:** Die Prozente der aktiven Bedingungen werden addiert. Sie erhöhen die Menge der Boss-Materialien und die Chance auf Rune und Unikat.
- **Zahl der Bedingungen:** Sie ersetzt die alte Stufe und bringt dieselbe Auswahl wie bisher.

| Aktive Bedingungen | entspricht Stufe | Item-Auswahl |
|---|---|---|
| 0 | 1 | wie Stufe 1 |
| 1 | 2 | 1 Karte mehr |
| 2 | 3 | 1 Karte mehr, bessere Qualität |
| 3 oder mehr | 4 | 2 Karten mehr, bessere Qualität |

Ab der vierten Bedingung steigen nur noch die Prozente.

## 6. Fortschritt

Gespeichert wird weiter `highest_cleared_tier`, berechnet als 1 + Zahl der Bedingungen, höchstens 4. Dadurch bleiben ohne Migration gültig:

- vorhandene Siege und Berufungspunkte (niemand verliert etwas)
- Rasterzeilen (`required_tiers` 1 und 4, also ohne und mit 3 Bedingungen)
- Runenstufe, Schwarzglut, Unikate und die Mengen der Werkbank

Geändert wird nur, was „Stufe“ anzeigt: Boss-Auswahl, Boss-Info, Beute-Info, Berufungen, Raster-Hinweis, Enzyklopädie und Regeln-Fenster. Die Dungeon-Stufen bleiben.

Beim Archivar zählt ein Sieg heute fest als Stufe 1, und seine Schwarzglut hat eine eigene Menge (`untiered_boss_quantity`). Mit Bedingungen gibt er bis zu 4 Berufungspunkte statt 1. Seine Schwarzglut-Menge bleibt.

## 7. Etappen

Je Etappe: Tests zuerst, `tools/check.ps1`, Commit, Bericht, Stopp bis „weiter“.

1. **Bedingungen in der Rechnung:** Kampfwerte und Beute aus einer Auswahl von Bedingungen statt aus der Stufe. Prüfung: 0 bis 3 Bedingungen geben dieselbe Auswahl wie die alten Stufen 1 bis 4.
2. **Boss-Auswahl:** Stufenwahl durch Bedingungen ersetzen, Beute-Bonus und Zielstärke live anzeigen. Prüfung: Bedienung per Maus und Tastatur, Screenshots.
3. **Texte:** Boss-Info, Regeln-Fenster, Enzyklopädie, Berufungen, Raster-Hinweis. Prüfung: kein Text nennt noch eine Boss-Stufe.
4. **Werte:** Grundform je Boss auf die Ziele aus Abschnitt 3 stellen, Zielstärken anpassen. Prüfung: Simulation mit 40 Kämpfen je Boss.

Die Budget-Grenzen aus Regel 13 bleiben unberührt.

## 8. Entscheidungen (Daniel, 16.12.2026)

1. **Referenzfiguren:** wie in Abschnitt 3.
2. **Freischaltung:** Alle Bedingungen sind nach dem ersten Sieg über den Boss frei. Man darf direkt mit drei oder mehr kämpfen.
3. **Beute-Prozente:** Sie wirken auf Materialmenge, Runen- und Unikat-Chance.
4. **Archivar:** Er gibt bis zu 4 Berufungspunkte.
