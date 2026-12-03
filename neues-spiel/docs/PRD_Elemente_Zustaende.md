# PRD – Elemente und Zustände (Build-Vielfalt, Teil 1 von 6)

**Projekt:** TheEndboss – Godot 4.7.2 (GDScript)
**Bereich:** Kampf im Dungeon (Treffer, Gegner, Elite), Charakterwerte, Runen, Regeln-Fenster, Enzyklopädie
**Stand:** 03.12.2026 · Version 1.2 (Fragen F1–F4 beantwortet, Frost gegen Bosse ergänzt) · Entwurf von Claude Code nach dem Gespräch mit Daniel
**Gilt zusammen mit:** `CLAUDE.md` im Spielordner (Regeln 1–14), `PRD_Staebe_Runen_Passivbaum.md`, `PRD_Feuerball_Talentbaum.md`, `PRD_Dungeon_Skalierung.md`, `PRD_Rahmen_Umrandung.md`. Bei Abweichungen gilt der Code.
**Folge-PRDs:** 2 `PRD_Zauber_Kettenblitz_Pulsschlag.md` · 3 `PRD_Barriere_Schwarzglut_Verderben.md` · 4 `PRD_Berufungen_Passivbaum.md` · 5 `PRD_Zauber2_Ausloeser_Runenwoerter.md` · 6 `PRD_Talentbaeume_Zauber.md`.

> **Pfade:** Code liegt unter `res://src/...`. Namen und Pfade hier sind Vorschläge. Bestehende Strukturen erweitern, Abweichungen im Etappen-Bericht nennen. Alle Zahlen sind Startwerte; das Balancing kommt später.

---

## 0. Entscheidungen (Daniel, 03.12.2026)

| Thema | Entscheidung |
|---|---|
| Elemente | **Feuer, Frost und Blitz**, je mit einem Zustand: Brand, Unterkühlung (bis Einfrieren), Schock. |
| Brand | Wird der **allgemeine Feuer-Zustand**. Die Feuerball-Talente verstärken ihn, statt ihn zu erfinden; ihre Texte ändern sich. |
| Gegner | Normale Gegner bekommen **Schwächen und Resistenzen**. **Elite:** Die Resistenz des Gegnertyps verdoppelt sich, die Schwäche bleibt (F3). **Bosse** haben vorerst weder Schwäche noch Resistenz. |
| Resistenz je Dungeon-Stufe | **Ab Stufe 5 bekommen Gegner mit jeder Stufe 5 Prozentpunkte mehr Resistenz, höchstens 75 %.** |
| Zustände im Boss-Kampf (F1) | **Brand und Schock wirken auch gegen Bosse.** Frost verlangsamt Bosse nicht und friert sie nicht ein. Stattdessen **füllt sich eine Frostleiste; ist sie voll, nimmt der Boss rund 5 s lang 20 % mehr Schaden** (Daniel, zweite Antwort am 03.12.2026). |
| Schock (F2) | **Krits auf geschockte Gegner machen mehr Schaden.** Kein Überschlag. |
| Heutige Läufe (F4) | Dass der Basis-Brand Feuer-Builds stärker und Kultisten zäher macht, ist bis zum Feintuning in Ordnung. |
| Optik | **„Das muss Highend sein.“** Elemente und Zustände werden so gut gemacht, wie es mit Godot geht (Abschnitt 6.5). |
| Neue Werte | **Wirkungsbereich** und **Zustandsstärke** kommen als Charakterwerte dazu. Keine Attribute (Stärke, Intelligenz, Geschick), kein Mana. |
| Power-Budget | Wird für diese Inhalte **vorerst ignoriert**: Neues zählt nicht zur gemessenen Spielerstärke, die Budget-Tests bleiben grün. Über das Power-Level wird nach Umsetzung und Feintuning gesprochen. |

> **Hinweis zu Regel 13:** Die vier Grenzwerte in `balancing_ladder.tres` werden in diesem PRD nicht angefasst. „Zählt nicht zur Spielerstärke“ heißt: Die neuen Werte und Runen haben in `PlayerPower` das Gewicht 0 bzw. den Faktor 1.

---

## 1. Ziel

1. **Schaden hat eine Art.** Heute ist alles Feuer und nichts fragt danach. Mit drei Elementen wird die Wahl des Zaubers und der Runen eine Antwort auf den Dungeon.
2. **Zustände gehören allen Zaubern.** Brand, Versengen und Verlangsamen stecken heute nur im Feuerball-Talentbaum. Künftig löst jedes Element seinen Zustand aus, und Talente, Runen und Baum verstärken ihn.
3. **Zwei Werte, die Builds lenken.** Angriff und Krit will jeder Build. Wirkungsbereich und Zustandsstärke wollen nur bestimmte Builds.
4. **Sofort spielbar.** Solange es nur Feuerzauber gibt, machen zwei Wechsel-Runen den Feuerball zu Frost oder Blitz. Damit sind alle drei Zustände im Spiel erreichbar, bevor PRD 2 neue Zauber bringt.

**Grundprinzip:** Keine Zahl im Code, alle Werte in `.tres` mit deutschem `##`-Kommentar (Regel 8). Zufall nur über übergebenes RNG (Regel 5). Logik und Szenen in getrennten Commits (Regel 7).

---

## 2. Ist-Stand (gelesen am 03.12.2026)

