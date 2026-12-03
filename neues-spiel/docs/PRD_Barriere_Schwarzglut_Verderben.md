# PRD – Barriere, Schwarzglut und Verderben (Build-Vielfalt, Teil 3 von 6)

**Projekt:** TheEndboss – Godot 4.7.2 (GDScript)
**Bereich:** Charakterwerte und Leben der Figur, Juwelier, Runen als Einzelstücke, Währung, Beute, Spielstand
**Stand:** 03.12.2026 · Version 1.0 · Entwurf von Claude Code nach dem Gespräch mit Daniel
**Setzt voraus:** PRD 1 (Elemente und Zustände) und PRD 2 (Zauber, neue Runen) sind umgesetzt.
**Gilt zusammen mit:** `CLAUDE.md` im Spielordner (Regeln 1–14), `PRD_Staebe_Runen_Passivbaum.md`, `PRD_Elemente_Zustaende.md`. Bei Abweichungen gilt der Code.

> **Pfade:** Code liegt unter `res://src/...`. Namen und Pfade hier sind Vorschläge. Bestehende Strukturen erweitern, Abweichungen im Etappen-Bericht nennen. Alle Zahlen sind Startwerte; das Balancing kommt später.
> **Budget (Daniel, 03.12.2026):** Neues zählt vorerst nicht zur gemessenen Spielerstärke (Faktoren 1, Gewichte 0). Die vier Grenzen in `balancing_ladder.tres` werden nicht angefasst, der Budget-Test bleibt nach jeder Etappe grün.

---

## 0. Entscheidungen (Daniel, 03.12.2026)

| Thema | Entscheidung |
|---|---|
| Verderben | Kommt beim Juwelier, **vorerst nur für Runen**. |
| Währung | Neue Währung **Schwarzglut**. |
| Zusatzboni | Neue Boni eigens fürs Verderben; die vorgelegte Liste ist angenommen. |
| Goldader | Gibt eine Chance, dass Gegner **Gold fallen lassen** (heute tun sie das nicht). Das Gold fällt **wie eine EP-Kugel** zum Aufsammeln. |
| Stufen über 3 | **Stufe 4 und 5 einplanen.** Überladen gibt Stufe 4; mit einer Leitrune daneben wirkt sie als Stufe 5. |
| Stapeln | Boni auf die Runenstufe **stapeln frei**: „Wer es schafft, so einen Build zu bauen, soll davon profitieren.“ Ob es zu stark ist, wird später geprüft. |
| Geschoss-Grenze | **Die Höchstzahl zusätzlicher Geschosse entfällt** („Das braucht keine Grenze“). Die übrigen Grenzen aus `UpgradeLimits` bleiben. |
| Barriere | Angenommen mit der Ideenliste („Ich finde alles gut“). Das **kehrt die Entscheidung F9 aus dem Stäbe-PRD um** („kein Verteidigungs-System vorerst“). |

**Von mir festgelegt:** Die Barriere stand in der Aufteilung zuerst in PRD 5. Sie steht jetzt hier, weil ein Verderbnis-Bonus (Schildfunke) und in PRD 4 eine Berufung und zwei Schlüsselknoten sie brauchen.

---

## 1. Ziel

1. **Eine zweite Verteidigung.** Leben, Regeneration und Lebensraub sind heute alles. Die Barriere ist eine Schicht, die sich von selbst auflädt, und damit die Grundlage für Builds, die Leben opfern.
2. **Ein Glücksspiel am Ende der Runen-Jagd.** Wer eine Rune auf Stufe 3 hat, hat heute nichts mehr zu tun. Verderben macht aus einer fertigen Rune ein Einzelstück, oder zerstört sie.
3. **Eine Währung mit zwei Aufgaben.** Schwarzglut bezahlt das Verderben und in PRD 4 den Wechsel der Berufung.

---

## 2. Ist-Stand (gelesen am 03.12.2026)

