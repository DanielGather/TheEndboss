# PRD – UI-Überarbeitung (einheitlich, kompakt, lebendig)

**Projekt:** TheEndboss – Godot 4.7.2 (GDScript)
**Bereich:** gesamte Oberfläche (Menüs, Fenster, Stationen, HUD im Lauf)
**Stand:** 21.11.2026 · Version 1.0
**Gilt zusammen mit:** `CLAUDE.md` im Spielordner (Regeln 1–13), `docs/migration/PATTERNS.md`. Bei Abweichungen gilt der Code; Namen und Pfade hier sind Vorschläge.
**Groß:** 12 Etappen. Je Etappe Tests zuerst, `tools/check.ps1` grün, Commit, Bericht, **Stopp bis „weiter“**.

---

## 0. Entscheidungen (Daniel, 21.11.2026)

| Thema | Entscheidung |
|---|---|
| Ziel | Einfaches, cleanes Design, das alle Infos bereithält, wenn man sie braucht. Übersichtlicher als heute |
| Umfang | **Alles** bekommt dasselbe Design: Hauptrahmen, alle Menüseiten, Fenster/Stationen, HUD im Lauf |
| Skalierung | **Kompakterer Standard + Regler „UI-Größe“** in den Einstellungen. Die Spielwelt bleibt gleich groß |
| Bosse | **Große Kacheln** je Boss. Klick öffnet ein **eigenes Fenster, zweispaltig**: links fest Bild, Bilanz, Stufenwahl, Bewertung, „Kampf beginnen“; rechts Reiter Fähigkeiten, Beute (mit Item-Werten), Stufe, beim Seelenhirten Ausrüstung |
| Symbole | **Lucide-Icons** (SVG, ISC-Lizenz) ins Projekt holen, wenn eine Etappe sie braucht |
| Akzentfarben | Je Boss eine Akzentfarbe (Warlock Violett, Deathknight Eisblau, Seelenhirte Geistergrün); **gilt als Regel 14 für alle neuen Inhalte** |
| Debug | Debug-Spalte als einklappbare Schublade rechts, **F2**, standardmäßig zu |
| Animation | **Lebendig**: Kacheln heben sich bei Hover und das Boss-Bild bewegt sich, Fenster zoomen weich auf, Inhalte erscheinen gestaffelt, Seitenwechsel gleiten, Zahlen zählen hoch. Dazu ein Schalter **„Animationen reduzieren“** |

---

## 1. Ist-Stand (gelesen 21.11.2026)

- Basisauflösung 1920 × 1080, Stretch `canvas_items`, Seitenverhältnis `expand`. Ein Theme (`src/ui/theme.tres`, ~1000 Zeilen, ~45 Typvarianten, Inter). Grundschrift 21 px – auf 1080p wirkt alles groß.
- Hauptszene (`main.tscn`): Kopfzeile (Titel, Gesamtlevel, Version, Einstellungen), links Navigation aus Textknöpfen, Mitte das Panel, rechts im Debug-Build der Item-Geber (nimmt ein Drittel der Breite), Fußzeile (Beenden, Patchnotes).
- Boss-Auswahl (`BossSelectPanel`/`BossSelectRow`): eine Textzeile je Boss mit Stufenknöpfen, Werten, „i“ (Tooltip + `DungeonInfoPopup` mit Seiten Stufe, Beute, Ausrüstung) und „Kampf beginnen“. Die **Fähigkeiten** eines Bosses gibt es nur im Pausenmenü des Kampfes (`build_rules_info()` am Boss-Knoten: `WarlockInfoBuilder`, `DeathknightInfoBuilder`, `SoulShepherdInfoBuilder`).
- Dungeon-Panel: eine Karte je Dungeon mit Stufen, „Schwerer machen“, Bewertung, Vorbereitung.
- Bewegung: einzelne Tweens (Level-up-Karte, Truhen, Toast, Inventar-Fenster), keine gemeinsame Bewegungssprache, keine Hover-Animationen.
- Kameras von Dungeon (`DungeonCamera.fit_to`) und Arena (`BossArena.fit_camera_to`) passen die Welt bei `size_changed` an die sichtbare Fläche an. Ein globaler Maßstab über `Window.content_scale_factor` verkleinert also die ganze Oberfläche (auch Tooltips und HUD), **nicht** die Welt.
- Hinweis: `theme.tres` und `main.tscn` haben ungespeicherte Editor-Änderungen (Umsortierung, `unique_id`). Vor Etappe 2 bitte committen oder verwerfen.