| Bereich | Heute | Datei |
|---|---|---|
| Tags | `AbilityTag.Tag`: PROJECTILE 1, AREA 2, FIRE 4, AURA 8, MOVEMENT 16. Die Liste `@export_flags("Projektil:1", …)` steht wörtlich in fünf Dateien. Kein Effekt filtert heute auf Feuer (vorkommende Masken: 1, 10, 0). | `ability_tag.gd`; `ability_traits.gd`, `ability_upgrade_option.gd`, `area_bonus_effect.gd`, `damage_bonus_effect.gd`, `support_rune_def.gd` |
| Treffer | `AbilityHit` trägt Ziel, Schaden, Krit, Lebensraub-Koeffizient, Quelle, `talents: FireballTalents`, Rückstoß, `is_burn`. Ein Element kennt er nicht. | `ability_hit.gd` |
| Anwendung | `DungeonHitApplier.apply`: Schaden × Mantel-Verwundbarkeit × Versengen × Brennpunkt, dann Schadenszahl, dann Talente (Versengen, Brand, Rückstoß, Aufprall). | `dungeon_hit_applier.gd` |
| Brand | `EnemyBurn.ignite(talents: FireballTalents, hit_damage, source_id)`: nur über das Feuerball-Talent „Brand“ (3 s, 15 % des Treffers je Sekunde, Takt 0,5 s). Es gilt der stärkere Brand, die Zeit wird aufgefrischt. `ignite` bekommt den Schaden **nach** allen Faktoren. Die Takte laufen als Treffer mit `is_burn = true` wieder durch `apply` (`enemy_horde.gd`). | `enemy_burn.gd`, `burn_effect.gd` |
| Versengen | Talent: Gegner nimmt 3 s lang 10 % mehr Schaden aus allen Quellen; Zunder stapelt es. | `dungeon_enemy.gd`, `scorch_effect.gd` |
| Verlangsamen | Talent Gegenwind: gestoßene Gegner sind 1,5 s lang 30 % langsamer. | `enemy_talent_marks.gd` |
| Gegner | `EnemyDef` (abstrakt) mit Leben, Tempo, EP, Beute. Sechs Gegner: Skelett-Krieger, Skelett-Schütze, Kultist, Ghul, Seuchen-Ghul, Schatzgoblin. Keine Resistenzen. | `dungeon/enemy_def.gd`, `dungeon/enemies/` |
| Elite | `EliteMultipliers`: Leben ×4, Schaden ×1,5, Größe, EP. | `dungeon/scaling/elite_multipliers.gd` |
| Werte | Acht `Stats.StatKey`. Ein neuer Wert braucht: Enum, `_build_definitions()`, `StatBlock`, `FinalStats`, `CharacterConfig`. `frame_types.tres` speichert die Werte eines Rahmen-Typs als Zahl (`stats = Array[int]([0])`). | `stats.gd`, `frames/frame_types.tres` |
| Radius | `AreaBonusEffect` addiert Prozente in `AbilityEffectTally.area_bonus_percent`, für Fähigkeiten mit Tag Fläche oder Aura. | `area_bonus_effect.gd`, `ability_effect_tally.gd` |
| Runen | Sieben Unterstützungs-Runen, drei Stufen, `effects_by_level`. Der Händler verkauft drei Runen der Stufe 1 für je 120 Gold. | `runes/rune_catalog.tres`, `economy/shop_config.tres` |
| Platz | `dungeon_world.gd` hat 997, `boss_arena.gd` 990 von 1000 Zeilen. | – |

---

## 3. Scope

**In Scope:**
- Element als Eigenschaft jeder Fähigkeit und jedes Treffers; zwei neue Tags (Frost, Blitz).
- Schwächen und Resistenzen der sechs Gegner, Aufschlag für Elite.
- Drei Zustände im Dungeon: Brand (allgemein), Unterkühlung mit Einfrieren, Schock. Brand, Schock und die Frostleiste auch im Boss-Kampf.
- Zwei neue Charakterwerte mit je einem Verbraucher und einer Quelle: Wirkungsbereich, Zustandsstärke.
- Zwei Unterstützungs-Runen: Frostwechsel, Blitzwechsel (Händler und Beute).
- Optik auf hohem Niveau für Elemente, Zustände und gewandelte Geschosse (6.5); Schadenszahlen für Schwäche und Resistenz; Regeln-Fenster, Enzyklopädie.

**Out of Scope:**
- Neue Zauber (PRD 2), Barriere, Verderben und Schwarzglut (PRD 3), Berufungen und neue Baum-Knoten (PRD 4), weitere Zauber (PRD 5).
- Schwächen und Resistenzen für Bosse; Verlangsamen und Einfrieren von Bossen.
- Elementschaden, den Gegner dem Spieler zufügen, und Resistenzen des Spielers.
- Änderungen an den vier Budget-Grenzen, an Zielstärken und an der Gegner-Skalierung.

---

## 4. Elemente

### 4.1 Regeln

- Es gibt `Element { NONE, FIRE, FROST, LIGHTNING }` (`src/domain/combat/element.gd`). `NONE` ist Schaden ohne Art (heute nichts, künftig z. B. reine Stoß-Treffer).
- Das Element einer Fähigkeit ergibt sich aus ihren Tags. `AbilityTag.Tag` bekommt `FROST = 32` und `LIGHTNING = 64`. Eine Fähigkeit hat **höchstens ein** Element-Tag; `AbilityTraits.validate()` lehnt zwei ab.
- Die wörtliche Liste `@export_flags` wird in allen fünf Dateien ergänzt. Ein Test vergleicht jede der fünf Listen mit `AbilityTag.Tag`, damit sie nicht wieder auseinanderlaufen.
- `AbilityHit` bekommt `element: Element.Kind`. Jede Quelle setzt es (wie `attribute_all`): Feuerball, Feuerwelle, Flammenmantel, Meteorschauer, Feuersturm, Glutbeben, Weltenbrand, Glutbersten, Splitter, Feuerpfützen, Leichenexplosionen, Kunstwerk-Effekte, Relikte (Aschefelder, Herz des Vulkans). Stand heute sind alle Feuer.
- **Kein neuer Name und kein neuer Text nennt den Feuerball**, außer wo ein Feuerball-Talent beschrieben wird.

