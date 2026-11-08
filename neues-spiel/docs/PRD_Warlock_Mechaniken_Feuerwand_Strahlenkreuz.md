# PRD: Warlock-Überarbeitung – neue Mechaniken (Arkankugel, Feuerwand, Strahlenkreuz) + Rückbau der alten

**Stand:** 08.11.2026 · Engine: Godot 4.7.2, GDScript · Gilt zusammen mit `00_PROJEKT_KONTEXT_TECHNIK.md` und `01_STAND_IMPLEMENTIERT.md`.

## 0. Grundsatzentscheidung (08.11.2026) – WICHTIG für Claude Code

**Alle bisherigen Angriffs-Mechaniken des Warlocks werden ersetzt und sauber aus dem Code entfernt.** Der Warlock bekommt als Angriffe ausschließlich die drei neuen aus diesem PRD.

**Behalten wird:**
- **Enrage (Wut) bei 25 % Leben:** alles wird schneller gecastet und alle Fähigkeiten sind verfügbar (Details Abschnitt 5).
- **Heilung bei Fehlschuss:** bleibt unverändert erhalten (Logik, Werte, Optik, Tests).
- Nicht-Mechaniken: Bewegung, Sprites/Animationen (Walk, Cast, Hurt, Tod), Boss-Hitbox, Lebensbalken, Beute (10 Warlock-Items), Boss-Auswahl, Versuche/Siege, Bestzeiten.

**Wird entfernt (Aufräumen, siehe Abschnitt 7):**
- Fähigkeit 1 **Geschoss (Nadel)**
- Fähigkeit 2 **Welle** (gerade Linie)
- Fähigkeit 3 **Feuersäulen** (ehemals Blizzard)
- Alle übrigen alten Warlock-Phasenregeln/Fähigkeitslisten, die nicht in diesem PRD stehen.

Das alte `PRD_Boss_Warlock_Sprites.md` gilt nur noch für Boss-Sprite, Zustände (walk/cast/hurt), Anker, Skalierung und Hitbox des Bosses. Die Abschnitte zu Fähigkeit 1–3 sind überholt.

---

## 1. Ziel

Der Warlock bekommt **drei neue Angriffe**:

1. **Arkankugel** – Standardangriff ab Phase 1: eine lila-blaue Feuerkugel, die in Richtung Spieler geschossen wird.
2. **Feuerwand** – eine Wand fährt von links oder rechts (zufällig) einmal über die ganze Arena. Ausweichen ist nur mit **Blink** möglich (durch die Wand hindurch).
3. **Strahlenkreuz** – der Warlock teleportiert in die Arenamitte, startet 4 Strahlen im Kreuz und dreht sich damit im Kreis.

Alle drei werden als **wiederverwendbare Bausteine** gebaut (Grundstein der „Boss-Angriffs-Bibliothek“), damit Deathknight und spätere Bosse sie mit anderen Werten nutzen können.

Die Optik entsteht vor allem aus Godot-Bordmitteln (`Line2D`, `Polygon2D`, `CanvasItemMaterial` additiv, `GPUParticles2D`, `Tween`, einfache Shader). Neue Asset-Packs sind nicht nötig. Vorhandene Frames (Warlock, Wizard-Feuerball) dürfen genutzt werden.

**Vor dem Start:** Bestehenden Boss-Code lesen: Warlock-Szene/-Skript, Fähigkeiten-Taktung, Phasen nach Leben, **Wut-Logik und Heilung bei Fehlschuss (beide werden behalten)**, alle alten Fähigkeiten (werden entfernt), Spieler-Blink (Distanz, Abklingzeit, ob es Unverwundbarkeit gibt), Spieler-Treffer/Schaden, OBB-Kollision der alten Welle (wird vor dem Löschen in einen gemeinsamen Baustein überführt), Kamerawackeln (vom Feuersturm), Debug-Hitbox-Anzeige (Taste H), Feuerball-Sprite des Spielers.

---

## 2. Arkankugel (`arcane_orb`) – Standardangriff

