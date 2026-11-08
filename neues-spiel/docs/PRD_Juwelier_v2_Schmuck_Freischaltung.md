# PRD – Juwelier v2: Schmuck, Rahmen-Freischaltung, neue XP-Kurve (Godot 4)

**Projekt:** TheEndboss – Godot 4.7.2 (GDScript)
**Stand:** 07.11.2026 · Version 1.0
**Grundlage:** `01_STAND_IMPLEMENTIERT.md` (Ist-Stand 0.1.4), `PRD_Juwelier_Rahmen_Bonusfelder.md`, `PRD_Rahmenkatalog.md`. Es gelten die Regeln aus `CLAUDE.md` im Repository (besonders Regel 4, 5, 6, 8, 12).
**Vorbereitet für:** das spätere PRD „Crafting-Qualität“ (Abschnitt 8). Dieses PRD baut die Qualität **nicht**.

---

## 1. Ziel

Der Juwelier soll ein Beruf sein, den man dauerhaft levelt, nicht nur ein paar Rahmen herstellt.

1. **Schmuck** (neu): kleine Ausrüstung mit Krit-Werten. Wird immer wieder hergestellt und ist die Haupt-XP-Quelle. Ringe passen in die 1×1-Bonusfelder der Fassungs-Rahmen.
2. **Rahmen-Freischaltung:** Rahmen werden mit dem Juwelier-Level freigeschaltet und geben deutlich mehr XP (Meilensteine).
3. **Neue XP-Kurve** für den Juwelier, ohne den Knick bei Level 9→10. Ziel: Level 13 nach ca. 140 Schmuckstücken plus je einem Rahmen jeder Sorte.

Kein neues System, nur neue Items, Rezepte und Config-Werte. Es läuft über den bestehenden Weg `JewelcraftingCraft` (`plan_*`/`apply_*`).

## 2. Scope

**In Scope:** 3 Schmuck-Items mit Rezepten und Upgrade-Einträgen, `required_level` aller Rahmen, neue XP und Kosten der Rahmen, neue `xp_per_level` des Juweliers, Anzeige im Juwelier-Fenster (Gruppe „Schmuck“), Regeln-Fenster/Tooltips, Patchnotes.

**Out of Scope (später):** Qualitätsstufen beim Craften (eigenes PRD), Talente, Edelsteine/Rohsteine als Drop und Schleifen, Eisen-/Mithril-Schmuck und -Rahmen, Spezialeffekte von Rahmen.

## 3. Schmuck (neu)

Neue `GridEquipmentItemDef`-Ressourcen unter `src/config/items/`, Rezepte als `JewelcraftingRecipeDef` unter `src/config/recipes/`. Alle Werte sind Startwerte fürs Balancing.

| ID | Name | Slot | Form | Werte | Juwelier-Level | Kosten | XP |
|---|---|---|---|---|---|---|---|
| `copper_ring` | Kupferring | `RING` | 1×1 | +1,5 % Krit-Chance | 1 | 2 Kupferbarren | 10 |
| `copper_necklace` | Kupferkette | `NECK` | 1×2 (senkrecht) | +5 % Krit-Schaden | 3 | 3 Kupferbarren | 15 |
| `copper_signet_ring` | Kupfer-Siegelring | `RING` | 1×1 | +1 % Krit-Chance, +3 % Krit-Schaden | 8 | 4 Kupferbarren | 20 |

Zum Vergleich: Warlock-Ring +5 % Krit-Chance, Warlock-Halskette +20 % Krit-Schaden. Kupferschmuck bleibt bewusst deutlich darunter.

- Die Werte stehen am Item (`stats`, wie bei allen Ausrüstungsteilen). Im Dungeon laufen sie wie gewohnt durch `dungeon_stat_weights.tres`.
- Hergestellter Schmuck landet im **Lager** (wie Rahmen und Schmiede-Items). Ist kein Platz frei, gilt der bestehende Fehlercode `JEWELCRAFTING_STORAGE_FULL`.
- Jedes Schmuckstück bekommt einen Eintrag in `item_upgrade_config.tres` mit Stufen nach dem Muster der Kupferteile (gleiche Schrittzahl, Prozent und Kosten in Kupferbarren). Grund: Der bestehende Test verlangt für jede Ausrüstung einen Upgrade-Eintrag.
- Icons: Einträge in `item_icon_config.tres`. Solange es keine Grafik gibt, reichen Platzhalter-Farbe und Kürzel wie bei den Rahmen.
- Schmuck zählt für `equipment_crafted_count` (Profil), genau wie Schmiede-Items.

