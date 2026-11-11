# PRD-Ergänzung – Inventar-Look in Godot wie im Prototyp

**Gehört zu:** `docs/PRD_Inventar_Taschen_Stationen.md` (Phase A)
**Referenz:** `docs/reference/Taschen_Inventar_Prototyp.html` (im Browser öffnen) und `docs/reference/Taschen_Inventar_Prototyp_Referenz.png`
**Stand:** 10.11.2026

## 1. Warum es im Browser moderner aussieht

Der Browser liefert vieles automatisch: weiche, gut geglättete Systemschrift, abgerundete Ecken, Schatten, Farbverläufe und Muster per CSS-Zeile. In Godot sieht alles, was nicht ausdrücklich gestaltet ist, nach Standard aus. Im aktuellen Code (Stand 0.1.7) sind das konkret:

| Befund im Code | Wirkung |
|---|---|
| `grid_item_view.gd` → `_draw()` zeichnet **jede Zelle einzeln** mit eigenem Hintergrund und eigenem Rahmen | Ein Item wirkt wie mehrere Kästchen, nicht wie ein Gegenstand. Das ist der größte Unterschied. |
| Alle Items haben dieselbe Farbe (`tile_background = #1e2638`, Rahmen `#3a4660`) | Nichts ist auf einen Blick unterscheidbar. Im Prototyp hat jedes Item eine eigene Farbe. |
| Grau-blaue Palette (`#262e3f`, `#2a3550`, `#7b8fc0`) in `inventory_grid_ui_config` | Passt nicht zum Smaragd-Look des Prototyps. |
| Keine eigene Schrift im Theme (`theme.tres` setzt nur `default_font_size`) | Godot-Standardschrift, wirkt technischer als Segoe UI/Inter im Browser. |
| `default_texture_filter = Nearest` im Projekt, `snap_2d_transforms_to_pixel = true` | Gut für Pixel-Sprites, aber UI-Nodes ohne eigenen Filter wirken härter. `main.tscn` setzt Linear, Fenster außerhalb davon (Popups, Tooltip, CanvasLayer) erben Nearest. |
| Basisauflösung 1920×1080, Fenster 1280×720, `canvas_items` | 1-px-Linien werden im Fenster auf ca. 0,67 px skaliert und flimmern bzw. verschwinden. |

## 2. Was zu tun ist

### 2.1 Item als ein Block zeichnen (wichtigster Punkt)

Jede Zelle bekommt eine `StyleBoxFlat`, aber **Rahmen und Rundung nur an Außenkanten**. Innen gehen die Zellen nahtlos ineinander über. So funktionieren auch L-Formen und Schuhe.

```gdscript
func _draw() -> void:
	var edge := float(ui_config.cell_size_px)
	var bw := get_border_width_px()
	var r := ui_config.item_corner_radius_px      # 4
	var gap := ui_config.item_gap_px              # 1, Abstand zur Zellkante nur außen
	for cell in _cells:
		var l := not _cells.has(cell + Vector2i.LEFT)
		var rt := not _cells.has(cell + Vector2i.RIGHT)
		var t := not _cells.has(cell + Vector2i.UP)
		var b := not _cells.has(cell + Vector2i.DOWN)
		var sb := _style_for(l, rt, t, b)          # 16 Varianten, einmal gebaut und gecacht
		var rect := Rect2(Vector2(cell) * edge, Vector2(edge, edge)).grow_individual(
			-gap if l else 0.0, -gap if t else 0.0, -gap if rt else 0.0, -gap if b else 0.0)
		draw_style_box(sb, rect)

# _style_for(): StyleBoxFlat mit
#   bg_color = Item-Farbe, border_color = Qualitätsfarbe oder Color(0,0,0,0.45)
#   border_width_left = bw if l else 0 (usw. für alle vier Seiten)
#   corner_radius_top_left = r if (t and l) else 0 (usw. für alle vier Ecken)
#   anti_aliasing = true
```

Die StyleBoxen **nicht in jedem `_draw()` neu anlegen**, sondern pro Item-Farbe/Qualität cachen und bei Änderung neu bauen.

Darüber, als Kind-Nodes:
- `NameLabel` mittig (Schatten statt Outline, siehe 2.3), Kurzname bei ≤ 2 Feldern
- `CountLabel` unten rechts (nur Stapel)
- `MarkLabel` oben links: `▦ 5×4` bzw. `⚒`
- Taschen/Stationen: Streifenmuster als kleine kachelbare Textur (12×12 px, weiß mit 6 % Deckkraft, diagonal) mit `draw_texture_rect(tex, rect, true)` über die Zellen, oder als winziger `CanvasItem`-Shader

### 2.2 Farben aus dem Prototyp (in `inventory_grid_ui_config` bzw. Theme)

| Token | Wert | Verwendung |
|---|---|---|
| bg | `#0c1311` | Bildschirmhintergrund |
| panel | `#14201c` | Fenster |
| panel2 | `#1a2a25` | Fenster-Kopfzeile, Knöpfe |
| line | `#24382f` | Rasterlinien, Ränder |
| cell_bg | `#0b1210` | Rasterfläche |
| accent | `#10b981` | Akzent, geöffnet-Markierung, gewählter Knopf |
| text | `#d7e7df` | Normaltext |
| muted | `#7f978c` | Untertitel, Belegt-Zeile |
| ok / bad / into | `#10b981` / `#ef4444` / `#3b82f6`, Füllung jeweils mit 33 % Deckkraft | Vorschau |
| Qualität | Normal `#6b7280`, Gut `#22c55e`, Erlesen `#3b82f6`, Meisterwerk `#a855f7`, Kunstwerk `#f59e0b` | Rand und Tooltip |

