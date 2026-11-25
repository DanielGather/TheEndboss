# PRD – Relikt-Katalog (15 weitere Relikte)

**Projekt:** TheEndboss – Godot 4.7.2 (GDScript)
**Bereich:** Dungeon – Relikt-Effekte, Level-up, Beute, Gegner, Heilung
**Stand:** 19.11.2026 · Version 1.0
**Gilt zusammen mit:** `00_PROJEKT_KONTEXT_TECHNIK.md`, `01_STAND_IMPLEMENTIERT.md`, `CLAUDE.md` im Spielordner (Coding Rules 1–12). Bei Abweichungen gilt der Code.
**Reihe:** Teil 4 von 4 – `PRD_Beute_Fortschrittskette.md` → `PRD_Verbrauchsgueter_Verbannen.md` → `PRD_Sockel_Praegen.md` → **dieses PRD**
**Voraussetzungen:** Alle drei Vorgänger sind umgesetzt (Schatz-Goblin, Truhen, `RunModifiers`, Verbannen, Relikt-Grundsystem mit Glutsplitter, Magnetstein, Seherauge).

> Jedes Relikt ist eine `RelicDef`-`.tres` aus `PRD_Sockel_Praegen.md`. Dieses PRD ergänzt die nötigen `RunModifiers`-Felder und Verhaltens-Nodes. Alle Zahlen sind Startwerte fürs Balancing.

---

## 0. Entscheidungen (Daniel, 19.11.2026)

- **Alle vorgeschlagenen Relikte** kommen ins Spiel (18 insgesamt, 3 davon schon im Sockel-PRD).
- Sie wirken **nur im Dungeon** und nur geprägt im aktiven Raster.
- **Gleiche Relikte wirken nur einmal** (bester Wurf), verschiedene addieren sich.

---

## 1. Grundregeln für alle Relikte dieses PRDs

1. **Nur über `RunModifiers` oder Verhaltens-Nodes.** Kein Relikt greift direkt in eine Szene. Systeme lesen ihre `RunModifiers`-Felder.
2. **Neutrale Standardwerte:** Zähler 0, Faktoren 1.0, Schalter `false`. Ohne Relikte verhält sich das Spiel exakt wie vorher (Test).
3. **Faktor-Felder addieren ihre Boni:** Alle `*_mult`-Felder starten bei 1.0, jedes Relikt addiert seinen Bonus (`mult += bonus`). Zwei Relikte mit +30 % und +25 % ergeben × 1,55, nicht × 1,625.
4. **Neue Schaden-Quellen** (Spiegelschuss, Aschekrone, Kettenfunke, Vulkan-Explosion) tragen eine eigene `source_ability_id` und einen Lebensraub-Koeffizienten in ihren Params (Start 0,0, Ausnahme Spiegelschuss 0,5). Spiegelschuss zählt als `fireball` (für Feuerball-Talente), die anderen nicht.
5. **Verfluchte Relikte** zeigen ihren Nachteil im Tooltip **rot**, und der Startbildschirm warnt vor dem Lauf („Verflucht: Gegner +20 % Leben“).
6. Alle Kartentexte entstehen aus `description` + Würfen (Platzhalter `{w1}`, `{w2}`), nie aus Code-Strings.

---

## 2. Übersicht

