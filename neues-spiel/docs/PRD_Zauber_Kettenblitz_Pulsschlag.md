# PRD – Zauber: Kettenblitz und Pulsschlag, neue Runen (Build-Vielfalt, Teil 2 von 6)

**Projekt:** TheEndboss – Godot 4.7.2 (GDScript)
**Bereich:** Fertigkeits-Runen, Kampf im Dungeon und in der Boss-Arena, Unterstützungs-Runen, Fähigkeitsleiste
**Stand:** 03.12.2026 · Version 1.0 · Entwurf von Claude Code nach dem Gespräch mit Daniel
**Setzt voraus:** PRD 1 (Elemente und Zustände) ist umgesetzt.
**Gilt zusammen mit:** `CLAUDE.md` im Spielordner (Regeln 1–14), `PRD_Staebe_Runen_Passivbaum.md`, `PRD_Elemente_Zustaende.md`. Bei Abweichungen gilt der Code.

> **Pfade:** Code liegt unter `res://src/...`. Namen und Pfade hier sind Vorschläge. Bestehende Strukturen erweitern, Abweichungen im Etappen-Bericht nennen. Alle Zahlen sind Startwerte; das Balancing kommt später.
> **Budget (Daniel, 03.12.2026):** Neues zählt vorerst nicht zur gemessenen Spielerstärke (Faktoren 1, Gewichte 0). Die vier Grenzen in `balancing_ladder.tres` werden nicht angefasst, der Budget-Test bleibt nach jeder Etappe grün.

---

## 0. Entscheidungen (Daniel, 03.12.2026)

| Thema | Entscheidung |
|---|---|
| Weitere Zauber | Es kommen neue Zauber als Fertigkeits-Runen. Die Ideenliste (Kettenblitz, Pulsschlag, Frostlanze, Glutstrahl, Glutgeister, Runenmine) ist angenommen. |
| Runen | Mehr Vielfalt: Runen für Flächen und Auren, Tausch-Runen, die den Schaden an einen anderen Wert binden. |
| Optik | „Das muss Highend sein.“ Jeder Zauber bekommt eigene Effekte, kein Umfärben. |

**Von mir festgelegt, nicht einzeln bestätigt:** Dieses PRD baut **Kettenblitz und Pulsschlag**. Frostlanze, Glutstrahl, Glutgeister und Runenmine stehen in PRD 5, weil sie neue Arten von Zaubern sind (Kanal, Begleiter, Falle) und der Unterbau dieses PRDs zuerst stehen muss.

---

## 1. Ziel

1. **Der Stab entscheidet, wie man spielt.** Heute zaubert jeder Stab den Feuerball. Mit zwei weiteren Fertigkeits-Runen gibt es drei Spielweisen: zielen und schießen (Feuerball), viele Gegner auf einmal treffen (Kettenblitz), mitten in der Horde stehen (Pulsschlag).
2. **Der Feuerball wird ein Zauber unter mehreren.** Die Stellen, die ihn fest nennen, bekommen eine gemeinsame Schnittstelle. Ein vierter Zauber ist danach Inhalt, kein Umbau.
3. **Jeder Zauber hat genug Runen.** Heute brauchen 5 von 9 Unterstützungs-Runen das Tag Projektil. Nach diesem PRD hat jeder der drei Zauber mindestens acht passende Runen.

---

## 2. Ist-Stand (gelesen am 03.12.2026)