| Bereich | Heute | Datei |
|---|---|---|
| Leben der Figur | `PlayerVitals`: `max_hp`, `hp`, `take_damage(amount)`, `heal`, Regeneration, Unverwundbarkeit, `debuffs`. Dungeon und Arena rufen `take_damage` je an einer Stelle; Boss-Mechaniken gehen über `MechanicHit` (Anteil des maximalen Lebens oder tödlich). | `player_vitals.gd`, `mechanic_hit.gd` |
| Runen als Items | Stapelbar je Rune und Stufe (`stack_max` 99), Item-ID `rune_<id>_<stufe>`. Eine Rune hat keine eigenen Daten. | `rune_item_def.gd`, `rune_config.gd` |
| Rune im Stab | `SocketedRune`: nur `rune_id` und `level`. | `socketed_rune.gd` |
| Runenstufe | `RuneConfig.max_level = 3`. `SupportRuneDef.validate` verlangt genau so viele Einträge in `effects_by_level`. `StaffLoadout.get_effective_level` deckelt bei `max_level` (Stab Lehrmeister). Effekte sind Resources; Werte für höhere Stufen lassen sich nicht ausrechnen, sie müssen in der Config stehen. | `rune_config.gd`, `support_rune_def.gd`, `staff_loadout.gd` |
| Verschmelzen | `RuneMerge.plan_merge`: 3 gleiche werden 1 der nächsten Stufe, kostet 1 Kupferbarren, gibt Juwelier-EP. | `rune_merge.gd` |
| Zerlegen | Für Runen gibt es keins; `ItemSalvage` kennt nur Ausrüstung. | `item_salvage.gd` |
| Gold | `GameState.earn_gold`; aus einem Lauf kommt Gold nur aus Truhen (`chest_gold` in `dungeon_run_booking.gd`). | `game_state.gd` |
| EP-Kugeln | `ExpOrbField` (Domain) mit `ExpOrbLootConfig` und `LootMotionConfig`, Magnet und Aufsammelradius. | `exp_orb_field.gd` |
| Grenzen | `UpgradeLimits`: Abklingzeit nie unter 25 %, Schaden nie unter 10 %, höchstens 8 zusätzliche Projektile. | `upgrade_limits.gd` |

---

## 3. Scope

**In Scope:** Charakterwert Barriere mit Regeln, Anzeige und einer Quelle; Item Schwarzglut mit Quellen; Runen zerlegen; Verderben mit fünf Ausgängen und 15 Zusatzboni; Runen als Einzelstücke im Lager, im Stab und im Spielstand; Runenstufen 4 bis 6; Gold-Kugeln.

**Out of Scope:** Verderben von Stäben, Relikten und Ausrüstung; weitere Quellen der Barriere im Baum (PRD 4); Wechsel der Berufung (PRD 4).

---

## 4. Barriere

### 4.1 Regeln

- Neuer Charakterwert `BARRIER` (Zahl, Start 0), am Ende von `Stats.StatKey` angehängt, mit Eintrag in `_build_definitions()`, `StatBlock`, `FinalStats`, `CharacterConfig`.
- `PlayerVitals` bekommt `max_barrier` und `barrier`. **Schaden trifft zuerst die Barriere**, der Rest das Leben.
- **Aufladen:** Nach `recharge_delay_ms` (4000) ohne erlittenen Schaden lädt sie mit `recharge_per_s_percent` (25 % der vollen Barriere je Sekunde). Jeder Treffer, auch einer, den die Barriere ganz schluckt, setzt die Wartezeit neu.
- Regeneration, Lebensraub und jede andere Heilung füllen nur das Leben, nie die Barriere. Heilungsreduktion (`debuffs`) betrifft die Barriere nicht.
- **Boss-Mechaniken:** Ein Treffer „Anteil des maximalen Lebens“ trifft die Barriere zuerst. Ein **tödlicher** Treffer (`MechanicHit.Kind.LETHAL`) ignoriert sie.
- Vorhandene Schutz-Effekte (Kunstwerke wie Funkenschild, Unverwundbarkeit) greifen vor der Barriere, wie heute vor dem Leben.
- Alles, was auf den Lebensanteil schaut (Talent Letzte Glut, künftig „Am Abgrund“), zählt nur das Leben.
- Die Barriere gilt im Dungeon und im Boss-Kampf. Die Werte stehen in `BarrierConfig` (`src/config/combat/`).
- `PlayerPower`: Gewicht 0; das effektive Leben der Referenzfiguren bleibt gleich (Test).

