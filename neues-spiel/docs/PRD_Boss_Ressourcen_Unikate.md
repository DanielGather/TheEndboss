# PRD – Boss-Ressourcen und Unikate (Item-Umbau, Teil 3 von 3)

**Projekt:** TheEndboss – Godot 4.7.2 (GDScript)
**Bereich:** Boss-Beute, Schmiede (Werkbank), Leben der Figur, Ausrüstung, Regeln-Fenster, Enzyklopädie
**Stand:** 06.12.2026 · Version 2.3 · Entwurf von Claude Code nach dem Gespräch mit Daniel (angepasst an Tiers und Dungeon-Beute)
**Reihe:** `PRD_Item_Affixe.md` → `PRD_Item_Umschmieden.md` → **dieses PRD**
**Setzt voraus:** Teil 1 und Teil 2 sind umgesetzt: Ausrüstung fällt im Dungeon, jedes Stück hat Grundwert und zwei Affixe mit Tier und Wurf, die Schmiede ist eine Werkbank mit Aktionsliste, Neu würfeln kostet eine Essenz und Barren.
**Gilt zusammen mit:** `CLAUDE.md` im Spielordner (Regeln 1–14), `LEITFADEN_Neuer_Boss.md`, `PRD_Beute_Fortschrittskette.md`, `PRD_Sockel_Praegen.md`. Bei Abweichungen gilt der Code.

> **Pfade:** Code liegt unter `res://src/...`. Namen und Pfade hier sind Vorschläge. Alle Zahlen sind Startwerte.
> **Balancing (Daniel, 06.12.2026):** bleibt vorerst außen vor. Die vier Grenzen in `balancing_ladder.tres` werden nie angefasst (Regel 13).

---

## 0. Entscheidungen

**Von Daniel (06.12.2026):**

| Thema | Entscheidung |
|---|---|
| Boss-Ressourcen | Bosse geben besondere Crafting-Ressourcen. Welche, soll Claude vorschlagen. |
| Seltene Items | **1–2 Items** sollen besonders selten sein und einen starken Effekt geben, gern **immer mit einem Preis**. |

**Von Claude vorgeschlagen (06.12.2026), Daniel prüft:**

| # | Thema | Vorschlag | Warum |
|---|---|---|---|
| C1 | Eine Ressource je Boss | Jeder der vier Bosse gibt genau eine Ressource, und jede erlaubt einen Schritt, den es sonst nicht gibt. | Jeder Boss bleibt lohnend, auch wenn man seine Items schon hat. |
| C2 | Reihenfolge | Je schwerer der Boss, desto gezielter der Schritt: Würfe neu würfeln → Affix festhalten → Affix übertragen → Affix wählen. | Die Kontrolle über das eigene Stück wächst mit dem Fortschritt. |
| C3 | Name der Ressource des Warlocks | **Höllenfunke** statt „Hexenglut“ aus dem Gespräch. | Es gibt schon Glutkohle und Schwarzglut; ein drittes „-glut“ verwirrt. |
| C4 | Name der Seltenheit | **Unikat**. | Kurz, deutsch, und klar von „Kunstwerk“ (Qualität) getrennt. |
| C5 | Die zwei Unikate | **Splitterhandschuhe** (Geschosse) und **Glutträger** (Flächen und Auren). Sie sind eigene Items mit eigenem Bild, zusätzlich zu den Boss-Sets. | Sie decken Daniels zwei Beispiele ab: ein Geschoss mehr und mehr Fläche. |
| C6 | Aufbau eines Unikats | Gewürfelter Grundwert wie jedes Stück, dazu ein **fester Effekt mit festem Preis** statt der zwei Affixe. Nicht umschmiedbar, nicht verderbbar. | Das Besondere ist der Effekt; wäre er würfelbar, wäre es nur ein starker Affix. |
| C7 | Quelle | Nur auf der **höchsten Boss-Stufe**, kleine Chance, mit Garantie nach vielen Siegen, zusätzlich zur normalen Wahl. | Selten, aber nie aussichtslos. |
| C8 | Preis des Glutträgers | Braucht eine **neue Mechanik**: Lebensverlust je Sekunde. | Im Gespräch hieß es „Bausteine gibt es schon“. Für diesen Preis stimmte das nicht (siehe Ist-Stand). |
| C9 | „Schattenschritte“ entfällt | Blink ohne Abklingzeit wird nicht gebaut. | Blink macht 0,2 s unverwundbar; ohne Abklingzeit wäre man dauerhaft unverwundbar, und die Mechaniken des Archivars wären wertlos. |

