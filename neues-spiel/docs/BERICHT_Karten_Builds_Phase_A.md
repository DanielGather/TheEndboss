# Bericht – PRD Karten, Builds und Entwicklungen, Phase A

Etappen-Berichte zu `PRD_Karten_Builds_Entwicklungen.md` (Version 1.1), Etappen A0 bis A8. Nach A8 ist Stopp; danach testet Daniel.

## Vorab

- **Branch:** Der PRD-Branch `claude/sleepy-rubin-jn9klk` zweigt bei `a3e5bda3` ab und liegt 173 Commits hinter `main`. Item-Affixe, Schadensrechnung PoE, Shop-Umbau und die übrigen Änderungen fehlen dort. Gearbeitet wird deshalb auf `claude/karten-builds-phase-a`. Der Branch zweigt von `main` (`ce173e10`) ab und übernimmt beide PRD-Commits per Cherry-pick (das PRD ist die einzige Änderung dort). Der Push dieses Branches veröffentlicht damit auch die Commits von `main`, die bisher nur lokal lagen.
- **Ausgangslage der Tests:** 12 292 Tests, 7 davon rot. Die roten stehen in `test_power_budget.gd`, `test_power_budget_staff_runes.gd`, `test_reference_builds.gd` und `test_debug_ladder_window.gd`. Es sind die bekannten Budget-Tests aus der Schadensrechnung PoE. Die Grenzen bleiben unverändert (Regel 13).
- **Daniels Antworten vom 08.12.:**
  - Nur „Großes Kaliber“: Die ID `fireball_base_damage_boost` wird die Zauberkarte des Feuerballs. Die anderen Zauber verlieren die Grundschaden-Karte.
  - Zauber ohne Element-Formen in Phase A: Die Frostlanze bekommt bis Phase B keine Zusatz-Formen (Mantel, Welle, Schauer).
  - Wegmarken-Optionen hinter Meilensteinen testet Daniel über Dev-Schalter (nur im Debug-Build).
  - Kartenbilder entstehen über die vorhandene Bild-Pipeline (`docs/sprites.md`).

## A0 – Dopplungs- und Namensprüfung

**Fertig**

- Neuer Test `tests/config/test_unique_display_names.gd`. Er geht durch alle Namen in Karten, Talenten und Talentbäumen, Runen, Runenwörtern, Zusatzboni (Verderbnis), Berufungen, Passivbaum, Stab-Eigenschaften, Rahmen, Kunstwerken der Werkbank und der Schmiede sowie Relikten. Gelesen werden die Felder `display_name`, `label` und `notable_name`.
- Erlaubt sind dabei:
  - dieselbe Karte in mehreren Seltenheiten (gleiche `stat_family`),
  - der Zaubername an Fähigkeit, Fertigkeits-Rune und Talentbaum,
  - dieselbe Resource an zwei Stellen.
- Werte-Beschriftungen zählen nicht als Namen: kleine Passivknoten wie „Radius“ und Würfe von Relikten wie „Schaden“.
- Ein zweiter Test meldet, wenn ein Altfall behoben ist. Die Ausnahmeliste schrumpft also mit.

**Funde im Bestand** (vor dem PRD, stehen als Ausnahmeliste im Test; nicht umbenannt, weil das nicht Teil von Phase A ist):

| Name | Doppelt in |
| --- | --- |
| Schnellzauber | Karte · Schlüsselstein des Passivbaums |
| Scharfes Auge | Karte · Notable des Passivbaums |
| Glutherz | Karte · Kunstwerk der Schmiede |
| Nachhall | Wandlung der Feuerwelle · Meisterschaft des Passivbaums |
| Raureif | Knoten einer Berufung · Notable des Passivbaums |
| Ruhige Hand | Knoten einer Berufung · Feuerball-Talent |
| Glutkern | Notable des Passivbaums · Kunstwerk |
| Erneuerung | Notable · Meisterschafts-Thema des Passivbaums |
| Blutdurst, Blutrausch, Wucht | Notable des Passivbaums · Rahmen |
| Krit, Leben, Tempo | Meisterschafts-Thema des Passivbaums · Rahmen |
| Brennpunkt | Meisterschaft des Passivbaums · Feuerball-Talent |
| Meisterkarte | Talentknoten in allen 7 Bäumen (gleiche Bedeutung) |

**Neue Namen aus dem PRD:** Alle rund 140 Namen aus den Abschnitten 5 bis 11 wurden gegen die 460 Namen im Code geprüft. Kein Name ist schon vergeben. Ähnlich, aber nicht gleich:

- **Plasma** (Reaktion) · **Plasmaflamme** (Meisterkarte des Glutstrahls) · **Plasmakugeln** (Vollendung)
- **Kaskade** (Vollendung Kettenblitz) · **Frostkaskade** (Meisterkarte der Frostlanze)
- **Zweig** (Zauberkarte) · **Verzweigung** (Rune)
- **Opfer** (Pakt) · **Opferglut** (Rune) · **Opfergabe** (Notable) · **Brandopfer** (Talent)
- **Aufladen** (Blitz-Wandlung des Mantels, A5) · **Aufladung** (Kanal-Karte, Phase B): Die beiden liegen sehr nah beieinander. Vorschlag für Phase B: Die Kanal-Karte heißt „Hitzestau“ oder ähnlich.

**Bewusst anders:** Der Test prüft die Textvorlagen je Element (`label_template`) erst ab A1, wenn es sie gibt.

**Offene Fragen:** Sollen die Altfälle umbenannt werden? Wenn ja, später und gesondert.

**Im Spiel:** Nichts Sichtbares.

## Etappe A1: Grundlagen

**Fertig**

- **Build im Lauf** (`RunBuild`): Er kennt den Start-Zauber, die aktiven Fähigkeiten, ihre wirksamen Tags und Kennwerte.
  - Eine Wechsel-Rune ersetzt das Element des Start-Zaubers. Die Karten des Laufs sehen also Blitz statt Feuer.
  - Karten können Tags hinzufügen (`adds_tags`), z. B. für spätere Entwicklungen.
  - Elemente aus Karten zählen als weiteres Element (`add_card_element`).
  - `RunUpgradeState` hält den Build als `build`. Er hat weiter genau 20 öffentliche Funktionen.