### 4.2 Quelle und Verbraucher

- **Quelle in diesem PRD:** neuer Rahmen-Typ „Schutz“ und der Verderbnis-Bonus Schildfunke. Baum-Cluster, Schlüsselknoten und eine Berufung folgen in PRD 4.
- **Verbraucher:** `PlayerVitals` in beiden Kampfarten (Regel 9).

### 4.3 Optik

Vor der Etappe den Skill `ui-ux-pro-max` verwenden.
- Lebensleiste: Die Barriere liegt als eigener, schimmernder Balken über dem Leben (Shader, bewegtes Licht), mit eigener Zahl. Nie nur über Farbe: eigene Form (Rauten-Kante) und ein Symbol.
- An der Figur: dünne, leuchtende Hülle, deren Stärke dem Füllstand folgt; beim Treffer läuft eine Welle über die Hülle; beim **Brechen** zerspringt sie in Scherben mit Ton; beim Wiederaufladen baut sie sich von unten auf.
- Akzentfarbe (Regel 14): helles Arkanblau, deutlich anders als Frost und Deathknight-Eisblau.

---

## 5. Schwarzglut

- Stapelbares Item `black_ember` („Schwarzglut“) im Lager, mit Bild und Akzentfarbe Dunkelkarmesin (Regel 14). Beschreibung: „Glut, die nicht wärmt, sondern frisst.“
- **Quellen** (`BlackEmberDropConfig`, `src/config/runes/`):

| Quelle | Startwert |
|---|---|
| Boss-Sieg ab Stufe 3 | 1, ab Stufe 5 sind es 2; der Archivar (ohne Stufen) gibt 1 |
| Elite-Gegner | 1 % je Kill |
| Schatzgoblin | 10 % |
| Rune zerlegen (5.1) | 1 je Rune ab Stufe 3 |

- Fällt Schwarzglut im Lauf, liegt sie wie anderes Beutegut am Boden und zählt am Laufende zur Beute.
- **Verwendung:** Verderben (Abschnitt 6), in PRD 4 der Wechsel der Berufung.

### 5.1 Rune zerlegen

Neue Aktion beim Juwelier: Eine Unterstützungs-Rune der Stufe 3 oder höher aus dem Lager wird zu 1 Schwarzglut. Niedrigere Stufen lassen sich nicht zerlegen (`RUNE_DISMANTLE_LEVEL_TOO_LOW`). Muster `plan_dismantle` → Plan → `GameState`. Auch verderbte Runen lassen sich zerlegen.

---

## 6. Verderben

### 6.1 Ablauf

- Beim Juwelier, neuer Reiter „Verderben“. Eingesetzt wird **eine Unterstützungs-Rune aus dem Lager** (nicht aus einem Stab) und 1 Schwarzglut.
- Das Fenster zeigt die fünf Ausgänge mit ihren Chancen offen an und verlangt eine Bestätigung („Das lässt sich nicht rückgängig machen.“).
- Ergebnis ist eine **verderbte Rune**: ein Einzelstück, nicht stapelbar, nicht verschmelzbar (`RUNE_MERGE_CORRUPTED`), nicht erneut verderbbar (`RUNE_ALREADY_CORRUPTED`).
- Muster: `RuneCorruption.plan_corrupt(..., rng) -> Outcome` entscheidet, `GameState` wendet an und speichert (Regel 5). Der Zufall kommt als Parameter.
- Weitere Fehlercodes: `RUNE_CORRUPT_NO_CURRENCY`, `RUNE_CORRUPT_NOT_SUPPORT` (Fertigkeits-Runen lassen sich nicht verderben), `RUNE_CORRUPT_NO_SPACE` (das Einzelstück braucht ein freies Feld).

