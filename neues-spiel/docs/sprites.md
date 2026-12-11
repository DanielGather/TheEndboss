# Sprites

Inventur der Sprite-Sheets in `assets/charakter/wizard/` (Spielfigur und Feuerball) und `assets/boss/` (Warlock). Jedes PNG wurde geöffnet und in Einzelbilder zerlegt (Inhaltsbox je Bild, vergrößerter Kontaktbogen); die Bildzuordnung unten ist daran geprüft, nicht aus den Configs abgeschrieben.

**Gemeinsame Form aller zehn Sheets:** eine Zeile, Bilder 100×100 px nebeneinander, Bild *n* (1-basiert) liegt bei x = (*n* − 1) · 100, y = 0. Alle Figuren schauen nach **rechts**; nach links wird gespiegelt. Die Breite jedes Sheets ist ein ganzes Vielfaches von 100, kein Rest.

**Vergleich mit der Referenz:** Alle zehn Dateien sind **byte-identisch** (SHA-256) mit denen aus `TheIdle/public/assets/charakter/wizard/` und `TheIdle/public/assets/bosses/`. Damit gelten die Werte aus `wizard.config.ts`, `wizardFireball.config.ts` und `warlock.config.ts` unverändert (Anker, Skalierung, Fußversatz, Mündungspunkt, Hitbox-Radius, fps). Die Gameplay-Werte (Geschwindigkeit, Schaden, Abklingzeit) stammen nie aus den Bildern, sondern aus den Charakterwerten und den Gameplay-Configs. Hinweis: `wizard.config.ts` nennt als Ordner noch `assets/player/wizard/`, die Dateien liegen in der Referenz aber unter `public/assets/charakter/wizard/`.

## Bildzuordnung

| Datei | Bild (px) | Bilder | Inhalt der Bilder (1-basiert) | Config |
|---|---|---|---|---|
| `charakter/wizard/Wizard_Idle.png` | 600×100 | 6 | 1–6 Stehen, Atmen (Stab in der rechten Hand); Bild 3 und 4 sind ein Pixel höher | `idle`: Bilder 1–6, 6 fps, Schleife |
| `charakter/wizard/Wizard_Walk.png` | 800×100 | 8 | 1–8 Laufzyklus, Kopf wippt (Bild 4 und 8 am tiefsten) | `walk`: Bilder 1–8, 10 fps, Schleife |
| `charakter/wizard/Wizard_Cast.png` | 900×100 | 9 | 1–3 Stab hoch (Ruhe), 4 Stab zum Ausholen über dem Kopf, **5–9 Schussphase**: Stab nach vorn gestreckt (5), Funken (6, 7, 8, orange glühend), zurück (9) | `cast`: nur Bilder 5–9, 16 fps, einmal (7b) |
| `charakter/wizard/Wizard_Death.png` | 400×100 | 4 | 1–2 Stehen, 3 sinkt nach vorn, 4 liegt am Boden (Stab rechts neben dem Kopf) | `death`: Bilder 1–4, 8 fps, einmal, bleibt auf Bild 4 (7d) |
| `charakter/wizard/Wizard_Fireball.png` | 700×100 | 7 | **1–4 Flug** (Kopf rechts, Schweif links, Flackern), **5–7 Einschlag** (roter, oranger, heller Kreis wächst) | Feuerball (7b): Flug 1–4, 12 fps, Schleife; Einschlag 5–7, 14 fps, einmal |
| `boss/Warlock_Walk.png` | 800×100 | 8 | 1–8 Laufzyklus | `walk`: 8 Bilder, 10 fps (7c) |
| `boss/Warlock_Attack02.png` | 600×100 | 6 | 1–2 Ruhe, 3–5 Stabkugel glüht auf (Bild 4 mit den meisten Funken, „Freisetzung“), 6 zurück | `cast`: 6 Bilder, 12 fps; `release_frame` 4 (7c) |
| `boss/Warlock_Attack02_Effect.png` | 900×100 | 9 | 1 dünne Linie (1 px breit), **2 Wellenlinie** (3 px breit, Inhalt x 48–51, y 8–58), **3 Feuersäule Warnring**, **4–7 Feuersäule im Schaden**, **8–9 Ausklingen** | Seit dem Umbau des Warlock (Arkankugel, Feuerwand, Strahlenkreuz) nicht mehr referenziert; früher Welle: Bild 2 mit Rechteck (48, 8, 3, 50); Säule: Warnung `[3]`, Schaden `[4, 5, 6, 7]`, Ausklingen `[8, 9]` (7c) |
| `boss/Warlock_Hurt.png` | 400×100 | 4 | 1–4 gleiche Silhouette (317 Pixel), Bild 2 rot übermalt (Treffer-Blitz) | `hurt`: 4 Bilder, 14 fps, 600 ms Mindestabstand (7c) |
| `boss/Warlock_Death.png` | 1100×100 | 11 | 1–7 Zusammenbruch (5 dunkel, 6 zerfasert, 7 Fetzen), **8 Stern**, **9 senkrechte Nadel** (= Geschoss), 10 Funken, 11 leer | `death`: Bilder 1–7; Bild 9 (Nadel) wird seit dem Umbau des Warlock nicht mehr benutzt (früher Geschoss, Drehpunkt (49,5; 48), Drehung +90°); die Zusammenbruch-Bilder 1–7 benutzt die Referenz nicht (`files.death`: „nur ein Frame daraus wird genutzt“) |

