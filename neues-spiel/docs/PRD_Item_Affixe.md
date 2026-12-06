# PRD – Ausrüstung als Dungeon-Beute mit Affixen und Tiers (Item-Umbau, Teil 1 von 3)

**Projekt:** TheEndboss – Godot 4.7.2 (GDScript)
**Bereich:** Ausrüstung, Stäbe, Dungeon-Beute, Boss-Beute, Charakterwerte, Schmelzofen, Schmiede, Juwelier, Spielstand
**Stand:** 06.12.2026 · Version 2.5 (mit den Befunden aus Etappe 0, siehe `docs/migration/NOTES.md`) · Entwurf von Claude Code nach dem Gespräch mit Daniel (ersetzt Version 1.0 vom selben Tag)
**Reihe:** **dieses PRD** → `PRD_Item_Umschmieden.md` (Schmiede als Werkbank) → `PRD_Boss_Ressourcen_Unikate.md` (Boss-Ressourcen und Unikate)
**Gilt zusammen mit:** `CLAUDE.md` im Spielordner (Regeln 1–14), `PRD_Beute_Fortschrittskette.md`, `PRD_Dungeon_Skalierung.md`, `PRD_Sockel_Praegen.md`. Bei Abweichungen gilt der Code.
**Ändert frühere Entscheidungen:** `PRD_Freischaltungen.md` F2 („Eisen schmelzen: nur der Warlock-Sieg“) und Grundsatz 4 („Handwerks-Level schalten Rezepte frei“); `PRD_Essenzen.md` (Essenzen als Schmiede-Zusatz); `PRD_Crafting_Qualitaet_Kunstwerk.md` (Qualität beim Herstellen).

> **Pfade:** Code liegt unter `res://src/...`. Namen und Pfade hier sind Vorschläge. Bestehende Strukturen erweitern, Abweichungen im Etappen-Bericht nennen. Alle Zahlen sind Startwerte.
> **Balancing (Daniel, 06.12.2026):** „Balancing lassen wir erstmal außen vor.“ Die vier Grenzen in `balancing_ladder.tres` werden trotzdem nie angefasst (Regel 13). Die Referenzfiguren bekommen grob gesetzte Tiers und Würfe, damit die Budget-Tests grün bleiben (Daniel).

---

## 0. Entscheidungen

**Von Daniel (06.12.2026):**

| Thema | Entscheidung |
|---|---|
| Aufbau eines Items | Immer **1 Standardwert aus einem kleinen Pool** und dazu **2 zufällige weitere Werte**. Vorbild Path of Exile. |
| Ziel | Man jagt dem perfekten Stück nach, es gibt mehr Möglichkeiten beim Crafting, und man passt die Ausrüstung an den Build an. Beispiel: mehr Fläche, dazu ein Geschoss. |
| Bestand | **Alle Items werden neu gemacht.** |
| Spielstand | **Alle Spielstände werden auf Anfang zurückgesetzt.** Derzeit spielt nur Daniel. |
| Quelle | Ausrüstung **fällt im Dungeon** und wird nicht mehr hergestellt: Truhen, Elite-Gegner, Schatz-Goblin; normale Gegner **sehr selten**. |
| Stäbe | Fallen auch im Dungeon. Ab bestimmten Dungeon-Stufen kann ein besserer Stab fallen. |
| Tiers | Wie in Path of Exile: **T1 ist der beste, T6 der schlechteste Wertebereich.** Im Bereich wird gewürfelt. Beispiel: T6 = 2–5, T5 = 4–7. |
| Tiers je Dungeon | **Krypta T6–T4, Friedhof T4–T1**, innerhalb davon je nach Stufe. |
| Qualität | Wird beim Fund gewürfelt. Der Fund **leuchtet in der Farbe seiner Qualität**. **Kunstwerk hat 1 % Chance.** |
| Sockel | Werden beim Fund gewürfelt; zwei Sockel sind seltener. |
| Verbessern | **Entfällt.** |
| Level der Stationen | Schmiede-Level, Juwelier-Level und Schmelzofen-Level **entfallen**. |
| Eisen | **Eisenschmelzen wird nach Krypta Stufe 1 freigeschaltet.** |
| Schmiede und Juwelier | Die Schmiede bleibt (Teil 2). Der Juwelier behält die Runen; bestimmte Rahmen kommen später hinter Dungeon-Stufen. |
| „+1 Geschoss“ | Steht im normalen Pool. |
| Aufsammelradius | Ist **kein** Affix. |
| Balancing | Bleibt vorerst außen vor. Die Referenzfiguren der Balancing-Leiter bekommen **grob gesetzte** Tiers und Würfe, damit die Budget-Tests grün bleiben. |
| Teile | **Neutrale Teile:** wenige Teile für alle Dungeons (ein Helm, eine Brust usw.) statt der Kupfer- und Eisenteile. |
| Boss-Sets | Die Teile von Warlock und Deathknight **bleiben als eigene Teile** mit ihren Bildern. |
| Start | Eine neue Figur bekommt **bei den ersten Gegnern sicher 2 einfache Items**. |
| Affixe wirken nur passend | Ein Affix verstärkt **nur das, was er nennt** (Frostschaden nur Frost-Zauber, Schaden mit Geschossen nur Geschoss-Zauber). |
| Alte Migrationen | Die Migrationskette v1 → v34 wird **entfernt**, samt ihren Tests. |
| Zahl der Affixe | Es bleibt bei **einem Grundwert und zwei freien Affixen**. Zwei offensive und zwei defensive Affixe sind eine Idee für ein späteres Update; das Speicherformat hält die Affixe deshalb als Liste und nicht als zwei feste Felder. |

**Von Claude vorgeschlagen (06.12.2026), Daniel prüft.** Jede Zeile ist ein Vorschlag, kein Beschluss.

| # | Thema | Vorschlag | Warum |
|---|---|---|---|
| C1 | Träger eines Affixes | Ein Affix ist ein **Charakterwert**, wo es einen gibt. Schaden je Element, je Zauberart, je Zielart und Stückzahlen sind **Fähigkeiten-Effekte** oder **Regeln der Figur**. Kein neuer `StatKey`. | Regel 9: kein paralleler Wert. Die Träger gibt es schon. |
| C2 | Zwei freie Affixe | Beide Affixe kommen frei aus dem Pool der Item-Art, nie zweimal derselbe und nie der Grundwert noch einmal. | Daniels Beispiel „Fläche und Geschoss“ wären zwei Angriffs-Affixe. **Von Daniel bestätigt (06.12.2026).** |
| C3 | Schablone der Tiers | Daniels Beispiel mal einer **Einheit je Affix** (4.4). | Ein Muster für alle Werte; leicht zu merken und zu ändern. |
| C4 | Fenster je Stufe | Je Dungeon-Stufe sind höchstens drei Tiers möglich, das beste davon am seltensten (4.5). | „Je nach Stufe“ innerhalb der Grenzen von Daniel. |
| C5 | Die acht Teile | Je Item-Art genau ein neutrales Teil für die Dungeons (4.2). Formen und Bilder werden von vorhandenen Teilen übernommen. Die 13 Kupfer- und Eisenteile entfallen. | Mit gewürfelten Werten unterscheiden sich zwei Teile derselben Art ohnehin nur noch im Bild. |
| C6 | Schmuck | Fällt wie Rüstung. Der Juwelier stellt nur noch Rahmen her. | Sonst gäbe es zwei Wege zu Ausrüstung. |
| C7 | Veredeln | Entfällt mit dem Herstellen. Essenzen bekommen in Teil 2 ihre neue Aufgabe. | Daniel: Essenzen werden die Ressource fürs Umschmieden. |
| C8 | Chancen | Fundorte, Qualität (außer Kunstwerk) und Sockel wie in 4.6 und 4.7. | Startwerte. |
| C9 | Boss-Beute | Zeigt schon gewürfelte Stücke; Tiers nach Boss und Boss-Stufe (4.5). | Die Wahl wird eine echte Entscheidung. |
| C10 | Stäbe | Kupferstab in der Krypta, die Eisenstäbe im Friedhof (4.8). Stäbe bleiben ohne Zahlenwerte und ohne Affixe. | Entscheidung A11 im Stäbe-PRD. |
| C11 | Einschmelzen und Verkauf | Ohne Rezept: Einschmelzen gibt eine Essenz, der Verkaufswert ist ein fester Wert je Teil mal Qualität. | Beides rechnet heute aus dem Rezept und bräche sonst. |
| C12 | Herkunft merken | Jedes Stück merkt sich, **woher es kommt** (Dungeon oder Boss). | Teil 2 braucht das für die Tier-Grenze beim Umschmieden, die Art der Barren und die Stückzahl-Affixe. |

