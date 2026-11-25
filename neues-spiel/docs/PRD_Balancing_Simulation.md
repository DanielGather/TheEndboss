# PRD – Balancing-Simulation: Echte Erfolgswahrscheinlichkeit je Referenzfigur (Godot 4)

**Projekt:** TheEndboss – Godot 4.7 (GDScript)
**Bereich:** Ein neuer Dev-Reiter in der Navigation (nur im Debug-Build sichtbar), der für feste Referenzfiguren (kein Gear, mittleres Gear, Endgear) echte Kampfsimulationen durchrechnet – keine Schätzformel wie bisher, sondern den tatsächlichen Kampfablauf, viele Male mit unterschiedlichem Zufall, und daraus eine echte Erfolgsquote in % für jeden Dungeon und jeden Boss (jede Stufe). Läuft komplett lokal in Godot, ohne KI/API-Aufrufe und ohne laufende Kosten.
**Verhältnis zu `PRD_Balancing_Leiter.md`:** Ergänzt dieses PRD, ersetzt es nicht. Die bestehende Bewertung (Power ÷ Zielstärke, TTK, HTD) bleibt für die Dungeon-Auswahl und die Boss-Auswahl im Spiel selbst (schnell, keine Simulation nötig). Die neue Simulation ist ein zusätzliches, genaueres Dev-Werkzeug für genau die Fragen, die die Schätzformel nicht beantworten kann.
**Stand:** 17.11.2026

---

## 0. Warum das nötig ist

Die bestehende Bewertung (`RecommendedPower.rate`, siehe `tier_assessment.gd`) ist eine einzige Division: Spieler-Power ÷ Zielstärke des Inhalts, mit vier Schwellen. Boss-Affixe gehen nur über ein geschätztes `power_weight` ein. Das sagt „angemessen“ oder „leicht“, aber nicht, *wie* wahrscheinlich ein Sieg ist – und es hätte den zu starken Passivbaum (siehe `PRD_Balancing_Leiter_Haertung.md`) nicht zuverlässig aufgedeckt, weil die Formel selbst nicht prüft, ob ein Kampf mit dieser Power tatsächlich zu schaffen ist.

Daniel will einen belastbaren Anhaltspunkt: Mit keinem Gear, mit mittlerem Gear, mit vollem Endgear (alle Passivknoten, 1–2 Kunstwerke, Ausrüstung voll aufgewertet) – wie wahrscheinlich ist ein Sieg gegen jeden Boss und jede Dungeon-Stufe? Das soll bei jedem neuen Feature (neuer Boss, neue Affixe, neuer Passivknoten, neues Kunstwerk) sofort neu durchgerechnet werden können, per Knopfdruck, ohne dass Daniel selbst 15 Minuten spielen muss, um es zu merken.

---

## 1. Grundprinzip: Die echte Boss-Logik wiederverwenden, nicht nachbauen

**Wichtig, bitte zuerst verstehen:** Die Boss-Mechaniken stehen bereits als reine `domain/`-Logik ohne Node (`WarlockBossState`, `DeathknightState`, `SoulShepherdState`, `BossMoverState`, die jeweiligen `*Attacks`-Klassen). Das ist nach Projektregel 5 genau so gebaut, dass sie ohne Szene, ohne Rendering, ohne echten Frame-Loop der Engine laufen können – sie bekommen `delta`, Spielerposition, Spielerprofil als Parameter und geben Schaden/Zustand zurück.

**Die Simulation baut deshalb keine zweite, vereinfachte Nachbildung der Bosse.** Das wäre ein Wartungsalptraum (zwei Implementierungen, die auseinanderlaufen können) und würde Projektregel 1 widersprechen. Stattdessen:

- Ein neuer `BossSimulationRunner` (`src/domain/balancing/`) treibt denselben `WarlockBossState`/`DeathknightState`/`SoulShepherdState` headless an: fester Zeitschritt (z. B. 50 ms), `RandomNumberGenerator` mit explizitem Seed statt `randf()` aus der Engine, eine einfache **Spieler-Entscheidungslogik** (siehe 2.2) statt echter Mauseingabe.
- Für Dungeons entsprechend: Der `DungeonDirector`/die Gegner-Resolver-Logik wird ebenfalls headless durchlaufen, mit simuliertem Spielerschaden/-leben statt echtem Input.
- Jede neue Boss- oder Dungeon-Mechanik, die künftig gebaut wird, muss (wie bisher nach Regel 5) als reine `domain/`-Klasse ohne Node vorliegen – das ist jetzt zusätzlich **Voraussetzung dafür, dass sie überhaupt simulierbar ist.** Das gehört in die Checkliste `LEITFADEN_Neuer_Boss.md` (Abschnitt 7).

