# PRD – Magnet im Dungeon (zieht alle Beute zum Spieler)

**Projekt:** TheEndboss – Godot 4.7.2 (GDScript)
**Bereich:** Dungeon – neues aufhebbares Objekt „Magnet“
**Stand:** 19.11.2026 · Version 1.0
**Gilt zusammen mit:** `00_PROJEKT_KONTEXT_TECHNIK.md`, `CLAUDE.md` im Spielordner (Coding Rules 1–12). Bei Abweichungen gilt der Code.
**Unabhängig** von den PRDs Beute / Verbrauchsgüter / Sockel / Relikte – kann sofort umgesetzt werden. Klein: 2 Etappen.

---

## 0. Entscheidungen (Daniel, 19.11.2026)

| Thema | Entscheidung |
|---|---|
| Was | Ein **Magnet** erscheint im Dungeon. Hebt der Spieler ihn auf, fliegen **alle EXP-Orbs und Item-Drops** im Feld zu ihm |
| Wie oft | **alle 60 Sekunden einmal** |
| Grafik | `res://assets/items/magnet_24x24.png` (24 × 24 px, wie die anderen Item-Icons) |
| Truhen | werden **nicht** angezogen (Truhen muss man selbst holen, siehe `PRD_Beute_Fortschrittskette.md` 8.1a) – per Config umstellbar |

---

## 1. Ist-Stand im Code (gelesen 19.11.2026)

- EXP-Orbs: `ExpOrbField` (`src/domain/dungeon/exp_orb_field.gd`), Item-Drops: `ItemDropField` (`item_drop_field.gd`). Beide bewegen ihre Objekte über `LootPickup` mit den Zuständen `POP → IDLE → MAGNET` und `LootMotion.magnet_step` (Beschleunigung, Höchsttempo, Erreichen).
- Gesammelt wird in `DungeonWorld._collect_loot(delta_ms)` (EXP → `gain_xp`, Drops → `_run.collect_loot`, eingesammelte Orbs → Funkenseelen).
- Die ganze Welt (`DungeonConfig.world_size`, Standard 3000 × 1688) ist immer im Bild; die Kamera steht fest.
- Darstellung: `exp_orbs_view.gd`, `item_drops_view.gd`, Bewegungswerte in `LootMotionConfig`, Item-Bilder 24 px × `sprite_scale` 1,5.

---

## 2. Datenmodell

### 2.1 `MagnetPickupConfig` (Sub-Resource in `DungeonConfig`, Feld `magnet`)

```gdscript
class_name MagnetPickupConfig
extends Resource

@export var enabled: bool = true

@export_group("Erscheinen")
## Erster Magnet nach so vielen Sekunden Laufzeit
@export var first_spawn_s: float = 60.0
## Danach alle X Sekunden ein Magnet
@export var interval_s: float = 60.0
## Höchstens so viele Magnete gleichzeitig im Feld. Liegt schon einer, fällt der nächste aus
@export var max_on_field: int = 1
## Abstand des Spawnpunkts zum Weltrand (Einheiten)
@export var edge_margin_px: float = 150.0
## Mindestabstand des Spawnpunkts zum Spieler – man soll ein Stück hinlaufen müssen
@export var min_distance_from_player_px: float = 400.0
## Höchstabstand zum Spieler (0 = egal). Verhindert, dass er immer in der fernsten Ecke liegt
@export var max_distance_from_player_px: float = 1100.0
## Nach so vielen Sekunden verschwindet ein nicht aufgehobener Magnet (0 = bleibt liegen)
@export var lifetime_s: float = 0.0

@export_group("Aufheben")
## Ab diesem Abstand zieht der Magnet selbst zum Spieler (wie Items). Magnetismus wirkt mit
@export var pickup_radius_px: float = 40.0

@export_group("Wirkung")
## EXP-Orbs werden angezogen
@export var pulls_exp_orbs: bool = true
## Item-Drops (Erz, Barren, Glut …) werden angezogen
@export var pulls_item_drops: bool = true
## Truhen werden angezogen (Standard aus: Truhen holt man selbst)
@export var pulls_chests: bool = false
## Wie lange nach dem Aufheben auch NEUE Drops sofort angezogen werden (0 = nur was gerade liegt)
@export var pull_duration_s: float = 0.0
## Faktor auf Beschleunigung und Höchsttempo des Magnet-Zugs, damit auch weit entfernte Beute
## in ca. 1–1,5 s ankommt (1 = normales Tempo)
@export var pull_speed_factor: float = 2.5

@export_group("Bild")
@export var texture: Texture2D          ## res://assets/items/magnet_24x24.png
## Vergrößerung wie bei Items (24 px × 1,5 = 36)
@export var sprite_scale: float = 1.5
## Leuchtkreis darunter, pulsierend
@export var glow_color: Color = Color("ff4d4d")
@export var glow_radius_px: float = 26.0
@export var glow_pulse_period_ms: float = 900.0
## Bewegung beim Erscheinen und Schweben (Pop, Bob, Magnet zum Spieler)
@export var motion: LootMotionConfig

@export_group("Rückmeldung")
## Ring, der sich beim Aufheben vom Spieler über den Bildschirm ausbreitet
@export var pulse_ring_color: Color = Color(1.0, 0.35, 0.35, 0.6)
@export var pulse_ring_duration_ms: float = 450.0
@export var pulse_ring_max_radius_px: float = 1800.0
## Text über dem Spieler beim Aufheben
@export var collect_text: String = "Magnet!"
@export var sound_spawn: AudioStream     ## darf null sein
@export var sound_collect: AudioStream   ## darf null sein
```