### 6.2 Ausgänge (`RuneCorruptionConfig`)

| Ausgang | Gewicht | Was passiert |
|---|---|---|
| Zusatzbonus | 40 | Die Rune bekommt einen Bonus aus 6.4 |
| Überladen | 15 | Stufe +1, auch von 3 auf 4 |
| Umformung | 10 | Sie wird zu einer anderen Unterstützungs-Rune derselben Stufe |
| Nichts | 25 | Nur verderbt |
| Zerbricht | 10 | Die Rune ist weg |

### 6.3 Runenstufen über 3

- **Als Item** gibt es höchstens Stufe 4, und nur durch Überladen.
- **Wirkende Stufe** = Stufe des Items + alle Zuschläge. Zuschläge heute: Stab Lehrmeister (+1), Bonus Aderlass (+1), eine Leitrune im Platz links daneben (+1). Sie **stapeln frei** (Daniel).
- Eine Rune hat nur einen Ausgang: Überladen und Aderlass treffen nie auf derselben Rune zusammen. Höchste heute erreichbare wirkende Stufe ist deshalb **6** (Stufe 4 + Leitrune + Lehrmeister, oder Stufe 3 mit Aderlass + Leitrune + Lehrmeister). Der Lehrmeister-Stab hat nur einen Runenplatz und braucht dafür einen zweiten aus der Qualität Meisterwerk.
- **Werte:** `RuneConfig` bekommt `max_item_level = 4` und `max_effective_level = 6`. `max_level` (3) bleibt die Grenze des Verschmelzens. `SupportRuneDef.validate` verlangt Einträge für **sechs** Stufen in `effects_by_level` und in den Preis-Listen. `StaffLoadout.get_effective_level` deckelt bei `max_effective_level` statt bei `max_level`.
- **Startwerte für Stufe 4 bis 6:** Jede Rune setzt ihre Reihe fort, mit dem Schritt von Stufe 2 auf 3. Beispiele:

| Rune | Stufe 3 | Stufe 4 | Stufe 5 | Stufe 6 |
|---|---|---|---|---|
| Durchbohren | +3 Gegner | +4 | +5 | +6 |
| Schwere Glut | +60 % Schaden, +25 % Abklingzeit | +75 %, +30 % | +90 %, +35 % | +105 %, +40 % |
| Schnellfeuer | −40 % Abklingzeit, −20 % Schaden | −50 %, −25 % | −60 %, −30 % | −70 %, −35 % |
| Verzweigung | +3 Sprünge | +4 | +5 | +6 |
| Frostwechsel | +30 % Zustandsstärke | +45 % | +60 % | +75 % |
| Mehrfachprojektile | +4, enger Fächer | +6 | +8 | +10 |

- **Spielerstärke:** `power_dps_factor_by_level` bekommt ebenfalls sechs Einträge; die Stufen 4 bis 6 tragen vorerst den Wert von Stufe 3. Damit misst eine Referenzfigur mit dem Lehrmeister-Stab nach dem Wegfall des Deckels dasselbe wie vorher (Test).
- Kommt später eine Quelle dazu, die über Stufe 6 hinausführt, wirkt die Rune als Stufe 6, bis die Config weitere Werte hat. Das Runen-Fenster zeigt dann „Stufe 7, wirkt als Stufe 6“.
- **`UpgradeLimits`:** `max_additional_projectiles` (heute 8) entfällt; die Zahl zusätzlicher Geschosse hat keine Grenze mehr (Daniel). Das gilt überall, auch für Karten, Stab der Resonanz und Kunstwerke. Die Grenzen für Abklingzeit (nie unter 25 %) und Schaden (nie unter 10 %) bleiben: Schnellfeuer Stufe 6 senkt die Abklingzeit rechnerisch auf 30 %, zusammen mit anderem nie unter 25 %.
- Ohne Geschoss-Grenze entscheidet die Leistung: Etappe 4 misst die Bildzeit mit 30 und 60 gleichzeitigen Geschossen in der größten Horde. Reicht sie nicht, werden Geschosse gebündelt gezeichnet; die Zahl wird nicht wieder gedeckelt.
- Die Stabeigenschaft Lehrmeister ändert ihren Text: „wirken um 1 Stufe höher“ ohne „höchstens“.