---

## 2. Design-Grundsätze

1. **Eine Hauptaktion je Ansicht.** Ein Primärknopf (Smaragd), alles andere ist sekundär oder ein Textknopf.
2. **Details bei Bedarf.** Übersicht als Kachel, Klick öffnet ein Fenster, Begriffe erklärt das „i“-Tooltip. Nichts Wichtiges nur per Hover.
3. **Gleiche Bausteine überall** (Kap. 4). Keine Sonderlösungen je Seite.
4. **Farben:** Die bestehende Farbwelt bleibt (dunkles Grün-Schwarz, Smaragd-Akzent, Qualitätsfarben). Feste Rollen: Fläche 0/1/2, Rand, Text stark/mittel/schwach, Akzent, Gefahr, Warnung, Bewertung. Text hat mindestens 4,5 : 1 Kontrast.
5. **Typografie:** Inter. Stufen: Titel, Überschrift, Text, Klein, Beschriftung. Zahlen in Werten mit gleich breiten Ziffern.
6. **Abstände** im 4er-Raster (4/8/12/16/24/32).
7. **Bewegung:** Eintreten 180–260 ms ease-out, Austreten ca. 70 % davon, Hover 120–150 ms. Nur Lage, Maßstab und Deckkraft, nie Größe oder Layout. Bewegung erklärt etwas (woher kommt das Fenster, was ist gewählt). „Animationen reduzieren“ zeigt sofort den Endzustand.
8. **Bedienung:** Maus und Tastatur (nur Desktop). Jeder klickbare Baustein hat Hover, Druck, Fokusring und Hand-Cursor; Esc schließt das oberste Fenster.

### 2.1 Design-Grundlage im Theme (Stand Etappe 2)

| Rolle | Wert | Theme |
|---|---|---|
| Grund | `#0C1311` | Fortschrittsbalken-Hintergrund, Fensterränder |
| Fläche | `#14201C` | `PanelContainer`, Knopf normal |
| Fläche gehoben | `#1A2A25` | Knopf Hover |
| Rand / Rand stark | `#24382F` / `#2E4A3F` | Rahmen, Knopf Hover |
| Text / Text schwach | `#E3EFE9` / `#7F978C` (5,4 : 1 auf Fläche) | `Label`, `DimLabel` |
| Akzent / Hover / gedrückt | `#10B981` / `#34D399` / `#0E9F6E` | `PrimaryButton`, `AccentLabel`, Fokusring |
| Gefahr | `#F0616D` | `DangerLabel`, `DangerButton` |

- **Schrift:** Inter; Grundgröße 21 für allen Text (vorher 24 ohne Variante, 21 mit), Namen halbfett (`SlotLabel`), Abschnitt 19, Titel 30, App-Titel 38, Banner 72.
- **Knöpfe:** ohne Variante ruhig (Fläche + Rand); `PrimaryButton` = die eine Hauptaktion (Smaragd); `DangerButton` = Zerstören und Zurücksetzen (roter Rand); `SecondaryButton` ist nur noch ein Alias des ruhigen Knopfes.
- **Schalter und Kästchen** (`CheckButton`, `CheckBox`): ohne Fläche, Lucide-Symbole, an = Akzent, aus = Text schwach.

---

## 3. UI-Größe (Etappe 1)