Item-Farben stehen in `ItemDef.color`. Vorschläge aus dem Prototyp: Erz `#7a4f27`, Barren `#c2703d`, Kohle `#3f3f46`, Knochenstaub `#8f8a84`, Essenz `#0e7490`, Kupferrüstung `#8a5230`, Schmuck `#a16207`, Rahmen `#475569`, Erzbeutel `#5b4636`, Rucksack `#4a3b2a`, Schatulle `#6b2d5c`, Schmelzofen `#7c2d12`, Schmiede `#334155`.

### 2.3 Schrift

- **Inter** (Google Fonts, SIL Open Font License, darf in kommerziellen Spielen verwendet werden) als `Regular` und `SemiBold` nach `res://assets/fonts/` legen und in `docs/asset-lizenzen.md` eintragen.
- Import-Einstellungen: Antialiasing *Grayscale*, Hinting *Light*, Subpixel Positioning *Auto*, Multichannel SDF *aus*.
- Im Theme `default_font = Inter-Regular`, für Titel/Item-Namen SemiBold als eigene Theme-Variation.
- Item-Namen: weiß, `font_shadow_color = Color(0,0,0,0.8)`, `shadow_offset_y = 1`, `outline_size = 0`. Outlines wirken schnell altmodisch, ein weicher Schatten nicht.
- Schriftgrößen relativ zur Basis 1920×1080 so wählen, dass sie im Spiel etwa wie im Prototyp wirken (Prototyp: 13 px Text, 11 px Untertitel, 10–11 px Item-Namen bei Zelle 38 px). Zellgröße und Schriftgrößen gemeinsam skalieren, bis der Screenshot passt.

### 2.4 Fenster, Knöpfe, Tooltip (Theme)

`StyleBoxFlat`-Werte für `src/ui/theme.tres`:

| Element | Werte |
|---|---|
| Fenster (`InventoryWindowPanel`) | bg panel, Rand 1 px line, Radius 8, `shadow_size 24`, `shadow_color #00000099`, `shadow_offset (0,10)` |
| Kopfzeile | bg panel2, Radius nur oben 8, Innenabstand 6/10 px |
| Knopf normal / hover / pressed | bg panel2, Rand 1 px line → Rand accent → bg etwas dunkler; Radius 6; Innenabstand 5/10 px |
| Knopf gewählt (Rezept) | bg accent, Schrift `#04120c` |
| `focus` | **leere StyleBox** (`StyleBoxEmpty`). Der Godot-Standard-Fokusrahmen ist ein Hauptgrund für den „alten“ Look. |
| Tooltip (`TooltipPanel`) | bg `#000000E6`, Rand 1 px line, Radius 6, Innenabstand 6/9 px |
| Toast | bg panel2, Rand 1 px accent, Radius 8 |

Projekteinstellung `gui/timers/tooltip_delay_sec` auf ca. `0.05` (Standard 0,5 s fühlt sich träge an) oder den eigenen Tooltip in `item_tooltip.gd` sofort zeigen.

### 2.5 Schärfe

- Alle Inventar-UI-Wurzeln (auch Fenster, Tooltip, Toast auf eigenen CanvasLayern) bekommen `texture_filter = Linear`. Pixel-Sprites im Dungeon behalten Nearest.
- Rasterlinien und Ränder in der Basisauflösung **mindestens 2 px** oder so zeichnen, dass sie auch bei 1280×720 sichtbar bleiben. Immer im Fenstermodus 1280×720 **und** im Vollbild prüfen.

### 2.6 Kleine Bewegungen

Kurze `Tween`s machen den Unterschied zwischen „Programm“ und „Spiel“:
- Hover über Item: Hintergrund 8 % heller, 0,08 s
- Fenster öffnen: `modulate.a` 0 → 1 und `scale` 0,96 → 1 in 0,12 s (`pivot_offset` = Fenstermitte)
- Schon offenes Fenster erneut öffnen: Rand kurz accent (Aufblinken), 0,5 s
- Toast: ein- und ausblenden 0,2 s

Alle Dauern in der Config.

## 3. Arbeitsweise mit Screenshot-Vergleich

1. Debug-Taste (nur Debug-Build, z. B. F12) speichert `get_viewport().get_texture().get_image()` als PNG nach `user://screenshots/`.
2. Nach jedem UI-Schritt Screenshot machen und neben `docs/reference/Taschen_Inventar_Prototyp_Referenz.png` legen.
3. Abweichungen (Abstände, Größen, Farben) über die Config-Werte angleichen, nicht im Code.

## 4. Abnahme

- Ein Item wirkt wie **ein** Block mit abgerundeten Außenecken, auch bei nicht-rechteckigen Formen.
- Jedes Item hat seine Farbe, Name, ggf. Zahl und Markierung, Qualitätsrand.
- Fenster, Knöpfe und Tooltip sehen aus wie im Referenz-Screenshot. Kein Godot-Fokusrahmen sichtbar.
- Bei 1280×720 und im Vollbild sind alle Linien sichtbar und die Schrift scharf.