## 4. Rahmen: Freischaltung, Kosten, XP

`required_level` in `src/config/recipes/craft_copper_*_frame.tres`. XP und Kosten nach Gruppe (Klein / Mehrfach / Groß, `catalog_group` 1 / 2 / 0):

| Gruppe | Kosten | XP |
|---|---|---|
| Klein | 10 Kupferbarren | 25 |
| Mehrfach | 15 Kupferbarren | 35 |
| Groß (inkl. Keilrahmen) | 20 Kupferbarren | 60 |

Der Keilrahmen sinkt damit von 30 auf 20 Barren, damit alle großen Rahmen einheitlich sind.

| Juwelier-Level | Rahmen |
|---|---|
| 1 | Fassung, Schiene, Stab, Kupferner Keilrahmen |
| 2 | Winkel, Achteck |
| 3 | Doppelfassung, Zickzack |
| 4 | T-Stück, Stiefel |
| 5 | Kreuz, Riegel |
| 7 | Schräge Doppelfassung, Kristall |
| 9 | Dreifachfassung, Treppe |
| 11 | Säulenrahmen, Brust und Ring |
| 13 | Blitz |

Die Level 14–20 bleiben frei für spätere Eisen- und Mithril-Rahmen und -Schmuck.

## 5. Neue XP-Kurve Juwelier

`src/config/skills/jewelcrafting.tres`, `xp_per_level` (19 Einträge, Index 0 = Level 1→2):

```
[60, 90, 120, 150, 180, 200, 220, 240, 260, 280, 290, 310, 350, 400, 450, 520, 600, 700, 800]
```

- Summe bis Level 13 = 2.400 XP. Das entspricht etwa je einem Rahmen jeder freigeschalteten Sorte (ca. 650 XP) und ca. 140 Schmuckstücken.
- Schmiede- und Schmelz-Kurve bleiben unverändert. Der Knick in der Schmiede-Kurve (1600 → 1255) ist ein eigener Punkt für später.
- Bestehende Spielstände: Das Level wird beim Laden aus den gespeicherten XP neu berechnet, wenn der Code das so macht. Wird das Level gespeichert, steht der Spieler auf seinem alten Level mit unveränderten XP. Beides ist in Ordnung, es braucht keine Migration. Kurz prüfen und im Bericht nennen.

## 6. Oberfläche

- **Juwelier-Fenster:** neue Gruppe **„Schmuck“** vor den Rahmen-Gruppen. Sortierung in jeder Gruppe nach `required_level`, dann wie bisher. Dazu braucht es einen neuen `catalog_group`-Wert oder ein eigenes Feld, je nachdem, was zur bestehenden Struktur passt. Die Beschriftung kommt aus `jewelcrafting_ui_config.tres`.
- Gesperrte Rezepte zeigen wie bisher „ab Level X“ und sind abgeblendet. Die Detailansicht von Schmuck zeigt die Werte des Items (`ItemStatList`) wie bei der Schmiede.
- **Level-up-Hinweis** (klein, falls einfach umsetzbar): Wenn ein Level-up neue Rezepte freischaltet, nennt die Meldung sie („Neu: Kreuz, Riegel“). Wenn das mehr als eine kleine Änderung an `GameEvent.level_up` ist, kommt es auf „später“.
- **Regel 12:** Die Werte Krit-Chance und Krit-Schaden sind im Regeln-Fenster schon erklärt. Schmuck braucht keinen eigenen Eintrag, außer der Builder listet Items auf.

## 7. Technik-Hinweise