| Bereich | Heute | Datei |
|---|---|---|
| Start-Fähigkeit | `StaffLoadout.get_start_ability_id()` liefert sie aus der Fertigkeits-Rune; `SkillRuneDef.validate()` lässt nur den Feuerball zu. | `staff_loadout.gd`, `skill_rune_def.gd` |
| Dungeon | Der Feuerball schießt **von selbst** auf den nächsten Gegner in Reichweite (`FireballAutoCast`, Schussrhythmus `CastPattern`). Geschosse: `DungeonFireballShots`, Szene `dungeon_fireball.gd`. | `domain/dungeon/`, `features/dungeon/abilities/` |
| Boss-Arena | Der Spieler **zielt mit der Maus** und schießt mit `fire`. `boss_arena.gd` (990 von 1000 Zeilen) hält `_weapon: FireballWeapon` und `_fireball_stats: FireballCombatStats` direkt. | `boss_arena.gd`, `fireball_weapon.gd` |
| Flächen im Lauf | `AreaPulseAbility`: Takt um die Figur, ein Schadenswurf je Puls, alle Gegner im Radius. Die Treffer tragen **kein Krit-Flag**. Feuerwelle und Flammenmantel nutzen sie. | `area_pulse_ability.gd` |
| Fest auf den Feuerball | `DungeonAbility.BASE_ABILITY`, `AbilityHit.SOURCE_FIREBALL`, `AbilityBarSlotDef.Ability { NONE, FIREBALL, BLINK }`, `AbilityUpgradeOption.Scope.FIREBALL`, `artwork_actives.gd` (filtert auf `SOURCE_FIREBALL`), `boss_run_booking.gd`, beide Simulationen, `PlayerPower`. | siehe Namen |
| Talente | `MasteryPoolConfig.trees`: nur der Baum des Feuerballs. Daniel am 24.11.2026: nur der Feuerball bekommt Talente. | `mastery/` |
| Tags | Nach PRD 1: Projektil 1, Fläche 2, Feuer 4, Aura 8, Bewegung 16, Frost 32, Blitz 64. | `ability_tag.gd` |
| Grenzen | `UpgradeLimits`: Abklingzeit nie unter 25 %, Schaden nie unter 10 %, höchstens 8 zusätzliche Projektile. | `upgrade_limits.gd` |

---

## 3. Scope

**In Scope:**
- Gemeinsame Schnittstelle für den Start-Zauber im Dungeon und in der Boss-Arena; Auslagern des Zauberns aus `boss_arena.gd`.
- Zwei Fertigkeits-Runen mit Verhalten im Dungeon und in der Arena: Kettenblitz, Pulsschlag.
- 15 neue Unterstützungs-Runen (Abschnitt 6).
- Tabelle, was vom Bestand mit welchem Zauber wirkt, und die Anzeige dazu.
- Quellen der neuen Runen, Optik, Töne, Regeln-Fenster, Enzyklopädie.

**Out of Scope:**
- Frostlanze, Glutstrahl, Glutgeister, Runenmine, zweiter Zauberplatz und Auslöser (PRD 5).
- Talentbäume für die neuen Zauber: eigenes PRD 6 (`PRD_Talentbaeume_Zauber.md`, Daniels Entscheidung vom 03.12.2026).
- Die Stärke-Messung auf andere Zauber umstellen: `PlayerPower` und beide Simulationen messen weiter den Feuerball; alle Referenzfiguren tragen ihn.

---

## 4. Unterbau

### 4.1 Ein Zauber im Dungeon

- `DungeonAbility.Id` bekommt `CHAIN_LIGHTNING` und `PULSE`. `SkillRuneDef.validate()` lässt jede Fähigkeit zu, die als Start-Zauber taugt (neues Feld `AbilityDef.can_be_start_spell`).
- Neue abstrakte Domain-Klasse `StartSpell` (`src/domain/dungeon/start_spell.gd`) mit `advance(delta_ms, origin, enemies, stats, rng) -> Array[AbilityHit]` und dem, was die Ansicht zum Zeichnen braucht. Je Zauber eine Unterklasse; der Feuerball bekommt eine, die das heutige `FireballAutoCast` und `DungeonFireballShots` umschließt, ohne ihr Verhalten zu ändern.
- `dungeon_world.gd` (997 Zeilen) ruft nur noch `StartSpell` auf und wird dadurch **kürzer**, nicht länger. Der Schussrhythmus `CastPattern` (Stab „Salve“) gilt für jeden Start-Zauber.
- `AbilityHit.source_ability_id`: je Zauber eine Kennung (`&"chain_lightning"`, `&"pulse"`).
- `AbilityUpgradeOption.Scope` bekommt `START_SPELL`. Karten, die heute `FIREBALL` haben und nichts Feuerball-Eigenes tun (Grundschaden erhöhen), wechseln dorthin. Karten mit `FIREBALL` werden nur angeboten, wenn der Feuerball der Start-Zauber ist.