---

## 1. Ziel

1. **Bosse sind die Quelle für gezieltes Crafting.** Wer ein bestimmtes Stück bauen will, braucht Siege über bestimmte Bosse.
2. **Zwei Stücke, von denen man erzählt.** Ein Unikat ändert, wie ein Build gespielt wird, und kostet etwas, das man einplanen muss.

---

## 2. Ist-Stand (gelesen am 06.12.2026)

| Bereich | Heute | Datei |
|---|---|---|
| Item-Beute | Warlock: 10 Teile und `warlock_staff`, Wahl aus 2. Deathknight: 8 Teile und 2 Stäbe, Wahl aus 2. **Seelenhirte und Archivar haben keine Item-Tabelle.** Nach Teil 1 bleiben die Sets von Warlock und Deathknight, mit gewürfelten Werten. | `boss_loot/*.tres`, `game_content.tres:190` |
| Boss-Stufen | Warlock, Deathknight, Seelenhirte: je 4 Stufen (Leben × 1,15, Schaden × 1,08 je Stufe, ein Affix mehr). Belohnung: 0/1/1/2 zusätzliche angebotene Stücke, Qualität Normal/Normal/Gut/Gut. **Der Archivar hat keine Stufen.** | `boss_tiers/*.tres` |
| Material-Beute | Sicher Kupferbarren und ein Boss-Material (Glutkohle, Knochenstaub, Geisteressenz), dazu eine Chance auf Eisenerz. `LootTableDef`; der Archivar hat keine. | `boss_loot/*_material_loot.tres` |
| Buchung nach dem Sieg | Reihenfolge: Item-Angebot, Material, Runen-Wurf, Schwarzglut. | `boss_run_booking.gd:95` |
| Schwarzglut | Ab Stufe 3 gibt es 1, ab Stufe 4 gibt es 2; ein Boss ohne Stufen gibt 1. | `black_ember_drop.gd:11` |
| Garantie-Zähler | `PityRuleDef` (`key`, `guarantee_after`, `persistent`), dauerhafte Zähler in `MetaProgressionState.loot_pity`. Heute drei Regeln, alle im Dungeon. | `pity_rules.tres`, `pity_state.gd` |
| Zusätzliche Geschosse | `AdditionalProjectilesEffect` (`count`, `angle_offset_deg`, `damage_multiplier`). Die Höchstzahl ist seit dem 03.12. entfallen. | `additional_projectiles_effect.gd` |
| Nie kritisch | `NoCritEffect` (Rune Kalte Präzision): beansprucht die Krit-Regel und verlangt einen Schadens-Zuschlag über 0. Kein Tag-Filter. Bei zwei Krit-Regeln gilt die vordere. | `no_crit_effect.gd` |
| Fläche und Schaden nach Tag | `AreaBonusEffect` und `DamageBonusEffect` haben beide `affected_tags`. | `area_bonus_effect.gd`, `damage_bonus_effect.gd` |
| Leben verlieren | `PlayerVitals.pay_cast_cost` (Leben je Wurf, nie tödlich), Blutpakt (weniger maximales Leben), „Am Abgrund“ (Leben nie über 35 %). **Einen Verlust je Sekunde gibt es nicht**; `regenerate` ignoriert Raten bis 0. | `player_vitals.gd:151`, `:239` |
| Preis anzeigen | Verfluchte Relikte: `drawback_text`, rot im Tooltip (`QualityLook.danger_lines`, `tooltip_danger_color`), Warnung vor dem Lauf (`cursed_warning_format`). | `relic_def.gd:46`, `consumable_preparation.gd:110` |
| „Wirkt nur einmal“ | Gleiche Relikte wirken einmal, der beste Wurf zählt (`ActiveRelic.Status.DUPLICATE`). | `game_state.gd:817` |
| Blink | Abklingzeit 5 s, Unverwundbarkeit 0,2 s. | `blink_config.gd` |

---

## 3. Scope