---

## 1. Ziel

1. **Jedes Stück ist ein Einzelstück.** Zwei Helme sind nicht gleich; einer passt zum Build, der andere nicht.
2. **Der Dungeon ist die Quelle.** Jeder Lauf kann ein Stück bringen, und höhere Stufen bringen bessere.
3. **Ausrüstung steuert den Build.** Rüstung gibt heute nur acht der elf Charakterwerte. Wirkungsbereich, Zustandsstärke, Barriere, Schaden je Element und je Zauberart kommen dazu.
4. **Weniger Systeme.** Herstellen von Ausrüstung, Verbessern, Veredeln und die Level der Stationen fallen weg.

---

## 2. Ist-Stand (gelesen am 06.12.2026)

| Bereich | Heute | Datei |
|---|---|---|
| Item-Definition | `GridEquipmentItemDef`: Art, Form, **fester** `StatBlock`, Rahmen, `socket_override`. 82 Item-Dateien: 31 Rüstung und Schmuck, 19 Rahmen, 8 Stäbe, 24 andere. | `grid_equipment_item_def.gd`, `src/config/items/` |
| Teile je Familie | Kupfer: Kopf, Schultern, Beine, Hände, Füße, Hals, 2 Ringe. Eisen: Kopf, Schultern, Beine, Hände, Füße. Warlock: 10 Teile. Deathknight: 8 Teile. **Eine Brust gibt es nur bei den Bossen.** | `items/*.tres` |
| Herstellen | Schmiede: 13 Rezepte (3 Kupferteile, 7 Eisenteile, 3 Stäbe). Juwelier: 19 Rahmen, Ring, Siegelring, Kette. Zutaten sind nur Barren. | `src/config/recipes/` |
| Dungeon-Beute | Material, Verbrauchsgüter, Relikte, Runen. **Keine Ausrüstung.** Beute liegt im Feld und wird eingesammelt; Tabellen als `LootTableDef` mit `LootEntryDef` (`min_tier`, `max_tier`, `pity_key`). | `src/config/loot/` |
| Dungeon-Stufen | Krypta und Friedhof: ab Stufe 1, **nach oben offen**; die Beute-Chancen erreichen ihr Maximum auf Stufe 10. Friedhof nach dem Sieg über den Warlock. | `dungeon_def.gd:49`, `dungeons/*.tres` |
| Daten je Stück | Keine eigene Klasse. Listen nach `instance_id`: `item_upgrades`, `item_qualities`, `item_artwork_effects` (`SaveData`), `frame_types`, `item_refinements`, `relics.item_sockets` (`MetaProgressionState`). | `save_data.gd`, `meta_progression_state.gd` |
| Werte lesen | Nach **Item-ID**, nicht je Stück: `GameContent.get_equipment_stats_by_item_id()`. | `game_content.gd:234` |
| Rechnung | `Wert = Definition × Qualität × (1 + Verbessern) × (1 + Veredelung) × (1 + Rahmen-Bonus)`, dann `(Basis + Summe) × (1 + Prozent)`, begrenzt durch `CharacterConfig`. Nur das aktive Raster zählt. | `stat_calculator.gd:95` |
| Qualität | Fünf Stufen (+0 / 5 / 10 / 20 / 30 %), gewürfelt beim Herstellen. Schmiede: der Zusatz bestimmt die Chancen. Juwelier: nach Level, mit Garantie für Meisterwerk. | `quality_config.tres`, `quality_roll.gd` |
| Kunstwerk | Zwei Pools: Juwelier 6 Effekte, Schmiede 10. Je Stück wird nur die Effekt-ID gespeichert. | `forge_artwork_effect_pool.tres` |
| Sockel | Nur Kopf, Schultern, Hals, Ring. Die Zahl wird **berechnet** (Qualität, Extra-Sockel), nie gespeichert. Höchstens 4. | `socket_rules.gd:12` |
| Verbessern | Drei Stufen je Stück, Kosten nur Barren; `item_upgrades` im Spielstand; Fenster `UpgradePanel`. | `item_upgrade.gd` |
| Veredeln | Essenz als Schmiede-Zusatz: Qualität, verstärkte Werte, Extra-Sockel (`ItemRefinement`). | `forge_craft.gd:179` |
| Level der Stationen | `Skills.SkillType`: SMELTING, SMITHING, JEWELCRAFTING. Rezepte haben `required_level` und `xp_reward`. Eisen schmelzen: Level 10. | `skills.gd:7`, `recipes/smelt_ingot_iron.tres` |
| Einschmelzen | 20 % der Barren und der EP aus dem **Rezept**, dazu eine Essenz nach Qualität. Ohne Rezept keine Barren. | `item_salvage.gd:20` |
| Verkaufswert | Summe der Materialien im **Rezept** mal Qualität; Beute ohne Rezept hat einen festen Wert in `GoldConfig.loot_values`. | `item_sale_value.gd` |
| Effekte | Sammelstellen: `get_boss_ability_effects()` (Start-Zauber, Dungeon und Boss), `get_passive_effects_for()` (andere Zauber im Dungeon). Spiegel für die Messung: `SimulatedFighter.get_boss_effects`, `PlayerPower._measure`. | `game_state.gd:1857`, `:1947` |
| Effekt mit Zahl aus einem Wurf | Geht schon: Relikte bauen `DamageBonusEffect.new()` mit `percent = Wurf`. | `run_modifiers.gd:65` |
| Krit, Tempo, Regeneration als Effekt | Wirken nur aus Level-up-Karten, nicht aus Baum, Stab oder Boss-Pfad. | `ability_character_stats.gd:60` |
| Boss-Beute | Warlock: 10 Teile und Stab, Wahl aus 2. Deathknight: 8 Teile und 2 Stäbe. Je 4 Boss-Stufen; Qualität aus der Stufe. | `boss_loot/*.tres`, `boss_tiers/*.tres` |
| Zeilen-Grenzen | gdlint: 1000 Zeilen, 20 öffentliche Funktionen. `item_grid_board.gd` hat **1000**, `game_content.gd` 985, `save_data.gd` 21 Funktionen. | `tools/check.ps1` |
| Spielstand | `SCHEMA_VERSION = 34`. Eine andere Version wird abgelehnt; der Dialog „Neu anfangen“ legt die alte Datei als `savegame.corrupt-<Zeit>.json` ab und beginnt neu. | `save_data.gd:105`, `load_failure_dialog.gd` |
| Balancing-Leiter | Sechs Referenzfiguren nennen Item-IDs mit Qualität und **Verbessern-Stufe**. Zwei Budget-Tests sind seit dem 30.11. bekannt rot (Stab-Themen). | `balancing_ladder.tres`, `NOTES.md:1764` |

