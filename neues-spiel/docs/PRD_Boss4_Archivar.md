# PRD: Vierter Boss „Der Archivar“: Gedächtnis, Zwischenphasen, Mechanik statt Ausrüstung

**Stand:** 25.11.2026 (ergänzt: Debug-Sprung in jede Phase, Abschnitt 13.1) · Engine: Godot 4.7.2, GDScript · Gilt zusammen mit `00_PROJEKT_KONTEXT_TECHNIK.md`, `01_STAND_IMPLEMENTIERT.md`, der `CLAUDE.md` im Spielordner (Coding Rules 1–14) und `docs/LEITFADEN_Neuer_Boss.md`. Bei Abweichungen gilt der Code.

**Gelesen für dieses PRD (Spielversion 0.1.8):** `CLAUDE.md`, `CHANGELOG.md`, `docs/LEITFADEN_Neuer_Boss.md`, `src/features/boss_arena/boss_arena.gd` und `.tscn`, `boss_character.gd`, `soul_shepherd_boss.gd`, `boss_roster.tres`, `src/config/arena_config.gd`, `boss_encounter_config.gd`, `boss_tiers/*`, `soul_shepherd/*`, `wizard_sprite_config.gd`, `blink_config.gd`, `fireball_config.gd`, `character_config.tres`, `src/domain/combat/arena_geometry.gd`, `player_constraint.gd`, `player_movement.gd`, `encounter_scaling.gd`, `player_combat_profile.gd`, `combat_mechanic.gd`, `src/domain/boss_tiers/boss_tier_modifiers.gd`, `src/config/balancing/simulation_assumptions_config.gd`.

**Im Spielordner:** `docs/PRD_Boss4_Archivar.md` (gleicher Inhalt).

**Planungs-Board:** „Boss 4 – Mechaniken & Kampfablauf“ (Whiteboard in claude.ai). Dieses PRD ersetzt das Board als verbindliche Quelle.

---

## 0. Entscheidungen

**Von Daniel (24./25.11.2026):**

| Thema | Entscheidung |
|---|---|
| Ziel | Der schwerste Boss im Spiel, Vorbild sind mythische Raids in WoW und Path of Exile, heruntergebrochen auf einen Spieler. Gedächtnis, Zwischenphasen, Überlagerung |
| Ausrüstung | Die Mechaniken haben mit der Ausrüstung nichts zu tun |
| Mechaniken | Runenfolge, Zeichen merken, Spiegelschild, Dunkelheit, zerbrechende Arena, Labyrinth, Flucht-Korridor, Siegel brechen |
| Strafen | Runenfolge und einstürzende Decke (falscher Kristall) = **sofortiger Tod**. Alles andere kostet 30–50 % des maximalen Lebens |
| Kontrollpunkte | **Keine.** Ein Tod heißt: von vorn. Die Härte gehört zum Spiel |
| Figur und Name | „Der Archivar“, die eigens gezeichnete Figur (Sprites von Claude, `assets/boss/Archivar/`) |
| Labyrinth | Bei **jedem Versuch zufällig** |
| Flucht-Korridor | Kommt, die Arena wird dafür umgebaut |
| Arena-Umbau | Erlaubt: Claude Code baut die Arena so um, wie dieser Boss es braucht |
| Beute | Später, eigenes PRD |

**Von Claude entschieden (25.11.2026), Daniel prüft:** Jede dieser Zeilen ist ein Vorschlag. Was nicht passt, wird hier geändert, bevor Claude Code beginnt.

| # | Thema | Entscheidung | Warum |
|---|---|---|---|
| C1 | Kampfdauer | Phasen laufen nach **Zeit**, Wut (Enrage) bei **8:00** Kampfzeit = Tod. Bewusste Ausnahme von „60–120 s“ im Leitfaden | Raid-Boss mit Zwischenphasen; die Mechaniken brauchen Zeit, nicht das Leben des Bosses |
| C2 | Boss-Leben | 380 Grundleben, skaliert mit dem Schaden der Figur (Anteil 0,85). Phasengrenzen bei 70 % und 40 %: Darunter geht das Leben erst in der nächsten Phase | Ausrüstung soll den Kampf verkürzen dürfen, aber nur in Phase 3 und nur wenig |
| C3 | Wo Ausrüstung nicht hilft | Prozent-Schaden und Tod gehen **am Funkenschild vorbei**, tödliche Mechaniken auch an der **Phönixfeder**. Siegel, Kristalle und Laternen zählen **Treffer**, nicht Schaden. In beiden Zwischenphasen keine Heilung | Daniels Vorgabe „Mechaniken unabhängig von der Ausrüstung“ |
| C4 | Spiegelschild | Nur Feuerbälle werden zurückgeworfen (10 % des max. Lebens je Feuerball, auch bei Mehrfachschuss je Kugel). Automatische Treffer (Glutorbit, Rachefeuer) werden nur abgewehrt, nicht zurückgeworfen | Was man nicht steuern kann, darf nicht bestrafen |
| C5 | Runenfolge | Wie das Memory Game der Maven: **Bei jeder Welle explodiert die ganze Arena außer dem nächsten Feld der Folge.** Wer nicht auf dem richtigen Feld steht, stirbt | Nur so muss man sich die Folge wirklich merken (bei „nur die gezeigten Felder explodieren“ stellt man sich einfach daneben) |
| C6 | Abgrund | Man **läuft nicht** hinein (Kante hält die Figur). Wer hineinblinkt oder auf einer brechenden Platte steht, stürzt: **40 %** des max. Lebens, danach steht die Figur auf der nächsten heilen Platte | Daniels Regel „sonst 30–50 %“; Herunterlaufen aus Versehen wäre unfair |
| C7 | Flucht-Korridor | Zurückfallen: Die Leere am linken Bildrand macht **40 % je Sekunde** (nach 2,5 s tot). Geschosse: 15 % je Treffer | Board „wer zurückfällt, stirbt“ mit Daniels 30–50-%-Regel vereint |
| C8 | Ablauf der Zwischenphase 2 | Korridor (ca. 25 s) mündet ins Labyrinth (25 s Zeitlimit, sonst Tod). Danach Phase 3 in der **wieder ganzen** Arena | Zwei getrennte Prüfungen, die Arena von Phase 2 ist danach nicht mehr wichtig |
| C9 | Labyrinth-Strahl | Ein Suchstrahl folgt der Figur langsamer als sie (150 Einheiten/s). Berührung 35 % | Druck ohne Zufallstod |
| C10 | Wände im Labyrinth | Goldene Wände halten Figur **und Blink** auf (der Blink endet davor). Blau-weiße Wände lassen den Blink durch. Feuerbälle fliegen über alle Wände | Lesbare Regel: Gold = zu, Blau = Blink |
| C11 | Dunkelheit | Lichtkreis um die Figur 170 Einheiten, angeschossene Laterne 320 Einheiten für 10 s, der Archivar selbst leuchtet schwach (90). Ein Kristall zeigt sein Zeichen nur im Licht | Board, mit Zahlen |
| C12 | Stufen | 4 Stufen. Affixe: Stufe 2 Hastig, 3 + Wütend, 4 + Seelenkälte. Dazu je Stufe eigene Mechanik-Stufen (Runenfolge länger, Zeichen kürzer sichtbar …). „Ungeduldig“ und „Zäh“ passen nicht, „Gepanzert“ verlängert nur | Leitfaden-Pflicht „4 Stufen“, aber Schwierigkeit über Mechanik statt über Werte |
| C13 | Zielstärke | `base_recommended_power` = 420 (wie Seelenhirte, Endgear). Die Leiter bekommt die Sprosse 7 „Archivar“ | Mehr Stärke hilft hier kaum; der Balken soll nicht vorgaukeln, dass Gear ihn löst |
| C14 | Größe | 1 Pixel der Sprites = **3 Einheiten** (wie die Spielfigur). Kachel 16 px = 48 Einheiten. Eigene Arena **1824 × 1008** (38 × 21 Kacheln) | Boden, Boss und Figur haben gleich große Pixel; 1800 × 1013 geht nicht in 48er-Kacheln auf |
| C15 | Akzentfarbe | Archiv-Gold `#E8B04A` | Regel 14; unterscheidet sich von Violett, Eisblau, Geistergrün |
| C16 | Aktives Raster | Ein Sieg über den Archivar zählt (vorerst) **nicht** für das Wachsen des aktiven Rasters | Kommt mit dem Beute-PRD |
| C17 | Heilung bei Fehlschuss | Keine | Der Boss ist auch ohne schwer genug |
| C18 | Ordner der Assets | `assets/boss/Archivar/` wird zu `assets/boss/archivist/` (snake_case wie `soul_shepherd`), das Tileset nach `assets/boss/archivist/arena/` | Einheitlich mit den anderen Bossen |

---

## 1. Ziel und Leitlinien