## Startwerte aus der Referenz (Quell-px, vor Skalierung)

Nachjustiert wird später mit dem Debug-Overlay (Taste H im Debug-Build); die Werte stehen in den `.tres` unter `src/config/`, nie im Code.

| Wert | Spielfigur | Warlock (7c) | Feuerball (7b) |
|---|---|---|---|
| Frame-Größe | 100 | 100 | 100 |
| Skalierung | 3 | 5 | Flug 3, Einschlag 3 |
| Anker (Körpermitte; dort sitzt die Position der Logik) | (50, 48) | (50, 46) | Drehpunkt des Flugkopfs (55, 51) |
| Inhaltsbox der Bilder (Probe) | x 43–60, y 38–59 | x 40–61, y 33–59 | Flug x 38–62, y 44–59 |
| Fußversatz (Anker → Füße) | 9 | – | – |
| Mündungspunkt (Stabspitze relativ zum Anker, wird mitgespiegelt) | (24, 3) | – | – |
| Hitbox (Kreis) | Radius 6, Versatz (0, 0) | Radius 11, Versatz (0, 0) | `null` (aus der Feuerball-Config) |
| Blickrichtungs-Totzone beim Schuss | 4 | – | – |
| Laufschwelle (px/s) | 5 | – | – |

Probe: Der Anker (50, 48) liegt in der Mitte der Inhaltsbox des Wizards (x 51,5; y 48,5), der Fußversatz 9 trifft die Unterkante (y 57 bis 58), und der Mündungspunkt (24, 3) liegt bei Cast-Bild 5 an der Stabspitze (Inhaltsbox bis x 72, Stab bei y 51). Beim Warlock liegt der Anker (50, 46) in der Mitte der Inhaltsbox (x 50,5; y 46); Hitbox-Radius 11 passt zur Figur (rund 21×24 Pixel). Das Geschoss-Bild 9 hat seine Inhaltsmitte genau bei (49,5; 48).

## Cast-Animation

Der Plan der Referenz nutzt vom Cast-Sheet nur die Schussphase (Bilder 5–9). Für das volle Ausholen (Bilder 1–9) würden `cast.frames` und `release_frame` in der Config angepasst (Referenz: `releaseFrame` 6, `syncProjectileToReleaseFrame` true); das ist ein Wert, kein Code.