- **Kennwerte** (`AbilityStatKey`, Feld `stat_keys` in `AbilityTraits`): Geschosse, Durchschlag, Sprünge, Sprungweite, Radius, Takt, Dauer, Begleiter, Fallen, Fluggeschwindigkeit und Zustandsstärke. Alle 13 Fähigkeiten haben ihre Kennwerte in der Config.
- **Neue Voraussetzungen der Karten**:
  - `required_all_tags`: alle Tags müssen da sein.
  - `excluded_tags`: keiner dieser Tags darf da sein.
  - `required_stat_keys`: eine aktive Fähigkeit muss den Kennwert haben.
  - `required_element_count`: so viele Elemente braucht der Build.
- **Kartenpools** (`card_pool`): GENERAL, TARGETED, MECHANIC, ELEMENT, ABILITY, SPELL.
  - Die drei Fähigkeitskarten (Feuerwelle, Flammenmantel, Meteorschauer) sind ABILITY.
  - „Grundschaden erhöhen“ und die 21 Meisterkarten sind SPELL.
  - Alles andere bleibt GENERAL, bis A2 und A3 die neuen Karten bringen.
- **Plätze der Auswahl** (`CardSlotDraw`):
  - Zauberplatz: eine Zauberkarte des Start-Zaubers oder eine Mechanik-Karte zu seinen Tags.
  - Elementplatz: eine Element-Karte oder gezielte Werte seines Elements.
  - Freie Plätze: zuerst die Gruppe würfeln (40 allgemein, 30 gezielt, 30 Mechanik), dann wie bisher die Seltenheit.
  - Vorher kommen wie bisher die Verschmelzungen und die fällige legendäre Karte.
- **Resonanz** (`CardResonance`): Gewicht × (1 + 0,25 × Treffer), höchstens × 2. Als Treffer zählt jede gewählte Karte, die ein Tag mit dem Build teilt. Gilt für freie Plätze, Zauber- und Elementplatz, Pity und Ersatzkarten.
- **Mehr-Topf**:
  - `MoreDamageEffect` multipliziert (30 % und 40 % ergeben × 1,82).
  - Die Obergrenze steht in `UpgradeLimits.max_more_damage_factor` (Startwert × 3).
  - Der Topf für erhöhten Schaden bleibt additiv.
- **Kartennamen je Element**:
  - `label_template` mit `{element_adjective}` und `{element_area}`. Die Wörter je Element stehen als `ElementCardWords` in `dungeon_abilities.tres`: Feuer „Glühende“ und „Weite Flammen“, Frost „Eisige“ und „Weiter Frost“, Blitz „Geladene“ und „Weites Feld“.
  - „Glühende Macht“ und „Weite Flammen“ nutzen die Vorlage.
  - Angezeigt werden die Namen in der Level-up-Auswahl, in der Upgrade-Leiste und im Dev-Panel des Laufs (`CardLabels`).
- **Passivbaum**: Der Sammler gibt Lauftempo statt Aufsammelradius. Großer Knoten +5 % (zusätzlich zu den 2,5 flachen Punkten wie bisher), kleiner Knoten +1 %.
- **Tests**:
  - `test_card_builds.gd` (25 Tests): Build, Wechsel-Rune, Voraussetzungen, Resonanz, Mehr-Topf, Plätze, Kartennamen.
  - `test_card_build_configs.gd` (11 Tests): Prüfungen der Configs.
  - `test_unique_display_names` prüft jetzt auch die Namen je Element.
  - Angepasst: drei Tests des Sammlers, weil er jetzt Lauftempo statt Radius gibt.

**Bewusst anders**

- Die Element-Wörter stehen in `DungeonAbilitiesConfig.card_words`, nicht in einer Element-Config. Sie gehören zu den Karten.
- Die Plätze bestimmen, welche Karten kommen, nicht ihre Reihenfolge. Angezeigt wird weiter nach Seltenheit sortiert.
- Die Pools der freien Plätze sind so zugeordnet: allgemein = GENERAL, gezielt = TARGETED und ELEMENT, Mechanik = MECHANIC, ABILITY und SPELL.
- Der Sammler behält seinen Namen. `PickupRadiusEffect` bleibt im Code, weil Run-Karten und Relikte ihn nutzen. Der Passivbaum nutzt ihn nicht mehr.
- Die Texte „erhöhter Schaden“ der bestehenden Karten werden erst in A2 umbenannt.
- Die Prüfung der Element-Wörter verlangt die drei Einträge nur, wenn eine Karte eine Vorlage hat. Test-Configs ohne Vorlagen bleiben damit gültig.

**Offene Fragen**: keine.

**Im Spiel**: Neue Kartennamen mit Blitz oder Frost. Die Auswahl hat Zauber- und Elementplatz. Gewähltes kommt öfter. Der Sammler gibt Lauftempo.

**Nachtrag zu A1 (vor dem Commit gefunden):** Ein fester Platz (Zauber- oder Elementplatz) weicht nie auf eine seltenere Karte aus, als gewürfelt wurde. Sonst wäre die einzige legendäre Meisterkarte im kleinen Topf des Zauberplatzes bei jedem Level-up gekommen, sobald „Grundschaden erhöhen“ voll ist. Der Test `test_a_slot_never_climbs_to_a_rarer_card_than_rolled` sichert das ab. Freie Plätze weichen wie bisher nach oben aus.

## Etappe A2: Werte-Karten und Mehr-Topf

**Fertig**

- **Ebene 2 (gezielt, Pool TARGETED)**:
  - Feuerkraft, Sturmkraft, Geschosswucht, Kettenstärke: 4 / 10 / 18 / 35 % erhöhter Schaden, nur für Fähigkeiten mit dem Tag.
  - Präzise Geschosse, Präzise Ketten: 6 / 10 / 16 Punkte Krit-Chance, nur für Fähigkeiten mit dem Tag (neues Feld `affected_tags` an `CritChanceBonusEffect`).
  - Flugwind: Geschosse 10 / 20 / 35 % schneller.
  - Zweitruf: 15 % Abklingzeit, höchstens 4 Wahlen. Gilt nur für Zusatz-Fähigkeiten (neue Geltung `Scope.ADDITIONAL_ABILITIES`, am Ende des Enums). Wird erst angeboten, wenn eine Zusatz-Fähigkeit aktiv ist.
