# PRD – Untermenüs übersichtlich und intuitiv machen

**Projekt:** TheEndboss – Godot 4.7.2 (GDScript)
**Bereich:** alle Seiten und Fenster, die sich über die linke Navigationsleiste öffnen
**Stand:** 30.11.2026 · Version 1.0 (Entwurf, wartet auf Daniels Freigabe)
**Gilt zusammen mit:** `CLAUDE.md` im Spielordner (Regeln 1–14), `docs/PRD_UI_Ueberarbeitung.md` (Bausteine, Farbrollen, Bewegung), `docs/migration/PATTERNS.md`. Bei Abweichungen gilt der Code; Namen und Pfade hier sind Vorschläge.
**Arbeitsweise:** **ein Paket = ein Untermenü.** Vor jedem Paket Plan + Skizze, nach jedem Paket Bilder + Diff, **Stopp bis Daniel ausdrücklich freigibt** (Kap. 6).

---

## 0. Ziel und Abgrenzung

- **Ziel:** Jedes Untermenü erklärt sich beim ersten Blick: Was ist das Wichtigste hier, was kann ich tun, was passiert, wenn ich klicke? Maßstab sind die Regeln großer Publisher-Spiele (klare Hierarchie, eine Hauptaktion, feste Plätze für wiederkehrende Elemente, Tastatur vollständig bedienbar, gefährliche Aktionen abgesichert). Diese Regeln stehen hier als **prüfbare Kriterien** (Kap. 3), nicht als Verweis auf einzelne Spiele.
- **Bleibt unverändert:** die **Navigationsleiste** selbst (`main.tscn` → `Sidebar`, `side_navigation.gd`, `navigation_ui_config.tres`, `feature_registry.tres`): Gruppen, Reihenfolge, Symbole, Marker, Fußzeile. Daniel findet sie gut.
- **Nicht Teil:** neue Spielmechaniken, Werte- oder Balancing-Änderungen, neue Texte außer Überschriften, Leerzustände und Hinweise der überarbeiteten Seiten. Das Kampf-HUD im Lauf (Dungeon, Boss) ist kein Untermenü und bleibt außen vor.
- **Baut auf:** `PRD_UI_Ueberarbeitung.md` (12 Etappen fertig). Dessen Bausteine werden **wiederverwendet, nicht neu erfunden**: `UiModal`, `UiTabs`, `UiTile`, `TitledPanel`, `RatingBadge`, `CountUpLabel`, `UiMotion`, `EncyclopediaButton`, die Theme-Varianten (`PrimaryButton`, `DangerButton`, `DimLabel`, …) und das 4er-Abstandsraster.

---

## 1. Bestandsaufnahme (gelesen 30.11.2026)

### 1.1 Navigationsleiste (bleibt)

| Gruppe | Eintrag | Öffnet | Datei |
|---|---|---|---|
| Kampf | Boss | Seite Boss-Auswahl → Fenster Boss-Detail | `boss_arena/boss_select_panel.tscn`, `boss_arena/boss_detail_window.tscn` |
| Kampf | Dungeon | Seite Dungeon-Auswahl → Fenster Dungeon-Detail | `dungeon/panel/dungeon_panel.tscn`, `dungeon/panel/dungeon_detail_window.tscn`, `dungeon_bar.tscn`, `consumable_preparation.tscn` |
| Figur | Charakter | Seite Charakter → Fenster Taschen/Stationen, Runen im Stab | `character/character_screen.tscn` (+ `character_level_panel`, `stat_list`, `skill_damage_panel`), `inventory_grid/inventory_grids.tscn`, `runes/rune_window_button.tscn` |
| Figur | Talente | Seite Talente | `talents/talents_screen.tscn` |
| Figur | Passivbaum | Vollbild | `passive_tree/passive_tree_screen.tscn` |
| Handel | Shop | Seite mit Reitern Kaufen / Verkaufen / Platz | `shop/shop_panel.tscn` (+ `shop_offer_card`, `space_card`, `gold_display`) |
| Konto | Profil | Seite Profil | `profile/profile_screen.tscn` (+ `account_stats_panel`, Zurücksetzen-Knöpfe) |
| – | Enzyklopädie | Seite Enzyklopädie | `encyclopedia/encyclopedia_screen.tscn` |
| Fuß | Einstellungen | Fenster | `settings/settings_window.tscn` |
| Fuß | Patchnotes | Fenster | `src/ui/patch_notes_dialog.tscn` |
| Fuß | Beenden | – (kein Untermenü) | – |

Die Handwerks-Seiten (Schmelze, Schmiede, Juwelier) stehen in der Registry, sind aber über `FeatureFlags.stations_in_inventory` aus der Leiste genommen. Erreichbar sind sie als **Stationsfenster** aus dem Lager der Charakter-Seite: `inventory_window/` (`inventory_window.tscn`, `bag_window_content`, `smelter_window_content`, `forge_window_content`, `jeweler_window_content`) mit den Rezept-Bausteinen aus `src/ui/recipe_*.tscn`. Prägen: `relic_imprint/relic_imprint_panel.tscn`.

### 1.2 Grundlage der Ist-Analyse

- **Mit Bild:** Boss-Auswahl, Dungeon-Auswahl, Charakter, Talente, Passivbaum, Shop (Reiter Kaufen), Profil, Enzyklopädie – je 1920 × 1080, UI-Größe 100 %, Zustand `rich` (`tools/screenshot.gd`). Die Seiten wurden einzeln ohne Leiste aufgenommen; im Spiel ist die Fläche 270 px schmaler (Leistenbreite), Platzprobleme sind dort also eher größer.
- **Nur aus dem Code, Bild folgt zu Paketbeginn:** Boss-Detail, Dungeon-Detail, Shop-Reiter Verkaufen/Platz, Stationsfenster, Runen im Stab, Prägen, Einstellungen, Patchnotes. Diese Fenster sind beim Start geschlossen; das erste Bild entsteht im Schritt „Plan“ des jeweiligen Pakets.
- **Zu Paketbeginn immer prüfen** (nicht aus Zählungen ableitbar): Tab-/Pfeil-Reihenfolge, Startfokus, Esc, Tooltips (viele kommen aus `src/ui`), Verhalten bei 75 % und 130 % UI-Größe.

---

## 2. Ist-Analyse je Untermenü

Kürzel der Befunde: **H** Hierarchie/Gruppierung, **L** Lesbarkeit, **F** Feedback/Zustände, **T** Tastatur/Fokus, **K** Konsistenz, **E** Leerzustand, **S** Skalierung/Platz, **G** Gefahr (unumkehrbare Aktion).

### 2.1 Boss-Auswahl (Seite) – gut, kaum Bedarf
- Kacheln mit Bild, Stufe, Bilanz, Bewertung – klar. **H:** Der Archivar hat keine Stufe und keine Bewertung; seine Kachel sieht dadurch „leer“ aus statt „anders“. **S:** Kacheln stehen links, rechts bleibt viel Fläche frei (bei 4 Bossen in Ordnung).

