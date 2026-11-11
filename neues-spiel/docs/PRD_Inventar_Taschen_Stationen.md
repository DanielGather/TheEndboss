# PRD – Inventar 2.0: Beschriftung, Taschen, Stationen

**Projekt:** TheEndboss (Godot 4.7.2, GDScript) · Projektordner `C:\Programmieren\Privat\TheEndboss\neues-spiel`
**Stand:** 10.11.2026 · Version 1.0 · Basis: Spielversion 0.1.7
**Vorlage:** HTML-Prototyp `docs/reference/Taschen_Inventar_Prototyp.html` (im Browser öffnen). Optik und Bedienung des Prototyps sind die Zielvorgabe. Daniel hat sie freigegeben: „genau so“.

---

## 1. Ziel

Das Formen-Inventar wird lesbar und wird zum Zentrum des Spiels:

1. **Jedes Item zeigt, was es ist:** Name als Schriftzug im Item, Mengenzahl, kleine Markierungen (Größe der Tasche, Stations-Symbol), Qualitätsrand, Hover-Fenster mit allen Infos.
2. **Taschen** haben ein eigenes Innenraster (innen größer als außen, mit Filter). Sie öffnen sich per **Doppelklick** oder **Rechtsklick** als Fenster.
3. **Stationen** (Schmelzofen, Schmiede, später Juwelier) liegen als Items im Lager, belegen dort Platz und öffnen ein Arbeitsfenster mit Eingabe-, Zusatz- und Ausgabefächern sowie Knöpfen. Hergestellt wird **sofort** (keine Herstellzeit, siehe `00_PROJEKT_KONTEXT_TECHNIK.md`).

Umgesetzt wird in **drei Phasen**. Jede Phase ist für sich spielbar und einzeln per Feature-Flag abschaltbar.

| Phase | Inhalt | Risiko |
|---|---|---|
| **A – Darstellung** | Beschriftung, Markierungen, Hover-Fenster, Belegt-Anzeige, Fenster-System | gering, ändert keine Spielregeln |
| **B – Taschen** | Taschen mit Innenraster, Materialien im Lager, Stapeln, Hineinziehen, Shift-Klick | mittel (Spielstand-Migration) |
| **C – Stationen** | Schmelzofen und Schmiede als Items, Zusatzmaterialien, Qualität bei Rüstung, danach Juwelier | hoch (ersetzt Navigations-Module) |

---

## 2. Entscheidungen, die dieses PRD trifft

Diese Punkte ändern Regeln aus `00_PROJEKT_KONTEXT_TECHNIK.md`. Nach der Umsetzung muss die Kontext-Datei angepasst werden.

1. **Materialien liegen im Lager** (ab Phase B). Die bisherige Regel „im Inventar liegt nur Ausrüstung“ entfällt. Das Loot-Panel (Material-Inventar 4×4) wird abgelöst: Beute landet im Lager bzw. in passenden Taschen.
2. **Materialien stapeln** pro Feld (Obergrenze je Item in der Config).
3. **Taschen und Stationen dürfen nur direkt im Lager liegen**, nicht im aktiven Raster und nicht in anderen Taschen (keine Verschachtelung).
4. **Rüstung aus der Schmiede bekommt Qualität** (ab Phase C), wie bisher nur Schmuck. Zusatzmaterialien verschieben die Chancen.
5. **Kein Verlust beim Tod.** Dieses PRD führt keinen Lauf-Rucksack und kein Risiko ein.

---

## 3. Phase A – Darstellung und Fenster-System

### 3.1 Item-Darstellung im Raster

Jedes Item im Raster (aktives Raster, Lager, Taschen, Stationsfächer) wird so gezeichnet wie im Prototyp:

