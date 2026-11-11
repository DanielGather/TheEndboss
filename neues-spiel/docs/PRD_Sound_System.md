# PRD: Sound-System (Audio-Service, Kanäle, Lautstärke, Zuordnung der Sound-Auswahl)

**Stand:** 10.11.2026 · Engine: Godot 4.7.2, GDScript · Gilt zusammen mit `00_PROJEKT_KONTEXT_TECHNIK.md`, `01_STAND_IMPLEMENTIERT.md` und den Coding Rules in `CLAUDE.md`.
**Gehört zu:** Phase 9 (Effekte/Politur), Teil „Sound“; die Lautstärkeregler sind der erste Baustein des Einstellungen-Menüs aus Phase 10.

---

## Umfang dieser Umsetzung (Entscheidung 10.11.2026) – WICHTIG für Claude Code

**Nur vorbereiten, keine neuen Sounds einbauen.** Gebaut wird das komplette Gerüst: Busse, Ereignis-Liste, Config, Stimmen-Begrenzung, Audio-Service, Speichern der Lautstärken, Einstellungen-Fenster und die `AudioService.play(...)`-/`set_ambience(...)`-Aufrufe an allen Stellen aus Abschnitt 4.

- In `audio_config.tres` bekommt **nur `LEVEL_UP`** eine Datei (`level_up.wav`, wie heute). Alle anderen Ereignisse und alle Ambiente-Szenen bleiben **ohne Datei** und damit still.
- **Keine** Dateien aus `SoundEffekte/` nach `assets/audio/` kopieren (außer dem Verschieben von `level_up.wav`, Abschnitt 5).
- Abschnitt 6 ist **Anhang für später**: Er wird jetzt nicht umgesetzt, sondern beschreibt, was Daniel später in der Config einträgt.
- Ziel: Ein neuer Sound ist danach **nur noch ein Eintrag in `audio_config.tres`** (Datei ziehen, Ereignis wählen), ohne Code.

---

## 0. Ausgangslage – WICHTIG für Claude Code

- Im Spiel gibt es genau **einen** eingebauten Sound: Level-up im Dungeon. `LevelUpOverlay` hat dafür zwei eigene `AudioStreamPlayer` (`%LevelUpSoundPlayer`, `%LegendarySoundPlayer`), die Streams kommen aus `DungeonUiConfig.level_up_sound` (gesetzt auf `res://assets/audio/level_up.wav`) und `UpgradePoolConfig.legendary_sound` (**in keiner `.tres` gesetzt**, spielt also nie).
- Es gibt **keine Audio-Busse** (kein `default_bus_layout.tres`), **keinen Audio-Manager**, **keine Lautstärke-Einstellung**.
- Daniel hat eine Sound-Auswahl angelegt: `SoundEffekte/_Auswahl_Spiel_Godot/` (spieltaugliche Kopien, 34 Dateien, Loops als OGG) und `SoundEffekte/_Auswahl_Spiel/` (WAV-Rohdateien). Der Ordner `SoundEffekte/` ist per `.gitignore` und `.gdignore` **aus Git und Godot-Import ausgeschlossen** und bleibt das auch. Er ist nur die Quelle.
- Es gibt schon eine Einstellungs-Schnittstelle außerhalb des Spielstands: `SettingsRepository` (abstrakt) / `LocalSettingsRepository` (Adapter), bisher nur für die zuletzt gesehene Patchnotes-Version. Lautstärken gehören dorthin (gehören dem Gerät, nicht dem Charakter; „Fortschritt zurücksetzen“ darf sie nicht berühren).

**Vor dem Start lesen:** `level_up_overlay.gd/.tscn`, `settings_repository.gd`, `local_settings_repository.gd`, `main.gd` (wie das Settings-Repository erzeugt wird), Pausenmenüs in `boss_arena.gd/.tscn` und `dungeon_world.gd/.tscn`, `feature_flags.gd`, `docs/migration/PATTERNS.md`.

---

## 1. Ziel