- **Ebene 3 (bedingt)** über den neuen `CardHitRuleEffect`, angewandt am Treffer von `CardHitEffects`:
  - Schwelbrand (Feuer): +20 % gegen Brennende.
  - Hinrichtung: +30 % unter 30 % Leben.
  - Spannungsspitze (Blitz): +15 Punkte Krit-Chance gegen Geschockte.
  - Auftakt: Der erste Treffer auf jeden Gegner ist kritisch.
  - Funkenzünder (ein Element): Krits legen den Zustand doppelt so stark auf.
  - Lebensfunke: doppelter Lebensraub bei Krits.
  - Die beiden Schadenskarten zählen in den Topf „erhöht“ des Zaubers. Gerechnet wird (1 + erhöht + Bedingung) / (1 + erhöht). 20 % aus Karten plus Schwelbrand ergeben also 1,4 und nicht 1,44.
  - Auftakt und Spannungsspitze machen einen Treffer nachträglich kritisch, mit dem Krit-Schaden des Zaubers. Bei „Trifft nie kritisch“ passiert das nie, bei Takten auch nicht.
- **Mehr-Topf**:
  - Engführung: 30 % mehr, Preis ein Geschoss weniger, mindestens eines bleibt (`ProjectileCountPriceEffect`). Nur mit dem Kennwert Geschosse.
  - Gläserne Macht (legendär): 40 % mehr, −20 % maximales Leben (`MaxLifePriceEffect`). Die Welt rechnet es ins maximale Leben ein.
  - Reinheit: 25 % mehr, solange der Build höchstens ein Element hat. Dafür gibt es ein neues Feld `max_element_count` an der Karte, und `RunBuild.keep_fitting` lässt den Bonus weg, sobald ein zweites Element dazukommt.
- **Texte**:
  - Die Stärke der Karten heißt jetzt „+x % erhöhter Schaden“ und „x % mehr Schaden“. „Glühende Macht“ heißt in der Beschreibung „erhöhten Schaden“.
  - Neue Texte liegen in einer eigenen Resource `CardStrengthTexts` (`UpgradeStrengthTexts.card_texts`), weil `upgrade_strength_texts.gd` an der 1000-Zeilen-Grenze steht.
- **Tests**: `test_card_values.gd` (15 Tests, Werte aus der Config nachgerechnet) und `test_dungeon_hit_applier_cards.gd` (9 Tests am Treffer).

**Bewusst anders**

- Ebene 2 ohne Frost (Frostkraft) und ohne die Karten für Aura, Kanal, Begleiter und Falle (Aurenglut, Geisterkraft, Fallenkunde, Strahlkraft, Präzise Fallen, Glutfokus, Ausdauer, Taktwerk). Der Grund ist der Umfang von A2: nur Feuer, Blitz, Projektil, Kette und ohne Element. Ebene 3 ohne Sprödbruch (Frost). Das kommt in Phase B.
- Engführung zieht in Phase A nur Geschosse ab. Begleiter und Fallen kommen mit ihren Zaubern in Phase B, bis dahin verlangt die Karte nur den Kennwert Geschosse.
- „Erhöhter Schaden“ steht jetzt überall, wo `damage_bonus_format` gilt, also auch an Knoten des Passivbaums und an Talenten. Das ist richtig, denn alle diese Prozente zählen in denselben Topf.
- Die Bedingungs-Regeln gelten für alle Fähigkeiten. Für den Topf „erhöht“ und den Krit-Schaden nimmt ein Treffer die Werte seines Zaubers. Eine Zusatz-Fähigkeit ohne eigene Quelle nimmt die des Start-Zaubers.
- Die Balancing-Simulation (`DungeonRunSimulation`) zieht Karten. Die Bedingungen am Treffer und den Lebenspreis von Gläserne Macht wendet sie aber nicht an. Mehr-Topf, gezielte Werte und Preise an Geschossen rechnet sie mit, weil sie über `AbilityStats` laufen.

- Präzise Geschosse und Präzise Ketten: Die Beschreibung sagt „Punkte mehr Krit-Chance“, die Stärke-Zeile „+6 % Krit-Chance“ (die bestehende Vorlage `crit_chance_format`). Gemeint ist dasselbe; die Vorlage bleibt, weil sie auch die alten Krit-Karten beschreibt.
- Die Rune Linse heißt „+25 % erhöhter Schaden“, entfesselt aber „+25 % Schaden“ (eigene Vorlage in `RuneUiConfig`). Das Runen-Fenster bleibt in A2 unverändert.
- Der Mehr-Topf wirkt in A2 nur auf den Start-Zauber: Feuerwelle, Flammenmantel und Meteorschauer rechnen ihren Schaden ohne `more_damage_factor`. Das wird in A3 nachgezogen.
- Die Stärke-Zeilen „Gegner im Mantel: +10 % Schaden“ und „+20 % Schaden“ des Meteorschauers haben eigene Vorlagen und bleiben, wie sie sind.

**Offene Fragen**: keine.

**Im Spiel**: Die neuen Karten erscheinen in der Auswahl. Feuer- und Blitzkarten kommen nur mit passendem Build. Gläserne Macht senkt das maximale Leben sichtbar (Test `test_dungeon_world_card_prices.gd`: mitten im Lauf gewählt, sinkt das Maximum, das Leben wird gekappt und die HUD-Leiste erfährt es).

## Etappe A3: Mechanik- und Element-Karten

**Fertig**

- **Mechanik-Karten** (Pool MECHANIC, PRD 7), 15 Stück:
  - Geschosse: Mehrfachschuss (+1 Geschoss, 2 Wahlen), Bohrschuss (+1 Durchschlag, 3 Wahlen), Prellschuss (1 Abprall), Spürsinn (45°/s Lenkung), Prallsplitter (3 Splitter mit je 25 %).
  - Ketten: Weiterleitung (+1 Sprung), Fernsprung (+20 % Sprungweite), Gabelung, Kettenwucht (+6 % je Sprung, ohne Preis), Rückkopplung (letzter Sprung zu dir, 0,5 % Heilung je Gegner).
  - Auren: Zweite Schicht (Außenring ×1,5 mit 50 %), Vergeltung (sofortiger Takt bei einem Nahkampftreffer, höchstens 1-mal je Sekunde), Zähe Luft (15 % langsamer).
  - Flächen: Bebenecho (nach 0,5 s noch einmal 30 %), Wirbelsog (30 px zur Mitte).
