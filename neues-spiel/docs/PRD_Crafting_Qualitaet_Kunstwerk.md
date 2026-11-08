# PRD – Crafting-Qualität & Kunstwerk-Effekte (Juwelier) (Godot 4)

**Projekt:** TheEndboss – Godot 4.7.2 (GDScript)
**Stand:** 07.11.2026 · Version 1.0
**Grundlage:** `KONZEPT_Crafting_Qualitaet.md`, `01_STAND_IMPLEMENTIERT.md`. Es gelten die Regeln aus `CLAUDE.md` im Repository (vor allem 4, 5, 6, 8, 9, 10, 12).
**Voraussetzung:** `PRD_Juwelier_v2_Schmuck_Freischaltung.md` ist umgesetzt (Kupferring, Kupferkette, Kupfer-Siegelring existieren).
**Ersetzt:** die Qualitäts-Teile aus `PRD_Talente_Meisterschaft_Qualitaet.md` (Teil A). Talente sind **nicht** Teil dieses PRDs.

> **Arbeitsweise: in Etappen.** Das PRD ist in 9 Etappen geteilt. Nach **jeder** Etappe: `tools/check.ps1` grün, Commit(s), kurzer Bericht an Daniel (fertig / bewusst anders / offene Fragen) und **Stopp**. Die nächste Etappe beginnt erst, wenn Daniel den Prüfpunkt im Spiel abgehakt hat.

---

## 1. Ziel

1. Hergestellter **Schmuck** bekommt beim Herstellen eine von **5 Qualitätsstufen**, die alle Werte des Items erhöht.
2. **Meisterwerk** hat einen Mitleids-Zähler (garantiert nach 30 Herstellungen).
3. **Kunstwerk** (0,1 %) bekommt zusätzlich einen zufälligen **Kunstwerk-Effekt** mit Feuer-Thema, der im **Dungeon und im Boss-Kampf** wirkt, solange das Item im aktiven Raster liegt.
4. Eine **Infobox im Juwelier** erklärt Stufen, aktuelle Chancen, Mitleids-Zähler und alle Kunstwerk-Effekte.

## 2. Scope

**In Scope:** Qualität für Juwelier-Schmuck, Mitleids-Zähler Meisterwerk, 6 Kunstwerk-Effekte inkl. Laufzeit in Dungeon und Boss, Anzeige (Raster, Tooltip, Charakterwerte, Dungeon-Charakterfenster, Regeln-Fenster), Infobox Juwelier, Herstell-Moment, Spielstand + Migration, Dev-Werkzeuge.

**Out of Scope (später):** Qualität in der Schmiede (das System wird so gebaut, dass die Schmiede später nur einen Schalter braucht), Qualität für Rahmen (nie), Boss-Beute (bekommt nie Qualität, eigenes Verbesserungs-System später), Talente, weitere Kunstwerk-Effekte (Brandmal, Glutspur, Flammenherz, Feuerschweif, Hitzewelle).

## 3. Qualitätsstufen

Config `src/config/crafting/quality_config.gd` + `quality_config.tres`, Stufen als Sub-Resource `QualityTierDef`. Enum `ItemQuality.Tier { NORMAL, GOOD, FINE, MASTERWORK, ARTWORK }` (Regel 4).

| Stufe | Anzeige | Farbe | Bonus auf alle Werte | Chance Start | Chance max. |
|---|---|---|---|---|---|
| NORMAL | Normal | Grau `c8c8c8` | 0 % | Rest | Rest |
| GOOD | Gut | Grün `5fd35f` | +5 % | 25 % | 30 % |
| FINE | Erlesen | Blau `4fa3ff` | +10 % | 10 % | 15 % |
| MASTERWORK | Meisterwerk | Violett `9b6bff` | +20 % | 3 % | 5 % |
| ARTWORK | Kunstwerk | Gold `ffc23d` | +30 % + Effekt | 0,1 % | 0,1 % |

**Chance je Stufe:** `lerp(chance_start, chance_max, clamp((Berufslevel − Rezept-Level) / levels_to_max, 0, 1))`, `levels_to_max = 10` (Config). Beispiel: Kupferring (Rezept-Level 1) bei Juwelier-Level 6 → halber Weg → Meisterwerk 4 %.

**Wurf** (reine Funktion, `RandomNumberGenerator` als Parameter, Regel 5): einmal würfeln, von oben nach unten prüfen (Kunstwerk, Meisterwerk, Erlesen, Gut), sonst Normal. Die Summe der Chancen darf 100 % nicht übersteigen (`validate()`).