1. Ein **zentraler Audio-Service**: Spielcode sagt nur noch „Ereignis X ist passiert“ (`AudioService.play(SoundEvent.Id.FIREBALL_CAST)`), welche Datei, wie laut, auf welchem Kanal, wie oft gleichzeitig – das steht alles in einer Config.
2. **Vier Kanäle** (Audio-Busse) mit eigener Lautstärke: Gesamt, Ambiente/Musik, Effekte, Oberfläche.
3. **Lautstärkeregler** im Spiel (neues Fenster „Einstellungen“), gespeichert pro Gerät.
4. **Ambiente-Loops** je Bildschirm (Dungeon, Boss, Juwelier, Werkstatt) mit Ein-/Ausblenden – Technik fertig, Dateien kommen später.
5. **Schutz vor Lärm-Brei** im Dungeon (bis zu 5.000 Gegner): Begrenzung gleichzeitiger Stimmen pro Ereignis und insgesamt, Mindestabstand, Tonhöhen-Variation.
6. Alle Aufrufstellen im Spiel sind vorhanden, aber still, bis Daniel in der Config eine Datei einträgt. Die Zuordnung seiner Sound-Auswahl (Abschnitt 6) ist nur ein Vorschlag für später.

**Nicht in diesem PRD:** echte Musikstücke (es gibt bisher nur Ambiente), räumlicher/positionsabhängiger Ton, Sounds für noch nicht existierende Inhalte (Eis-Zauber, Schwert-Gegner), Pause bei Fokusverlust (Phase 10), die übrigen Einstellungen (Grafik, Tastenbelegung).

---

## 2. Aufbau

### 2.1 Audio-Busse – `res://default_bus_layout.tres`

| Bus | Name im Code | Sendet an | Inhalt |
|---|---|---|---|
| Master | `Master` | – | alles |
| Ambiente | `Ambience` | Master | Loops je Bildschirm (später auch Musik) |
| Effekte | `Sfx` | Master | Kampf, Zauber, Treffer, Gegner, Boss, Spieler, Herstellen |
| Oberfläche | `Ui` | Master | Knöpfe, Fenster, Inventar |

- Bus-Namen nicht als Strings im Spielcode: Enum `AudioBus.Id { MASTER, AMBIENCE, SFX, UI }` mit einer Zuordnung zum Bus-Namen an **einer** Stelle (`AudioBus.bus_name(id)`).
- Auf `Master` ein `AudioEffectLimiter` (bzw. `AudioEffectHardLimiter`), damit viele gleichzeitige Treffer nicht übersteuern. Schwellwert in der Config? Nein – Bus-Effekte stehen im Bus-Layout (`.tres`, im Editor einstellbar); das zählt als Config.

### 2.2 Ereignisse – `src/domain/audio/sound_event.gd`

`class_name SoundEvent`, Enum `Id` (Regel 4). Startumfang:

| Gruppe | Ereignisse |
|---|---|
| Oberfläche | `UI_CONFIRM`, `UI_DENY`, `UI_POP` (Fenster auf/zu, Karte gewählt), `UI_INVENTORY_OPEN`, `UI_ITEM_PLACED`, `UI_ITEM_DESTROYED` |
| Herstellen | `CRAFT_DONE`, `CRAFT_QUALITY_HIGH` (Erlesen/Meisterwerk), `CRAFT_MASTERPIECE_ART` (Kunstwerk), `CRAFT_LEVEL_UP` (Berufs-Level) |
| Spieler | `FIREBALL_CAST`, `BLINK`, `PLAYER_HURT`, `PLAYER_HEALED` (Phönix, Funkenschild-Ladung leer o. ä. – siehe Tabelle), `PLAYER_DEATH`, `PLAYER_REVIVED` |
| Dungeon | `ENEMY_HIT`, `ENEMY_DEATH`, `ELITE_DEATH`, `MAGE_BEAM_CHARGE`, `LEVEL_UP`, `LEGENDARY_CARD`, `RUN_WON`, `LOOT_COLLECTED` |
| Boss | `BOSS_APPEAR`, `BOSS_HIT`, `BOSS_CAST`, `BOSS_ENRAGE`, `BOSS_BEAMS_CHARGE`, `BOSS_WALL_WARNING`, `BOSS_DEFEATED` |

Ein Ereignis ohne zugeordnete Datei ist **erlaubt** und spielt einfach nichts (so kann das Enum vorausgehen, ohne dass die Config lügt). `validate()` meldet das nicht als Fehler.

### 2.3 Config – `src/config/audio/`

**`SoundEventDef`** (`sound_event_def.gd`, Resource) – ein Eintrag je Ereignis:

| Feld | Typ | Standard | Bedeutung |
|---|---|---|---|
| `event` | `SoundEvent.Id` | – | welches Ereignis |
| `streams` | `Array[AudioStream]` | `[]` | eine oder mehrere Varianten; gewählt wird zufällig, nie zweimal dieselbe hintereinander (wenn ≥ 2) |
| `bus` | `AudioBus.Id` | `SFX` | Kanal |
| `volume_db` | `float` | `0.0` | Grundlautstärke dieses Ereignisses |
| `pitch_min` / `pitch_max` | `float` | `1.0` / `1.0` | zufällige Tonhöhe je Abspielen (z. B. 0,92–1,08 gegen Gleichklang) |
| `max_voices` | `int` | `4` | wie viele Instanzen dieses Ereignisses gleichzeitig klingen dürfen |
| `min_interval_ms` | `int` | `0` | Mindestabstand zwischen zwei Starts dieses Ereignisses |
| `priority` | `int` | `0` | bei vollem globalen Stimmen-Limit verdrängt höhere Priorität die älteste niedrigere |
| `when_full` | Enum `{ SKIP, STEAL_OLDEST }` | `SKIP` | Verhalten, wenn `max_voices` erreicht |
| `max_length_ms` | `int` | `0` | 0 = ganze Datei; sonst nach dieser Zeit mit `fade_out_ms` ausblenden (für zu lange Rohdateien, siehe 6.3) |
| `fade_out_ms` | `int` | `80` | Ausblendzeit bei Abbruch/`max_length_ms` |

**`AmbienceDef`** (`ambience_def.gd`): `scene` (Enum `AmbienceScene.Id { NONE, WORKSHOP, JEWELER, DUNGEON, BOSS_WARLOCK, BOSS_DEATHKNIGHT }`), `stream` (`AudioStream`, Loop im Import), `volume_db`, `fade_in_ms`, `fade_out_ms`, `crossfade` (`bool`).

**`AudioConfig`** (`audio_config.gd` + `audio_config.tres`) bündelt:
- `@export_group("Allgemein")`: `enabled: bool` (Hauptschalter, aus = Service spielt nichts, Spiel läuft normal), `global_max_voices: int = 24`, `pool_size: int = 32`.
- `@export_group("Ereignisse")`: `events: Array[SoundEventDef]`.
- `@export_group("Ambiente")`: `ambiences: Array[AmbienceDef]`, `pause_ambience_volume_db: float = -8.0` (Ambiente im Pausenmenü leiser statt aus).
- `@export_group("Standard-Lautstärken")`: `default_master`, `default_ambience`, `default_sfx`, `default_ui` (je `float` 0–1 linear; Vorschlag 0,8 / 0,6 / 0,8 / 0,7).
- `validate()`: kein Ereignis doppelt, `pitch_min ≤ pitch_max`, beide > 0, `max_voices ≥ 1`, Intervalle/Längen ≥ 0, `global_max_voices ≤ pool_size`, Standard-Lautstärken in [0, 1], jede `AmbienceScene` höchstens einmal. Fehlertexte deutsch, mit Feldname und Wert (wie in den übrigen Configs).
- Test, der `audio_config.tres` lädt und `validate()` leer erwartet (Regel 8).

Jedes `@export` bekommt einen `##`-Kommentar.

### 2.4 Entscheidung – `src/domain/audio/` (Regel 5, rein, testbar)

**`VoiceLimiter`** (`voice_limiter.gd`, `RefCounted`): hält pro Ereignis die laufenden Stimmen (Start-Zeitpunkt, Priorität, Stimmen-ID) und den letzten Start.

```gdscript
## Entscheidet, ob ein Ereignis jetzt starten darf. Ändert nichts.
func plan_play(event_def: SoundEventDef, elapsed_ms: int) -> PlayPlan
## Trägt den Start ein bzw. gibt eine verdrängte Stimme frei.
func apply_play(plan: PlayPlan, voice_id: int, elapsed_ms: int) -> void
func release(voice_id: int) -> void
```

`PlayPlan` (eigene Klasse, `static func create(...)`): `decision` (Enum `{ PLAY, SKIP_INTERVAL, SKIP_EVENT_FULL, SKIP_GLOBAL_FULL, PLAY_STEAL }`), `steal_voice_id` (nur bei `PLAY_STEAL`), `pitch` und `stream_index` (gezogen mit übergebenem `RandomNumberGenerator`, nicht `randf()`).