| Element | Regel |
|---|---|
| Hintergrund | Farbe je Item (`ItemDef.color`), abgerundete Ecken, 1 px Abstand zur Zellkante |
| Schriftzug | Mittig, weiß mit dunklem Schatten. Items mit **≤ 2 Feldern** zeigen `short_name`, größere den vollen `display_name`. Bei 1×1-Items kleinere Schrift (Config). Zu langer Text wird abgeschnitten, nie umgebrochen über die Item-Grenze. |
| Mengenzahl | Unten rechts, nur bei stapelbaren Items |
| Markierung oben links | Taschen: `▦ 5×4` (Innengröße). Stationen: `⚒` |
| Muster | Taschen und Stationen bekommen ein dezentes diagonales Streifenmuster, damit man sie sofort von Ausrüstung unterscheidet |
| Qualitätsrand | Rand in der Farbe der Qualitätsstufe (ab „Gut“). „Normal“ ohne farbigen Rand. Farben aus der bestehenden Qualitäts-Config übernehmen. |
| Geöffnet-Markierung | Ist das Fenster einer Tasche/Station offen, bekommt ihr Item einen grünen Innenrand (Smaragd) |

Raster-Hintergrund: dunkle Fläche mit feinen Zelllinien. Unter jedem Raster eine kleine graue Zeile **„Belegt X / Y Felder“**.

### 3.2 Hover-Fenster (Tooltip)

Beim Überfahren eines Items (nicht während des Ziehens) erscheint neben der Maus ein dunkles Fenster:

- **Name** fett, dahinter die **Qualität** in ihrer Farbe (falls vorhanden)
- grau: **Kategorie · Größe** (z. B. „Material · 1×1“, „Tasche · 2×2“)
- bei Stapeln: „27 / 50 im Stapel“
- bei Taschen: „Innen 5×4 · Materialien“
- Ausrüstung/Schmuck: Werte des Items inkl. Qualität, Upgrade, Rahmenbonus (vorhandene Berechnung nutzen)
- Beschreibung (`ItemDef.description`)
- bei Taschen/Stationen kursiv: „Doppelklick oder Rechtsklick öffnet“

Das Fenster bleibt im Bildschirm (am Rand umklappen). Verzögerung über Config, Standard 0 ms wie im Prototyp.

### 3.3 Bedienung

| Eingabe | Wirkung |
|---|---|
| Linksklick + Ziehen | Item aufnehmen (wie bisher) mit grün/rot-Vorschau |
| **R** / **F** beim Ziehen | Drehen / Spiegeln (wie bisher) |
| **Doppelklick** | Tasche/Station öffnen. Ist das Fenster schon offen: nach vorne holen und kurz grün aufblinken lassen |
| **Rechtsklick** | Tasche/Station: öffnen. Ausrüstung/Schmuck: wie bisher das Verbessern-Fenster |
| **Shift + Klick** | Schnell verschieben (ab Phase B, siehe 4.4) |
| **Esc** | Oberstes offenes Taschen-/Stationsfenster schließen. Ist keines offen, wie bisher (Pausen-/Zurück-Verhalten) |

Ein Ziehen beginnt erst ab 4 px Mausweg (Config), damit Doppelklicks nicht als Ziehen gelten.

### 3.4 Fenster-System

Neue wiederverwendbare Szene **`InventoryWindow`**:

- Kopfzeile: Titel (Item-Name), dahinter grau der Ort („· in Lager“), rechts ein **✕**-Knopf
- Kopfzeile ziehbar, Fenster bleibt im Bildbereich
- Inhalt: ein oder mehrere Raster mit grauer Überschrift darüber und Belegt-Zeile darunter, darunter eine Knopfleiste
- Klick ins Fenster holt es nach vorne

Lager und aktives Raster sind **feste Fenster** (ohne ✕), sie liegen immer hinter den geöffneten Fenstern.

**Zwei Öffnen-Modi** (Einstellung, gespeichert in `LocalSettingsRepository`, nicht im Spielstand):
- **Schwebend** (Standard): Fenster öffnet sich rechts neben der Maus, verschiebbar
- **Seitenleiste**: Fenster stapeln sich in einer Spalte rechts

Umschalten über einen Knopf im Inventar-Bildschirm („Öffnen als: schwebende Fenster / Seitenleiste rechts“).

### 3.5 Kurzmeldungen (Toast)