- `validate()` (Regel 8): Zeiten ≥ 0, `interval_s > 0`, `max_on_field ≥ 1`, `min_distance < max_distance` (wenn max > 0), `edge_margin_px * 2 < kleinere Weltseite`, `pull_speed_factor > 0`, `texture` gesetzt (sonst Warnung, Ersatzkreis wie bei Items), `motion` gesetzt.
- Werte in `res://src/config/dungeon/...` neben den anderen Loot-Configs, eingetragen in der `DungeonConfig`-`.tres`.

### 2.2 Domain

- **`MagnetSpawnTimer`** (rein, `RefCounted`): `advance(elapsed_s, on_field_count, config) -> bool` – sagt, ob jetzt ein Magnet erscheint. Fällige Zeitpunkte: `first_spawn_s`, dann alle `interval_s`. Liegt schon `max_on_field`, verfällt dieser Zeitpunkt (kein Nachholen).
- **`MagnetSpawnPoint.pick(player_pos, world_size, config, rng) -> Vector2`** (rein): zufälliger Punkt in der Welt minus `edge_margin_px`, Abstand zum Spieler zwischen `min_` und `max_distance`. Höchstens 20 Versuche, sonst der Punkt mit dem größten Abstand innerhalb `max_distance` (oder die Weltmitte). Fester Seed = gleicher Punkt.
- **`MagnetField`** (gleiches Muster wie `ItemDropField`): Liste aktiver Magnete (`LootPickup` + Alter), `spawn`, `advance(...) -> int` (Anzahl jetzt aufgehobener Magnete), Lebensdauer.
- **Anziehen:** `LootPickup` bekommt `force_magnet()` – setzt den Zustand sofort auf `MAGNET` (auch aus `POP` heraus, Start an der aktuellen Bildposition, Tempo 0). `ExpOrbField.pull_all()` und `ItemDropField.pull_all()` rufen das für alle Objekte auf. Für den schnelleren Zug merkt sich `LootPickup` einen Faktor (`magnet_speed_factor`, Standard 1), den `advance` an `LootMotion.magnet_step` (Beschleunigung und Höchsttempo) weitergibt.
- **`pull_duration_s > 0`:** Solange die Wirkung läuft, werden neu erscheinende Orbs/Drops direkt nach dem Pop auf `MAGNET` gesetzt. Restzeit im Lauf-Zustand.

### 2.3 Anbindung in `DungeonWorld`

- In `_run_running_frame`: `MagnetSpawnTimer` prüfen → ggf. `MagnetField.spawn(MagnetSpawnPoint.pick(...))`.
- In `_collect_loot` **vor** dem Weiterbewegen von Orbs und Drops: `MagnetField.advance(...)`. Wurde ein Magnet aufgehoben → `pull_all()` auf Orbs/Drops (je nach Config), ggf. Truhen-Feld, Rückmeldung (Ring, Text, Sound).
- Das Einsammeln selbst bleibt unverändert: Orbs und Drops zählen erst beim Erreichen der Figur. Viele Orbs auf einmal → viele EXP und ggf. mehrere Level-ups hintereinander (bestehende Warteschlange), viele Funken (Funkenseelen, begrenzt durch `max_active_sparks`).
- Kein Magnet in der Phase `DYING` / nach Laufende. Im Endlos-Modus läuft der Takt weiter.

---

## 3. Darstellung