Reihenfolge der Prüfung: `min_interval_ms` → `max_voices` (je nach `when_full` überspringen oder älteste eigene Stimme verdrängen) → `global_max_voices` (älteste Stimme mit niedrigerer Priorität verdrängen, sonst überspringen).

**`AudioSettings`** (`audio_settings.gd`): vier Lautstärken (linear 0–1) + `muted: bool`, `static func create(...)` klemmt auf [0, 1]; `to_dict`/`from_dict` nur an der Serialisierungsgrenze; `linear_to_db` macht der Service (`linear_to_db()` von Godot, 0 → Bus stumm).

### 2.5 Aktion – Autoload `AudioService` (`src/autoloads/audio_service.gd`)

- In `project.godot` als drittes Autoload **nach** `GameState`. `process_mode = PROCESS_MODE_ALWAYS` (UI-Klicks im Pausenmenü müssen klingen).
- Hält einen Pool aus `pool_size` `AudioStreamPlayer` (nicht positional – die Arenen haben feste Kamera, Positionston ist hier nicht nötig) und zwei `AudioStreamPlayer` für Ambiente (für Überblenden).
- Öffentliche Schnittstelle (mehr nicht):

```gdscript
func play(event: SoundEvent.Id) -> void
func set_ambience(scene: AmbienceScene.Id) -> void   # NONE = ausblenden
func set_paused_ducking(is_paused: bool) -> void
func apply_settings(settings: AudioSettings) -> void
func get_settings() -> AudioSettings
func save_settings() -> Outcome                        # über SettingsRepository
signal settings_changed(settings: AudioSettings)
```

- Zeit für den `VoiceLimiter` aus `Time.get_ticks_msec()` (nur hier, nicht in der Domain).
- Freigabe einer Stimme über `finished` des Players bzw. nach `max_length_ms` per `Tween` (Ausblenden, dann `stop()`).
- Fehlende Config / `enabled = false` → `play()` kehrt sofort zurück. Ein unbekanntes Ereignis ohne Eintrag → stilles Return, **kein** `push_error` (siehe 2.2). Ein Eintrag mit leerer `streams`-Liste ebenso.
- Für Tests: `AudioService` bekommt Config, Settings-Repository und RNG injizierbar (wie `main.gd` mit `default_settings_repository`), damit GUT ohne echte Datei und mit festem Seed läuft.

### 2.6 Einstellungen speichern – Adapter (Regel 3)

`SettingsRepository` bekommt zwei neue abstrakte Funktionen:

```gdscript
## Gespeicherte Lautstärken; null = noch keine gespeichert (dann gelten die Standardwerte aus AudioConfig).
@abstract func load_audio_settings() -> AudioSettings
## Fehlschlag: SETTINGS_WRITE_FAILED (vorhandener Code).
@abstract func save_audio_settings(settings: AudioSettings) -> Outcome
```

`LocalSettingsRepository` schreibt sie in dieselbe `ConfigFile` wie die Patchnotes-Version, eigene Sektion `[audio]`. Unlesbare Werte → Standardwerte, kein Absturz. Bestehende Tests der Patchnotes-Version müssen grün bleiben.

---

## 3. Einstellungen-Fenster

- Neue Szene `src/features/settings/settings_window.tscn/.gd`, Texte und Maße in `src/config/settings_ui_config.gd/.tres`.
- Inhalt (nur Audio in diesem PRD, Fenster ist für Phase 10 erweiterbar): Überschrift „Einstellungen“, Abschnitt „Ton“ mit vier `HSlider` (Gesamt, Ambiente, Effekte, Oberfläche, 0–100 %, Schritt 5) mit Prozentanzeige daneben, ein `CheckButton` „Ton aus“, Knopf „Standard“ und „Schließen“.
- Ändern wirkt **sofort** (`apply_settings`). Gespeichert wird beim Loslassen des Reglers (`drag_ended`) und beim Schließen. Beim Bewegen des Effekte- bzw. Oberfläche-Reglers spielt einmal `UI_POP` bzw. ein Effekt-Probeton (höchstens alle 250 ms), damit man hört, was man einstellt.
- Erreichbar über: Zahnrad-Knopf in der Kopfzeile des Hauptfensters (neben Patchnotes), Knopf „Einstellungen“ im Pausenmenü von Dungeon und Boss-Kampf.
- Aufbau aus Containern, zentrales Theme (Regel 10), Tastatur bedienbar (Fokus-Reihenfolge, Esc schließt), `PROCESS_MODE_WHEN_PAUSED` im Pausenmenü.
- Ein Speicherfehler zeigt eine kurze Meldung im Fenster, die Werte gelten trotzdem bis zum Beenden.