- `InterfaceConfig` (`src/config/interface_config.gd` + `.tres`), Gruppe „Größe“: `base_content_scale` (Maßstab bei 100 %, Standard 0,8 = 20 % kleiner als bisher), `min_percent` 75, `max_percent` 130, `step_percent` 5, `default_percent` 100. `compute_content_scale(percent)` = Basis × geklemmter Prozentwert / 100.
- `UiSettings` (Domain, Wertobjekt): `scale_percent`, `to_dict`/`from_dict` mit Rückfall auf den Standard bei fehlenden oder kaputten Werten.
- `SettingsRepository`: `load_ui_settings`/`save_ui_settings` (Sektion `interface` in `settings.cfg`). Gehört dem Gerät, nicht dem Spielstand.
- Autoload `InterfaceService` (wie `AudioService`): hält Config, aktuelle Einstellung und Repository, `apply_settings`, `save_settings`, Signal `settings_changed`.
- Die Hauptszene wendet den Maßstab an (`DisplayAdapter.apply_content_scale(window, factor)`, Regel 3) – beim Start und bei jeder Änderung, auch aus dem Pausenmenü.
- Einstellungen-Fenster: Abschnitt **„Darstellung“** mit Regler „UI-Größe“ (75–130 %, Fünferschritte). Er wirkt beim **Loslassen** (sonst wächst der Regler unter der Maus) und sofort bei Pfeiltasten; „Standard“ setzt auch ihn zurück.
- `tools/screenshot.gd` bildet den Maßstab nach, damit Bilder dem Spiel entsprechen.

---

## 4. Bausteine (`src/ui/`)

Jeder Baustein entsteht in der Etappe, die ihn zuerst braucht, damit seine Schnittstelle zum echten Einsatz passt (Entscheidung beim Umsetzen von Etappe 3, 21.11.2026): `UiMotionConfig`, `UiMotion` (Fenster) und „Animationen reduzieren“ in Etappe 3, Seitenwechsel und Marker in 4, `UiTile`, `HoverLift`, `SpritePortrait`, `RatingBadge` und gestaffeltes Erscheinen in 5, `UiModal` und `UiTabs` in 6, `CountUpLabel` in 8. Die `UiMotionConfig` wächst mit (je Baustein eine eigene Gruppe).

| Baustein | Zweck |
|---|---|
| `UiMotionConfig` | Alle Zeiten, Wege und Maßstäbe der Bewegung (Hover, Druck, Fenster, Seitenwechsel, Staffelung, Hochzählen) |
| `UiMotion` | Kleine Helfer: `pop_in`/`pop_out`, `fade_slide_in`, `stagger_in`, `count_up`. Liest „Animationen reduzieren“ |
| `HoverLift` | Hängt an jedem Control: hebt bei Hover/Fokus leicht an, drückt beim Klick ein |
| `UiTile` | Kachel: klick- und fokussierbar, Zustände normal/gewählt/gesperrt, Signal `activated` |
| `UiModal` | Fenster über abgedunkeltem Spiel: Titel, ✕, Inhalt, Fußleiste; zoomt auf, Esc/✕/Klick daneben schließt, läuft in der Pause |
| `UiTabs` | Reiter mit gleitendem Marker |
| `RatingBadge` | Bewertung als Plakette mit Farbpunkt („● Schwer“) |
| `CountUpLabel` | Zahl, die beim Ändern hochzählt |
| `SpritePortrait` | Zeigt einen Clip einer Figur in einem Control; ruht auf Bild 1, spielt bei Hover |

---

## 5. Seiten

### 5.1 Hauptrahmen (Etappe 4)
- Linke Leiste: oben Titel, Gesamtlevel, Version; darunter Gruppen **Kampf** (Boss, Dungeon), **Figur** (Charakter, Talente, Passivbaum), **Konto** (Profil); unten Einstellungen, Patchnotes, Beenden. Kopf- und Fußzeile entfallen.
- Einträge mit Symbol und Text; ein Marker gleitet zum gewählten Eintrag. Seitenwechsel blendet weich über (Deckkraft + 12 px Weg).
- Debug-Spalte wird eine einklappbare Schublade rechts (eigene InputMap-Action, nur Debug-Build), standardmäßig zu.