## Gegner des Dungeons (`assets/enemies/`, Phase 8a)

Kopiert aus `TheIdle/public/assets/enemies/` (byte-identisch, SHA-Vergleich beim Kopieren), dazu `assets/exp_orb/` (zwei einzelne Bilder, kein Sheet). Dieselbe Form wie oben: eine Zeile, Bilder 100×100 px, die Figur schaut nach rechts.

**Geprüft in Phase 8b mit Kontaktbögen** (je Gegner ein Bogen, je Clip zwei Zeilen: die Bilder in der Reihenfolge der echten `.tres`, darunter um den Anker gespiegelt; eingezeichnet Anker, Hitbox-Kreis, Inhaltsbox und beim Magier der Fußversatz; dazu die Inhaltsbox jedes Bildes als Zahl). Ergebnis: **Alle Werte der Configs passen, keine Korrektur nötig.**

- **Skelett** (`skeleton_melee`): Walk 1–8 gleichmäßiger Schritt; Angriff 1 Ruhe, 2–3 Ausholen, **4–5 Hiebbogen** (Inhalt bis x 79), 6–7 zurück: `attack_hit_frame` 4 trifft den Beginn des Bogens. Tod 1 stehend, 2 Schwert fällt, 3–4 liegt. Anker (50, 57) = Mitte des Körpers an der Unterkante der Füße (Inhalt y bis 56); Hitbox Radius 8 um (50, 50) deckt Schädel und Rumpf.
- **Skelett-Schütze** (`goblin_ranged`): Angriff 1–3 Spannen, 4–6 Zielen mit aufgelegtem Pfeil, **7 Abschuss** (Pfeil und Blitz bis x 76), 8–9 zurück: `release_frame` 7 passt. Die Mündung Anker (50, 58) + (10, −8) = (60, 50) liegt genau auf der Pfeilzeile in Bild 7 (y 50, ab x 60). Der Pfeil-Ausschnitt (41, 47, 20, 7) ist genau die Inhaltsbox von `Archer_Arrow.png`.
- **Kultist „Ghostfire“** (`cultist_mage`): Flammenschädel, Flamme nach oben. Vorwarnung 1–3 Flamme wächst, **Aktivphase 4–5 Rückstoß nach links** (Inhalt x 34–56: Er feuert nach rechts), Rückstoß 6 noch weiter links, 7 zurück in die Grundpose; Tod 1–3 Flamme erlischt, 4–6 der Schädel fällt (unter den Anker, gewollt). Anker (52, 45) = Schädelmitte (Inhalt x 46–59), Fußversatz 6 = Unterkante des Schädels. Strahl: Bild 1 dünne Linie (Zeile 42), Bild 2 Bogen (x 0–14, y 32–54) und Körper (Zeilen 41–43), Bild 3 nur die Linie ohne Bogen; die Ausschnitte der Config treffen das pixelgenau.

Der Bogen entsteht mit einem Hilfsskript (Python mit PIL, nicht im Repository), das die Werte über ein Godot-Skript aus den echten `.tres` liest.