### 2.2 Boss-Detail (Fenster) – Bild folgt
- Linke Spalte stapelt zehn Elemente (Bild, Bilanz, Stufen, Faktoren, Affixe, Belohnung, Stärke-Balken, Bewertung, Sperrhinweis, „Kampf beginnen“). **H/S:** Risiko, dass „Kampf beginnen“ bei 130 % unter den Falz rutscht. Rechts Reiter + Enzyklopädie-Knopf. Zu prüfen: Startfokus auf „Kampf beginnen“, Enter, Reiter per Tastatur.

### 2.3 Dungeon-Auswahl (Seite) – gut
- **L:** Gesperrte Kachel (Friedhof) ist mit sehr schwachem Text kaum lesbar; Grund der Sperre steht nur als graue Zeile. **K:** „Noch keine Stufe geschafft“ bricht um, Kachelhöhen schwanken mit Textlänge.

### 2.4 Dungeon-Detail (Fenster) – Bild folgt
- Linke Spalte = alte `DungeonBar` inkl. **Vorbereitung (Verbrauchsgüter)** – mehr Inhalt als beim Boss. **H/S:** wahrscheinlich überladen; „Dungeon betreten“ muss ohne Scrollen sichtbar sein.

### 2.5 Charakter (Seite) – **größter Bedarf**
- **G/H:** „Charakter-Level zurücksetzen“ (rot) steht ganz oben, direkt unter der Level-Zeile – die gefährlichste Aktion hat den prominentesten Platz.
- **S:** Werteübersicht (8 Zeilen mit Beschreibung), Fertigkeit und „Runen im Stab“ nehmen ~550 px; **Aktives Raster und Lager beginnen erst bei ~600 px und laufen bei 1080p unter den Falz** – das eigentliche Arbeitsgebiet der Seite ist abgeschnitten.
- **K:** „Runen im Stab“ steht als einzelner Knopf ohne Abschnitt und in anderem Stil zwischen den Blöcken. „Verbessern“ ist ein Hinweiskasten, der eine Spalte belegt. Der Enzyklopädie-Knopf liegt unter dem Falz.
- **L:** „0 / 0 Punkte frei“ (grün, rechts) sagt nicht, *wofür* die Punkte sind (Passivbaum) und führt nicht dorthin. „Dungeon 1 · Boss 1“ in der Fertigkeitszeile ist ohne Erklärung unverständlich.
- **H:** Die Beschreibungen der Werte („Maximale Gesundheit.“) stehen dauerhaft da und verdoppeln die Höhe; das ist Wissen für Tooltip/„i“.

### 2.6 Stationsfenster: Taschen, Schmelzofen, Schmiede, Juwelier – Bild folgt
- Belegt: `station_window_content`, `forge_window_content` und `jeweler_window_content` nutzen die Rezept-Bausteine aus `src/ui/recipe_*`. **Annahme** (aus Bildern der alten, ausgeblendeten Handwerks-Seiten mit denselben Bausteinen, im Fenster zu bestätigen): **E:** Detail zeigt nur „Wähle links …“ und bleibt sonst leer, obwohl ein erstes Rezept vorgewählt sein könnte. **L:** gesperrte Rezepte (zu hohes Level) unterscheiden sich nur durch Grauton. **H:** Schmiede-Liste ist lang und ungruppiert (Kupfer- und Eisen-Teile gemischt nach Level, keine Abschnitte je Material/Slot).

### 2.7 Runen im Stab, Prägen – Bild folgt
- Eigene Fenster mit vielen festen Mindestgrößen (`rune_panel`: 14 × `custom_minimum_size`). Zu prüfen: Skalierung 75/130 %, Fokus, Rahmen wie `UiModal`.

### 2.8 Talente (Seite)
- **H/S:** Der Detailkasten schwebt in der Mitte des rechten Rands, weit weg vom Baum; dazwischen ~500 px leere Fläche. Ohne Auswahl zeigt er nur die Bedienhilfe – in **größerer Schrift als alles andere** auf der Seite.
- **L:** Rang-Beschriftungen („Rang 3 / ab 2.000 Kills“) klein und kontrastarm auf dem roten Bild-Hintergrund. Die wichtige Regel „Umskillen kostet 1 Gold …“ steht ganz unten in einer Zeile.
- **F:** „Talente bestätigen“ sieht deaktiviert aus, ohne dass klar ist, warum („Keine Änderungen“ steht darüber, aber klein).
- **K:** Dev-Knöpfe im Seitenlayout (nur Debug-Build, aber nehmen dort Platz und Blick).

### 2.9 Passivbaum (Vollbild)
- **H:** Kopfzeile mit 9 gleich gewichteten Elementen (Zurück, Titel, Punkte, Level+Balken, 2 × Dev, Kleiner, Größer, Zum Start, Enzyklopädie). Wichtigste Info „0 / 0 Punkte frei“ steht klein in der Mitte. **L:** Suchfeld kaum erkennbar. Gut: Bedienhilfe unten, Esc zurück.

### 2.10 Shop (Seite, Reiter Kaufen; Verkaufen/Platz Bild folgt)
- **H:** Taschen, Lauf-Verbrauchsgüter, Schmiede-Zusatz und Fähigkeits-Erweiterungen stehen ungruppiert in einem Fluss.
- **L:** Der Einleitungstext auf „Kaufen“ spricht vom *Verkaufen*. Titel wie „Durchbohren (Stufe 1)“ brechen um. Jede Karte wiederholt „Kaufen (400 Gold)“ **und** „Es fehlen 400 Gold.“
- **F:** Nicht leistbare Kauf-Knöpfe unterscheiden sich kaum von leistbaren. Der Goldstand steht ganz rechts oben, weit weg von den Preisen.
- **S/K:** Kartenhöhe richtet sich nach dem längsten Text der Zeile → große Leerflächen. Enzyklopädie-Knopf schwebt unten rechts.

### 2.11 Profil (Seite)
- **L/K:** Überschrift „ACCOUNT-STATS“ (Englisch, sonst alles Deutsch).
- **H:** 12 gleich gewichtete Kacheln ohne Gruppen (Allgemein, Boss, Dungeon, Schatz-Goblins).
- **G:** Zwei rote Knöpfe untereinander; der Unterschied „Fortschritt zurücksetzen“ vs. „Neustart (Statistiken behalten)“ ist ohne Erklärung nicht klar. Zu prüfen: Bestätigungsdialog nennt die Folgen, Standardfokus auf „Abbrechen“.

### 2.12 Enzyklopädie (Seite)
- **K:** Seitentitel und einziger Reiter heißen beide „Erste Schritte“ – ein einzelner Reiter ist kein Reiter.
- **L:** Steuerung als Fließtext-Liste („W: nach oben laufen“); Tasten nicht als Tasten-Plaketten hervorgehoben. Gut: Kapitel links, Suche.

### 2.13 Einstellungen (Fenster) – Bild folgt
- Abschnitte Ton (Regler + Stumm) und Darstellung (UI-Größe + Animationen reduzieren), Fehlerzeile, „Standard“ / „Schließen“. Zu prüfen: „Standard“ ohne Rückfrage, Fokus beim Öffnen, Pfeiltasten an Reglern, Tasten-/Steuerungsabschnitt fehlt (ggf. Verweis auf Enzyklopädie).

