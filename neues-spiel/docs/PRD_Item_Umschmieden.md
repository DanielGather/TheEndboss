# PRD – Die Schmiede als Werkbank: Umschmieden, Sockel, Qualität, Verderben (Item-Umbau, Teil 2 von 3)

**Projekt:** TheEndboss – Godot 4.7.2 (GDScript)
**Bereich:** Schmiede, Essenzen, Knochenstaub, Geisteressenz, Schwarzglut, Dungeon-Beute, Regeln-Fenster
**Stand:** 06.12.2026 · Version 2.1 · Entwurf von Claude Code nach dem Gespräch mit Daniel (ersetzt Version 1.0 vom selben Tag)
**Reihe:** `PRD_Item_Affixe.md` → **dieses PRD** → `PRD_Boss_Ressourcen_Unikate.md`
**Setzt voraus:** Teil 1 ist umgesetzt: Ausrüstung fällt im Dungeon, jedes Stück hat Grundwert und zwei Affixe mit Tier und Wurf (`ItemAffixes`), gespeicherte Sockelzahl und Herkunft (`origin_id`). Herstellen, Verbessern, Veredeln und Stations-Level gibt es nicht mehr.
**Gilt zusammen mit:** `CLAUDE.md` im Spielordner (Regeln 1–14), `PRD_Essenzen.md` (wird hier in der Wirkung der Essenzen ersetzt), `PRD_Barriere_Schwarzglut_Verderben.md`. Bei Abweichungen gilt der Code.

> **Pfade:** Code liegt unter `res://src/...`. Namen und Pfade hier sind Vorschläge. Alle Zahlen sind Startwerte.
> **Balancing (Daniel, 06.12.2026):** bleibt vorerst außen vor. Die vier Grenzen in `balancing_ladder.tres` werden nie angefasst (Regel 13).

---

## 0. Entscheidungen

**Von Daniel (06.12.2026):**

| Thema | Entscheidung |
|---|---|
| Schmiede | Bleibt. **Verderben von Rüstung** und das Umschmieden sind beim Schmied. |
| Juwelier | Behält die Runen. |
| Essenzen | Werden die **Ressource fürs Umschmieden** und **fallen auch im Dungeon**. |
| Knochenstaub, Geisteressenz | Bekommen eine andere Aufgabe. |
| Sockel | Eine Ressource beim Schmied kann einen **weiteren Sockel** geben („vielleicht“). |
| Ziel | Mehr Möglichkeiten beim Crafting, Ausrüstung an den Build anpassen. Vorbild Path of Exile. |
| Herkunfts-Grenze | Ein Stück bleibt beim Umschmieden **gedeckelt** auf das beste Tier seiner Herkunft (Krypta-Stück höchstens T4). |
| Knochenstaub | Wird **aus dem Laden entfernt**. |

**Von Claude vorgeschlagen (06.12.2026), Daniel prüft.** Jede Zeile ist ein Vorschlag, kein Beschluss.

| # | Thema | Vorschlag | Warum |
|---|---|---|---|
| C1 | Neu würfeln | Beide Affixe werden neu gezogen. Kostet **1 Essenz und 2 Barren**. | Der immer verfügbare Grundschritt. |
| C2 | Essenz bestimmt das Tier | Die Stufe der Essenz legt fest, in welchem Tier-Fenster gewürfelt wird (4.2). | Sechs Essenzen, sechs Tiers: Bessere Essenzen sind sofort verständlich mehr wert. |
| C3 | Herkunfts-Grenze | Kein Platz wird besser als das beste Tier, das die Quelle des Stücks geben kann (Krypta T4). | **Von Daniel bestätigt (06.12.2026).** Sonst hebelt eine zusammengeführte Essenz die Regel „Krypta T6–T4“ aus. |
| C4 | Barren als Kosten | Kupferbarren für Stücke aus der Krypta und vom Warlock, Eisenbarren für Stücke aus dem Friedhof und vom Deathknight. | Barren und vor allem Eisen hätten nach Teil 1 sonst fast keine Verwendung mehr. |
| C5 | Kein Gold | Umschmieden kostet kein Gold. | Die Essenz ist der Preis. Gold behält seine Aufgaben im Laden. |
| C6 | Geisteressenz | Gibt einem Stück **einen weiteren Sockel**, bis zur Höchstzahl 4. | Daniels Idee; die Geisteressenz kommt vom Seelenhirten und ist damit knapp. |
| C7 | Knochenstaub | **Würfelt die Qualität** eines Stücks neu. | Ohne Herstellen ließe sich die Qualität sonst nie mehr ändern. |
| C8 | Grundwert | Wird nie neu gewürfelt. | Ein Stück mit dem richtigen Grundwert in hohem Tier bleibt ein Fund, den man sucht. |
| C9 | Verderben | Schwarzglut verdirbt ein Stück: einmalig, mit offenem Ausgang, danach gesperrt (Abschnitt 6). | Das Glücksspiel am Ende, wie bei den Runen. |
| C10 | Schwerpunkt entfällt | Die Zusätze aus Version 1.0, die bestimmte Affixe wahrscheinlicher machten, gibt es nicht mehr. | Knochenstaub und Geisteressenz haben jetzt andere Aufgaben; gezieltes Crafting kommt über Teil 3. |