### Verhalten
- Verfügbar ab **Phase 1** (`min_phase = 1`), optional nur bis `max_phase` (Standard 0 = keine Obergrenze).
- Der Warlock schießt alle `cooldown_sec` eine Kugel **in Richtung des Spielers** (Richtung wird beim Abschuss fixiert, kein Nachlenken).
- Optional Vorhalten (`lead_factor`, Standard 0 = direkt auf die aktuelle Position; 1 = volle Vorausberechnung aus Spielertempo).
- Optional mehrere Kugeln im Fächer (`count`, `spread_deg`, Standard 1 Kugel).
- Cast-Animation wie bisher bei Fähigkeiten, Abschuss beim bestehenden `releaseFrame`.
- Die Kugel fliegt geradeaus mit `speed_px_per_sec`, bis sie den Spieler trifft oder den Arenarand verlässt (bzw. `max_range_px` erreicht).
- Treffer: `damage`, Kugel verschwindet mit Einschlag-Effekt. Kein Durchschlag.
- Läuft **parallel** zur Bewegung, außer während Feuerwand und Strahlenkreuz (siehe Abschnitt 6).

### Optik (lila/blau)
| Ebene | Umsetzung |
|---|---|
| Kugel | Feuerball-Frames des Spielers (`Wizard_Fireball.png`, Flug-Schleife) wiederverwenden und per kleinem **Farb-Shader** (Hue-Shift bzw. Graustufen × Farbverlauf) auf Lila/Blau umfärben. In Flugrichtung drehen. Fallback ohne Sprite: additiver Kreis mit `GradientTexture2D` (radial: weiß-blau innen → lila außen). |
| Glühen | zweiter, größerer additiver Kreis dahinter, niedrige Deckkraft, leicht pulsierend |
| Schweif | `GPUParticles2D` (lokale Koordinaten aus), Farbverlauf Hellblau → Lila → transparent |
| Einschlag | kurzer Partikelstoß + sich ausdehnender Ring (`Tween`), gleiche Farben |
| Abschuss | kleiner lila Blitz an der Stabspitze des Warlocks |
Farben komplett aus der Config. Shader nur einmal laden und teilen (viele Kugeln gleichzeitig möglich).

### Hitbox
- Kreis, Radius `hitbox_radius_px`, an Kugelmitte. In der Debug-Anzeige (Taste H) sichtbar.

### Config `res://data/boss/attacks/warlock_arcane_orb.tres` (`ArcaneOrbParams`)
```gdscript
class_name ArcaneOrbParams
extends Resource
@export_group("Ablauf")
@export var enabled: bool = true
## Ab welcher Boss-Phase verfügbar
@export var min_phase: int = 1
## Bis zu welcher Phase (0 = keine Obergrenze). Im Enrage immer verfügbar.
@export var max_phase: int = 0
## Zeit zwischen zwei Schüssen, in Sekunden (Enrage verkürzt sie, siehe warlock_phases.tres)
@export var cooldown_sec: float = 2.0
@export_group("Flug")
@export var speed_px_per_sec: float = 380.0
@export var max_range_px: float = 1600.0
## 0 = auf aktuelle Spielerposition, 1 = volle Vorausberechnung
@export var lead_factor: float = 0.0
## Anzahl Kugeln pro Schuss und Winkel zwischen ihnen
@export var count: int = 1
@export var spread_deg: float = 15.0
@export_group("Schaden")
@export var damage: float = 15.0
@export var hitbox_radius_px: float = 14.0
@export_group("Optik")
@export var scale: float = 2.0
@export var color_core: Color = Color("bfe3ff")
@export var color_mid: Color = Color("5b7bff")
@export var color_outer: Color = Color("8a2be2")
@export var glow_alpha: float = 0.4
@export var trail_amount: int = 24
@export var use_fireball_sprite: bool = true
```

---

## 3. Feuerwand (`sweep_wall`)