### 4.2 Ein Zauber in der Boss-Arena

- **Eigene Etappe, zuerst:** Das Zaubern zieht aus `boss_arena.gd` in einen Knoten `PlayerSpellcaster` (`features/boss_arena/`) mit einer Domain-Klasse `ArenaSpell` dahinter (abstrakt; Unterklasse je Zauber). Er kapselt `_weapon`, `_fireball_stats`, Abklingzeit und Krit-Erzwingen. Tests vorher und nachher grün, kein geändertes Verhalten, `boss_arena.gd` danach deutlich unter 990 Zeilen.
- `FireballCombatStats` wird zu `SpellCombatStats` (Schaden, Krit, Abklingzeit aus den Endwerten, Regel 9) und gilt für alle Zauber.
- `AbilityBarSlotDef.Ability` bekommt die neuen Zauber; der Platz `fire` zeigt Bild und Abklingzeit des Start-Zaubers.
- `boss_run_booking.gd`: Kills zählen für den Talentbaum des Zaubers, der sie gemacht hat; ohne Baum werden sie trotzdem je Zauber gezählt (PRD 6 braucht sie).

### 4.3 Was als Wurf und was als Treffer zählt

Viele Regeln zählen Würfe oder Treffer (Schussrhythmus, Blinkfeuer, später Aderlass, Zauberecho, Überladung, Donnerschlag). Damit sie für jeden Zauber dasselbe meinen:

- **Wurf:** ein Auslösen des Start-Zaubers, also ein Ablauf seiner Abklingzeit.
- **Treffer:** ein Schadensereignis an einem Gegner mit eigenem Schadensfaktor. Takte mit `is_burn` (Brand, liegender Boden) sind keine Treffer.

| Zauber | Ein Wurf ist | Ein Treffer ist |
|---|---|---|
| Feuerball | ein Schuss mit allen seinen Geschossen | jedes Geschoss an jedem Gegner |
| Kettenblitz | eine Kette | der erste Einschlag und jeder Sprung |
| Pulsschlag | ein Puls | jeder Gegner im Puls |

Was „je Treffer“ einen festen Betrag gibt (Blutmagie), rechnet ihn mal dem Schadensfaktor des Treffers. So gewinnen Zauber mit vielen kleinen Treffern nichts doppelt. PRD 5 ergänzt die Tabelle um seine vier Zauber.

### 4.4 Was vom Bestand mit welchem Zauber wirkt

Etappe 0 prüft jede Zeile am Code und ergänzt die Liste der 16 Kunstwerk-Effekte einzeln. Regel: Was nicht wirkt, wird im Tooltip und im Runen-Fenster ausgegraut mit „wirkt nicht mit <Zauber>“ gezeigt, nie stillschweigend.