Ein Endgegner, der sich wie ein mythischer Raid-Boss anfühlt: Jede Mechanik allein ist lernbar und fair, schwer wird es durch die **Überlagerung**, durch Gedächtnis unter Druck und durch die Länge ohne Kontrollpunkt.

1. **Ohne Ausrüstung schaffbar.** Grundwerte der Figur (aus `character_config.tres`): 100 Leben, 400 Lauftempo, Feuerball alle 0,5 s mit 1 Schaden (mit Krit rund 2,1 Schaden/s), Blink 250 weit, 5 s Abklingzeit. Jedes Zeitfenster ist damit zu schaffen, jede Schadensquelle ist ausweichbar. `validate()` und `find_feasibility_problems()` rechnen das nach (Abschnitt 12).
2. **Ausrüstung entscheidet nicht.** Die meisten Strafen sind Prozent des maximalen Lebens oder Tod. Zeitfenster zählen Treffer. Mit Ausrüstung wird nur die letzte Phase kürzer, und auch das nur gebremst (C2).
3. **Gedächtnis ist die Hauptwaffe.** Drei Mechaniken prüfen das Gedächtnis (Runenfolge, Zeichen, Siegel-Reihenfolge), und sie laufen gleichzeitig mit Ausweichen.
4. **Lernbar.** Feste Regeln, klare Ansagen, eindeutige Farben: **Helles Gold = Gefahr, Blau-weiß = per Blink passierbar.** Nur Folgen, Zeichen und das Labyrinth sind zufällig.

## 2. Ablauf

Die Kampfzeit läuft ab dem Start. Phasen 1 und 2 dauern immer gleich lang. Die Zwischenphasen enden, sobald sie gelöst sind (spätestens nach ihrem Zeitlimit). Wer sie schneller löst, hat mehr Zeit in Phase 3. Die Wut kommt bei 8:00 Kampfzeit, egal wann Phase 3 begonnen hat.

| Abschnitt | Dauer | Inhalt | Boss-Leben |
|---|---|---|---|
| **Phase 1 „Das Archiv öffnet sich“** | 120 s | Grundangriffe, Runenfolge (3 × 3 Felder, 4 Schritte), Spiegelschild | 100 % → frühestens 70 % |
| **Zwischenphase 1 „Siegel“** | bis 40 s | Boss immun. 4 Siegel in vorgegebener Reihenfolge brechen | unverändert |
| **Phase 2 „Zerfall“** | 120 s | Zerbrechende Arena, Zeichen merken, Runenfolge (4 × 4, 6 Schritte, auch rückwärts), Spiegelschild öfter | → frühestens 40 % |
| **Zwischenphase 2 „Flucht“** | Korridor ca. 25 s + Labyrinth bis 25 s | Die Arena stürzt ein. Flucht-Korridor mit Geschossmustern, dann ein zufälliges Labyrinth mit Suchstrahl | unverändert |
| **Phase 3 „Dunkelheit“** | bis 8:00 | Dunkelheit mit Laternen, alles zusammen: Runenfolge (nur im Licht sichtbar), Zeichen merken, Spiegelschild | → 0 % = Sieg |
| **Wut** | bei 8:00 | „Das Archiv schließt sich“: Tod | |

Mit schnell gelösten Zwischenphasen beginnt Phase 3 bei etwa 5:00, spätestens bei 5:30.

## 3. Boss-Leben, Phasengrenzen und Skalierung

- **Grundleben 380** (`gameplay.max_hp`), skaliert wie beim Seelenhirten: `EncounterScaling.scale_target_hp(380, profile, 0.85)`. Stufen wenden ihre `hp_curve` zusätzlich an.
- **Phasengrenzen:** In Phase 1 sinkt das Leben nicht unter 70 %, in Phase 2 nicht unter 40 %. Ist die Grenze erreicht, ist der Boss bis zum Ende der Phase **geschützt**: Treffer prallen ab (`deflect_hit` → „Geschützt“, schimmernder Rand, kein Schaden, kein Lebensraub). Erreicht man die Grenze nicht, bleibt der Rest für später: Phase 3 wird länger.
- **Phase 3:** Der Rest muss bis 8:00 fallen. Herleitung: Phase 3 dauert 150–180 s; mit ca. 50 % Schusszeit (Dunkelheit, Runen, Kristalle, Spiegelschild) macht der nackte Charakter in der kürzesten Phase 3 ca. 2,1 × 0,5 × 150 ≈ 157 Schaden. 40 % von 380 sind 152: Das passt knapp, und knapp ist gewollt.
- **Grundangriffe** skalieren ihren Schaden wie beim Seelenhirten (`scale_damage`, Anteil 0,85). Prozent-Schaden und Tod skalieren nicht, sie sind schon unabhängig vom Leben.
- **Keine Heilung bei Fehlschuss** (`heals_on_player_miss() = false`).

## 4. Schaden an der Figur: drei Arten

Neu in der Arena (Abschnitt 6.4). Jeder Treffer nennt seine Mechanik (`CombatMechanic.Kind`) für die Simulation.

| Art | Wirkung | Funkenschild | Phönixfeder | Unverwundbarkeit (Blink, nach Treffer) | Stufen-Schaden („Wütend“) |
|---|---|---|---|---|---|
| **Normal** (Grundangriffe, Kontakt) | fester Schaden wie bisher | fängt ab | fängt den Tod ab | schützt | wirkt |
| **Prozent** | Anteil des max. Lebens | **fängt nicht ab** | fängt den Tod ab | schützt, außer bei Sturz, Spiegelschild und Leere | wirkt nicht |
| **Tödlich** | Leben auf 0 | **fängt nicht ab** | **fängt nicht ab** | **schützt nicht** | – |

## 5. Mechaniken

Alle Werte stehen in der Config (Abschnitt 12), die Zahlen hier sind die Startwerte. „Einheiten“ = Arena-Einheiten (1 Sprite-Pixel = 3 Einheiten, Kachel = 48).

### 5.1 Grundangriff „Runengeschoss“ (alle Phasen)

- Alle 3,0 s (Phase 2: 2,6 s, Phase 3: 2,8 s) wirft der Archivar aus dem Buch einen Fächer aus 3 Runen-Geschossen auf die Figur (Winkelabstand 14°, Tempo 300, in Phase 3: 220).
- **Normaler Schaden 12** (skaliert, Abschnitt 3). Bei 100 Leben sind das 8 Treffer bis zum Tod (Leitfaden: 4–8).
- Während der Wellen einer Runenfolge: in Phase 1 **Pause**, in Phase 2 und 3 halbe Rate.
- Clip `attack01`, Abschuss bei `release_frame` 7. Baustein: Arkankugel (`ArcaneOrbAbility`), umgefärbt.

### 5.2 Spiegelschild (Phase 1–3)

- Phase 1 alle 35 s, Phase 2 alle 28 s, Phase 3 alle 25 s (erstes Mal 20 s nach Phasenbeginn).
- **Ansage 1,0 s** (Clip `shield_up`, Ansage „Spiegelschild!“, Ton), dann **4,0 s Schild** (Clip `shield_loop`, blau-weißes Sechseck um den Boss).
- Jeder **Feuerball**, der den Boss im Schild trifft: kein Schaden am Boss, **10 % des max. Lebens** an der Figur (Prozent, an der Unverwundbarkeit vorbei). Mehrfachschuss: je Kugel. Glutorbit, Rachefeuer und andere automatische Treffer: nur abgewehrt (C4).
- Darf jede andere Mechanik überlagern, auch die Runenfolge. Das ist die Falle.

### 5.3 Runenfolge (Phase 1–3)

Das Herzstück. Ein Raster aus Runenfeldern (je 3 × 3 Kacheln = 144 × 144 Einheiten).

| | Phase 1 | Phase 2 | Phase 3 |
|---|---|---|---|
| Raster | 3 × 3, Kacheln (14,6) bis (22,14) | 4 × 4, Kacheln (13,4) bis (24,15) | 4 × 4 wie Phase 2 |
| Länge der Folge | 4 | 6 | 6 |
| Rückwärts | nie | 50 % | 50 % |
| Leuchtzeit je Feld | 0,6 s | 0,5 s | 0,45 s |
| Abstand zweier Schritte | höchstens 1 Feld (auch schräg) | höchstens 2 Felder | höchstens 2 Felder |
| Abstand der Wellen | 1,3 s | 1,4 s | 1,4 s |
| Wann | bei 0:30 und 1:30 | alle 40 s, erstes Mal 15 s nach Beginn | alle 40 s, erstes Mal 20 s nach Beginn |

