# PRD: Dritter Boss „Der Seelenhirte“ – Adds, Fokus-Ziele, Seelenernte

**Stand:** 12.11.2026 (zusammengeführte Fassung) · Engine: Godot 4.7.2, GDScript · Gilt zusammen mit `00_PROJEKT_KONTEXT_TECHNIK.md`, `01_STAND_IMPLEMENTIERT.md` und der `CLAUDE.md` im Spielordner (Coding Rules 1–12). Bei Abweichungen gilt der Code.

Diese Fassung enthält alles in einem Dokument: Mechaniken, Skalierung mit Ausrüstung, Sprites und die Optik der Fähigkeiten. Die früheren Nachträge `PRD_Boss3_Seelenhirte_Sprites.md` und `PRD_Boss3_Seelenhirte_Skalierung.md` sind hier aufgegangen.

**Gelesen für dieses PRD (Spielversion 0.1.7):** `src/features/boss_arena/`, `src/domain/combat/`, `src/config/` (Arena, Blink, Feuerball, Charakter, Warlock, Deathknight, Items, Upgrades) und das Sprite-Pack „Tiny RPG Character Asset Pack 02“.

> **Pfade:** Der Code liegt unter `res://src/...` (`domain`, `config`, `features`, `ui`), nicht unter `res://features/...` wie im Warlock-PRD angenommen.

---

## 0. Entscheidungen (12.11.2026)

| Thema | Entscheidung |
|---|---|
| Eigener Boss | Der Seelenhirte ist ein **zusätzlicher, dritter Boss**. Warlock und Deathknight werden weder ersetzt noch verändert |
| Kampfdauer ohne Ausrüstung | ca. 5 Minuten bei sauberem Spiel → Boss **300 Leben** |
| Heilung bei Fehlschuss | **keine**. Der Boss heilt nur über die Opferseele |
| Mit Ausrüstung | Der Boss muss auch mit Ausrüstung schwer bleiben → Skalierung (Abschnitt 4) |
| Aussehen | Boss = **Demoness_A**, Schildträger = **Black Knight_B**, Opferseele = Ghostfire (Abschnitt 8) |
| Fähigkeits-Effekte | werden wie beim Warlock **in Godot erzeugt**, keine neuen Effekt-Assets (Abschnitt 9) |
| Beute | Neue Items, **noch offen** (eigenes PRD). Bis dahin keine Beute (Abschnitt 14) |

## 1. Ziel und Leitlinien

Ein dritter Boss, der sich deutlich anders spielt als der Warlock: weniger reines Ausweichen, mehr **Ziel-Priorität**. Der Spieler muss ständig entscheiden, worauf er schießt.

> **Geändert 19.11.2026 (Daniel):** Leitlinie 1 gilt nur noch fürs Ausweichen. Die Zeitfenster müssen ohne Ausrüstung nicht mehr zu schaffen sein: Der Seelenhirte ist der letzte Boss der Leiter und soll erst mit Endgear, Talenten und Passivbaum schaffbar sein. Die Prüfung der Zeitfenster entfällt (Abschnitt 12).

1. **Ohne Ausrüstung schaffbar.** Der nackte Charakter hat 100 Leben, keine Regeneration, keinen Lebensraub, 1 Schaden alle 0,5 s (mit Krit rund 2,1 Schaden/s), Lauftempo 400, Blink 250 weit mit 5 s Abklingzeit. Jede Schadensquelle ist vollständig ausweichbar, jedes Zeitfenster ist mit diesem Schaden zu schaffen.
2. **Extrem schwierig.** Die Zeitfenster verlangen ca. 50–60 % der theoretisch möglichen Schusszeit auf das richtige Ziel, während der Spieler ausweicht.
3. **Schaffbarkeit wird geprüft, nicht gehofft.** Die Config rechnet in `validate()` nach (Abschnitt 12).
4. **Ausrüstung hilft, löst den Kampf aber nicht.** Ziele und Schaden wachsen anteilig mit, Heilung ist gebremst (Abschnitt 4).

## 2. Der Kampf im Überblick

**Name:** Der Seelenhirte · **`boss_id`:** `soul_shepherd` · **Leben:** 300 (fest) · **Arena:** Standard (1800 × 1013)

| Phase | Leben | Was passiert |
|---|---|---|
| 1 „Die Herde“ | 100 % – 70 % | Knochenspeere, Grabfelder, **Opferseele** |
| Seelenernte I | bei 70 % | Boss immun in der Mitte, **3 Seelenanker**, tödlicher Zauber in 24 s |
| 2 „Die Fessel“ | 70 % – 40 % | wie Phase 1, dazu **Knochengefängnis** und **Schildträger** |
| Seelenernte II | bei 40 % | **4 Seelenanker**, Zauber in 30 s, dazu eine Seelenflut zur Halbzeit |
| 3 „Der Hunger“ | 40 % – 0 % | alles, schneller; Opferseelen im Doppel, dazu **Seelenflut** |
| Berserker | nach 8 min Kampfzeit | nicht unterbrechbarer tödlicher Zauber (Zeitlimit) |

**Regel für Feuerbälle:** Ein Feuerball trifft das **erste** Ziel auf seinem Weg (Boss, Add, Anker oder Käfig). Adds können den Boss abschirmen, und der Boss kann eine Opferseele verdecken.

## 3. Mechaniken im Detail

Alle Zahlen sind **Grundwerte** (gelten ohne Ausrüstung) und stehen in den `.tres` (Abschnitt 11). Leben der Ziele und Schaden der Mechaniken wachsen mit der Ausrüstung nach Abschnitt 4.

### 3.1 Knochenspeer (Standardangriff)
- Fächer aus Geschossen in Richtung Spieler, Richtung beim Abschuss fixiert.
- Phase 1: 3 Speere, 18° Abstand, alle 2,4 s. Phase 2: alle 2,2 s. Phase 3: 5 Speere, 16° Abstand, alle 2,0 s.
- 12 Schaden, Tempo 380, Hitbox-Radius 14.
- **Baustein:** die vorhandene Arkankugel (`ArcaneOrbAbility`, `count`/`spread_deg` gibt es schon), eigene `.tres`.
- Pausiert während des Seelenernte-Teleports und im Zustand „Erschöpft“.

### 3.2 Grabfeld (Bodenzone)
- Erscheint unter der aktuellen Position des Spielers: 1,2 s Warnkreis (kein Schaden), danach 4 s aktiv. Radius 110, 15 Schaden, höchstens ein Treffer je Zone.
- Phase 1 alle 7 s, Phase 2 alle 6 s, Phase 3 alle 5 s, während der Seelenernte alle 4 s. Höchstens 5 Zonen gleichzeitig.
- Zweck: Der Spieler kann nicht stehen bleiben, und der Platz wird enger.
- **Kein Grabfeld, solange der Spieler im Knochengefängnis sitzt** (sonst unvermeidbarer Schaden).
- **Baustein:** `HazardZone` (Domain, vorhanden).

### 3.3 Opferseele (Add, muss schnell sterben)
- **Ablauf:** 1,5 s lang öffnet sich ein Portal am Arenarand (Vorwarnung), dann erscheint die Seele und schwebt mit Tempo 80 geradewegs zum Boss.
- **Spawn-Punkt:** zufällig am Rand, mindestens 800 Einheiten vom Boss entfernt.
- **Solange eine Opferseele lebt, bleibt der Boss stehen** („er ruft sie“). Er greift weiter an. Das garantiert die Laufzeit der Seele: (800 − 60) / 80 ≈ 9 s.
- **Leben 8** (= 4 s Dauerfeuer ohne Ausrüstung), Hitbox-Radius 26, kein Kontaktschaden.
- **Erreicht sie den Boss** (Abstand ≤ 60): Der Boss heilt **8 % seines maximalen Lebens** (24 Leben) und bekommt dauerhaft einen Stapel **Seelenhunger**.
- **Seelenhunger:** je Stapel Abklingzeiten × 0,92 und Speer-Tempo + 8 %, höchstens 5 Stapel.
- **Takt:** Phase 1 alle 30 s (erste nach 12 s), Phase 2 alle 26 s, Phase 3 alle 24 s **als Paar** (zweite Seele 5 s später von der gegenüberliegenden Seite).
- Beginnt eine Seelenernte, lösen sich lebende Opferseelen wirkungslos auf.