| Bestand | Feuerball | Kettenblitz | Pulsschlag |
|---|---|---|---|
| Runen mit Tag Projektil (Mehrfachprojektile, Durchbohren, Feuerring, Glutbersten, Schnelle Geschosse) | ja | nein | nein |
| Schwere Glut, Schnellfeuer, Wechsel-Runen | ja | ja | ja |
| Stab Salve (Schussrhythmus) | ja | ja | ja |
| Stab Brennglas (zusätzliche Geschosse bündeln) | ja | nein | nein |
| Stäbe Lehrmeister, Resonanz, Blutpakt, Runengeflecht, Seelenernte | ja | ja | ja |
| Schlüsselknoten Blinkfeuer | ja | ja: die 2 Würfe nach einem Blink | ja: die 2 Pulse nach einem Blink |
| Schlüsselknoten Scharfschütze, Windglut | ja | nein (kein Geschoss) | nein |
| Schlüsselknoten Aschenmeer, Flächen-Cluster | nein | nein | ja |
| Feuerball-Talente | ja | nein (eigener Baum in PRD 6) | nein (eigener Baum in PRD 6) |
| Karten mit `Scope.FIREBALL` (Meisterkarten) | ja | werden nicht angeboten | werden nicht angeboten |
| Karten Feuerwelle, Flammenmantel, Meteorschauer und ihre Verschmelzungen | ja | ja | ja |
| Kunstwerk-Effekte, die auf `SOURCE_FIREBALL` filtern | ja | je Effekt entscheiden: „bei Treffer“ gilt für jeden Start-Zauber, „Geschoss“ nur für Geschosse | wie Kettenblitz |
| Relikte Zwillingsdocht, Spiegelscherbe | ja | nein | nein |

---

## 5. Die zwei Zauber

Beide lesen Schaden, Krit, Lebensraub und Abklingzeit aus den Endwerten (Regel 9). Jeder hat eine Config (`src/config/dungeon/`), eine `AbilityDef`, eine Akzentfarbe (Regel 14) und eine `ElementLook`.

### 5.1 Kettenblitz

**Tags:** Blitz, Kette (neues Tag `CHAIN = 128`). **Akzent:** Sturmgelb mit violettem Kern, deutlich anders als das Blitz-Element allein.

| | Dungeon (schießt von selbst) | Boss-Arena (Maus) |
|---|---|---|
| Ziel | der nächste Gegner in Reichweite (`base_range_px` 520) | der erste Gegner auf der Linie von der Figur zum Mauszeiger, Breite `aim_width_px` (24), bis zur Reichweite |
| Treffer | sofort, kein Flug | sofort; ohne Gegner auf der Linie geht der Wurf ins Leere (Abklingzeit läuft trotzdem) |
| Sprünge | `jump_count` (3) weitere Gegner, jeweils der nächste noch nicht getroffene im Umkreis `jump_radius_px` (200) | zuerst auf Adds und Ziele im Umkreis; für jeden Sprung ohne neues Ziel schlägt der Blitz noch einmal im selben Ziel ein |
| Schaden | erster Treffer `base_damage_factor` (0,8), jeder Sprung `jump_damage_percent` (75 %) des vorigen | erneuter Einschlag im selben Ziel `repeat_damage_percent` (30 %) des ersten Treffers |
| Abklingzeit | `base_cooldown_ms` 900 | dieselbe |

- Jeder Treffer würfelt seinen Krit selbst und trägt das Krit-Flag (wichtig für Schock aus PRD 1).
- Der Warlock heilt sich durch Feuerbälle, die die Arena verlassen. Ein Kettenblitz verlässt die Arena nie und heilt ihn nie; das steht im Regeln-Fenster.
- Schock und Kettenblitz verstärken sich: Der erste Treffer schockt, die Sprünge und der nächste Wurf treffen geschockte Gegner.

### 5.2 Pulsschlag

**Tags:** Feuer, Fläche. **Akzent:** tiefes Glutrot mit weißem Kern.

| | Dungeon (pulst von selbst) | Boss-Arena |
|---|---|---|
| Auslösen | alle `base_cooldown_ms` (1100), sobald ein Gegner im Radius ist | solange `fire` gehalten wird, alle `base_cooldown_ms` |
| Fläche | Kreis um die Figur, `base_radius_px` 150 | derselbe Kreis; der Boss muss hineinragen |
| Schaden | `base_damage_factor` (1,3) in der Mitte, zum Rand hin linear bis `edge_damage_percent` (50 %) | derselbe |