### 4.2 `ElementConfig`

`src/config/combat/element_config.gd/.tres`, steht in `GameContent`. Je Element eine `ElementDef`:

- `display_name` (Feuer, Frost, Blitz), `description`, `icon`.
- `accent_color` (Regel 14): Feuer Glutorange (`#ff7a2f`), Frost Gletscherweiß-Türkis (`#9ff3ea`), Blitz Sturmgelb (`#f4e04d`). Frost muss sich sichtbar vom Eisblau des Deathknight unterscheiden; in der UI-Etappe nebeneinander prüfen.
- Das Aussehen je Element (Geschoss, Einschlag, Zustand) steht in einer eigenen `ElementLook`-Resource (6.5), nicht hier.

---

## 5. Schwächen und Resistenzen

### 5.1 Regeln

- `EnemyDef` bekommt die Gruppe „Elemente“ mit `resistances: ElementResistances` (Sub-Resource, Regel 8): `fire_percent`, `frost_percent`, `lightning_percent`. Positiv = Resistenz, negativ = Schwäche, erlaubt −100 bis 75. Leer = alles 0.
- Der **Elementfaktor** eines Treffers ist `1 − Resistenz / 100`. Treffer ohne Element haben Faktor 1.
- **Reihenfolge in `DungeonHitApplier.apply`:** Schaden × Mantel-Verwundbarkeit × Versengen × Brennpunkt × **Elementfaktor**. Treffer mit `is_burn = true` (Brand-Takte, Pfützen) bekommen **keinen** Elementfaktor: Ihr Schaden stammt aus einem Treffer, der ihn schon hatte. Sonst würde die Resistenz doppelt zählen.
- Zustände brauchen keine eigene Resistenz-Regel: Brand und Unterkühlung rechnen mit dem Schaden nach allen Faktoren, eine Resistenz schwächt sie also von selbst.
- **Dungeon-Stufe:** Ab `resistance_start_tier` (5) steigt jede **positive** Resistenz des Gegnertyps je Stufe um `resistance_per_tier_percent` (5 Prozentpunkte): Stufe 5 gibt +5, Stufe 6 +10 und so weiter. Die Werte stehen in der Gegner-Skalierung (`enemy_scaling.tres`, eigene Gruppe „Elemente“). Schwächen und Werte von 0 wachsen nicht mit (Annahme A2).
- **Elite:** `EliteMultipliers` bekommt `resistance_factor` (Start 2,0). Er wirkt nach dem Stufen-Zuschlag, ebenfalls nur auf positive Resistenzen. Schwächen bleiben, wie sie sind.
- **Obergrenze:** `resistance_cap_percent` (75) gilt für das Ergebnis aus Grundwert, Stufe und Elite zusammen.
- Beispiel Skelett-Krieger gegen Frost: Stufe 1 = 25 %, Stufe 5 = 30 %, Stufe 14 = 75 %. Als Elite: Stufe 1 = 50 %, Stufe 5 = 60 %, ab Stufe 7 = 75 %.
- Bosse und der Übungsgegner haben weder Schwäche noch Resistenz.

### 5.2 Startwerte

| Gegner | Feuer | Frost | Blitz | Bild dahinter |
|---|---|---|---|---|
| Skelett-Krieger | 0 | +25 | −25 | Knochen frieren nicht, leiten aber |
| Skelett-Schütze | 0 | +25 | −25 | wie der Krieger |
| Kultist | +25 | −25 | 0 | trägt Geisterfeuer |
| Ghul | −25 | 0 | +25 | totes Fleisch brennt gut |
| Seuchen-Ghul | −25 | +25 | 0 | brennt gut, die Seuche hält Kälte ab |
| Schatzgoblin | 0 | 0 | 0 | soll für jeden Build gleich sein |

Jeder Gegner außer dem Goblin hat genau eine Resistenz, damit der Elite-Faktor überall etwas tut. Ein Elite-Kultist hat 50 % Feuer-Resistenz, auf hohen Stufen 75 %; dagegen gibt es ab Spielbeginn die Wechsel-Runen beim Händler (Abschnitt 7).

### 5.3 Anzeige

- Schadenszahl: Ein Treffer auf eine Schwäche zeigt ein Zeichen „▲“ vor der Zahl, ein Treffer auf eine Resistenz „▼“ und eine gedämpfte Farbe. Zeichen und Farben stehen in der `DamageNumberConfig`. Nie nur über Farbe unterscheiden.
- Regeln-Fenster und Enzyklopädie nennen je Gegner Schwäche und Resistenz (Abschnitt 9).

---

## 6. Zustände

### 6.1 Gemeinsame Regeln