### 3.4 Seelenernte (Fokus-Ziele unter Zeitdruck)
Wird ausgelöst, sobald das Boss-Leben 70 % bzw. 40 % erreicht. Schaden über die Schwelle hinaus verfällt (das Leben bleibt auf der Schwelle stehen).

1. **Aufräumen:** Laufende Knochengefängnisse und Seelenfluten enden ohne Schaden, Opferseelen lösen sich auf. Schildträger bleiben.
2. **Teleport:** Der Boss teleportiert in die Arenamitte (Baustein: Teleport des Strahlenkreuzes) und ist ab jetzt **immun**. Feuerbälle auf ihn zeigen „Immun“ statt einer Zahl.
3. **Anker:** 3 (bzw. 4) Seelenanker erscheinen gleichmäßig verteilt auf einem Kreis mit Radius 420 um die Mitte, Startwinkel zufällig. Bänder verbinden jeden Anker mit dem Boss.
4. **Zauber:** Eine Zauberleiste über dem Boss füllt sich in 24 s (bzw. 30 s). **Ist die Leiste voll, stirbt der Spieler** (Baustein `AreaCast`, tödlicher Schaden).
5. **Seelenanker:** Leben 8, Hitbox-Radius 34, unbeweglich.
   - **Fokus-Regel:** Wird ein Anker 3 s lang nicht getroffen, heilt er sich vollständig. Schaden verteilen funktioniert nicht, es zählt nur „einen nach dem anderen“.
   - Jeder lebende Anker schießt alle 3,5 s einen **Seelenblitz** auf den Spieler (10 Schaden, Tempo 320, Baustein Arkankugel). Jeder zerstörte Anker senkt den Druck.
6. **Seelenernte II zusätzlich:** nach der halben Zauberzeit fährt einmal eine Seelenflut durch (3.7).
7. **Alle Anker zerstört:** Der Zauber bricht ab, der Boss ist 6 s **erschöpft**: Er steht still, greift nicht an und nimmt 50 % mehr Schaden. Danach beginnt die nächste Phase.

**Rechnung ohne Ausrüstung:** 3 Anker × 8 Leben = 24 Schaden = 12 s Dauerfeuer bei 24 s Zeit (50 %). 4 Anker = 16 s bei 30 s Zeit (53 %).

### 3.5 Knochengefängnis (ab Phase 2)
- **Ablauf:** Der Boss zaubert 1,0 s (Symbol über dem Spieler), dann schließt sich ein Käfig um die Position des Spielers. Das ist **nicht ausweichbar**, die Mechanik ist die Entscheidung danach.
- **Käfig:** Kreis mit Radius 70. Der Spieler kann sich darin bewegen, aber nicht hinauslaufen.
- **Zünder:** Unter dem Käfig tickt ein Einschlag. Nach 4,5 s: **45 Schaden** an allem im Radius 90.
- **Zwei Auswege:**
  1. **Freischießen:** Solange der Spieler im Käfig sitzt, treffen seine Feuerbälle die Käfigwand. Käfig-Leben 6 (= 3 s). Kostet Schaden am Boss und Zeit für die Opferseele.
  2. **Herausblinken:** Blink ignoriert den Käfig. Kostet Blink, der für die Seelenflut fehlt.
- Verlässt der Spieler den Käfig oder ist er zerstört, verschwindet der Käfig. Der Einschlag passiert trotzdem zur geplanten Zeit (Spieler muss raus aus dem Kreis).
- Takt: Phase 2 alle 24 s, Phase 3 alle 22 s.
- Knochenspeere kommen weiter. Sie sind im Käfig ausweichbar (52 Einheiten Platz je Richtung, der mittlere Speer braucht 32).

### 3.6 Schildträger (Add, ab Phase 2)
- Ritter mit Turmschild. Leben 10, Hitbox-Radius 30, Tempo 150, Kontaktschaden 10 (vorhandene Kontaktregel).
- **Verhalten:** Er stellt sich auf die Linie zwischen Boss und Spieler, 130 Einheiten vor den Boss, und fängt dort Feuerbälle ab.
- **Auswege:** töten (5 s) oder ausmanövrieren. Aus der Ferne hält er mit. Wer nah an den Boss herangeht (unter ca. 280 Einheiten), ist schneller um den Boss herum als er. Das ist riskant, weil Speere dort kaum Reaktionszeit lassen.
- Spawn am Rand mit 1,0 s Vorwarnung. Phase 2: alle 35 s, höchstens 1 gleichzeitig. Phase 3: alle 30 s, höchstens 2.
- Er schirmt auch Opferseelen und Anker ab, wenn er im Weg steht.

### 3.7 Seelenflut (ab Phase 3 und einmal in Seelenernte II)
- **Baustein:** die Feuerwand (`SweepWallAbility`) mit eigener `.tres`: 35 Schaden, eine Wand, Vorwarnung 1,2 s, Tempo 700, Breite 60. Ausweichen nur mit Blink.
- Takt Phase 3: alle 18 s.
- **Abstandsregel:** Seelenflut und Knochengefängnis starten nie innerhalb von 3 s zueinander. Wer im Käfig sitzt, wenn die Wand kommt, kann mit einem Blink durch die Wand beides lösen.
- Wie beim Warlock keine Rücksicht auf die Blink-Abklingzeit.

### 3.8 Berserker (Zeitlimit)
- Nach 480 s Kampfzeit beginnt ein nicht unterbrechbarer tödlicher Zauber (8 s). `0` schaltet das Zeitlimit ab.

### 3.9 Kontaktschaden
- Wie bei den anderen Bossen (10 Schaden, 1 s Schutz, fest). Gilt für Boss und Schildträger. Opferseele, Anker und Käfig machen keinen Kontaktschaden.

## 4. Skalierung mit Ausrüstung

**Ausgangslage, gerechnet mit den Item-Werten aus `src/config/items/`:**

| Stand | Leben | Schaden/s | Heilung/s |
|---|---|---|---|
| Ohne Ausrüstung | 100 | 2,1 | 0 |
| Kupfer-Set (5 Teile + 3 Schmuck) | 185 | 2,4 | 0,45 |
| Warlock-Set (10 Teile, je 1×) | 238 | 4,1 | ca. 0,9 |
| Warlock-Set, voll verbessert im vollen Rahmen (Annahme +30 % / +20 %) | 315 | 5,9 | ca. 1,6 |

Schaden/s = Angriff × (1 + Krit-Chance × (Krit-Schaden − 1)) / Abklingzeit. Kunstwerk-Effekte sind nicht eingerechnet, ebenso wenig mehrfach eingelegte gleiche Items (dazu ist eine Begrenzung geplant, siehe Abschnitt 18).

Weil die Skalierung den **tatsächlichen** Schaden und das tatsächliche Leben der Spielfigur beim Kampfstart liest, bleibt sie auch dann richtig, wenn sich die Ausrüstungsregeln später ändern. Die Tabelle oben ist nur die Einordnung von heute, keine Annahme, auf der die Rechnung beruht.

### 4.1 Leben der Ziele wächst mit dem Schaden des Spielers
Gilt für **Opferseele, Seelenanker, Knochengefängnis, Schildträger**. Das Boss-Leben bleibt fest (Ausrüstung verkürzt den Kampf und belohnt die Bestzeit).

```
schaden_verhaeltnis = max(1, Schaden/s des Spielers / Schaden/s ohne Ausrüstung)
ziel_faktor         = 1 + target_hp_scaling_share × (schaden_verhaeltnis − 1)
Leben eines Ziels   = Grundwert × ziel_faktor        (auf ganze Zahlen gerundet)
```
- `target_hp_scaling_share` = **0,7** (0 = keine Skalierung, 1 = Ausrüstung wird komplett aufgehoben).
- „Schaden/s ohne Ausrüstung“ wird mit derselben Formel aus den Grundwerten der `CharacterConfig` berechnet (heute 2,1), es gibt keine feste Zahl dafür.
- Der Faktor wird **einmal beim Kampfstart** berechnet und bleibt fest.