- Nutzt `AreaPulseAbility` als Takt. **Neu:** Der Puls würfelt den Krit einmal, und alle seine Treffer tragen das Krit-Flag. Feuerwelle und Flammenmantel bleiben, wie sie sind.
- Der Radius wächst mit Wirkungsbereich, „Weite Flammen“ und den Flächen-Knoten des Baums.
- Wer Pulsschlag spielt, steht im Nahkampf. Das ist der Preis; ausgeglichen wird er über Leben, Lebensraub, die Rune Blutmagie und später die Barriere (PRD 3).

### 5.3 Woher die Fertigkeits-Runen kommen

| Rune | Quelle |
|---|---|
| Kettenblitz | erster Sieg über den Warlock (sicher); danach beim Händler |
| Pulsschlag | erster Sieg über den Deathknight (sicher); danach beim Händler |

- Spielstände, die den Boss schon besiegt haben, bekommen die Rune beim ersten Laden nach dem Update ins Lager (bei vollem Lager: Regel wie bei Relikten). Abgelesen wird das an den vorhandenen `boss_records`; wie genau, prüft Etappe 0.
- `RUNE_LAST_SKILL` gilt weiter: Die letzte Fertigkeits-Rune im Besitz lässt sich nicht zerstören.

---

## 6. Neue Unterstützungs-Runen

Je drei Stufen, verschmelzbar, im Beute-Pool. Keine ist ein reiner Wert-Aufschlag. `power_dps_factor_by_level` bleibt 1,0. Stufe 1 / 2 / 3 in Klammern.

**Für Kette**

| ID | Name | Wirkung | Preis |
|---|---|---|---|
| `branching` | Verzweigung | +1 / +2 / +3 Sprünge | jeder Treffer −10 / −15 / −20 % Schaden |
| `fork_strike` | Gabelblitz | Der erste Einschlag trifft zusätzlich 1 / 1 / 2 Gegner neben dem Ziel; jeder springt für sich weiter | +15 / +20 / +25 % Abklingzeit |
| `surge` | Überspannung | Sprünge werden nicht schwächer, sondern um 5 / 10 / 15 % stärker | der erste Treffer −30 % Schaden |

**Für Geschosse**

| ID | Name | Wirkung | Preis |
|---|---|---|---|
| `ricochet` | Abpraller | Geschosse prallen 1 / 2 / 3-mal von Wänden und Arena-Rand ab | −10 % Schaden je Abprall |
| `seeking` | Zielsuche | Geschosse lenken mit 60 / 90 / 120 Grad je Sekunde zum nächsten Gegner | −25 / −20 / −15 % Geschosstempo |

Mit Abpraller verlässt kein Geschoss die Arena, solange es noch abprallen darf. Auf der unendlichen Karte des Friedhofs gibt es keine Wände; dort prallen Geschosse am Rand des Bildes ab.

**Für Flächen und Auren**

| ID | Name | Wirkung | Preis |
|---|---|---|---|
| `lens` | Sammellinse | +25 / +35 / +45 % Schaden | −25 / −25 / −25 % Radius |
| `expansion` | Ausdehnung | +30 / +45 / +60 % Radius | −15 / −20 / −25 % Schaden |
| `lingering` | Verweilen | Die Fläche bleibt 2 / 3 / 4 s als brennender Boden liegen (20 % des Treffers je Sekunde) | – |
| `pulsing` | Pulsieren | −25 / −35 / −45 % Abklingzeit | −20 % Radius |
| `vortex` | Strudel | Die Fläche zieht Gegner 30 / 45 / 60 px zur Mitte | +10 % Abklingzeit |

„Verweilen“ ist ein Zustand der Welt wie die Feuerpfützen (`EmberPuddleField`) und nutzt dieselbe Klasse; seine Takte tragen `is_burn = true`.

**Tausch-Runen (passen zu allen)**