### 6.4 Zusatzboni

Jeder Bonus ist eine Unterklasse von `CorruptionBonusDef` (`src/config/runes/corruption/`) mit eigener `@export_group`, Name, Beschreibung mit Platzhaltern und Akzentfarbe. Die neun gewöhnlichen teilen sich 60 % des Bonus-Gewichts, die sechs zweischneidigen 40 %. Alle wirken auf den Zauber der Fertigkeits-Rune im selben Stab, im Dungeon und im Boss-Kampf, wenn nichts anderes dasteht.

**Gewöhnlich**

| Bonus | Wirkung (Startwerte) |
|---|---|
| Entfesselt | Die Rune hat keinen Preis mehr (Schaden, Abklingzeit, Radius, Tempo). |
| Elementgeprägt | 20 % des Treffers kommen zusätzlich als Schaden eines zweiten Elements, das beim Verderben gewürfelt wird, und legen dessen Zustand auf. |
| Nachbrenner | Zustände dieses Zaubers halten 50 % länger. |
| Gnadenstoß | Gegner unter 10 % Leben sterben beim Treffer sofort. Gegen Bosse stattdessen +30 % Schaden, solange sie unter 10 % sind. |
| Erstschlag | +40 % Schaden gegen Gegner mit vollem Leben. |
| Großwildjäger | +25 % Schaden gegen Elite und Bosse, −15 % gegen normale Gegner. |
| Schildfunke | Ein Kill gibt 2 % deiner vollen Barriere zurück, höchstens fünfmal je Sekunde. Im Boss-Kampf zählt jeder Krit. Ohne Barriere wirkt er nicht. |
| Blutquell | Ein Kill heilt 1 % deines maximalen Lebens, höchstens fünfmal je Sekunde. Im Boss-Kampf zählt jeder Krit. |
| Goldader | Krits dieses Zaubers lassen mit 5 % Chance eine Gold-Kugel fallen (6.5). Nur im Dungeon. |

**Zweischneidig**

| Bonus | Wirkung (Startwerte) |
|---|---|
| Aderlass | Die Rune wirkt eine Stufe höher. Jeder Wurf (PRD 2, Abschnitt 4.3) kostet 1 % deines maximalen Lebens (nie tödlich; die Barriere zahlt nicht). |
| Instabil | 15 % der Würfe kommen doppelt, 10 % fallen aus. |
| Glaskern | Wirkung und Preis der Rune zählen doppelt. Du nimmst 15 % mehr Schaden. |
| Einzelgängerin | Wirkt zwei Stufen höher, wenn sie die einzige Unterstützungs-Rune im Stab ist (eine Leitrune zählt als Rune); sonst eine Stufe niedriger (mindestens 1). |
| Leitrune | Sie wirkt selbst nicht. Die Rune im Platz rechts daneben wirkt eine Stufe höher. Im letzten Platz tut sie nichts. |
| Gefräßig | Sie belegt zwei Plätze und wirkt wie zwei Kopien (Wirkung und Preis doppelt). |