**Mitleids-Zähler:**
- Zählt Herstellungen **mit Qualitätswurf** ohne mindestens Meisterwerk, **pro Beruf**, im Spielstand.
- Ist `zähler + 1 ≥ pity_threshold_masterwork` (Standard **30**), ist das Ergebnis **mindestens Meisterwerk**. Der normale Wurf läuft trotzdem, ein gewürfeltes Kunstwerk bleibt Kunstwerk.
- Meisterwerk oder Kunstwerk setzt den Zähler auf 0, sonst +1.
- **Kein** Mitleids-Zähler für Kunstwerk.
- Config: `pity_enabled` (an), `pity_threshold_masterwork` (30).

**Wo gewürfelt wird:** Nur bei Rezepten, deren Beruf Qualität hat **und** deren Ergebnis Ausrüstung ohne Rahmen ist. Config pro Beruf: `quality_enabled_skills: Array[Skills.SkillType]` = nur `JEWELCRAFTING`. Rahmen bekommen nie Qualität.

## 4. Wirkung auf die Werte

- Faktor je Instanz: `1 + stat_bonus` der Stufe.
- Rechnung in `CharacterStats` / `ActiveItem` / `StatCalculator.scale_item_stats`: **Basiswert × Qualität × (1 + Upgrade-%) × Rahmenfaktor**. Beispiel Kupferring 1,5 % Krit, Meisterwerk, voller Rahmen: 1,5 × 1,2 × 1,2 = 2,16 %.
- `compute_item_stats` (Tooltip/Verbessern-Fenster) bekommt die Qualität als Parameter, damit Anzeige und Endwerte gleich rechnen.
- Regel 9: alle Fähigkeiten lesen weiterhin nur `get_final_stats()`.

## 5. Kunstwerk-Effekte

### 5.1 Grundregeln
- Ein Kunstwerk bekommt beim Herstellen **genau einen** Effekt, gleichverteilt aus dem Pool (`artwork_effect_pool.tres`, Gewicht je Effekt als Config-Wert, Standard 1).
- Der Effekt ist an der **Instanz** gespeichert (Effekt-ID).
- Er wirkt **nur im aktiven Raster**, in **Dungeon und Boss-Kampf**.
- **Gleicher Effekt stapelt nicht:** Zwei Kunstwerke mit Glutkern = einmal Glutkern.
- Alle Zahlen in je einer Config-Resource pro Effekt (Basisklasse `ArtworkEffectDef` mit `id`, `display_name`, `description` mit Platzhaltern, `icon`; je Effekt eine Unterklasse mit eigenen `@export`-Gruppen, Regel 8).
- Effekt-Schaden zählt als Schaden der Spielfigur: Krit nur, wo unten genannt; Lebensraub-Koeffizient je Effekt in der Config (Start 0,3).
- Zu Laufbeginn baut `GameState` ein `ArtworkEffectSet` (Domain, reine Daten: aktive Effekte, entdoppelt) aus dem aktiven Raster (`GameState.get_active_artwork_effects()`). Dungeon und Boss-Arena bekommen es beim Start, wie die Endwerte. Während eines Laufs ändert es sich nicht.

### 5.2 Die 6 Effekte (Startwerte)