---

## 3. Scope

**In Scope:** acht neutrale Teile statt der 13 Kupfer- und Eisenteile; die 18 Boss-Teile mit gewürfelten statt festen Werten; Affix-Katalog mit sechs Tiers, Pools je Item-Art; Ausrüstung und Stäbe als Dungeon-Beute; Qualität, Sockel und Kunstwerk beim Fund; gewürfelte Boss-Beute; Speicherung je Stück; Charakterwert-, Effekt- und Regel-Affixe im Dungeon und im Boss-Kampf; Abbau von Herstellen (Ausrüstung, Schmuck, Stäbe), Verbessern, Veredeln und Stations-Leveln; Eisenschmelzen nach Krypta Stufe 1; alle Anzeigen; Zurücksetzen der Spielstände; Regeln-Fenster und Enzyklopädie.

**Out of Scope:** Umschmieden, neue Aufgabe der Essenzen, Knochenstaub, Geisteressenz, Verderben (Teil 2); Boss-Ressourcen und Unikate (Teil 3); Rahmen hinter Dungeon-Stufen; weitere neue Bilder außer der neutralen Brust; Feinschliff des Balancings; Beute-Tabellen für Seelenhirte und Archivar.

**Zwischenstand muss spielbar sein:** Nach diesem PRD findet man Ausrüstung, kann sie tragen, einschmelzen und verkaufen. Essenzen sammeln sich an, haben aber bis Teil 2 keine Verwendung. Die Schmiede zeigt bis dahin nur das Einschmelzen.

---

## 4. Regeln

### 4.1 Aufbau eines Stücks

| Platz | Woher | Regel |
|---|---|---|
| Grundwert | Kleiner Pool der Item-Art (4.2) | Immer ein Charakterwert. Sein Wert ist anderthalbmal so groß wie derselbe Wert als Affix (`base_value_factor`). |
| Affix 1 und 2 | Affix-Pool der Item-Art (4.3) | Zwei verschiedene Affixe, keiner gleich dem Grundwert. |

- Jeder Platz speichert `affix_id`, sein **Tier** (1 bis 6) und den normierten Wurf `t` (0 bis 1) im Bereich des Tiers.
- Jeder Platz würfelt sein Tier **einzeln**. Ein Stück kann T2, T4 und T3 zugleich tragen.
- **Stückzahl-Affixe** (zum Beispiel +1 Geschoss) haben kein Tier und einen festen Wert. Qualität ändert ihn nicht.

### 4.2 Die acht Teile und ihr Grundwert

Im Dungeon gibt es je Item-Art genau ein Teil. Es fällt in jedem Dungeon; was es wert ist, bestimmen Tier, Wurf, Qualität und Sockel.

| Item-Art | Teil (neue ID) | Form und Bild von | Grundwert (einer davon) |
|---|---|---|---|
| Kopf | Helm (`gear_head`) | `iron_helmet` | Leben, Barriere |
| Brust | Brustpanzer (`gear_chest`) | Form 2×3 wie `warlock_chestplate`, **eigenes Bild** | Leben, Barriere, Lebensregeneration |
| Schultern | Schulterplatten (`gear_shoulders`) | `iron_pauldrons` | Leben, Lebensregeneration |
| Beine | Beinschienen (`gear_legs`) | `iron_greaves` | Leben, Bewegungstempo |
| Hände | Handschuhe (`gear_hands`) | `iron_gloves` | Angriffsschaden, Kritische Trefferchance |
| Füße | Stiefel (`gear_feet`) | `iron_boots` | Bewegungstempo, Abklingzeitverringerung |
| Hals | Amulett (`gear_neck`) | `copper_necklace` | Kritischer Schaden, Lebensraub |
| Ring | Ring (`gear_ring`) | `copper_ring` | Kritische Trefferchance, Angriffsschaden |

- Die Namen sind neutral, ohne Material. Etappe 0: Die fünf Eisen-Bilder passen; Amulett und Ring sind kupferbraun und bleiben so. Der Warlock-Brustpanzer ist eine violette Robe und bleibt beim Warlock-Set, deshalb bekommt die neutrale Brust ein eigenes Bild. Alle Item-Bilder werden aus Code gebacken (`tools/item_art/item_art_catalog.gd`); die Brust kommt als neuer Eintrag mit der Eisen-Palette dazu.
- Die Stäbe behalten ihre Namen und IDs (4.8).
- **Boss-Sets (Daniel):** Die 10 Warlock-Teile und die 8 Deathknight-Teile bleiben mit IDs, Namen, Formen und Bildern und fallen weiter nur bei ihrem Boss. Sie verlieren ihre festen Werte und würfeln wie jedes Stück: Grundwert und Affixe aus dem Pool ihrer Item-Art, Tiers aus dem Fenster ihres Bosses (4.5). Wo ein Set zwei Teile einer Art hat (Warlock-Handschuhe und Warlock-Klauen, Warlock-Stiefel und Warlock-Schreiter), teilen sie sich den Pool.

### 4.3 Affix-Pool je Item-Art

„Selten“ heißt ein Fünftel des normalen Gewichts.

| Item-Art | Affixe im Pool |
|---|---|
| Kopf | Wirkungsbereich, Zustandsstärke, Feuerschaden, Frostschaden, Blitzschaden, Schaden mit Flächen und Auren, Abklingzeitverringerung, Lebensregeneration |
| Brust | Leben, Barriere, Lebensregeneration, Lebensraub, Angriffsschaden, Schaden gegen Elite und Bosse |
| Schultern | Wirkungsbereich, Barriere, Angriffsschaden, Schaden der Begleiter, Schaden mit Fallen, Auren ticken schneller |
| Beine | Lebensregeneration, Barriere, Lebensraub, Abklingzeitverringerung, Schaden gegen normale Gegner |
| Hände | Schaden mit Geschossen, Geschosstempo, Kritischer Schaden, Kritische Trefferchance, +1 Durchschlag (selten), +1 Kettensprung (selten), +1 Geschoss (selten) |
| Füße | Abklingzeitverringerung, Lebensregeneration, Leben, Barriere, Schaden gegen normale Gegner |
| Hals | Feuerschaden, Frostschaden, Blitzschaden, Zustandsstärke, Kritischer Schaden, Lebensraub, Schaden der Begleiter, Schaden gegen Elite und Bosse |
| Ring | Feuerschaden, Frostschaden, Blitzschaden, Kritische Trefferchance, Abklingzeitverringerung, Wirkungsbereich, Schaden mit Geschossen, Schaden mit Flächen und Auren |

### 4.4 Tiers und Bereiche

**Schablone (Daniels Beispiel):** T6 = 2–5, jedes Tier darüber liegt um 2 höher. Jeder Affix hat eine **Einheit**; sein Bereich ist die Schablone mal dieser Einheit. Die sechs Bereiche stehen einzeln in der Config (Regel 8), die Schablone ist nur ihr Startwert.