### 2.14 Patchnotes (Fenster) – Bild folgt
- Zu prüfen: Lesbarkeit langer Listen (Versionen als Abschnitte, neueste zuerst aufgeklappt), Scrollen per Tastatur.

---

## 3. Soll: gemeinsame Kriterien (gelten für jedes Paket)

Abgeleitet aus dem Skill `ui-ux-pro-max` (UX-Regeln Fokus, Bestätigung, Farbe-nicht-allein, Hierarchie) und `PRD_UI_Ueberarbeitung.md` Kap. 2. Jedes Paket hakt diese Liste im Bericht ab.

| # | Kriterium | Prüfung |
|---|---|---|
| G1 | **Eine Hauptaktion je Ansicht** (`PrimaryButton`), sichtbar ohne Scrollen bei 1920 × 1080 und UI-Größe 130 %. | Bild 1080p/130 % |
| G2 | **Gefährliche Aktionen** (`DangerButton`) nie oben/zuerst, in eigenem Abschnitt am Ende, immer mit Bestätigung, die die Folgen nennt; Standardfokus auf „Abbrechen“. | Klick + Bild des Dialogs |
| G3 | **Gruppen mit Überschrift**; je Gruppe höchstens ~7 gleichrangige Elemente; das Wichtigste oben links. | Bild |
| G4 | **Nur Container-Layouts** (keine festen Positionen/Offsets), Abstände aus dem 4er-Raster bzw. Theme-Konstanten, **keine neuen `theme_override_*`** in geänderten Knoten – fehlt eine Variante, kommt sie ins `theme.tres`. | Diff |
| G5 | **Tastatur vollständig:** Tab/Pfeile erreichen jedes Element in Lesereihenfolge, sichtbarer Fokusring, sinnvoller Startfokus beim Öffnen, Enter = Hauptaktion, Esc = schließen/zurück. | Durchklicken nur mit Tastatur |
| G6 | **Zustände unterscheidbar:** normal / Hover / gedrückt / Fokus / deaktiviert; deaktiviert nennt den Grund (Text oder Tooltip), **nicht nur über Farbe**. | Bild je Zustand |
| G7 | **Leerzustände** erklären und nennen den nächsten Schritt; wo möglich ist etwas vorgewählt statt „Wähle links …“. | Neuer Spielstand (`new`) |
| G8 | **Lesbarkeit:** kein Text unter der Theme-Stufe „Klein“; Kontrast ≥ 4,5 : 1, auch auf Bild-Hintergründen (sonst Fläche dahinter); Begriffe einheitlich Deutsch. | Bild + Kontrastwert |
| G9 | **Skalierung:** 1920 × 1080 und 2560 × 1440 bei 75 / 100 / 130 %: nichts abgeschnitten, kein waagrechtes Scrollen, kein Überlappen. | 6 Bilder (`SHOT_UI_PERCENT`) |
| G10 | **Details bei Bedarf:** Erklärtexte als Tooltip/„i“, nicht dauerhaft; aber nichts Spielentscheidendes *nur* per Hover. | Bild |
| G11 | **Feste Plätze:** Titel oben links, Hauptaktion unten rechts bzw. am Ende der linken Spalte, Enzyklopädie-Knopf immer an derselben Stelle (Kopfzeile rechts), Ressourcen (Gold, Punkte) neben der Aktion, die sie verbraucht. | Bild-Vergleich mit freigegebenen Paketen |
| G12 | **Dev-Elemente** nur im Debug-Build und abgesetzt (Debug-Schublade F2 oder eigene, eingeklappte Zeile), nie zwischen Spielinhalten. | Debug- und Release-Bild |
| G13 | **Bewegung** über `UiMotion`, respektiert „Animationen reduzieren“. | Schalter an/aus |

**Gamepad:** Laut Projektentscheidung (15.11.2026) nur Desktop mit Maus und Tastatur. G5 nutzt Godots Fokus-System; damit wäre Gamepad später günstig nachrüstbar. **Ob Gamepad Akzeptanzkriterium wird, entscheidet Daniel** (offene Frage F1).

---

## 4. Soll je Untermenü (zusätzlich zu Kap. 3)

### 4.1 Boss-Auswahl + Archivar-Kachel
- Archivar-Kachel zeigt statt Stufe/Bewertung eine eigene Zeile („Ohne Stufen“) und eine neutrale Plakette, damit sie gleich hoch und bewusst anders wirkt.
- **Akzeptanz:** alle Kacheln gleich hoch; keine Kachel ohne dritte Zeile.

### 4.2 Boss-Detail
- Linke Spalte in drei Gruppen: *Kopf* (Bild, Name, Bilanz) · *Stufe* (Stufenwahl, Faktoren, Affixe, Belohnung, Stärke + Bewertung) · *Aktion* (Sperrhinweis, „Kampf beginnen“ am unteren Rand, fest).
- **Akzeptanz:** „Kampf beginnen“ bei 1080p/130 % ohne Scrollen sichtbar; Startfokus darauf, Enter startet; Stufen per Pfeiltasten wählbar; Reiter per Tastatur.

### 4.3 Dungeon-Auswahl
- Gesperrte Kachel: Schloss-Symbol + Freischalt-Bedingung in normaler Textfarbe (Fläche abgedunkelt statt Text). Alle Kacheln gleich hoch.
- **Akzeptanz:** Sperrgrund mit Kontrast ≥ 4,5 : 1; Kacheln gleich hoch.

### 4.4 Dungeon-Detail
- Wie Boss-Detail; Vorbereitung als eigene, einklappbare Gruppe oder eigener Reiter, damit „Dungeon betreten“ fest unten bleibt.
- **Akzeptanz:** wie 4.2; Vorbereitung bleibt mit Tastatur bedienbar.

### 4.5 Charakter
- **Zwei Spalten:** links *Figur* (Level-Karte mit Punkten und Verweis „Zum Passivbaum“, kompakte Werteübersicht als Zweispalten-Raster **ohne** Dauer-Beschreibung → Tooltip, Fertigkeit, „Runen im Stab“ als Zeile in der Gruppe *Ausrüstung/Stab*), rechts *Raster* (Aktives Raster + Lager, ab Seitenanfang sichtbar).
- „Charakter-Level zurücksetzen“ in einen Abschnitt *Zurücksetzen* am Ende der linken Spalte (G2).
- „Verbessern“-Hinweis als Zeile unter dem Lager statt eigener Spalte.
- **Akzeptanz:** Aktives Raster und Lager bei 1080p/100 % vollständig sichtbar ohne Scrollen; Reset nicht im ersten Bildschirmdrittel; „Punkte frei“ sagt wofür und führt per Klick in den Passivbaum; jede Wertbeschreibung als Tooltip erreichbar.