| Datei | Bild (px) | Bilder | Config |
|---|---|---|---|
| `enemies/skeleton_melee/Skeleton_Walk.png` | 800×100 | 8 | `walk`: Bilder 1–8, 10 fps, Schleife |
| `enemies/skeleton_melee/Skeleton_Attack02.png` | 700×100 | 7 | `attack`: Bilder 1–7, 12 fps, einmal; Schlag bei Bild 4 (`Skeleton_Attack01.png` fehlt auch in der Referenz) |
| `enemies/skeleton_melee/Skeleton_Death.png` | 400×100 | 4 | `death`: Bilder 1–4, 10 fps, einmal |
| `enemies/skeleton_archer/Archer_Walk.png` | 800×100 | 8 | `walk`: Bilder 1–8, 10 fps, Schleife |
| `enemies/skeleton_archer/Archer_Attack.png` | 900×100 | 9 | `attack`: Bilder 1–9, 12 fps, einmal; Pfeil bei Bild 7 |
| `enemies/skeleton_archer/Archer_Death.png` | 400×100 | 4 | `death`: Bilder 1–4, 10 fps, einmal |
| `enemies/skeleton_archer/Archer_Arrow.png` | 100×100 | 1 | Standbild des Pfeils, Ausschnitt (41, 47, 20, 7) |
| `enemies/ghostfire_mage/Ghostfire_Flying.png` | 600×100 | 6 | `walk` (Schweben): Bilder 1–6, 8 fps, Schleife |
| `enemies/ghostfire_mage/Ghostfire_Cast.png` | 700×100 | 7 | Vorwarnung 1–3 (8 fps), Aktivphase 4–5 (10 fps), Rückstoß 6–7 (10 fps), je einmal |
| `enemies/ghostfire_mage/Ghostfire_Death.png` | 600×100 | 6 | `death`: Bilder 1–6, 10 fps, einmal |
| `enemies/ghostfire_mage/Ghostfire_Beam.png` | 300×100 | 3 | Strahl: Bild 1 Vorwarnung, 2 aktiv, 3 Verblassen |
| `exp_orb/glowing-green-experience-orb-icon-8e5f.png` | 32×32 | 1 | EXP-Orb (Standard der `DungeonConfig`) |
| `exp_orb/mystic-fruit_32px.png` | 36×36 | 1 | Alternative für den EXP-Orb (Frucht) |
## Seelenhirte und Schildträger (Boss 3, `assets/boss/soul_shepherd/` und `assets/enemies/shield_bearer/`)

Kopiert am 12.11.2026 aus dem Pack „Tiny RPG Character Asset Pack 02" (Variante **ohne Schatten**), demselben Pack wie Warlock und Ghostfire. Dieselbe Form wie oben: eine Zeile, Bilder 100×100 px, die Figur schaut nach rechts. Alle zwölf Dateien wurden nach dem Kopieren geprüft (Höhe 100, Breite ein ganzes Vielfaches von 100, Bildzahl wie unten). Verwendung und Clips: `docs/PRD_Boss3_Seelenhirte.md`, Abschnitt 8.

**Nachgemessen (Idle, Bild 1), maßgeblich für Anker und Hitbox:**

- **Seelenhirte** (`Demoness_A`, Kapuzenfigur mit Sense): dichte Spalten x 42–59, dichte Zeilen y 33–56 → Anker **(50, 45)**, Hitbox Radius 11, Skalierung 5. Die Inhaltsbox des Bildes (38, 32, 72, 58) enthält die Sense und taugt nicht als Anker; die Sense zählt auch nicht zur Hitbox. Die roten Hiebbögen in Attack01 und Attack03 sind Zier an der Figur, kein Fähigkeitseffekt.
- **Schildträger** (`Black Knight_B`, Ritter mit Turmschild): dichte Spalten x 41–58, dichte Zeilen y 37–56 → Anker **(50, 47)**, Hitbox Radius 7,5, Skalierung 4. Das weiße Aufblitzen des Schilds in `Block` Bild 2 liegt bei x 44–53 (Mitte 48,5), der Schild sitzt also praktisch in der Figurenmitte: Die Spiegelung ist unkritisch, die Figur wird einfach zum Spieler gedreht.