### 4.2 Schaden der Mechaniken wächst mit dem maximalen Leben
Gilt für **Knochenspeer, Seelenblitz, Grabfeld, Einschlag des Knochengefängnisses, Seelenflut**. Kontaktschaden bleibt fest, tödliche Zauber bleiben tödlich.

```
leben_verhaeltnis = max(1, maximales Leben des Spielers / Grundleben)
schaden_faktor    = 1 + damage_scaling_share × (leben_verhaeltnis − 1)
Schaden           = Grundwert × schaden_faktor
```
- `damage_scaling_share` = **0,7**.

### 4.3 Heilung ist in diesem Kampf gebremst
- **Seelenkälte (dauerhaft):** Regeneration und Lebensraub wirken nur zu **50 %**.
- **Seelenbrand (nach einem Treffer):** Jeder Treffer durch eine Mechanik des Bosses halbiert die Heilung **8 s lang zusätzlich**. Ein neuer Treffer setzt die Dauer zurück, stapelt aber nicht.
- Zusammen 25 % Heilung, solange Seelenbrand läuft. Funkenschild und Phönixfeder bleiben unverändert.

### 4.4 Wirkung

| Stand | Ziel-Leben | Zeit je Ziel ggü. nackt | Seelenflut-Treffer | Heilung pro Kampf (ca.) |
|---|---|---|---|---|
| Ohne Ausrüstung | × 1,0 | 100 % | 35 % des Lebens | 0 |
| Kupfer-Set | × 1,1 | 96 % | 30 % | gering |
| Warlock-Set | × 1,7 | 85 % | 29 % | ca. ein Drittel Lebensbalken |
| Warlock-Set, voll verbessert | × 2,3 | 81 % | 28 % | ca. ein halber Lebensbalken |

Beispiel Warlock-Set: Opferseele 8 → 14 Leben, Anker 8 → 14, Käfig 6 → 10, Schildträger 10 → 17, Seelenflut 35 → 69 Schaden bei 238 Leben.

**Nicht gebremst** (bewusst): Lauftempo und Abklingzeit-Verringerung.

## 5. Erwartete Kampfdauer (ohne Ausrüstung)

| Abschnitt | Perfekt | Realistisch |
|---|---|---|
| Phase 1 (90 Leben) | ca. 52 s | ca. 73 s |
| Seelenernte I + Erschöpft | ca. 17 s | ca. 22 s |
| Phase 2 (90 Leben) | ca. 53 s | ca. 94 s |
| Seelenernte II + Erschöpft | ca. 21 s | ca. 26 s |
| Phase 3 (120 Leben) | ca. 94 s | ca. 150 s |
| **Summe** | **ca. 4 min** | **ca. 6 min** |

Stellschrauben: Boss-Leben, Leben der Opferseele, Takt der Opferseelen in Phase 3. Das Zeitlimit (8 min) liegt bewusst über dem realistischen Wert.

## 6. Technische Grundlage in der Arena (Etappe 1)

Heute kennt die Arena genau ein Ziel: `BossArena._get_target_hitbox()` gibt den Kreis des Bosses zurück, `_on_effect_hit()` ruft `_boss.take_damage()`. Das wird verallgemeinert. **Warlock und Deathknight dürfen sich dadurch nicht ändern** (alle bestehenden Tests bleiben grün).

**Neu in der Domain (`res://src/domain/combat/`):**
- `combat_target.gd` (`CombatTarget`): `target_id: int`, `hitbox: CircleHitbox`, `kind` (Enum `BOSS`, `ADD`, `ANCHOR`, `CAGE`). Wertobjekt für einen Frame.
- `player_constraint.gd` (`PlayerConstraint`): Kreis (Mitte, Radius), in dem der Spieler bleiben muss.
- `player_combat_profile.gd` (`PlayerCombatProfile`): `damage_per_second`, `max_hp`, gebaut aus den Endwerten und den Grundwerten der `CharacterConfig`; liefert `get_damage_ratio()` und `get_hp_ratio()` (jeweils mindestens 1).
- `encounter_scaling.gd` (`EncounterScaling`): reine Funktionen `scale_target_hp(base, profile, share)` und `scale_damage(base, profile, share)`.

**Erweiterung von `BossCharacter` (`res://src/features/boss_arena/boss_character.gd`), jeweils mit Standardverhalten:**
```gdscript
## Alle Ziele, die der Feuerball gerade treffen kann. Standard: nur der Boss selbst
## (leer, wenn er besiegt oder nicht treffbar ist).
func get_targets() -> Array[CombatTarget]

## Schaden an einem bestimmten Ziel. Standard: leitet an take_damage() weiter.
func take_damage_on(target_id: int, amount: float) -> void

## Schränkt die Bewegung der Spielfigur ein (Knochengefängnis). Standard: null = frei.
func get_player_constraint() -> PlayerConstraint

## Kreise, die Kontaktschaden machen. Standard: der Boss selbst.
func get_contact_hitboxes() -> Array[CircleHitbox]

## Heilt dieser Boss bei einem Fehlschuss? Standard: true (Warlock, Deathknight).
func heals_on_player_miss() -> bool

## Die Arena übergibt vor begin() das Profil der Spielfigur. Standard: tut nichts.
func set_player_profile(profile: PlayerCombatProfile) -> void

## Faktor auf Regeneration und Lebensraub der Spielfigur in diesem Frame. Standard: 1.0.
func get_player_healing_multiplier() -> float
```

**Anpassungen in `boss_arena.gd` und `fireball_weapon.gd`:**
- Die Waffe bekommt die Zielliste statt eines Kreises und meldet beim Treffer die `target_id`. `FireballFlight.strike_crowd()` (aus dem Dungeon) kann mehrere Kandidaten bereits. Es trifft das erste Ziel auf dem Weg.
- `_on_effect_hit()` ruft `take_damage_on(target_id, …)`. Der Schmelzpunkt (`MELTING_TARGET_ID`) zählt künftig je Ziel. Kunstwerk-Effekte (Zwillingsfeuer, Glutkern) treffen ebenfalls über die Zielliste.
- Nach `_player.advance()` wendet die Arena `get_player_constraint()` an. **Blink wird nicht eingeschränkt.**
- Kontaktschaden prüft alle Kreise aus `get_contact_hitboxes()`.
- Fehlschuss: `heal_on_player_miss()` nur, wenn `heals_on_player_miss()` wahr ist.
- Die Arena baut das Profil dort, wo sie heute die Endwerte liest (`_refresh_stats`), übergibt es vor `begin()` und multipliziert Regeneration (`_update_life`) und Lebensraub (`_heal_by_lifesteal`) mit `get_player_healing_multiplier()`.
- **Boss-Regeln:** Der Knopf im Pausenmenü ist heute an den Warlock gebunden (`WarlockInfoUiConfig`, `warlock_info_builder.gd`). Verallgemeinern: Jeder Boss liefert seine Abschnitte selbst, der Warlock nutzt weiter seinen Builder.

Die genauen Signaturen darf Claude Code an den vorhandenen Code anpassen. Fest stehen das Verhalten und dass die Arena keinen Boss beim Namen kennt (Ausnahme: bestehende Warlock-Sonderfälle wie Kamerawackeln, die in dieser Etappe nicht umgebaut werden müssen).

## 7. Aufbau des Bosses

Gleiche Trennung wie beim Warlock: Entscheidung in der Domain, Anzeige in der Szene.