- **Rune im Stab verdoppelt**: Prellschuss, Spürsinn und Wirbelsog verdoppeln ihren Kartenanteil, wenn die passende Rune (Abpraller, Zielsuche, Strudel) im Stab steckt. Die Reihenfolge spielt keine Rolle (`CardMechanics.resolve_into`).
- **Element-Karten** (Pool ELEMENT, PRD 8.1), 6 Stück:
  - Feuer: Langer Brand (+1 s, 3 Wahlen), Flugfeuer (Brand springt beim Tod auf 2 Gegner im Umkreis 100), Aschenexplosion (Tod am Brand: Explosion im Umkreis 70 mit 150 % von 10 Takten).
  - Blitz: Starkstrom (+15 % Schock, 3 Wahlen), Kurzschluss (Tod eines Geschockten: 2 Gegner mit 60 % des tödlichen Treffers), Stromfluss (frischer Schock springt halb so stark auf 1 Gegner im Umkreis 80).
  - Folgetreffer der Karten tragen `is_card_reaction` und lösen keine weitere Kartenreaktion aus.
- **Mehr-Topf für Zusatz-Fähigkeiten**: Feuerwelle, Flammenmantel, Meteorschauer, Feuersturm und Glutbeben rechnen jetzt mit `more_damage_factor` (Lücke aus A2 geschlossen).
- **Tests**: `test_card_mechanics.gd`, `test_card_area_and_aura.gd`, `test_dungeon_hit_applier_element_cards.gd`, `test_card_mechanics_in_spells.gd` (an den echten Zaubern), `test_mechanic_and_element_cards.gd` (Seltenheit, Wahlen, Pool, Werte aus dem PRD).

**Bewusst anders**

- Der PRD nennt für Wirbelsog die Rune „Sog“. Im Code heißt die Flächen-Rune Strudel (`PullEffect`); die Karte verdoppelt mit ihr.
- `multi_shot` ist eine frühere Karten-ID, die ein Test als „nicht wiederverwenden“ schützt. Der Mehrfachschuss heißt deshalb `extra_shot`.
- `can_receive_extra_projectiles` aus `AbilityTraits` ist entfernt. Mehrfachschuss hängt jetzt am Kennwert Geschosse und wirkt damit auch auf die Frostlanze, wie im PRD.
- Prallsplitter nutzt die Splitter des Talents Splitterglut. Hat der Feuerball das Talent, gilt das Talent und die Karte tut nichts. Splitter fliegen in Phase A nur bei Feuerball-Flügen.
- Flugfeuer nutzt das bestehende Überspringen des Brands (Lauffeuer). Ein übergesprungener Brand springt nicht weiter.
- Vergeltung löst nur bei Nahkampftreffern aus; Geschosse der Gegner zählen nicht.
- Rückkopplung heilt nur beim Kettenblitz als Start-Zauber, nicht bei gebundenen Zauberern.
- Bebenecho und Wirbelsog wirken auf Feuerwelle, Flammenmantel und Meteorschauer. Puls und Runenmine ziehen schon selbst und bleiben so.
- Startwerte, die der PRD offen lässt: Kurzschluss-Umkreis 150, Splitter-Tempo 600 und -Reichweite 180 (in der Config). Der Spielraum der Verlangsamung (×1,5 des Aura-Radius) ist eine Code-Konstante, weil sie nur die Treffer der Aura selbst eingrenzt.

**Offene Fragen**: keine.


## Etappe A4: Zauberrang, Zauberkarten und Entwicklungen

**Fertig**

- **Zauberrang** (PRD 9.2): `RunEvolutions.get_spell_rank()` zählt jede Wahl einer Karte im Kartenpool `SPELL` (Zauberkarten und Stufen der Meisterkarten) plus `extra_spell_rank` für den Dev-Schalter aus A7.
- **Zauberkarten**: 8 Karten für Feuerball und Kettenblitz, je höchstens 3 Wahlen. Großes Kaliber ersetzt die alte Karte `fireball_base_damage_boost` (ID bleibt). Hitzekern gilt für alle Feuerball-Flächen (Daniels Antwort): Explosion, Ballgröße (auch Sonnenfeuer) und Pfützen von Glutsamen, je +15 %.
- **Angebote** (PRD 9.3): neue Seltenheit `EVOLUTION` (am Ende der Enum). Das Angebot kommt vor der Wandlung einer Zusatz-Fähigkeit. Ab Rang 5 kommen die 3 Entwicklungen des Start-Zaubers, ab Rang 10 die Vollendung der gewählten. Ablehnen ist endgültig; neu würfeln und verbannen sind gesperrt. Die Knöpfe und Texte des Level-up-Fensters nennen Entwicklung und Vollendung.
- **Entwicklungen und Vollendungen** (PRD 9.4), 12 Karten mit `SpellEvolutionEffect`; die Vollendung ersetzt ihre Entwicklung:
  - Feuerkranz/Sonnensystem und Himmelsfeuer/Feuerregen: `FireballCarriers`. Die Würfe laufen über `FireballVolley.launch` mit denselben Werten.
  - Salvenfeuer/Trommelfeuer: als Salve in `AbilityStats` (der Takt kommt aus der Abklingzeit, Eilfeuer zählt also weiter). Der Anstieg je Wurf kommt aus `CastPattern.get_last_shot_index()`.
  - Blitzkugel/Plasmakugeln, Sturmgewitter und Leiterbahn/Kaskade: `ChainCarriers`. Die Würfe sind zusätzliche `PendingStrike` mit eigenem Ursprung und Schadensanteil.
  - Dauerentladung: Abklingzeit und Schaden in `AbilityStats`.
  - `DungeonSpellCarriers` verbindet die Träger mit dem `DungeonSpellcaster`. `SpellCarriersView` zeigt Glut- und Blitzkugeln mit additivem, pulsierendem Schein und zuckenden Funken. Das Aussehen steht in `spell_carriers_look.tres`.
- **Fähigkeitsleiste**: 5 Rang-Punkte unter dem Start-Zauber, ab Rang 5 Rahmen in Entwicklungsgrün, ab Rang 10 in Gold. Der Infokasten nennt Rang und nächste Stufe, damit die Information nicht nur an der Farbe hängt.
- **Tests**:
  - `test_spell_evolution_offers.gd`: Ablauf mit echtem Inhalt (Rang, Angebot bei 5 und 10, Kettenblitz-Lauf, kein Neu würfeln oder Verbannen, Ablehnen endgültig).
  - `test_spell_evolution_stats.gd`: Salve, Trommelfeuer, Dauerentladung, Hitzekern, Zweig, Vollendung ersetzt Entwicklung.
  - `test_spell_carriers.gd`: jede Talent-Form × Entwicklung (Sonnenfeuer, Splitterglut, Glutsamen × Feuerkranz, Salvenfeuer, Himmelsfeuer; Wanderfunke, Donnerkeil, Gewitterwand × Blitzkugel, Dauerentladung, Leiterbahn), dazu Zeitfenster, Obergrenze und Kaskade der Leiterbahn und Statik nur für den eigenen Wurf.
  - `test_spell_rank_display.gd`: Punkte, Rahmenfarben, Zeilen im Infokasten.
  - `test_dungeon_spell_carriers.gd`: Feuerkranz und Leiterbahn in der echten Welt über den `DungeonSpellcaster`.

