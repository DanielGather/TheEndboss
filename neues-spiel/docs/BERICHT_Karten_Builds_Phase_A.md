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