### Ablauf
1. **Auswahl:** Seite zufällig links oder rechts (`RandomNumberGenerator`, testbar übergeben).
2. **Cast:** Warlock spielt Cast-Animation.
3. **Vorwarnung** (`telegraph_sec`, Standard 1,2 s): Der Rand der Startseite glüht rot (schmaler additiver Streifen über die volle Arenahöhe, pulsiert), dazu Pfeil-Symbole/Chevrons in Laufrichtung. Kein Schaden.
4. **Fahrt:** Die Wand erscheint außerhalb der Startseite und fährt mit `speed_px_per_sec` geradlinig bis hinter die gegenüberliegende Seite. Sie deckt **immer die volle Arenahöhe** ab.
5. **Ende:** Wand ist komplett aus der Arena raus → entfernen.

### Ausweichen nur mit Blink
- Die Wand ist überall gleich hoch wie die Arena, Wegrennen oder Ausweichen nach oben/unten geht nicht.
- Der Spieler muss **durch die Wand blinken**: Steht er vor der Wand und blinkt in Richtung Wand, landet er dahinter. Da Blink ein sofortiger Positionswechsel ist, gibt es keinen Frame mit Überlappung → kein Treffer.
- Dafür gilt die Regel: **`width_px` + Spielerdurchmesser < Blink-Distanz**. Beim Laden der Config prüfen; wenn verletzt → `push_warning()` mit klarer Meldung (Wand wäre nicht ausweichbar).
- **Kollision robust gegen schnelle Wand:** Treffer-Prüfung über den **überstrichenen Bereich** des Frames (Rechteck von alter bis neuer Wandposition) gegen die aktuelle Spielerposition, damit eine schnelle Wand den Spieler nicht „überspringt“. Der Blink selbst darf aber nicht als Überlappung zählen (nur aktuelle Spielerposition prüfen, keine Spieler-Bewegungsstrecke).
- Falls Blink im Code Unverwundbarkeit hat: unverändert lassen. Die Mechanik muss auch ohne funktionieren.
- **Keine Rücksicht auf die Blink-Abklingzeit (entschieden 08.11.2026):** Der Warlock castet die Feuerwand unabhängig davon, ob Blink bereit ist. Der Spieler muss selbst darauf achten, Blink für die Feuerwand aufzuheben. Keine Prüfung, kein Zurückstellen der Fähigkeit.

### Schaden
- Ein Treffer pro Wand und Spieler (danach ist die Wand für ihn „verbraucht“).
- Schaden = `damage` + `damage_percent_max_hp` × max. Leben des Spielers. Standard: fester Wert, Prozent = 0.
- Optional kurzer Rückstoß in Laufrichtung (`knockback_px`, Standard 0).

### Optik
| Ebene | Umsetzung |
|---|---|
| Wandkörper | `Polygon2D` oder `ColorRect` mit kleinem Shader (scrollendes Rauschen, Farbverlauf dunkelrot → rot → orange zur Vorderkante), `CanvasItemMaterial` additiv |
| Vorderkante | heller, schmaler Streifen (`Line2D`), leicht flackernd |
| Partikel | `GPUParticles2D` als Emissions-Box über die Höhe der Vorderkante, Funken fliegen nach hinten weg |
| Nachglühen | schmaler, verblassender Streifen hinter der Wand (optional, `trail_enabled`) |
| Wucht | leichtes Kamerawackeln beim Erscheinen (vorhandene Shake-Funktion), `screen_shake_px` |
Ohne Shader (`use_shader = false`) als Fallback: einfarbiges Rechteck mit Verlauf-Textur (`GradientTexture2D`).

