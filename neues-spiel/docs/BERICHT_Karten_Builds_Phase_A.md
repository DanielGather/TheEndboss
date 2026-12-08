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