Unten mittig, ca. 1,8 s sichtbar, z. B. „→ Erzbeutel“, „Lager voll!“, „Kupferhut – Erlesen!“, „16 Barren geschmolzen“. Wiederverwendbarer Node `ToastLabel`, Dauer in der Config.

### 3.6 Look

Dunkles Smaragd-Theme wie im Spiel und im Prototyp: Panelfarbe dunkelgrün-grau, Rahmenlinien gedämpft, Akzent Smaragdgrün. Knöpfe: dunkel, dünner Rand, bei Hover Rand in Akzentfarbe; ausgewählter Knopf (z. B. Rezept) vollflächig Akzentfarbe mit dunkler Schrift. Alle Farben im bestehenden Theme bzw. in `inventory_ui_config.tres`, nicht im Code.

---

## 4. Phase B – Taschen

### 4.1 Taschen-Items (Startumfang)

| Item | Außen | Innen | Erlaubt |
|---|---|---|---|
| Erzbeutel | 2×2 | 5×4 | Materialien |
| Lederrucksack | 3×3 | 5×5 | Materialien, Ausrüstung, Schmuck, Rahmen |
| Schmuckschatulle | 2×1 | 3×3 | Schmuck |

Werte nur in den `.tres`-Dateien. Herkunft der Taschen in v1: Startausstattung bei neuem Spielstand und bei Migration (siehe 6). Taschen als Boss-/Elite-Beute oder über einen Beruf kommen in einem späteren PRD.

### 4.2 Regeln

- Ein Item darf in ein Raster, wenn der Filter des Rasters seine **Kategorie** oder seine **Item-ID** enthält (leerer Filter = alles erlaubt).
- Taschen und Stationen: nur im Lager.
- Aktives Raster: nur Ausrüstung, Schmuck, Rahmen (wie bisher).
- Der Inhalt einer Tasche gehört zur Tasche. Wird die Tasche im Lager verschoben, bleibt alles drin. Ein offenes Fenster bleibt beim Verschieben offen.
- Werte zählen weiterhin nur im aktiven Raster.

### 4.3 Hineinziehen auf eine Tasche/Station

Lässt man ein Item **auf** einer Tasche oder Station los, wird es automatisch hineingelegt:
- Vorschau **blau** über der Tasche, wenn es passt; **rot**, wenn nicht (Filter oder kein Platz)
- Platzierung: zuerst auf vorhandene Stapel gleicher Art, dann erstes freies Feld (von oben links, auch gedreht)
- Passt nur ein Teil eines Stapels, bleibt der Rest am Ursprungsort, Toast „Nicht alles passte hinein“

Gleiches Item auf einen nicht vollen Stapel ziehen = **zusammenlegen** (blaue Vorschau).

### 4.4 Shift + Klick

- Item im **Lager**: wandert ins oberste offene Fenster, das es annimmt (Tasche bzw. Eingabe-/Zusatzfach einer Station). Nimmt keines an und ist es Ausrüstung/Schmuck/Rahmen → ins aktive Raster.
- Item **woanders** (Tasche, Station, aktives Raster): wandert ins Lager.
- Kein Platz: Toast „Kein passender Platz in offenen Fenstern“.

### 4.5 Materialien und Stapel

| Item | Stapel |
|---|---|
| Kupfererz | 50 |
| Kupferbarren | 20 |
| Eisen-/Mithrilerz (falls vorhanden) | 50 |

Dungeon-Beute geht am Laufende in dieser Reihenfolge: passende **Spezialtaschen** (z. B. Erzbeutel) → Lager. Passt etwas nicht mehr: Toast „Lager voll – X Erz verloren“. (Ein Sortier-Bildschirm nach dem Lauf ist bewusst nicht Teil dieses PRD.)

Start-Lagergröße bleibt vorerst **12 × 12** (Config). Ob es kleiner startet und ausgebaut wird, wird nach dem Spieltest von Phase C entschieden.

---

## 5. Phase C – Stationen

### 5.1 Allgemein