**Ablauf:**
1. **Ansage** (2,0 s): „Der Archivar öffnet das Buch“, Clip `attack01` bis Bild 4 und halten, alle Felder tauchen matt auf (`Runenfeld_Ruhe`).
2. **Zeigen:** Die Felder der Folge leuchten nacheinander auf (`Runenfeld_Leuchten`), danach wieder matt. Bei „rückwärts“ steht vorher groß „Rückwärts!“ über dem Raster, mit eigenem Ton.
3. **Sammeln** (2,5 s): nichts passiert. Die Figur geht auf das erste Feld.
4. **Wellen:** Für jeden Schritt der Folge (bei „rückwärts“ von hinten) explodiert **die ganze Arena außer dem sicheren Feld** (`Runenfeld_Explosion` auf allen anderen Feldern, ein goldener Lichtblitz über die ganze Arena außerhalb des Rasters). Steht die Mitte der Figur in diesem Moment nicht auf dem sicheren Feld: **Tod** (`RUNE_WAVE`). Vor jeder Welle zieht sich 0,35 s lang ein weißer Ring auf dem nächsten sicheren Feld zusammen. Nicht als Hilfe zum Merken, sondern damit der Takt lesbar ist: Der Ring erscheint erst 0,35 s vorher, zu spät zum Hinlaufen.
5. Nach der letzten Welle bleiben die verbrannten Felder 1,5 s sichtbar und verschwinden.

**Regeln:**
- Felder auf Abgrund (Phase 2) kommen nicht in die Folge. Sind weniger als 8 Felder heil, wird die Folge um so viele Schritte kürzer (mindestens 4).
- Ein Feld darf in einer Folge mehrfach vorkommen, aber nie zweimal hintereinander.
- Phase 3: Leuchtende Felder sind **nur im Licht** voll sichtbar (außerhalb mit 15 % Deckkraft). Laternen am Raster helfen (5.6).
- Schaffbarkeit: Abstand der Wellen ÷ höchster Tempo-Faktor der Stufen ≥ weitester Schritt ÷ Grundtempo × 1,15. Phase 2: 2 Felder schräg = 407 Einheiten ÷ 400 = 1,02 s; × 1,15 = 1,17 s ≤ 1,4 ÷ 1,15 = 1,22 s. ✓

### 5.4 Zeichen merken (Phase 2 und 3)

- Phase 2 alle 45 s (erstes Mal 30 s nach Beginn), Phase 3 alle 45 s (erstes Mal 35 s nach Beginn).
- **Zeigen:** Clip `attack02` (Buch über den Kopf), in der Haltezeit (`channel`, Bilder 6–9) erscheint **1,0 s** lang eines von 6 Zeichen über dem Kopf (Sonne, Mond, Auge, Schlüssel, Dreieck, Spirale; `Zeichen.png`).
- **20 s später** wachsen 4 Kristalle aus dem Boden (heile Platten, mindestens 300 voneinander und 200 von der Figur). Jeder trägt ein anderes Zeichen, eines davon ist das gezeigte.
- **8 s Zeit:** Den richtigen Kristall mit **3 Treffern** zerstören (Treffer zählen, nicht Schaden). Wer einen **falschen Kristall zerstört** (3 Treffer) oder die Zeit verstreichen lässt: Die Decke stürzt ein, **Tod** (`SIGIL_COLLAPSE`). Einzelne Treffer auf falsche Kristalle sind erlaubt (Streuschüsse, Explosion des Feuerballs).
- Automatische Treffer (Glutorbit, Rachefeuer) treffen Kristalle nicht.
- Phase 3: Das Zeichen auf dem Kristall ist **nur im Licht** lesbar.
- Zwischen Zeigen und Kristallen liegen bewusst andere Mechaniken (Runenfolge, Arena-Schlag). Das Merken über 20 s hinweg ist die Prüfung.

### 5.5 Zerbrechende Arena (Phase 2)

- Die Arena besteht aus **Platten** von 3 × 3 Kacheln (Rand: 4 Kacheln breit), 12 × 7 = 84 Platten.
- **Arena-Schlag** alle 16 s (erstes Mal 5 s nach Beginn): Clip `attack01` mit Kamerawackeln. **5 Platten** reißen: 2,5 s Warnung (Bruch-Bilder 1–4, Bild 4 mit goldenen Rissen), dann fallen sie (Bilder 5–8) und werden Abgrund.
- **Ab 60 s in Phase 2** setzt jeder Schlag zusätzlich **2 eingestürzte Platten** an anderer Stelle wieder zusammen (Bruch-Animation rückwärts, 1,5 s; erst danach begehbar).
- Höchstens 45 % der Platten sind gleichzeitig Abgrund. Die heile Fläche bleibt immer zusammenhängend (Prüfung im Generator), und die Platte unter der Figur reißt höchstens bei jedem zweiten Schlag.
- **Abgrund:** Die Figur läuft nicht hinein (Kante). Wer hineinblinkt oder auf einer fallenden Platte steht: **Sturz, 40 %** des max. Lebens (Prozent, an der Unverwundbarkeit vorbei), die Figur steht danach auf der nächsten heilen Platte und ist 1,0 s unverwundbar (`FLOOR_FALL`).
- Phase 3 beginnt in der **ganzen** Arena (C8).

### 5.6 Dunkelheit und Laternen (Phase 3)

- Die Arena wird dunkel (Deckkraft 0,94). Sichtbar ist nur, was in einem **Lichtkreis** liegt:
  - um die Figur 170 Einheiten (Stufe 4: 140),
  - um den Archivar 90 Einheiten (sein Buch und seine Laterne),
  - um eine **brennende Laterne** 320 Einheiten.
- **6 Laternen** stehen fest bei den Kacheln (4,3), (19,1), (33,3), (4,17), (19,19), (33,17). Ein Treffer zündet eine Laterne für **10 s**, danach erlischt sie (Abklingzeit 4 s, dann wieder zündbar).
- Grundangriffe fliegen in Phase 3 langsamer (220), damit zwischen Auftauchen im Licht und Treffer ≥ 0,6 s bleiben (170 ÷ 220 = 0,77 s).
- Umsetzung: Overlay mit Shader `darkness.gdshader` über der Spielwelt und unter dem HUD, bis zu 16 Lichtkreise als Uniform. Ohne Shader (`use_shader = false`): halbdunkles Overlay ohne Löcher (Deckkraft 0,5), damit der Kampf testbar bleibt.

### 5.7 Siegel brechen (Zwischenphase 1)

- Der Archivar schwebt in die Mitte, ist **immun** (Treffer: „Immun“), Heilung der Figur aus (Faktor 0).
- **4 Siegel** erscheinen bei den Kacheln (6,4), (31,4), (6,16), (31,16) (`Siegel_Aktiv`, Trefferkreis 36 Einheiten).
- **Reihenfolge zeigen:** Die Siegel leuchten nacheinander je 0,75 s auf (Stufe 3–4: 0,5 s) mit großer Ziffer. Danach sehen alle gleich aus.
- Jedes Siegel braucht **8 Treffer** (Treffer zählen, nicht Schaden; `Siegel_Treffer` je Treffer).
- **Falsches Siegel getroffen** (nicht das nächste der Reihe): Alle Siegel sind wieder voll, Schlag mit **30 %** des max. Lebens (Prozent, `SEAL_BACKLASH`). Die Reihenfolge wird **nicht** noch einmal gezeigt.
- Nebenbei alle 4,0 s ein Runengeschoss-Fächer (5.1).
- **Zeitlimit 40 s.** Danach entlädt sich der Archivar: **Tod**.
- Gebrochen: `Siegel_Gebrochen`. Nach dem vierten Siegel beginnt sofort Phase 2.
- Schaffbarkeit: 32 Treffer × 0,5 s = 16 s Schießen, dazu Laufen und Ausweichen; 40 s ÷ 1,15 (Hastig) = 34,8 s. ✓

### 5.8 Flucht-Korridor (Zwischenphase 2, Teil 1)

- **Übergang:** Alle Platten der Arena reißen gleichzeitig (Warnung 2 s), die Figur fällt in den Korridor (Bildschirm kurz schwarz, 0,6 s). Kein Schaden.
- **Korridor:** ein eigener Bereich unterhalb der Arena (Abschnitt 6.3), 150 Kacheln lang, 9 Kacheln hoch, oben und unten Bücherregale (`regal_oben`/`regal_unten`), dazwischen Steinboden.
- **Die Kamera läuft** mit 280 Einheiten/s nach rechts (Figur: 400). Der sichtbare Ausschnitt ist so groß wie die Arena.
- **Die Leere** am linken Bildrand (80 Einheiten breit, dunkel flimmernd): Wer darin steht, nimmt **40 % je Sekunde** (`CORRIDOR_VOID`, an der Unverwundbarkeit vorbei).
- Der Archivar fliegt am rechten Bildrand voraus und wirft **Geschossmuster** (je Treffer **15 %**, Prozent, `CORRIDOR_PAGES`, danach 0,8 s unverwundbar):
  - **Seitensturm:** eine senkrechte Reihe fliegender Seiten über die ganze Höhe mit einer Lücke von 2 Kacheln, alle 1,6 s; die Lücke wandert höchstens 3 Kacheln weiter.
  - **Runenspirale:** 12 Geschosse aus dem Buch in einer drehenden Spirale, 2 s lang.
  - **Bücherlawine:** Bücher fallen aus dem oberen Regal, 0,8 s vorher ein Schatten am Boden.
  - Reihenfolge: Seitensturm (8 s), Runenspirale (5 s), Bücherlawine (6 s), Seitensturm schneller (6 s).