### Config `res://data/boss/attacks/warlock_sweep_wall.tres` (`SweepWallParams`)
```gdscript
class_name SweepWallParams
extends Resource
@export_group("Ablauf")
@export var enabled: bool = true
## Vorwarnzeit am Startrand, in Sekunden
@export var telegraph_sec: float = 1.2
## Geschwindigkeit der Wand in px/s
@export var speed_px_per_sec: float = 700.0
## Breite der Wand in px (muss kleiner sein als Blink-Distanz minus Spielerdurchmesser)
@export var width_px: float = 60.0
## Abklingzeit der Fähigkeit beim Warlock, in Sekunden (Enrage verkürzt sie)
@export var cooldown_sec: float = 14.0
## Ab welcher Boss-Phase verfügbar (1 = von Anfang an). Im Enrage immer verfügbar.
@export var min_phase: int = 2
@export_group("Schaden")
@export var damage: float = 40.0
## Zusatzschaden in Anteil des max. Spielerlebens (0.1 = 10 %)
@export var damage_percent_max_hp: float = 0.0
@export var knockback_px: float = 0.0
@export_group("Optik")
@export var color_core: Color = Color("ff6a1a")
@export var color_edge: Color = Color("ffd27a")
@export var color_back: Color = Color("5a0b0b")
@export var use_shader: bool = true
@export var particle_amount: int = 80
@export var trail_enabled: bool = true
@export var screen_shake_px: float = 3.0
```

---

## 4. Strahlenkreuz (`rotating_beams`)

### Ablauf
1. **Teleport raus:** Warlock blendet am aktuellen Ort aus (`Tween` auf Transparenz, kurzer Partikelstoß in Dunkelrot), Dauer `teleport_out_sec`. In dieser Zeit nicht treffbar.
2. **Ankündigung Mitte:** In der Arenamitte erscheint ein glühender Bodenkreis (additiv, pulsiert), Dauer `teleport_marker_sec`. Steht der Spieler dort, wird er nicht verletzt (kein Kontaktschaden beim Erscheinen).
3. **Teleport rein:** Warlock erscheint in der Mitte (Partikelstoß, Fade-in), spielt Cast-Animation und hält Bild 4 (Kugel leuchtet) während der ganzen Strahlenphase.
4. **Vorwarnung Strahlen** (`telegraph_sec`, Standard 1,0 s): 4 dünne, halbtransparente Linien im Kreuz zeigen die Startrichtungen. Startwinkel zufällig (`randomize_start_angle`), Drehrichtung zufällig im oder gegen den Uhrzeigersinn. Die Drehrichtung wird **schon in der Vorwarnung angezeigt** (z. B. die Linien rucken leicht in Drehrichtung oder Pfeil-Bögen am Kreis).
5. **Aktiv** (`active_sec`, Standard 6 s): 4 Strahlen im Abstand von 90° (`beam_count` einstellbar) drehen sich mit `rotation_deg_per_sec` um den Warlock. Optional Beschleunigung bis `rotation_deg_per_sec_max`.
6. **Ende:** Strahlen verblassen (`fade_out_sec`), Warlock geht zurück in `walk` und bewegt sich von der Mitte aus normal weiter.

Während der gesamten Mechanik: Warlock bewegt sich nicht, nutzt keine anderen Fähigkeiten. Er bleibt **treffbar** (das ist die Belohnung: stillstehendes Ziel). Optional `boss_damage_taken_multiplier` (Standard 1,0).

### Ausweichen
- Mit der Drehung mitlaufen (im Kreis um den Warlock) oder per Blink über einen Strahl springen.
- Strahlen reichen bis an den Arenarand (Länge = halbe Arenadiagonale + Puffer), es gibt keinen sicheren Ort außerhalb.
- Bei `rotation_deg_per_sec` = 45 und Radius ca. 300 px muss der Spieler ca. 235 px/s laufen. Beim Balancing gegen das Spieler-Lauftempo prüfen; Hinweis als Kommentar in der Config.

### Schaden & Hitbox
- Jeder Strahl ist ein **gedrehtes Rechteck (OBB)** vom Warlock-Mittelpunkt nach außen, Breite `beam_width_px`. OBB-Kollision aus `common/obb_collision.gd` (aus der alten Welle herausgezogen, siehe Abschnitt 7).
- Kein Schaden in der Vorwarnung und beim Verblassen.
- Schaden pro Treffer `damage_per_hit`, danach `hit_cooldown_sec` Schutz (kein Schaden pro Frame). Mehrere Strahlen gleichzeitig zählen als ein Treffer.
- Die ersten `inner_safe_radius_px` um den Warlock machen keinen Schaden (Strahl beginnt etwas außerhalb des Körpers).