- Jeder Treffer mit einem Element legt den Zustand dieses Elements auf den Gegner, wenn er Schaden gemacht hat und der Gegner noch lebt. Treffer mit `is_burn = true` legen nichts auf.
- Brand und Schock wirken im Dungeon **und im Boss-Kampf** (6.6). Unterkühlung und Einfrieren wirken nur im Dungeon; gegen Bosse gibt es dafür die Frostleiste (6.6).
- Die Werte stehen in `StatusEffectConfig` (`src/config/combat/status_effect_config.gd/.tres`) mit je einer `@export_group` für Brand, Unterkühlung, Einfrieren und Schock.
- **Zustandsstärke** (8.2) des Spielers wird im Moment des Auflegens eingerechnet und danach nicht mehr geändert.
- Neu in der Domain: `StatusParams` (unveränderlich, `create(...)`), das die fertigen Zahlen eines Zustands trägt. `AbilityHit` bekommt `status: StatusParams` (`null` = legt nichts auf). So hängt `EnemyBurn` nicht mehr an `FireballTalents`.
- Der Zustand eines Gegners liegt in einer neuen Klasse `EnemyConditions` (Brand, Kälte, Schock), die `DungeonEnemy` hält und in `advance_conditions` weiterlaufen lässt. `dungeon_world.gd` wird nicht länger (997 Zeilen): Alles Neue steht in `DungeonHitApplier`, `EnemyHorde` und den neuen Klassen.

### 6.2 Brand (Feuer)

- Der Gegner brennt `duration_ms` (3000) und nimmt je Takt (`tick_ms` 500) Schaden: `base_damage_per_s_percent` (**5 %**) des auslösenden Treffers je Sekunde, mal Zustandsstärke.
- Wie heute: Ein neuer Treffer frischt die Zeit auf, es gilt der stärkere Brand, der Takt läuft weiter. Brand stapelt nicht. Damit bleiben 10 bis 20 gleichzeitige Feuerbälle harmlos.
- Lebensraub des Basis-Brands: `lifesteal_coefficient` 0,1 wie beim Talent.
- **Feuerball-Talente** (gelten weiter nur für Brand, den ein Feuerball-Treffer auslöst):

| Talent | Text heute | Text neu |
|---|---|---|
| Brand | Getroffene Gegner brennen 3 s lang und nehmen jede Sekunde 15 % des Treffers als Schaden. | Der Brand deiner Feuerbälle ist dreimal so stark: Gegner nehmen jede Sekunde 15 % statt 5 % des Treffers als Schaden. |
| Lauffeuer | Stirbt ein brennender Gegner, springt sein Brand auf die 2 nächsten Gegner … | unverändert; springt nur der Brand eines Feuerballs |
| Zunder, Versengen, Ascheschleier | – | unverändert, sie betreffen Versengen, nicht Brand |

  `BurnEffect.damage_per_s_percent` wird zu einem Zuschlag (`bonus_damage_per_s_percent` = 10), damit das Talent wie bisher auf 15 % kommt. Die Zahlen im Text kommen aus der Config.
- Wandelt eine Rune den Feuerball in Frost oder Blitz, löst er keinen Brand mehr aus; „Brand“ und „Lauffeuer“ wirken dann nicht. Der Talente-Screen zeigt das an dem Talent („wirkt nicht: dein Zauber ist nicht Feuer“).

### 6.3 Unterkühlung und Einfrieren (Frost)

- Jeder Gegner hat **Kälte** von 0 bis 100. Ein Frost-Treffer erhöht sie um `Schaden / maximales Leben des Gegners × buildup_factor` (Start 250, also 40 % seines Lebens als Frostschaden füllen die Leiste), mal Zustandsstärke. Viele schwache Treffer zählen damit so viel wie ein starker; Elite frieren wegen ihres Lebens von selbst langsamer ein.
- **Unterkühlt** (Kälte über 0): Der Gegner ist langsamer, `Kälte / 100 × max_slow_percent` (Start 40 %). Trifft das mit Gegenwind zusammen, gilt die **stärkere** Verlangsamung, sie multiplizieren sich nicht.
- Nach `decay_delay_ms` (1000) ohne Frost-Treffer sinkt die Kälte um `decay_per_s` (25).
- **Eingefroren** (Kälte erreicht 100): Der Gegner bewegt sich `freeze_duration_ms` (1500) nicht und greift nicht an; ein laufender Angriff pausiert. Danach ist die Kälte 0, und er nimmt `freeze_immunity_ms` (4000) keine Kälte an. Elite sind nur `elite_freeze_duration_factor` (0,5) so lang eingefroren.
- Gegner, die fest stehen (`is_fixed`), werden langsamer und frieren ein wie alle anderen (nur der Angriff zählt).

### 6.4 Schock (Blitz)

- Ein Blitz-Treffer schockt den Gegner für `duration_ms` (4000); ein neuer Treffer frischt die Zeit auf.
- **Kritische Treffer auf einen geschockten Gegner machen `crit_damage_bonus_percent` (25 %) mehr Schaden**, mal Zustandsstärke. Das gilt für Krits jedes Elements.
- Der Faktor steht in der Reihenfolge direkt nach dem Elementfaktor. Der Treffer, der den Schock auflegt, profitiert selbst noch nicht.
- Treffer ohne Krit-Wurf (manche Flächen) haben nichts vom Schock. Das ist gewollt: Schock ist der Zustand für Krit-Builds, Versengen bleibt „mehr Schaden aus allen Quellen“.

### 6.5 Optik („Highend“, Daniel 03.12.2026)

Elemente und Zustände sind das Erste, was man von einem Build sieht. Bloßes Umfärben reicht nicht. Vor diesen Etappen den Skill `ui-ux-pro-max` verwenden; alle Werte stehen in einer `ElementLook`-Resource je Element (`src/config/combat/`, Regel 8), nur Optik, keine Spielwerte.

**Was jedes Element bekommt:**