- `magnet_view.gd` analog zu `item_drops_view.gd`: Bild aus `texture`, Filter **Nearest** (Pixel-Art), `sprite_scale`, darunter der pulsierende Leuchtkreis (additiv, `z_index` unter den Gegnern, über dem Boden). Beim Erscheinen Pop-Sprung + `sound_spawn`.
- Beim Aufheben: Ring vom Spieler aus (Tween auf Radius `pulse_ring_max_radius_px` und Alpha 0), Text `collect_text`, `sound_collect` über den Effekte-Bus der vorhandenen Lautstärke-Einstellungen. Die angezogenen Orbs/Drops ziehen sichtbar Schweife, falls die Views das schon können – sonst ohne.
- **Info-Box des Dungeons**, Abschnitt Drops: Zeile „Magnet – erscheint alle 60 s, zieht alle EXP und Beute zu dir“ (Text aus der Config erzeugt).
- **Lauf-Statistik** (falls vorhanden): „Magnete aufgehoben: 4“.

---

## 4. Assets

- `res://assets/items/magnet_24x24.png` liegt bereits im Projekt (24 × 24, roter Hufeisenmagnet). Godot erzeugt die `.import`-Datei beim nächsten Öffnen; Filter Nearest; mit ins Repository.
- In `docs/sprites.md` und `docs/asset-lizenzen.md` eintragen (Quelle: von Daniel generiert).

---

## 5. Dev-Werkzeuge (nur Debug-Build)

- Im Dev-Panel (F7): „Magnet jetzt spawnen“ und „Magnet-Wirkung sofort auslösen“.

---

## 6. Tests (GUT, headless)

- `MagnetSpawnTimer`: erster bei 60 s, dann 120, 180 …; liegt einer, fällt der Zeitpunkt aus; nichts bei `enabled = false`.
- `MagnetSpawnPoint`: Punkt immer innerhalb Welt minus Rand; Abstand zum Spieler im Bereich; Rückfall nach 20 Versuchen; fester Seed = gleiches Ergebnis.
- `LootPickup.force_magnet`: aus `POP`, `IDLE` und `MAGNET` heraus → `MAGNET`; zählt erst beim Erreichen als eingesammelt; `magnet_speed_factor` beschleunigt.
- `ExpOrbField.pull_all` / `ItemDropField.pull_all`: alle Objekte im Zustand `MAGNET`; nach genug Schritten sind alle eingesammelt und die Summe der EXP/Mengen stimmt.
- Truhen bleiben liegen, solange `pulls_chests = false`.
- `pull_duration_s = 0`: später erscheinende Drops werden **nicht** angezogen; `> 0`: werden es bis zum Ablauf.
- `MagnetField`: Aufheben im Radius; Lebensdauer (0 = nie weg).
- Config: `validate()` je Regel mit absichtlich kaputtem Wert.

---

## 7. Abnahmekriterien

1. Nach 60 s Laufzeit erscheint ein Magnet (Bild `magnet_24x24.png`, rot leuchtend) mit Abstand zum Spieler, danach alle 60 s – aber nie mehr als einer gleichzeitig.
2. Läuft der Spieler hin, wird der Magnet aufgehoben: Ring über den Bildschirm, „Magnet!“, Sound.
3. Danach fliegen alle EXP-Orbs und Item-Drops im Feld schnell zum Spieler und werden ganz normal gutgeschrieben (EXP, Level-ups, Material, Funkenseelen).
4. Truhen bleiben liegen.
5. Alle Werte stehen kommentiert in der `.tres` und wirken ohne Codeänderung; `enabled = false` schaltet den Magnet ab.
6. Bei vielen hundert Orbs bleibt die Bildrate stabil.
7. `tools/check.ps1` grün, Patchnotes ergänzt.

---

## 8. Etappen für Claude Code

Nach jeder Etappe `tools/check.ps1` grün, Commit, kurzer Bericht, **Stopp**.

1. **Logik:** `MagnetPickupConfig` + `validate`, `MagnetSpawnTimer`, `MagnetSpawnPoint`, `MagnetField`, `LootPickup.force_magnet` + Faktor, `pull_all`, Tests. *Noch nichts sichtbar.*
2. **Szene & Abschluss:** Anbindung in `DungeonWorld`, `magnet_view`, Ring/Text/Sound, Info-Box-Zeile, Dev-Knöpfe, Doku (`sprites.md`, `asset-lizenzen.md`), Patchnotes.

---

## 9. Offen / später

- Sound für Erscheinen/Aufheben aus `SoundEffekte/_Auswahl_Spiel_Godot` wählen (Vorschlag in der Zusammenfassung).
- Falls der Magnet zu stark ist: `interval_s` hoch oder `pulls_item_drops = false`.
- Mögliches Relikt später: „Magnetkern“ – Magnet erscheint alle 45 s statt 60 s (neues `RunModifiers`-Feld, siehe Relikte-PRDs).