**In Scope:** vier Ressourcen mit Quellen und je einem Schritt in der Werkbank der Schmiede; die Stufe „Unikat“ mit zwei Stücken; Lebensverlust je Sekunde als neue Mechanik; Fund-Chance mit Garantie; Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge.

**Out of Scope:** Item-Tabellen für Seelenhirte und Archivar (eigenes PRD, wie in `PRD_Beute_Fortschrittskette.md` und `PRD_Boss4_Archivar.md` festgehalten); Boss-Stufen für den Archivar; weitere Unikate; eigene Affixe nur für Boss-Items.

---

## 4. Die vier Ressourcen

Stapelbare Items (`StackableItemDef`), jede mit eigener Akzentfarbe passend zu ihrem Boss (Regel 14) und eigenem Bild.

| Boss | Ressource | Schritt in der Werkbank | Vorbild |
|---|---|---|---|
| Warlock | **Höllenfunke** | **Nachglühen:** Die Würfe aller drei Plätze werden **innerhalb ihres Tiers** neu gewürfelt. Grundwert, Affixe und Tiers bleiben dieselben. | Divine Orb |
| Deathknight | **Frostsiegel** | **Festhalten:** Beim Neuwürfeln bleibt ein gewählter Affix samt Tier und Wurf erhalten, nur der andere wird neu gezogen. | „Präfixe bleiben“ |
| Seelenhirte | **Gebundene Seele** | **Übertragen:** Ein Affix wandert mit Tier und Wurf von einem Stück auf ein anderes derselben Item-Art. Das Quell-Stück zerfällt. | Recombinator |
| Archivar | **Verbotene Seite** | **Auswählen:** Für einen gewählten Affix-Platz zeigt das Spiel drei Affixe im Tier des alten; man nimmt einen oder behält den alten. | Harvest, verhüllte Affixe |

### 4.1 Regeln der Schritte

- **Für alle:** nur Rüstung und Schmuck mit Affixen; nicht für verderbte Stücke, Unikate, Stäbe und Rahmen. Jeder Schritt verbraucht 1 Ressource.
- **Nachglühen:** kostet nur den Höllenfunken. Jeder Platz bleibt in seinem Tier; der neue Wurf kann schlechter sein als der alte. Stückzahl-Affixe ändern sich nicht.
- **Festhalten:** kostet 1 Frostsiegel **und** die normalen Kosten des Neuwürfelns aus Teil 2 (1 Essenz und 2 Barren). Die Essenz bestimmt das Tier-Fenster des neuen Affixes, die Herkunfts-Grenze gilt.
- **Übertragen:**
  - Quelle und Ziel haben dieselbe Item-Art (Helm auf Helm). Die Herkunft darf verschieden sein.
  - Man wählt einen Affix der Quelle und einen Affix-Platz des Ziels. Der Affix ersetzt den alten dort und behält Tier und Wurf.
  - **Die Herkunfts-Grenze des Ziels gilt:** Ein T1-Affix auf einem Krypta-Stück wird zu T4. Das Fenster zeigt das vor dem Übertragen an.
  - Nicht erlaubt, wenn das Ziel den Affix schon hat (als anderen Affix oder als Grundwert), oder wenn es ein Stückzahl-Affix ist, den die Herkunft des Ziels nicht fallen lässt.
  - Die Quelle zerfällt ganz, ohne Essenz und ohne Barren. Geprägte Relikte müssen vorher herausgenommen werden.
- **Auswählen:**
  - Die drei Affixe sind verschieden, kommen aus dem Pool der Item-Art, haben das Tier des Affixes, den sie ersetzen würden, und tragen schon ihren Wurf.
  - Die Verbotene Seite ist verbraucht, sobald die drei gezeigt werden, auch wenn man den alten Affix behält.
  - Wird das Spiel während der Auswahl beendet, bleibt der alte Affix.

### 4.2 Quellen

| Boss | Stufe 1 | Stufe 2 | Stufe 3 | Stufe 4 |
|---|---|---|---|---|
| Warlock, Deathknight, Seelenhirte | 50 % auf 1 | 1 | 2 | 3 |
| Archivar (ohne Stufen) | 2 | | | |

