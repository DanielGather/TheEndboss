# PRD: Zweiter Boss „Deathknight“ – Verfolgen, Sturmangriff, Todesgriff, Frostnova, Beute

**Stand:** 19.11.2026, Entwurf von Claude Code nach Daniels Vorgaben. Zahlen mit „(Start)“ sind Startwerte; sie werden in Etappe 6 mit der Balancing-Simulation eingestellt.

## 0. Entscheidungen (Daniel, 19.11.2026)

| Thema | Entscheidung |
|---|---|
| Fähigkeiten | „Setze die Fähigkeiten erstmal alle um“: Verfolgen mit Nahkampf-Druck, Sturmangriff, Frostaura, Todesgriff, dazu bleibt die Schild-Prüfung |
| Ziel | Stufe 1 mit Warlock-Gear („Mittleres Gear“) schaffbar, mit „Normalem Gear“ nicht |
| Ausrüstung | ca. 8 Items, je **5 Werte** (Crafting 2, Warlock 4) |
| Stärke der Ausrüstung | Wie Leitfaden: Das DK-Set ohne Verbesserung bringt eine Figur auf etwa die Zielstärke des Seelenhirten (420). Voll verbessert liegt es darüber; die Referenzfigur „Endgear“ wird dann das voll verbesserte DK-Set. Budget 60/20/15 bleibt, notfalls werden die DK-Werte gedrosselt |
| Aussehen | Das Sprite liefert Daniel später. Bis dahin bleibt der Kreis; alle Effekte werden in Godot gezeichnet |
| Stufen | Wie bisher: furious, hasty, tenacious auf den Stufen 2–4 |

## 1. Rolle und Leitlinien

Der Warlock prüft Ausweichen, der Seelenhirte die Wahl des Ziels. Der Deathknight prüft **Abstand und Bewegung unter Druck**: Er läuft der Figur nach, stürmt angesagt durch die Arena, fesselt sie mit einer Kette und friert die Fläche um sich herum ein. Dazu bleibt das Schild: Es muss fallen, bevor der Flächenzauber fertig ist.

Leitfaden „Neuer Boss“:
- **Kampfdauer mit Zielstärke:** 60–120 s.
- **Treffer bis Tod mit Zielstärke:** 4–8 Treffer durch normale Angriffe.
- **Mechanik, gegen die Werte wenig helfen:** Frostnova (Fläche, die man verlassen muss) und Todesstoß (nur Blink rettet).
- **Schadens-Check:** Das Schild muss vor dem Ende des Flächenzaubers fallen, sonst ist der Zauber tödlich.
- **Simulierbar:** Jede Mechanik ist eine reine `domain/`-Klasse, jeder Treffer nennt seine Mechanik.

## 2. Der Kampf im Überblick

**Leben:** 350 · **Schild:** 120, kommt bei 75 %, 50 % und 25 % Leben wieder · **Flächenzauber:** 25 s, solange das Schild steht, tödlich (eingestellt in Etappe 6, Startwert war 400 Leben). **Zielstärke Stufe 1:** 335.

| Phase | Leben | Was passiert |
|---|---|---|
| 1 „Die Jagd“ | 100 % – 75 % | Verfolgen, Kontaktschaden, Sturmangriff |
| 2 „Die Kette“ | 75 % – 50 % | dazu Todesgriff |
| 3 „Der Winter“ | 50 % – 0 % | dazu Frostnova |

Die Phasen sind einseitig (wie beim Warlock): Die höchste erreichte Phase zählt.

## 3. Mechaniken

### 3.1 Verfolgen und Kontaktschaden
Der Deathknight läuft auf die Figur zu (Tempo 150, Start), weich anfahren und abbremsen wie die anderen Bosse. Berührung macht Kontaktschaden nach der gemeinsamen Regel der Arena. Während Ansagen (Sturmangriff, Frostnova) steht er.