```
res://src/domain/combat/
  soul_shepherd_state.gd         Leben, Phase, Seelenhunger, Erschöpft, Berserker; besitzt alles unten
  soul_shepherd_schedule.gd      Takt je Phase, Abstandsregel, Pausen
  soul_shepherd_animation.gd     Zustand → Clip (Vorbild warlock_animation.gd)
  sacrifice_soul.gd              Opferseele (Portal, Flug, Ankunft)
  soul_harvest.gd                Seelenernte (Teleport, Anker, AreaCast, Erschöpft)
  soul_anchor.gd                 Anker (Leben, Fokus-Heilung, Seelenblitz-Takt)
  bone_cage.gd                   Käfig (Leben, Zünder, Verlassen erkannt über Spielerposition)
  shield_bearer.gd               Schildträger (Zielpunkt auf der Linie Boss–Spieler, Bewegung)
  soulburn.gd                    Seelenbrand (Restzeit, aktueller Heilfaktor)
  soul_shepherd_info_builder.gd  Abschnitte für das Boss-Regeln-Fenster

res://src/config/
  soul_shepherd_gameplay_config.gd   + je Mechanik eine eigene Resource-Klasse
  soul_shepherd_visual_config.gd     + je Effekt eine eigene Optik-Resource (Abschnitt 9)
  soul_shepherd/                     alle .tres dieses Bosses
  soul_shepherd_encounter_config.tres

res://src/features/boss_arena/
  soul_shepherd_boss.gd / .tscn      extends BossCharacter
  soul_shepherd_arena.tscn           geerbte Szene von boss_arena.tscn (wie deathknight_arena.tscn)
  soul_shepherd/                     Ansichten: body, grave_field_view, soul_portal_view, soul_view,
                                     anchor_view, harvest_link_view, cage_view, shield_bearer_view,
                                     soul_hunger_badge, soulburn_badge, debug_overlay, *.gdshader
```

- **Wiederverwenden, nicht kopieren:** `ArcaneOrbAbility` (Knochenspeer, Seelenblitz), `SweepWallAbility` (Seelenflut), `HazardZone` (Grabfeld), `AreaCast` (Seelenernte, Berserker), `BossMover`, Teleport des Strahlenkreuzes, `EntityHealthBar`, `AreaTelegraph`, `sprite_frames_builder.gd`. Wo eine Klasse „Warlock“ im Namen trägt (z. B. `WarlockArcaneOrbConfig`), darf sie in einem **eigenen Commit vorab** neutral umbenannt werden. Kein Muss.
- **Regel 5 (Domain):** kein `randf()`, keine Nodes. Zufall über `rng` des `BossCharacter`, Zeit über `delta_ms`.
- **Regel 4:** Zustände als Enums (`Phase { HERD, HARVEST_ONE, BIND, HARVEST_TWO, HUNGER }`, `Stance { FIGHTING, HARVESTING, EXHAUSTED, BERSERK }`).
- **Roster:** dritter Eintrag in `boss_roster.tres`, Encounter in `GameContent.boss_encounters`, Name „Der Seelenhirte“. Sofort wählbar (keine Sperre).
- **Feature-Schalter:** Der Boss lässt sich abschalten, ohne dass Warlock/Deathknight betroffen sind.

## 8. Sprites der Figuren

**Quelle:** `G:\Meine Ablage\WebGame\BossSprites\Tiny RPG Character Asset Pack 02 -Full 20 Characters\Characters(100x100 split)\` (dasselbe Pack wie Warlock und Ghostfire). Alle Sheets wurden geöffnet und in Einzelbilder zerlegt. Variante **ohne Schatten** nehmen. Form wie überall im Projekt: eine Zeile, Bilder 100 × 100 px, Figur schaut nach rechts, nach links wird gespiegelt.

| Von (im Pack) | Nach | Stand |
|---|---|---|
| `Demoness_A/Demoness_A/Demoness_A_Idle.png`, `_Walk.png`, `_Attack01.png`, `_Attack02.png`, `_Attack03.png`, `_Hurt.png`, `_Death.png` | `res://assets/boss/soul_shepherd/` | **liegt dort (12.11.2026)** |
| `Black Knight_B/Black Knight_B/Black Knight_B_Idle.png`, `_Walk.png`, `_Block.png`, `_Hurt.png`, `_Death.png` | `res://assets/enemies/shield_bearer/` | **liegt dort (12.11.2026)** |

Alle zwölf Dateien sind bereits abgelegt und geprüft: Höhe 100 px, Breite ein ganzes Vielfaches von 100, Bildzahl wie in den Tabellen unten. `docs/sprites.md` und `docs/asset-lizenzen.md` sind ergänzt. Die `.import`-Dateien erzeugt Godot beim nächsten Öffnen des Projekts bzw. mit `godot --headless --path . --import`; sie gehören anschließend mit ins Repository.

### 8.1 Seelenhirte (Demoness_A, Kapuzenfigur mit großer Sense)

| Datei | Bilder | Inhalt (1-basiert) | Clip und Verwendung |
|---|---|---|---|
| `Demoness_A_Idle.png` | 6 | Stehen, leichtes Atmen | `idle`: 1–6, 6 fps, Schleife. Boss steht (Opferseele lebt, Erschöpft) |
| `Demoness_A_Walk.png` | 8 | Laufzyklus | `walk`: 1–8, 10 fps, Schleife |
| `Demoness_A_Attack01.png` | 9 | 1–5 Sense ausholen, **6 Hieb mit rotem Bogen**, 7–8 Ausklingen, 9 zurück | `throw`: 1–9, 14 fps, einmal, `release_frame` 6. **Knochenspeer** |
| `Demoness_A_Attack02.png` | 15 | 1–2 Ruhe, 3–6 Sense wirbelt, 7–8 Sense hoch, **9–11 Sense über dem Kopf gehalten**, 12 Schlag nach vorn, 13–14 Ausklingen, 15 zurück | `cast`: 1–15, 12 fps, einmal, `release_frame` 12. **Knochengefängnis, Opferseele rufen, Seelenflut, Schildträger rufen**. `channel`: 9–11, 6 fps, Schleife. **Seelenernte und Berserker** |
| `Demoness_A_Attack03.png` | 16 | 1–2 Ruhe, 3–7 duckt sich weg, **8 fast unsichtbar**, **9–10 taucht mit großem Hieb auf**, 11–12 Sense hoch, 13 zweiter Hieb, 14–15 Ausklingen, 16 zurück | `teleport_out`: 3–8, 14 fps, einmal. `teleport_in`: 9–11, 14 fps, einmal, danach direkt `channel` |
| `Demoness_A_Hurt.png` | 4 | **Bild 2 rot umrandet**, Bild 3 rötlich | `hurt`: 1–4, 14 fps, Mindestabstand 600 ms (wie Warlock) |
| `Demoness_A_Death.png` | 4 | 1–2 Stehen, 3 fällt, Sense fliegt weg, 4 liegt | `death`: 1–4, 6 fps, einmal, bleibt auf Bild 4 |

| Wert (Quell-Pixel) | Startwert | Herleitung |
|---|---|---|
| Skalierung | 5 | wie Warlock |
| Anker (Körpermitte) | (50, 45) | Nachgemessen am Idle-Bild 1: dichte Spalten x 42–59 (Mitte 50,5), dichte Zeilen y 33–56 (Mitte 44,5). Die Inhaltsbox 38–72 enthält die Sense und taugt nicht als Anker |
| Hitbox (Kreis) | Radius 11, Versatz (0, 0) | ergibt 55 Einheiten. Die Sense zählt nicht zur Hitbox |
| Mündung Knochenspeer | (+30, +8) vom Anker | Spitze des Hiebbogens in Attack01 Bild 6, wird mitgespiegelt |

Die roten Hiebbögen in den Angriffs-Sheets sind Zier an der Figur. Sie machen keinen Schaden und sind kein Fähigkeitseffekt.

**Zustand → Clip** (`soul_shepherd_animation.gd`): `FIGHTING` + bewegt → `walk`, steht → `idle`; Zauber → `throw` bzw. `cast`; `HARVESTING` → `teleport_out` → `teleport_in` → `channel`; `EXHAUSTED` → `idle` abgedunkelt und langsamer (3 fps); `BERSERK` → `channel`. Abschüsse hängen am `release_frame` (wie die Arkankugel beim Warlock).

### 8.2 Schildträger (Black Knight_B)

| Datei | Bilder | Clip und Verwendung |
|---|---|---|
| `Black Knight_B_Walk.png` | 8 | `walk`: 1–8, 10 fps, Schleife |
| `Black Knight_B_Idle.png` | 6 | `idle`: 1–6, 6 fps, Schleife (steht auf seinem Wachpunkt) |
| `Black Knight_B_Block.png` | 4 | `block`: 1–4, 16 fps, einmal. **Bild 2: Schild blitzt weiß.** Spielt jedes Mal, wenn er einen Feuerball abfängt |
| `Black Knight_B_Death.png` | 4 | `death`: 1–4, 8 fps, einmal, danach ausblenden |
| `Black Knight_B_Hurt.png` | 4 | optional, `block` übernimmt die Trefferrückmeldung |