- Einzelgängerin zählt ebenfalls zu den Zuschlägen aus 6.3; mit ihr sind als einzige Rune im Stab Stufe 3 + 2 + Lehrmeister = 6 möglich.
- Die Reihenfolge der Plätze wird damit Teil des Builds. Das Runen-Fenster zeigt je Platz „Stufe X, wirkt als Stufe Y“ mit den Gründen.
- Prüfung gegen 10 bis 20 gleichzeitige Geschosse: Schildfunke, Blutquell und Goldader haben eine Obergrenze je Sekunde bzw. eine Chance; Gnadenstoß tötet nur, was ohnehin fast tot ist.
- Namen im Lager: „Verderbte Rune: <Name> (Stufe X) – <Bonus>“.

### 6.5 Gold-Kugeln

- Neue Domain-Klasse `GoldOrbField` nach dem Muster `ExpOrbField` (Bewegung, Magnet, Aufsammelradius, Obergrenze gleichzeitig liegender Kugeln), Config `GoldOrbLootConfig` mit Bild, Wert je Kugel (Start 3 Gold, wächst mit der Dungeon-Stufe) und Obergrenze.
- Aufgesammeltes Gold steht in der Lauf-Statistik und wird am Laufende wie `chest_gold` über `GameState.earn_gold` gebucht, auch bei einer Niederlage.
- Ansicht und Anbindung liegen bei den vorhandenen Beute-Ansichten (`features/dungeon/loot/`); `dungeon_world.gd` wird nicht länger.

### 6.6 Einzelstücke im Lager, im Stab und im Spielstand

- `CorruptedRune` (Domain, unveränderlich, `create(...)`): `instance_id`, `rune_id`, `level`, `bonus_id` (leer bei Überladen, Umformung, Nichts), gewürfelte Daten des Bonus (z. B. das Element).
- Im Lager ist jede verderbte Rune ein eigenes, nicht stapelbares Item (Muster: Relikte mit Wurf, `RelicItemDef`).
- `SocketedRune` bekommt `instance_id` (leer = gewöhnliche Rune). `LoadoutRune` trägt den Bonus und die wirkende Stufe mit ihrer Herleitung.
- **Spielstand:** nächste Schema-Version, neues Feld für die verderbten Runen und `instance_id` in den Runenplätzen. Migration: beide leer; kein bestehender Wert ändert sich. `from_dict` wandelt sofort in typisierte Klassen (Regel 4).
- Stab der Resonanz: Zwei verderbte Exemplare derselben Rune dürfen stecken, wie zwei gewöhnliche.

### 6.7 Optik („Highend“)

Vor der Etappe den Skill `ui-ux-pro-max` verwenden.
- **Der Moment des Verderbens** ist ein kleines Schauspiel (rund 2 s, überspringbar): Schwarzglut fließt in die Rune, Risse laufen über das Runenbild (Shader), das Bild pulsiert; dann je Ausgang ein eigenes Ende. Bonus: Die Risse füllen sich mit der Farbe des Bonus. Überladen: Die Rune glüht weiß auf, die Stufenzahl springt. Umformung: Das Zeichen zerfließt und setzt sich neu. Nichts: Die Glut erlischt. Zerbricht: Die Rune zerspringt, Scherben fallen aus dem Fenster.
- Verderbte Runen haben im Lager und im Stab einen eigenen Rahmen mit glimmenden Rissen und ein Symbol für ihren Bonus.
- Gold-Kugeln: eigenes Bild mit Glanzlicht, Ton beim Aufsammeln.
- „Bewegung verringern“ der vorhandenen `UiMotionConfig` kürzt das Schauspiel auf das Ergebnis.
- Töne als Einträge in `audio_config.tres`.

---

## 7. Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge

- **Regeln-Fenster (Regel 12):** neue Seite `InfoSection.Category.CORRUPTION` „Schwarzglut und Verderben“ (Quellen, Ausgänge mit Chancen, alle Boni, Runenstufen über 3 mit einem Rechenbeispiel, Zerlegen). Die Barriere bekommt einen Abschnitt auf der Seite der Begriffe und der Figur.
- **Begriffe** als `StatTermDef`: Barriere, Schwarzglut, verderbt, Überladen, wirkende Stufe, Leitrune.
- **Enzyklopädie:** eigene Seite im Kapitel der Runen; ein Bonus erscheint als „???“, bis der Spieler ihn einmal bekommen hat (`FoundItems` oder ein eigenes Merkfeld; Etappe 0 entscheidet).
- **Dev-Werkzeuge:** Schwarzglut geben; Ausgang und Bonus erzwingen; Barriere setzen.
- **CHANGELOG** je spielersichtbarer Änderung.

---

## 8. Etappen

Jede Etappe: Tests zuerst (rot sehen), dann umsetzen, `powershell -File tools/check.ps1` grün, ein Commit je Zweck (Logik und Szenen getrennt), Bericht (fertig / bewusst anders / offene Fragen), Stopp bis „weiter“.

| Nr. | Inhalt | Prüfschritt |
|---|---|---|
| 0 | Lesen: jede Stelle, die der Figur Schaden macht (geht alles durch `PlayerVitals.take_damage`?), Muster der Relikt-Einzelstücke, Vorher-Messung der Referenzfiguren | Liste im Bericht |
| 1 | Wert Barriere, `BarrierConfig`, `PlayerVitals`, Rahmen-Typ „Schutz“ | Tests: Schaden erst Barriere, dann Leben; Aufladen nach Wartezeit; tödlicher Treffer ignoriert sie; Heilung füllt sie nicht; Stärke der Referenzfiguren unverändert |
| 2 | Barriere-Optik: Leiste und Figur, im Dungeon und in der Arena | Bilder in 1920×1080 und 1280×720; **Daniels Blick** |
| 3 | Schwarzglut: Item, Quellen, Rune zerlegen | Tests mit festem Seed je Quelle; Fehlercode des Zerlegens |
| 4 | Runenstufen 4 bis 6: Config, Werte aller Runen, wirkende Stufe mit Herleitung, Lehrmeister ohne Deckel | Tests: jede Rune hat sechs Stufen; Stufe 3 + Lehrmeister = 4; Deckel bei 6; die Grenze der Geschosszahl ist weg, die der Abklingzeit greift; Bildzeit mit 30 und 60 Geschossen |
| 5 | Einzelstücke: `CorruptedRune`, Lager, `SocketedRune.instance_id`, Spielstand mit Migration | Migrationstest: alter Spielstand lädt unverändert; Einsetzen, Herausnehmen und Stabwechsel mit Einzelstück |
| 6 | Verderben: `RuneCorruption`, fünf Ausgänge, Fehlercodes; Boni noch ohne Wirkung | Tests mit festem Seed je Ausgang; Verteilung über 10 000 Würfe nahe den Gewichten; jeder Fehlercode |
| 7 | Gewöhnliche Boni (9) samt Gold-Kugeln | Je Bonus Tests für Dungeon und Arena, aus der Config nachgerechnet; Goldader bucht Gold am Laufende |
| 8 | Zweischneidige Boni (6): Stufen-Zuschläge, Leitrune, Gefräßig, Einzelgängerin | Tests: Leitrune hebt nur den rechten Nachbarn; Gefräßig braucht zwei freie Plätze; Rechenbeispiel Stufe 6 |
| 9 | Juwelier-Fenster „Verderben“ und „Zerlegen“, Schauspiel, Rahmen der verderbten Runen, Töne | Bilder und Aufnahme je Ausgang; **Daniels Blick** |
| 10 | Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge, CHANGELOG | Builder-Tests; Config-Tests |

---

## 9. Akzeptanzkriterien