### Optik
| Ebene | Umsetzung |
|---|---|
| Strahl | `Line2D` mit Breite `beam_width_px`, `GradientTexture2D` quer (außen dunkelrot → innen hellrot/fast weiß), `CanvasItemMaterial` additiv, `texture_mode` Tile mit leichtem Scrollen für „Fließen“ |
| Glow | zweite, breitere `Line2D` mit niedriger Deckkraft darunter |
| Funken | `GPUParticles2D` je Strahl, Emission entlang der Linie, Funken fliegen seitlich weg |
| Mündung | kleiner pulsierender Lichtkreis am Warlock (additiv) |
| Vorwarnung | dieselbe `Line2D` sehr dünn, Deckkraft ~30 %, blinkt |
| Teleport | Partikelstoß + Fade, Bodenkreis in der Mitte |
| `z_index` | Strahlen über dem Boden, unter Schadenszahlen und HUD |
Optional (`use_ghostfire_beam_sprite`): statt `Line2D` das vorhandene Ghostfire-Strahl-Sprite gestreckt und rot getönt (`modulate`). Standard `false`.

### Config `res://data/boss/attacks/warlock_rotating_beams.tres` (`RotatingBeamsParams`)
```gdscript
class_name RotatingBeamsParams
extends Resource
@export_group("Ablauf")
@export var enabled: bool = true
@export var teleport_out_sec: float = 0.4
@export var teleport_marker_sec: float = 0.6
@export var telegraph_sec: float = 1.0
@export var active_sec: float = 6.0
@export var fade_out_sec: float = 0.3
## Abklingzeit in Sekunden (Enrage verkürzt sie)
@export var cooldown_sec: float = 20.0
## Ab welcher Boss-Phase verfügbar. Im Enrage immer verfügbar.
@export var min_phase: int = 2
@export_group("Strahlen")
@export var beam_count: int = 4
@export var beam_width_px: float = 28.0
## Kein Schaden innerhalb dieses Radius um den Warlock
@export var inner_safe_radius_px: float = 40.0
@export var randomize_start_angle: bool = true
## Drehtempo am Anfang in Grad/s. Achtung: Spieler muss bei Radius r mit r × Winkel(rad)/s mitlaufen können
@export var rotation_deg_per_sec: float = 40.0
## Drehtempo am Ende in Grad/s (gleich Start = konstantes Tempo, keine Beschleunigung)
@export var rotation_deg_per_sec_max: float = 55.0
@export var random_direction: bool = true
@export_group("Schaden")
@export var damage_per_hit: float = 20.0
@export var hit_cooldown_sec: float = 0.5
@export var boss_damage_taken_multiplier: float = 1.0
@export_group("Optik")
@export var color_core: Color = Color("ffd0c0")
@export var color_outer: Color = Color("b3121a")
@export var glow_width_factor: float = 2.2
@export var glow_alpha: float = 0.35
@export var particles_per_beam: int = 30
@export var use_ghostfire_beam_sprite: bool = false
```

---

## 5. Phasen, Enrage & Heilung bei Fehlschuss

### Phasen
| Phase | Leben | Fähigkeiten |
|---|---|---|
| 1 | 100 % bis `phase2_hp_ratio` | Arkankugel |
| 2 | ab `phase2_hp_ratio` bis `enrage_hp_ratio` | Arkankugel, Feuerwand, Strahlenkreuz |
| Enrage | ab **25 %** (`enrage_hp_ratio`) | **alle** Fähigkeiten, alles schneller |

Freischaltung pro Fähigkeit über `min_phase`/`max_phase` in deren `.tres`. Die Tabelle oben ist der Standard.