| # | ID | Name | Größe | Stufe | Kategorie | Wurf | Pool |
|---|---|---|---|---|---|---|---|
| – | `glutsplitter` | Glutsplitter | 1×1 | Selten | Fähigkeit | +10–20 % | selten *(Sockel-PRD)* |
| – | `magnetstein` | Magnetstein | 1×1 | Selten | Beute | +30–60 % | selten *(Sockel-PRD)* |
| – | `seherauge` | Seherauge | 1×2 | Legendär | Karten | fest | gold *(Sockel-PRD)* |
| 1 | `zwillingsdocht` | Zwillingsdocht | 1×1 | Selten | Fähigkeit | jeder 10.–7. | selten |
| 2 | `spiegelscherbe` | Spiegelscherbe | 1×1 | Selten | Fähigkeit | 40–60 % | selten |
| 3 | `aschekrone` | Aschekrone | 1×1 | Selten | Fähigkeit | 15–25 % | selten |
| 4 | `seelenkette` | Seelenkette | 1×1 | Selten | Fähigkeit | 50–80 % | selten |
| 5 | `gezinkte_karte` | Gezinkte Karte | 1×1 | Selten | Karten | bis Level 12–8 | selten |
| 6 | `vorbestimmung_*` | Vorbestimmung (4 Varianten) | 1×1 | Selten | Karten | fest | selten |
| 7 | `bannring` | Bannring | 1×1 | Selten | Karten | +1–2 | selten |
| 8 | `goblinkoeder` | Goblinköder | 1×1 | Selten | Beute | ×1,5–2,0 | selten |
| 9 | `schatzsucher_kompass` | Schatzsucher-Kompass | 1×1 | Selten | Beute | ×1,5–2,0 | selten |
| 10 | `krone_des_schwarms` | Krone des Schwarms | 1×2 | Verflucht | Fluch | +25–35 % | gold |
| 11 | `verfluchte_muenze` | Verfluchte Münze | 1×2 | Verflucht | Fluch | +25–15 % | gold |
| 12 | `gierige_hand` | Gierige Hand | 1×2 | Verflucht | Fluch | +20–30 % | gold |
| 13 | `herz_des_vulkans` | Herz des Vulkans | 1×2 | Legendär | Build | 6–12 % | gold |
| 14 | `zeitsand` | Zeitsand | 1×2 | Legendär | Build | 2–3 s | gold |
| 15 | `geisterschild` | Geisterschild | 1×1 | Legendär | Build | 30–20 % | gold |

„jeder 10.–7.“, „bis Level 12–8“, „+25–15 %“, „30–20 %“: kleiner ist besser (`higher_is_better = false`).

---

## 3. Fähigkeits-Relikte

### 3.1 Zwillingsdocht
- **Text:** „Jeder {w1}. Feuerball wird doppelt geschossen.“
- **Wurf:** 10 bis 7, Schritt 1, `higher_is_better = false`.
- **`RunModifiers`:** `twin_wick_every_nth: int = 0` (0 = aus).
- **Umsetzung:** Eigener Schuss-Zähler, **dieselbe** Domain-Entscheidungsfunktion wie der Kunstwerk-Effekt *Zwillingsfeuer* (`every_nth_shot`), aber getrennter Zähler. Mit Zwillingsfeuer zusammen kann ein Schuss dreifach werden – gewollt.
- **Abgrenzung:** Nur der Hauptschuss zählt, Mehrfachschuss-Projektile nicht.

### 3.2 Spiegelscherbe
- **Text:** „Jeder Feuerball wird zusätzlich nach hinten geschossen und verursacht {w1} Schaden.“
- **Wurf:** 40–60 %, Schritt 5 %.
- **`RunModifiers`:** `mirror_shot_damage: float = 0.0`.
- **Umsetzung:** Beim Abfeuern des **Hauptschusses** ein zweiter Feuerball in Gegenrichtung (180°) mit `damage × mirror_shot_damage`. Kein eigener Zwillings-/Glutkern-Zähler, keine Mehrfachschuss-Kopien. Lebensraub-Koeffizient 0,5. Zählt als `fireball`.

### 3.3 Aschekrone (benötigt Feuerwelle)
- **Text:** „Die Feuerwelle hinterlässt 2 s lang brennenden Boden, der alle 0,5 s {w1} des Wellenschadens verursacht.“
- **Wurf:** 15–25 %, Schritt 1 %.
- **`requires_ability`:** `&"feuerwelle"` (wartet, bis Feuerwelle im Lauf gewählt ist).
- **`RunModifiers`:** `ash_crown_damage: float = 0.0`.
- **Umsetzung:** Verhaltens-Node lauscht auf das Signal „Feuerwelle ausgelöst“. Erzeugt eine Brandfläche am Auslösepunkt. Params in `aschekrone_params.tres`: `duration_s 2.0`, `tick_s 0.5`, `radius_factor 0.6` (Anteil am Wellenradius), Optik (Bodenkreis additiv, Glut-Partikel, `z_index` unter Gegner-Projektilen). Pooling, höchstens `max_active_fields` (Start 6).