**Bewusst anders**

- Die Explosion des Feuerballs gibt es nicht nur mit der Rune, sondern auch mit dem Schlüsselknoten Glutbersten. Hitzekern vergrößert sie in beiden Fällen.
- Träger-Würfe zählen nicht als eigener Wurf. Statik, Entladung und Restladung bleiben dem eigenen Wurf, und es gibt kein Blinkfeuer, keine Relikt- oder Kunstwerk-Schüsse. Ihre Treffer lösen Auslöser, Element-Karten und die Heilung von Rückkopplung aber wie jeder Treffer aus.
- Zweig-Startziele verbrauchen ebenfalls keine Ladung.
- Feuerbälle der Träger sind keine Fehlschüsse; „Zweite Chance“ erstattet für sie nichts.
- Himmelsfeuer startet höchstens am oberen Rand des Spielbereichs. Steht das Ziel ganz oben, ist der Fall entsprechend kürzer. Unterwegs trifft der Ball den ersten Gegner auf seiner Bahn, wie jeder Feuerball.
- Instabil verdoppelt nur den eigenen Wurf; Träger werfen einmal je Wurf mit. Das Zauberecho wiederholt die Träger nicht.
- Die Vollendung nutzt dieselbe Seltenheit `EVOLUTION`; die Karte zeigt „VOLLENDUNG“ statt „ENTWICKLUNG“.
- Die Verschmelzungen des Start-Zaubers im Angebot bei Rang 10 kommen erst mit A6.
- Startwerte, die der PRD offen lässt (alle in der Config):
  - Trommelfeuer: Salve 1 s
  - Feuerkranz: Drehung 120° je Sekunde
  - Himmelsfeuer: Fallhöhe 400
  - Blitzkugel: Tempo 60, Gruppen-Umkreis 150
  - Farben: Rahmen ab Rang 10 Gold (`f2c94c`), Entwicklung Grün (`8be04e`)
- Eintrag ins Regeln-Fenster und in die Enzyklopädie folgt gesammelt in A8 (wie im Etappenplan des PRD).

**Offene Fragen**: keine.


## Etappe A5: Blitz-Formen

**Fertig**

- **Form-Element** (PRD 11): `RunBuild.get_form_element()` gibt Blitz, wenn der Start-Zauber Blitz ist (Kettenblitz oder Blitz-Wechsel-Rune), sonst Feuer. `offers_forms()` ist bei Frost falsch (Daniels Antwort: Frost bekommt bis Phase B keine Mantel/Welle/Schauer). Gesperrt wird an zwei Stellen: `UpgradeRoller.is_drawable` (Freischaltung, Wandlung und Verschmelzung einer Form) und `StartUpgrades.pick` (Relikt „Vorbestimmung: Feuermantel“).
- **Tags und Treffer**: Für die sechs Formen (Welle, Mantel, Schauer, Sturm, Glutbeben, Weltenbrand) ersetzt `RunBuild.get_tags` das Element-Tag zur Laufzeit. Damit zählen sie für Sturmkraft statt Feuerkraft, für Reinheit, für Blitz-Element-Karten und für Effekte aus Passivbaum und Ausrüstung (`GameState.get_passive_effects_for` bekommt die Lauf-Tags). `UnlockedAbilities` setzt das Element der Treffer (`use_form_element`), also legen die Blitz-Formen Schock statt Brand.
- **Namen und Texte**: `FormElementVariantDef` (eine je Element) mit `FormOptionText` für alle 19 Optionen (Freischaltungen, Wandlungen, Verschmelzungen, die vier „Weites Feld“-Karten), dazu `AbilityDisplay` mit Blitzfarbe für die sechs Fähigkeiten. Daten in `form_variant_lightning.tres`, eingehängt in `dungeon_abilities.tres` (`form_variants`). Die Texte kommen über `CardLabels.resolve` auf die Karten, über `AbilityInfo.display`/`strikes_format` in Fähigkeitsleiste und Infokasten, und über `DamageMeterTally.owner_names` in Schadensmesser, Auswertung und Diagramm.
- **Optik**: `FormElementLook` (alle Farben und Zahlen, Regel 8) und `LightningArcDrawing` (gezackte Entladungen mit Halo und Kern, deterministisch je Zeitabschnitt, „Blitzen verringern“ macht sie seltener und blasser). Statikfeld: blaue Füllung, knisternder Rand. Donnerwelle: gezackter Blitzring als Front mit radialen Entladungen. Gewitterwolke: Wolke statt Meteor, ein Blitz fährt in den Einschlag, Spannungsfeld mit Entladungen. Gewittersturm: blauer Sturm mit Randentladungen. Mit `use_look(null)` sind die Ansichten wieder Feuer.
- **Tests**: `test_form_elements.gd` (11 Tests: Element je Start-Zauber, Frost-Sperre, Tags, Sturmkraft statt Feuerkraft, Karten-Texte, keine Feuer-Namen in den Blitz-Texten, Anzeigen, Treffer-Element und Schock, Namen im Schadensmesser, Relikt in Blitz- und Frost-Lauf), `test_form_element_views.gd` (4 Tests: Farben der vier Ansichten, kein Meteorschweif, Feuer mit `null`), `test_unique_display_names.gd` sammelt die neuen Namen mit.
- **Aufnahmen**: Szene mit Feuer- und Blitz-Reihe nebeneinander (Statikfeld, Donnerwelle, Gewitterwolke mit Spannungsfeld und Einschlag, Gewittersturm) geprüft; Blitz sieht deutlich anders aus als Feuer.

**Bewusst anders**