1. Mit einem Rahmen „Schutz“ hat die Figur eine Barriere, die Schaden vor dem Leben abfängt, bricht und sich nach 4 s ohne Treffer wieder auflädt, im Dungeon und im Boss-Kampf.
2. Schwarzglut fällt aus den vier Quellen und liegt als stapelbares Item im Lager.
3. Eine Rune zu verderben kostet 1 Schwarzglut, zeigt vorher die Chancen und endet in genau einem der fünf Ausgänge.
4. Eine verderbte Rune ist ein Einzelstück: Sie lässt sich einsetzen, herausnehmen und zerlegen, aber nicht verschmelzen und nicht erneut verderben.
5. Eine überladene Rune der Stufe 4 neben einer Leitrune wirkt als Stufe 5; das Runen-Fenster zeigt die Herleitung.
6. Jeder der 15 Boni tut, was sein Text sagt, im Dungeon und (wo vorgesehen) im Boss-Kampf.
7. Mit Goldader fallen Gold-Kugeln, die sich wie EP-Kugeln aufsammeln lassen und am Laufende als Gold gebucht sind.
8. Ein Spielstand der alten Schema-Version lädt ohne Fehler und ohne Verlust.
9. Die gemessene Stärke aller Referenzfiguren ist unverändert; `dungeon_world.gd` und `boss_arena.gd` sind nicht länger.
10. Alles Neue steht im Regeln-Fenster und in der Enzyklopädie.

---

## 10. Annahmen (von Claude Code getroffen, bitte widersprechen, wenn etwas nicht passt)

| Nr. | Annahme | Warum |
|---|---|---|
| A1 | Die Barriere lädt nur von selbst; Heilung füllt sie nicht. | Sonst ist sie nur mehr Leben. So lohnen sich Ausweichen und Abstand. |
| A2 | Tödliche Boss-Treffer ignorieren die Barriere. | Die Mechaniken sollen tödlich bleiben. |
| A3 | Verderben kostet immer 1 Schwarzglut, egal welche Stufe. | Einfach; der eigentliche Einsatz ist die Rune. |
| A4 | Werte bis Stufe 6, weil das heute das Höchste ist, was sich bauen lässt. Darüber wirkt Stufe 6. | Effekte sind Resources und lassen sich nicht hochrechnen. „Frei stapeln“ bleibt: Es gibt keinen künstlichen Deckel unter dem Erreichbaren. |
| A5 | Die Chancen stehen offen im Fenster. | Ein Glücksspiel mit versteckten Chancen fühlt sich unfair an. |
| A6 | Fertigkeits-Runen lassen sich nicht verderben. | Die letzte könnte zerbrechen; und Daniel sprach von den Runen-Boni der Unterstützungs-Runen. |
| A7 | Elite-Chance 1 %, Goblin 10 %, Boss ab Stufe 3. | Startwerte; Schwarzglut soll selten sein. |
| A8 | Gold aus Kugeln bleibt auch bei einer Niederlage. | Wie EP und Kills. |
| A9 | „Zustandsträger“ aus der Ideenliste entfällt, dafür „Nachbrenner“. | Seit PRD 1 legt jeder Treffer mit Element seinen Zustand ohnehin auf. |

---

## 11. Offene Fragen an Daniel

> **Daniel, 03.12.2026:** „Rest passt erstmal.“ Alle Vorgaben in der rechten Spalte gelten als entschieden, soweit unten nichts anderes steht.

| Nr. | Frage | Was gilt, bis du antwortest |
|---|---|---|
| F1 | „Frei stapeln“: Sollen die technischen Grenzen aus `UpgradeLimits` (Abklingzeit nie unter 25 %, höchstens 8 zusätzliche Geschosse) trotzdem gelten? | **Entschieden:** Die Grenze der Geschosszahl entfällt, die anderen bleiben. |
| F2 | Soll „Zerbricht“ (10 %) wirklich die Rune kosten, oder nur die Schwarzglut? | Die Rune ist weg. |
| F3 | Barriere-Aufladen nach 4 s mit 25 % je Sekunde: als Gefühl richtig, oder lieber schneller und dafür kleiner? | Wie beschrieben. |