### 5.2 Boss-Auswahl (Etappen 5–6)
- **Kacheln** im Raster (so viele Spalten, wie passen): Bild des Bosses (`SpritePortrait`, Akzentfarbe je Boss als Hintergrund-Schein), Name, „Stufe x / y“, Siege, Bewertung der höchsten freien Stufe. Hover hebt die Kachel, das Bild bewegt sich. Kacheln erscheinen gestaffelt.
- **Detailfenster** (`UiModal`, zweispaltig):
  - Links fest: großes Bild, Name, Versuche/Siege/Bestzeit, Stufenknöpfe (gesperrte mit Tooltip), Leben/Schaden/Tempo-Faktoren, Affixe als Plaketten, Stärke gegen Ziel als Balken, Bewertung, Primärknopf **„Kampf beginnen“** (auch Enter).
  - Rechts Reiter: **Fähigkeiten** (dieselben Abschnitte wie die Boss-Regeln im Kampf), **Beute** (`BossLootInfoBuilder`, Werte der gewählten Stufe), **Stufe** (`BossTierInfoBuilder`), **Ausrüstung** (nur Seelenhirte). Stufenwechsel frischt rechts weich auf.
  - Die Fähigkeiten kommen ohne die Arena zu laden; dafür braucht `BossEntry` einen Weg zu Gameplay- und Text-Config des Bosses, ohne Werte doppelt zu pflegen (Entwurf in Etappe 6).
  - Umgesetzt (Etappe 6): `BossEntry.build_rules_info()` baut Arena-Szene und Boss, ohne sie in den Baum zu hängen, liest `BossCharacter.build_rules_info()` und gibt beide gleich frei; die Werte bleiben in der Szene des Bosses. Die Reiter folgen der Reihenfolge der Seiten im `BossTierInfoBuilder`: Fähigkeiten, (Ausrüstung), Stärke und Stufen, Beute; die Titel kommen aus `DungeonInfoUiConfig.category_labels`. Fensterkopf (Linie) und Reiter-Strich tragen die Akzentfarbe des Bosses, der Stärke-Balken die Farbe der Bewertung.
- Bild und Akzentfarbe stehen in `BossEntry` (Regel 8).

### 5.3 Dungeon (Etappe 7)
- Gleiches Muster: Kachel je Dungeon (Bild aus seinen Gegnern), Detailfenster links Stufen, „Schwerer machen“, Stärke/Empfohlen/Bewertung, Vorbereitung, aktive Relikte, **„Dungeon betreten“**; rechts Reiter Gegner, Beute, Stufe/Affixe und Verweis auf alle Regeln.
- Umgesetzt (Etappe 7): Stufenwahl mit Pfeilen ◀ Stufe N ▶ statt Knopfreihe (Wunsch von Daniel vom 21.11.2026: ▶ erst, wenn die gewählte Stufe geschafft ist). Die bisherige `DungeonBar` ist die linke Spalte (mit der Vorbereitung darin), rechts Reiter aus `DungeonDetailWindow.TAB_CATEGORIES` (Überblick, Gegner, Elite-Gegner, Affixe, Beute, Stärke und Stufen) und „Alle Regeln“ (die ganze Box als Fenster). Bild und Akzentfarbe in `DungeonDef` (Krypta: Skelett, Knochen-Bernstein).
- Umgesetzt (Etappen 8–12): `CountUpLabel` (Werte und Kennzahlen zählen hoch), Level-Karte, Zurücksetzen in eigenem Abschnitt; Talentknoten mit Hover und Aufleuchten (`UiMotion.flash`), Passivbaum mit Lichtring beim Vergeben; einheitlicher Fensterrahmen über das Theme, gleiches ✕, Patchnotes, Ladefehler und Pausenmenü zoomen auf; Level-up-Karten mit Hover (bewusst ohne Staffelung: gewöhnliche Karten stehen sofort da, legendäre fliegen ein, damit die Wahl im Kampf nicht wartet); Dungeon-Ergebnis zählt hoch; `UiModal` mit Höchstgröße für große Bildschirme.