### 4.6 Stationsfenster (Taschen, Schmelzofen, Schmiede, Juwelier)
- Ein gemeinsamer Rahmen für alle Stationen; Rezeptliste **gruppiert** (Schmiede: nach Material, darin nach Slot; Juwelier: nach Art), gesperrte Rezepte mit Schloss + „ab Lvl X“, erstes herstellbares Rezept vorgewählt; Hauptaktion „Herstellen/Schmelzen“ fest unten rechts im Detail mit Menge daneben.
- **Akzeptanz (festgelegt mit P4, 01.12.):** Gemeinsamer Rahmen: oben Berufszeile und rechts der Enzyklopädie-Knopf der Station; genau eine Hauptaktion (`PrimaryButton`) ganz rechts in der Aktionszeile, Nebenaktionen links; jeder gesperrte Knopf nennt den Grund (Hauptaktion im Text, sonst Tooltip), nicht nur über Grauton; ein leerer Zustand nennt den nächsten Schritt; beim Öffnen liegt der Fokus auf der Hauptaktion oder, wenn sie gesperrt ist, auf dem nächsten sinnvollen Schritt, Enter löst ihn aus. Für Rezeptlisten (P5, P6) zusätzlich: erstes herstellbares Rezept vorgewählt (nie leerer Detailbereich), Liste per Pfeiltasten durchlaufbar, gruppiert, gesperrte Rezepte mit Schloss und „ab Lvl X“. Der Schmelzofen hat keine Rezeptliste (Fächer statt Rezepte).

### 4.7 Runen im Stab, Prägen
- Im Rahmen von `UiModal`; feste Mindestgrößen durch Container-Größen ersetzen, wo sie Skalierung brechen.
- **Akzeptanz:** G9 erfüllt (6 Bilder ohne Abschneiden). Runen (P12) und Prägen (P13) sind getrennte Pakete.

### 4.8 Talente
- Detailkasten oben rechts **neben** dem Baum (gleiche Oberkante), zeigt ohne Auswahl den Fortschritt (Kills, nächster Rang) und die Umskill-Regel; Bedienhilfe als kleine Zeile darunter.
- Rang-Beschriftungen auf einer leicht abgedunkelten Spur, Kontrast ≥ 4,5 : 1.
- „Talente bestätigen“ = `PrimaryButton`, deaktiviert mit Grund („Keine Änderungen“) direkt im Knopf-Tooltip/Text; Kosten der Änderung neben dem Knopf.
- Dev-Knöpfe in eine eingeklappte Debug-Zeile (G12).
- **Akzeptanz:** keine Leerfläche > 25 % der Seitenbreite zwischen Baum und Detail; Hilfe-Schrift nicht größer als Detailtext; Rang-Text kontrastgeprüft.

### 4.9 Passivbaum
- Kopfzeile in drei Zonen: links Zurück + Titel, Mitte **Punkte frei** (groß, Akzent) + Level, rechts Werkzeuge (Suche, Zoom-Gruppe als eine Knopfgruppe, Enzyklopädie). Dev-Knöpfe in die Debug-Zeile.
- **Akzeptanz:** Punkte-Anzeige ist das auffälligste Element der Kopfzeile; Suchfeld mit sichtbarem Rand und Lupen-Symbol; höchstens 6 sichtbare Kopf-Elemente im Release-Build.

### 4.10 Shop
- Kaufen in Gruppen mit Überschrift: *Taschen* · *Für den nächsten Lauf* · *Schmiede* · *Fähigkeiten*. Einleitungstext je Reiter passend.
- Karten gleicher Höhe; Name einzeilig (Stufe als Plakette statt Klammer); **ein** Kauf-Knopf mit Preis, nicht leistbar = deaktiviert + Grund im Knopf („Es fehlen 400 Gold“) statt zweiter Zeile.
- Goldstand in der Reiterzeile direkt links vom Inhalt bzw. neben den Preisen sichtbar; Enzyklopädie-Knopf nach G11.
- **Akzeptanz:** keine doppelte Preisangabe; leistbar/nicht leistbar ohne Farbe unterscheidbar (Text/Symbol); Kauf bestätigt per Toast und Zählerwechsel („Im Besitz“). Verkaufen/Platz nach Bild zu Paketbeginn ergänzen.

### 4.11 Profil
- Überschrift „Konto-Statistik“; Kacheln in Gruppen *Allgemein* · *Bosse* · *Dungeon* · *Schatz-Goblins*.
- Zurücksetzen-Abschnitt: je Knopf eine Zeile Erklärung, was verloren geht und was bleibt; Bestätigung nach G2.
- **Akzeptanz:** keine englischen Begriffe; Unterschied der beiden Resets ohne Klick lesbar.

### 4.12 Enzyklopädie
- Reiterzeile nur ab zwei Reitern; Tasten als Plaketten (`Esc`, `W`) in einer zweispaltigen Tabelle „Taste – Wirkung“.
- **Akzeptanz:** kein einzelner Reiter; Steuerung als Tabelle.

### 4.13 Einstellungen
- Abschnitte *Ton* · *Darstellung* · (*Steuerung*: Verweis auf Enzyklopädie, solange keine Tastenbelegung existiert). „Standard“ mit kurzer Rückfrage oder Rückgängig-Toast.
- **Akzeptanz:** Startfokus auf erstem Regler; Regler per Pfeiltasten; Esc schließt.

### 4.14 Patchnotes
- Versionen als Abschnitte, neueste oben und hervorgehoben; Bild-auf/ab und Pfeile scrollen.
- **Akzeptanz:** G5, G8, G9.

---

## 5. Arbeitspakete

**Ein Paket = ein Untermenü.** Reihenfolge nach Nutzen (größte Unübersichtlichkeit zuerst); Daniel darf sie jederzeit ändern.