- Stationen sind Items (`category = station`) und liegen nur im Lager.
- Jede Station hat **eigene Fächer** (kleine Raster mit Filter), deren Inhalt zur Station gehört und gespeichert wird.
- Herstellen ist **sofort**. XP, Berufs-Level und Freischaltungen bleiben wie bisher (Schmelze/Schmiede/Juwelier-Level).
- Mit Flag `stations_in_inventory = true` verschwinden die Navigations-Einträge Schmelze und Schmiede. Mit `false` läuft alles wie heute.

### 5.2 Schmelzofen (4×3)

| Fach | Größe | Erlaubt |
|---|---|---|
| Eingabe | 3×2 | Erz |
| Zusatz | 2×1 | Glutkohle |
| Ausgabe | 3×2 | Barren |

- Infozeile: „Im Ofen: 57 Erz, 2 Kohle → ergibt 6 Barren“ und grau die Regel „10 Erz = 1 Barren · mit Glutkohle nur 7 Erz (1 Kohle pro Barren)“
- Knöpfe: **Alles Erz einfüllen** (holt Erz aus Lager und allen Taschen), **1 Barren**, **Alles schmelzen**, **Ausgabe → Lager**
- Ausgabe voll → Schmelzen stoppt, Toast „Ausgabe voll – erst leeren“
- Eisen/Mithril: gleiche Station, welches Erz zu welchem Barren wird, steht im Rezept. Level-Sperren wie bisher.

### 5.3 Schmiede (3×3)

| Fach | Größe | Erlaubt |
|---|---|---|
| Barren | 2×2 | Barren |
| Zusatz | 2×1 | Knochenstaub, Geisteressenz |
| Fertig | 4×4 | Ausrüstung |

- Rezeptliste als Knopf-Spalte („Kupferhut · 3 Barren“ …), gewählter Rezeptknopf hervorgehoben. Gesperrte Rezepte grau mit „ab Lvl X“.
- Infozeile: gewählter Zusatz (1 pro Schmieden), Barren im Fach, darunter die **Qualitätschancen in Farbe**, live aktualisiert
- Knöpfe: **Barren einfüllen**, **Schmieden**, **Fertiges → Lager**
- Fehlermeldungen als Toast: zu wenig Barren, Fertig-Fach voll

Qualitätstabellen (Vorschlag aus dem Prototyp, nur Config):

| Zusatz | Normal | Gut | Erlesen | Meisterwerk | Kunstwerk |
|---|---|---|---|---|---|
| keiner | 75 % | 20 % | 5 % | 0 % | 0 % |
| Knochenstaub | 45 % | 35 % | 15 % | 4,5 % | 0,5 % |
| Geisteressenz | 20 % | 35 % | 30 % | 13 % | 2 % |

Qualitätsboni für Rüstung wie bei Schmuck (+5 / +10 / +20 / +30 %). Kunstwerk-Rüstung hat in v1 **keinen Spezialeffekt** (offener Punkt). Die bestehende Level-Abstand-Regel und Meisterwerk-Garantie gelten nur für Schmuck, bis anders entschieden.

### 5.4 Neue Materialien (Drops)

| Item | Stapel | Quelle (Vorschlag, Config) | Zweck |
|---|---|---|---|
| Glutkohle | 20 | Elites, kleine Chance bei allen Gegnern | Schmelzofen |
| Knochenstaub | 20 | Skelett, Skelett-Schütze | Schmiede |
| Geisteressenz | 10 | Kultist/Ghostfire-Magier, selten | Schmiede |

Drop-Chancen in der bestehenden Drop-Config der Gegner.

### 5.5 Juwelier-Station (letzter Schritt von Phase C)

Gleiche Bauweise: Fächer für Barren und Zusatz, Rezeptliste mit den Gruppen Schmuck / Groß / Klein / Mehrfach, Chancenzeile, Knöpfe wie Schmiede. Die bestehende Juwelier-Logik (Qualität, Level-Abstand, Garantie, Kunstwerk-Effekte, Rahmenkosten) wird **wiederverwendet**, nicht neu geschrieben. Größe der Station: 3×3 (Config). Erst umsetzen, wenn Schmelzofen und Schmiede getestet sind.

---