| | Feuer | Frost | Blitz |
|---|---|---|---|
| Geschoss | wie heute (Maßstab für die anderen) | Eiskern mit Kristallsplittern und kaltem Nebelschweif | gleißender Kern mit zuckenden Entladungen |
| Einschlag | wie heute | Eissplitter-Stoß, kurzer Reifring am Boden | Blitzverästelung, kurzer heller Blitz |
| Zustand am Gegner | Flammen züngeln am Körper, Glutpartikel steigen auf, Ränder glühen | Reif kriecht mit der Kälte über den Sprite (Shader, Stärke = Kälte), Atemwolke | Entladungen laufen über den Körper, unregelmäßiges Zucken |
| Am Boss | Brand wie am Gegner, größer | **Frostleiste** unter der Lebensleiste, die sichtbar zufriert; bei „spröde“ überzieht Eis den Boss, Risse laufen darüber, Treffer schlagen Splitter heraus | Schock wie am Gegner, größer |
| Höhepunkt | Brand springt über (Lauffeuer): sichtbare Flammenzunge | **Einfrieren:** Eisblock wächst zu, beim Auftauen oder Tod zerspringt er in Scherben | **Krit auf geschockt:** Blitzeinschlag von oben mit kurzem Aufleuchten der Umgebung |
| Schadenszahl | Glutfarbe | Gletscherfarbe | Sturmgelb, beim Schock-Krit größer mit eigenem Zeichen |

**Technik (Godot 4.7):**
- Zustände am Gegner als **Shader auf dem Sprite-Material** (Reif, Glühen, Entladung) mit Parametern je Instanz, nicht als eigene Nodes je Gegner. Partikel über `GPUParticles2D`, aus einem Pool, je Zustand eine feste Obergrenze gleichzeitig sichtbarer Emitter.
- Additives Leuchten und `WorldEnvironment`-Glow für Geschosse und Einschläge; `PointLight2D` nur für Höhepunkte (Blitzeinschlag, Zerspringen), ebenfalls gedeckelt.
- Zerspringen und Blitzeinschlag als kurze, vorgebaute Szenen aus dem Pool.
- **Leistung:** Maßstab ist die größte Horde des Friedhofs mit 20 Geschossen gleichzeitig. Etappe 7 misst die Bildzeit vorher und nachher; mehr als 10 % Verlust bei 60 Bildern pro Sekunde ist ein Fehler. Über einer Schwelle sichtbarer Gegner fallen Partikel weg, die Shader bleiben.
- **Einstellungen:** Ein Schalter „Blitzen verringern“ dämpft das Aufleuchten (Barrierefreiheit); vorhandene Regler für Effekte gelten mit.
- **Töne:** Je Zustand ein Auflege-Ton und je Höhepunkt ein Ton, als Einträge in `audio_config.tres` (`docs/sound_hinzufuegen.md`). Fehlen die Dateien, bleiben die Einträge leer und stehen im Bericht.
- Nie nur Farbe: Jeder Zustand ist auch an Form und Bewegung zu erkennen.
- Tönung als Rückfall (`get_condition_tint`) in der Reihenfolge eingefroren → Brand → Schock → unterkühlt → versengt.

### 6.6 Zustände im Boss-Kampf

- Jeder Treffer mit Element legt seinen Zustand auch auf einen Boss (und seine Adds und Ziele, die Schaden nehmen): Feuer → Brand, Blitz → Schock, Frost → Frostleiste.
- **Brand:** dieselben Werte wie im Dungeon. Die Takte sind Schaden wie ein Treffer ohne Krit, laufen durch `get_damage_taken_multiplier` des Ziels und lösen Lebensraub mit dem Brand-Koeffizienten aus. Schilde und unverwundbare Phasen gelten für Takte wie für Treffer.
- **Schock:** Krits auf das geschockte Ziel machen den Zuschlag aus 6.4.
- **Frostleiste:** Jeder Frost-Treffer füllt sie um `Schaden / maximales Leben des Ziels × boss_buildup_factor` (Start 1200, also rund 8 % seines Lebens als Frostschaden), mal Zustandsstärke. Nach `decay_delay_ms` ohne Frost-Treffer sinkt sie wie die Kälte im Dungeon.
- **Spröde:** Ist die Leiste voll, ist das Ziel `brittle_duration_ms` (5000) lang spröde und nimmt `brittle_damage_taken_percent` (20 %) mehr Schaden aus allen Quellen. Danach ist die Leiste leer und nimmt `brittle_immunity_ms` (5000) nichts an. Der Boss wird dabei weder langsamer noch hält er an.
- Der Zuschlag läuft über `get_damage_taken_multiplier` des Ziels und multipliziert sich mit dem, was der Boss dort schon hat. Zustandsstärke füllt die Leiste schneller, die 20 % bleiben fest.
- Der Zustand liegt in einer Domain-Klasse (`BossConditions`, dieselben `StatusParams`), die die Boss-Figur hält. `boss_arena.gd` (990 Zeilen) darf nicht länger werden: Was dort an Aufrufen dazukommt, wird vorher an anderer Stelle ausgelagert; der Etappen-Bericht nennt, was.
- Der Übungsgegner nimmt Zustände an, damit man sie dort ausprobieren kann.
- Optik wie im Dungeon (6.5), an der Größe des Bosses skaliert.
- Die Boss-Simulation (`tests/domain/balancing/test_boss_simulation_*.gd`) rechnet ohne Zustände weiter; die gemessene Spielerstärke ändert sich nicht (Abschnitt 0).

---

## 7. Wechsel-Runen