- Die Ressource kommt zusätzlich zur übrigen Beute und erscheint in der Beute-Übersicht nach dem Sieg.
- Etappe 0 prüft, ob die Material-Tabellen dafür reichen: `LootEntryDef` kennt schon `min_tier`, `max_tier` und `pity_key`. Wenn ja, sind es nur neue Einträge in den `.tres`, und der Archivar bekommt seine erste Material-Tabelle.
- Die Ressourcen fallen nur bei Bossen. Sie sind nicht im Laden.

---

## 5. Unikate

### 5.1 Regeln für alle Unikate

| Thema | Regel |
|---|---|
| Aufbau | Grundwert aus dem Pool der Item-Art, gewürfelt wie in Teil 1. Statt der zwei Affixe: ein fester Effekt und ein fester Preis aus der Config. |
| Tier des Grundwerts | Aus dem Fenster seines Bosses auf Boss-Stufe 4 (Warlock T4–T3, Deathknight T2–T1). |
| Qualität | Gewürfelt wie bei Boss-Beute. Sie wirkt nur auf den Grundwert. |
| Sockel | Beim Fund gewürfelt wie bei jedem Stück (Schultern ja, Hände nein). |
| Crafting | Kein Neuwürfeln, kein Verderben, kein Schritt mit Boss-Ressourcen. Sockel hinzufügen und Qualität neu würfeln sind erlaubt. |
| Mehrfach tragen | Dasselbe Unikat wirkt im aktiven Raster nur einmal. Zwei verschiedene Unikate wirken beide. |
| Verlieren | Verkaufen und Einschmelzen verlangen eine eigene Bestätigung. Das Sammel-Einschmelzen überspringt Unikate. Einschmelzen gibt eine Glorreiche Essenz. |
| Anzeige | Eigene Farbe im Raster und im Tooltip. Der Preis steht rot unter dem Effekt, wie bei verfluchten Relikten. Vor einem Lauf warnt der Startbildschirm („Unikat: Du brennst“). |
| Wirkung | Im Dungeon und im Boss-Kampf. |

Technisch: `GridEquipmentItemDef` bekommt ein Feld `unique: UniqueItemDef` (`effects`, `rules`, `description`, `drawback_text`, `accent_color`, Faktoren für die Stärke-Messung). Ein Stück mit `unique` würfelt nur den Grundwert. Effekte und Regeln gehen über dieselben Sammelstellen wie die Affixe aus Teil 1 und werden dort wie sie nach Tags gefiltert.

### 5.2 Splitterhandschuhe (Hände, Deathknight)

| | |
|---|---|
| Effekt | **+2 Geschosse** mit vollem Schaden für jeden Zauber mit Geschossen. |
| Preis | **Zauber mit Geschossen treffen nie kritisch.** |
| Für wen | Geschoss-Builds, die auf Treffer-Menge, Zustände und Elementschaden setzen statt auf Krit. |
| Bausteine | `AdditionalProjectilesEffect` (`count` 2, `damage_multiplier` 1). Für den Preis braucht es eine Variante von `NoCritEffect` ohne Schadens-Zuschlag, die nur für Zauber mit Geschoss-Tag gilt. |
| Wechselwirkung | Das Unikat beansprucht die Krit-Regel **vor** den Runen. Die Rune „Alles auf Krit“ wirkt dann bei Geschoss-Zaubern nicht; der Tooltip der Rune sagt das, solange die Handschuhe getragen werden. Krit-Chance und Krit-Schaden bleiben für andere Zauber wirksam. |
| Ohne Geschoss-Zauber | Kein Effekt und kein Preis. Etappe 0 von Teil 1 hat gezeigt: An den Sammelstellen prüft heute niemand die Tags. Die Effekte eines Unikats laufen deshalb durch denselben Filter wie die Affixe (`AbilityStats.filter_by_tags`), und die Variante von `NoCritEffect` bekommt ein eigenes `applies_to_tags` für das Geschoss-Tag. |
| Schwäche des Preises | Ein Build, der ohnehin nicht auf Krit setzt, zahlt fast nichts (Frage F8). |

### 5.3 Glutträger (Schultern, Warlock)