## 2. Was simuliert wird

### 2.1 Referenzfiguren (drei feste Punkte, plus die Zwischenwerte aus der Dev-Tabelle)

Ergänze `balancing_ladder.tres` um die drei von Daniel genannten Referenzpunkte (zusätzlich zu den bestehenden, nicht als Ersatz – „Frisch“ kann z. B. identisch mit „Kein Gear“ sein, oder beide bleiben getrennt, falls „Kein Gear“ auch 0 Passivpunkte bedeutet, während „Frisch“ schon ein paar hat):

| Referenzfigur | Ausrüstung | Qualität/Upgrade | Passivbaum | Kunstwerke | Talente |
|---|---|---|---|---|---|
| **Kein Gear** | keine | – | 0 Punkte | keine | keine |
| **Mittleres Gear** | ein vollständiges mittleres Set (z. B. Warlock-Set, Normal-Qualität, Upgrade-Level 1–2) | mittel | so viele Punkte, wie laut `PRD_Balancing_Leiter_Haertung.md` Abschnitt 4.1 nach einer „mittleren“ Spielzeit realistisch sind | keine oder 1 einfaches | ein, zwei freigeschaltete Ränge |
| **Endgear** | bestes verfügbares Set, Qualität Meisterwerk/Kunstwerk, voll aufgewertet | maximal | **alle** Passivknoten (voller Baum) | 1–2 der stärksten Kunstwerk-Effekte | alle freigeschalteten Ränge und Optionen, bestmögliche Wahl |

Die genauen Ausrüstungs-/Knotenlisten für „Mittleres Gear“ und „Endgear“ legt Claude Code als Vorschlag an (analog zu den bestehenden `ReferenceCharacterDef`-Einträgen), Daniel prüft und passt sie bei Bedarf an – das ist keine Entscheidung, die Claude Code allein trifft, weil sie direkt bestimmt, was „Endgame“ heißt.

### 2.2 Vereinfachte, aber realistische Spieler-Entscheidungslogik für die Simulation

Da die Simulation „sehr detailliert“ sein soll (Daniels Wunsch), approximiert sie echtes Spielverhalten, statt nur DPS linear anzuwenden:

- **Angriff:** Die simulierte Figur feuert den Feuerball mit seiner tatsächlichen Abklingzeit auf den Boss (oder das nächste gültige Ziel, analog zur echten Zielwahl der Waffe), sobald er bereit ist. Crit-Würfe laufen über den geseedeten RNG mit der echten `crit_chance`/`crit_damage`.
- **Ausweichen/Positionierung:** Volle Positionssimulation (Daniels Wunsch nach „sehr detailliert“) ist aufwendig. Pragmatischer Mittelweg, mit Claude Code abzustimmen: Statt echter 2D-Bewegung bekommt jede Boss-Mechanik, die eine Fläche/einen Angriff ausweichbar macht, eine **Ausweich-Erfolgschance** als Parameter der Simulation (z. B. „durchschnittlicher Spieler weicht Grabfeldern zu 85 % aus, Knochengefängnis zu 60 %“ – Startwerte von Daniel, später aus echten Spieldaten/Playtests kalibrierbar). Das ist deutlich genauer als reine DPS-Rechnung, aber ohne die Positions-/Pixel-Logik der echten Arena nachzubauen.
- **Blink:** Wird genutzt, sobald verfügbar und eine Mechanik aktiv ist, die er abwenden kann (z. B. Knochengefängnis), mit einer Erfolgschance analog zum Ausweichen.
- **Lebensraub/Regeneration:** Laufen exakt wie im echten Kampf aus den Endwerten.

Diese Annahmen (Ausweich-Chancen je Mechanik-Typ) stehen in einer eigenen Config (`SimulationAssumptionsConfig`, `.tres`, Projektregel 8) – keine Magic Numbers im Code, jede Zahl mit `##`-Kommentar und Herleitung, genau wie die bestehenden `estimated_dps_factor`-Werte der Talente (PRD Balancing-Leiter 5.1).

### 2.3 Ablauf einer Simulation

1. Referenzfigur → Endwerte (bestehende Rechnung, `ReferenceCharacterCalc`/`CharacterStats`).
2. Für N Durchläufe (Startwert 500–1000, konfigurierbar, einstellbar im Dev-Panel): Boss-/Dungeon-Zustand mit neuem Seed erzeugen, headless in festen Zeitschritten laufen lassen, bis Sieg, Niederlage oder ein Zeitlimit (z. B. 10 Minuten Kampfzeit = gewertet als Niederlage/Abbruch, damit die Simulation nie endlos läuft).
3. Ergebnis je Durchlauf: Sieg/Niederlage, Kampfdauer, verbleibendes Spielerleben bei Sieg.
4. Aggregiert über alle Durchläufe: **Erfolgsquote in %**, Median/Mittelwert/Streubreite der Kampfdauer, Median des verbleibenden Lebens bei Sieg (zeigt, wie knapp die Siege waren).