Skalierung 4 · Anker (50, 47) · Hitbox Radius 7,5 → 30 Einheiten. Beides am Idle-Bild 1 nachgemessen (dichte Spalten x 41–58, dichte Zeilen y 37–56).

Er schaut immer **zum Spieler**, nicht in Laufrichtung. **Die Schildseite ist geklärt:** Das weiße Aufblitzen in `Block` Bild 2 liegt bei x 44–53, also mittig auf dem Körper (Mitte 48,5 bei Bildmitte 50). Der Schild sitzt praktisch in der Figurenmitte, die Spiegelung ist damit unkritisch. Es genügt, die Figur zum Spieler zu drehen.

### 8.3 Opferseele
Ghostfire-Sprite aus `assets/enemies/ghostfire_mage/` (`Ghostfire_Flying.png`, beim Tod `Ghostfire_Death.png`), türkis getönt über `modulate`.

## 9. Optik der Fähigkeiten (in Godot erzeugt)

**Grundsatz wie beim Warlock:** Alle Fähigkeits-Effekte entstehen aus Godot-Bordmitteln (`Line2D`, `Polygon2D`, `CanvasItemMaterial` additiv, `GPUParticles2D`, `Tween`, `GradientTexture2D`, einfache Shader). **Es werden keine neuen Effekt-Assets gebraucht.** Sprites gibt es nur für die drei Figuren aus Abschnitt 8.

**Regeln für alle Effekte:**
- Jede Farbe, Größe, Dauer, Partikelzahl und jede Shader-Stärke steht in einer Optik-Resource in `soul_shepherd_visual_config.tres`, nichts im Code (Regel 8). Optik und Hitbox sind getrennte Werte.
- Jeder Effekt mit Shader hat `use_shader` und einen Ersatz ohne Shader (einfarbige Form mit `GradientTexture2D`).
- Shader und Materialien einmal laden und teilen. Mehrfach vorkommende Effekte (Speere, Grabfelder) kommen aus einem Pool.
- `z_index`: Bodeneffekte über dem Boden und unter den Figuren; Geschosse, Bänder und Wände über den Figuren; alles unter Schadenszahlen und HUD.
- Kamerawackeln über die vorhandene Funktion der Arena (`_camera.shake`), ausgelöst per Signal `shake_requested` wie beim Warlock.

**Farbsprache (damit man Gefahr auf einen Blick liest):**

| Bedeutung | Farbe | Startwert |
|---|---|---|
| Seelenmagie (Geschosse, Bänder, Opferseele, Anker, Flut) | Türkis | Kern `d6fff5`, Mitte `3fe0c5`, außen `0f6e7a` |
| Knochen (Speer, Käfig) | Knochenweiß | `ece6d2`, Schatten `8f8a78` |
| Gefahr am Boden, Vorwarnung, Zünder | Rot-Violett | `ff3b6b`, dunkel `5a0f2e` |
| Seelenbrand an der Spielfigur | kaltes Violett | `9a6bff` |
| Immun, Erschöpft | Weiß-Blau bzw. abgedunkelt | `cfe8ff` / `modulate` 0,55 |

### 9.1 Knochenspeer und Seelenblitz
Baustein Arkankugel, nur andere Werte. Die vorhandene Optik (Kugel, Glühen, Schweif, Einschlag, Mündungsblitz) wird über die `.tres` umgefärbt.

| Ebene | Umsetzung |
|---|---|
| Geschoss Knochenspeer | `use_fireball_sprite = false`: schmaler, in Flugrichtung gestreckter Splitter (`Polygon2D`, Raute 34 × 10), knochenweiß. Falls die Arkankugel nur Kreise kann: kleine Erweiterung „gestreckte Form“ im Baustein, als Config-Wert |
| Glühen | additiver Kreis dahinter, türkis, pulsierend |
| Schweif | `GPUParticles2D`, Verlauf knochenweiß → türkis → transparent |
| Einschlag | Partikelstoß + sich ausdehnender Ring (`Tween`) |
| Seelenblitz (Anker) | Kugel statt Splitter, komplett türkis, kleiner (Skalierung 1,4) |

### 9.2 Grabfeld

| Ebene | Umsetzung |
|---|---|
| Warnung (1,2 s) | dünner rot-violetter Ring (`Line2D` als Kreis) auf vollem Radius, dazu eine Füllfläche (`Polygon2D`), die von der Mitte auf den vollen Radius wächst und genau am Ende der Warnzeit ankommt. Pulsiert |
| Aktiv (4 s) | gefüllter Kreis mit Shader `grave_field.gdshader` (langsam wirbelndes Rauschen, dunkel petrol → türkis am Rand), additiv; heller Rand (`Line2D`) |
| Partikel | `GPUParticles2D` mit Kreis-Emission, kleine Seelenfunken steigen nach oben |
| Übergang | beim Aktivwerden kurzer Lichtblitz (Skalierung 1,0 → 1,08 → 1,0 per `Tween`, 120 ms) |
| Ende | letzte 0,5 s: Deckkraft fällt auf 0 |
| Ersatz ohne Shader | Kreis mit radialem `GradientTexture2D` |

### 9.3 Portal der Opferseele und Ruf-Linie

| Ebene | Umsetzung |
|---|---|
| Portal (1,5 s) | zwei gegenläufig drehende Ringe (`Line2D`-Kreise, türkis, additiv), die von Radius 10 auf 46 wachsen; in der Mitte dunkle Scheibe (`Polygon2D`, Deckkraft 0,6) |
| Sog | `GPUParticles2D`, Funken fliegen von außen in die Mitte |
| Auftauchen | Ringe ziehen sich zusammen und verblassen (200 ms), kurzer Partikelstoß |
| Ruf-Linie | dünne `Line2D` von der Seele zum Boss, türkis, Deckkraft 0,35, gestrichelt über `texture_mode` Tile mit langsamem Scrollen Richtung Boss. Zeigt, wohin sie will |
| Seele | Ghostfire-Sprite getönt + additiver Glühkreis dahinter + kurzer Partikelschweif |
| Tod der Seele | `Ghostfire_Death`-Clip + Partikelstoß, Ruf-Linie reißt ab |
| Ankunft beim Boss | heller Ring zieht sich auf den Boss zusammen (`Tween`, 250 ms), grüne Heilzahl am Boss, Kamerawackeln 3 px, Seelenhunger-Zähler blitzt |

### 9.4 Seelenanker und Band

| Ebene | Umsetzung |
|---|---|
| Körper | stehender Kristall als `Polygon2D` (schmale Raute, ca. 44 × 84), Verlauf dunkel petrol unten → türkis oben, heller Umriss (`Line2D`) |
| Schweben | sanfte Auf-und-ab-Bewegung (4 px, 1,2 s) per `Tween` |
| Sockel | flacher, additiver Kreis am Boden (Radius = Hitbox), damit man die Trefferfläche sieht |
| Band zum Boss | `Line2D` in zwei Lagen wie die Strahlen des Warlock: Kern schmal und hell, darunter breites Glühen. `texture_mode` Tile mit Scrollen vom Anker zum Boss („Energie fließt“) |
| Treffer | Körper blitzt weiß (`modulate`, 80 ms), kleiner Splitter-Partikelstoß |
| Fokus-Heilung droht | ab 1 s vor der Heilung blinkt die Lebensleiste und der Umriss pulsiert schneller |
| Fokus-Heilung | grüner Ring läuft von unten nach oben über den Kristall (`Tween`), Leiste füllt sich |
| Zerstört | Kristall zerspringt (Partikelstoß mit Splittern), Band reißt ab und verblasst (200 ms), Kamerawackeln 2 px |
| Erscheinen | wächst in 300 ms aus dem Boden (Skalierung y 0 → 1) |

### 9.5 Seelenernte (Boss und Arena)