| ID | Name | Wirkung | Preis |
|---|---|---|---|
| `blood_magic` | Blutmagie | Jeder Treffer macht zusätzlich 2 / 3 / 4 % deines maximalen Lebens als Schaden, mal dem Schadensfaktor des Treffers (4.3) | der Anteil aus Angriffsschaden −40 % |
| `storm_step` | Sturmschritt | +1 / +1,5 / +2 % Schaden je 10 Punkte Bewegungstempo über dem Grundwert | in Stillstand −20 % Schaden |
| `cold_precision` | Kalte Präzision | +20 / +30 / +40 % Schaden | der Zauber kann nicht kritisch treffen |
| `all_on_crit` | Alles auf Krit | Krits machen +40 / +60 / +80 % Krit-Schaden | Treffer ohne Krit −30 % Schaden |

| `life_spring` | Lebensquell (nur Fläche und Aura) | Jeder Treffer macht zusätzlich 100 / 150 / 200 % deiner Lebensregeneration je Sekunde als Schaden, mal dem Schadensfaktor des Treffers | deine Regeneration heilt nur halb |

- Kalte Präzision und Alles auf Krit schließen sich aus: Stecken beide, wirkt die vordere.
- Neue Effektklassen (`src/config/runes/` oder `dungeon/`): `ExtraJumpsEffect`, `ForkStrikeEffect`, `JumpGrowthEffect`, `RicochetEffect`, `SeekingEffect`, `LingeringAreaEffect`, `PullEffect`, `LifeScalingDamageEffect`, `SpeedScalingDamageEffect`, `RegenScalingDamageEffect`, `NoCritEffect`, `CritOnlyEffect`. Linse, Ausdehnung und Pulsieren kommen mit `DamageBonusEffect`, `AreaBonusEffect` und `CooldownReductionEffect` aus; `AreaBonusEffect` braucht dafür Abzüge wie `DamageBonusEffect` seit dem Stäbe-PRD.
- Jede neue Wirkung muss im Dungeon **und** in der Arena greifen. Je Rune ein Test für beide.
- Prüfung gegen 10 bis 20 gleichzeitige Geschosse: Zielsuche und Abpraller ändern nur Bahnen; keine neue Rune löst je Treffer etwas Neues aus.
- **Händler:** Verzweigung, Ausdehnung und Blutmagie Stufe 1, je 120 Gold, damit jeder Zauber sofort eine eigene Rune hat.

**Passende Runen je Zauber nach diesem PRD:** Feuerball 15 (5 Projektil, 2 Geschoss-Form, 2 allgemeine, 2 Wechsel-Runen, 4 Tausch), Kettenblitz 11, Pulsschlag 14.

---

## 7. Optik und Töne („Highend“)

Vor diesen Etappen den Skill `ui-ux-pro-max` verwenden. Alle Werte in Look-Resources (Regel 8).

- **Kettenblitz:** gezackter Blitz als `Line2D` mit Shader (Flackern, Kern und Halo getrennt), neu gewürfelte Zacken je Bild für 80 ms; Sprünge zeitlich versetzt (30 ms), damit das Auge der Kette folgt; Einschlagsfunken, kurzes `PointLight2D`, Nachleuchten am Boden. Beim erneuten Einschlag im selben Ziel ein Blitz von oben.
- **Pulsschlag:** Druckwelle als Ring mit Verzerrungs-Shader (Bild dahinter wird gebrochen), Glutpartikel nach außen, heller Kern an der Figur, Brandspur am Boden, die verblasst. Stärke der Welle folgt dem Schaden (Mitte kräftig, Rand schwach).
- **Abpraller, Zielsuche, Strudel, Verweilen:** je ein sichtbares Merkmal (Funke am Abprallpunkt, gebogener Schweif, eingezogene Partikel, glühender Boden).
- **Fähigkeitsleiste und Runen-Fenster:** eigenes Bild je Zauber und Rune (gezeichnet wie die vorhandenen Runen-Bilder).
- **Töne:** je Zauber Wurf, Treffer und Krit als Einträge in `audio_config.tres`; fehlende Dateien stehen im Bericht.
- **Leistung:** Maßstab ist die größte Horde des Friedhofs. Kettenblitz mit Verzweigung 3 und Gabelblitz 3 sowie Pulsschlag mit Pulsieren 3 dürfen die Bildzeit um höchstens 10 % verschlechtern. Blitze und Wellen kommen aus einem Pool.
- Der Schalter „Blitzen verringern“ aus PRD 1 dämpft Blitz und Aufleuchten.
- Daniel schaut sich beide Zauber an, bevor die Runen-Etappen beginnen.