### 2.4 Dungeons

Analog, aber mit dem `DungeonDirector`/Gegner-Resolver statt einem einzelnen Boss-Zustand: simulierte Figur gegen den tatsächlichen Gegner-Spawn-Zeitplan der gewählten Stufe, bis Lauf-Ende (Zeitlimit des Dungeons) oder Tod. Ergebnis: Überlebensquote bis zum Ende, erreichte Zeit bei Niederlage.

---

## 3. Neuer Dev-Reiter in der Navigation

- Neuer Navigationspunkt (nur `OS.is_debug_build()`, wie die bestehenden Dev-Funktionen, Regel 10), z. B. „Simulation“.
- Tabelle: Zeilen = Referenzfiguren (Kein Gear, Mittleres Gear, Endgear, plus die bestehenden aus `balancing_ladder.tres`), Spalten = jeder Dungeon (je Stufe) und jeder Boss (je Stufe, inkl. Affix-Kombination der Stufe).
- Zelle: Erfolgsquote in % (farbig gestaffelt wie die bestehende Bewertung), bei Bossen zusätzlich Median-Kampfdauer und Median-Restleben.
- Ein Knopf „Neu berechnen“ pro Zelle oder für die ganze Tabelle, da eine volle Simulation (viele Referenzfiguren × viele Inhalte × viele Durchläufe) ein paar Sekunden bis wenige Minuten dauern kann – das läuft synchron oder in einem Hintergrund-Thread, mit Fortschrittsanzeige, damit die UI nicht einfriert.
- Zahl der Durchläufe (N) und der Zeitschritt sind in `SimulationAssumptionsConfig` einstellbar.

## 4. Kein Token-/API-Bedarf

Alles läuft als normale Godot/GDScript-Berechnung auf Daniels eigenem Rechner, exakt wie der Rest des Spiels. Es gibt keinen Netzwerkaufruf, keine KI-Anfrage, keine laufenden Kosten – die „Rechenkosten“ sind reine CPU-Zeit beim Drücken von „Neu berechnen“.

---

## 5. Etappen

| # | Inhalt | Prüfung |
|---|---|---|
| 1 | `SimulationAssumptionsConfig` (.tres): Ausweich-Chancen je Mechanik-Typ, N Durchläufe, Zeitschritt, Zeitlimit | Test: `validate()` |
| 2 | `BossSimulationRunner`: treibt `WarlockBossState` headless mit geseedetem RNG und der vereinfachten Entscheidungslogik (2.2) an, ein Durchlauf → ein Ergebnis | Tests mit festem Seed: reproduzierbares Ergebnis |
| 3 | Dasselbe für `DeathknightState` und `SoulShepherdState` | Tests je Boss |
| 4 | Aggregation über N Durchläufe (Erfolgsquote, Median-Dauer, Median-Restleben) | Tests mit bekannten Eingaben |
| 5 | `DungeonSimulationRunner` analog für Dungeons | Tests |
| 6 | Referenzfiguren „Kein Gear“, „Mittleres Gear“, „Endgear“ in `balancing_ladder.tres` (Vorschlag von Claude Code, Freigabe von Daniel) | – |
| 7 | Dev-Reiter „Simulation“ (UI zuerst mit `ui-ux-pro-max`, nur Debug-Build): Tabelle, Knopf „Neu berechnen“, Fortschrittsanzeige | UI-Test |
| 8 | Kalibrieren mit Daniel: Ausweich-Chancen plausibel setzen, einmal gegen echtes Spielgefühl abgleichen | Manueller Vergleich |
| 9 | `LEITFADEN_Neuer_Boss.md` ergänzen: Neue Boss-Mechaniken müssen als reine `domain/`-Klasse ohne Node vorliegen, damit sie simulierbar sind; Simulation nach jedem neuen Feature erneut laufen lassen (Pflichtschritt, nicht nur nachträgliche Kontrolle) | Regel-Test |

## 6. Offene Fragen an Daniel

- Startwert für N (Zahl der simulierten Durchläufe je Zelle) – Vorschlag 500, Kompromiss zwischen Genauigkeit und Rechenzeit?
- Sollen die Ausweich-Chancen je Mechanik-Typ (2.2) grob geschätzt starten und später kalibriert werden, oder willst du sie von Anfang an pro Mechanik einzeln festlegen?
- Soll „Mittleres Gear“ dem bestehenden „Warlock-Set“ entsprechen, oder eine neue, eigene Definition bekommen?