### 5.4 Charakter und Profil (Etappe 8)
- Charakter: Level-Karte mit Balken, Werteübersicht als ruhiges Raster (Wert zählt bei Änderung hoch), Raster und Verbessern in einheitlichen Rahmen.
- Profil: Kennzahl-Kacheln mit Hochzählen beim Öffnen; die beiden Zurücksetzen-Knöpfe als Gefahr-Knöpfe in einem eigenen Abschnitt.

### 5.5 Talente und Passivbaum (Etappe 9)
- Gleiche Rahmen, Detailbereich als Karte, Knoten mit Hover-Rückmeldung, Freischalten mit kurzem Aufleuchten.

### 5.6 Fenster und Stationen (Etappe 10)
- Taschen, Schmelzofen, Schmiede, Juwelier, Prägen, Einstellungen, Patchnotes, Ladefehler im Look von `UiModal` (gleicher Kopf, ✕, Schatten, Öffnen/Schließen-Animation).

### 5.7 Im Lauf (Etappe 11)
- HUD, Fähigkeitenleiste, Level-up-Karten (gestaffeltes Erscheinen, Hover, Auswahl-Puls), Pausenmenü und Regeln-Fenster als `UiModal`, Ergebnis-Bildschirme mit hochzählenden Zahlen. Nichts darf das Spielfeld verdecken oder vom Ausweichen ablenken.

---

## 6. Etappen

| # | Inhalt | Sichtbar im Spiel |
|---|---|---|
| 1 | UI-Größe: Config, Einstellung, Speicher, Autoload, Regler, Anwendung, Screenshot-Werkzeug | Alles 20 % kleiner; Regler „UI-Größe“ |
| 2 | Theme vereinheitlichen: Farbrollen, Typo-Stufen, Abstände, Knöpfe (primär/sekundär/Gefahr), Fokusring, Plaketten. Ungenutzte Varianten zusammenführen | Ruhigerer, einheitlicher Look überall |
| 3 | `UiMotionConfig`, `UiMotion` (Fenster auf-/zuzoomen), Schalter „Animationen reduzieren“; Einstellungen-Fenster als erster Nutzer | Einstellungen zoomen auf; Schalter |
| 4 | Hauptrahmen (5.1) | Neue Leiste, gleitender Marker, Seitenwechsel, Debug-Schublade |
| 5 | Boss-Kacheln (5.2); bis Etappe 6 steht unter den Kacheln die Zeile des gewählten Bosses (Stufen, „Kampf beginnen“), damit das Spiel dazwischen spielbar bleibt | Kacheln mit bewegtem Bild |
| 6 | Boss-Detailfenster (5.2) | Fenster mit Reitern und Kampf-Knopf |
| 7 | Dungeon (5.3) | Kachel + Fenster |
| 8 | Charakter, Profil (5.4) | Hochzählende Werte, neue Rahmen |
| 9 | Talente, Passivbaum (5.5) | Neue Rahmen, Hover, Aufleuchten |
| 10 | Fenster und Stationen (5.6) | Einheitliche Fenster |
| 11 | Im Lauf (5.7) | HUD, Karten, Pause, Ergebnis |
| 12 | Durchsicht aller Seiten (Screenshots 1920 × 1080 und 2560 × 1440 bei 75/100/130 %), Kontrast, Fokus, Tastatur, CHANGELOG, Aufräumen | – |

Je Etappe: Tests zuerst, Logik und Szenen in getrennten Commits (Regel 7), Zahlen in Configs mit `##`-Kommentar, `validate()` je neuer Config, Screenshot-Vergleich vorher/nachher im Bericht.

---

## 7. Nicht Teil

- Keine neuen Spielmechaniken, keine Werte-, Balancing- oder Power-Budget-Änderungen (Regel 13 bleibt unberührt).
- Bestehende Texte bleiben; neu sind nur Texte der neuen Bausteine.
- Kein Mobil/Touch.

---

## 8. Offene Fragen

Alle vier am 21.11.2026 beantwortet (siehe Kap. 0): Lucide-Icons ja, Akzentfarben ja (Regel 14), Debug-Schublade mit F2, die Editor-Neuspeicherung von `theme.tres`/`main.tscn` ist eingecheckt (`9db5867`).