| | |
|---|---|
| Effekt | **+40 % Radius** und **+25 % Schaden** für Flächen und Auren. |
| Preis | **Du brennst:** Du verlierst jede Sekunde 1,5 % deines maximalen Lebens. |
| Für wen | Flächen- und Auren-Builds mit Lebensraub oder Barriere. |
| Bausteine | `AreaBonusEffect` und `DamageBonusEffect`, beide mit den Tags AOE und Aura. Der Preis ist neu (5.4). |
| Zusammenspiel | Passt zu „Am Abgrund“, zu Regeln für wenig Leben und zur Barriere. |

### 5.4 Neue Mechanik: Selbstbrand

- Neue Regel der Figur `SelfBurnRule` (`PassiveRuleDef`) mit `life_share_per_s`.
- `PlayerVitals` zieht den Anteil in `tick` ab. Dungeon, Arena und beide Simulationen rufen `tick` schon auf (`dungeon_world.gd:701`, `boss_arena.gd:591`, `dungeon_run_simulation.gd:139`, `boss_fight_simulation.gd:92`); `dungeon_world.gd` und `boss_arena.gd` werden nicht länger.
- **Der Verlust ist kein Treffer:** Er geht an der Barriere vorbei, löst keine Treffer-Effekte aus, unterbricht das Aufladen der Barriere nicht und wirkt auch während der Unverwundbarkeit.
- **Er tötet nie:** Bei 1 Leben hört er auf (wie `pay_cast_cost`).
- Lebensregeneration und Lebensraub wirken normal dagegen.
- **Mit dem Schlüsselknoten Geisterhaut** ist das maximale Leben fest 1 (`LifeToBarrierRule.remaining_max_hp`); ein Brand auf dieses Leben würde nichts kosten. Deshalb rechnet der Selbstbrand dann mit dem Leben, das die Figur ohne Geisterhaut hätte, und **die Barriere zahlt** (wie beim Aderlass). Bei leerer Barriere hört er auf (Frage F4).
- **Regeln für wenig Leben** („Unter N % Leben …“, Schaden je fehlendem Leben) sind mit Glutträger fast immer aktiv. Das ist gewollt, gehört aber zur Prüfung der Stärke.
- **Optik (Shader, Partikel, Licht):** Die Figur trägt sichtbar Glut; die Lebensleiste zeigt den Brand als laufende Kante. Im Dungeon und in der Arena.
- Der Damage-Meter zählt den Selbstbrand nicht als Schaden der Figur.

### 5.5 Fund

| Unikat | Boss | Bedingung | Chance je Sieg | Garantie |
|---|---|---|---|---|
| Glutträger | Warlock | Boss-Stufe 4 | 2 % | nach 40 Siegen auf Stufe 4 ohne Fund |
| Splitterhandschuhe | Deathknight | Boss-Stufe 4 | 2 % | nach 40 Siegen auf Stufe 4 ohne Fund |

- Das Unikat kommt **zusätzlich** zur normalen Wahl, mit eigenem Moment (Licht, Ton für legendäre Beute).
- Der Zähler ist dauerhaft (`PityRuleDef.persistent`) und springt nach einem Fund auf 0. Man kann ein Unikat mehrfach finden, zum Beispiel für einen besseren Grundwert.
- Die Seite „Beute“ im „i“ der Boss-Auswahl zeigt das Unikat, die Chance und den Stand des Zählers.

### 5.6 Nicht gebaut, für später notiert

Seelenlaterne (Hals, Seelenhirte: Gegner, die mit einem Zustand sterben, geben für den Lauf mehr Schaden; ein Treffer löscht alle Stapel). Schattenschritte entfällt in der besprochenen Form (C9).

---

## 6. Balancing

- **Ressourcen:** Die vier Schritte heben die Obergrenze der Stärke nicht; sie machen den Weg dorthin gezielter. Die Referenzfiguren bleiben unverändert.
- **Unikate:** Regel 13 verlangt, bei unklarer Stärke nachzufragen (Frage F5). Vorschlag, passend zum zurückgestellten Balancing: Unikate zählen vorerst nicht zur gemessenen Spielerstärke, keine Referenzfigur trägt sie. Bei 2 % je Sieg auf der höchsten Stufe gehört ein Unikat nicht zu einer „realistischen Spielzeit“ der Leiter.
- **Geschosszahl:** Splitterhandschuhe und der Affix „+1 Geschoss“ auf einem zweiten Paar Handschuhe im aktiven Raster können zusammen wirken. Das ist gewollt (Entscheidung vom 03.12., keine Höchstzahl); Etappe 5 misst die Bildzeit mit vielen Geschossen.