### Enrage (bestehende Wut-Logik behalten und anpassen)
- Wird bei **25 % Leben** ausgelöst, einmalig, bleibt bis zum Ende des Kampfes.
- **Alle Fähigkeiten verfügbar**, unabhängig von `min_phase`/`max_phase`.
- **Alles wird schneller gecastet:** Abklingzeiten aller Fähigkeiten × `enrage_cooldown_multiplier` (Standard 0,6), Cast-Animation × `enrage_cast_speed_multiplier` (Standard 1,3 = 30 % schneller).
- Vorwarnzeiten (Telegraphs) werden standardmäßig **nicht** verkürzt (`enrage_telegraph_multiplier` = 1,0), damit Angriffe lesbar bleiben. Bei Bedarf einstellbar.
- Bestehende Wut-Optik (falls vorhanden) behalten. Falls keine vorhanden: kurzer roter Blitz + Kamerawackeln beim Auslösen und dauerhaft leicht roter Farbton am Warlock (`modulate`, `enrage_tint`).
- Falls die bestehende Wut-Logik zusätzlich andere Dinge tut (z. B. Bewegungstempo), diese Werte beibehalten und in die Phasen-Config übernehmen, aber nicht erweitern.

### Heilung bei Fehlschuss (bleibt unverändert)
- Bestehende Logik, Werte, Optik und Tests **nicht anfassen**.
- Sie muss nach dem Umbau weiterhin funktionieren, auch während Strahlenkreuz (Warlock steht in der Mitte) und im Enrage. Falls sie bisher an Code der alten Fähigkeiten hing (z. B. Taktung, Phasenliste), an die neue Struktur anbinden, ohne ihr Verhalten zu ändern.
- Während des Teleports (Warlock unsichtbar/nicht treffbar) zählen Schüsse, die ins Leere gehen, wie bisher nach der bestehenden Regel. Keine Sonderregel einführen.

### Config `res://data/boss/warlock_phases.tres` (`WarlockPhasesParams`)
```gdscript
class_name WarlockPhasesParams
extends Resource
## Ab diesem Lebensanteil beginnt Phase 2 (0.6 = 60 %)
@export var phase2_hp_ratio: float = 0.6
## Ab diesem Lebensanteil beginnt der Enrage (0.25 = 25 %)
@export var enrage_hp_ratio: float = 0.25
## Abklingzeiten aller Fähigkeiten im Enrage (0.6 = 40 % kürzer)
@export var enrage_cooldown_multiplier: float = 0.6
## Tempo der Cast-Animation im Enrage (1.3 = 30 % schneller)
@export var enrage_cast_speed_multiplier: float = 1.3
## Vorwarnzeiten im Enrage (1.0 = unverändert)
@export var enrage_telegraph_multiplier: float = 1.0
@export var enrage_tint: Color = Color(1.0, 0.75, 0.75)
@export var enrage_screen_shake_px: float = 4.0
```
Wenn bestehende Wut-Werte schon in einer anderen Config liegen: dorthin übernehmen statt doppelt anlegen. Die Werte der Heilung bei Fehlschuss bleiben, wo sie sind.

---

## 6. Einbindung in den Warlock

- Die drei neuen Fähigkeiten ersetzen die alte Fähigkeitenliste vollständig. Taktung über den bestehenden Mechanismus (falls sinnvoll) oder neu, gesteuert durch die `.tres`-Werte und Abschnitt 5.
- Die Arkankugel ist ein **Standardangriff**: eigener Takt, läuft neben Bewegung her.
- **Nie gleichzeitig mit den großen Mechaniken:** Während Feuerwand-Vorwarnung/Fahrt und während des gesamten Strahlenkreuzes keine andere Fähigkeit starten, auch keine Arkankugel. Bereits fliegende Kugeln dürfen weiterfliegen. Feuerwand und Strahlenkreuz nie gleichzeitig, auch nicht im Enrage. Danach läuft der Takt normal weiter.
- Heilung bei Fehlschuss läuft unabhängig davon weiter (Abschnitt 5).
- Jede Fähigkeit hat `enabled` in ihrer `.tres`, damit Daniel sie einzeln abschalten kann.

## 7. Aufräumen (Pflicht)

Ziel: Nach dem Umbau gibt es **keinen toten Code** der alten Warlock-Angriffe mehr, kein zweites paralleles System.