### 3.4 Seelenkette (benötigt Funkenseelen)
- **Text:** „Funken springen nach einem Treffer auf einen weiteren Gegner und verursachen dort {w1} Schaden.“
- **Wurf:** 50–80 %, Schritt 5 %.
- **`requires_ability`:** `&"funkenseelen"`.
- **`RunModifiers`:** `spark_chain_damage: float = 0.0`.
- **Umsetzung:** Nach dem Treffer sucht der Funke das nächste **andere** Ziel in `chain_range_px` (Start 200) und springt einmal (kurze Linie als Blitz). Mit Durchschlag (Funkenseelen Stufe 3) springt er erst nach dem letzten Treffer. Zählt für `max_active_sparks`.

---

## 4. Karten-Relikte

### 4.1 Gezinkte Karte
- **Text:** „Spätestens beim Level-up auf Level {w1} bekommst du eine legendäre Karte angeboten.“
- **Wurf:** 12 bis 8, Schritt 1, `higher_is_better = false`.
- **`RunModifiers`:** `guaranteed_legendary_by_level: int = 0`.
- **Umsetzung:** In `UpgradeRoller`: Ist bis zu diesem Level noch keine legendäre Karte **angeboten** worden und ist eine ziehbar, wird sie beim Level-up auf dieses Level gesetzt (wie die Pity-Regel). `legendary_min_player_level` gilt weiter. Nur einmal pro Lauf.

### 4.2 Vorbestimmung (4 Varianten)
- **IDs/Texte:** `vorbestimmung_feuermantel` „Du startest mit Feuermantel (Stufe 1).“, `vorbestimmung_feuerwelle`, `vorbestimmung_meteorschauer`, `vorbestimmung_funkenseelen`.
- **Wurf:** keiner.
- **`RunModifiers`:** `start_upgrades: Array[StringName] = []`.
- **Umsetzung:** Zu Laufbeginn werden diese Upgrades wie gewählte Karten auf Stufe 1 angewendet (`RunUpgradeState.apply`), **vor** Startfunke/Münze-Level-ups. Sie zählen auf `max_active_abilities`. Übersteigen sie das Limit, wird der Rest ignoriert und am Startbildschirm gewarnt.
- Verschiedene Varianten sind verschiedene Relikte und addieren sich. Pool-Gewicht je Variante 0,25 (zusammen wie ein Relikt).
- Wird ein so gestartetes Upgrade später im Lauf verbannt, bleibt Stufe 1 aktiv, es kommen nur keine weiteren Stufen.

### 4.3 Bannring
- **Text:** „+{w1} Verbannungen in jedem Lauf.“
- **Wurf:** 1–2, Schritt 1.
- **`RunModifiers`:** `extra_banishes` (vorhanden aus dem Verbrauchsgüter-PRD).

---

## 5. Beute-Relikte

### 5.1 Goblinköder
- **Text:** „Schatz-Goblins erscheinen {w1} so oft.“ (Anzeige „×1,7“)
- **Wurf:** Bonus +0,5 bis +1,0 (also ×1,5–2,0), Schritt 0,1.
- **`RunModifiers`:** `goblin_spawn_chance_mult: float = 1.0`.
- **Umsetzung:** `spawn_chance` des Schatz-Goblins × Faktor. `max_per_run` bleibt. Pity unverändert.

### 5.2 Schatzsucher-Kompass
- **Text:** „Elites lassen {w1} so oft Truhen fallen. +1 Truhe pro Lauf möglich.“
- **Wurf:** Bonus +0,5 bis +1,0, Schritt 0,1.
- **`RunModifiers`:** `chest_chance_mult: float = 1.0`, `extra_chest_cap: int = 0` (fest +1).
- **Umsetzung:** `elite_chest_chance × chest_chance_mult`, `max_elite_chests_per_run + extra_chest_cap`.

---

## 6. Verfluchte Relikte