| Ebene | Umsetzung |
|---|---|
| Teleport | Clips `teleport_out` / `teleport_in` (Abschnitt 8), dazu Partikelstoß und Bodenkreis in der Mitte aus dem vorhandenen Teleport-Baustein, in Türkis |
| Immun | Shader `immune_shimmer.gdshader` auf dem Boss-Sprite (heller, wandernder Umriss, weiß-blau) plus langsam drehender Schutzring (`Line2D`-Kreis, Radius 80). Ersatz ohne Shader: nur der Ring |
| „Immun“-Treffer | Feuerball prallt ab: kleiner weißer Funkenstoß am Ring, Text „Immun“ über die vorhandene Schadenszahl-Szene |
| Zauberleiste | `EntityHealthBar` über dem Boss, türkis; ab 75 % rot und pulsierend |
| Arena-Färbung | vorhandener `AreaTelegraph` wie beim Deathknight, Farbe aus der Config (dunkles Rot-Violett, Deckkraft wächst mit dem Fortschritt bis 0,45) |
| Letzte 3 s | Kamerawackeln 2 px dauerhaft, Leiste blinkt |
| Zauber fertig | weißer Vollbild-Blitz (`ColorRect`, 150 ms), danach normaler Tod der Figur |
| Zauber abgebrochen | Leiste zerspringt, Arena-Färbung verblasst in 400 ms, Boss wechselt zu „Erschöpft“ |
| Erschöpft | Boss abgedunkelt (`modulate` 0,55), `idle` langsam, Text „Erschöpft“ über der Leiste, kleine fallende Funken |

### 9.6 Knochengefängnis

| Ebene | Umsetzung |
|---|---|
| Ansage (1,0 s) | über der Spielfigur schließt sich ein Ring aus 12 kleinen Zacken (`Polygon2D`-Dreiecke im Kreis) von Radius 140 auf 70 |
| Käfig | 12 Knochenzacken als `Polygon2D` (knochenweiß, dunkler Umriss) im Kreis, wachsen in 150 ms aus dem Boden; dünner Verbindungsring (`Line2D`) |
| Lebensleiste | `EntityHealthBar` über dem Käfig |
| Treffer von innen | getroffene Seite blitzt weiß, Knochensplitter-Partikel |
| Zünder | rot-violetter Ring (`Line2D`-Kreis) schrumpft vom Sprengradius 90 auf 0 in genau `fuse_s`; darunter Füllfläche, deren Deckkraft mit der Zeit zunimmt. Letzte 1 s: Ring blinkt schnell |
| Einschlag | Lichtsäule von oben (`Polygon2D`-Rechteck, additiv, 200 ms), Ring dehnt sich auf den Sprengradius aus, Partikelstoß, Kamerawackeln 5 px |
| Käfig zerstört | Zacken fliegen nach außen (Partikel) und verschwinden; der Zünder-Ring bleibt bis zum Einschlag |
| Herausgeblinkt | Käfig fällt in 200 ms in sich zusammen, Zünder bleibt |

### 9.7 Seelenflut
Baustein Feuerwand, nur andere Werte: Farben türkis (`color_core` `3fe0c5`, `color_edge` `d6fff5`, `color_back` `0f3a44`), Warnstreifen am Rand rot-violett wie alle Vorwarnungen. Shader, Partikel, Nachglühen und Kamerawackeln kommen unverändert aus dem Baustein.

### 9.8 Schildträger

| Ebene | Umsetzung |
|---|---|
| Spawn (1,0 s) | Bodenkreis am Rand in Knochenweiß, daraus erscheint die Figur (Fade-in) |
| Abfangen | Clip `block` + kurzer weißer Bogen vor dem Schild (`Line2D`-Bogen, 100 ms) + Funken |
| Wachlinie | optional (`show_guard_line`): sehr dünne Linie vom Boss zum Schildträger, damit man seine Aufgabe versteht |
| Tod | Clip `death`, dann Ausblenden |

### 9.9 Seelenhunger, Seelenbrand, Berserker

| Element | Umsetzung |
|---|---|
| Seelenhunger am Boss | je Stapel leicht kräftigerer Farbton (`modulate`, Wert je Stapel in der Config) und ein kleiner kreisender Funke mehr um den Boss (`GPUParticles2D`, Menge = Stapel) |
| Seelenhunger-Zähler | Symbol mit Zahl neben der Boss-Leiste, blitzt beim neuen Stapel |
| Seelenbrand an der Spielfigur | violetter Schimmer (`modulate`-Puls) und kleine aufsteigende Funken; Symbol mit Restzeit an der Lebensleiste |
| Berserker | Boss dauerhaft rot getönt, Zauberleiste rot, Arena-Färbung wie bei der Seelenernte, aber schneller; Kamerawackeln beim Start |

## 10. Bedienoberfläche und Ton

- **Ansagen:** kurze Texte oben in der Mitte: „Opferseele!“, „Seelenernte – zerstöre die Anker!“, „Gefangen!“, „Seelenflut!“ (ein-/ausschaltbar in der UI-Config).
- **Lebensleisten:** jedes Ziel (Opferseele, Anker, Käfig, Schildträger) hat eine eigene kleine Leiste.
- **Sound:** vorhandene `SoundEvent`-Einträge nutzen (Erscheinen, Treffer). Neue Ereignisse (Portal, Ankunft der Seele, Anker zerstört, Käfig schließt, Einschlag, Zauber fast voll) als `SoundEvent` anlegen und vorerst mit vorhandenen Sounds belegen.
- **Boss-Regeln-Fenster (Regel 12):** Seiten „Angriffe“, „Adds und Ziele“, „Phasen“, „Ausrüstung“. Die Seite „Ausrüstung“ erklärt die drei Regeln aus Abschnitt 4 und zeigt die Faktoren dieses Kampfes („Ziele haben × 1,7 Leben, Mechaniken machen × 2,0 Schaden, Heilung 50 %“). Alle Zahlen kommen aus den Configs.

## 11. Configs

Jede Mechanik eine eigene Resource-Klasse mit `##`-Kommentaren und `validate()`; `SoulShepherdGameplayConfig` bündelt sie.

```gdscript
class_name SoulShepherdGameplayConfig extends Resource
@export_group("Leben")
@export var max_hp: float = 300.0
@export_group("Phasen")
## Leben-Anteile, bei denen Seelenernte I und II beginnen.
@export var harvest_one_hp_ratio: float = 0.7
@export var harvest_two_hp_ratio: float = 0.4
@export_group("Bewegung")
@export var movement: BossMovementConfig            # speed 140
@export var stops_while_soul_alive: bool = true
@export_group("Hitbox")
@export var hitbox_radius: float = 55.0
@export_group("Takt")
## Mindestabstand zwischen Seelenflut und Knochengefängnis in Sekunden.
@export var min_gap_between_big_mechanics_s: float = 3.0
@export_group("Schaffbarkeit")
## So viel länger als die reine Schusszeit muss jedes Fenster mindestens sein.
@export var required_time_margin: float = 1.5
@export_group("Skalierung mit Ausrüstung")
@export var scaling: SoulShepherdScalingConfig
@export_group("Mechaniken")
@export var bone_spear: Array[ArcaneOrbConfig]      # je Phase 1–3 eine .tres
@export var grave_field: GraveFieldConfig
@export var sacrifice_soul: SacrificeSoulConfig
@export var soul_harvest: SoulHarvestConfig
@export var bone_cage: BoneCageConfig
@export var shield_bearer: ShieldBearerConfig
@export var soul_flood: SweepWallConfig
@export var soul_hunger: SoulHungerConfig
@export var berserk: BerserkConfig
```