---

## 7. Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge

- **Regeln-Fenster (Regel 12):** Die Seite „Schmiede“ aus Teil 2 bekommt die vier Schritte mit Ressource und Quelle. Neue Seite „Unikate“: Regeln, beide Stücke mit Effekt, Preis, Quelle, Chance und Garantie.
- **Begriffe** als `StatTermDef`: Unikat, Selbstbrand, Nachglühen, Festhalten, Übertragen, Auswählen.
- **Enzyklopädie:** Ressourcen im Kapitel der Bosse und der Schmiede. Ein Unikat erscheint als „???“, bis man es einmal gefunden hat (`FoundItems`).
- **Boss-„i“ (Aufteilung wie gehabt):** Ressourcen, Unikat und Chancen stehen auf der Seite „Beute“, nicht bei den Kampf-Regeln.
- **Dev-Werkzeuge:** jede Ressource geben; jedes Unikat ins Lager legen; den Garantie-Zähler setzen.
- **CHANGELOG** je spielersichtbarer Änderung.

---

## 8. Etappen

Jede Etappe: Tests zuerst (rot sehen), dann umsetzen, `powershell -File tools/check.ps1` grün (bis auf die zwei bekannten Stab-Tests), ein Commit je Zweck, Bericht, Stopp bis „weiter“. Für Fenster zuerst die Skills `ui-ux-pro-max`, `godot-ui-containers` und `godot-ui-theming`.

| Nr. | Inhalt | Prüfschritt |
|---|---|---|
| 0 | Lesen: Reichen die Material-Tabellen für die Ressourcen? Reihenfolge der Krit-Regel zwischen Ausrüstung und Runen; Stelle für den Selbstbrand in `PlayerVitals.tick`; was mit Boss-Beute bei vollem Lager passiert | Liste im Bericht |
| 1 | Vier Ressourcen: Items, Bilder, Quellen je Boss und Stufe, Anzeige nach dem Sieg und im Boss-„i“ | Tests mit festem Seed je Boss und Stufe; Config-Tests |
| 2 | Schritte Nachglühen und Festhalten | Tests: Affixe und Tiers gleich und Würfe neu; festgehaltener Affix samt Tier unverändert; jeder Fehlercode |
| 3 | Schritte Übertragen und Auswählen, mit Fenster | Tests: Tier und Wurf wandern mit, Herkunfts-Grenze des Ziels greift; verbotene Fälle; Quelle weg; Auswahl im Tier des alten Affixes; Ressource auch bei „alten behalten“ verbraucht. Bilder; **Daniels Blick** |
| 4 | Grundlage Unikat: `UniqueItemDef`, Sammelstellen, „wirkt einmal“, Sperren in der Werkbank und beim Sammel-Einschmelzen, Tooltip mit rotem Preis, Warnung vor dem Lauf | Tests je Regel aus 5.1 |
| 5 | Splitterhandschuhe | Tests in Dungeon und Arena: zwei Geschosse mehr, nie Krit bei Geschoss-Zaubern, Krit bei anderen Zaubern, Vorrang vor „Alles auf Krit“; Bildzeit mit vielen Geschossen |
| 6 | Selbstbrand und Glutträger, mit Optik | Tests: kein Treffer, Barriere unberührt und lädt weiter, hält bei 1 Leben, nicht im Damage-Meter. Bilder und Aufnahme; **Daniels Blick** |
| 7 | Fund: Chance, Garantie-Zähler, Moment des Fundes, Ton | Tests mit festem Seed; Garantie greift beim 40. Sieg; Zähler übersteht Speichern und Laden |
| 8 | Regeln-Fenster, Enzyklopädie, Dev-Werkzeuge, CHANGELOG | Builder-Tests; Config-Tests |

---

## 9. Akzeptanzkriterien