---

## 1. Ziel

1. **Ein Fund ist ein Anfang.** Wer ein Stück mit gutem Grundwert, guter Qualität oder vielen Sockeln findet, arbeitet an seinen Affixen weiter.
2. **Alles Überflüssige wird zu Essenz.** Jedes eingeschmolzene Stück bringt einen dem nächsten Wurf näher.
3. **Jede Ressource hat genau eine Aufgabe**, die man sich merken kann.

---

## 2. Ist-Stand (gelesen am 06.12.2026; nach Teil 1 fällt davon weg, was dort unter „Was wegfällt“ steht)

| Bereich | Heute | Datei |
|---|---|---|
| Neu würfeln | Gibt es nirgends. Auch Relikte behalten beim Umprägen ihren Wurf. | `relic_imprint.gd:7` |
| Essenzen | Sechs Stufen (`essence_small` … `essence_glorious`). Quelle: Einschmelzen. Zwei gleiche werden eine der nächsten Stufe. **Keine Beute-Tabelle lässt Essenzen fallen.** Wirkung heute: Schmiede-Zusatz für Qualität, Veredelung, Extra-Sockel. | `essence_config.tres`, `essence_merge.gd`, `item_salvage.gd` |
| Knochenstaub | Deathknight-Material; im Laden gibt es heute 5 Stück für 25 Gold. Heute Schmiede-Zusatz für Qualität. | `forge_config.tres`, `shop_config.tres` |
| Geisteressenz | Seelenhirte-Material. Heute Schmiede-Zusatz für Qualität und Kunstwerk. | `forge_config.tres` |
| Glutkohle | Warlock-Material, spart Erz im Schmelzofen. Bleibt so. | `smelter_config.gd:10` |
| Schwarzglut | Boss ab Stufe 3 gibt 1, ab Stufe 4 gibt 2, Archivar 1; Elite 1 %, Schatz-Goblin 10 %; Rune ab Stufe 3 zerlegen gibt 1. | `black_ember_config.tres` |
| Verderben | Nur Unterstützungs-Runen, beim Juwelier. Ausgänge nach Gewicht: Zusatzbonus 40, Überladen 15, Umformung 10, Nichts 25, Zerbricht 10. Fenster `RuneCorruptionPanel`, Schauspiel `RuneCorruptionShow`, Marke `CorruptedRuneMark`. | `rune_corruption.gd`, `grid_item_view.gd:622` |
| Sockel | Höchstens 4 (`SocketConfig.max_sockets`); nur Kopf, Schultern, Hals, Ring. | `socket_config.gd` |
| Beute-Tabellen | `LootEntryDef` kennt `min_tier`, `max_tier`, `pity_key`. | `loot_entry_def.gd` |
| Gold | Abflüsse: Laden, Platz-Erweiterungen, Meisterschaft zurücksetzen. Keiner im Crafting. | `shop_config.tres` |
| Zeilen-Grenzen | `game_state.gd` ist ausgenommen. `rune_corruption_panel.gd` 579 Zeilen. | `tools/check.ps1` |

---

## 3. Scope

**In Scope:** neue Wirkung und neue Quellen der Essenzen; Affixe neu würfeln; Sockel hinzufügen; Qualität neu würfeln; Verderben von Ausrüstung; das Schmiede-Fenster als Werkbank; Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge.