Sie heißen bewusst nicht „Wandlung“: So heißt schon der Umbau einer Fähigkeit auf Stufe 5 (`PRD_Faehigkeiten_Wandlung.md`).

Zwei neue Unterstützungs-Runen in `rune_catalog.tres`. Sie sind die einzige Quelle für Frost und Blitz, bis PRD 2 neue Zauber bringt.

| ID | Name | Passt zu | Stufe 1 | Stufe 2 | Stufe 3 | Preis |
|---|---|---|---|---|---|---|
| `frost_conversion` | Frostwechsel | alle | Der Zauber macht Frostschaden statt seines eigenen Elements | dazu +15 % Zustandsstärke für diesen Zauber | +30 % | – |
| `lightning_conversion` | Blitzwechsel | alle | Der Zauber macht Blitzschaden statt seines eigenen Elements | dazu +15 % Zustandsstärke für diesen Zauber | +30 % | – |

- Neue Effektklasse `ElementConversionEffect` (`AbilityUpgradeEffect`): setzt in `AbilityEffectTally` das Element und den Zuschlag auf die Zustandsstärke. Die Fähigkeit verliert das Tag Feuer und bekommt das neue Element-Tag; Effekte mit Tag-Filter richten sich danach.
- Hat der Zauber das Element schon (ab PRD 2 möglich), ändert Stufe 1 nichts; die Zuschläge der Stufen 2 und 3 gelten trotzdem.
- Stecken beide im Stab, wirkt die im vorderen Platz; die andere erscheint ausgegraut mit „wirkt nicht“ (vorhandene Anzeige).
- Die Rune wirkt nur auf die Fähigkeit der Fertigkeits-Rune. Feuerwelle, Flammenmantel und Meteorschauer aus den Karten bleiben Feuer.
- **Aussehen:** Das Geschoss, sein Schweif und sein Einschlag kommen aus der `ElementLook` des neuen Elements (6.5), im Dungeon und in der Boss-Arena. Kein bloßes Umfärben.
- **Boss-Arena:** `BossFireballBoost.from_effects` muss den neuen Effekt kennen: Er ändert dort das Element des Treffers und das Aussehen. Der Treffer-Schaden bleibt gleich, weil Bosse weder Schwäche noch Resistenz haben; mit Blitzwechsel wirkt dort Schock statt Brand, mit Frostwechsel die Frostleiste (6.6). `boss_arena.gd` wird nicht länger.
- **Quellen:** beide im Beute-Pool der Runen (`RuneDropConfig`, gleiches Gewicht wie die anderen) und beim Händler, Stufe 1 für 120 Gold.
- **Spielerstärke:** `power_dps_factor_by_level` bleibt 1,0 (Abschnitt 0).
- Akzentfarbe je Rune (Regel 14): die Farbe ihres Elements.

---

## 8. Neue Charakterwerte

Beide werden **am Ende** von `Stats.StatKey` angehängt, weil `frame_types.tres` die Werte als Zahl speichert. Vor Etappe 4 prüfen, ob auch der Spielstand irgendwo die Zahl statt eines Namens schreibt.

### 8.1 Wirkungsbereich (`AREA_OF_EFFECT`, Prozent, Start 0)

- **Verbraucher:** der Radius jeder Fähigkeit mit Tag Fläche oder Aura (addiert sich zu `AbilityEffectTally.area_bonus_percent`, also zu „Weite Flammen“ und den Radius-Knoten des Baums) und der Explosionsradius von Geschossen (Rune Glutbersten). Über Glutbersten wirkt der Wert auch im Boss-Kampf.
- **Quelle:** neuer Rahmen-Typ „Weite“.

### 8.2 Zustandsstärke (`STATUS_POWER`, Prozent, Start 0)

- **Verbraucher:** Schaden des Brands, Kälte je Treffer, Krit-Zuschlag des Schocks (6.2 bis 6.4).
- **Quellen:** neuer Rahmen-Typ „Nachwirkung“ und die Stufen 2 und 3 der Wechsel-Runen.

### 8.3 Für beide

- Einträge in `_build_definitions()`, `StatBlock`, `FinalStats`, `CharacterConfig` (Bereich 0 bis 200 %), Symbol und Beschreibung wie bei den anderen Werten.
- `DungeonStatWeights` und `PlayerPower`: Gewicht 0, die gemessene Stärke aller Referenzfiguren bleibt gleich (Test).
- Die zwei Rahmen-Typen bekommen eigene Akzentfarben und das Gewicht der anderen Typen.
- Weitere Quellen (Baum-Cluster, Ausrüstung) kommen mit PRD 4.

---

## 9. Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge

- **Regeln-Fenster (Regel 12):** neue Seite `InfoSection.Category.ELEMENTS` „Elemente und Zustände“: die drei Elemente, je Zustand die Regel mit den Zahlen aus der Config, die Reihenfolge der Faktoren in einem Satz, der Abschnitt, was gegen Bosse wirkt (Brand, Schock, Frostleiste mit „spröde“) und was nicht (Verlangsamen, Einfrieren). Die Seite `ENEMIES` nennt je Gegner Schwäche und Resistenz, die Seite `ELITES` den Elite-Faktor, die Seite `LADDER` den Zuschlag je Dungeon-Stufe und die Obergrenze, die Seite der Runen die zwei Wechsel-Runen. Texte stehen in den Configs, nie im Builder.
- **Begriffe** als `StatTermDef` mit „i“-Tooltip: Element, Schwäche, Resistenz, Brand, Unterkühlung, Einfrieren, Frostleiste, spröde, Schock, Wirkungsbereich, Zustandsstärke.
- **Enzyklopädie:** Die Seite steht im Kapitel des Kampfes; Schwäche und Resistenz eines Gegners erscheinen als „???“, bis der Spieler ihn besiegt hat (`InfoMask`). Die zwei Runen erscheinen wie alle Runen über `FoundItems`.
- **Dev-Werkzeuge** (nur Debug-Build): Der Item-Geber kennt die neuen Runen über den Katalog. Ein Schalter im Dev-Panel legt jeden Zustand auf alle Gegner im Bild.
- **CHANGELOG:** jede spielersichtbare Änderung unter der nächsten Version.