| Paket | Untermenü | Hauptdateien | Kern-Akzeptanz | Prüfung durch Daniel im Spiel |
|---|---|---|---|---|
| **P1** | Charakter (4.5) | `character/character_screen.tscn`, `character_level_panel.*`, `character_level_reset_button.*`, `stat_list.*`, `stat_row.*`, `skill_damage_panel.*`, `runes/rune_window_button.*`, `inventory_grid/inventory_grids.*` (nur Einbettung), ggf. `theme.tres` | Raster ohne Scrollen sichtbar, Reset am Ende, Punkte → Passivbaum | Spiel starten (F5 im Editor oder `start-theendboss.cmd`) → *Charakter* → ohne Scrollen Raster sehen, Tooltip eines Werts, Reset-Dialog öffnen und abbrechen, nur Tastatur durchklicken |
| **P2** | Shop (4.10) | `shop/shop_panel.tscn/.gd`, `shop_offer_card.*`, `space_card.*`, `gold_display.*`, Sell-Seite | Gruppen, gleiche Kartenhöhe, ein Preis | *Shop* → alle drei Reiter, mit 0 Gold und mit Gold (Debug-Item-Geber) kaufen |
| **P3** | Talente (4.8) | `talents/talents_screen.tscn/.gd`, `mastery_*` | Detail neben Baum, kontrastreiche Ränge | *Talente* → Talent wählen/abwählen, bestätigen, ohne Auswahl Fortschritt sehen |
| **P4** | Schmelzofen (4.6) – legt den gemeinsamen Stationsrahmen fest | `inventory_window/smelter_window_content.*`, `station_window_content.*`, `inventory_window.tscn`, betroffene `src/ui/recipe_*` | Vorwahl, Hauptaktion fest, gesperrt mit Schloss | *Charakter* → Lager → Schmelzofen öffnen, Barren schmelzen, nur Tastatur |
| **P5** | Schmiede (4.6) | `inventory_window/forge_window_content.*` | Liste nach Material/Slot gruppiert | *Charakter* → Schmiede öffnen, Teil schmieden |
| **P6** | Juwelier (4.6) | `inventory_window/jeweler_window_content.*` | Liste nach Art gruppiert | *Charakter* → Juwelier öffnen, Schmuck herstellen |
| **P7** | Taschen (4.6) | `inventory_window/bag_window_content.*` | Rahmen wie P4, Belegung lesbar | *Charakter* → Erzbeutel, Lederrucksack, Schatulle öffnen |
| **P8** | Dungeon-Detail (4.4) | `dungeon/panel/dungeon_detail_window.*`, `dungeon_bar.*`, `consumable_preparation.*` | „Dungeon betreten“ fest sichtbar | *Dungeon* → Krypta → Stufe wechseln, Verbrauchsgut wählen, Enter betritt |
| **P9** | Boss-Detail (4.2) | `boss_arena/boss_detail_window.*` | „Kampf beginnen“ fest, Tastatur | *Boss* → Warlock → Stufe per Pfeil, Reiter per Tastatur, Enter startet |
| **P10** | Profil (4.11) | `profile/profile_screen.tscn`, `account_stats_panel.*`, `account_stat_tile.*`, `reset_progress_button.*`, `restart_progress_button.*` | Gruppen, Deutsch, Reset erklärt | *Profil* → beide Resets öffnen und abbrechen |
| **P11** | Passivbaum-Kopfzeile (4.9) | `passive_tree/passive_tree_screen.tscn/.gd` | Punkte dominant, ≤ 6 Elemente (Release) | *Passivbaum* → Punkte ablesen, suchen, zoomen, Esc |
| **P12** | Runen im Stab (4.7) | `runes/rune_panel.*`, `rune_window_button.*` | G9 bei 75/130 % | *Charakter* → Runen im Stab; UI-Größe 75 % und 130 % |
| **P13** | Prägen (4.7) | `relic_imprint/relic_imprint_panel.*` | G9 bei 75/130 % | Prägen öffnen; UI-Größe 75 % und 130 % |
| **P14** | Dungeon-Auswahl (4.3) | `dungeon/panel/dungeon_panel.*` | gleiche Kachelhöhen, lesbare Sperre | *Dungeon* ansehen (neuer Spielstand: Friedhof gesperrt) |
| **P15** | Boss-Auswahl (4.1) | `boss_arena/boss_select_panel.*` | Archivar-Kachel gleich hoch | *Boss* ansehen |
| **P16** | Enzyklopädie (4.12) | `encyclopedia/encyclopedia_screen.*` | kein Einzelreiter, Tasten-Tabelle | *Enzyklopädie* → Erste Schritte, Suche |
| **P17** | Einstellungen (4.13) | `settings/settings_window.*` | Startfokus, Standard abgesichert | *Einstellungen* → nur Tastatur bedienen, Standard |
| **P18** | Patchnotes (4.14) | `src/ui/patch_notes_dialog.*` | Abschnitte, Tastatur-Scrollen | *Patchnotes* → lesen, scrollen, Esc |

Kein Paket ändert die Navigationsleiste. Berührt ein Paket einen gemeinsamen Baustein in `src/ui/` (z. B. `recipe_layout`, `TitledPanel`, `theme.tres`), nennt der Plan **alle anderen Seiten, die ihn nutzen**, und das Nachher-Bild zeigt sie mit.

---

## 6. Freigabeprozess (verbindlich)

1. **Nur ein Paket gleichzeitig.** Claude Code beginnt ein Paket erst, wenn Daniel es ausdrücklich nennt („P1 starten“). Kein Vorgriff auf das nächste Paket, auch nicht „nebenbei“.
2. **Vorher – Plan zur Freigabe** (noch kein Code):
   - Skills laden: `ui-ux-pro-max`, `godot-ui-containers`, `godot-ui-theming`.
   - Ist-Bilder des Untermenüs (1920 × 1080, 100 %; bei Fenstern geöffnet) im Temp-Ordner, nie im Repository.
   - Konkreter Plan: was sich ändert, welche Dateien, welche Kriterien aus Kap. 3/4 erfüllt werden, welche gemeinsamen Bausteine mitbetroffen sind, Annahmen offen genannt.
   - **Skizze** des Soll-Layouts (ASCII-Raster oder kleines Mockup-Bild).
   - **Stopp.** Weiter erst nach Daniels „Plan ok“; Änderungswünsche fließen in den Plan.
3. **Umsetzen:** Tests zuerst (Logik), dann Szene; `powershell -File tools/check.ps1` grün; Szene (`.tscn`/`.tres`) und Logik in getrennten Commits (Regel 7); spielersichtbare Änderung in `CHANGELOG.md`; Werte in Configs mit `##`-Kommentar (Regel 8).
4. **Nachher – Bericht zur Freigabe:**
   - Vorher/Nachher-Bilder: 1920 × 1080 und 2560 × 1440 bei 75/100/130 % (G9), dazu je ein Bild der wichtigen Zustände (deaktiviert, Dialog, leer).
   - Diff-Zusammenfassung (Dateien, Commits) und abgehakte Kriterien G1–G13 + Paket-Akzeptanz.
   - Prüfschritt für Daniel aus Kap. 5.
   - **Stopp.** Das nächste Paket beginnt **nur nach ausdrücklicher Freigabe** („freigegeben, weiter mit P…“). Ohne Antwort passiert nichts.
5. **Nachbessern:** Wünsche nach dem Bericht bleiben im selben Paket, bis Daniel freigibt.
6. **Stand festhalten:** nach jeder Freigabe Haken in Kap. 8 dieses PRD.

**Vor P1:** Der Arbeitsbaum hat zurzeit nicht committete Änderungen aus anderen Arbeiten (u. a. `game_state.gd`, Configs). Vor dem ersten Paket bitte committen oder bewusst stehen lassen, damit Paket-Commits sauber bleiben.

---

## 7. Offene Fragen (Daniel)

| # | Frage | Vorschlag |
|---|---|---|
| F1 | Soll Gamepad-Bedienung Akzeptanzkriterium werden? | Nein, nur Tastatur (G5); Gamepad später günstig nachrüstbar |
| F2 | Reihenfolge der Pakete wie in Kap. 5? | Ja, P1 Charakter zuerst |
| F3 | Charakter: Werte-Beschreibungen nur noch als Tooltip ok? | Ja (G10) |
| F4 | Shop-Gruppen: *Taschen · Für den nächsten Lauf · Schmiede · Fähigkeiten* passend benannt? | Ja |

---

## 8. Fortschritt