**Out of Scope:** die vier gezielten Schritte mit Boss-Ressourcen (Teil 3); Stäbe, Rahmen, Runen, Relikte; Feinschliff des Balancings.

---

## 4. Affixe neu würfeln

### 4.1 Regeln

- Erlaubt für jedes Rüstungs- und Schmuckteil mit Affixen. Nicht für Stäbe, Rahmen, verderbte Stücke und Unikate (Teil 3).
- **Beide Affixe** werden neu aus dem Pool der Item-Art gezogen: Affix, Tier und Wurf. Die Regeln aus Teil 1 gelten (zwei verschiedene, keiner gleich dem Grundwert).
- **Es bleibt:** Grundwert samt Tier und Wurf, Qualität, Sockel und Relikte, Kunstwerk-Effekt.
- Es gibt kein Rückgängig. Das Fenster zeigt nach dem Wurf die alten Affixe blass daneben.

### 4.2 Die Essenz bestimmt das Tier

| Essenz | Fenster | Gewicht (schlechteres : besseres Tier) |
|---|---|---|
| Kleine | T6 | – |
| Mittlere | T6–T5 | 2 : 1 |
| Große | T5–T4 | 2 : 1 |
| Prächtige | T4–T3 | 2 : 1 |
| Überragende | T3–T2 | 2 : 1 |
| Glorreiche | T2–T1 | 2 : 1 |

- Jeder der beiden Affixe würfelt sein Tier einzeln im Fenster.
- **Herkunfts-Grenze (C3):** Ein Tier, das besser wäre als das beste Tier der Herkunft des Stücks (Krypta T4, Warlock T3, Friedhof und Deathknight T1; aus der Config über `origin_id`), wird auf diese Grenze gesetzt. Eine Glorreiche Essenz auf einem Krypta-Stück ergibt also T4. Das Fenster zeigt das vor dem Wurf an.
- **Stückzahl-Affixe** (+1 Durchschlag, +1 Kettensprung, +1 Geschoss) können nur erscheinen, wenn die Herkunft des Stücks sie auch fallen lässt (Teil 1, 4.5), und +1 Geschoss nur mit einer Überragenden oder Glorreichen Essenz.

### 4.3 Kosten

| Herkunft des Stücks | Kosten je Wurf |
|---|---|
| Krypta, Warlock | 1 Essenz und 2 Kupferbarren |
| Friedhof, Deathknight | 1 Essenz und 2 Eisenbarren |

### 4.4 Woher Essenzen kommen

| Essenz | Krypta | Friedhof |
|---|---|---|
| Kleine | ab Stufe 1 | – |
| Mittlere | ab Stufe 3 | – |
| Große | ab Stufe 6 | ab Stufe 1 |
| Prächtige | – | ab Stufe 3 |
| Überragende | – | ab Stufe 6 |
| Glorreiche | – | ab Stufe 10 |

- **Dungeon:** Elite-Gegner 10 %, Truhen 1 bis 2, Schatz-Goblin 2; je Fund die beste Essenz, die die Stufe erlaubt, mit halber Chance, sonst die darunter. Als Einträge in den Beute-Tabellen (`LootEntryDef` mit `min_tier`).
- **Einschmelzen:** eine Essenz passend zum besten Tier des Stücks (Teil 1, 4.10).
- **Zusammenführen:** zwei gleiche werden eine der nächsten Stufe, wie heute.
- Die Marken 3, 6 und 10 sind dieselben wie bei den Tier-Fenstern der Beute.

---

## 5. Sockel und Qualität

### 5.1 Sockel hinzufügen (Geisteressenz)

- Nur für Item-Arten mit Sockeln (Kopf, Schultern, Hals, Ring), bis höchstens 4.
- Geprägte Relikte bleiben, wo sie sind.

| Der Sockel wird der … | Kosten |
|---|---|
| erste | 1 Geisteressenz |
| zweite | 2 Geisteressenzen |
| dritte | 4 Geisteressenzen |
| vierte | 8 Geisteressenzen |

### 5.2 Qualität neu würfeln (Knochenstaub)