1. **Zuerst** die OBB-Kollision der alten Welle nach `res://features/boss/attacks/common/obb_collision.gd` herausziehen (wird vom Strahlenkreuz gebraucht), dann erst die Welle löschen.
2. **Entfernen:** Skripte, Szenen, Resources/Config-Einträge, Signale, Konstanten und UI-Texte von Geschoss (Nadel), Welle und Feuersäulen. Ebenso alte Phasen-/Fähigkeitslisten des Warlocks, soweit sie nicht in Abschnitt 5 aufgehen. **Nicht entfernen:** Wut/Enrage und Heilung bei Fehlschuss.
3. **Tests:** GUT-Tests der alten Fähigkeiten löschen bzw. auf die neuen Angriffe umschreiben. Keine Tests dürfen auf entfernten Code verweisen. Tests zu Wut und Heilung bei Fehlschuss bleiben (bei Bedarf an die neue Struktur angepasst, Erwartungen unverändert).
4. **Assets:** Die PNG-Dateien (`Warlock_Death.png`, `Warlock_Attack02_Effect.png`) **nicht löschen**, nur nicht mehr referenzieren. Lizenzklärung (Phase 10) betrifft sie weiterhin.
5. **Deathknight nicht anfassen:** Falls er Code mit dem Warlock teilt (z. B. Flächenzauber, Heilung bei Fehlschuss), gemeinsamen Code behalten, solange der Deathknight ihn braucht.
6. **Debug/Info-Texte:** Boss-Info, Tooltips, Regeltexte und Dev-Werkzeuge auf die neuen Angriffe umstellen.
7. **Spielstand:** Falls der Spielstand Warlock-spezifische Felder der alten Angriffe speichert (unwahrscheinlich): per Migration entfernen. Bestzeiten, Versuche und Siege bleiben.
8. **Patchnotes/CHANGELOG:** Eintrag „Warlock überarbeitet: neue Angriffe Arkankugel, Feuerwand, Strahlenkreuz; Enrage ab 25 %“. Hinweis, dass alte Bestzeiten mit dem alten Warlock entstanden sind (Bestzeiten nicht löschen).
9. Nach dem Umbau `grep` nach alten Namen (Geschoss/Nadel, wave/Welle, pillar/Feuersäule/blizzard) im Warlock-Kontext: keine Treffer mehr außer in CHANGELOG/Patchnotes.

## 8. Bausteine (wiederverwendbar)

```
res://features/boss/attacks/
  arcane_orb/        arcane_orb.tscn, arcane_orb.gd, arcane_orb_params.gd, recolor.gdshader
  sweep_wall/        sweep_wall.tscn, sweep_wall.gd, sweep_wall_params.gd, sweep_wall.gdshader
  rotating_beams/    rotating_beams.tscn, rotating_beams.gd, rotating_beams_params.gd
  common/            boss_teleport.gd (raus/Marker/rein), obb_collision.gd (aus der alten Welle herausgezogen),
                     telegraph_line.tscn, telegraph_edge.tscn
res://data/boss/
  warlock_phases.tres
res://data/boss/attacks/
  warlock_arcane_orb.tres
  warlock_sweep_wall.tres
  warlock_rotating_beams.tres
```
- Die Bausteine kennen den Warlock nicht. Sie bekommen Arena-Rechteck, Boss-Node, Spieler-Node und Params übergeben und melden über Signale (`started`, `finished`, `player_hit(damage)`).
- Arkankugeln aus einem Pool (Objekt-Pooling), da mehrere gleichzeitig fliegen.
- An Projektkonvention anpassen, falls Boss-Code anders organisiert ist.

## 9. Debug

- Taste H (vorhandene Hitbox-Anzeige): Arkankugel-Kreis, Feuerwand-Rechteck inkl. überstrichenem Bereich, Strahl-OBBs, innerer Schutzradius.
- Im Debug-Build Tasten im Boss-Kampf: „Arkankugel jetzt“ (F7), „Feuerwand jetzt“ (F8), „Strahlenkreuz jetzt“ (F9), „Enrage jetzt“ (F10); F7–F9 ignorieren Abklingzeit und Phase.
- Warnung beim Laden, wenn Feuerwand nicht per Blink ausweichbar ist (siehe 3).