| Paket | Plan freigegeben | Umgesetzt | Freigegeben |
|---|---|---|---|
| P1 Charakter | ☑ 30.11. | ☑ 30.11. | ☑ 01.12. |
| P2 Shop | ☑ 01.12. | ☑ 01.12. | ☑ 01.12. |
| P3 Talente | ☑ 01.12. | ☑ 01.12. | ☑ 01.12. |
| P4 Schmelzofen | ☑ 01.12. | ☑ 01.12. | ☑ 03.12. |
| P5 Schmiede | – (entfällt, 02.12.) | ☑ 02.12. | ☑ 02.12. |
| P6 Juwelier | – (entfällt, 02.12.) | ☑ 02.12. | ☑ 02.12. |
| P7 Taschen | – (entfällt, 02.12.) | ☑ 02.12. | ☑ 02.12. |
| P8 Dungeon-Detail | – (entfällt, 02.12.) | ☑ 02.12. | ☑ 02.12. |
| P9 Boss-Detail | – (entfällt, 02.12.) | ☑ 02.12. | ☑ 02.12. |
| P10 Profil | – (entfällt, 02.12.) | ☑ 02.12. | ☑ 02.12. |
| P11 Passivbaum-Kopfzeile | – (entfällt, 02.12.) | ☑ 02.12. | ☐ |
| P12 Runen im Stab | – (entfällt, 02.12.) | ☑ 02.12. | ☐ |
| P13 Prägen | – (entfällt, 02.12.) | ☑ 02.12. | ☐ |
| P14 Dungeon-Auswahl | – (entfällt, 02.12.) | ☑ 02.12. | ☐ |
| P15 Boss-Auswahl | – (entfällt, 02.12.) | ☑ 02.12. | ☐ |
| P16 Enzyklopädie | – (entfällt, 02.12.) | ☑ 02.12. | ☐ |
| P17 Einstellungen | – (entfällt, 02.12.) | ☑ 03.12. | ☐ |
| P18 Patchnotes | – (entfällt, 02.12.) | ☑ 03.12. | ☐ |

**P1, Nachbesserung (30.11.):** A „Rune wählen“ als Fenster und B feste Gliederung des Verbessern-Fensters umgesetzt (Commits 5a5fc616, 64a4a8df) und von Daniel als „sieht sehr gut aus“ abgenommen. C, der Item-Tooltip in Blöcken, am 01.12. umgesetzt (Commits 5513f08f, d64d3f10) und abgenommen. P1 ist damit freigegeben; P2 beginnt erst auf Daniels Ansage.

**P2 (01.12.):** Shop umgesetzt (Commits 160a431a, 1c9f20b5) und von Daniel freigegeben.

**P3 (01.12.):** Talente umgesetzt (Commits d6e69787, 2919a65b) und von Daniel freigegeben. Abweichung vom Plan: Der Fortschritt bleibt auch mit Auswahl oben im Infokasten.

**P5 (02.12.):** Schmiede umgesetzt (Commits fbc42090, 3d245e6d, ad965b54), von Daniel am 02.12. freigegeben. Entscheidungen: „herstellbar“ = jetzt schmiedbar, sonst ist das erste Rezept mit ausreichendem Level vorgewählt, und bis der Spieler selbst wählt, folgt die Vorwahl den Barren; „darin nach Slot“ als Reihenfolge (Kopf, Schultern, Brust, Hände, Beine, Füße, Waffe) mit der Art vorn in der Kartenzeile statt Unterüberschriften; Menge der Hauptaktion = Barren des Rezepts („Schmieden · 3 Barren“); das „i“ bleibt links in der Aktionszeile. Gemeinsame Bausteine mit dem Juwelier: Schloss „🔒 ab Lvl X“ in heller, voll deckender Zeile (G8), Fokus und Mitrollen in der Rezeptübersicht.

**P6 (02.12.):** Juwelier umgesetzt (Commits e2e4502e, 11053885), von Daniel am 02.12. freigegeben. Entscheidungen wie P5: „herstellbar“ = jetzt herstellbar, sonst das erste Rezept mit ausreichendem Level, bis der Spieler selbst wählt, folgt die Vorwahl den Barren; „nach Art“ = die vorhandenen Gruppen Schmuck, Groß, Klein, Mehrfach (bereits erfüllt), ohne Art-Vorsilbe in der Kartenzeile; Menge der Hauptaktion = Barren des Rezepts („Herstellen · 2 Barren“); „i“ und „Prägen…“ links in der Aktionszeile. Gemeinsame Bausteine unverändert. Offen: Die Gruppe „Klein“ hat mehr als ~7 Rahmen (G3).

**P7 (02.12.):** Taschen umgesetzt (Commits 049f68ca, 8a3c239a, 773298ee), von Daniel am 02.12. freigegeben. Entscheidungen: Was hineinpasst, zeigt die vorhandene Beschreibung der Tasche (statt „Inhalt“); Enzyklopädie-Seite für alle Taschen „Inventar“; Hauptaktion nur bei Erzbeutel („Alles einsammeln · N Stück“) und Essenz-Tasche („Alles zusammenführen“), Lederrucksack und Schatulle ohne Aktion; leere Tasche nennt den nächsten Schritt. Die Szene ist zugleich das Fach der Stationen, dort bleibt alles wie vorher. Nebenbei behoben: Der Enzyklopädie-Knopf in Fenstern, die erst später aufgehen (Schmelzofen, Schmiede, Juwelier, Taschen), tat nichts.

**P8 (02.12.):** Dungeon-Detail umgesetzt (Commits ca8dddeb, dd284bad), von Daniel am 02.12. freigegeben. Entscheidungen: Linke Spalte in Kopf (Bild 112 px neben Bilanz und Beschreibung, fest) · Mitte scrollt bei Bedarf (Gruppe „Stufe“ mit Überschrift, darunter die Vorbereitung) · Aktion fest (Sperrhinweis als Zeile über dem Knopf, „Gewählt: Stufe N“, „Dungeon betreten“); damit ist der Knopf bei jeder UI-Größe ohne Scrollen sichtbar. Vorbereitung als einklappbare Gruppe statt Reiter (die Reiter bleiben die Info-Seiten der Stufe), anfangs offen, Zustand bleibt in der Sitzung, die Überschrift nennt „· N eingesetzt“. Pfeil links/rechts wechselt die Stufe, solange „Dungeon betreten“ oder ein Stufenpfeil den Fokus hat; nach −/+ bleibt der Fokus auf dem Knopf; Startfokus bei gesperrtem Start auf dem ersten Reiter. Enzyklopädie-Knopf rechts in der Reiterzeile. Neuer Baustein `PortraitView` (src/ui) für P9.

**P9 (02.12.):** Boss-Detail umgesetzt (Commits 5b308bbb, 14df7bb6), von Daniel am 02.12. freigegeben. Entscheidungen: Aufbau wie P8 – Kopf fest (Bild als `PortraitView` 128 px quadratisch neben der Bilanz, Bilanz in normaler Schrift, Name im Fensterkopf), Mitte scrollt bei Bedarf (Gruppe „Stufe“ mit Überschrift: Stufenknöpfe, was die Stufe erhöht, Affixe, Belohnung, Stärke, Bewertung), Aktion fest (Sperrhinweis über „Kampf beginnen“). Bildvergrößerung im Detail 1 statt 2 (ganzzahlig, scharf; mit 2 war die Figur im kleinen Kopf abgeschnitten). Pfeil links/rechts wechselt die Stufe, solange „Kampf beginnen“ oder ein Stufenknopf den Fokus hat; auf einem Stufenknopf geht der Fokus mit, nach Klick auf eine Stufe bleibt er auf ihrem Knopf. Startfokus bei gesperrtem Kampf auf dem ersten Reiter. Enzyklopädie-Knopf rechts in der Reiterzeile. Archivar (ohne Stufen): ohne Gruppe „Stufe“, Pfeile wählen nichts. „Gesperrter Boss im Zustand `new`“ = gesperrter Kampfstart (Bosse selbst haben keine Freischaltung).