- Kostet **3 Knochenstaub**. Gewürfelt wird mit den Chancen des Funds (Teil 1, 4.7): Normal 60 %, Gut 25 %, Erlesen 10 %, Meisterwerk 4 %, Kunstwerk 1 %.
- Die neue Qualität kann schlechter sein. Ab Meisterwerk verlangt das Fenster eine Bestätigung.
- Wird ein Stück zum Kunstwerk, bekommt es einen Effekt aus seinem Pool. Verliert ein Kunstwerk seine Qualität, verliert es auch den Effekt.
- Knochenstaub gibt es nur noch beim Deathknight. Das Angebot im Laden (`shop_config.tres`) wird mit diesem PRD entfernt (Daniel).

---

## 6. Verderben von Ausrüstung

### 6.1 Ablauf

- Eigene Zeile in der Werkbank. Kostet **1 Schwarzglut**.
- Das Fenster zeigt die fünf Ausgänge mit ihren Chancen und verlangt eine Bestätigung („Das lässt sich nicht rückgängig machen.“).
- Danach ist das Stück **verderbt**: kein Neuwürfeln, kein Qualitäts-Wurf, keiner der Schritte aus Teil 3 und kein zweites Verderben. Sockel hinzufügen, Prägen, Einschmelzen, Verkaufen und Ausrüsten bleiben möglich.
- Verderbte Stücke tragen im Raster dieselbe Marke wie verderbte Runen (`CorruptedRuneMark`).

### 6.2 Ausgänge (`ItemCorruptionConfig`)

| Ausgang | Gewicht | Was passiert |
|---|---|---|
| Dritter Affix | 25 | Ein weiterer Affix aus dem Pool kommt dazu. Sein Tier kommt aus dem besten Fenster der Herkunft: Krypta T5–T4, Warlock T4–T3, Friedhof und Deathknight T2–T1. |
| Überladen | 20 | Jeder Platz steigt um ein Tier, **auch über die Herkunfts-Grenze**. Ein Platz auf T1 bekommt stattdessen den besten Wurf seines Bereichs. |
| Umbruch | 15 | Einer der beiden Affixe wird neu gewürfelt (Tier wie bisher). |
| Nichts | 30 | Nur verderbt. |
| Zerfall | 10 | Einer der beiden Affixe verschwindet; der Platz bleibt leer. |

Das Stück selbst geht nie verloren (Frage F4).

### 6.3 Folgen für `ItemAffixes`

Die Klasse aus Teil 1 muss dafür null bis drei Affixe halten und `is_corrupted` speichern. Neue Felder haben einen leeren Standardwert; ein Spielstand aus Teil 1 lädt ohne Migration.

---

## 7. Technik

- **Config:** `EssenceDef` verliert Qualitäts-Bonus, Veredelung und Extra-Sockel und bekommt `tier_window` (bestes und schlechtestes Tier, Gewichte). `ReforgeConfig` (`reforge_config.tres`): Barren je Herkunft, Kosten der Sockel, Kosten des Qualitäts-Wurfs, Liste der Aktionen (`ReforgeActionDef` mit `id`, Name, Beschreibung, Akzentfarbe nach Regel 14). `ItemCorruptionConfig` mit den fünf Gewichten. Essenz-Einträge in den Beute-Tabellen beider Dungeons.
- **Domain (Regel 5):** `ItemReforge.plan_reroll`, `plan_add_socket`, `plan_reroll_quality`, jeweils mit `apply_*`; `ItemCorruption.plan_corrupt` und `apply_corrupt`. Der Zufall kommt als Parameter. `GameState` wendet an, bucht die Ressourcen und speichert.
- **Fehlercodes (Regel 6):** `REFORGE_NOT_REFORGEABLE` (Stab, Rahmen, Unikat), `REFORGE_ITEM_CORRUPTED`, `REFORGE_NO_ESSENCE`, `REFORGE_NO_MATERIAL`, `REFORGE_NO_SOCKETS_ON_TYPE`, `REFORGE_MAX_SOCKETS`, `ITEM_CORRUPT_NO_CURRENCY`, `ITEM_ALREADY_CORRUPTED`.
- **Fenster:** zuerst die Skills `ui-ux-pro-max`, `godot-ui-containers` und `godot-ui-theming`. Das Schmiede-Fenster hat keine Rezepte mehr. Links das Stück mit Grundwert und Affixen samt Tier und Bereich, rechts die Liste der Aktionen mit Kosten und Vorrat, darunter das Fenster der eingelegten Essenz und die Chancen des Pools. Einschmelzen bleibt ein eigener Bereich. Etappe 0 klärt den Aufbau nach dem Stand von Teil 1.
- **Schauspiel:** kurzer Moment beim Wurf (alte Zeilen lösen sich, neue erscheinen einzeln, ein hohes Tier mit eigenem Akzent), beim Verderben ein eigener je Ausgang. `RuneCorruptionShow` ist runen-spezifisch; Etappe 0 prüft, was sich teilen lässt. Töne nur über `audio_config.tres`.
- **Mehrmals würfeln:** Der Knopf „Neu würfeln“ behält den Fokus, damit man mehrmals hintereinander würfeln kann, ohne die Maus zu bewegen.