---

## 10. Wirkung auf heutige Läufe und Tests

Dieses PRD ändert Läufe mit dem heutigen Feuer-Build, auch ohne neue Rune:
- Jeder Feuer-Treffer legt den Basis-Brand auf (mehr Schaden).
- Ghule nehmen 25 % mehr, Kultisten 25 % weniger Feuerschaden, Elite-Kultisten 50 % weniger. Ab Dungeon-Stufe 5 wachsen die Resistenzen bis 75 %.
- Im Boss-Kampf brennen Bosse durch jeden Feuerball (mehr Schaden).

Folgen:
- `PlayerPower` und die Budget-Tests ändern sich nicht (sie messen den Feuerball ohne Gegnertyp und ohne Zustände). Das prüft Etappe 0.
- Die Lauf-Simulation (`DungeonRunSimulation`, `tests/domain/balancing/test_dungeon_simulation_runner.gd` und Nachbarn) kann andere Zahlen liefern. Etappe 0 misst vorher, jede Etappe nennt im Bericht, welche erwarteten Werte sich warum geändert haben. Erwartete Werte werden aus der Config nachgerechnet, nicht aus dem neuen Code abgelesen.
- Zielstärken und Gegner-Skalierung werden **nicht** nachgezogen; das gehört zum späteren Feintuning.

---

## 11. Etappen

Jede Etappe: Tests zuerst (rot sehen), dann umsetzen, `powershell -File tools/check.ps1` grün, ein Commit je Zweck (Logik und Szenen getrennt), Bericht (fertig / bewusst anders / offene Fragen), Stopp bis „weiter“. Der Budget-Test bleibt nach jeder Etappe grün.

| Nr. | Inhalt | Prüfschritt |
|---|---|---|
| 0 | Lesen (Abschnitt 2 gegen den Code), Vorher-Messung: Stärke der Referenzfiguren und Zahlen der Lauf-Simulation | Tabelle in `NOTES.md` |
| 1 | `Element`, Tags Frost und Blitz, `ElementConfig`, `AbilityHit.element`; jede Quelle setzt ihr Element. Kein geändertes Verhalten. | Test je Fähigkeit: ihre Treffer sind Feuer; Test der fünf `@export_flags`-Listen; Config-Test; alle bisherigen Tests unverändert grün |
| 2 | `ElementResistances`, Werte der sechs Gegner, Zuschlag je Dungeon-Stufe, Elite-Faktor, Obergrenze, Elementfaktor im `DungeonHitApplier`, Schadenszahl-Arten für Schwäche und Resistenz | Tests: Faktor je Gegner und Element aus der Config nachgerechnet; Stufe 4 ohne, Stufe 5 mit +5, Deckel bei 75 % auch für Elite; Schwächen wachsen nicht; ein Brand-Takt bekommt keinen zweiten Faktor |
| 3 | `StatusEffectConfig`, `StatusParams`, `EnemyConditions`; Brand allgemein, Talent „Brand“ als Zuschlag, neue Talent-Texte | Tests: Feuerwelle legt Basis-Brand auf; Feuerball mit Talent kommt auf 15 %; stärkerer Brand gewinnt; Lauffeuer springt nur beim Feuerball-Brand |
| 4 | Unterkühlung, Einfrieren, Schock (noch ohne Quelle im Spiel, getestet über gebaute Treffer) | Tests: 20 schwache Frost-Treffer füllen so viel Kälte wie ein gleich großer; Immunität nach dem Auftauen; Elite halb so lang; stärkere Verlangsamung gewinnt gegen Gegenwind; Krit auf geschockt macht 25 % mehr, ein Treffer ohne Krit nicht, der auflegende Treffer nicht |
| 5 | Werte Wirkungsbereich und Zustandsstärke samt Verbrauchern und den zwei Rahmen-Typen | Tests: Radius von Feuerwelle und Glutbersten mit 20 % Wirkungsbereich; Brand-Schaden mit 50 % Zustandsstärke; Stärke aller Referenzfiguren unverändert |
| 6 | Wechsel-Runen: `ElementConversionEffect`, Katalog, Beute-Pool, Händler (Aussehen vorerst als Tönung) | Tests: gewandelter Zauber macht Frost- bzw. Blitz-Treffer und legt den passenden Zustand auf; zwei Wechsel-Runen: die vordere wirkt |
| 6a | Brand, Schock und Frostleiste im Boss-Kampf (`BossConditions`), Übungsgegner | Tests: Brand-Takte am Boss aus der Config nachgerechnet, mit Schild und Schadens-Multiplikator; Schock-Krit; Frostleiste füllt sich, spröde gibt 20 % für 5 s, danach Sperre; kein Verlangsamen; `boss_arena.gd` nicht länger |
| 7 | Optik Teil 1 (6.5), vorher Skill `ui-ux-pro-max`: `ElementLook`, Shader der drei Zustände am Gegner und am Boss, Schadenszahlen, Hinweis im Talente-Screen | Bilder über `tools/screenshot.gd` in 1920×1080 und 1280×720; Frost neben Deathknight-Eisblau geprüft; Bildzeit vorher/nachher |
| 7a | Optik Teil 2: Geschosse, Schweife und Einschläge für Frost und Blitz, Höhepunkte (Zerspringen, Blitzeinschlag, Lauffeuer), Pool, Schalter „Blitzen verringern“, Ton-Einträge | Bilder und kurze Aufnahme je Element; Bildzeit mit größter Friedhof-Horde und 20 Geschossen; Daniels Blick, bevor Etappe 8 beginnt |
| 8 | Regeln-Fenster, Enzyklopädie, Begriffe, Dev-Schalter, CHANGELOG, Abweichungen in `NOTES.md` | Builder-Tests je Abschnitt; Config-Tests; Nachher-Messung neben der Vorher-Tabelle |