- Die Config-Tags der sechs Formen behalten FIRE (PRD: „Tags verlieren FIRE“). Grund: Simulation und Budget-Rechnung lesen die Config-Tags ohne Lauf; dort bleiben die Formen Feuer. Im Lauf ersetzt `get_tags` das Element.
- Eine Variante je Element (`FormElementVariantDef` mit allen Texten und einem Look) statt einer Definition je Form und Element. So kommt Frost in Phase B als eine weitere `.tres` dazu.
- Die IDs im Schadensmesser bleiben (die aktive Zeit hängt an `owner_of_ability`); nur die angezeigten Namen werden für den Lauf ersetzt.
- Die Ticks des Spannungsfelds bleiben `is_burn` im Sinn von „Flächen-Tick“ (wie beim Glutkrater), legen aber Schock statt Brand.
- Mit Kettenblitz + Statikfeld zählt der Build jetzt als ein Element (Reinheit, Element-Platz der Auswahl).
- `StartUpgrades.count_dropped` rechnet die Warnung mit einem Feuerball-Lauf; dass Frost das Vorbestimmungs-Relikt nicht nutzen kann, zählt die Warnung nicht.

**Offen (für A8 oder Daniel)**

- Relikt-Name „Vorbestimmung: Feuermantel“ und die Laufstatistik „Meteor-Schaden“ sagen weiter Feuer.
- Die Symbole der Fähigkeiten behalten ihre Form (Meteor, Flamme); nur die Farbe wechselt. Kartenhintergründe kommen mit den Kartenbildern in A8.
- Regeln-Fenster und Enzyklopädie für die Blitz-Formen folgen gesammelt in A8.

## Etappe A6: Verschmelzungen des Start-Zaubers, Plasma, Wandelkarten

Daniels Antworten vor A6 (08.12.2026): Die Verschmelzung kommt später nach, sobald Rang 10 und Stufe 5 erreicht sind. Ablehnen nimmt Vollendung und Verschmelzung. Welle und Mantel behalten nach der Verschmelzung ihren Schaden.

**Fertig**

- **Glutring und Gewitterkrone** (PRD 9.5): Optionen der Seltenheit `EVOLUTION` mit `fusion_requires_ids` (`AbilityUpgradeOption.is_spell_fusion`) und dem neuen Effekt `SpellFusionEffect`.
  - Weil sie Entwicklungen sind, sind sie nie normal ziehbar, nie verbannbar, und das Angebot hat den Ablehnen-Knopf.
  - `UpgradeRoller.find_due_evolution_offer` legt sie ab Rang 10 neben die Vollendung, auch ohne Entwicklung und auch später.
  - `RunEvolutions`: Wahl und Ablehnen entscheiden die Rang-10-Stufe.
  - `find_fusions_lost_by` warnt bei der Wandlung von Welle oder Mantel.
  - Die Verschmelzung ersetzt die Zusatz-Fähigkeit mit `keeps_required_effects`: Der Platz wird frei, die Wirkung bleibt.
- **Würfe**:
  - `SpellFusionThrows` (8 Feuerbälle je Welle über `FireballVolley.launch`, Kettenblitze als `CarrierStrike` von der Figur auf den ersten Getroffenen jedes Mantel-Takts).
  - `DungeonSpellcaster.throw_fusions` nimmt die Wellen (`UnlockedAbilities.firewave_pulses`) und die neuen `flame_cloak_tick_targets`.
  - Die Würfe laufen über dieselben Wege wie die Träger aus A4, mit voller Gestalt, ohne als eigener Wurf zu zählen.
- **Level-up-Fenster**: Die Karte zeigt „VERSCHMELZUNG“ in der Farbe der Verschmelzung. Die Aufforderung lautet „Vollendung oder Verschmelzung?“ bzw. „Dein Zauber verschmilzt“.
- **Wandelkarten** (PRD 8.3): `ElementShiftEffect`.
  - Ziehbar nur, wenn der Start-Zauber das Ausgangselement hat und noch keine Wandelkarte gewählt ist (`AbilityUpgradeEffect.get_required_start_element`, `UpgradeRoller._fits_start_element`).
  - `RunBuild.add_card_element` gibt das zweite Element jetzt auch dem Start-Zauber. `get_start_element` und damit Kartennamen, Element-Platz und Formen bleiben beim ersten Element.
  - Am Treffer (`CardElementEffects`): Nur Treffer des Start-Zaubers rechnen 40 % gegen die Resistenz des zweiten Elements (`get_element_factor`) und legen dessen Zustand mit 40 % Stärke dazu (`get_second_status`). Der Treffer-Applier legt beide Zustände über `_land_status` auf.
- **Plasma** (PRD 8.2): neue Regel `CardElementEffect.Rule.PLASMA`, legendär, `required_element_count = 2` und `required_all_tags` Feuer + Blitz. `CardElementEffects.advance` prüft alle 250 ms (Config), wer einen brennenden Geschockten im Umkreis 40 berührt, und gibt ihm dessen Brand (`EnemyBurn.catch_from`, wie Lauffeuer).
- **Tests**:
  - `test_spell_fusions.gd` (14 Tests): Angebot neben der Vollendung, allein, später nachgereicht, Ablehnen, Vollendung nimmt Verschmelzung, nie normal ziehbar, Platz frei und Welle wirkt weiter, Warnung bei Wandlung, Gewitterkrone nur mit Kettenblitz, je Talent-Form der Glutring und die Gewitterkrone.
  - `test_element_shift_cards.gd` (6 Tests): Start-Element, zwei Elemente, Plasma statt Reinheit, Resistenz-Mischung, zweiter Zustand nur für den Start-Zauber.
  - `test_dungeon_reactions.gd` (4 Welt-Tests): Glühender Draht schockt, Plasma zündet den Nachbarn an, jeweils mit Gegenprobe.
  - `test_dungeon_spell_fusions.gd` (4 Welt-Tests): Mit Glutring wirft eine Welle den ganzen Ring, mit der Gewitterkrone wirft ein Mantel-Takt einen Kettenblitz, jeweils mit Gegenprobe.

**Bewusst anders**

