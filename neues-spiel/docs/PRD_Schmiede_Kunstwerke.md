# PRD – Kunstwerke der Schmiede (Godot 4)

**Projekt:** TheEndboss – Godot 4.7 (GDScript)
**Bereich:** Eigene Kunstwerk-Effekte für Rüstung aus der Schmiede: selten, deutlich sichtbar, mit Wirkung auf Bewegung, Überleben und Kettenreaktionen. Getrennt von den Effekten des Juweliers.
**Grundlage:** `PRD_Crafting_Qualitaet_Kunstwerk.md` (Kunstwerk-Effekte, Pool, Infobox), `PRD_Balancing_Leiter.md` (Stärke, Budget).
**Stand:** 14.11.2026 · Version 1.0

**Entscheidungen mit Daniel (14.11.2026):**
- Alle zehn Ideen aus dem Brainstorming werden umgesetzt, **in Runden zu je drei Effekten**. Nach jeder Runde testet Daniel, erst dann geht es weiter.
- **Getrennte Pools:** Der Juwelier behält seine sechs Effekte. Die Schmiede bekommt einen eigenen Pool mit den neuen Effekten.
- **Stärke über Seltenheit:** Jeder Effekt hat ein Gewicht im Pool. Starke Effekte sind seltener. Die Oberfläche zeigt die Chance je Effekt in Prozent. Dazu hat jeder Effekt eigene Werte (Abklingzeit, Auslöse-Chance), mit denen sich seine Stärke einstellen lässt.
- **Dev-Knöpfe:** Je Schmiede-Effekt gibt es einen Knopf, der ein Kunstwerk-Rüstungsteil mit genau diesem Effekt ins Lager legt (nur im Debug-Build).

---

## 1. Ziel

1. Ein Kunstwerk aus der Schmiede fühlt sich besonders an: Man sieht den Effekt sofort, und er verändert, wie man spielt.
2. Schmuck (Juwelier) macht vor allem mehr Schaden, Rüstung (Schmiede) verändert Bewegung, Überleben und Kettenreaktionen.
3. Jede Zahl steht in einer Config (Regel 8). Schaden der Effekte richtet sich nach dem Schaden des Feuerballs (Regel 9).
4. Jeder Effekt wirkt im Dungeon **und** im Boss-Kampf, außer er hängt an Blink (Abschnitt 4, Runde 3). **Geändert mit Daniel (15.11.2026):** Effekte, die an Kills oder Treffern des Feuerballs hängen (Glutsprung, Aschenwirbel, Glutherz, Feuernova), wirken nur im Dungeon. Im Boss-Kampf haben sie keine Wirkung und sind dort bewusst schwächer; es kommen keine Haken in die Arena.

**Ist-Stand:** Ein Kunstwerk aus der Schmiede hat bisher keinen Effekt („Kunstwerk-Rüstung hat noch keinen Spezialeffekt“). Der eine Pool (`GameContent.artwork_effect_pool`) gehört dem Juwelier.

---

## 2. Pools und Seltenheit

- `GameContent.artwork_effect_pool` bleibt der Pool des Juweliers. Neu: `GameContent.forge_artwork_effect_pool`, gleiche Klasse (`ArtworkEffectPool`).
- **Ziehung:** Würfelt die Schmiede „Kunstwerk“, zieht sie einen Effekt aus ihrem Pool nach Gewicht (`ArtworkEffectPoolEntry.weight`) und schreibt ihn in `item_artwork_effects`, wie der Juwelier.
- **Chance:** Chance eines Effekts = Gewicht ÷ Summe der Gewichte des Pools. Die Infobox („i“ der Station) und das Regeln-Fenster zeigen sie an.
- **Wirkung im Lauf:** `ArtworkEffectSet` kennt beide Pools. Ein Effekt-ID muss in genau einem Pool stehen (Prüfung in `GameContent`).
- **Spielstand:** Die Prüfung der Effekt-IDs im Spielstand akzeptiert IDs aus beiden Pools. Kein neues Schema.
- **Alte Kunstwerke aus der Schmiede** ohne Effekt bleiben ohne Effekt.

---

## 3. Die Effekte

Startwerte, alle in der Config des Effekts. Schaden immer als Anteil am Treffer-Schaden des Feuerballs ohne Lauf-Upgrades (Angriff, Krit nicht eingerechnet).