- Nach ca. 25 s öffnet sich der Korridor ins Labyrinth (die Kamera hält an).

### 5.9 Labyrinth (Zwischenphase 2, Teil 2)

- Ein eigener Bereich, so groß wie die Arena (38 × 21 Kacheln). Die Kamera steht still.
- **Bei jedem Versuch zufällig** (Seed aus `rng` des Bosses): Zellen aus 2 × 2 Kacheln Gang plus 1 Kachel Wand. Erzeugt mit zufälliger Tiefensuche (perfektes Labyrinth), danach werden 10 % der inneren Wände entfernt (mehrere Wege). **15 %** der übrigen inneren Wände werden **blau-weiß** (blinkbar).
- Eingang links Mitte (Anschluss an den Korridor), Ausgang an einer zufälligen Zelle der rechten Seite.
- **Wände:** Gold hält Figur und Blink auf (der Blink endet davor), Blau-weiß hält nur die Figur auf. Feuerbälle fliegen über alle Wände (C10).
- **Suchstrahl:** 2 s nach dem Eintritt erscheint ein Lichtkegel von oben (Kreis, Radius 72) und folgt der Figur mit 150 Einheiten/s (Stufe 3: 160, Stufe 4: 170). Berührung: **35 %** (`MAZE_BEAM`), danach 1,0 s unverwundbar.
- **Zeitlimit 25 s** ab Eintritt. Danach schließt sich das Archiv: **Tod**.
- Am Ausgang: kurzer Lichtblitz, die Figur steht wieder am Startpunkt der Arena, Phase 3 beginnt.
- Schaffbarkeit: Der Generator verwirft Labyrinthe, deren kürzester Weg länger ist als 0,6 × 25 s × 400 = 6000 Einheiten.

### 5.10 Wut (8:00)

- 10 s vorher: Ansage „Das Archiv schließt sich…“ mit Countdown, die Ränder der Arena werden golden.
- Bei 8:00 Kampfzeit (Boss-Zeit, also mit „Hastig“ früher): **Tod**.

### 5.11 Bewegung des Bosses

- Er schwebt (kein Bodenkontakt, kümmert sich nicht um Abgrund) mit 90 Einheiten/s, hält 250–450 Einheiten Abstand zur Figur und bleibt im mittleren Drittel der Arena. Baustein `BossMover`.
- Während Runenfolge und Zeichen zeigen: steht still (Clip `cast`/`channel`).
- Kontaktschaden wie bei allen Bossen.

### 5.12 Takt und Überlagerung

- Große Mechaniken (Runenfolge-Wellen, Kristall-Fenster, Arena-Schlag) halten einen Mindestabstand von 5 s zueinander (`min_gap_between_big_mechanics_s`; Muster wie beim Seelenhirten). Fällt ein Termin in den Abstand, rückt er nach hinten.
- **Ausgenommen:** Spiegelschild und Grundangriffe. Das „Zeigen“ der Zeichen und die Runenfolge-Ansage zählen nicht als große Mechanik, nur ihre gefährlichen Fenster.

## 6. Arena-Umbau (Grundlage)

Heute ist die Arena ein Rechteck aus `ArenaConfig` (1800 × 1013, `ColorRect` als Boden), mit fester Kamera in der Mitte. Die Figur wird nur auf das Rechteck begrenzt (`ArenaGeometry.clamp_to_arena`) und höchstens durch einen Kreis (`PlayerConstraint`, Knochengefängnis). Der Archivar braucht mehr. **Alle Erweiterungen haben einen Standard, mit dem Warlock, Deathknight und Seelenhirte genau wie vorher laufen** (Test: deren bestehende Tests bleiben grün, ohne Änderung).

### 6.1 Eigene Arena-Größe je Boss

- `archivist_arena.tscn` setzt `arena_config = res://src/config/archivist/archivist_arena_config.tres` (1824 × 1008, Start 120 über dem unteren Rand). Die anderen Bosse behalten `arena_config.tres`.
- Prüfen, wo `ArenaConfig` außerhalb der Arena-Szene benutzt wird (Simulation, Vorschau). Wer die Arena des Archivars braucht, liest sie aus seiner Config.

### 6.2 Boden aus Kacheln: `ArenaFloor`

Neue reine Domain-Klasse `src/domain/combat/arena_floor.gd` (Regel 5, Regel 10: Kreis-Mathematik, keine Physik):

- Raster mit `cell_size` (48), Ursprung, Breite, Höhe; je Zelle ein `enum CellKind { FLOOR, VOID, WALL, BLINK_WALL }`.
- `is_walkable_at(point)`, `resolve_move(from: CircleHitbox, to_center: Vector2) -> Vector2`: Die Figur gleitet an gesperrten Zellen entlang (erst x, dann y, Kreis gegen Rechteck), läuft also nicht in Abgrund oder Wand.
- `resolve_blink(from: Vector2, target: Vector2, radius: float) -> Vector2`: Der Weg wird in Schritten von 8 Einheiten geprüft; eine **WALL**-Zelle beendet den Blink davor, **BLINK_WALL** und **VOID** nicht (Landung im Abgrund = Sturz, das prüft der Boss).
- `nearest_floor_center(point) -> Vector2` für die Rettung nach dem Sturz.
- Signal-frei, testbar, eine Instanz je Bereich (Arena, Korridor, Labyrinth).

`BossCharacter` bekommt:

```gdscript
## Der begehbare Boden (Abgrund und Wände). Standard: null = das ganze Rechteck ist Boden.
func get_floor() -> ArenaFloor:
	return null
```

Die Arena nutzt ihn in `_move_player` (nach `_player.advance`) und in `try_blink` (`resolve_blink` vor dem Setzen der Position). Das Knochengefängnis bleibt unverändert daneben bestehen.

### 6.3 Bereich und Kamera

```gdscript
## Wo sich die Figur gerade bewegen darf (Weltkoordinaten). Standard: die Arena.
func get_play_rect(arena_size: Vector2) -> Rect2:
	return Rect2(Vector2.ZERO, arena_size)

## Was die Kamera zeigt. Standard: die Arena. Die Arena setzt jeden Frame Position (Mitte) und
## Zoom (Einpassen wie bisher) danach.
func get_camera_rect(arena_size: Vector2) -> Rect2:
	return Rect2(Vector2.ZERO, arena_size)
```

- Die Arena ersetzt **jede** Begrenzung auf `arena_config.get_size()` durch `get_play_rect`: Bewegung, Blink, Feuerball verlässt den Bereich (`fireball_flight`), Fadenkreuz, Aufprall-Position. Die Domain-Funktionen bekommen dafür ein `Rect2` statt `Vector2 arena_size` (eine Überladung oder neue Funktion; die alten bleiben für bestehende Aufrufer).
- Korridor und Labyrinth liegen unterhalb der Arena in denselben Weltkoordinaten (Korridor ab y = 1400, Labyrinth rechts vom Korridor-Ende). So bleiben alle Positionen eindeutig.
- Die Kamera folgt `get_camera_rect` ohne Glätten (der Korridor scrollt gleichmäßig). Kamerawackeln bleibt wie bisher obendrauf.

### 6.4 Treffer mit Art: `MechanicHit`

```gdscript
## Treffer mit Prozent-Schaden oder tödlich (Abschnitt 4), seit dem letzten Abholen. Standard: keine.
func pull_mechanic_hits() -> Array[MechanicHit]:
	return []
```

- `MechanicHit` (Domain, `create`-Fabrik, Regel 4): `mechanic: CombatMechanic.Kind`, `kind: enum { PERCENT, LETHAL }`, `percent_of_max_hp: float`, `ignores_invulnerability: bool`.
- Die Arena holt sie nach `_boss.advance` ab und wendet sie nach der Tabelle in Abschnitt 4 an: Prozent über `_vitals.take_damage(max_hp × Anteil)` **ohne** `_defense.absorb_hit()` und **ohne** Stufen-Schadensfaktor; Tödlich setzt das Leben auf 0, **ohne** `_revive_with_feather()`.
- Auch an den `PlayerHitFilter` melden (Simulation, Leitfaden Punkt 10).

### 6.5 Figur versetzen

```gdscript
## Der Boss setzt die Figur an einen anderen Ort (Sturz, Fall in den Korridor, Ausgang des
## Labyrinths). Standard: Vector2.INF = nicht versetzen.
func pull_player_relocation() -> Vector2:
	return Vector2.INF
```

Die Arena setzt die Position direkt (wie beim Blink) und bricht einen laufenden Blink nicht ab.

### 6.6 Dunkelheit