## 6. Spielstand & Migration

- Neue Schema-Version. Raster werden als verschachtelte Container gespeichert:

```
container = { id, size, items: [ { uid, item_id, pos, rotation, mirrored, count, quality, upgrade, inner: container?, slots: {name: container}? } ] }
```

- **Migration alter Spielstände:**
  1. Lager und aktives Raster unverändert übernehmen
  2. Materialien aus dem Loot-Panel ins Lager bzw. in einen neuen Erzbeutel legen
  3. Jeder Spielstand bekommt einmalig: Erzbeutel, Lederrucksack, Schmuckschatulle; ab Phase C zusätzlich Schmelzofen und Schmiede
  4. Ist nicht genug Platz: Lager für diesen Spielstand vorübergehend vergrößern (lieber zu groß als Items verlieren)
- Neue Spielstände starten mit derselben Ausstattung (Config `starting_inventory.tres`).

---

## 7. Technik (Godot)

### 7.1 Resources (alle Spielwerte hier, keine Magic Numbers)

| Datei | Inhalt |
|---|---|
| `ItemDef` (bestehend, erweitern) | `display_name`, `short_name`, `category` (`material`, `gear`, `jewel`, `frame`, `bag`, `station`), `color`, `description`, `stack_max` (0 = nicht stapelbar), `container_def: ContainerDef`, `station_def: StationDef` |
| `ContainerDef.tres` | `size: Vector2i`, `accepted_categories: Array[StringName]`, `accepted_item_ids: Array[StringName]` |
| `StationDef.tres` | `station_type`, Fächer (Name → `ContainerDef`), Rezeptliste, Quality-Tabellen je Zusatz |
| `res://data/inventory/inventory_ui_config.tres` | Zellgröße (Standard 38 px), Farben, Schriftgrößen, Muster, Tooltip-Verzögerung, Doppelklick-Zeit (380 ms), Zieh-Schwelle (4 px), Toast-Dauer |
| `res://data/inventory/smelter_config.tres` | Erz pro Barren (10), mit Glutkohle (7), Kohle pro Barren (1) |
| `res://data/inventory/forge_quality.tres` | Tabellen aus 5.3 |
| `res://data/inventory/starting_inventory.tres` | Startausstattung |

### 7.2 Szenen & Skripte (Vorschlag)

```
res://features/inventory/
  model/
    item_instance.gd          ← uid, item_id, count, quality, inner, slots …
    item_container.gd         ← Raster-Logik: accepts(), can_place(), find_spot(), insert(), take(), count_of(), used_cells()
    inventory_service.gd      ← Autoload: alle Container, locate(uid), quick_move(), Beute einsortieren, Signale
  ui/
    grid_view.tscn/.gd        ← zeichnet ein Raster + Items (_draw oder Kind-Controls), Belegt-Zeile
    item_view.tscn/.gd        ← Farbe, Schriftzug, Zahl, Markierung, Qualitätsrand, Muster
    item_tooltip.tscn/.gd     ← Hover-Fenster
    inventory_window.tscn/.gd ← Fenster mit Kopfzeile, ✕, Ziehen, Inhalt
    window_manager.gd         ← offene Fenster, Reihenfolge, Esc, Modus schwebend/Seitenleiste
    drag_controller.gd        ← bestehendes Drag & Drop erweitern: Hineinziehen, Zusammenlegen, blaue Vorschau
    toast_label.tscn/.gd
  stations/
    smelter_panel.tscn/.gd
    forge_panel.tscn/.gd
    jeweler_panel.tscn/.gd    ← Phase C, letzter Schritt
```

- `item_container.gd` ist **reine Logik ohne UI** und vollständig mit Tests abgedeckt (wie die bestehenden ca. 4.000 Tests).
- UI hört auf Signale von `inventory_service` (`container_changed(container_id)`) und zeichnet nur betroffene Raster neu.
- Feature-Flags in `feature_flags.tres`: `inventory_labels` (A), `inventory_bags` (B), `stations_in_inventory` (C).
- Bestehende Ordnerstruktur und Namen im Projekt haben Vorrang vor diesem Vorschlag. Vorhandenen Inventar-Code erweitern statt doppelt bauen.