| Tier | Schablone | Beispiel Leben (Einheit 3) | Beispiel Krit-Chance (Einheit 0,4 %) |
|---|---|---|---|
| T6 | 2–5 | 6–15 | 0,8–2,0 % |
| T5 | 4–7 | 12–21 | 1,6–2,8 % |
| T4 | 6–9 | 18–27 | 2,4–3,6 % |
| T3 | 8–11 | 24–33 | 3,2–4,4 % |
| T2 | 10–13 | 30–39 | 4,0–5,2 % |
| T1 | 12–15 | 36–45 | 4,8–6,0 % |

**Katalog (22 Affixe mit Tier, 3 Stückzahl-Affixe):**

| Affix | Träger | Einheit | T6 | T1 |
|---|---|---|---|---|
| Leben | `MAX_HP` | 3 | 6–15 | 36–45 |
| Barriere | `BARRIER` | 2 | 4–10 | 24–30 |
| Lebensregeneration | `HP_REGEN` | 0,02 /s | 0,04–0,10 | 0,24–0,30 |
| Angriffsschaden | `ATTACK_DAMAGE` | 0,01 | 0,02–0,05 | 0,12–0,15 |
| Bewegungstempo | `MOVE_SPEED` | 4 | 8–20 | 48–60 |
| Kritische Trefferchance | `CRIT_CHANCE` | 0,4 % | 0,8–2 % | 4,8–6 % |
| Kritischer Schaden | `CRIT_DAMAGE` | 1,5 % | 3–7,5 % | 18–22,5 % |
| Lebensraub | `LIFESTEAL` | 0,4 % | 0,8–2 % | 4,8–6 % |
| Abklingzeitverringerung | `COOLDOWN_REDUCTION` | 0,4 % | 0,8–2 % | 4,8–6 % |
| Wirkungsbereich | `AREA_OF_EFFECT` | 1 % | 2–5 % | 12–15 % |
| Zustandsstärke | `STATUS_POWER` | 1,5 % | 3–7,5 % | 18–22,5 % |
| Feuerschaden, Frostschaden, Blitzschaden (3) | `DamageBonusEffect`, Tag des Elements | 1 % | 2–5 % | 12–15 % |
| Schaden mit Geschossen | `DamageBonusEffect`, Tag Projektil | 1 % | 2–5 % | 12–15 % |
| Schaden mit Flächen und Auren | `DamageBonusEffect`, Tags AOE und Aura | 1 % | 2–5 % | 12–15 % |
| Schaden der Begleiter | `DamageBonusEffect`, Tag Begleiter | 1 % | 2–5 % | 12–15 % |
| Schaden mit Fallen | `DamageBonusEffect`, Tag Falle | 1 % | 2–5 % | 12–15 % |
| Schaden gegen Elite und Bosse | `TargetKindDamageRule` | 1 % | 2–5 % | 12–15 % |
| Schaden gegen normale Gegner | `TargetKindDamageRule` | 1 % | 2–5 % | 12–15 % |
| Auren ticken schneller | `AuraTickSpeedEffect` | 1 % | 2–5 % | 12–15 % |
| Geschosstempo | `ProjectileSpeedBonusEffect` | 2 % | 4–10 % | 24–30 % |
| +1 Durchschlag | `PiercingEffect` | – | fest 1 | |
| +1 Kettensprung | `ExtraJumpsEffect` | – | fest 1 | |
| +1 Geschoss | `AdditionalProjectilesEffect` | – | fest 1; das zusätzliche Geschoss macht 50 % Schaden | |

### 4.5 Welche Tiers wo fallen

Je Quelle gibt es ein **Fenster** aus ein bis drei Tiers. Die Gewichte vom schlechtesten zum besten: bei drei Tiers 4 : 2 : 1 (57 % / 29 % / 14 %), bei zwei Tiers 2 : 1 (67 % / 33 %).

| Krypta-Stufe | Fenster | | Friedhof-Stufe | Fenster |
|---|---|---|---|---|
| 1–2 | T6 | | 1–2 | T4 |
| 3–5 | T6–T5 | | 3–5 | T4–T3 |
| 6–9 | T6–T4 | | 6–9 | T4–T2 |
| ab 10 | T5–T4 | | 10–14 | T3–T1 |
| | | | ab 15 | T2–T1 |

- Die Krypta gibt auf keiner Stufe etwas Besseres als T4, der Friedhof nichts Schlechteres als T4, auch im Endlos-Modus.
- Stufe 10 ist die Marke, weil dort heute die Beute-Chancen ihr Maximum erreichen.
- **Stückzahl-Affixe:** +1 Durchschlag und +1 Kettensprung fallen ab Friedhof Stufe 1 und bei Bossen, +1 Geschoss ab Friedhof Stufe 6 und beim Deathknight. In der Krypta fallen sie nicht.

| Boss | Boss-Stufe 1–2 | Boss-Stufe 3–4 |
|---|---|---|
| Warlock | T5–T4 | T4–T3 |
| Deathknight | T3–T2 | T2–T1 |

- Die Boss-Beute bietet wie heute eine Auswahl aus dem Set und den Stäben des Bosses an (je 2 Stücke, mehr auf höheren Boss-Stufen), jetzt schon gewürfelt.

- **Herkunft (C12):** Jedes Stück speichert seine Quelle (`origin_id`: `crypt`, `graveyard`, `warlock`, `deathknight`). Das beste Tier einer Herkunft steht in der Config, nicht am Stück: Krypta T4, Friedhof T1, Warlock T3, Deathknight T1.

### 4.6 Fundorte

| Quelle | Ausrüstung |
|---|---|
| Normaler Gegner | 0,02 % je Kill |
| Elite-Gegner | 1,5 % |
| Truhe | Bronze 35 % auf 1 Stück, Silber 1, Gold 2 |
| Schatz-Goblin | 1 Stück |

- **Gemessen in Etappe 0** (Simulation, 300 s je Lauf): 350 bis 920 Kills, 10 bis 100 Elite-Gegner, 0,4 bis 2,6 Truhen und 0,34 Goblins je Lauf. Mit den Zahlen oben sind das rund 0,8 Stücke je Lauf auf Krypta 1, 1,9 auf Krypta 3 und Friedhof 1, rund 3 auf Stufe 10; normale Gegner tragen unter 10 % bei. Die ersten Startwerte (0,3 % und 15 %) hätten 10 bis über 20 Stücke je Lauf ergeben.
- Welches der acht Teile fällt, wird nach Gewicht gezogen (Start: alle gleich). Beide Dungeons lassen dieselben acht Teile fallen; sie unterscheiden sich nur im Tier-Fenster. Die Boss-Sets fallen nur bei ihrem Boss.
- **Gewürfelt wird beim Fallen**, nicht erst beim Buchen wie bei Relikten, weil der Fund in der Farbe seiner Qualität leuchten soll. Dafür braucht es einen eigenen Drop-Typ mit Daten je Stück und eine eigene Liste im Lauf und im Lauf-Ergebnis: Die heutige Beute ist „Item-ID und Menge“, gleiche IDs verschmelzen, und `GameContent` verbietet Ausrüstung in Drops und Beute-Tabellen (`game_content.gd:846`, `:867`).
- Ausrüstung liegt wie andere Beute im Feld und wird eingesammelt. Bei einer Niederlage bleibt sie erhalten (bestehender Grundsatz).
- Die Stufen-Steigerung der Drop-Chancen (`drop_chance_max_percent`) gilt für Ausrüstung **nicht**; höhere Stufen geben bessere Tiers. Weil höhere Stufen viel mehr Elite-Gegner haben (10 auf Krypta 1, fast 100 auf Friedhof 10), steigt die Zahl der Stücke trotzdem auf das Drei- bis Vierfache. Wer das nicht will, deckelt die Elite-Funde je Lauf, wie es die Truhen schon haben (höchstens 3).
- **Volles Lager:** wie bei Relikten. Was keinen Platz findet, wartet in einer gespeicherten Liste und erscheint als Zeile im Inventar („… warten auf Platz im Lager“); nichts geht verloren.
- **Start (Daniel):** Die ersten beiden Gegner, die eine neue Figur tötet, lassen je ein einfaches Stück fallen. „Einfach“ heißt: Qualität Normal, alle drei Plätze in T6, kein Sockel, kein Kunstwerk. Vorschlag für die Teile: zuerst Handschuhe mit Grundwert Angriffsschaden, dann ein Brustpanzer mit Grundwert Leben; die zwei Affixe sind zufällig.
  - Das gilt einmal je Spielstand. Gezählt wird beim Buchen: Ein Stück, das liegen bleibt, fällt im nächsten Lauf wieder.
  - Hintergrund aus Etappe 0: Ohne Ausrüstung stirbt die Figur in der Simulation auf Krypta 1 nach rund 100 s mit 15 Kills, ohne Elite und ohne Truhe. Ob zwei T6-Teile für Krypta Stufe 1 reichen, ist nicht gemessen; das gehört zum zurückgestellten Balancing.