| Datei | Bild (px) | Bilder | Clip |
|---|---|---|---|
| `boss/soul_shepherd/Demoness_A_Idle.png` | 600×100 | 6 | `idle`: Bilder 1–6, 6 fps, Schleife |
| `boss/soul_shepherd/Demoness_A_Walk.png` | 800×100 | 8 | `walk`: Bilder 1–8, 10 fps, Schleife |
| `boss/soul_shepherd/Demoness_A_Attack01.png` | 900×100 | 9 | `throw`: Bilder 1–9, 14 fps, einmal, `release_frame` 6 (Knochenspeer) |
| `boss/soul_shepherd/Demoness_A_Attack02.png` | 1500×100 | 15 | `cast`: Bilder 1–15, 12 fps, einmal, `release_frame` 12; `channel`: Bilder 9–11, 6 fps, Schleife |
| `boss/soul_shepherd/Demoness_A_Attack03.png` | 1600×100 | 16 | `teleport_out`: Bilder 3–8; `teleport_in`: Bilder 9–11, je 14 fps, einmal |
| `boss/soul_shepherd/Demoness_A_Hurt.png` | 400×100 | 4 | `hurt`: Bilder 1–4, 14 fps, Mindestabstand 600 ms |
| `boss/soul_shepherd/Demoness_A_Death.png` | 400×100 | 4 | `death`: Bilder 1–4, 6 fps, einmal, bleibt auf Bild 4 |
| `enemies/shield_bearer/Black Knight_B_Idle.png` | 600×100 | 6 | `idle`: Bilder 1–6, 6 fps, Schleife |
| `enemies/shield_bearer/Black Knight_B_Walk.png` | 800×100 | 8 | `walk`: Bilder 1–8, 10 fps, Schleife |
| `enemies/shield_bearer/Black Knight_B_Block.png` | 400×100 | 4 | `block`: Bilder 1–4, 16 fps, einmal (Bild 2 Schild blitzt weiß) |
| `enemies/shield_bearer/Black Knight_B_Hurt.png` | 400×100 | 4 | optional, `block` übernimmt die Trefferrückmeldung |
| `enemies/shield_bearer/Black Knight_B_Death.png` | 400×100 | 4 | `death`: Bilder 1–4, 8 fps, einmal, danach ausblenden |

Die Opferseele desselben Bosses nutzt die vorhandenen Ghostfire-Sheets aus `assets/enemies/ghostfire_mage/`, türkis getönt über `modulate`.

## Der Archivar (Boss 4, `assets/boss/archivist/`)

Eigene Grafik, kein fremdes Pack: Daniel hat die Sheets aus `tools/archivist_art/archivar_generator.py` erzeugt. Dieselbe Form wie oben: eine Zeile, Bilder 100×100 px, die Figur schaut nach rechts. Anker **(50, 40)**, Skalierung 3, Hitbox Radius 33 um Anker + (0, 12) Einheiten. Mündung des Runengeschosses (+18, −5) px, Zeichen über dem Kopf (+5, −44) px vom Anker. Clips: `docs/PRD_Boss4_Archivar.md`, Abschnitt 8.1. `Archivar.png` (1200×700) ist die Übersicht aller Reihen und wird im Spiel nicht benutzt. Das Tileset (`arena/`, 48 px je Kachel) ist ab Etappe 2 an der Reihe; Beschreibung: `docs/reference/archivist/LIESMICH_Arena_Tileset.md`.

| Datei | Bild (px) | Bilder | Clip |
|---|---|---|---|
| `boss/archivist/Archivar_Idle.png` | 600×100 | 6 | `idle`: Bilder 1–6, 6 fps, Schleife |
| `boss/archivist/Archivar_Walk.png` | 800×100 | 8 | `walk`: Bilder 1–8, 10 fps, Schleife |
| `boss/archivist/Archivar_Attack01.png` | 1000×100 | 10 | `attack01`: Bilder 1–10, 14 fps, einmal, `release_frame` 7; `rune_hold`: Bild 4, gehalten |
| `boss/archivist/Archivar_Attack02.png` | 1200×100 | 12 | `attack02`: 1–5, 12 fps, einmal; `channel`: 6–9, 8 fps, Schleife; `attack02_end`: 10–12, 12 fps, einmal |
| `boss/archivist/Archivar_Attack03.png` | 800×100 | 8 | `shield_up`: 1–4, 4 fps, einmal; `shield_loop`: 5–8, 8 fps, Schleife |
| `boss/archivist/Archivar_Hurt.png` | 400×100 | 4 | `hurt`: Bilder 1–4, 14 fps, Mindestabstand 600 ms |
| `boss/archivist/Archivar_Death.png` | 1000×100 | 10 | `death`: Bilder 1–10, 8 fps, einmal, bleibt auf Bild 10 |