---

## 4. Einbau in die bestehenden Features

Grundsatz: Features rufen nur `AudioService.play(...)` / `set_ambience(...)` auf, an der Stelle, wo das Ereignis **ohnehin schon entschieden wird** (Signal oder Ausführungsschritt), nie in der Domain. **Jetzt sind alle diese Aufrufe still** (keine Datei in der Config), außer `LEVEL_UP`.

| Stelle | Aufruf |
|---|---|
| Hauptfenster, Navigation | `set_ambience(WORKSHOP)` für Schmelze/Schmiede/Charakter/Profil, `JEWELER` im Juwelier |
| Dungeon Start / Ende | `set_ambience(DUNGEON)`; beim Verlassen zurück zum Bildschirm davor |
| Boss-Kampf Start | `set_ambience(BOSS_WARLOCK)` bzw. `BOSS_DEATHKNIGHT`; `BOSS_APPEAR` |
| Pausenmenü auf/zu (Dungeon, Boss, Level-up-Overlay) | `set_paused_ducking(true/false)` |
| Herstellen erfolgreich / fehlgeschlagen | `CRAFT_DONE` bzw. `UI_DENY`; zusätzlich je Qualität `CRAFT_QUALITY_HIGH` / `CRAFT_MASTERPIECE_ART`; Berufs-Level-up `CRAFT_LEVEL_UP` |
| Inventar: Item abgelegt / ungültig / zerstört | `UI_ITEM_PLACED` / `UI_DENY` / `UI_ITEM_DESTROYED` |
| Feuerball (Dungeon-Auto-Attack und Boss) | `FIREBALL_CAST` (Dungeon mit kleinem `max_voices`, siehe 6) |
| Treffer Gegner / Tod / Elite-Tod | `ENEMY_HIT` / `ENEMY_DEATH` / `ELITE_DEATH` |
| Spieler nimmt Schaden / stirbt / wird belebt (Phönixasche, Phönixfeder) | `PLAYER_HURT` / `PLAYER_DEATH` / `PLAYER_REVIVED` |
| Blink | `BLINK` |
| Level-up-Overlay | `LEVEL_UP`; mindestens eine legendäre Karte → `LEGENDARY_CARD` |
| Warlock: Zauberbeginn, Wut, Strahlenkreuz-Vorwarnung, Feuerwand-Vorwarnung, Treffer, Sieg | `BOSS_CAST`, `BOSS_ENRAGE`, `BOSS_BEAMS_CHARGE`, `BOSS_WALL_WARNING`, `BOSS_HIT`, `BOSS_DEFEATED` |
| Ghostfire-Magier lädt Strahl | `MAGE_BEAM_CHARGE` |

**Rückbau Level-up:** `%LevelUpSoundPlayer` und `%LegendarySoundPlayer` aus `level_up_overlay.tscn` entfernen, `DungeonUiConfig.level_up_sound` und `UpgradePoolConfig.legendary_sound` samt Tests und `.tres`-Einträgen entfernen (ersetzt durch die Ereignisse `LEVEL_UP`/`LEGENDARY_CARD`). Szenen-Änderung und Logik in getrennten Commits (Regel 7). In `NOTES.md` vermerken.

Regel 12 (Regeln-Fenster) betrifft dieses PRD nicht: Sound ist kein Spielinhalt mit Werten.

---

## 5. Assets

**Jetzt:**
- Ordnerstruktur `res://assets/audio/` mit `ambience/`, `spells/`, `hits/`, `player/`, `monsters/`, `ui/` anlegen (leere Ordner mit je einer `.gitkeep`).
- `assets/audio/level_up.wav` nach `assets/audio/spells/level_up.wav` verschieben (Referenzen anpassen). Sonst keine Dateien kopieren.
- In `docs/asset-lizenzen.md` einen Abschnitt „Sounds“ anlegen mit `level_up.wav` (Status „ungeklärt“, bis Daniel die Quelle nennt).
- In `docs/` eine kurze Anleitung **„Sound hinzufügen“** (`docs/sound_hinzufuegen.md`): Datei aus `SoundEffekte/_Auswahl_Spiel_Godot/` in den passenden Ordner unter `assets/audio/` kopieren → bei Loops im Import-Tab `loop` an → in `audio_config.tres` beim Ereignis unter `streams` eintragen → Lautstärke/Tonhöhe/Begrenzung einstellen → Eintrag in `asset-lizenzen.md`. Plus: wie man ein neues Ereignis anlegt (Enum-Eintrag + Aufrufstelle).