- Keine neuen Klassen nötig. Bestehende Muster: `GridEquipmentItemDef`, `JewelcraftingRecipeDef`, `GameContent.validate()` (muss mit den neuen Items und Rezepten grün sein).
- `GameContent.validate()` prüft heute, dass Juwelier-Rezepte Rahmen ergeben. Falls das zutrifft, so erweitern, dass ein Juwelier-Rezept **Rahmen oder Schmuck** (Slot `RING`/`NECK`) ergeben darf. Andere Ausrüstung bleibt verboten.
- Reihenfolge der Commits (Regel 7): (1) Items + Upgrade-Einträge + Icons, (2) Rezepte + Validierung, (3) Rahmen-Level/Kosten/XP, (4) XP-Kurve, (5) UI-Gruppe „Schmuck“ (Szene getrennt von Logik), (6) Patchnotes 0.1.5 + `config/version` in `project.godot`. Dabei die doppelte Überschrift „0.1.4“ im CHANGELOG entfernen.
- Nach jedem Schritt `powershell -File tools/check.ps1`.

## 8. Vorbereitung für die Crafting-Qualität (nicht bauen, nur nicht verbauen)

Das spätere Qualitäts-PRD soll so andocken:
- Qualität gehört zur **Instanz** (wie die Upgrade-Stufe in `item_upgrades`), nicht zum Item-Typ.
- Sie wird beim Herstellen in `apply_smithing_craft` / `apply_jewelcrafting_craft` gewürfelt.
- Sie wirkt als eigener Faktor in `CharacterStats` und `ActiveItem` neben Upgrade und Rahmen.

Dieses PRD darf deshalb keine Annahme einbauen, dass ein Item-Typ immer dieselben Werte hat (z. B. Werte zwischenspeichern je `item_id` in der UI). Rahmen bekommen keine Qualität.

## 9. Tests

- Config-Tests: neue Items laden und `validate()` grün. Jedes neue Rezept verweist auf bekannte Items. Die Kurve hat 19 positive Einträge.
- `GameContent`: Juwelier-Rezept mit Schmuck-Ergebnis ist gültig, mit z. B. Stiefeln ungültig.
- Herstellen: Kupferring bei Juwelier-Level 1 möglich. Kupferkette bei Level 2 → `JEWELCRAFTING_LEVEL_TOO_LOW`, bei Level 3 möglich. XP und Material wie in der Tabelle.
- Rahmen: Blitz bei Level 12 gesperrt, bei 13 frei. Kosten und XP je Gruppe stimmen.
- Endwerte: Kupferring im aktiven Raster → Krit-Chance +1,5 %. Im Lager → keine Änderung. In einer Fassung → +10 % (bei vollem Rahmen +20 %) auf den Ring-Wert.
- Erwartete Werte aus der Config nachrechnen, nicht aus dem Code ableiten.

## 10. Akzeptanzkriterien

1. Im Juwelier gibt es die Gruppe „Schmuck“ mit Kupferring (ab 1), Kupferkette (ab 3) und Kupfer-Siegelring (ab 8). Herstellen kostet Barren, gibt XP und legt das Item ins Lager.
2. Schmuck lässt sich ins aktive Raster legen, drehen, spiegeln, verbessern und zerstören. Die Krit-Werte erscheinen im Charakterfenster und im Dungeon-Charakterfenster (Tab).
3. Ringe in Fassung, Doppelfassung oder Dreifachfassung bekommen den Rahmenbonus.
4. Rahmen sind nach Level gesperrt (Tabelle Abschnitt 4) und zeigen „ab Level X“. Kosten und XP folgen der Gruppen-Tabelle.
5. Die Juwelier-Kurve entspricht Abschnitt 5. Ein alter Spielstand lädt ohne Fehler.
6. Patchnotes 0.1.5 beschreiben die Änderungen. Version in `project.godot` und CHANGELOG stimmen überein.
7. `tools/check.ps1` ist grün.

## 11. Offene Punkte / später

- PRD „Crafting-Qualität“ (Schmiede + Schmuck, Faktor je Instanz, Mitleids-Zähler, Freischaltung über Berufslevel statt Talente).
- Edelsteine: Rohsteine als Elite-/Boss-Drop, Juwelier schleift sie, Verwendung als Upgrade-Material.
- Eisen-/Mithril-Schmuck und -Rahmen auf Level 14–20, sobald Eisen/Mithril eine Quelle im Dungeon haben.
- Schmiede-Kurve glätten.