- Die Verschmelzungen sind keine Seltenheit `FUSION`, sondern Entwicklungen mit Voraussetzungen. So greifen Angebot, Ablehnen und Sperren von A4, und die normalen Verschmelzungs-Wege (garantierte Verschmelzung in der Ziehung, Wandlungs-Angebot) bieten sie nie an.
- Wie die Träger aus A4 werfen Glutring und Gewitterkrone je Richtung bzw. je Takt einen ganzen Wurf: Mit Zwillingsschuss oder Mehrfachschuss sind es also mehr Feuerbälle als 8.
- Die Gewitterkrone wirft nur bei Takten, die jemanden treffen, und zwar auf den ersten Getroffenen. Ohne Gegner im Mantel gibt es kein Ziel.
- Nach der Verschmelzung zählt die Zusatz-Fähigkeit nicht mehr als aktiv. Ihre Tags fehlen deshalb in der Kartenauswahl (wie bei jeder Verschmelzung), und die Fähigkeitsleiste zeigt sie nicht mehr. Sie wirkt aber weiter.
- Die Texte von Glutring und Gewitterkrone sagen „Welle“ und „Mantel“ ohne Element, damit sie mit Feuer- und Blitz-Formen stimmen.
- Wandelkarte: Das zweite Element steckt in den Tags des Start-Zaubers. Karten, die nach Tags gelten (zum Beispiel Sturmkraft mit Glühendem Draht), wirken auf den ganzen Schaden des Start-Zaubers, nicht nur auf 40 %. Die 40 % gelten für Resistenzen und die Stärke des zweiten Zustands.
- Plasma: Ein über Plasma gefangener Brand springt nur weiter, wenn auch dieser Gegner geschockt ist. Plasma ist eine Berührungsregel, keine Auslösung, deshalb gilt die A3-Regel „Ausgelöstes löst nichts aus“ hier nicht.
- In Phase A kommt Plasma nur mit einer Wandelkarte (oder einer Wechsel-Rune plus Formen des anderen Elements), denn die Formen haben seit A5 das Element des Start-Zaubers, und Zauberbund folgt in A7.

**Offen (für A8 oder Daniel)**

- Neue Optik gibt es keine (bewusst, keine Lücke im Spiel): Glutring nutzt die Feuerbälle, Gewitterkrone den Kettenblitz, Plasma die Flammenzunge des Lauffeuers, und Glühender Draht zeigt den Schock wie jeder Schock.
- Regeln-Fenster und Enzyklopädie folgen in A8.

**Offene Fragen**: keine.

## Etappe A7: Wegmarken (Pfade, Schlüsselsteine, Pakte)

Daniels Antworten vor bzw. während A7 (08.12.2026): Kettenmeister und Gewitterherz werden malgenommen. Kritischer Fokus steht außerhalb der Grenze des Mehr-Topfs und wird nicht angeboten, wenn eine Rune im Stab eine eigene Krit-Regel hat. Opfer und Erzwungene Verschmelzung fragen in einem zweiten Schritt im selben Fenster. Beim Zauberbund wählt der Spieler unter den Zaubern seiner übrigen Fertigkeits-Runen. Krönung nur mit gewählter Talent-Form, deren Meisterkarte unter Stufe 2 ist. Dev-Schalter nur im Debug-Build.

**Fertig**

- **Daten** (PRD 10.1): `WaypointConfig` (`waypoint_config.tres`) mit fünf Wegmarken (Level 10 Pfad, 20 Schlüsselstein, 30/40/50 Pakt), 13 Optionen und Vielseitigkeit als Lückenfüller. `WaypointOption` ist eine Karte der Seltenheit Wegmarke außerhalb des Kartenpools, mit Freischaltung (`UnlockConditionDef`, Meilensteine im Spielstand) und eigener Akzentfarbe.
- **Ziehung** (`WaypointRoller`): nur freigeschaltete und passende Optionen (Kritischer Fokus nicht mit Krit-Rune, Gewitterherz nur mit Ketten, Krönung nur mit passender Form, Zauberbund nur mit weiterer Fertigkeits-Rune), aufgefüllt mit Vielseitigkeit.
- **Fenster** (`WaypointOverlay`, `DungeonWaypoints`): Zeitlupe, eigener goldener Rahmen, Ton `WAYPOINT_OPENED`, kein Ablehnen. Karten in einem Raster zu höchstens `level_up_cards_at_full_width` je Reihe mit Bildlauf; Pfeiltasten wechseln Karte und Reihe; Zifferntasten 1–6, soweit belegt. Die Wegmarke kommt vor dem Level-up ihres Levels.
- **Pfade** (PRD 10.2): Kettenmeister (`CardJumpGrowthEffect` 8 %), Hüter (`StandingAuraEffect`), Glutseele (Brand +100 %, Aschenexplosion 100 % × 4 Takte, Radius 60), Sturmseele (Schock +100 %, Kurzschluss 40 %), Sturmschütze. Ein Pfad nimmt Karten seiner Art aus dem Pool und verdoppelt ihre Resonanz; seine Effekte gelten nur für Fähigkeiten mit seinen Tags (`RunWaypoints.get_effects_for`).
- **Schlüsselsteine** (PRD 10.3): Avatar, Gewitterherz (`StormHeartEffect`: höchstens 40 Sprünge, 15 % Verlust je Sprung, mit Kettenwucht/Kettenmeister malgenommen), Kritischer Fokus (`CritFocusEffect`, Krit-Regel FOCUS, Faktor 1 + 3 × Krit-Chance auf Start-Zauber, Welle, Mantel, Schauer und Feuersturm), Zauberbund (`DungeonSpellBond`: eigener Wurf auf eigener Abklingzeit über `DungeonBoundCaster`, `bond_damage_percent` 60).
- **Pakte** (PRD 10.4): Opfer, Erzwungene Verschmelzung, Krönung (Folgeschritte über `WaypointPacts`/`WaypointActionEffect`), Lebenspakt (60 % mehr Schaden, `HealingFactorEffect` 0,5; Belohnungen heilen voll).
- **Hinweis**: Das Ergebnisfenster nennt neu freigeschaltete Optionen (`DungeonWaypoints.describe_new_unlocks`).
- **Dev-Schalter** (F7, nur Debug-Build): alle Wegmarken freischalten, Level setzen, Zauberrang +1.
- **Tests**: Config, Ziehung (mit Pfad-Filter), Pfade und Pakte, `test_waypoint_mechanics.gd` (15), Welt-Tests in `test_dungeon_waypoints.gd` (alle Pakte, Vielseitigkeit, Avatar, Sturmschütze, Hüter, Gewitterherz, Zauberbund-Schritt und -Wurf), `test_waypoint_overlay.gd`, `test_owned_skill_spells.gd`, `test_dungeon_waypoint_dev.gd`, `test_waypoint_unlock_hint.gd`.
- Screenshots der Fenster für Level 10, 20 und 30 in 1920×1080 und 1280×720 geprüft: lange Texte passen, Akzentfarben sichtbar.

**Bewusst anders**