### 6.1 Krone des Schwarms
- **Text:** „Es erscheinen 30 % mehr Gegner. Du erhältst {w1} mehr EXP und Material.“ – Nachteil rot.
- **Wurf:** +25–35 %, Schritt 1 %.
- **`RunModifiers`:** `spawn_rate_mult` (fest +0,30), `exp_mult`, `loot_amount_mult` (je + Wurf).
- **Umsetzung:** Director/Spawner × `spawn_rate_mult` (inkl. Horden-Ereignisse, `max_enemies` bleibt die harte Obergrenze). EXP-Orb-Wert × `exp_mult`. `loot_amount_mult` fließt in den vorhandenen `loot_multiplier` von `EnemyDrops.roll` (bzw. dieselbe Mengen-Skalierung im `LootRoller`) und wirkt nur auf **Material-Mengen**, **nicht** auf Truhen, Relikte, Verbrauchsgüter.

### 6.2 Verfluchte Münze
- **Text:** „Du startest mit 2 Level-ups. Gegner haben {w1} mehr Leben.“ – Nachteil rot.
- **Wurf:** +25 bis +15 %, Schritt 1 %, `higher_is_better = false` (weniger Fluch = besser).
- **`RunModifiers`:** `start_level_ups` (fest +2), `enemy_hp_mult` (+ Wurf).
- **Umsetzung:** `enemy_hp_mult` wirkt auf alle Dungeon-Gegner inkl. Elites und Schatz-Goblin (nach der Stufen-Skalierung).

### 6.3 Gierige Hand
- **Text:** „Du erhältst {w1} mehr Material. Dein max. Leben im Dungeon sinkt um 15 %.“ – Nachteil rot.
- **Wurf:** +20–30 %, Schritt 1 %.
- **`RunModifiers`:** `loot_amount_mult` (+ Wurf), `max_hp_mult` (fest −0,15).
- **Umsetzung:** `max_hp_mult` wird **nach** der Dungeon-Gewichtung auf das max. Leben angewendet (min. 1). Gilt nicht im Bosskampf (dort wirken Relikte nie).

---

## 7. Build-Relikte (Legendär)

### 7.1 Herz des Vulkans
- **Text:** „Getötete Gegner explodieren mit {w1} Chance und treffen alles in der Nähe. Explosionen können weitere auslösen.“
- **Wurf:** 6–12 %, Schritt 1 %.
- **`RunModifiers`:** `vulcan_explosion_chance: float = 0.0`.
- **Params** (`herz_des_vulkans_params.tres`): `radius_px 70`, `damage_factor 0.5` (× aktueller Feuerball-Schaden, kein Krit), `max_chain_depth 3`, `max_explosions_per_second 25` (Performance-Schutz, überzählige verfallen), Optik (Ring + Funken, gepoolt), Lebensraub 0.
- **Umsetzung:** Verhaltens-Node lauscht auf Gegner-Tod. Kills durch die Explosion haben `source_ability_id = &"vulcan_heart"` und können selbst explodieren (Tiefe zählt mit). Elites/Schatz-Goblin können auslösen, der Goblin wird von Explosionen normal getroffen.

### 7.2 Zeitsand
- **Text:** „Alle 60 s laufen Gegner und ihre Geschosse {w1} lang verlangsamt.“
- **Wurf:** 2,0–3,0 s, Schritt 0,1.
- **`RunModifiers`:** `time_sand_duration_s: float = 0.0`.
- **Params:** `interval_s 60`, `first_after_s 60`, `enemy_speed_factor 0.4` (gilt für Bewegung, Angriffstempo und Gegner-Projektile; Magier-Strahl tickt langsamer), Optik (sandfarbene Bildschirm-Tönung, HUD-Sanduhr mit Countdown bis zum nächsten Auslösen).
- **Umsetzung:** Zentraler Gegner-Zeitfaktor (falls es keinen gibt: ein `enemy_time_scale` im Lauf-Zustand, den Gegner-Bewegung, Angriffs-Timer und Gegner-Projektile lesen). **Nicht** `Engine.time_scale` (der Spieler bleibt schnell).