| Config | Felder (Startwert) |
|---|---|
| `SoulShepherdScalingConfig` | `enabled` true · `target_hp_scaling_share` 0,7 · `damage_scaling_share` 0,7 · `healing_multiplier` 0,5 · `soulburn_healing_multiplier` 0,5 · `soulburn_s` 8 |
| `GraveFieldConfig` | `radius` 110 · `warning_s` 1,2 · `active_s` 4,0 · `damage` 15 · `cooldown_s_by_phase` [7, 6, 5] · `cooldown_s_in_harvest` 4 · `max_zones` 5 · `pauses_while_player_caged` true |
| `SacrificeSoulConfig` | `hp` 8 · `speed` 80 · `hitbox_radius` 26 · `portal_s` 1,5 · `min_spawn_distance` 800 · `merge_distance` 60 · `heal_percent_of_max_hp` 8 · `first_spawn_s` 12 · `cooldown_s_by_phase` [30, 26, 24] · `pair_in_phase_three` true · `pair_delay_s` 5 |
| `SoulHungerConfig` | `max_stacks` 5 · `cooldown_multiplier_per_stack` 0,92 · `spear_speed_bonus_per_stack` 0,08 |
| `SoulHarvestConfig` | `anchor_count` [3, 4] · `cast_s` [24, 30] · `anchor_ring_radius` 420 · `anchor_hp` 8 · `anchor_hitbox_radius` 34 · `anchor_regen_delay_s` 3,0 · `anchor_bolt` (ArcaneOrbConfig: 10 Schaden, Tempo 320, alle 3,5 s) · `flood_in_second_harvest` true · `flood_at_cast_fraction` 0,5 · `exhausted_s` 6 · `exhausted_damage_taken_multiplier` 1,5 |
| `BoneCageConfig` | `cast_s` 1,0 · `radius` 70 · `hp` 6 · `fuse_s` 4,5 · `blast_radius` 90 · `blast_damage` 45 · `cooldown_s_by_phase` [0, 24, 22] (0 = nicht verfügbar) · `blink_escapes` true |
| `ShieldBearerConfig` | `hp` 10 · `speed` 150 · `hitbox_radius` 30 · `guard_distance_from_boss` 130 · `contact_damage` 10 · `spawn_warning_s` 1,0 · `cooldown_s_by_phase` [0, 35, 30] · `max_alive_by_phase` [0, 1, 2] |
| Seelenflut (`SweepWallConfig`) | `damage` 35 · `cooldown_s` 18 · `min_phase` 3 · `second_wall_in_phase_two` false |
| `BerserkConfig` | `berserk_after_s` 480 · `cast_s` 8 |

Jede Mechanik hat `enabled`, damit Daniel sie einzeln abschalten kann.

**`SoulShepherdVisualConfig`** bündelt die Optik: Sprite-Clips, Anker, Skalierung und Mündung (Abschnitt 8), die Farbpalette (Abschnitt 9) und je Effekt eine Optik-Resource: `GraveFieldLook`, `SoulPortalLook`, `SoulLook`, `AnchorLook`, `HarvestLook`, `CageLook`, `ShieldBearerLook`, `StatusLook` (Seelenhunger, Seelenbrand, Erschöpft, Berserker). Jede enthält die Farben, Größen, Zeiten, Partikelmengen, Kamerawackeln und `use_shader` ihrer Tabelle aus Abschnitt 9. Der Schildträger bekommt seine Sprite-Clips in `shield_bearer_sprite.tres`.

## 12. Schaffbarkeits-Prüfung (`validate()`)

`SoulShepherdGameplayConfig.validate()` meldet einen Fehler, wenn eine Regel verletzt ist. Gerechnet wird mit den Grundwerten und dem Schaden/s ohne Ausrüstung aus der `CharacterConfig` (`naked_dps`).

> **Geändert 19.11.2026 (Daniel):** Die Regeln „Opferseele ist tötbar“, „Seelen-Paar ist tötbar“, „Anker sind schaffbar“ und „Käfig ist freischießbar“ und damit `required_time_margin` entfallen. Der Seelenhirte darf nur mit Ausrüstung schaffbar sein. Geprüft wird nur noch, ob die Figur ohne Ausrüstung jeder Mechanik ausweichen kann und alle Ziele in der Arena stehen.

| Regel | Formel |
|---|---|
| Anker heilt nicht zwischen zwei Schüssen | `anchor_regen_delay_s > 2 × Feuerball-Abklingzeit` |
| Käfig ist per Blink verlassbar | `Blink-Distanz > radius + Spielerradius` |
| Seelenflut ist per Blink ausweichbar | vorhandene Prüfung `get_blink_problem()` |
| Grabfeld ist verlassbar | `(radius + Spielerradius) / warning_s <` Basis-Lauftempo |
| Anker liegen in der Arena | `anchor_ring_radius + anchor_hitbox_radius <` halbe Arenahöhe |
| Spawn-Punkt existiert immer | `min_spawn_distance <` halbe Arenabreite |
| Skalierung macht nichts schwerer als nackt | `target_hp_scaling_share` und `damage_scaling_share` liegen zwischen 0 und 1 |
| Heilfaktoren sind gültig | `healing_multiplier` und `soulburn_healing_multiplier` liegen zwischen 0 und 1 |

Werte, die nicht in der Boss-Config stehen (Blink, Spielerradius, Feuerball-Abklingzeit, Lauftempo, Arena, Grundwerte), bekommt `validate()` als Parameter, wie `BossRoster.validate(game_content)`.

## 13. Debug

- Vorhandene Hitbox-Anzeige (`debug_toggle`): alle Ziel-Kreise, Käfig, Sprengradius, Grabfelder, Zielpunkt des Schildträgers, Anker-Ring.
- Debug-Tasten im Boss-Kampf (nur Debug-Build, als InputMap-Actions wie beim Warlock): Opferseele jetzt · Knochengefängnis jetzt · Schildträger jetzt · Seelenflut jetzt · Seelenernte I/II jetzt · Phase 3 jetzt · Berserker jetzt · Spieler unverwundbar an/aus.
- Debug-Zeile: Phase, Zustand, Seelenhunger, Zeit bis zur nächsten Mechanik, aktuelle Skalierungsfaktoren.

## 14. Beute (offen)

- Entschieden ist nur: Der Seelenhirte bekommt **eigene, neue Items**. Welche, klärt ein eigenes PRD.
- **Bis dahin:** kein Beute-Fenster nach dem Sieg. Bevorzugt eine leere Beutetabelle `soul_shepherd_loot.tres`. Falls Config-Test oder Ergebnis-Bildschirm eine leere Tabelle nicht erlauben, wird das dort sauber unterstützt („Dieser Boss hat noch keine Beute“).
- Versuche, Siege und Bestzeit werden wie bei den anderen Bossen über die `boss_id` gebucht.

## 15. Tests (GUT)

**Etappe 1 (Grundlage):** Alle bestehenden Tests grün. Neu: Feuerball trifft das erste von mehreren Zielen und meldet dessen ID; Standardverhalten aller neuen `BossCharacter`-Funktionen; Bewegungsgrenze hält die Figur im Kreis, Blink nicht; Fehlschuss heilt nur bei `heals_on_player_miss()`; `PlayerCombatProfile` ergibt mit Grundwerten Verhältnis 1,0 (auch bei Werten darunter); `EncounterScaling`: Anteil 0 = Grundwert, Anteil 1 = Grundwert × Verhältnis, Anteil 0,7 bei Verhältnis 2,0 = × 1,7, Rundung; Warlock und Deathknight haben Heilfaktor 1,0.