## Magnet (`assets/items/magnet_24x24.png`, PRD_Magnet_Pickup)

Von Daniel abgelegt am 19.11.2026. Ein Einzelbild, kein Sheet: roter Hufeisenmagnet mit grauen Polen, schräg nach links unten geöffnet. Geprüft: 24 × 24 px, RGBA, Inhalt x 1–22, y 1–22 (1 px Rand ringsum). Gezeichnet wie ein Item-Drop: `MagnetPickupConfig.texture`, Skalierung 1,5 (36 px in der Welt), Filter Nearest über die Wurzel der Dungeon-Welt. Darunter liegt ein Leuchtkreis aus einem Verlauf im Code (kein Bild), Radius 26.

| Datei | Bild (px) | Bilder | Config |
|---|---|---|---|
| `items/magnet_24x24.png` | 24×24 | 1 | `DungeonConfig.magnet.texture`, `sprite_scale` 1,5 |

## Runentafel (`assets/items/rune_tablet.png`, PRD_Zauber2_Ausloeser_Runenwoerter 6.2, Etappe 15)

Selbst erzeugt mit `tools/material_art/rune_tablet_icon.py` (Formen in Python, keine fremde Vorlage), im Stil von `black_ember.png`: Steintafel mit abgerundetem Kopf, Messingrand und fünf blau leuchtenden Runenzeichen in drei Reihen. Neu erzeugen: `python tools/material_art/rune_tablet_icon.py assets/items/rune_tablet.png`.

| Datei | Bild (px) | Bilder | Config |
|---|---|---|---|
| `items/rune_tablet.png` | 24×24 | 1 | `ItemIconConfig`, Eintrag `material-rune-tablet` (`texture`) |

## Boss-Ressourcen (`assets/items/hell_spark.png`, `frost_seal.png`, `bound_soul.png`, `forbidden_page.png`, PRD Boss-Ressourcen und Unikate 4, Item-Umbau Teil 3, Etappe 1)

Selbst erzeugt mit `tools/material_art/boss_resource_icons.py` (Formen in Python, keine fremde Vorlage), im Stil von `black_ember.png`, je in der Akzentfarbe des Bosses: Höllenfunke (violetter Stern-Funke mit weißem Kern), Frostsiegel (eisblaue Münze mit gezacktem Rand und Frostkristall), Gebundene Seele (grüne Seelenflamme mit Eisenkette), Verbotene Seite (vergilbte Seite mit Tintenzeilen und glühendem Goldsiegel). Neu erzeugen: `python tools/material_art/boss_resource_icons.py assets/items`.

| Datei | Bild (px) | Bilder | Config |
|---|---|---|---|
| `items/hell_spark.png` | 24×24 | 1 | `ItemIconConfig`, Eintrag `material-hell-spark` (`texture`) |
| `items/frost_seal.png` | 24×24 | 1 | `ItemIconConfig`, Eintrag `material-frost-seal` (`texture`) |
| `items/bound_soul.png` | 24×24 | 1 | `ItemIconConfig`, Eintrag `material-bound-soul` (`texture`) |
| `items/forbidden_page.png` | 24×24 | 1 | `ItemIconConfig`, Eintrag `material-forbidden-page` (`texture`) |

## Schatz-Goblin (`assets/enemies/loot_goblin/`, PRD_Beute_Fortschrittskette 12)