### 7.3 Geisterschild
- **Text:** „Geisterbrand verringert deine Heilung nur noch um {w1} statt um 50 %.“
- **Wurf:** 30 bis 20 %, Schritt 1 %, `higher_is_better = false`.
- **`RunModifiers`:** `max_healing_reduction: float = 1.0`.
- **Umsetzung:** `HealingCalc.apply` begrenzt die stärkste aktive Reduktion auf `max_healing_reduction`. HUD-Anzeige von Geisterbrand zeigt dann den echten Wert („−25 %“). Gilt für alle Heilungsreduktionen mit derselben `stack_id`.

---

## 8. Pools und Gewichte

**`relic_pool_rare.tres`** (Silber 35 %, Gold 70 % der Fälle) – je Gewicht 1:
Glutsplitter, Magnetstein, Zwillingsdocht, Spiegelscherbe, Aschekrone, Seelenkette, Gezinkte Karte, Vorbestimmung (4 × 0,25), Bannring, Goblinköder, Schatzsucher-Kompass.

**`relic_pool_gold.tres`** (Gold 30 % der Fälle) – je Gewicht 1:
Seherauge, Herz des Vulkans, Zeitsand, Geisterschild, Krone des Schwarms, Verfluchte Münze, Gierige Hand.

Die Chancen der Truhen stehen im Sockel-PRD (Abschnitt 9) und werden hier nicht geändert.

---

## 9. Reihenfolge zu Laufbeginn

1. `RelicEffectSet` + Verbrauchsgüter → `RunModifiers`
2. `start_upgrades` (Vorbestimmung) anwenden
3. Start-Level-ups (Startfunke + Verfluchte Münze) als Overlays
4. Verhaltens-Nodes (Aschekrone, Herz des Vulkans, Zeitsand) starten, wartende Relikte (`requires_ability`) hören auf das Signal „Fähigkeit hinzugefügt“
5. Erster Spawn

---

## 10. Anzeige

- Startbildschirm „Vorbereitung“: aktive Relikte; verfluchte mit rotem Rand und Nachteil-Zeile; wartende („benötigt Feuerwelle“) grau.
- Dungeon-Tab: Abschnitt „Relikte“ mit echten Werten; Zeitsand-Countdown; Herz-des-Vulkans-Explosionen in der Lauf-Statistik („Vulkan-Explosionen: 312“).
- Regeln-Fenster „Relikte“: alle 18 mit Bereich, gruppiert nach Kategorie, erzeugt aus den Resources.
- Dungeon-Info-Box: „Deine Werte im Dungeon“ zeigt die Relikt-Faktoren (Gegner-Leben, Spawnrate, EXP, Material, max. Leben).

---

## 11. Dev-Werkzeuge (nur Debug-Build)

- Debug-Geber: jedes Relikt mit Wurf-Regler (schon aus dem Sockel-PRD), Knopf „alle 18 als Satz ins Lager“.
- Im Lauf: Zeitsand sofort auslösen; Herz-des-Vulkans-Chance auf 100 % schalten; `RunModifiers` live anzeigen.

---

## 12. Tests (GUT, headless)

- **Neutral:** Ohne Relikte sind alle neuen `RunModifiers`-Felder neutral und Spawn, EXP, Beute, Leben, Heilung, Level-up verhalten sich exakt wie vorher.
- Faktor-Felder addieren Boni (Krone + Gierige Hand Material = × 1,55 bei 30 % und 25 %).
- Zwillingsdocht: n-ter Schuss doppelt, eigener Zähler unabhängig von Zwillingsfeuer.
- Spiegelscherbe: genau ein Rückwärtsschuss pro Hauptschuss, Schaden × Wurf, keine Kopien aus Mehrfachschuss.
- Aschekrone: wirkt erst ab gewählter Feuerwelle; Fläche tickt `duration/tick`-mal; `max_active_fields`.
- Seelenkette: springt genau einmal auf ein anderes Ziel in Reichweite; kein Sprung ohne Ziel.
- Gezinkte Karte: legendäre Karte spätestens auf Level `w1`, nur einmal, nicht vor `legendary_min_player_level`.
- Vorbestimmung: Upgrades auf Stufe 1 vor dem ersten Level-up; Limit wird eingehalten.
- Goblinköder/Kompass: Chancen × Faktor, Caps.
- Krone: Spawnrate × 1,3 innerhalb `max_enemies`; EXP und Material × Faktor; Truhen/Relikte nicht.
- Münze: +2 Start-Level-ups; Gegner-Leben × Faktor (auch Elites, Goblin).
- Gierige Hand: max. Leben × 0,85 nach Gewichtung, nie unter 1.
- Herz des Vulkans: Chance mit festem Seed; Kettentiefe ≤ 3; Obergrenze pro Sekunde.
- Zeitsand: erster Auslöser nach 60 s, Dauer = Wurf, Gegnertempo × 0,4, Spieler unverändert.
- Geisterschild: Reduktion auf Wurf begrenzt, höhere Reduktionen gekappt, niedrigere unverändert.
- Pools: jedes Relikt aus dem Katalog ist in genau einem Pool; Vorbestimmungs-Varianten zusammen Gewicht 1.