Kein neuer Haken: Der Archivar zeichnet das Overlay als eigenes Kind mit hohem `z_index` über der Welt. Das HUD liegt schon in einem eigenen `CanvasLayer` und bleibt sichtbar. Die Position der Figur kennt er aus `advance(…, player, …)`.

## 7. Technik

### 7.1 Ordner und Klassen

```
src/domain/combat/archivist/
  archivist_state.gd          Zustand, Phasen-Ablauf, Kampfzeit, Wut (wie SoulShepherdState)
  archivist_phase.gd          enum Phase { OPENING, SEALS, DECAY, ESCAPE_CORRIDOR, ESCAPE_MAZE, DARKNESS }
  rune_sequence.gd            Raster, Folge erzeugen, Wellen, Prüfung „steht auf sicherem Feld“
  sigil_memory.gd             Zeichen wählen, Kristalle setzen, Treffer zählen, Ergebnis
  mirror_shield.gd            Takt, Ansage, aktiv, Rückwurf je Feuerball
  floor_collapse.gd           Platten, Schlag, Auswahl (zusammenhängend), Wiederaufbau, Sturz
  seal_order.gd               Reihenfolge, Treffer je Siegel, Rückschlag, Zeitlimit
  escape_corridor.gd          Scroll, Leere, Muster als Zeitplan
  corridor_pattern.gd         ein Muster (Seitensturm, Spirale, Lawine) als reine Daten + Takt
  maze_generator.gd           Tiefensuche, Schleifen, blinkbare Wände, Weglänge
  maze_run.gd                 Suchstrahl, Zeitlimit, Ausgang
  darkness_lights.gd          Lichtkreise (Figur, Boss, Laternen), Laternen-Zustand
  archivist_animation.gd      Zustand → Clip
  archivist_feasibility.gd    Schaffbarkeit (Abschnitt 12)
  archivist_info_builder.gd   Regeln-Fenster aus den Configs
src/domain/combat/arena_floor.gd, mechanic_hit.gd
src/domain/balancing/simulated_archivist.gd
src/config/archivist/
  archivist_gameplay_config.gd/.tres  (Sub-Resources je Mechanik, Abschnitt 12)
  archivist_visual_config.gd/.tres
  archivist_ui_config.gd/.tres        (Ansagen, Regeln-Texte)
  archivist_arena_config.tres
  archivist_tiers.tres                (src/config/boss_tiers/, wie die anderen)
  archivist_encounter_config.tres
src/features/boss_arena/
  archivist_arena.tscn, archivist_boss.gd/.tscn
  archivist/ (Body, Views, Shader: darkness.gdshader, rune_flash.gdshader)
```

- **Regel 5:** Kein `randf()`, keine Nodes in `domain/`. Zufall über `rng` des `BossCharacter` (Folgen, Zeichen, Kristall-Orte, Platten, Labyrinth), Zeit über `delta_ms`.
- **Regel 4:** Phasen und Zustände als Enums, Ergebnisse als Klassen (`RuneWaveOutcome`, `SigilOutcome` …).
- **Roster:** vierter Eintrag in `boss_roster.tres` (`boss_id = "archivist"`, Akzentfarbe `#E8B04A`, Porträt `Archivar_Idle`), Encounter in `GameContent.boss_encounters`, Name „Der Archivar“. Sofort wählbar.
- **Feature-Schalter:** in `feature_flags.tres` abschaltbar, ohne andere Bosse zu berühren.

### 7.2 Spielzeit des Bosses

Alle Zeiten des Archivars laufen über das `delta_ms`, das die Arena ihm gibt (bei „Hastig“ × 1,15). Das gilt auch für die Wut bei 8:00. Die Anzeige der Kampfzeit im HUD bleibt echte Zeit, der Countdown der Wut zeigt Boss-Zeit.

## 8. Sprites und Tileset