**P10 (02.12.):** Profil umgesetzt (Commits 0df9d0f4, e892b32d), von Daniel am 02.12. freigegeben. Entscheidungen: Kopfzeile wie auf der Charakter-Seite (Titel „Profil“ links, Enzyklopädie-Knopf rechts); es gibt keine Enzyklopädie-Seite zum Profil, der Knopf öffnet „Erste Schritte“. „Konto-Statistik“ mit vier Gruppen nebeneinander (Allgemein 4 · Bosse 2 · Dungeon 3 · Schatz-Goblins 3 Kacheln), Beschriftungen in der Gruppe ohne Wiederholung des Gruppennamens („Versuche“ statt „Boss-Versuche“), „Ausrüstung gecraftet“ → „Ausrüstung hergestellt“; Boss, Dungeon, Level, Kills bleiben (spielweit so benutzt). Abschnitt „Zurücksetzen“ (wie P1) mit einem Block je Reset: oben die Erklärzeile aus der echten Logik (Fortschritt zurücksetzen: alles weg, auch die Konto-Statistik, nur die Einstellungen bleiben; Neustart: die Konto-Statistik bleibt außer dem Gesamtlevel, dazu Versuche/Siege/Bestzeit je Boss), darunter Knopf und seine Rückfrage. Die Rückfrage selbst (Folgen genannt, Fokus „Abbrechen“) war bereits erfüllt und bleibt unverändert; der gemeinsame Baustein `reset_progress_button` (auch Charakter-Seite) ist nicht angefasst. Texte in `ProfileUiConfig`.

**P11 (02.12.):** Passivbaum-Kopfzeile umgesetzt (Commits 15ed0d78, 392ed60e), Freigabe offen. Entscheidungen: eine Kopfzeile statt zwei, drei Zonen – links „Zurück“ und Titel, Mitte ein Block mit den freien Punkten groß in Akzentgrün (neue Theme-Variante `HeadlineAccentLabel`) und Level/EP-Balken darunter, rechts Suchfeld mit Rahmen und Lupe (Variante `SearchLineEdit`, Lupe rechts, mit Text das Kreuz), „Kleiner“/„Größer“/„Zum Start“ als aneinanderstoßende Gruppe, Enzyklopädie-Knopf. Punkte und Level zählen als ein Block, damit es 6 Elemente sind (4.9 nennt sonst 7). Trefferzahl der Suche und Fehlermeldungen stehen in einer Zeile unter der Kopfzeile, die nur bei Bedarf erscheint. Platzhalter kürzer („Name oder Wirkung suchen“), damit er bei 130 % ganz lesbar ist. Esc wie bisher: Während man im Suchfeld tippt, beendet das erste Esc die Eingabe, das zweite schließt den Baum. Dev-Knöpfe in eingeklappter Debug-Zeile unter dem Baum (wie P3). Geändert wurde `passive_tree_page.tscn/.gd` (die Kopfzeile liegt dort, nicht in `passive_tree_screen`).

**P12 (02.12.):** Runen im Stab umgesetzt (Commits 1d6e6a4a, 4f593b8f), Freigabe offen. Entscheidungen: Rahmen `UiModal`, Esc und G9 waren schon erfüllt (seit P1 kein Runenlager mehr im Fenster, übrige Mindestgrößen = Trefferfläche der Plätze aus der Config); der Enzyklopädie-Knopf steht jetzt in beiden Fenstern oben rechts in einer Kopfzeile (im Runen-Fenster neben dem Namen des Stabs, auch ohne Stab sichtbar, im Verbessern-Fenster bleibt die Kopfzeile aus); Startfokus auf dem Platz der Fertigkeits-Rune, ohne Stab auf dem Enzyklopädie-Knopf; Esc schließt erst „Rune wählen“, dann das Fenster (getestet mit echter Taste). Offen: Mit dem Runenzepter (4 Plätze) ist das Fenster etwas breiter als die Höchstbreite der kleinen Fenster (Zeile der Plätze, wie vorher; nichts abgeschnitten).

**P13 (02.12.):** Prägen umgesetzt (Commits 542942da, 1aa85d9e), Freigabe offen. Entscheidungen: Das Fenster öffnet aus „Prägen…“ im Juwelier als `UiModal` (große Variante `modal_ui_config`, drei Spalten passen nicht in die kleine) statt als `PopupPanel` – vorher lief es bei 130 % unten aus dem Bild (Regeln abgeschnitten), hatte kein ✕ und keinen abgedunkelten Hintergrund; `UiModal` selbst unverändert. Feste Mindestgröße 900 × 480 entfernt, Listen-Knöpfe brechen um statt zu verbreitern, ein geprägter Sockel steht als Name über seinen drei Knöpfen. Kopfzeile mit Enzyklopädie-Knopf oben rechts (Seite Relikte; eine eigene Seite „Prägen/Sockel“ gibt es nicht, die Relikte-Seite erklärt Sockel und Prägen); der doppelte Titel im Inhalt entfällt. Vorwahl: das erste Item (sonst die erste Fassung) mit freiem Sockel; kein Relikt vorgewählt (die Wahl ist die eigentliche Entscheidung und kostet Barren). „Prägen“ steht unten rechts in der Detailspalte, ist immer sichtbar, sobald ein Item gewählt ist, und nennt gesperrt den Grund direkt darüber („Wähle in der Mitte ein Relikt.“ bzw. die Meldung der Prüfung). Fokus immer auf dem nächsten Schritt (Prägen, sonst Relikt, sonst Item, sonst Enzyklopädie), nach dem Schließen zurück auf „Prägen…“. Die Rückfrage bei Leeren/Überprägen hat jetzt einen `DangerButton` „Ja“ (vorher zweiter `PrimaryButton`) und den Fokus auf „Abbrechen“; Esc schließt erst die Rückfrage, dann „Prägen“, dann den Juwelier. Leere Listen nennen den nächsten Schritt. Dev-Knöpfe in eine eingeklappte Zeile „Debug-Werkzeuge“ ganz unten (G12). Die Regelzeile unten bleibt (kurz, spielentscheidend).