Von Daniel abgelegt am 19.11.2026: aus dem Pack „Tiny RPG Character Asset Pack 01 v2.0 – Full 22 Characters“, Figur Orc, Hautfarbe per Paletten-Tausch von Grün auf Gold umgefärbt (sonst Pixel für Pixel unverändert). Form wie oben: eine Zeile, Bilder 100 × 100 px, die Figur schaut nach rechts. Ohne Hurt-Animation. Die Clips baut das Projekt aus den Sheets (`TreasureGoblinSpriteDef`); die `SpriteFrames` aus dem Drive werden nicht gebraucht. `scale` 3,45 (15 % größer als das Skelett), Hitbox wie beim Skelett (Radius 7).

| Datei | Bild (px) | Bilder | Config |
|---|---|---|---|
| `enemies/loot_goblin/loot_goblin_walk.png` | 800×100 | 8 | `walk`: Bilder 1–8, 10 fps, Schleife (Flucht) |
| `enemies/loot_goblin/loot_goblin_idle.png` | 600×100 | 6 | `idle`: Bilder 1–6, 8 fps, Schleife (Spotten beim Erscheinen) |
| `enemies/loot_goblin/loot_goblin_death.png` | 400×100 | 4 | `death`: Bilder 1–4, 10 fps, einmal |

## Schatztruhe (`assets/items/schatztruhe.png`, PRD_Beute_Fortschrittskette 8.1b)

Von Daniel abgelegt. Ein Einzelbild 1254 × 1254 px, RGBA, Pixel-Art-Stil. Das PRD nennt als Inhalt x 41–1222, y 152–1183; das ist ein fast durchsichtiger Schein (Alpha unter 32) rund um die Truhe. Die sichtbare Truhe liegt bei x 280–975, y 306–949. Alle Stufen nutzen dasselbe Bild, die Stufe zeigt das Leuchten.

- **Im Feld:** `schatztruhe_64.png`, verkleinerte Kopie (auf die sichtbare Truhe zugeschnitten, 64 × 59 px, Lanczos), angezeigt auf 44 px Höhe (`ChestPickupConfig.display_size_px`). Filter Nearest wie die übrige Welt: Verglichen mit Linear mit Mipmaps bleibt sie scharf wie die 24-px-Item-Symbole daneben, Linear wirkte daneben weich.
- **Im Ergebnisfenster:** das Original als Ausschnitt (`AtlasTexture`, Region 280, 306, 696 × 644) auf 128 px (`ChestRevealConfig.image_size_px`); ohne Ausschnitt wäre die Truhe nur etwa halb so groß wie eingestellt.

| Datei | Bild (px) | Bilder | Config |
|---|---|---|---|
| `items/schatztruhe.png` | 1254×1254 | 1 | `ChestRevealConfig.texture` (Ausschnitt) |
| `items/schatztruhe_64.png` | 64×59 | 1 | `ChestPickupConfig.texture`, 44 px hoch |

## Seuchen-Ghul (`assets/enemies/ghoul_elite/`, Spucker)

Drei Sheets mit je 8 Bildern à 300×300 px, `scale` 2, Anker (150, 200), Filter Nearest (`smooth_filter` aus). Config: `src/config/dungeon/plague_ghoul_sprite.tres` (`SpitterSpriteDef`).

| Datei | Clip | Hinweis |
|---|---|---|
| `ghoul_elite_walk_gk.png` | `walk`, Schleife | |
| `ghoul_elite_cast_gk.png` | `cast`, einmal | Bilder 2–4 Ausholen, Bild 5 Spucken (`release_frame` 5), 7–8 Zurück |
| `ghoul_elite_death_gk.png` | `death`, einmal | |

Maul im Spuckbild: `mouth_offset_px` (28, −41) vom Anker, x beim Blick nach links gespiegelt. Hitbox Radius 28, Versatz (0, −45). Klumpen, Spritzer und Pfütze sind keine Bilder, sondern gezeichnet (`SlimeView`, Werte in `SlimeVisualConfig`).