---

## 8. Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge

- **Regeln-Fenster (Regel 12):** Die Seite der Runen bekommt einen Abschnitt je Fertigkeits-Rune (Verhalten im Dungeon und im Boss-Kampf, Tags, passende Runen) und alle neuen Unterstützungs-Runen. Die Tabelle aus 4.4 steht dort als „Was wirkt mit welchem Zauber“.
- **Begriffe** als `StatTermDef`: Kette, Sprung, Start-Zauber, Tausch-Rune.
- **Enzyklopädie:** Kapitel der Runen; nicht gefundene als „???“. 
- **Dev-Werkzeuge:** Item-Geber für alle neuen Runen; Schalter „Start-Zauber wechseln“ im Lauf.
- **Fehlercodes:** Runen, die sich ausschließen oder nicht passen, wirken nicht und zeigen das an; dafür gibt es keinen Fehlercode. Neue Codes nur, wenn Etappe 0 welche findet.
- **CHANGELOG** je spielersichtbarer Änderung.

---

## 9. Etappen

Jede Etappe: Tests zuerst (rot sehen), dann umsetzen, `powershell -File tools/check.ps1` grün, ein Commit je Zweck (Logik und Szenen getrennt), Bericht (fertig / bewusst anders / offene Fragen), Stopp bis „weiter“.

| Nr. | Inhalt | Prüfschritt |
|---|---|---|
| 0 | Lesen, Tabelle 4.4 am Code prüfen und um die 16 Kunstwerk-Effekte ergänzen, klären, wie `boss_records` Erstsiege zeigt | Tabelle und offene Punkte im Bericht |
| 1 | Arena: Zaubern nach `PlayerSpellcaster`/`ArenaSpell` auslagern, `SpellCombatStats`. Reiner Umbau. | Alle Arena-Tests unverändert grün; `boss_arena.gd` kürzer |
| 2 | Dungeon: `StartSpell`, Feuerball als erste Unterklasse, `Scope.START_SPELL`. Reiner Umbau. | Alle Dungeon- und Simulations-Tests unverändert grün; `dungeon_world.gd` kürzer |
| 3 | Kettenblitz: Config, Domain für Dungeon und Arena, Fertigkeits-Rune, Tag Kette | Tests: Sprungziele und Schaden je Sprung aus der Config; Arena ohne Sprungziel schlägt erneut ein; Linie verfehlt neben dem Ziel; Krit-Flag je Treffer |
| 4 | Pulsschlag: Config, Domain für Dungeon und Arena, Fertigkeits-Rune, Krit-Flag am Puls | Tests: Schaden in der Mitte und am Rand; Radius mit Wirkungsbereich; pulst im Dungeon nur mit Gegner im Radius |
| 5 | Anzeige „wirkt nicht mit …“, Fähigkeitsleiste, Quellen der Fertigkeits-Runen samt Nachreichen für alte Spielstände | Tests für Nachreichen und volles Lager; Bilder des Runen-Fensters |
| 6 | Optik und Töne beider Zauber (Abschnitt 7) | Bilder und Aufnahmen; Bildzeit-Messung; **Daniels Blick** |
| 7 | Runen für Kette und Geschosse (5 Stück) | Je Rune und Stufe Tests für Dungeon und Arena, aus der Config nachgerechnet |
| 8 | Runen für Flächen und Auren (5 Stück) | wie 7; Verweilen nutzt `EmberPuddleField` |
| 9 | Tausch-Runen (5 Stück), Händler, Beute-Pool | wie 7; Tests: Blutmagie rechnet mit dem Leben der Endwerte; die zwei Krit-Runen schließen sich aus |
| 10 | Optik der Runen, Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge, CHANGELOG | Builder-Tests; Bilder |