- Der Meilenstein für Sturmseele zählt Kills an Geschockten; ein Kill durch einen Blitz, der selbst schockt, zählt mit.
- Opfer hebt die andere Karte, indem die legendäre Karte ihrer Familie einmal angewendet wird.
- Gewählte Wegmarken stehen im Schadensmesser mit Stufe 0.
- Der Ton der Wegmarke ist vorläufig der Level-up-Ton, tiefer (Tonhöhe 0,7).
- Hüter wirkt nur auf Fähigkeiten mit dem Tag Aura, also heute nur auf den Mantel (und sein Statikfeld).
- Pfad-Effekte gelten nur für Fähigkeiten mit den Tags des Pfads (Sturmschütze nicht auf die Welle).
- Zifferntasten nur 1–6, weil es nur sechs `level_up_choice_N`-Aktionen gibt.
- Zauberbund wirft wie ein ausgelöster Wurf (Strahl und Geister je Abklingzeit einmal), ohne Talente, Runen, Karten und Zauberrang. Sein Element zählt nur für die Zahl der Elemente (Reaktionen, Reinheit), nicht für die Kartennamen.
- Kritischer Fokus nimmt auf Welle, Mantel, Schauer und Feuersturm die Krit-Chance der Figur.
- „Level setzen“ im Dev-Panel überspringt die Wahl je Level; nur fällige Wegmarken und ein Level-up folgen.
- Die Glutseele schwächt keine Aschenexplosion aus Karten: Die stärkere Explosion (Prozent × Takte) gilt ganz, der Radius ist der größere.

**Offen (für A8 oder Daniel)**

- Regeln-Fenster, Enzyklopädie und Kartenbilder folgen in A8.
- Der Hinweis im Fenster nennt nur ← →; hoch/runter wechselt bei mehr als einer Reihe die Reihe.
- Die Beschreibung des Zauberbunds nennt „60 %“ als Text; ändert sich `bond_damage_percent`, muss sie mit.

**Offene Fragen**

- `test_only_legendary_offers_only_legendary_cards_or_fillers` (Dev-Panel) war schon vor A7 wackelig (zufallsabhängig); unverändert.

## Etappe A8: Regeln-Fenster, Enzyklopädie, Kartenbilder, Prüfliste

**Fertig**

- **Seite „Zauber und Karten“** (`InfoSection.Category.SPELL_BUILDS`, `SpellBuildInfoBuilder`, Texte in der neuen `BuildInfoConfig` an der `DungeonInfoUiConfig`):
  - die Auswahl mit Plätzen, Resonanz (Zahlen aus `UpgradePoolConfig`), Element-Namen und Wandelkarten;
  - erhöhter und mehr Schaden, Grenze aus `UpgradeLimits.max_more_damage_factor`, Kritischer Fokus außerhalb;
  - Zauberrang mit den Rängen aus `evolution_spell_rank`/`completion_spell_rank`, Ablehnen;
  - je Start-Zauber alle Entwicklungen, Vollendungen („Vollendung von …“) und Verschmelzungen („Verschmelzung mit …“) aus den Karten;
  - je Element die Formen („Feuerwelle → Donnerwelle“) mit Beschreibung aus `FormElementVariantDef`.
- **Seite „Wegmarken“** (`InfoSection.Category.WAYPOINTS`, `WaypointInfoBuilder`): Level aus den Stufen, Regeln, Vielseitigkeit, je Art die Optionen in ihrer Akzentfarbe mit Beschreibung und Freischaltung („1.000 Kills mit dem Kettenblitz“ bzw. „Von Anfang an frei.“).
- Beide Seiten stehen im Regeln-Fenster (`RULES_CATEGORIES`, nach „Upgrades“) und im Enzyklopädie-Kapitel „Fähigkeiten“. Die Enzyklopädie verdeckt die Namen noch gesperrter Optionen (`WaypointInfoBuilder.get_hidden_names` mit `DungeonWaypoints.list_unlocked_ids`).
- **Kartenbilder**: `FormOptionText.card_background`, `CardLabels` setzt es im Element. Sechs Bilder (1024 × 1536) aus `tools/card_art/generate_card_art.py`: Donnerwelle, Statikfeld, Gewitterwolke für die 15 Blitz-Karten mit Flammen-Bild, je Art ein Wegmarken-Bild für alle 13 Optionen. Geprüft in echten Karten neben der Feuerwelle, in 1920×1080 und 1280×720.
- Vielseitigkeit sagt „erhöhter Schaden“ (ihr Effekt ist `DamageBonusEffect`, also der Topf „erhöht“).
- **Tests**: `test_build_info_pages.gd` (9; jede Option, jede Entwicklung, jede Blitz-Form, Zahlen aus den Configs, Verdecken, beide Seiten in Regeln-Fenster und Enzyklopädie), in `test_form_elements.gd` Bild im Blitz und im Feuer.
- **Prüfliste**: `docs/PRUEFLISTE_Karten_Builds_Phase_A.md`.
- **Nachtrag aus dem vollen Check**: Ohne Element-Config (Test-Fixture) stürzte „Zauber und Karten“ ab; jetzt fehlen dann nur die Formen. Die Seitenzählung in `test_dungeon_info_pages.gd` zählt die zwei neuen Seiten mit.

**Bewusst anders**

- PRD 10.5 will gesperrte Optionen „mit Bedingung“, Regel 12 „???“: wie bei den Unikaten ist nur der Name verdeckt, Wirkung und Bedingung bleiben lesbar. Das Regeln-Fenster im Lauf verdeckt nichts.
- Die Kartenbilder sind prozedural (wie die Friedhof- und Material-Bilder), nicht gemalt wie die vorhandenen. Das obere Drittel bleibt dunkel, weil dort der Text steht. Statt eines Pentagramms trägt der Pakt einen siebenzackigen Stern.
- Das Wegmarken-Fenster hat keinen Enzyklopädie-Knopf, wie das Level-up-Fenster im Lauf; die Seite steht im Regeln-Fenster (Esc).
- Wandelkarten, Plasma und die neuen Karten aus A2/A3 stehen weiter auf der Seite „Upgrades“ (nach Seltenheit); „Zauber und Karten“ erklärt nur die Regeln dazu.

**Offen (für Daniel)**

- Gefallen die Bilder nicht, gehen auch der neutrale Rahmen oder eigene Bilder (nur die `.tres` ändern sich).
- Die Beschreibung des Zauberbunds nennt „60 %“ als festen Text.

**Offene Fragen**: keine. Ende von Phase A, Stopp für Daniels Test.