---

## 8. Akzeptanzkriterien

**Phase A**
1. Jedes Item zeigt Farbe, Schriftzug (kurz bei ≤ 2 Feldern), bei Stapeln die Zahl unten rechts.
2. Schmuck/Rüstung mit Qualität ab „Gut“ hat einen farbigen Rand.
3. Hover zeigt Name, Qualität, Kategorie · Größe, Werte bzw. Stapel, Beschreibung. Das Fenster ragt nie aus dem Bild.
4. Unter jedem Raster steht „Belegt X / Y Felder“ und stimmt.
5. Ziehen, Drehen (R), Spiegeln (F), grün/rot-Vorschau funktionieren wie vorher. Ein Doppelklick löst kein Ziehen aus.
6. Lager und aktives Raster sehen aus wie im Prototyp (Kopfzeile, Untertitel, Raster, Belegt-Zeile).

**Phase B**
7. Doppelklick und Rechtsklick öffnen eine Tasche als Fenster, ein zweiter Doppelklick holt es nach vorne und lässt es aufblinken. ✕ und Esc schließen.
8. Das Item einer offenen Tasche ist grün umrandet. Der Fenstertitel zeigt den Ort.
9. Erzbeutel nimmt nur Materialien, Schatulle nur Schmuck. Taschen/Stationen lassen sich nirgends außer im Lager ablegen.
10. Ein Item auf eine Tasche ziehen legt es hinein (blaue Vorschau) oder zeigt rot, wenn es nicht passt.
11. Gleiche Materialien stapeln bis zur Obergrenze, Restmengen bleiben erhalten.
12. Shift + Klick verschiebt wie in 4.4 beschrieben.
13. Umschalten schwebend/Seitenleiste funktioniert und bleibt nach Neustart erhalten.
14. Dungeon-Beute landet in Erzbeutel bzw. Lager. Alte Spielstände laden ohne Itemverlust.

**Phase C**
15. Schmelzofen und Schmiede liegen als Items im Lager und öffnen ihr Arbeitsfenster.
16. „Alles Erz einfüllen“ holt Erz aus Lager und allen Taschen. „Alles schmelzen“ macht aus 10 Erz (7 mit Kohle) je 1 Barren und stoppt bei voller Ausgabe.
17. Die Schmiede zeigt die Chancen passend zum Zusatz, verbraucht 1 Zusatz pro Schmieden und erzeugt Rüstung mit Qualität.
18. XP und Berufs-Level steigen wie bisher, gesperrte Rezepte sind grau.
19. Mit `stations_in_inventory = false` ist alles wie in 0.1.7.

---

## 9. Umsetzungsreihenfolge

1. `item_container.gd` + Tests (Platzieren, Filter, Stapeln, find_spot mit Drehung, insert/take)
2. Phase A: `item_view`, `grid_view`, Tooltip, Belegt-Zeile, `inventory_window`, `window_manager`, Toast → **Spieltest**
3. Phase B: Taschen-Defs, Hineinziehen, Zusammenlegen, Shift-Klick, Materialien ins Lager, Migration → **Spieltest**
4. Phase C: Schmelzofen → Schmiede (+ neue Drops, Qualität Rüstung) → **Spieltest** → Juwelier-Station
5. `00_PROJEKT_KONTEXT_TECHNIK.md` und `01_STAND_IMPLEMENTIERT.md` aktualisieren, Patchnotes schreiben

---

## 10. Offene Punkte

- Start-Lagergröße: bleibt 12×12 oder kleiner mit Ausbau über Eisen/Mithril?
- Herkunft weiterer Taschen (Boss-/Elite-Beute oder eigener Beruf)?
- Kunstwerk-Effekte für Rüstung?
- Sortier-Bildschirm nach dem Dungeon-Lauf?
- Stapel teilen (z. B. Strg + Ziehen = halber Stapel)?
- Komfort später: „Automatisch sortieren“ pro Tasche, Taschen umbenennen/einfärben.