**Boss:**
- Phasen: Wechsel bei 70 % und 40 %; Leben bleibt auf der Schwelle stehen; Reihenfolge der Zustände; Berserker nach `berserk_after_s`, bei 0 nie.
- Knochenspeer: Anzahl und Fächer je Phase; Seelenhunger verkürzt Abklingzeit und erhöht Tempo.
- Grabfeld: Warnung ohne Schaden, ein Treffer je Zone, `max_zones`, kein Grabfeld bei gefangenem Spieler.
- Opferseele: Spawn mindestens `min_spawn_distance` vom Boss und am Rand (fester Seed); Boss steht, solange sie lebt; Tod vor Ankunft = keine Heilung; Ankunft heilt 8 % und gibt einen Stapel (höchstens `max_stacks`); Paar in Phase 3 von gegenüber; Auflösen bei Beginn der Ernte.
- Seelenernte: Boss immun; Anker gleichmäßig auf dem Ring; Fokus-Heilung nach `anchor_regen_delay_s` ohne Treffer, nicht davor; lebende Anker schießen, tote nicht; voller Zauber = tödlicher Schaden; letzter Anker bricht den Zauber ab; Erschöpft dauert `exhausted_s` und erhöht den Schaden am Boss; Seelenflut nur in Ernte II.
- Knochengefängnis: Figur bleibt im Kreis; Feuerbälle treffen den Käfig; Käfig bei 0 Leben weg; Blink beendet ihn; Einschlag nach `fuse_s` trifft nur im `blast_radius`.
- Schildträger: Zielpunkt liegt auf der Linie Boss–Spieler im Abstand `guard_distance_from_boss`; fängt einen Feuerball ab, der sonst den Boss träfe; `max_alive_by_phase`; Kontaktschaden.
- Takt: Seelenflut und Käfig halten `min_gap_between_big_mechanics_s` ein.
- Kein Fehlschuss heilt den Seelenhirten.
- Skalierung: ohne Ausrüstung alle Werte gleich den Grundwerten; mit Profil (Schaden × 2, Leben × 2,38): Opferseele 14, Anker 14, Käfig 10, Schildträger 17, Seelenflut 69; Boss-Leben weiter 300; `enabled = false` = Grundwerte und Heilfaktor 1,0.
- Heilung: Faktor 0,5 ohne Treffer, 0,25 nach einem Treffer, nach `soulburn_s` wieder 0,5; neuer Treffer setzt die Dauer zurück.
- Sprites: jeder Clip liegt innerhalb der Bildanzahl seines Sheets (Attack01 9, Attack02 15, Attack03 16, Idle 6, Walk 8, Hurt 4, Death 4; Black Knight_B: Walk 8, Idle 6, Block 4, Death 4); Zustand → Clip; Seelenernte durchläuft `teleport_out`, `teleport_in`, `channel`; Knochenspeer verlässt die Hand bei `release_frame`; Schildträger spielt `block` beim Abfangen.
- Optik: jede Optik-Resource lädt und `validate()` ist leer (Farben gesetzt, Zeiten > 0, Partikelmengen ≥ 0); Zünder-Ring erreicht Radius 0 genau nach `fuse_s`; Grabfeld-Füllung erreicht den vollen Radius genau nach `warning_s`.
- Config: jede `.tres` lädt, `validate()` ist leer; je Regel aus Abschnitt 12 ein Test mit absichtlich kaputtem Wert.
- Roster: `BossRoster.validate()` grün mit drei Bossen.

## 16. Etappen für Claude Code

Nach jeder Etappe `tools/check.ps1` grün, Commit, kurzer Bericht, Stopp. Die Optik eines Effekts wird in derselben Etappe gebaut wie seine Mechanik (Logik und Szenen in getrennten Commits, Regel 7).

1. **Grundlage** (Abschnitt 6): mehrere Ziele, Bewegungsgrenze, Profil, Heilfaktor. Kein sichtbarer Unterschied bei Warlock und Deathknight.
2. **Boss-Gerüst + Phase 1 ohne Seele:** Configs, `SoulShepherdState`, Szene, Arena, Roster, Sprites des Bosses (8.1), Bewegung, Knochenspeer (9.1), Grabfeld (9.2), Skalierung des Schadens, Seelenkälte und Seelenbrand, leere Beute.
3. **Opferseele + Seelenhunger** (9.3, 9.9).
4. **Seelenernte** mit Ankern, Zauber, Erschöpft, beide Schwellen (9.4, 9.5).
5. **Knochengefängnis + Schildträger** inkl. Sprites 8.2 (9.6, 9.8).
6. **Phase 3:** Seelenflut (9.7), Seelen-Paar, Berserker, Abstandsregel.
7. **Abschluss:** Schaffbarkeits-Prüfung, Boss-Regeln-Fenster, Ansagen, Sounds, Debug-Tasten, Patchnotes/CHANGELOG, `01_STAND_IMPLEMENTIERT.md` aktualisieren.

**Vor dem Start lesen:** `CLAUDE.md`, `docs/migration/PATTERNS.md`, `docs/sprites.md`, `src/features/boss_arena/boss_arena.gd`, `boss_character.gd`, `fireball_weapon.gd`, `warlock_boss.gd`, `warlock_body.gd`, `deathknight_boss.gd`, `attacks/` (alle Ansichten und Shader des Warlock als Vorlage für die Optik), `src/domain/combat/warlock_boss_state.gd`, `warlock_animation.gd`, `arcane_orb_ability.gd`, `sweep_wall_ability.gd`, `rotating_beams_ability.gd` (Teleport), `hazard_zone.gd`, `area_cast.gd`, `fireball_flight.gd` (`strike_crowd`), `boss_mover.gd`, `warlock_info_builder.gd`.

## 17. Abnahmekriterien

1. „Der Seelenhirte“ steht als dritter Boss in der Auswahl mit Versuchen, Siegen und Bestzeit. Warlock und Deathknight verhalten sich wie vorher.
2. Feuerbälle treffen das erste Ziel auf ihrem Weg. Ein Schildträger vor dem Boss fängt sie ab und blitzt weiß auf.
3. Opferseele: Portal am Rand, Boss bleibt stehen, Seele schwebt an der Ruf-Linie zu ihm. Stirbt sie vorher, passiert nichts. Kommt sie an, heilt der Boss sichtbar und der Seelenhunger-Zähler steigt.
4. Bei 70 % und 40 % verschwindet der Boss, taucht in der Mitte auf, ist immun, 3 bzw. 4 Anker erscheinen mit Bändern, die Zauberleiste läuft. Ein 3 s nicht getroffener Anker heilt sichtbar voll. Volle Leiste tötet. Nach dem letzten Anker ist der Boss 6 s erschöpft und nimmt mehr Schaden.
5. Knochengefängnis: Die Figur kann nicht hinauslaufen. Freischießen und Herausblinken funktionieren beide. Der Zünder-Ring zeigt die Restzeit, der Einschlag trifft nur, wer dann noch im Kreis steht.
6. Phase 3: Seelenflut nur mit Blink ausweichbar, Opferseelen im Paar, alles schneller.
7. Kein Fehlschuss heilt den Boss.
8. Ohne Ausrüstung und mit dem Debug-Schalter „unverwundbar“: Jedes Fenster (Seele, Anker, Käfig) ist mit dem Grundschaden zu schaffen. `validate()` meldet keine Probleme.
9. Mit einem Warlock-Set aus dem Debug-Item-Geber: Die Leisten der Ziele zeigen sichtbar mehr Leben, Treffer kosten weiterhin rund ein Drittel des Lebensbalkens, Heilzahlen sind halbiert und nach einem Treffer geviertelt. Das Boss-Leben ist weiter 300.
10. Der Seelenhirte läuft, wirft, zaubert, verschwindet und erscheint, hält die Sense während der Seelenernte hoch, blitzt bei Treffern rot und fällt beim Tod um.
11. Alle Fähigkeits-Effekte sind in Godot erzeugt, es liegt kein neues Effekt-Asset im Projekt. Jeder Effekt funktioniert auch mit `use_shader = false`.
12. Jede Mechanik ist einzeln abschaltbar. Jeder Spiel- und Optikwert steht kommentiert in einer `.tres` und wirkt nach Änderung. Keine Zahl zur Optik steht im Code.
13. Boss-Regeln-Fenster erklärt alle Mechaniken und die Skalierung mit den Zahlen aus den Configs.
14. Alle Tests grün, keine Fehler oder Warnungen im Godot-Output.

## 18. Offen / später

- **Beute:** eigene Items des Seelenhirten (eigenes PRD).
- **Begrenzung der Items (Daniel, 12.11.2026):** Wie oft ein Item im aktiven Raster liegen darf, soll künftig begrenzt werden. Wie genau, ist offen. **Für diesen Boss ist nichts zu tun:** Die Skalierung liest den tatsächlichen Schaden beim Kampfstart und gilt für jede spätere Regel. Wenn die Begrenzung da ist, nur die Zahlen in Abschnitt 4 und die beiden Anteile (0,7) am dann üblichen Ausrüstungsstand nachprüfen. Bis dahin können die Bestzeiten stark vom Stapeln gleicher Items abhängen.
- Balancing nach den ersten Testläufen: Boss-Leben, Leben der Opferseele, Zauberzeiten der Ernte, Zeitlimit, die beiden Skalierungsanteile (0,7).
- Eigene Sounds, sobald passende in `SoundEffekte/_Auswahl_Spiel_Godot` gewählt sind.
- Optional: Freischaltung erst nach dem ersten Warlock-Sieg; dieselbe Skalierung später auch für den Warlock.