### 4.7 Qualität, Kunstwerk, Sockel beim Fund

| Qualität | Chance | Wirkung auf die drei Plätze |
|---|---|---|
| Normal | 60 % | – |
| Gut | 25 % | +5 % |
| Erlesen | 10 % | +10 % |
| Meisterwerk | 4 % | +20 % |
| Kunstwerk | **1 %** (Daniel) | +30 % und ein Kunstwerk-Effekt |

- **Kunstwerk-Effekt:** Rüstung zieht aus dem bisherigen Schmiede-Pool, Schmuck aus dem Juwelier-Pool. Die Garantie für Meisterwerk (30 Herstellungen) entfällt mit dem Herstellen.
- **Leuchten:** Das Stück im Feld leuchtet in der Farbe seiner Qualität (`QualityTierDef.color`), ab Erlesen mit Lichtsäule, bei Kunstwerk mit dem Ton für legendäre Beute. Shader, Partikel und Licht statt Umfärben.
- **Boss-Beute:** würfelt die Qualität wie ein Fund, mindestens aber die Qualität der Boss-Stufe (heute Normal, Normal, Gut, Gut).

| Sockel beim Fund | Chance |
|---|---|
| keiner | 50 % |
| einer | 40 % |
| zwei | 10 % |

- Sockel haben wie heute nur Kopf, Schultern, Hals und Ring. Die Zahl wird je Stück **gespeichert**; die Rechnung aus Qualität und Extra-Sockeln entfällt. Höchstens 4 bleibt (für Teil 2).
- Heute hat jedes dieser Teile mindestens einen Sockel. „Kein Sockel“ ist mein Vorschlag, nicht Daniels Entscheidung (Frage F9).

### 4.8 Stäbe

| Stab | Fällt |
|---|---|
| `copper_staff` | Krypta, ab Stufe 1 |
| `iron_staff_resonance` | Friedhof, ab Stufe 1 |
| `iron_staff_volley` | Friedhof, ab Stufe 5 |
| Boss-Stäbe | wie heute in der Boss-Beute |

- Ein Zehntel der Ausrüstungs-Funde ist ein Stab (Gewicht in der Config).
- Stäbe haben weiter keine Zahlenwerte und keine Affixe. Sie würfeln Qualität wie beim Herstellen bisher. Der Anfänger-Stab bleibt das Startstück.

### 4.9 Wie die drei Träger wirken

- **Charakterwert:** geht wie bisher in `FinalStats`. Die Rechnung liest die Werte des Stücks statt der festen Werte der Definition: `Wert = Platz × Qualität × (1 + Rahmen-Bonus)`.
- **Fähigkeiten-Effekt:** `GameState` baut aus allen Stücken im aktiven Raster eine Liste von Effekten (je Affix ein Effekt mit der Zahl aus dem Wurf, gleiche Affixe summiert) und hängt sie an `get_boss_ability_effects()` und `get_passive_effects_for()` an. Dieselbe Liste geht an `SimulatedFighter` und `PlayerPower`.
- **Filterpflicht (Etappe 0, von Daniel bestätigt: „Es soll nur das verstärkt werden, was es auch ist“):** Was in `get_boss_ability_effects()` steht, wird heute **nirgends** nach Tags geprüft, weder im Dungeon noch im Boss-Kampf. Die Affix-Effekte werden deshalb vor dem Anhängen mit `AbilityStats.filter_by_tags` gefiltert, mit denselben Tags wie die Baum-Effekte daneben (mit Element-Wechsel der Rune). Sonst verstärkt „Frostschaden“ auch einen Feuerball.
- **Regel der Figur:** dieselbe Liste liefert `TargetKindDamageRule`-Einträge an `get_character_rules()`.
- **Addieren, nicht multiplizieren:** „Frostschaden“ landet im selben Topf wie „+1 % Frostschaden“ aus dem Passivbaum. Etappe 0 hat das bestätigt: Schadens-Boni sind eine Summe, Regeln je Zielart ebenso, Fläche und Wirkungsbereich addieren.
- **Effekte ohne Tag-Filter:** `AdditionalProjectilesEffect`, `PiercingEffect`, `ExtraJumpsEffect` und `ProjectileSpeedBonusEffect` nennen ihr Tag nur für die Anzeige. Etappe 0: Zauber ohne das Tag lesen diese Werte gar nicht (ein Pulsschlag feuert nicht doppelt). Ausnahme sind Glutgeister mit der Erbe-Regel, die Geschosse, Durchschlag und Tempo übernehmen (Annahme A9). Offen für Etappe 8: Die Frostlanze verwirft im Dungeon jeden Durchschlag, solange ihr Talent fehlt (`frost_lance_start_spell.gd:73`); „+1 Durchschlag“ täte dort nichts, im Boss-Kampf aber schon. Zur Laufzeit gebaute Effekte werden nie validiert und müssen ihre Grenzen selbst einhalten (`AdditionalProjectilesEffect` braucht einen Winkel über 0).
- **Messung und Simulation:** Die Simulationen kennen keine Regeln der Figur; Affixe „Schaden gegen …“ kommen dort nicht an. Die Stärke-Messung zählt nur Schaden je Treffer, Abklingzeit und Geschosszahl. Für den Rest tragen die Affixe ihre Faktoren (`power_dps_factor`).
- **Krit, Tempo und Regeneration** laufen nur als Charakterwert, nie als Effekt (Ist-Stand).
- **Rahmen** verstärken wie heute nur Charakterwerte der Stücke in ihrer Fläche.

### 4.10 Einschmelzen und Verkauf ohne Rezept

- **Einschmelzen** gibt genau eine Essenz, passend zum besten Tier des Stücks (T6 Kleine, T5 Mittlere, T4 Große, T3 Prächtige, T2 Überragende, T1 Glorreiche). Keine Barren, keine EP. Stäbe geben eine Kleine Essenz.
- **Verkaufswert:** fester Wert je Teil in `GoldConfig.loot_values` mal dem Faktor der Qualität. Der Mechanismus ist da; alle Teile bekommen einen Eintrag.

---

## 5. Was wegfällt