## Friedhof-Karte (`assets/maps/graveyard/`, PRD_Dungeon2_Friedhof)

Selbst erzeugt mit `tools/graveyard_art/generate_graveyard_art.py` (Python, numpy, Pillow; Aufruf ohne Argumente schreibt alle Bilder neu und gibt die Fußpunkte aus). Pixel-Art wie die Figuren: in Weltgröße gezeichnet, dann auf ein Drittel verkleinert, auf eine kleine Palette reduziert (Boden 28, je Deko 16 Farben), harte Kontur und mit Nearest dreifach vergrößert. Ein Kunstpixel = 3 Weltpixel (Maßstab der Figuren); Deko ohne eigene Skalierung (`scale` 1), Filter Nearest (`InfiniteMapDef.smooth_filter` aus).

| Datei | Bild (px) | Config |
|---|---|---|
| `graveyard_ground.png` | 768×2304 (8×24 Kacheln à 96 px = 32 Kunstpixel) | `graveyard_tile_set.tres`; Zeilen 0–7 periodisches Grundmuster 8×8, Zeilen 8–23 zwei Varianten-Blöcke (`InfiniteMapDef.variant_count` 3 = Grundmuster + 2) |
| `grave_*.png`, `barrel*.png`, `crate.png`, `dead_tree*.png`, `candles.png` | Einzelbilder, Fußpunkt je Bild in `MapDecorationDef.anchor_px` | `graveyard_map.tres`, stehend (`upright`, Tiefe nach Fußpunkt) |
| `grass_tuft*.png`, `leaf_pile.png`, `skull_bones.png`, `mushrooms.png`, `patch_*.png`, `puddle.png` | Einzelbilder | `graveyard_map.tres`, flach (unter allen Figuren) |

## Kartenbilder der Blitz- und Frost-Formen und Wegmarken (`assets/upgrade_cards/`, PRD Karten, Builds und Entwicklungen, Etappen A8 und B3)

Selbst erzeugt mit `tools/card_art/generate_card_art.py` (Python, numpy, Pillow; Aufruf ohne Argumente schreibt alle neun Bilder neu). Hochformat 1024×1536 px wie die vorhandenen Kartenbilder: leuchtende Linien auf dunklem Grund. Das obere Drittel bleibt dunkel, weil dort auf der Karte Name, Stärke und Beschreibung stehen; alles Helle liegt darunter. Vorläufig, bis Daniel eigene Bilder hat.

| Datei | Inhalt | Config |
|---|---|---|
| `donnerwelle.png` | gewölbte Blitzfronten | `form_variant_lightning.tres`: Welle und ihre Wandlungen |
| `statikfeld.png` | knisternder Ring aus Blitzbögen | `form_variant_lightning.tres`: Mantel und seine Wandlungen |
| `gewitterwolke.png` | Wolke mit Blitzen nach unten | `form_variant_lightning.tres`: Schauer, seine Wandlungen, Gewittersturm, Donnerbeben, Weltengewitter |
| `eiswelle.png` | Bögen aus Eiszacken | `form_variant_frost.tres`: Welle und ihre Wandlungen |
| `eismantel.png` | Kranz aus Eiszacken mit Eiskristallen | `form_variant_frost.tres`: Mantel und seine Wandlungen |
| `hagelsturm.png` | kalte Wolke, fallende Hagelbrocken, Scherben | `form_variant_frost.tres`: Schauer, seine Wandlungen, Eissturm, Gletscherbeben, Weltenwinter |
| `wegmarke_pfad.png` | goldener Weg mit Wegsteinen | `waypoint_config.tres`: alle Pfade |
| `wegmarke_schluesselstein.png` | Steinbogen mit leuchtendem Schlussstein | `waypoint_config.tres`: alle Schlüsselsteine |
| `wegmarke_pakt.png` | roter Siegelkreis mit siebenzackigem Stern | `waypoint_config.tres`: alle Pakte |