**Quelle:** von Claude gezeichnet, liegt schon im Projekt unter `assets/boss/Archivar/` (Daniel, 24.11.2026). Erste Etappe: nach `assets/boss/archivist/` und `assets/boss/archivist/arena/` umziehen (C18), `.import` neu erzeugen. `Arena_Vorschau.png` und `LIESMICH_Arena_Tileset.md` nach `docs/reference/archivist/`, `archiv_tiles_generator.py` nach `tools/archivist_art/`, dazu den Generator der Figur (`archivar_generator.py`, liegt in Daniels Boss-Ordner auf G: unter `Characters(100x100 split)\Archivar\`). `docs/sprites.md` und `docs/asset-lizenzen.md` ergänzen: **eigene Grafik, keine fremde Lizenz.**

Format: eine Zeile, 100 × 100 px je Bild, schaut nach rechts, links gespiegelt, Filter Nearest. **Skalierung 3.**

### 8.1 Der Archivar

| Datei | Bilder | Inhalt (1-basiert) | Clip und Verwendung |
|---|---|---|---|
| `Archivar_Idle.png` | 6 | Schweben, Saum flattert, Laterne pendelt | `idle`: 1–6, 6 fps, Schleife |
| `Archivar_Walk.png` | 8 | Gleiten, nach vorn geneigt | `walk`: 1–8, 10 fps, Schleife |
| `Archivar_Attack01.png` | 10 | Buch hebt sich, Runen steigen auf, **7 Freisetzen**, 8–10 zurück | `attack01`: 1–10, 14 fps, einmal, `release_frame` 7. Runengeschoss, Arena-Schlag. `rune_hold`: 4, gehalten (Runenfolge) |
| `Archivar_Attack02.png` | 12 | Buch über den Kopf, Lichtsäule, **6–9 halten**, 10–12 zurück | `attack02`: 1–5, 12 fps, dann `channel`: 6–9, 8 fps, Schleife, dann 10–12. Zeichen zeigen, Siegel-Reihenfolge |
| `Archivar_Attack03.png` | 8 | Buch an die Brust, Spiegel-Sechseck baut sich auf, **5–8 Schleife** | `shield_up`: 1–4, 4 fps (1 s), `shield_loop`: 5–8, 8 fps |
| `Archivar_Hurt.png` | 4 | **Bild 2 rot umrandet** | `hurt`: 1–4, 14 fps, Mindestabstand 600 ms |
| `Archivar_Death.png` | 10 | Laterne fällt, Robe sackt zusammen, Seiten verwehen | `death`: 1–10, 8 fps, einmal, bleibt auf 10 |

| Wert (Quell-Pixel) | Startwert | Herleitung |
|---|---|---|
| Skalierung | 3 | wie die Spielfigur und die Kacheln (C14) |
| Anker (Körpermitte) | (50, 40) | Kapuze y 19–36, Robe bis y 57, Mitte der Robe x 50 |
| Hitbox (Kreis) | Radius 11, Versatz (0, 4) | Robe ca. 24 px breit; Buch, Laterne, Seite zählen nicht |
| Mündung Runengeschoss | (+18, −5) vom Anker | Buchseite in Attack01 Bild 7 |
| Zeichen über dem Kopf | (+5, −44) vom Anker | über dem Buch in Attack02 Bild 6–9 |

### 8.2 Tileset und Objekte

Belegung, Masken und Animationen: `docs/reference/archivist/LIESMICH_Arena_Tileset.md` (gehört zu diesem PRD). Kurz:

- `archiv_tileset.png`: Kachel 16 px, als `TileSet` mit `TileMapLayer`, Skalierung 3. Boden, Risse, matte Runen, Abgrund, Abgrund-Kante, 16 ausgebrochene Ränder (Maske N1/O2/S4/W8), Bruch-Animation (8 Bilder), Regale, 16 goldene und 16 blau-weiße Wandstücke mit je 4 Bildern.
- Welche Kachel wohin: ein kleines Skript (`ArenaFloorView`) setzt die Kacheln aus dem `ArenaFloor` und rechnet beim Bruch die Zelle und ihre 4 Nachbarn neu. Kein Godot-Terrain nötig.
- Objekte (eine Zeile, Skalierung 3): `Runenfeld_*` (48 px = 3 Kacheln), `Laterne_*`, `Kristall_*`, `Zeichen.png` (6 Zeichen), `Siegel_*`, `Boden_Bruch.png`.

## 9. Optik der Effekte

Wie beim Warlock und Seelenhirten **in Godot erzeugt**, keine neuen Effekt-Assets. Jeder Effekt hat eine Optik-Resource und funktioniert mit `use_shader = false`.

| Effekt | Umsetzung |
|---|---|
| Runengeschoss | Arkankugel umgefärbt: Kern `#FFF6C8`, Glühen `#E8B04A`, Schweif Gold → transparent |
| Runen-Welle | `Runenfeld_Explosion` auf allen Feldern außer dem sicheren; außerhalb des Rasters ein goldener Lichtblitz (Vollfläche, 120 ms, additiv) mit Kamerawackeln 4 px |
| Takt-Ring | weißer Ring, zieht sich in 0,35 s auf dem sicheren Feld zusammen (`Line2D`-Kreis) |
| Spiegelschild | Sechseck aus `Line2D` (blau-weiß `#E6EEF5`/`#A9BFD0`), wandernder Glanzpunkt, Füllung 15–20 % Deckkraft. Rückwurf: Linie vom Boss zur Figur, 150 ms |
| Zeichen über dem Kopf | `Zeichen.png`-Bild, Skalierung 3, Lichtsäule aus dem Sprite, kurzer Funkenstoß beim Erscheinen und Verschwinden |
| Kristall-Fenster | Kristall wächst (Skalierung 0 → 1, 300 ms), darüber sein Zeichen, Countdown-Ring um jeden Kristall |
| Decke stürzt ein | Bildschirm wackelt 12 px, Steine fallen (Partikel), Schwarzblende |
| Arena-Schlag | Kamerawackeln 8 px, Staubpartikel an den reißenden Platten |
| Leere im Korridor | dunkles Flimmern am linken Rand (Shader oder Gradient), Partikel ziehen nach links |
| Suchstrahl | weißer Lichtkreis mit weichem Rand, Staubkörnchen darin |
| Dunkelheit | `darkness.gdshader` (Abschnitt 5.6), Lichtränder weich (16 Einheiten Verlauf) |
| Wut | goldener Rand der Arena wird dicker, Countdown oben |

## 10. Stufen und Affixe

`src/config/boss_tiers/archivist_tiers.tres`:

| Stufe | Affixe | Mechanik-Stufe (eigene Config `tier_tuning`) | Belohnung |
|---|---|---|---|
| 1 | – | Grundwerte | Beute-PRD |
| 2 | Hastig | Runenfolge +1 Schritt | Beute-PRD |
| 3 | Hastig, Wütend | + Zeichen nur 0,7 s sichtbar, Siegel-Reihenfolge 0,5 s je Siegel, Suchstrahl 160 | Beute-PRD |
| 4 | Hastig, Wütend, Seelenkälte | + Runenfolge +2 Schritte (statt +1), Lichtkreis 140, Suchstrahl 170 | Beute-PRD |

- `hp_curve` exponentiell 1,10, `damage_curve` exponentiell 1,05, `speed_curve` wie Seelenhirte. `base_recommended_power` = 420 (C13).
- **Nicht** auf seinen Stufen: Ungeduldig (passt nicht zu 8 Minuten), Zäh (er heilt nicht bei Fehlschuss), Gepanzert (verlängert nur, keine neue Anforderung).
- `ArchivistTierTuning` (Sub-Resource, ein Eintrag je Stufe): `rune_length_bonus`, `sigil_show_s`, `seal_order_step_s`, `light_radius`, `maze_beam_speed`. Der Boss liest seine Stufe aus `tier_modifiers` (falls `BossTierModifiers` die Stufennummer nicht kennt: Feld `tier: int` ergänzen, Standard 1).
- „Wütend“ wirkt nur auf normalen Schaden (Grundangriffe, Kontakt), nicht auf Prozent oder Tod (Abschnitt 4).

## 11. Simulation und Balancing

**Pflicht laut Leitfaden.** Die Geometrie von Runenfeldern, Korridor und Labyrinth simuliert die Simulation nicht; sie würfelt je Mechanik mit einer Ausweich-Chance.

- Neue `CombatMechanic.Kind`: `ARCHIVIST_BOLT`, `RUNE_WAVE`, `SIGIL_COLLAPSE`, `SEAL_BACKLASH`, `MIRROR_REFLECT`, `FLOOR_FALL`, `CORRIDOR_PAGES`, `CORRIDOR_VOID`, `MAZE_BEAM`. Der Kommentar „tödliche Schadens-Checks sind keine Mechanik“ bekommt einen Satz dazu: Beim Archivar sind tödliche Mechaniken **ausweichbar** (Gedächtnis), deshalb stehen sie hier.
- Ausweich-Chancen in `SimulationAssumptionsConfig` (Startwerte): Runengeschoss 0,7 · Runen-Welle 0,93 je Welle · Zeichen 0,95 · Siegel-Reihenfolge 0,95 je Siegel · Spiegelschild 0,9 je Schild · Sturz 0,9 je Schlag · Korridor-Geschosse 0,75 je Muster · Leere 0,98 · Suchstrahl 0,8 · Labyrinth rechtzeitig 0,95.
- `SimulatedArchivist` (Vorlage `simulated_warlock.gd`): Phasen nach Zeit, Zwischenphasen als Zeitfenster mit Würfen, Phase 3 mit echter Schadensrechnung gegen das skalierte Leben. Eintrag in `BossSimulationRunner.create_boss`, Configs in die Annahmen, Test vergleicht mit der Szene.
- `time_limit_s` der Simulation (600) reicht für 8 Minuten.
- **Leiter:** `docs/LEITFADEN_Neuer_Boss.md` bekommt Sprosse 7 „Archivar · 420 (Mechanik-Boss, Ausrüstung hilft kaum)“ und unter Checkliste Punkt 3 den Satz: „Ausnahme Archivar: Phasen nach Zeit, Kampf bis 8 Minuten (PRD Boss4, C1).“
- **Erwartung an die Simulation:** Die Erfolgsquote soll sich zwischen den Referenzfiguren **kaum** unterscheiden (Ziel: Abstand höchstens 15 Prozentpunkte zwischen nackt und Endgear). Liegt der Abstand höher, hilft die Ausrüstung zu viel: Anteil der Skalierung erhöhen, nicht die Mechaniken schwächen.

## 12. Config und Schaffbarkeit

`ArchivistGameplayConfig` mit einer `@export_group`/Sub-Resource je Mechanik (Regel 8), jedes `@export` mit `##`-Kommentar:

`life` (max_hp, hp_scaling_share, damage_scaling_share, phase_floors) · `timeline` (Phasendauern, Zeitlimits, enrage_at_s, min_gap_between_big_mechanics_s) · `bolt` · `mirror_shield` · `rune_sequence` (je Phase: Raster, Länge, Rückwärts-Chance, Leuchtzeit, Schrittweite, Wellenabstand, Termine) · `sigil` · `floor_collapse` · `seals` · `corridor` (Scrolltempo, Länge, Leere, Muster als Array von `CorridorPatternDef`) · `maze` (Zellgröße, Schleifen-Anteil, Blink-Anteil, Strahl, Zeitlimit, max_path_share) · `darkness` (Radien, Laternen-Positionen, Brenndauer, Abklingzeit, Deckkraft) · `movement` · `tier_tuning: Array[ArchivistTierTuning]`.

**`validate()` (Regel 8), dazu `ArchivistFeasibility` (wie beim Seelenhirten), beides mit der Grundfigur und dem höchsten Tempo-Faktor aller Stufen (1,15):**

1. Runenfolge: Wellenabstand ÷ 1,15 ≥ weitester erlaubter Schritt ÷ 400 × 1,15 (je Phase).
2. Runenfolge: Ansage + Zeigen + Sammeln reichen, um vom weitesten Punkt der Arena das erste Feld zu erreichen.
3. Siegel: (Treffer je Siegel × Siegel × 0,5 s + 4 × 3 s Laufen) ≤ Zeitlimit ÷ 1,15.
4. Kristalle: Treffer × 0,5 s + Weg zum weitesten Kristall ÷ 400 ≤ Fenster ÷ 1,15.
5. Korridor: Scrolltempo × 1,15 < 400 × 0,85.
6. Labyrinth: `max_path_share` × Zeitlimit ÷ 1,15 × 400 ≥ längster erlaubter Weg; Strahltempo × 1,15 < 400 × 0,5.
7. Dunkelheit: kleinster Lichtradius ÷ (Geschosstempo Phase 3 × 1,15) ≥ 0,6 s.
8. Phase 3: Phasengrenze 2 (0,4) × max_hp ≤ Grundschaden/s × 0,5 × kürzeste Dauer von Phase 3.
9. Zerbrechende Arena: höchstens 45 % Abgrund und die Platten jeder Runenfolge-Phase reichen für eine Folge mit mindestens 4 Schritten.

Zu jeder Regel ein Test mit absichtlich kaputtem Wert.

## 13. Regeln-Fenster, Enzyklopädie, Ansagen, Sounds, Debug

- **Regeln-Fenster** (Regel 12, Knopf „Boss-Regeln“ im Pausenmenü): je Mechanik ein Abschnitt aus den Configs mit Zahlen, dazu „Ablauf“, „Was die Ausrüstung bewirkt“ (Prozent-Schaden, Funkenschild, Feder, Treffer statt Schaden, Skalierung) und „Farben“ (Gold = Gefahr, Blau-weiß = Blink). Neue Begriffe als `StatTermDef`: „Prozent-Schaden“, „Tödlich“, „Phasengrenze“.
- **Enzyklopädie:** Kapitel „Bosse“ bekommt den Archivar (Angriffe, Phasen, Stufen). Beute erscheint als „???“, bis das Beute-PRD da ist.
- **Ansagen** (oben Mitte, `announced`): „Das Archiv öffnet sich“, „Der Archivar öffnet das Buch“, „Rückwärts!“, „Spiegelschild!“, „Merk dir das Zeichen“, „Welches Zeichen?“, „Brich die Siegel in der richtigen Reihenfolge“, „Der Boden zerbricht!“, „Flieh!“, „Finde den Ausgang“, „Es wird dunkel…“, „Das Archiv schließt sich…“.
- **Sounds** (`SoundEvent`, Auswahl aus `SoundEffekte/_Auswahl_Spiel_Godot`): Runen-Leuchten (ein Ton je Feld, steigend: hilft beim Merken), Rückwärts, Welle, Spiegelschild, Rückwurf, Zeichen, Kristall zerstört, Decke, Siegel-Treffer, Siegel gebrochen, Platte reißt, Sturz, Korridor-Muster, Labyrinth-Ausgang, Laterne, Wut-Countdown.
- **Debug:** siehe 13.1.

### 13.1 Debug: in jede Phase springen

Wunsch von Daniel (25.11.2026): Zum Testen direkt in jede Phase springen, ohne den Kampf von vorn zu spielen. Ohne das ist ein 8-Minuten-Kampf nicht testbar. Nur im Debug-Build (`OS.is_debug_build()`) und nur gegen den Archivar.

**Tasten** (neue Actions in der InputMap, `project.godot`). Wie beim Seelenhirten auf Buchstaben, weil F1–F8 im Godot-Editor das laufende Spiel steuern. Geprüft am 25.11.2026: N, B, M und C sind frei (belegt sind u. a. 1–6, 7–0, G, H, U, I, O, P, J, K, L, R, X, F, W, A, S, D, Leertaste).

| Taste | Action | Wirkung |
|---|---|---|
| **N** | `debug_archivist_next_section` | Springt an den **Anfang des nächsten Abschnitts** (Phase 1 → Siegel → Phase 2 → Korridor → Labyrinth → Phase 3 → Wut-Test → wieder Phase 1) |
| **B** | `debug_archivist_restart_section` | Startet den **aktuellen Abschnitt neu**, zum Üben einer Mechanik |
| **M** | `debug_archivist_jump_menu` | Öffnet und schließt die **Sprungliste** unten rechts: ein Knopf je Abschnitt, ein Klick springt direkt dorthin |
| **C** | `debug_archivist_show_solution` | Zeigt und verbirgt die **Lösung**: Ziffern der Folge auf den Runenfeldern, das gezeigte Zeichen, die Siegel-Reihenfolge, den Weg durch das Labyrinth |
| G | `debug_invulnerable` (gibt es schon) | Spieler unverwundbar, wie bei den anderen Bossen |

**Abschnitte** (`enum ArchivistSection`, in dieser Reihenfolge):

| Abschnitt | Kampfzeit nach dem Sprung | Boss-Leben | Ort und Boden | Figur steht |
|---|---|---|---|---|
| Phase 1 | 0:00 | 100 % | ganze Arena | am Startpunkt |
| Zwischenphase 1 „Siegel“ | 2:00 | 70 % | ganze Arena, Siegel erscheinen, Reihenfolge wird gezeigt | am Startpunkt |
| Phase 2 | 2:40 | 70 % | ganze Arena, der Zerfall beginnt von vorn | am Startpunkt |
| Korridor | 4:40 | 40 % | Anfang des Korridors, die Kamera läuft los | am Korridor-Start |
| Labyrinth | 5:05 | 40 % | neues zufälliges Labyrinth | am Eingang |
| Phase 3 | 5:30 | 40 % | ganze Arena, dunkel, alle Laternen aus | am Startpunkt |
| Wut-Test | 7:50 | 40 % | wie Phase 3, 10 s vor der Wut | wo sie gerade steht |

Die Kampfzeiten rechnet der Code aus der `timeline`-Config (Phasendauern und Zeitlimits nacheinander), sie stehen nicht fest im Code. Ändert sich eine Dauer, wandern die Sprungziele mit.

**Was ein Sprung macht** (`ArchivistState.jump_to(section)`, reine Domain, testbar):
1. Alle laufenden Mechaniken enden sofort, ihre Ansichten verschwinden: Geschosse, Runenfolge, Kristalle und gemerktes Zeichen, Siegel, Spiegelschild, Platten-Brüche, Korridor-Muster, Suchstrahl. Noch nicht angewendete `MechanicHit`s werden verworfen.
2. Kampfzeit, Phase, Boss-Leben und Phasengrenze kommen aus der Tabelle. Alle Takte beginnen neu, als hätte der Abschnitt gerade begonnen; „erstes Mal x s nach Beginn“ gilt also auch nach einem Sprung.
3. Boden: Arena-Abschnitte bekommen die ganze Arena zurück, das Labyrinth wird neu gewürfelt.
4. Figur: volles Leben, Blink bereit, 1 s unverwundbar, am Startpunkt des Abschnitts (über `pull_player_relocation`).
5. Die Kamera springt sofort mit, ohne Übergang und ohne Schwarzblende.
6. Ansage oben in der Mitte: „Debug: Phase 2“ (Name des Abschnitts).

**Ein Lauf mit Sprung zählt nicht:** Sobald in einem Kampf einmal gesprungen wurde (N, B oder Sprungliste), wird er **nicht gebucht**: kein Versuch, kein Sieg, keine Bestzeit, keine Beute. `BossEncounter` merkt sich das (`used_debug_jump`). Oben links steht dann klein „Debug-Lauf“. So verfälscht das Testen keine Statistik.

**Anzeige beim Testen:** Ist die Debug-Ansicht an (Taste H, gibt es schon), steht oben links eine Zeile mit Abschnitt, Kampfzeit (Boss-Zeit), Boss-Leben in Prozent und der nächsten Mechanik mit Restzeit, z. B. „Phase 2 · 3:12 · 58 % · Arena-Schlag in 4,1 s“.

**Mechaniken sofort auslösen:** In der Sprungliste stehen unter den Abschnitten weitere Knöpfe, ohne eigene Taste: Runenfolge, Zeichen, Spiegelschild, Arena-Schlag (nur in Phase 2), alle Laternen an, Dunkelheit an/aus, Labyrinth neu würfeln.

**Umsetzung:** `ArchivistDebugControls` nach dem Muster von `soul_shepherd_debug_controls.gd`: Knöpfe ohne Fokus (die Leertaste blinkt weiter), `SecondaryButton`, nur Signale nach oben („call down, signal up“). Eingehängt in `BossArena._install_boss_debug_controls`. Die Arena ruft `trigger_archivist_debug(...)` mit derselben Sperre wie beim Seelenhirten (`is_debug_build` und `_is_fighting()`); im Release-Build tun Tasten und Knöpfe nichts. Abschnitte, die in einer frühen Etappe noch nicht gebaut sind, stehen ausgegraut in der Liste („kommt in Etappe 6“), N überspringt sie.

## 14. Beute

Später, eigenes PRD (Daniel, 25.11.2026). Bis dahin: `BossLootTable` „archivist“ ohne Items, kein `material_loot`, der Ergebnis-Bildschirm zeigt nur Sieg, Zeit und Bestzeit. Der Config-Test „jede Boss-ID hat eine Beutetabelle“ bleibt grün.

## 15. Tests

- **Arena-Grundlage:** `ArenaFloor` (Gleiten an Wand und Abgrund, Blink endet vor goldener Wand, geht durch blau-weiße, Landung im Abgrund), `get_play_rect` und `get_camera_rect` mit Standard = altes Verhalten, `MechanicHit` (Prozent am Funkenschild vorbei, Tödlich an der Feder vorbei, Unverwundbarkeit nach Tabelle), `pull_player_relocation`.
- **Bestehende Bosse:** Alle Tests von Warlock, Deathknight und Seelenhirte laufen ohne Änderung grün.
- **Runenfolge:** Folge hält Schrittweite ein, nie zweimal dasselbe Feld hintereinander, rückwärts kehrt die Wellen um, Welle tötet nur außerhalb des sicheren Felds, Felder auf Abgrund nie in der Folge, Kürzung bei wenig Feldern.
- **Zeichen:** 4 verschiedene Zeichen, genau eines richtig, falscher Kristall erst nach 3 Treffern tödlich, Zeitlimit tödlich, Abstände der Kristalle.
- **Spiegelschild:** Rückwurf je Feuerball 10 %, Glutorbit ohne Rückwurf, kein Schaden am Boss.
- **Siegel:** Reihenfolge, Rückschlag setzt alle zurück, Treffer statt Schaden (ein Krit zählt 1), Zeitlimit.
- **Zerbrechende Arena:** zusammenhängend, höchstens 45 %, Wiederaufbau erst nach der Animation begehbar, Sturz 40 % und Rettung auf die nächste Platte.
- **Korridor:** Leere 40 %/s, Lücke im Seitensturm wandert höchstens 3 Kacheln, Ende nach Plan.
- **Labyrinth:** gleicher Seed = gleiches Labyrinth, Ausgang erreichbar, kürzester Weg ≤ Grenze, Anteil blau-weißer Wände, Strahl langsamer als die Figur.
- **Dunkelheit:** Laterne zündet mit einem Treffer, brennt 10 s, Abklingzeit; Lichtkreise in Phase 3.
- **Phasen:** Phasengrenzen 70 %/40 % (Schutz), Zwischenphasen enden beim Lösen, Wut bei 8:00 Boss-Zeit, „Hastig“ verkürzt alles.
- **Sprites:** jeder Clip innerhalb seines Sheets (Idle 6, Walk 8, Attack01 10, Attack02 12, Attack03 8, Hurt 4, Death 10), `release_frame` 7, Zustand → Clip.
- **Config:** jede `.tres` lädt, `validate()` leer; je Regel aus Abschnitt 12 ein Test mit kaputtem Wert.
- **Debug-Sprung:** Jedes Sprungziel liegt bei der Kampfzeit aus der `timeline`-Config; nach jedem Sprung ist der Zustand gültig (Phase, Leben, Phasengrenze, ganzer Boden, keine alten Mechaniken, keine offenen `MechanicHit`s); N läuft einmal ringsum; B startet den Abschnitt neu; ein Kampf mit Sprung wird nicht gebucht; im Release-Build tut keine Taste etwas.
- **Simulation:** `test_every_boss_and_dungeon_can_be_simulated` grün, Roster mit vier Bossen.

## 16. Etappen für Claude Code

Nach jeder Etappe `tools/check.ps1` grün, Commit, kurzer Bericht, Stopp. Logik und Szenen in getrennten Commits (Regel 7). Die Optik eines Effekts entsteht in derselben Etappe wie seine Mechanik. **Jede Etappe macht ihren Abschnitt über die Sprungliste erreichbar** (Abschnitt 13.1), damit Daniel ihn sofort testen kann.

1. **Assets und Gerüst:** Umzug der Assets (Abschnitt 8), `docs/sprites.md`, `docs/asset-lizenzen.md`. Configs mit Startwerten, `ArchivistState` mit Phasen nach Zeit und Wut, Szene, eigene Arena-Config, Roster, Akzentfarbe, Feature-Schalter, Sprites und Clips, Bewegung, Runengeschoss, leere Beute. **Debug-Sprung von Anfang an** (Abschnitt 13.1): Tasten N, B, M, C, Sprungliste, `jump_to`, „Debug-Lauf“ wird nicht gebucht. **Die Arena ist noch ein Rechteck.**
2. **Arena-Grundlage** (Abschnitt 6): `ArenaFloor`, `get_play_rect`, `get_camera_rect`, `MechanicHit`, `pull_player_relocation`, Domain-Funktionen mit `Rect2`. Kein sichtbarer Unterschied bei den anderen Bossen. Boden des Archivars als `TileMapLayer` aus dem Tileset.
3. **Phase 1:** Runenfolge (3 × 3) und Spiegelschild, Phasengrenze 70 %.
4. **Zwischenphase 1:** Siegel.
5. **Phase 2:** zerbrechende Arena, Runenfolge 4 × 4 mit Rückwärts, Zeichen merken, Phasengrenze 40 %.
6. **Zwischenphase 2:** Korridor mit Kamera-Scroll und Mustern, dann Labyrinth-Generator, Wände, Blink-Regeln, Suchstrahl.
7. **Phase 3:** Dunkelheit, Laternen, Runen und Kristalle im Licht, Takt aller Mechaniken, Wut.
8. **Stufen und Simulation:** `archivist_tiers.tres`, `tier_tuning`, Mechaniken in `CombatMechanic`, `SimulatedArchivist`, Simulation rechnen und Ergebnis berichten (Abschnitt 11).
9. **Abschluss:** Schaffbarkeits-Prüfung, Regeln-Fenster, Enzyklopädie, Ansagen, Sounds, Patchnotes/CHANGELOG, Leitfaden-Zeile, `01_STAND_IMPLEMENTIERT.md`.

**Vor dem Start lesen:** `CLAUDE.md`, `docs/LEITFADEN_Neuer_Boss.md`, `docs/migration/PATTERNS.md`, `docs/sprites.md`, `docs/PRD_Boss3_Seelenhirte.md` (Aufbau als Vorlage), `src/features/boss_arena/boss_arena.gd`, `boss_character.gd`, `soul_shepherd_boss.gd`, `warlock_debug_buttons.gd`, `src/domain/combat/soul_shepherd_state.gd`, `arena_geometry.gd`, `player_constraint.gd`, `player_movement.gd`, `blink_ability.gd`, `fireball_flight.gd`, `arcane_orb_ability.gd`, `encounter_scaling.gd`, `mechanic_gap.gd`, `player_hit_filter.gd`, `src/domain/balancing/simulated_warlock.gd`, `boss_simulation_runner.gd`.

## 17. Abnahmekriterien

1. „Der Archivar“ steht als vierter Boss in der Auswahl (Kachel in Archiv-Gold, bewegtes Porträt), mit Versuchen, Siegen, Bestzeit und 4 Stufen. Die anderen drei Bosse verhalten sich wie vorher.
2. Der Kampf läuft in der Reihenfolge aus Abschnitt 2. Phase 1 und 2 dauern 120 s, die Zwischenphasen enden beim Lösen, bei 8:00 Boss-Zeit stirbt die Figur.
3. Runenfolge: Bei jeder Welle überlebt nur, wer auf dem richtigen Feld steht. Rückwärts wird angesagt. In Phase 3 sieht man die leuchtenden Felder nur im Licht.
4. Zeichen: Das Zeichen ist 1 s sichtbar, 20 s später stehen 4 Kristalle. Der richtige mit 3 Treffern rettet, ein zerstörter falscher oder das Zeitlimit tötet.
5. Spiegelschild: Jeder Feuerball im Schild kostet 10 % des Lebens, der Boss nimmt keinen Schaden. Glutorbit wirft nichts zurück.
6. Siegel: Die Reihenfolge wird einmal gezeigt. Ein falscher Treffer setzt alle zurück und kostet 30 %. Nach 40 s ohne Erfolg: Tod.
7. Arena: Platten reißen mit sichtbarer Warnung, die Figur läuft nicht in den Abgrund, ein Blink hinein kostet 40 % und setzt sie auf die nächste Platte. Später fügen sich Platten wieder zusammen.
8. Korridor: Die Kamera scrollt, die Leere links tut weh, die Muster haben immer eine Lücke. Danach ein Labyrinth, das bei jedem Versuch anders ist; goldene Wände halten den Blink auf, blau-weiße nicht.
9. Dunkelheit: Nur Lichtkreise sind sichtbar, Laternen zünden mit einem Treffer.
10. Ausrüstung: Funkenschild und Phönixfeder retten nicht vor Prozent-Schaden bzw. tödlichen Mechaniken. Siegel, Kristalle und Laternen brauchen gleich viele Treffer mit und ohne Ausrüstung. In den Zwischenphasen heilt nichts.
11. Ohne Ausrüstung und mit „unverwundbar“ im Debug-Build ist jedes Fenster zu schaffen. `validate()` und die Schaffbarkeits-Prüfung melden nichts.
12. Debug-Build: Mit N (nächster Abschnitt) oder der Sprungliste (M) ist jeder Abschnitt in unter 5 s erreichbar, B startet ihn neu, C zeigt die Lösung. Ein Kampf mit Sprung erscheint nicht in Versuchen, Siegen oder Bestzeit.
13. Alle Effekte sind in Godot erzeugt und funktionieren mit `use_shader = false`. Jeder Wert steht kommentiert in einer `.tres` und wirkt nach Änderung.
14. Boss-Regeln-Fenster und Enzyklopädie erklären alle Mechaniken mit den Zahlen aus den Configs.
15. Die Simulation läuft für den Archivar; ihr Ergebnis steht im Abschluss-Bericht.
16. Alle Tests grün, keine Fehler oder Warnungen im Godot-Output.

## 18. Offen / später

- **Beute** (eigenes PRD), danach: zählt der Archivar für das Wachsen des aktiven Rasters? (C16)
- **Balancing nach den ersten Läufen:** Grundleben, Phasengrenzen, Längen der Folgen, Wellenabstand, Zeitlimits, Prozente, Lichtradius.
- **Sprite-Feinschliff:** Walk unterscheidet sich kaum von Idle; in Attack02 läuft der Arm kurz über die Gesichtsöffnung. Mit `tools/archivist_art/` neu erzeugbar.
- **Übungsmodus:** Ohne Kontrollpunkte wäre ein Training einzelner Mechaniken für Spieler hilfreich (z. B. „nur Runenfolge“). Bewusst nicht Teil dieses PRDs.