Nach Etappe 6 sind alle drei Elemente im Spiel erreichbar; vorher sieht Daniel nur Resistenzen und den Basis-Brand.

---

## 12. Akzeptanzkriterien

1. Jeder Treffer im Dungeon hat ein Element; alle heutigen Fähigkeiten sind Feuer.
2. Ein Ghul nimmt sichtbar mehr Feuerschaden („▲“), ein Kultist weniger („▼“), ein Elite-Kultist noch weniger. Ab Dungeon-Stufe 5 steigt die Resistenz je Stufe um 5 Punkte bis höchstens 75 %. Bosse nehmen von allen Elementen gleich viel.
3. Jede Feuerquelle setzt Gegner in Brand; das Talent „Brand“ macht den Brand des Feuerballs dreimal so stark und erreicht denselben Wert wie heute.
4. Mit Frostwechsel werden Gegner langsamer und frieren ein; ein Gegner lässt sich nicht dauerhaft einfrieren, auch nicht mit 20 Geschossen gleichzeitig.
5. Mit Blitzwechsel sind Gegner geschockt, und Krits auf sie machen sichtbar mehr Schaden.
5a. Bosse brennen durch Feuer-Treffer und lassen sich schocken. Frost füllt ihre Frostleiste; ist sie voll, nehmen sie 5 s lang 20 % mehr Schaden. Einfrieren oder verlangsamen lassen sie sich nicht.
5b. Jedes Element und jeder Zustand ist ohne Farbe an Form und Bewegung zu erkennen, und die Bildzeit mit der größten Horde ist höchstens 10 % schlechter als vorher.
6. Wirkungsbereich und Zustandsstärke stehen im Charakter-Screen, kommen über die Rahmen-Typen „Weite“ und „Nachwirkung“ ins Spiel und ändern messbar Radius bzw. Zustände.
7. Die gemessene Stärke aller Referenzfiguren ist unverändert, der Budget-Test ist grün, die vier Grenzen sind unberührt.
8. `dungeon_world.gd` und `boss_arena.gd` sind nicht länger geworden.
9. Alles Neue steht im Regeln-Fenster und in der Enzyklopädie, jedes Element hat eine eigene Akzentfarbe.

---

## 13. Annahmen (von Claude Code getroffen, bitte widersprechen, wenn etwas nicht passt)

| Nr. | Annahme | Warum |
|---|---|---|
| A1 | Nach „spröde“ ist die Frostleiste 5 s gesperrt. | Sonst wäre der Boss mit genug Frost dauerhaft spröde, und die 20 % wären nur ein fester Zuschlag. |
| A2 | Der Zuschlag je Dungeon-Stufe wächst nur auf der vorhandenen Resistenz des Gegnertyps, nicht auf Schwächen und nicht auf Elementen mit 0. Stufe 5 gibt die ersten 5 Punkte. Die 75 % gelten auch für Elite. | Passt zur bestätigten Elite-Regel; ein Zuschlag auf alle Elemente wäre nur mehr Leben. |
| A3 | Zustände haben keine Chance, sie wirken bei jedem Treffer mit kleiner Grundstärke. | Vorhersehbar, und es braucht keinen dritten neuen Wert. |
| A4 | Einfrieren läuft über Kälte im Verhältnis zum Leben des Gegners, nicht über die Zahl der Treffer. | Sonst frieren 10 bis 20 Feuerbälle alles dauerhaft ein. |
| A5 | Der Schock-Zuschlag gilt für Krits jedes Elements, nicht nur für Blitz-Krits. | So lohnt es sich, Blitz und einen zweiten Zauber zu mischen. |
| A6 | Feuerball-Talente verstärken nur den Brand, den ein Feuerball auslöst. | Nur der Feuerball hat Talente (Daniel, 24.11.2026). |
| A7 | Die neuen Werte kommen zuerst nur über zwei Rahmen-Typen und die Wechsel-Runen. | Kleinste Quelle, die Regel 9 erfüllt; der Baum folgt in PRD 4. |
| A8 | Kein neues Feld im Spielstand, also kein Schema-Wechsel. | Elemente, Resistenzen und Zustände sind Config und Lauf-Zustand. Etappe 0 prüft das. |
| A9 | Die Wechsel-Runen haben keinen Preis. | Sie machen nicht stärker, sie tauschen nur das Element. |
| A10 | Der Spieler hat keine Resistenzen, Gegner machen keinen Elementschaden. | Das wäre ein eigenes Verteidigungs-Thema; die Barriere kommt in PRD 3. |

---

## 14. Offene Fragen an Daniel

Keine. F1 bis F4 sind am 03.12.2026 beantwortet und stehen in Abschnitt 0. Daniel schaut sich die Optik nach Etappe 7a an, bevor Etappe 8 beginnt.