**Später (beim Eintragen eines Sounds):** Ambiente-OGG mit `loop = true`, kurze WAV-Effekte ohne Loop.

---

## 6. Anhang für später: Zuordnung der Sound-Auswahl (JETZT NICHT UMSETZEN)

Nur als Vorlage, wenn Daniel Sounds einträgt. In dieser Umsetzung bekommt nur `LEVEL_UP` eine Datei; alle anderen Einträge legt Claude Code **nicht** an (bzw. ohne `streams`).

### 6.1 Ambiente

| Szene | Datei | Lautstärke |
|---|---|---|
| WORKSHOP | `feuer_hexenkessel.ogg` | −14 dB |
| JEWELER | `glitzer_loop_juwelier.ogg` | −12 dB |
| DUNGEON | `dungeon_mystic_forest_loop.ogg` | −10 dB |
| BOSS_WARLOCK | `boss_evil_spell_ambience.ogg` | −8 dB |
| BOSS_DEATHKNIGHT | `magie_drone_spannung.ogg` | −8 dB |

Ein-/Ausblenden 800 ms, Überblenden an.

### 6.2 Ereignisse

| Ereignis | Datei | Bus | dB | Tonhöhe | max. gleichz. | Mindestabstand |
|---|---|---|---|---|---|---|
| UI_CONFIRM | `ui_bestaetigen.wav` | UI | −4 | 1,0 | 2 | 40 ms |
| UI_DENY | `ui_ablehnen.wav` | UI | −4 | 1,0 | 1 | 150 ms |
| UI_POP | `ui_pop.wav` | UI | −6 | 0,95–1,05 | 2 | 40 ms |
| UI_INVENTORY_OPEN | `ui_inventar_oeffnen.wav` | UI | −6 | 1,0 | 1 | 100 ms |
| UI_ITEM_PLACED | `ui_pop.wav` | UI | −8 | 0,9–1,1 | 2 | 40 ms |
| UI_ITEM_DESTROYED | `gegner_tod_explosion.wav` | UI | −8 | 1,1 | 1 | 200 ms |
| CRAFT_DONE | `ui_muenzen.wav` | SFX | −6 | 0,95–1,05 | 2 | 60 ms |
| CRAFT_QUALITY_HIGH | `crafting_fertig_magie.wav` | SFX | −4 | 1,0 | 1 | 0 |
| CRAFT_MASTERPIECE_ART | `heilung_buff.wav` | SFX | −2 | 1,0 | 1 | 0 |
| CRAFT_LEVEL_UP | `level_up.wav` | SFX | −4 | 1,0 | 1 | 0 |
| FIREBALL_CAST | `feuerball_whoosh.wav` | SFX | −14 | 0,9–1,1 | 3 | 90 ms, Länge 600 ms |
| BLINK | `blitz_arc.wav` | SFX | −8 | 1,0–1,1 | 1 | 0 |
| ENEMY_HIT | `treffer_gegner_splat.wav` | SFX | −16 | 0,85–1,15 | 4 | 35 ms |
| ENEMY_DEATH | `gegner_tod_explosion.wav` | SFX | −14 | 0,85–1,15 | 4 | 45 ms, Länge 700 ms |
| ELITE_DEATH | `gegner_tod_stimme.wav` | SFX | −6 | 1,0 | 1 | 0, Länge 1.800 ms |
| MAGE_BEAM_CHARGE | `strahl_aufladen.wav` | SFX | −12 | 1,0–1,1 | 2 | 300 ms, Länge = Vorwarnzeit des Strahls |
| PLAYER_HURT | `schaden_keuchen.wav`, `schaden_schrei_kurz.wav` | SFX | −6 | 0,95–1,05 | 1 | 250 ms, Priorität 5 |
| PLAYER_DEATH | `game_over_bass_drop.wav` | SFX | −2 | 1,0 | 1 | 0, Priorität 10 |
| PLAYER_REVIVED | `heilung_buff.wav` | SFX | −4 | 1,0 | 1 | 0, Länge 2.000 ms |
| LEVEL_UP | `level_up.wav` | SFX | −4 | 1,0 | 1 | 0, Priorität 8 |
| LEGENDARY_CARD | `crafting_fertig_magie.wav` | SFX | −4 | 1,1 | 1 | 0 |
| BOSS_APPEAR | `boss_erscheint_braam.wav` | SFX | −4 | 1,0 | 1 | 0, Priorität 9 |
| BOSS_CAST | `boss_angriff_schrei.wav` | SFX | −10 | 0,95–1,05 | 1 | 1.500 ms |
| BOSS_ENRAGE | `boss_erscheint_horn.wav` | SFX | −4 | 1,0 | 1 | 0, Länge 3.000 ms, Priorität 9 |
| BOSS_BEAMS_CHARGE | `strahl_aufladen.wav` | SFX | −6 | 0,9 | 1 | 0, Länge = Vorwarnzeit Strahlenkreuz |
| BOSS_WALL_WARNING | `blitz_arc.wav` | SFX | −6 | 0,8 | 1 | 0 |
| BOSS_HIT | `boss_treffer_schwer.wav` | SFX | −14 | 0,9–1,1 | 2 | 120 ms, Länge 500 ms |
| BOSS_DEFEATED | `gegner_tod_stimme.wav` | SFX | −2 | 0,8 | 1 | 0, Priorität 10 |
| RUN_WON, LOOT_COLLECTED | – (noch keine Datei) | | | | | |