| Was | Umfang |
|---|---|
| Die Kupfer- und Eisenteile | 8 Kupferteile und 5 Eisenteile samt ihren Einträgen in Icons, Gold-Werten und Balancing-Leiter. An ihre Stelle treten die acht Teile aus 4.2. Die 18 Boss-Teile bleiben und verlieren nur ihre festen Werte. Viele der rund 265 Testdateien, die Item-IDs nennen, nutzen Kupfer- und Eisen-IDs. |
| Herstellen von Ausrüstung | 13 Schmiede-Rezepte, die 3 Schmuck-Rezepte des Juweliers, `ForgeCraft`, `SmithingCraft`, die Schmiede-Zusätze (`ForgeAdditiveDef`), die Garantie für Meisterwerk. Die 19 Rahmen-Rezepte und der Schmelzofen bleiben. |
| Verbessern | `ItemUpgrade`, `ItemUpgradeConfig`, `UpgradePanel`, das Feld `item_upgrades`. |
| Veredeln | `ItemRefinement`, `item_refinements`, die Essenz-Wirkungen in der Schmiede. Die sechs Essenzen und das Zusammenführen bleiben. |
| Level der Stationen | `Skills` mit SMELTING, SMITHING, JEWELCRAFTING, `required_level` und `xp_reward` der Rezepte, EP aus Prägen und Verschmelzen. **Nicht** gemeint ist das Charakter-Level mit dem Passivbaum. |
| Alte Migrationen (Daniel) | `SaveMigration` mit den Schritten v1 → v34, `SaveInventoryMigration`, die Datei `tests/domain/fixtures/savegame_v1.json` und die rund 20 Testdateien, die alte Dokumente hochziehen. Es bleibt die Prüfung der Version; künftige Schritte beginnen bei 35. |
| Freischaltung nach Level | Ersetzt durch feste Bedingungen: **Eisen schmelzen nach Krypta Stufe 1** (Daniel). Mithril bleibt gesperrt, bis das Dungeon-3-PRD es klärt. Alle 19 Rahmen sind herstellbar, bis sie hinter Dungeon-Stufen kommen. |

Etappe 0 listet jede Stelle, die ein Stations-Level liest: Rezept-Voraussetzungen, Qualitäts-Chancen des Juweliers, Zähler für Hergestelltes (`equipment_crafted_count` liefert heute die IDs `crafted-N`), Seiten im Regeln-Fenster und in der Enzyklopädie, die Fortschrittsleisten der Stationsfenster.

---

## 6. Technik

### 6.1 Config (`src/config/affixes/`, `src/config/loot/`)

- `AffixDef`: `id`, `display_name`, `description` (Platzhalter `{w}`), Träger (`STAT`, `EFFECT`, `RULE`), `stat_key` oder Vorlage des Effekts oder der Regel, **sechs Bereiche** (`tier_ranges`, je `min`, `max`), `step`, `shown_as_percent`, `is_count`, Faktoren für das, was die Stärke-Messung nicht kennt.
- `AffixPoolDef` je Item-Art: Grundwert-Einträge und Affix-Einträge mit Gewicht.
- `AffixConfig` (`affix_config.tres`): alle Affixe, die acht Pools, `base_value_factor`, Gewichte der Fenster.
- `GearDropConfig` je Dungeon (an der `DungeonLootConfig`): Gewichte der acht Teile, Fenster je Stufe, Chancen je Quelle, Stab-Anteil, wo welche Stückzahl-Affixe fallen. Je Boss dasselbe an der Boss-Beute.
- `GearFindConfig`: Chancen für Qualität und Sockel beim Fund, Aussehen des Leuchtens je Qualität.
- Das Pflichtfeld `stats` der `GridEquipmentItemDef` bleibt für Rüstung und Schmuck leer; `validate()` verlangt stattdessen einen Pool für die Item-Art.
- Jede Klasse hat `validate()` und einen Test, der die `.tres` lädt (Regel 8).

### 6.2 Domain

- `RolledAffix` (`affix_id`, `tier`, `t`) und `ItemAffixes` (Grundwert, zwei Affixe, `socket_count`, `origin_id`), erzeugt über `static func create(...)`, mit `to_dict`/`from_dict`.
- `GearRoll.roll(item_def, window, config, rng) -> ItemAffixes` zieht Affixe, Tiers und Würfe (Regel 5: der Zufall kommt als Parameter).
- `AffixValues`: Wert eines Platzes, `StatBlock` eines Stücks, Effekte und Regeln eines Stücks.
- Gespeichert in `MetaProgressionState.item_affixes`, Schlüssel `meta_progression.item_affixes`. Nicht in `SaveData`, weil die Klasse an der Zeilen-Grenze ist.
- **Instanz-IDs:** Heute gibt es `crafted-N` und `boss-loot-N` mit je eigenem Zähler; `boss_loot_claim.gd:13` hält fest, dass eine dritte Quelle für Ausrüstung auf einen gemeinsamen Zähler umstellt (Beschluss 27). Die Dungeon-Beute ist diese Quelle: ein Zähler für alle Ausrüstungs-Stücke, Rahmen eingeschlossen.
- **Drop-Typ:** `GearDrop` (Item-ID und `ItemAffixes`, Qualität, Kunstwerk-Effekt) neben `RolledItemDrop`; eigene Liste in `DungeonRun` und `DungeonRunResult`; gebucht in `GameState.collect_dungeon_loot` nach dem Muster von `RelicGrant` samt Warteliste.
- **Boss-Angebot:** `BossLootOffer` hält heute nur Item-IDs und eine Qualität für alle. Es bekommt die gewürfelten Daten je angebotenem Stück; `GameState.claim_boss_loot` übernimmt sie.
- **Aufräumen:** `ItemDestruction`, `ItemSale`, `ItemSalvage` und `MetaProgressionReset` entfernen auch die Affixe. `SaveContentCheck` lehnt Affixe ohne Stück und unbekannte `affix_id` ab.
- `SocketRules.count_for` liest die gespeicherte Zahl.

### 6.3 Vorarbeit wegen der Zeilen-Grenze

`item_grid_board.gd` hat genau 1000 Zeilen. Vor allem anderen wandert der Tooltip-Aufbau in eine eigene Klasse, als eigener Commit ohne Verhaltensänderung.

### 6.4 Spielstand zurücksetzen

- `SCHEMA_VERSION` steigt auf 35, **ohne** Migrationsschritt von 34.
- Ein alter Spielstand wird abgelehnt. Der vorhandene Dialog bietet „Neu anfangen“; die alte Datei bleibt als `savegame.corrupt-<Zeit>.json` liegen.
- `user://settings.cfg` bleibt erhalten.
- Das passiert **einmal**, in Etappe 3. Die Abbau-Etappen entfernen danach nur noch Felder; ein fehlendes Feld ist kein Fehler.
- Etappe 0: Der Weg in den Dialog ist bestätigt. Das Hochzählen ohne Schritt machte rund 20 Tests rot, die alte Dokumente hochziehen. Weil die Kette v1 → v34 danach keinen ladbaren Spielstand mehr erzeugen kann, wird sie mit diesen Tests **entfernt** (Daniel). Getestet bleibt: Version 35 lädt, jede andere Version endet im Dialog.

---

## 7. Anzeige

Für alle Fenster zuerst die Skills `ui-ux-pro-max`, `godot-ui-containers` und `godot-ui-theming`.