---

## 8. Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge

- **Regeln-Fenster (Regel 12):** neue Seite „Schmiede“: Neu würfeln mit Kosten, die sechs Essenzen mit Fenster und Quelle, Herkunfts-Grenze, Sockel, Qualität, Verderben mit Ausgängen und Chancen. Die Seite „Essenzen“ wird neu geschrieben. Die Seite „Schwarzglut und Verderben“ nennt die Ausrüstung als zweites Ziel.
- **Begriffe** als `StatTermDef`: Umschmieden, Herkunfts-Grenze, Überladen (Ausrüstung), Zerfall.
- **Enzyklopädie:** dieselbe Seite im Kapitel der Schmiede; ein `EncyclopediaButton` im Fenster führt dorthin.
- **Dev-Werkzeuge:** kostenlos würfeln; Ausgang des Verderbens erzwingen; Essenzen, Knochenstaub, Geisteressenz und Schwarzglut geben.
- **CHANGELOG** je spielersichtbarer Änderung.

---

## 9. Etappen

Jede Etappe: Tests zuerst (rot sehen), dann umsetzen, `powershell -File tools/check.ps1` grün (bis auf die zwei bekannten Stab-Tests), ein Commit je Zweck, Bericht, Stopp bis „weiter“.

| Nr. | Inhalt | Prüfschritt |
|---|---|---|
| 0 | Lesen: Schmiede-Fenster nach Teil 1; was von `RuneCorruptionShow` teilbar ist; wo Essenzen, Knochenstaub und Geisteressenz noch gelesen werden; wie Essenzen in die Beute-Tabellen passen | Liste und Empfehlung im Bericht |
| 1 | Essenzen neu: `EssenceDef` mit Fenster, Einträge in den Beute-Tabellen von Krypta und Friedhof | Config-Tests; Tests mit festem Seed je Dungeon und Stufe |
| 2 | Neu würfeln: `ReforgeConfig`, `ItemReforge.plan_reroll`, Kosten nach Herkunft, Herkunfts-Grenze, Fehlercodes | Tests mit festem Seed; Grundwert, Qualität und Sockel unverändert; Krypta-Stück nie über T4; jeder Fehlercode |
| 3 | Sockel hinzufügen und Qualität neu würfeln; Knochenstaub aus dem Laden entfernt | Tests: Der Laden bietet keinen Knochenstaub mehr an; Kosten je Sockel, Grenze 4, Relikte bleiben; Verteilung der Qualität über 10 000 Würfe; Kunstwerk-Effekt kommt und geht mit der Qualität |
| 4 | Die Werkbank im Schmiede-Fenster mit allen drei Schritten, Schauspiel, Töne | Bilder in 1920×1080 und 1280×720; **Daniels Blick** |
| 5 | Verderben: Erweiterung von `ItemAffixes`, `ItemCorruption`, fünf Ausgänge, Sperre | Tests je Ausgang mit festem Seed; verderbtes Stück lässt sich nicht umschmieden; Spielstand aus Teil 1 lädt |
| 6 | Verderben im Fenster, Schauspiel je Ausgang, Marke im Raster | Bilder und Aufnahme je Ausgang; **Daniels Blick** |
| 7 | Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge, CHANGELOG | Builder-Tests; Config-Tests |

---

## 10. Akzeptanzkriterien