Werte sind Startpunkte zum Abhören, keine Balancing-Entscheidung. Längenwerte über `max_length_ms`, Vorwarnzeiten **aus der jeweiligen Angriffs-Config lesen**, nicht doppelt eintragen (das Feature übergibt sie: `play_for(event, duration_ms)` als optionale zweite Funktion des Service, die `max_length_ms` überschreibt).

### 6.3 Dateien mit Nacharbeit
- `schwert_treffer_varianten_62s.ogg` ist eine 62-s-Sammlung, kein Einzelsound → **nicht übernehmen**, bis Daniel einzelne Varianten herausschneidet (später für Schwert-Gegner/-Waffen).
- `boss_erscheint_horn.wav` (16,5 s), `strahl_aufladen.wav` (7,5 s), `heilung_buff.wav` (5,2 s), `eis_treffer_crack.wav` (5,9 s), `gegner_tod_stimme.wav` (5 s) sind lang → über `max_length_ms` mit Ausblenden gekürzt; besser später in der Quelle schneiden.
- `eis_*`, `schwert_*`, `treffer_leicht.wav`, `magier_gegner_schmerz.wav` haben noch kein Ereignis → bleiben in `SoundEffekte/`, nicht kopieren.

---

## 7. Leistung im Dungeon
- Kein `AudioStreamPlayer` pro Gegner oder Projektil. Nur der Pool im Service.
- `ENEMY_HIT`/`ENEMY_DEATH`: Limit pro Ereignis greift **vor** jedem Node-Zugriff (Entscheidung im `VoiceLimiter`, reine Mathematik). Bei Horden mit 100 Skeletten dürfen so höchstens 4 + 4 Stimmen laufen.
- `play()` für ein Ereignis ohne Datei kehrt **vor** jeder Limiter- oder Node-Arbeit zurück (die jetzt stillen Aufrufe in Treffer/Tod kosten so praktisch nichts). Benchmark-Skript (Horde) einmal laufen lassen; Frame-Zeit darf sich nicht messbar verschlechtern (Ergebnis in `NOTES.md`). Später, mit echten Treffer-Sounds, Benchmark wiederholen.

---