| ID | Name | Wirkung | Startwerte (Config) |
|---|---|---|---|
| `twin_fire` | **Zwillingsfeuer** | Jeder **3.** Feuerball-Schuss feuert einen zweiten Feuerball auf dasselbe Ziel bzw. in dieselbe Richtung, leicht versetzt. Eigener Schadens- und Krit-Wurf. | `every_nth_shot = 3`, `angle_offset_deg = 8`, `delay_ms = 80` |
| `ember_core` | **Glutkern** | Jeder **10.** Feuerball ist ein Glutkern-Feuerball (sichtbar größer/heller) und **explodiert beim Einschlag** mit Flächenschaden. Im Dungeon trifft die Explosion alle Gegner im Radius (ohne den direkt getroffenen doppelt). Im Boss-Kampf gibt sie Zusatzschaden am Boss, wenn er im Radius ist. | `every_nth_shot = 10`, `radius = 90`, `damage_factor = 1.0` (relativ zum Treffer), kein eigener Krit |
| `spark_shield` | **Funkenschild** | Zu Beginn jedes Laufs/Kampfs hast du **5 Ladungen**. Jeder Treffer, der dir Schaden machen würde, verbraucht 1 Ladung statt Schaden. Danach bist du kurz unverwundbar, damit ein Schwarm nicht alle Ladungen in einem Frame verbraucht. Optional lädt eine Ladung nach Zeit nach. | `charges = 5`, `invulnerability_after_absorb_ms = 400`, `recharge_interval_s = 0` (0 = kein Nachladen) |
| `crit_ember` | **Krit-Glut** | Jeder kritische Treffer verkürzt die laufenden Abklingzeiten **aller** Fähigkeiten (Dungeon) bzw. von Feuerball und Blink (Boss). | `cooldown_reduction_ms = 150`, `internal_cooldown_ms = 100` (höchstens so oft) |
| `phoenix_feather` | **Phönixfeder** | Einmal pro Lauf/Kampf: Tödlicher Schaden lässt dich mit **30 % Leben** überleben, du bist kurz unverwundbar, eine Feuer-Explosion stößt umliegende Gegner weg bzw. trifft sie. Im Dungeon greift sie **vor** der Karte Phönixasche (beide zusammen = zwei Wiederbelebungen). | `revive_hp_fraction = 0.3`, `invulnerability_ms = 2000`, `explosion_radius = 150`, `explosion_damage_factor = 2.0` (× Angriffsschaden) |
| `melting_point` | **Schmelzpunkt** | Jeder Treffer auf dasselbe Ziel erhöht den Schaden **aller deiner Fähigkeiten an diesem Ziel** um 3 %, bis zu 10 Stapel (+30 %). Die Stapel verfallen, wenn das Ziel 3 s nicht getroffen wird. Stark gegen Bosse und Elites. | `bonus_per_stack = 0.03`, `max_stacks = 10`, `decay_after_s = 3.0` |

### 5.3 Technik je Effekt (Andockpunkte, Vorschlag)
- **Zwillingsfeuer / Glutkern:** Schuss-Zähler im Lauf. Dungeon: `FireballAutoCast` / `FireballVolley` bzw. `dungeon_fireball`. Glutkern nutzt die vorhandene Explosions-Logik (`ExplosionOnImpactEffect`-Rechnung). Boss: `FireballAttack.launch` / `fireball_weapon`. Die Entscheidung („ist dieser Schuss ein Zwilling/Glutkern?“) ist eine reine Domain-Funktion mit Tests, die Szene führt sie aus.
- **Funkenschild:** vor `PlayerVitals.take_damage` in beiden Welten eine Domain-Prüfung `SparkShield.absorb(...) -> bool`. Anzeige: Ladungen als kleine Zahl/Symbol am Lebensbalken.
- **Krit-Glut:** `DamageRoll.was_crit` bzw. `AbilityHit.was_crit` → Reduktion auf `AbilityCooldown` (Dungeon: alle Fähigkeiten, Boss: Feuerball + Blink).
- **Phönixfeder:** Dungeon: neben `PhoenixRevive` (gleiche Logik, eigene Quelle, Reihenfolge Feder → Asche). Boss: neu in der Boss-Arena vor der Tod-Entscheidung von `BossEncounter`.
- **Schmelzpunkt:** Stapel je Ziel-ID (Dungeon: Gegner-ID, Boss: Boss) in einem Lauf-Zustand, Multiplikator vor dem Schaden. Reine Domain-Klasse `MeltingPointStacks` mit `elapsed_ms` als Parameter.

## 6. Spielstand

- `SaveData` bekommt neben `item_upgrades`:
  - `item_qualities: Dictionary[String, int]` (Instanz-ID → `ItemQuality.Tier`, fehlend = NORMAL)
  - `item_artwork_effects: Dictionary[String, String]` (Instanz-ID → Effekt-ID, nur bei Kunstwerk)
  - `quality_pity: Dictionary[Skills.SkillType, int]` bzw. typisiertes Feld je Beruf
- `SCHEMA_VERSION` +1, Migration: alte Stände bekommen leere Einträge (alles Normal). Idempotent.
- Prüfung beim Laden (`save_content_check`): unbekannte Instanz, unbekannte Stufe, unbekannte Effekt-ID, Effekt ohne Kunstwerk, Qualität an Rahmen/Boss-Item → eigene Fehlercodes in `error_codes.gd` (`SAVE_INVALID_ITEM_QUALITIES`, `SAVE_ITEM_QUALITY_UNKNOWN_INSTANCE`, `SAVE_INVALID_ARTWORK_EFFECT` …).
- **Zerstören** (`ItemDestruction`) entfernt Qualität und Effekt der Instanz mit.

## 7. Oberfläche