---

## 13. Abnahmekriterien

1. Alle 15 Relikte dieses PRDs fallen aus Truhen, lassen sich prägen und wirken im Dungeon wie in Abschnitt 3–7 beschrieben – mit gewürfelten Werten im angegebenen Bereich.
2. Ohne geprägte Relikte spielt sich der Dungeon exakt wie vorher.
3. Verfluchte Relikte zeigen ihren Nachteil rot im Tooltip und als Warnung auf dem Startbildschirm.
4. Relikte mit Voraussetzung wirken erst, wenn die Fähigkeit im Lauf aktiv ist, und sind bis dahin als „wartet“ markiert.
5. Herz des Vulkans und Aschekrone halten bei vollem Bildschirm die Bildrate (Obergrenzen greifen).
6. Regeln-Fenster und Startbildschirm zeigen alle Relikte mit echten Zahlen.
7. Alle Werte in `.tres`, `tools/check.ps1` grün, Patchnotes aktualisiert.

---

## 14. Etappen für Claude Code

Nach jeder Etappe `tools/check.ps1` grün, Commit, kurzer Bericht, **Stopp**.

| # | Etappe | Relikte | Prüfpunkt im Spiel |
|---|---|---|---|
| 1 | **Karten** | Gezinkte Karte, Vorbestimmung ×4, Bannring | Start mit Feuermantel; legendäre Karte spätestens auf Level X; mehr Verbannungen |
| 2 | **Beute** | Goblinköder, Schatzsucher-Kompass | Mit Dev-Beute-Simulation: mehr Goblins, mehr Truhen |
| 3 | **Fähigkeiten** | Zwillingsdocht, Spiegelscherbe, Aschekrone, Seelenkette | Doppelschüsse, Rückwärtsschuss, Brandboden, springende Funken sichtbar |
| 4 | **Flüche** | Krone des Schwarms, Verfluchte Münze, Gierige Hand + rote Anzeige/Warnung | Mehr Gegner und mehr Beute; zähere Gegner; weniger Leben |
| 5 | **Build** | Herz des Vulkans, Zeitsand, Geisterschild | Kettenexplosionen; Zeitlupe alle 60 s; Geisterbrand zeigt −25 % |
| 6 | **Abschluss** | Pools füllen, Regeln-Fenster, Info-Box, Lauf-Statistik, Patchnotes, `01_STAND_IMPLEMENTIERT.md` | Gold-Truhen per Dev öffnen: alle Stufen kommen vor |

---

## 15. Offen / später

- **Bestwerte und Meilensteine:** Krone des Schwarms erhöht die Kills pro Lauf deutlich. Ob Dungeon-Bestwerte (Kills) mit verfluchten Relikten getrennt geführt werden sollen, entscheidet Daniel nach ersten Tests.
- **Icons** für alle 18 Relikte (Platzhalter bis dahin).
- **Balancing** gegen die Balancing-Leiter: vor allem Herz des Vulkans, Seherauge und Krone des Schwarms.
- Weitere Relikte: nur neue `.tres`, solange sie vorhandene `RunModifiers`-Felder oder Verhaltens-Nodes nutzen.