### 3.2 Sturmangriff (ab Phase 1)
- Alle 9 s (Start): Er bleibt stehen, ein Streifen in Richtung der Figur warnt 1,0 s (Breite = sein Durchmesser, Länge bis 900 oder zum Rand).
- Dann stürmt er mit Tempo 1100 den Streifen entlang. Berührt er die Figur dabei: 35 Schaden (Start), einmal je Sturm.
- Danach steht er 0,8 s (Erholung).
- Die Richtung steht beim Beginn der Warnung fest: Ausweichen heißt zur Seite gehen.
- **Wut (19.11.2026 nach Daniels Probelauf):** Unter 30 % Leben kommen 2 bis 4 Stürme hintereinander. Zwischen ihnen steht er 0,25 s, der nächste zielt neu, warnt 0,5 s und ist um 20 % des Grundtempos schneller.

### 3.3 Todesgriff (ab Phase 2)
> **Geändert 19.11.2026 nach Daniels Probelauf:** „Die Kette, das soll eine garantierte Kette sein … man wird dann langsam zum Boss gezogen und wenn man da ankommt, stirbt man. Man muss entweder rausblinken oder die Kette entsprechend zerstören.“

- Alle 14 s (Start): Eine Linie zielt 0,8 s auf die Figur (sie folgt ihr), dann hängt die Kette an ihr. Ausweichen geht nicht.
- Die Kette zieht die Figur mit 110 je Sekunde zum Boss (sie kann kaum laufen). Berührt sie ihn, ist es tödlich.
- Auswege: Blink zerreißt die Kette, oder die Figur zerschießt das Kettenglied in der Mitte (20 Leben, wächst mit der Stufe). Steht sie schon nah, zieht die Kette langsamer: tödlich frühestens nach 3 s.

### 3.4 Frostnova (ab Phase 3)
> **Geändert 19.11.2026 nach Daniels Probelauf:** „80–85 % des Bildschirms sollen weiß eingedeckt werden und es soll nur ein kleiner Kreis auf der Karte noch frei sein … Die Fähigkeit soll auch ruhig 30–40 % des Lebens abziehen … 5 Sekunden erstmal Zeit.“

- Alle 11 s (Start): Er bleibt stehen, 92 % der Arena färben sich 5 s lang weiß (zuerst 85 %, nach Daniels zweitem Probelauf 19.11.2026 „die freie Fläche muss kleiner sein“). Frei bleibt nur ein Kreis an einer zufälligen Stelle (Radius aus dem Anteil, in der Standard-Arena 215).
- Dann friert die Fläche: Wessen Mitte nicht im Kreis steht, verliert 35 % seines vollen Lebens.
- Danach liegt das Eis noch 4 s (Daniel 19.11.2026), der Boss steht weiter. Wer den Kreis in dieser Zeit verlässt, verliert die 35 % noch einmal, bei jedem Verlassen. Die Pause zählt ab dem Ende des Eises.
- Frostblitze (Daniel 19.11.2026: „lass dann in den Kreis vom Bildschirmrand Frostblitze reinfliegen, denen man dann ausweichen muss“): Solange das Eis liegt, fliegen 6 Blitze nacheinander von zufälligen Stellen am Rand los (der erste 0,3 s nach dem Einfrieren, dann alle 0,6 s, Tempo 800). Jeder zielt dorthin, wo die Figur beim Abflug steht, und nimmt 10 % ihres vollen Lebens. Liegt der Startpunkt näher als 400 an der Figur, startet er gegenüber. Schaffbar ohne Ausrüstung: (Figur + Blitz) / (400 / 800) = 64 ist kleiner als das Lauftempo.
- Schaffbar ohne Ausrüstung: Der längste Weg in den Kreis (Kreis in einer Ecke, Figur in der anderen) geteilt durch die Warnung ist kleiner als das Lauftempo.

### 3.5 Schild und Flächenzauber (bleibt)
Wie bisher: Schaden trifft erst das Schild. Solange es steht, zaubert er; ist der Zauber fertig, ist er tödlich. Das Schild zu brechen unterbricht ihn. Neu sind nur die Werte (Schild 120 statt 50, Zauber 25 s statt 30 s, beides Start).