## 10. Tests (GUT, wie im Projekt üblich)

- Arkankugel: Richtung beim Abschuss zeigt auf den Spieler (bei `lead_factor` 0); Richtung ändert sich danach nicht; Treffer zieht `damage` ab und entfernt die Kugel; Kugel wird am Arenarand/`max_range_px` entfernt; `count`/`spread_deg` erzeugen den richtigen Fächer; nur in den erlaubten Phasen.
- Seitenwahl Feuerwand: mit festem Seed links/rechts deterministisch.
- Feuerwand: Spieler vor der Wand wird getroffen; Spieler, der im Frame vor dem Aufprall auf die andere Seite gesetzt wird (Blink), wird nicht getroffen; schnelle Wand (Strecke pro Frame > Breite) trifft trotzdem; nur ein Treffer pro Wand.
- Feuerwand wird auch gecastet, wenn Blink des Spielers auf Abklingzeit ist.
- Strahlenkreuz: 4 Strahlen bei 0/90/180/270° + Startwinkel; Drehung nach Zeit korrekt (inkl. Beschleunigung von Start- auf Endtempo); kein Schaden in Vorwarnung, Verblassen und im inneren Radius; Treffer-Cooldown greift; zwei Strahlen gleichzeitig = ein Treffer.
- Während Feuerwand und Strahlenkreuz startet keine andere Fähigkeit, auch keine Arkankugel; die beiden großen Mechaniken nie gleichzeitig.
- Phasen: Phasenwechsel bei `phase2_hp_ratio`; Enrage genau einmal bei 25 %; im Enrage alle Fähigkeiten verfügbar und Abklingzeiten × `enrage_cooldown_multiplier`.
- Heilung bei Fehlschuss: bestehende Tests laufen weiter grün; zusätzlich ein Test, dass sie während Strahlenkreuz und im Enrage wie bisher greift.
- Kein Test referenziert mehr entfernte alte Angriffe.

## 11. Abnahmekriterien

1. Der Warlock hat als Angriffe nur noch Arkankugel, Feuerwand und Strahlenkreuz, dazu Enrage und Heilung bei Fehlschuss. Geschoss (Nadel), Welle und Feuersäulen sind im Spiel und im Code verschwunden.
2. Phase 1: nur Arkankugeln (lila-blau, Schweif, Einschlag). Phase 2: zusätzlich Feuerwand und Strahlenkreuz.
3. Bei 25 % Leben startet der Enrage sichtbar; danach sind alle Fähigkeiten aktiv und kommen deutlich schneller.
4. Heilung bei Fehlschuss verhält sich genau wie vor dem Umbau.
5. Feuerwand startet zufällig links oder rechts, Vorwarnung am richtigen Rand, fährt über die volle Arenahöhe einmal durch. Ohne Blink wird man immer getroffen, mit Blink im richtigen Moment nie. Ob Blink bereit ist, spielt für das Auslösen keine Rolle.
6. Strahlenkreuz: Warlock teleportiert sichtbar in die Mitte, zeigt die 4 Strahlrichtungen und die Drehrichtung vorab, dreht die Strahlen für `active_sec` mit dem eingestellten Tempo, verblasst und läuft danach normal weiter.
7. Alle Werte stehen kommentiert in den `.tres`-Dateien und wirken nach Änderung.
8. Mit Taste H sind alle neuen Hitboxen sichtbar, F7–F10 funktionieren im Debug-Build.
9. Bewegung, Sprites, Beute, Bestzeiten und Deathknight funktionieren unverändert.
10. Alle Tests grün, keine Fehler/Warnungen im Godot-Output außer der gewollten Blink-Warnung bei falscher Config.

## 12. Offen / später

- Endgültige Schadenswerte, Phasengrenze für Phase 2 (Standard 60 %) und Enrage-Faktoren (Startpunkte fürs Balancing).
- Weitere Warlock-Mechaniken (Teil 2), z. B. Kombinationen im Enrage.
- Sound-Effekte (Vorwarnung, Wand, Strahl-Brummen, Kugel, Enrage), sobald es ein Sound-System gibt.