### 7.1 Infobox im Juwelier (Pflicht)
„i“-Knopf am Juwelier-Fenster (gleiches Muster wie die Dungeon-Info, anpinnbar). Inhalt aus der Config, keine Texte im Code:
- **Qualitätsstufen:** Tabelle mit Name in Farbe, Bonus und den **aktuellen Chancen für das gewählte Rezept** (berechnet mit dem aktuellen Juwelier-Level). Darunter: „Chancen steigen, je weiter dein Level über dem Rezept-Level liegt (voll bei +10).“
- **Mitleids-Zähler:** „Garantiert Meisterwerk in X Herstellungen“.
- **Kunstwerk-Effekte:** alle 6 mit Icon, Name und Erklärung mit echten Zahlen aus der Config („Jeder 3. Feuerball wird doppelt geschossen.“). Dazu der Hinweis: „Ein Kunstwerk bekommt einen zufälligen Effekt. Gleiche Effekte wirken nur einmal. Wirkt nur im aktiven Inventar, in Dungeon und Boss-Kampf.“

### 7.2 Rezept-Detail
Kurzzeile unter dem Herstellen-Knopf (nur bei Rezepten mit Qualität): „Meisterwerk 4 % · Kunstwerk 0,1 % · garantiert Meisterwerk in 12“.

### 7.3 Herstell-Moment
- Gut: kurzer Text in Farbe („Gut!“).
- Erlesen/Meisterwerk: Item-Symbol blitzt in der Farbe auf, Text, Sound (falls vorhanden, sonst ohne).
- Kunstwerk: Pop-up in der Mitte mit großem Symbol, Goldrand mit Glanz, Name „Kupferring – Kunstwerk“, Werte und **Effekt mit Erklärung**. Schließen per Klick/Esc.

### 7.4 Raster, Tooltip, Werte
- Raster: Randfarbe der Qualität ab Gut, Kunstwerk zusätzlich leichter Glanz.
- Tooltip: „Kupferring (Meisterwerk)“, Werte inkl. Bonus, Zeile „Qualität: Meisterwerk (+20 %)“. Bei Kunstwerk: Effekt-Name + Erklärung.
- Charakter-Screen: Qualität fließt in den Ausrüstungsbonus.
- **Dungeon-Charakterfenster (Tab)** und **Regeln-Fenster** (Regel 12): neuer Abschnitt „Kunstwerk-Effekte“ mit den aktiven Effekten. Regeln-Fenster: eigene Seite mit allen Effekten (`InfoSection.Category`).
- **Boss-Kampf:** aktive Kunstwerk-Effekte als kleine Symbolleiste unten. Funkenschild-Ladungen und verbrauchte Phönixfeder sichtbar.

## 8. Dev-Werkzeuge (nur `OS.is_debug_build()`)
- Im Juwelier: „Nächste Qualität erzwingen“ (Auswahl inkl. Kunstwerk mit Effekt-Auswahl), „1.000× würfeln“ (Verteilung im Log, ohne Material und ohne Speichern), Mitleids-Zähler anzeigen/zurücksetzen.
- Debug-Item-Geber: „Kunstwerk-Kupferring mit Effekt X ins Lager“.

## 9. Etappen mit Prüfpunkten für Daniel

| # | Etappe | Inhalt | Prüfpunkt im Spiel |
|---|---|---|---|
| 1 | **Config** | `QualityConfig`, `QualityTierDef`, `ItemQuality`-Enum, `ArtworkEffectDef` + 6 Unterklassen, Pool-Resource, `validate()` + Config-Tests | In Godot alle `.tres` im Inspector öffnen, Werte mit Tooltips da. Spiel startet unverändert. |
| 2 | **Spielstand** | Felder in `SaveData`, Schema-Version, Migration, Ladeprüfung, Zerstören räumt mit auf | Alten Spielstand laden → alles wie vorher, keine Fehlermeldung. |
| 3 | **Würfeln** | Reine Wurf-Funktion (Chancen nach Level, Mitleid, Effekt-Ziehung), Einbau in `apply_jewelcrafting_craft`, Dev-Knöpfe aus Abschnitt 8 | Ringe herstellen; „1.000× würfeln“ zeigt eine plausible Verteilung; erzwungenes Kunstwerk liegt im Lager. |
| 4 | **Werte & Anzeige** | Faktor in `CharacterStats`/Tooltip, Randfarbe, Name, Tooltip-Zeilen | Meisterwerk-Ring ins aktive Raster → Krit-Chance im Charakter-Screen +20 % höher als beim normalen Ring. Mit Rahmen nachrechnen. |
| 5 | **Juwelier-UI** | Infobox, Rezept-Kurzzeile, Herstell-Moment inkl. Kunstwerk-Pop-up | Infobox öffnen, Chancen ändern sich mit dem Level; Kunstwerk erzwingen → Pop-up mit Effekt. |
| 6 | **Effekt-Grundlage** | `ArtworkEffectSet`, `GameState.get_active_artwork_effects()`, Übergabe an Dungeon und Boss, Anzeige im Dungeon-Tab-Fenster, Regeln-Fenster, Boss-Symbolleiste (noch ohne Wirkung) | Kunstwerk ins aktive Raster → Effekt steht im Dungeon (Tab) und im Boss-Kampf; im Lager nicht. |
| 7 | **Effekte Feuerball** | Zwillingsfeuer, Glutkern (Dungeon + Boss) | Jeder 3. Schuss doppelt, jeder 10. explodiert – in beiden Modi sichtbar. |
| 8 | **Effekte Verteidigung** | Funkenschild, Phönixfeder (Dungeon + Boss) | 5 Treffer ohne Schaden; einmal Tod überlebt mit 30 % Leben; im Dungeon mit Phönixasche zwei Wiederbelebungen. |
| 9 | **Effekte Krit/Schaden + Abschluss** | Krit-Glut, Schmelzpunkt; Patchnotes (neue Version), Abgleich Akzeptanzkriterien | Am Boss steigt der Schaden sichtbar mit den Stapeln; Krits verkürzen Abklingzeiten (Fähigkeitsleiste). Patchnotes erscheinen. |