1. Essenzen fallen in beiden Dungeons nach der Tabelle in 4.4 und entstehen beim Einschmelzen.
2. Ein Rüstungs- oder Schmuckteil lässt sich für 1 Essenz und 2 Barren neu würfeln; danach hat es zwei neue Affixe, alles andere am Stück ist unverändert.
3. Die Tiers der neuen Affixe liegen im Fenster der Essenz und nie über der Herkunfts-Grenze des Stücks; das Fenster zeigt beides vor dem Wurf.
4. Mit Geisteressenz bekommt ein Stück einen weiteren Sockel, bis höchstens 4; geprägte Relikte bleiben.
5. Mit Knochenstaub wird die Qualität neu gewürfelt; ein Kunstwerk-Effekt kommt und geht mit der Qualität. Knochenstaub gibt es nicht mehr im Laden.
6. Ohne genug Ressourcen passiert nichts, und das Fenster sagt warum.
7. Verderben kostet 1 Schwarzglut, zeigt vorher die Chancen und endet in genau einem der fünf Ausgänge.
8. Ein verderbtes Stück lässt sich ausrüsten, prägen, einschmelzen und verkaufen und kann Sockel bekommen, aber nicht mehr umgeschmiedet und nicht erneut verdorben werden.
9. Stäbe, Rahmen und Unikate lassen sich nicht umschmieden.
10. Ein Spielstand aus Teil 1 lädt ohne Fehler und ohne Verlust.
11. Alles Neue steht im Regeln-Fenster und in der Enzyklopädie.

---

## 11. Annahmen (von Claude Code getroffen, bitte widersprechen, wenn etwas nicht passt)

| Nr. | Annahme | Warum |
|---|---|---|
| A1 | Jeder Wurf kostet gleich viel, egal wie oft man schon gewürfelt hat. | Einfach und vorhersehbar. |
| A2 | Das Stück darf im aktiven Raster liegen, während man es bearbeitet. | Die Werte ändern sich sofort über `stats_changed`; Umlagern wäre nur Klickarbeit. |
| A3 | Die Chancen stehen offen im Fenster. | Wie beim Verderben der Runen (dort A5). |
| A4 | Ein Stück mit leerem Affix-Platz (nach Zerfall) bleibt so. | Es ist verderbt; der Verlust ist der Preis des Glücksspiels. |
| A5 | Verderben kostet immer 1 Schwarzglut. | Wie bei den Runen (dort A3). |
| A6 | Verderbte Ausrüstung zählt vorerst nicht zur gemessenen Spielerstärke. | Balancing ist zurückgestellt; so hielt es auch das Runen-PRD. |
| A7 | Die Essenz-Tasche und das Zusammenführen bleiben unverändert. | Sie hängen nicht an der alten Wirkung. |

---

## 12. Offene Fragen an Daniel

| Nr. | Frage | Was gilt, bis du antwortest |
|---|---|---|
| F1 | Herkunfts-Grenze beim Umschmieden. | **Entschieden (Daniel, 06.12.2026):** Sie gilt. Nur „Überladen“ beim Verderben kommt darüber (Frage F4). |
| F2 | Kosten: 1 Essenz und 2 Barren, kein Gold. Passt das, und reicht dir das als Verwendung für Eisen? | Wie beschrieben. |
| F3 | Geisteressenz für Sockel und Knochenstaub für die Qualität: richtig herum? Und darf der Qualitäts-Wurf auch **Kunstwerk** ergeben (1 % je Wurf)? Knochenstaub gibt es jetzt nur noch beim Deathknight. | **Entschieden (Daniel, 06.12.2026):** Knochenstaub ist nicht mehr im Laden. Bis zu deiner Antwort auf den Rest: wie beschrieben, Kunstwerk ist möglich. |
| F4 | Verderben: Soll der schlechteste Ausgang nur einen Affix kosten, oder wie bei den Runen das ganze Stück? | Nur einen Affix. |
| F5 | Passen die Fenster der Essenzen (4.2) und ihre Quellen (4.4)? Dazu das Einschmelzen aus Teil 1: Es gibt die Essenz zum **besten** Tier des Stücks. Ab Friedhof Stufe 10 trägt etwa jeder dritte Fund ein T1 und würde zu einer Glorreichen Essenz; Essenz-Funde und Zusammenführen wären dann fast überflüssig. Alternative: die Essenz zum **schlechtesten** Tier des Stücks. | Fenster und Quellen wie beschrieben; Einschmelzen nach dem besten Tier. |