1. Jeder der vier Bosse gibt seine Ressource in der Menge seiner Stufe; sie liegt als Stapel im Lager.
2. Jeder der vier Schritte tut, was sein Text sagt, verbraucht genau 1 seiner Ressource und ist für verderbte Stücke, Unikate, Stäbe und Rahmen gesperrt.
3. Ein übertragener Affix behält auf dem Ziel Tier und Wurf, höchstens bis zur Herkunfts-Grenze des Ziels; die Quelle ist weg.
4. Ein Unikat hat einen gewürfelten Grundwert, einen festen Effekt und einen rot angezeigten Preis; seine Affixe lassen sich nicht neu würfeln.
5. Mit Splitterhandschuhen fliegen bei jedem Geschoss-Zauber zwei Geschosse mehr, und kein Geschoss-Zauber trifft kritisch, im Dungeon und im Boss-Kampf.
6. Mit Glutträger sind Flächen und Auren größer und stärker, und die Figur verliert jede Sekunde Leben, ohne daran zu sterben und ohne dass die Barriere davon berührt wird.
7. Dasselbe Unikat zweimal im aktiven Raster wirkt nur einmal.
8. Ein Unikat fällt nur auf Boss-Stufe 4 und spätestens beim 40. Sieg ohne Fund.
9. Ein Spielstand aus Teil 2 lädt ohne Fehler und ohne Verlust.
10. Die gemessene Stärke aller Referenzfiguren ist unverändert; `dungeon_world.gd` und `boss_arena.gd` sind nicht länger.
11. Alles Neue steht im Regeln-Fenster und in der Enzyklopädie.

---

## 10. Annahmen (von Claude Code getroffen, bitte widersprechen, wenn etwas nicht passt)

| Nr. | Annahme | Warum |
|---|---|---|
| A1 | Die Ressourcen gibt es nur bei Bossen, nicht im Laden und nicht im Dungeon. | Sonst verliert der Boss seinen Grund. |
| A2 | Seelenhirte und Archivar geben ihre Ressource, auch wenn sie noch keine Item-Beute haben. | Die Ressource hängt nicht an der Item-Tabelle. |
| A3 | Ein Unikat hat keine zufälligen Affixe. | Der feste Effekt ist das Besondere; das Stück bleibt lesbar. |
| A4 | Zwei verschiedene Unikate dürfen zusammen getragen werden. | Sie belegen verschiedene Item-Arten und haben beide ihren Preis. |
| A5 | Der Selbstbrand ist ein fester Anteil, unabhängig von der Qualität. | Ein Preis, der mit dem Stück schrumpft, wäre keiner. |
| A6 | Das Unikat fällt zusätzlich zur normalen Wahl, nicht statt ihr. | Ein Fund soll nie eine Belohnung kosten. |

---

## 11. Offene Fragen an Daniel

| Nr. | Frage | Was gilt, bis du antwortest |
|---|---|---|
| F1 | Sind Splitterhandschuhe und Glutträger die zwei richtigen Unikate? | Ja, diese zwei. |
| F2 | Passen die Namen (Höllenfunke, Frostsiegel, Gebundene Seele, Verbotene Seite, Unikat, Splitterhandschuhe, Glutträger)? | Wie beschrieben. |
| F3 | Fund nur auf Boss-Stufe 4 mit 2 % und Garantie nach 40 Siegen: als Gefühl richtig? | Wie beschrieben. |
| F4 | Selbstbrand mit 1,5 % je Sekunde, der bei 1 Leben aufhört: hart genug, zu hart? Ohne Lebensraub steht die Figur damit dauerhaft bei 1 Leben, und Regeln für wenig Leben sind immer aktiv. Mit Geisterhaut zahlt die Barriere; weil sie sich mit 25 % je Sekunde auflädt, ist der Preis dort klein. Soll die Kombination anders geregelt werden? | Wie in 5.4 beschrieben. |
| F5 | Sollen Unikate zur gemessenen Spielerstärke zählen? | Nein, vorerst nicht. |
| F6 | Passen die Mengen der Ressourcen je Sieg (Stufe 4 gibt 3)? | Wie beschrieben. |
| F7 | Soll beim Übertragen das Quell-Stück ganz zerfallen? | Ja. |
| F8 | Splitterhandschuhe: „nie Krit“ kostet einen Build ohne Krit fast nichts. Reicht dir das als Preis, oder soll etwas dazukommen (zum Beispiel weniger Schaden je Geschoss)? | Nur „nie Krit“. |