Innerhalb jeder Etappe gilt Regel 7: Logik und Szenen in getrennten Commits, Tests zuerst.

## 10. Tests (Auswahl)
- Wurf: 100.000 Würfe mit festem Seed je Level-Abstand 0/5/10 → Verteilung innerhalb ±0,3 Prozentpunkte der Config. Kunstwerk bleibt bei 0,1 %.
- Mitleid: spätestens die 30. Herstellung ist mindestens Meisterwerk; Reset bei Meisterwerk/Kunstwerk; ein gewürfeltes Kunstwerk bleibt beim Mitleid-Treffer Kunstwerk; Rahmen zählen nicht.
- Werte: Faktor-Reihenfolge Qualität × Upgrade × Rahmen; Tooltip = Beitrag zu den Endwerten.
- Spielstand: Migration idempotent; jeder Ablehnungsfall ein Test; Zerstören entfernt Qualität und Effekt.
- Effekte: je Effekt die reine Entscheidungsfunktion (n-ter Schuss, Absorbieren und Unverwundbarkeit, Krit-Verkürzung mit internem Cooldown, Revive-Reihenfolge Feder → Asche, Stapel-Aufbau und -Verfall). Gleicher Effekt doppelt im Raster = einmal aktiv.
- Erwartete Werte aus der Config nachrechnen.

## 11. Akzeptanzkriterien
1. Schmuck aus dem Juwelier hat eine von 5 Qualitäten. Die Chancen entsprechen der Config und steigen mit dem Level-Abstand. Rahmen haben keine Qualität.
2. Nach spätestens 30 Herstellungen ohne Meisterwerk kommt garantiert mindestens Meisterwerk. Kunstwerk hat keinen Mitleids-Zähler.
3. Die Qualität erhöht alle Werte des Items sichtbar (Tooltip, Charakter-Screen, Dungeon-Tab-Fenster) und rechnet korrekt mit Upgrade und Rahmen.
4. Die Juwelier-Infobox zeigt Stufen, aktuelle Chancen, Mitleids-Zähler und alle 6 Kunstwerk-Effekte mit Erklärung und echten Zahlen.
5. Ein Kunstwerk zeigt beim Herstellen ein Pop-up mit seinem Effekt. Der Effekt wirkt im aktiven Raster in Dungeon **und** Boss-Kampf, im Lager nicht. Gleiche Effekte stapeln nicht.
6. Alle 6 Effekte funktionieren wie in 5.2 beschrieben und sind im Regeln-Fenster erklärt.
7. Alte Spielstände laden ohne Fehler, Zerstören räumt Qualität und Effekt mit ab.
8. Jeder Zahlenwert steht in einer `.tres` mit deutschem Tooltip. Die Schmiede lässt sich später durch einen Config-Eintrag (`quality_enabled_skills`) anschließen.
9. `tools/check.ps1` grün, Patchnotes aktualisiert, Version in CHANGELOG und `project.godot` gleich.

## 12. Später
- Qualität für die Schmiede (Schalter + ggf. eigene Effekt-Pools).
- Weitere Kunstwerk-Effekte: Brandmal (braucht Brand-Status), Glutspur, Flammenherz, Feuerschweif, Hitzewelle.
- Talente, die Qualitäts-Chancen erhöhen.
- Verbesserungs-System für Boss-Items (eigenes Konzept).