## 8. Tests (GUT, spiegelt `src/`)
- `tests/config/audio/test_audio_config.gd`: `.tres` lädt, `validate()` leer; Fehlfälle (Duplikat, `pitch_min > pitch_max`, `max_voices = 0`, Lautstärke 1,5) erzeugen je eine Meldung.
- `tests/domain/audio/test_voice_limiter.gd`: Mindestabstand, `max_voices` mit `SKIP` und `STEAL_OLDEST`, globales Limit mit Priorität, `release`, keine Wiederholung derselben Variante bei ≥ 2 Streams, Tonhöhe im Bereich (fester Seed).
- `tests/domain/audio/test_audio_settings.gd`: Klemmen auf [0, 1], `to_dict`/`from_dict` Rundweg, kaputte Werte → Standard.
- `tests/adapters/test_local_settings_repository.gd` erweitern: Audio speichern/laden im Temp-Verzeichnis, Patchnotes-Version bleibt unberührt.
- `tests/autoloads/test_audio_service.gd`: mit Fake-Repository und festem RNG: `enabled = false` spielt nichts; unbekanntes Ereignis wirft keinen Fehler; Lautstärke setzt die Bus-Pegel (`AudioServer.get_bus_volume_db`), 0 → Bus stumm; `set_ambience` wechselt den Stream. Weil die echte Config fast keine Dateien hat, nutzen diese Tests eine eigene Test-Config mit im Test erzeugten `AudioStreamWAV` (kurze Stille), nicht `audio_config.tres`.
- Bestehende Level-up-Tests auf das Ereignis umstellen.

---

## 9. Etappen (je ein Commit, nach jeder `tools/check.ps1` grün)
1. Bus-Layout `default_bus_layout.tres` (Szene/Resource-Commit).
2. Domain: `SoundEvent`, `AudioBus`, `AmbienceScene`, `AudioSettings`, `PlayPlan`, `VoiceLimiter` + Tests.
3. Config: `SoundEventDef`, `AmbienceDef`, `AudioConfig` + Test; `audio_config.tres` nur mit dem Eintrag `LEVEL_UP`.
4. Adapter: `SettingsRepository`/`LocalSettingsRepository` erweitert + Tests.
5. Autoload `AudioService` + Tests, in `project.godot` eintragen.
6. Assets: Ordnerstruktur, `level_up.wav` verschieben, `asset-lizenzen.md`, `docs/sound_hinzufuegen.md`.
7. Level-up-Overlay auf `AudioService` umstellen (Logik), danach Szene/Config-Rückbau der beiden alten Player (eigener Commit).
8. Stille Aufrufstellen: Oberfläche, Herstellen, Inventar, Navigation (`set_ambience`).
9. Stille Aufrufstellen: Dungeon (inkl. Benchmark).
10. Stille Aufrufstellen: Boss-Kampf (Warlock, Deathknight), Pausenmenüs (`set_paused_ducking`).
11. Einstellungen-Fenster + Zahnrad + Knöpfe in den Pausenmenüs.
12. CHANGELOG (Spielersprache: „Neu: Einstellungen mit Lautstärkereglern“), `NOTES.md`, `PLAN.md`-Haken in Phase 9 (Sound-Grundlage) und Phase 10 (Einstellungen-Menü, Teil Ton).

Alle Etappen in einem Durchgang umsetzen. Am Ende Bericht: fertig / bewusst anders / offene Fragen.

---

## 10. Abnahme
- Im Spiel klingt **genau wie vorher nur der Level-up-Sound** im Dungeon – jetzt über den `AudioService` auf dem Bus `Sfx`.
- Alle Aufrufstellen aus Abschnitt 4 sind vorhanden; sie bleiben still und erzeugen keine Fehler oder Warnungen im Log.
- Probe: Eine beliebige Datei in `audio_config.tres` bei einem Ereignis (z. B. `UI_CONFIRM`) eintragen → sie klingt an der richtigen Stelle, **ohne Codeänderung**. Danach wieder entfernen.
- Jeder der vier Regler wirkt sofort auf seinen Kanal (prüfbar mit dem Level-up-Sound bzw. `AudioServer`-Pegeln), „Ton aus“ macht alles still, Werte überstehen einen Neustart und „Fortschritt zurücksetzen“.
- `AudioConfig.enabled = false`: Spiel läuft ohne jeden Ton und ohne Fehler.
- Frame-Zeit im Horden-Benchmark unverändert.
- Kein Spielwert, keine Datei, keine Lautstärke im Feature-Code.

---

## 11. Offene Fragen an Daniel (blockieren nicht)
1. Woher stammen die Sounds (Seite/Pack, Lizenz)? Für `asset-lizenzen.md` und Steam.
2. Soll später echte Musik dazukommen? Dann bekommt `Ambience` einen Schwester-Bus `Music`; die Struktur hier lässt das zu.
3. Sollen Effekte im Dungeon bei Fokusverlust stumm werden (Phase 10, Pause bei Fokusverlust)?