**P14 (02.12.):** Dungeon-Auswahl umgesetzt (Commits d61ecd21, 7c695887), Freigabe offen. Entscheidungen: Kopfzeile wie beim Profil (Titel „Dungeon“ links, Enzyklopädie-Knopf rechts, Seite Überblick im Kapitel Dungeons), der Rahmen darunter ohne eigenen Titel. Gesperrte Kachel: dunklere Fläche (neue Theme-Variante `TileLocked`, mit Hover/Fokus wie jede Kachel `TileHover`, damit der Fokus sichtbar bleibt), nur das Bild abgeblendet (`locked_modulate` gilt jetzt dem Bild statt der ganzen Kachel), Grund mit „🔒“ davor in normaler Textfarbe (Kontrast im Test ≥ 4,5 : 1 auf beiden Flächen); das Schloss als Zeichen wie bei Schmiede/Juwelier (P5), kein neues Symbol. Gleiche Höhe: Die Fortschrittszeile hält zwei Zeilen frei (`tile_record_lines`), die Stufenzeile bleibt auch leer stehen; damit ist eine Kachel mit „Noch keine Stufe geschafft“ so hoch wie mit „Höchste Stufe: 1“, in einer Reihe sind alle gleich hoch. Tastatur war schon erfüllt (Tab/Pfeile erreichen jede Kachel, Enter öffnet das Detail, gesperrt nichts), jetzt getestet. Die Boss-Auswahl nutzt dieselbe Kachel, ruft die neuen Funktionen aber nicht auf und sieht unverändert aus (P15).

**P15 (02.12.):** Boss-Auswahl umgesetzt (Commits 75ae2167, 80f22fe3), Freigabe offen. Entscheidungen: Kopfzeile wie bei der Dungeon-Auswahl (Titel „Boss-Auswahl“ links, Enzyklopädie-Knopf rechts, Seite Angriffe im Kapitel Bosse beim ersten Boss der Seite), der Rahmen darunter ohne eigenen Titel. Archivar-Kachel: dritte Zeile „Ohne Stufen“ und neutrale hellgraue Plakette „Sonderkampf“ (Wort und Farbe in `BossSelectUiConfig`, Kontrast im Test ≥ 4,5 : 1; das Wort ist eine Textentscheidung für Daniel). Gleiche Höhe: Die Bilanz hält wie im Dungeon zwei Zeilen frei (`tile_record_lines`), eine Bilanz mit Bestzeit macht die Kachel nicht höher. Zusatz aus P9 (Boss-Detail): Beim Archivar steht in der Gruppe „Stufe“ „Ohne Stufen“ mit der Erklärung „Immer gleich schwer: ohne Stufenwahl, Affixe und Bewertung.“ statt einer leeren Fläche (die Stufenwerte eines vorher gezeigten Bosses sind verborgen); mit nur einem Reiter ist die Reiterzeile verborgen, der Enzyklopädie-Knopf bleibt rechts oben (Reiterzeile rechtsbündig) und bekommt bei gesperrtem Kampf den Startfokus. Die Regel „ein Reiter ist kein Reiter“ gilt nur im Boss-Detail, `UiTabs` bleibt unverändert (Enzyklopädie folgt in P16).

**P16 (02.12.):** Enzyklopädie umgesetzt (Commits 7683e392, 9dceb6a7), Freigabe offen. Entscheidungen: „Ein Reiter ist kein Reiter“ in der Enzyklopädie selbst gelöst (Reiterzeile der Seiten nur ab zwei Seiten, auch nach Suche und Neuladen; betrifft Erste Schritte, Charakter und Werte, Stäbe und Runen), `UiTabs` bleibt unverändert und der Sonderfall im Boss-Detail (P15) bleibt – eine Selbst-Ausblendung in `UiTabs` würde mit den Stellen kollidieren, die die Reiterzeile selbst ein-/ausblenden (Suche der Enzyklopädie, Boss-Detail), und auch die Dungeon-/Boss-Wahl der Enzyklopädie treffen. Steuerung als zweispaltige Tabelle: links die Taste als Plakette (neue Theme-Variante `KeyCapLabel`: dunkler Kasten mit Rand, unten 2 px), in einer Spalte fester Breite (`key_column_width_px` = 120 in `DungeonInfoUiConfig`, Mindestbreite der Plakette `key_cap_min_width_px` = 32), rechts die Wirkung; ohne Kopfzeile „Taste/Wirkung“ (die Plaketten machen die Spalte eindeutig). Esc kommt jetzt aus der Belegung (`ui_cancel`) statt als fester Satz; der Satz zu Angriff/Maus steht über der Tabelle. `InfoLine` trägt Taste und Wirkung zusätzlich (`with_key`), `text` bleibt der ganze Satz, damit die Suche „Leertaste“ weiter findet; andere Nutzer der Info-Box (Tooltip, Regeln-Fenster, Pausenmenü, Boss-/Dungeon-Detail) sind unverändert, solange eine Zeile keine Taste hat. Suchfeld mit Variante `SearchLineEdit` und Lupe aus `EncyclopediaConfig.search_icon` (wie P11).

**P17 (03.12.):** Einstellungen umgesetzt (Commits 210d31f1, 35842333), Freigabe offen. Entscheidungen: Kopfzeile wie P10/P14/P15 (Titel links, Enzyklopädie-Knopf rechts, Seite „Erste Schritte“ mit der Steuerungs-Tabelle aus P16; der Knopf schließt die Einstellungen). Abschnitt „Steuerung“ nur als Text-Verweis („Alle Tasten stehen in der Enzyklopädie unter „Erste Schritte“.“), kein zweiter Knopf mit gleichem Ziel. „Standard“ mit kurzer Rückfrage (erster Vorschlag) statt Rückgängig-Toast: Die Frage ersetzt die Knopfzeile, nennt was zurückgesetzt wird und dass „Ton aus“ bleibt, Fokus auf „Abbrechen“ (`PrimaryButton`), „Zurücksetzen“ als `SecondaryButton` (nichts Unwiderrufliches, daher kein `DangerButton`); Esc bricht erst die Frage ab, dann schließt es. Im Pausenmenü der Läufe kein Enzyklopädie-Knopf (dort nicht erreichbar), der Verweis bleibt. Startfokus auf „Gesamt“, Pfeiltasten und Esc waren bereits erfüllt und sind jetzt mit echten Tastatur-Eingaben getestet. Werte und Standards unverändert.

**P18 (03.12.):** Patchnotes umgesetzt (Commits e02431fd, b2c0e43a), Freigabe offen. Entscheidungen: Kopfzeile wie P17 (Titel links, Enzyklopädie-Knopf rechts, Seite „Erste Schritte“, da es keine Seite zu den Patchnotes gibt; der Knopf schließt den Dialog wie „OK“, nach einem Update gilt die Version damit als gesehen). Ein Textfeld bleibt: Versionen als Abschnitte mit Leerzeile dazwischen, die neueste oben in der Akzentfarbe des Themes (`AccentLabel`, 7,0 : 1 auf der Fensterfläche) mit Zusatz „· Neueste Version“ (Text und Farbe, Wort in der Config); kein Einklappen (Soll 4.14 verlangt es nicht). Pfeil hoch/runter (48 px), Bild-auf/-ab (eine Höhe) und zusätzlich Pos1/Ende scrollen, auch mit dem Fokus auf „OK“; abgefangen vor der Fokus-Navigation, damit der Fokus nicht hinter den Dialog springt. „OK“ unten rechts mit Startfokus, Tab wechselt nur zwischen „OK“ und Enzyklopädie-Knopf. Textfläche 720 × 560 statt 720 × 420.