| Stelle | Neu |
|---|---|
| Tooltip eines Stücks | Grundwert abgesetzt oben, darunter zwei Affix-Zeilen. Jede Zeile zeigt Wert, Tier und Bereich: „Leben +31 (T2, 30–39)“. Das Tier hat eine eigene Farbe je Stufe. Effekt-Affixe als Satz („+6 % Frostschaden“). |
| Beute im Feld | Leuchtet in der Qualitätsfarbe (4.7). |
| Beute-Übersicht am Laufende | Gefundene Stücke mit Qualität, Tiers und Sockeln. |
| Boss-Beute-Karte | Die gewürfelten Werte des angebotenen Stücks. |
| Boss-„i“ und Dungeon-„i“, Seite Beute | Welche Teile fallen, mit welchem Fenster auf welcher Stufe. |
| Charakter-Fenster | Neuer Block „Weitere Boni“: alle wirkenden Effekt- und Regel-Affixe, summiert. Hört auf `stats_changed`. |
| Stationsfenster | Ohne Level und Fortschrittsleisten. Die Schmiede zeigt bis Teil 2 nur das Einschmelzen. |

Texte: Einzahl und Mehrzahl passend zur Zahl, keine „(e)“-Endungen.

---

## 8. Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge

- **Regeln-Fenster (Regel 12):** neue Seite `InfoSection.Category.ITEM_AFFIXES` „Ausrüstung und Affixe“: Aufbau eines Stücks, die sechs Tiers mit Bereichen je Affix, Pools je Item-Art, Fenster je Dungeon-Stufe und Boss, Qualität und Sockel beim Fund. Die Seiten zu Einschmelzen, Essenzen und Qualität werden berichtigt; die Seite zum Verbessern entfällt.
- **Begriffe** als `StatTermDef`: Grundwert, Affix, Tier, Wurf.
- **Enzyklopädie:** dieselbe Seite im Kapitel der Ausrüstung. Der `CraftingInfoBuilder` verliert Schmiede-Rezepte, Verbessern und Level.
- **Dev-Werkzeuge:** Stück mit gewählten Affixen, Tiers, Würfen, Qualität und Sockeln ins Lager legen; einen Fund im Lauf erzwingen.
- **CHANGELOG** je spielersichtbarer Änderung, mit dem Hinweis auf den zurückgesetzten Spielstand.

---

## 9. Etappen

Jede Etappe: Tests zuerst (rot sehen), dann umsetzen, `powershell -File tools/check.ps1` grün (bis auf die zwei bekannten Stab-Tests), ein Commit je Zweck (Logik und Szenen getrennt), Bericht (fertig / bewusst anders / offene Fragen), Stopp bis „weiter“.

**Reihenfolge:** Erst muss Ausrüstung fallen (Etappe 4). Dann gehen Herstellen und Verbessern (5, 6), solange die festen Werte noch gelten. Erst danach wird die Rechnung auf Werte je Stück umgestellt (7), damit es nie ein Stück ohne Werte gibt. Jeder Abbau ist eine eigene Etappe.

| Nr. | Inhalt | Prüfschritt |
|---|---|---|
| 0 | **Erledigt am 06.12.2026**, Bericht in `docs/migration/NOTES.md`: Stellen mit festen Werten und Stations-Leveln, Weg eines Einzelstücks, Messung je Lauf, Tag-Filter, Spielstand, Vorher-Werte, betroffene Tests, Bilder | – |
| 1 | Vorarbeit: Tooltip aus `item_grid_board.gd` herauslösen | Alle Tests grün, Bildvergleich des Tooltips |
| 2 | Config: die acht neuen Teile (Form und Bild übernommen, die Brust mit neu gebackenem Bild), `AffixDef` mit sechs Bereichen, Pools, Fenster je Dungeon-Stufe und Boss, Chancen für Fundort, Qualität, Sockel | Config-Tests: `.tres` laden, `validate()`; Krypta nie über T4, Friedhof nie unter T4, auf jeder Stufe bis 100 |
| 3 | Domain und Spielstand: `ItemAffixes`, `GearRoll`, `AffixValues`, Speicherung, Aufräumen, `SCHEMA_VERSION` 35. Die alten Migrationen v1 → v34 samt ihren Tests entfernt (eigener Commit). Anzupassen: `tests/domain/save_fixture.gd`, `tests/autoloads/test_game_state_loading.gd` | Tests mit festem Seed; Verteilung über 10 000 Würfe nahe den Gewichten; nie doppelter Affix; alter Spielstand wird abgelehnt |
| 4 | Beute: die acht Teile und die Stäbe fallen im Dungeon (Quellen, Fenster, Qualität, Sockel, Kunstwerk); die Boss-Beute bietet ihre Set-Teile gewürfelt an. Die ersten zwei Gegner einer neuen Figur geben sicher je ein einfaches Stück. Auch Dev-Items (`debug-N`) und die Test-Hilfen, die Ausrüstung ins aktive Raster legen, würfeln jetzt Affixe. Die festen Werte gelten noch | Tests mit festem Seed je Quelle und Stufe; Stück übersteht Laufende, Speichern und Laden; kein Stück entsteht mehr ohne Affixe; das Spiel verhält sich sonst wie vorher |
| 5 | Abbau 1: Herstellen von Ausrüstung, Schmuck und Stäben, Schmiede-Zusätze samt Veredeln, Garantie für Meisterwerk. Einschmelzen und Verkauf ohne Rezept (4.10). Schmiede-Fenster nur mit Einschmelzen | Kein Rezept für Ausrüstung mehr; jedes Teil hat einen Verkaufswert; Einschmelzen gibt die Essenz zum besten Tier; Rahmen und Schmelzofen arbeiten wie vorher |
| 6 | Abbau 2: Verbessern samt Fenster und Feld im Spielstand; Balancing-Leiter ohne `upgrade_level` | Rechnung ohne Verbessern; kein Aufruf des Fensters mehr |
| 7 | Rechnung umstellen: Werte je Stück (4.9), gespeicherte Sockelzahl; **die 13 Kupfer- und Eisenteile entfernt, die festen Werte der 18 Boss-Teile entfernt**; Referenzfiguren tragen die acht Teile und die Boss-Teile mit grob gesetzten Tiers und Würfen (Daniel). 181 Testdateien nennen eine der 13 alten IDs: rund 50 prüfen deren Werte, Rezepte oder Stufen und werden neu geschrieben oder gelöscht, rund 122 nutzen eine ID nur als Beispiel und wechseln auf die neuen, 9 sind gemeinsame Hilfen. Anzupassen: `test_item_defs`, `test_boss_item_defs`, `test_deathknight_item_defs`, `test_iron_gear`, `test_jewelry_items`, `test_game_content`, `test_character_stats_item`, `test_boss_loot_info_builder`, `test_reference_character_calc`, `test_balancing_ladder_config`, die `test_power_budget*` | Tests aus der Config nachgerechnet; Stückzahl-Affixe ändern sich nie; kein Stück im Spiel ohne Werte |
| 8 | Effekt- und Regel-Affixe: Sammelstellen mit Tag-Filter, Dungeon und Boss, Spiegel in Simulation und Messung | Je Träger ein Test für Dungeon und Arena; Summe mit Baum-Bonus ist additiv; **je Affix mit Tag ein Test, dass er einen Zauber ohne das Tag nicht verstärkt** (Frostschaden und Feuerball, Geschoss-Schaden und Pulsschlag, Auren-Takt und Feuerball), im Dungeon und im Boss-Kampf |
| 9 | Abbau 3: Level der drei Stationen; Eisen schmelzen nach Krypta Stufe 1; alle Rahmen herstellbar | Tests: Eisen vor Krypta Stufe 1 gesperrt, danach frei; kein Rezept verlangt ein Level |
| 10 | Anzeige: Tooltip mit Tier, Leuchten im Feld, Beute-Übersicht, Boss-Karten, „i“-Seiten, Charakter-Fenster, Stationsfenster | Bilder in 1920×1080 und 1280×720, Aufnahme des Leuchtens je Qualität; **Daniels Blick** |
| 11 | Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge, CHANGELOG | Builder-Tests; Config-Tests |