### 3.6 Heilung bei Fehlschuss (bleibt)
2 % des vollen Lebens je verfehltem Feuerball.

## 4. Ausrüstung (Etappe 7)

8 Teile, je 5 Werte, auf den Plätzen des Warlock-Sets:

| Platz | Name |
|---|---|
| Kopf | Todesritter-Helm |
| Brust | Todesritter-Harnisch |
| Beine | Todesritter-Beinschienen |
| Schultern | Todesritter-Schulterplatten |
| Hände | Todesritter-Panzerhandschuhe |
| Füße | Todesritter-Stiefel |
| Halskette | Todesritter-Amulett |
| Ring | Todesritter-Siegelring |

- **Werte:** je 5 aus Leben, Regeneration, Angriff, Krit-Chance, Krit-Schaden, Lebensraub, Tempo, Abklingzeit. Jedes Teil hat seinen Schwerpunkt wie beim Warlock-Set (Brust viel Leben, Hände Angriff, Füße Tempo, Schmuck Krit und Lebensraub).
- **Stärke:** Neue Referenzfigur „Deathknight-Gear“ (DK-Set, Verbesserung 1, Passivbaum und Talente wie „Mittleres Gear“) ≈ 420. „Endgear“ wird das DK-Set mit Qualität 3 und Verbesserung 3.
- **Beutetabelle** wie beim Warlock, für alle 4 Stufen.
- **Danach:** Die Simulation für den Seelenhirten läuft neu, weil „Endgear“ stärker wird.

## 5. Technik

- `DeathknightState` wird der Koordinator wie `WarlockBossState`: Phase, Bewegung, Fähigkeiten, `hit_filter`. Jede Mechanik ist eine eigene Klasse in `src/domain/combat/` (`DeathknightCharge`, `DeathGripAbility`, `FrostNovaAbility`) mit eigener Config-Resource.
- **Verfolgen:** `BossMover.tick_toward` (neu): dieselbe Beschleunigung und dieselben Ränder wie `tick`, aber mit der Figur als Ziel.
- **Fesseln:** `PlayerConstraint` (wie das Knochengefängnis), über `BossCharacter.get_player_constraint`. Die Arena ändert sich dafür nicht.
- **Mechaniken:** `CombatMechanic.Kind` bekommt `DK_CHARGE`, `DEATH_GRIP`, `DEATH_STRIKE`, `FROST_NOVA`, jede mit einer Ausweich-Chance in `SimulationAssumptionsConfig`.
- **Ansicht:** bis zum Sprite ein Kreis; Streifen, Kette, Fessel und Kreise zeichnet eine eigene Ansicht in Godot. Die Farben stehen in den Configs.
- **Regeln-Fenster** (Regel 12): Knopf „Boss-Regeln“ im Pausenmenü, alle Mechaniken mit ihren Zahlen, Texte in einer UI-Config.

## 6. Etappen

Nach jeder Etappe `tools/check.ps1` grün, Commit.

1. **Gerüst:** Phasen, Verfolgen, neue Config-Teile, `hit_filter`, Simulation bekommt Figur und Zufall.
2. **Sturmangriff.**
3. **Todesgriff** (Kette, Fessel, Todesstoß).
4. **Frostnova** und die Ausweich-Prüfung.
5. **Regeln-Fenster und Ansagen**, CHANGELOG.
6. **Kalibrieren** mit der Simulation: Stufe 1 für „Mittleres Gear“ gut zu schaffen, für „Normales Gear“ nicht. Zielstärke von Stufe 1 auf 335 („Mittleres Gear“).
7. **Beute:** 8 Items, Beutetabelle, Referenzfiguren „Deathknight-Gear“ und „Endgear“, Budget-Test, Seelenhirte nachprüfen.

## 7. Offen

- Sprite: eingebaut in Etappe 8 (Black Knight_C, 19.11.2026).
- Sounds für Sturmangriff, Kette, Todesstoß und Frostnova.
- Icon-Farben der neuen Items (`item_icon_config.tres` hat gerade nicht committete Änderungen von Daniel).