| Runde | Effekt | Wirkung | Gewicht |
|---|---|---|---|
| 1 | **Hitzestau** | Jede Sekunde ohne Treffer gegen dich: +4 % Schaden, bis +60 %. Ein Treffer setzt auf 0. Die Figur glüht mit dem Stapel stärker. | 10 |
| 1 | **Glutorbit** | 3 Glutsteine kreisen um dich (Radius 70, eine Runde in 1,6 s). Ein Gegner, den ein Stein berührt, nimmt 35 % Treffer-Schaden, höchstens alle 0,4 s je Gegner. | 8 |
| 1 | **Rachefeuer** | Nimmst du Schaden, breitet sich ein Feuerring um dich aus (bis Radius 220 in 0,35 s) und trifft jeden Gegner einmal mit 150 % Treffer-Schaden. Höchstens alle 4 s. | 8 |
| 2 | **Glutsprung** | Tötet ein Feuerball einen Gegner, springt er zum nächsten Gegner in 250 Einheiten weiter, bis zu 3-mal, mit je 80 % Schaden. | 8 |
| 2 | **Aschenwirbel** | Der Einschlag des Feuerballs zieht Gegner in 120 Einheiten 0,4 s lang zur Mitte. Höchstens alle 2 s. | 6 |
| 2 | **Glutherz** | Kills lassen mit 25 % Chance einen Funken fallen, der zu dir fliegt und 3 % deines Lebens heilt. | 8 |
| 3 | **Feuernova** | Jeder 30. Kill löst eine große Feuerwelle um dich aus (Radius 300, 200 % Treffer-Schaden), mit Kamerawackeln. | 6 |
| 3 | **Letzter Funke** | Fällt dein Leben unter 25 %, läuft die Welt 3 s mit halbem Tempo, deine Treffer sind in dieser Zeit kritisch. Höchstens einmal je 60 s. | 2 |
| 3 | **Phasenglut** | Blink hinterlässt eine brennende Spur (2 s, 40 % Schaden je 0,5 s) und am Ziel eine Explosion (120 %). | 6 |
| 3 | **Spiegelbild** | Beim Blink bleibt 3 s ein Abbild stehen, das deine Feuerbälle mit 50 % Schaden mitschießt. | 4 |

Phasenglut und Spiegelbild hängen an Blink. Den gibt es nur im Boss-Kampf; solange der Dungeon keinen Blink hat, wirken sie nur dort (offene Frage, Abschnitt 6).

---

## 4. Aufbau

- **Config:** je Effekt eine Unterklasse von `ArtworkEffectDef` mit `@export_group`s und Platzhaltern in der Beschreibung (wie die sechs bisherigen). Die Effekte der Schmiede liegen in `src/config/crafting/forge_artwork_effects/`.
- **Domain:** je Effekt mit Zustand eine reine Klasse (Regel 5), z. B. `HeatBuildUp`, `EmberOrbit`, `RetaliationRing`. Sie bekommen Zeit, Position der Figur und Ziele (`TargetCandidate`) als Parameter und liefern Treffer.
- **Gemeinsamer Baustein:** `ArtworkActives` (Feature, für Dungeon und Boss-Kampf) hält die Effekte mit Zustand und ihre Optik, damit `DungeonWorld` und `BossArena` (beide nahe 1000 Zeilen) nur wenige Zeilen dazubekommen. Schadens-Effekte wie Hitzestau laufen über `ArtworkOffense` wie Schmelzpunkt.
- **Optik:** einfache gezeichnete Formen (Kreise, Ringe, Glühen) in Farben aus der Config, bis es eigene Sprites gibt.

---

## 5. Etappen

| # | Inhalt | Prüfung |
|---|---|---|
| 1 | Pools trennen: `forge_artwork_effect_pool`, Ziehung in der Schmiede, Chance in Infobox und Regeln-Fenster, Spielstand-Prüfung, Dev-Knöpfe je Schmiede-Effekt | Tests: Ziehung nach Gewicht, Chance, Prüfung beider Pools |
| 2 | Platz in der Arena (Prüfungen beim Kampfstart auslagern), Baustein `ArtworkActives` | Tests grün, Arena kleiner |
| 3 | Hitzestau | Domain- und Szenen-Tests |
| 4 | Glutorbit | Domain- und Szenen-Tests |
| 5 | Rachefeuer | Domain- und Szenen-Tests |
| 6 | Abschluss Runde 1: Regeln-Fenster, CHANGELOG, NOTES; **Test durch Daniel** | – |
| 7–10 | Runde 2: Glutsprung, Aschenwirbel, Glutherz, Abschluss; Test | – |
| 11–15 | Runde 3: Feuernova, Letzter Funke, Phasenglut, Spiegelbild, Abschluss; Test | – |

---

## 6. Offene Fragen

1. **Blink im Dungeon:** Entschieden mit Daniel (15.11.2026): **Der Dungeon bekommt Blink**, von Anfang an verfügbar. Phasenglut und Spiegelbild wirken damit im Dungeon und im Boss-Kampf.
2. **Glutorbit fängt Geschosse ab:** Entschieden mit Daniel (15.11.2026): **vorerst nicht.** Glutorbit trifft nur Gegner.