---

## 10. Akzeptanzkriterien

1. In der Krypta und im Friedhof fällt Ausrüstung bei Elite-Gegnern, aus Truhen, beim Schatz-Goblin und sehr selten bei normalen Gegnern.
2. Im Dungeon fallen genau acht Rüstungs- und Schmuckteile, eines je Item-Art; Kupfer- und Eisenteile gibt es nicht mehr. Die Boss-Sets gibt es weiter, mit gewürfelten Werten. Jedes gefundene Stück hat einen Grundwert aus dem Pool seiner Art und zwei verschiedene Affixe, jeden mit Tier und Wurf.
3. Ein Stück aus der Krypta hat auf keiner Stufe ein besseres Tier als T4, eines aus dem Friedhof kein schlechteres als T4; höhere Stufen geben bessere Fenster wie in 4.5.
4. Der Fund leuchtet in der Farbe seiner Qualität. Über viele Funde liegt Kunstwerk bei 1 %.
5. Die Sockelzahl ist je Stück gewürfelt und gespeichert; zwei Sockel sind seltener als einer.
6. Stäbe fallen im Dungeon, die Eisenstäbe erst im Friedhof.
7. Jeder der 25 Affixe tut, was sein Text sagt, im Dungeon und im Boss-Kampf, und verstärkt nur Zauber, zu denen er passt: Frostschaden ändert den Schaden eines Feuerballs nicht.
7a. Eine neue Figur bekommt von den ersten beiden Gegnern je ein einfaches Stück (Normal, T6, ohne Sockel), genau einmal je Spielstand.
8. Die Boss-Beute zeigt gewürfelte Stücke; das gewählte Stück hat genau die gezeigten Werte.
9. Ausrüstung, Schmuck und Stäbe lassen sich nicht mehr herstellen; Verbessern und Veredeln gibt es nicht mehr; keine Station hat ein Level.
10. Eisen lässt sich schmelzen, sobald Krypta Stufe 1 geschafft ist.
11. Einschmelzen gibt eine Essenz passend zum besten Tier; jedes Teil hat einen Verkaufswert.
12. Ein Spielstand der Version 34 lädt **nicht**; „Neu anfangen“ ergibt einen frischen Spielstand, die Einstellungen bleiben. Die Migrationsschritte v1 → v34 gibt es nicht mehr.
13. Die vier Grenzen der Balancing-Leiter sind unverändert, und außer den zwei bekannten Stab-Tests ist kein Budget-Test rot; `item_grid_board.gd`, `game_content.gd`, `dungeon_world.gd` und `boss_arena.gd` sind nicht länger als vorher.
14. Alles Neue steht im Regeln-Fenster und in der Enzyklopädie; nichts Entferntes steht noch dort.

---

## 11. Annahmen (von Claude Code getroffen, bitte widersprechen, wenn etwas nicht passt)

| Nr. | Annahme | Warum |
|---|---|---|
| A1 | Der Grundwert ist immer ein Charakterwert und würfelt sein Tier wie ein Affix. | Er soll verlässlich sein; das Besondere kommt über die Affixe. |
| A2 | Sockel haben weiter nur Kopf, Schultern, Hals und Ring. | Unverändert; sonst müsste das Relikt-Balancing mit. |
| A3 | Die Dungeon-Gewichte (Regeneration, Tempo, Lebensraub, Abklingzeit zählen im Dungeon halb) bleiben. | Sie hängen am Wert, nicht an der Quelle. |
| A4 | Die Chance je Gegner steigt mit der Dungeon-Stufe nicht; die Zahl der Stücke je Lauf steigt nur, weil es mehr Elite-Gegner und Truhen gibt (von unter 1 auf rund 3). Kein Deckel je Lauf. | Einfach; ein Deckel wie bei den Truhen ist möglich, wenn das Lager zu voll wird. |
| A5 | Nach dem Entfernen der alten Migrationen bleibt `SaveMigration` als leere Kette bestehen. | Der nächste Umbau des Spielstands braucht wieder einen Ort für seinen Schritt. |
| A6 | Mithril-Schmelzen bleibt gesperrt. | `PRD_Freischaltungen.md` F5: Das klärt das Dungeon-3-PRD. |
| A7 | Seelenhirte und Archivar geben weiter keine Ausrüstung. | Eigene PRDs. |
| A8 | Alle acht Teile fallen überall gleich häufig. | Startwert; Gewichte je Dungeon stehen in der Config. |
| A9 | Glutgeister mit der Erbe-Regel übernehmen auch Geschoss-, Durchschlag- und Tempo-Affixe der Ausrüstung. | So erben sie heute schon dieselben Werte aus Runen; eine Ausnahme nur für Ausrüstung wäre schwer zu erklären. |

---

## 12. Offene Fragen an Daniel

| Nr. | Frage | Was gilt, bis du antwortest |
|---|---|---|
| F1 | Boss-Sets. | **Entschieden (Daniel, 06.12.2026):** Sie bleiben als eigene Teile mit ihren Bildern. |
| F2 | Passen die Fenster je Stufe (4.5), vor allem die Marken 3, 6, 10 und 15? | Wie beschrieben. |
| F3 | Fundchancen nach der Messung (4.6): knapp 2 Stücke je Lauf auf mittleren Stufen, rund 3 auf Stufe 10. Passt das? Dazu: Sind Handschuhe (Angriffsschaden) und Brustpanzer (Leben) die richtigen zwei Start-Teile? | **Start entschieden (Daniel, 06.12.2026):** Die ersten Gegner geben sicher 2 einfache Items. Chancen und Start-Teile wie in 4.6, bis du etwas anderes sagst. |
| F4 | Soll Veredeln wirklich ganz wegfallen (C7), und fällt Schmuck wie Rüstung (C6)? | Ja, beides. |
| F5 | Budget-Tests ohne Verbessern und feste Werte. | **Entschieden (Daniel, 06.12.2026):** Die Referenzfiguren bekommen grob gesetzte Tiers und Würfe, die Tests bleiben an. |
| F6 | Eisen: Mit dem Herstellen und dem Verbessern verliert Eisen seine Verwendung, obwohl es jetzt früher freigeht. Teil 2 schlägt Barren als Kosten beim Umschmieden vor. Reicht das? | Ja, siehe Teil 2. |
| F7 | Boss-Beute: Fenster nach Boss und Boss-Stufe wie in 4.5, und Wahl zwischen schon gewürfelten Stücken? | Ja. |
| F8 | Stäbe: `copper_staff` in der Krypta, `iron_staff_resonance` ab Friedhof Stufe 1, `iron_staff_volley` ab Friedhof Stufe 5, jeder zehnte Fund ein Stab? | Wie beschrieben. |
| F10 | Alte Migrationskette. | **Entschieden (Daniel, 06.12.2026):** Sie wird samt ihren Tests entfernt. |
| F9 | Sockel beim Fund: Darf ein Stück auch **keinen** Sockel haben (50 % keiner, 40 % einer, 10 % zwei)? Heute hat jedes Teil mit Sockeln mindestens einen. Die Alternative wäre 85 % einer, 15 % zwei. | Wie in 4.7: auch kein Sockel. |