---

## 10. Akzeptanzkriterien

1. Mit der Kettenblitz-Rune im Stab startet ein Lauf ohne Feuerball; Blitze springen sichtbar von Gegner zu Gegner. In der Arena trifft er, worauf man zielt, und schlägt ohne Sprungziel mehrfach im Boss ein.
2. Mit der Pulsschlag-Rune pulst ein Ring um die Figur; Gegner in der Mitte nehmen sichtbar mehr Schaden als am Rand.
3. Jeder der drei Zauber hat mindestens acht passende Unterstützungs-Runen; was nicht passt, ist ausgegraut und sagt warum.
4. Jede neue Rune wirkt im Dungeon und in der Boss-Arena.
5. Ein Lauf und ein Boss-Kampf mit dem Feuerball verhalten sich wie vor diesem PRD (alle alten Tests grün).
6. `dungeon_world.gd` und `boss_arena.gd` sind kürzer als vorher.
7. Die gemessene Stärke aller Referenzfiguren ist unverändert.
8. Beide Zauber und alle Runen stehen im Regeln-Fenster und in der Enzyklopädie und haben eine eigene Akzentfarbe.

---

## 11. Annahmen (von Claude Code getroffen, bitte widersprechen, wenn etwas nicht passt)

| Nr. | Annahme | Warum |
|---|---|---|
| A1 | Im Dungeon zaubern auch die neuen Zauber von selbst; in der Arena zielt man mit der Maus bzw. hält `fire`. | So ist es beim Feuerball; alles andere wäre ein neues Bedienkonzept. |
| A2 | Der Kettenblitz kann in der Arena verfehlen (Linie zur Maus). | „Verfehlt nie“ aus der Ideenliste gilt nur für das automatische Zielen im Dungeon. Ein Blitz, der in der Arena von selbst trifft, nähme dem Kampf das Zielen. |
| A3 | Pulsschlag ist Feuer. | Mit den Wechsel-Runen wird er Frost oder Blitz; ein viertes Element braucht es nicht. |
| A4 | Die Fertigkeits-Runen gibt es sicher beim ersten Boss-Sieg. | Ein neuer Zauber darf nicht am Würfelglück hängen. |
| A5 | Stärke-Messung und Simulation bleiben beim Feuerball. | Budget ist vertagt; die Umstellung gehört zum Feintuning. |
| A6 | Die Runen Sog und Zeitzünder aus der Ideenliste kommen nicht in dieses PRD. | 15 Runen sind genug für einen Schritt; beide stehen in PRD 5 auf der Liste. |
| A7 | Kunstwerk-Effekte „bei Treffer“ gelten für jeden Start-Zauber. | Sonst wären Kunstwerke mit den neuen Zaubern wertlos. |

---

## 12. Offene Fragen an Daniel

> **Daniel, 03.12.2026:** „Rest passt erstmal.“ Alle Vorgaben in der rechten Spalte gelten als entschieden, soweit unten nichts anderes steht.

| Nr. | Frage | Was gilt, bis du antwortest |
|---|---|---|
| F1 | Am 24.11.2026 hast du entschieden: nur der Feuerball bekommt Talente. Sollen Kettenblitz und Pulsschlag eigene Talentbäume bekommen (eigenes PRD), oder bleiben sie ohne? Ohne Talente sind sie auf Dauer schwächer als der Feuerball. | **Entschieden: Sie bekommen eigene Talentbäume** (PRD 6). Die Kills zählen ab PRD 2 je Zauber mit, damit der Fortschritt nicht verloren geht. |
| F2 | Kettenblitz in der Arena mit Zielen (A2), oder soll er dort von selbst das nächste Ziel treffen? | Mit Zielen. |
| F3 | Passt die Verteilung der Fertigkeits-Runen (Warlock → Kettenblitz, Deathknight → Pulsschlag)? | Ja. |
