# PRD – Kampagne, Zauber-Menü mit Zauberleiste und Endgame (Dach-PRD zum Umbau)

**Projekt:** TheEndboss – Godot 4.7.2 (GDScript)
**Bereich:** Spielablauf (Kampagne statt Dungeon-Auswahl), Fähigkeiten (Zauber-Menü, Zauberleiste, Zielen von Hand), Charakter-Level, Runen, Ausrüstung, Spielstand, Balancing
**Stand:** 17.12.2026 · Version 0.1 · Entwurf von Claude Code nach dem Gespräch mit Daniel
**Gilt zusammen mit:** `CLAUDE.md` im Spielordner (Regeln 1–14), `PRD_Staebe_Runen_Passivbaum.md`, `PRD_Zauber2_Ausloeser_Runenwoerter.md`, `PRD_Barriere_Schwarzglut_Verderben.md`, `PRD_Berufungen_Passivbaum.md`, `PRD_Dungeon_Skalierung.md`. Bei Abweichungen gilt der Code.

> **Was dieses PRD ist:** das Dach über den ganzen Umbau. Es legt Richtung, Reihenfolge und Schnittstellen fest. Etappe 1 und 2 sind hier so genau beschrieben, dass sie gebaut werden können; die späteren Etappen bekommen vor ihrem Start ein eigenes PRD.
> **Pfade:** Code liegt unter `res://src/...`. Namen und Pfade hier sind Vorschläge. Bestehende Strukturen erweitern, Abweichungen im Etappen-Bericht nennen. Alle Zahlen sind Startwerte.

---

## 0. Entscheidungen (Daniel, 17.12.2026)

| Thema | Entscheidung |
|---|---|
| Spielablauf | Das Spiel wird umgebaut wie PoE: erst eine **Kampagne aus Zonen**, am Ende die **Dungeons als „Maps“**, in denen man seinen Build testet und bessere Ausrüstung holt. |
| Level-up-Karten | Das Karten-System im Lauf fliegt aus dem Hauptspiel. Es bleibt im Code und wird **vielleicht für zusätzlichen Inhalt** wiederverwendet. |
| Charakter-Level | Der Charakter hat ein Level; mit den Punkten wählt er im **Passivbaum**. (Das gibt es seit dem 15.11.2026, siehe 2.) |
| Mehr Zauber | Neben dem Hauptzauber gibt es Zauber auf den Tasten **1, 2, 3**. Dafür kommen neue Zauber: **defensive, Schadens-Verstärker und Ähnliches**. |
| Runen | Runen passen weiter die Zauber an, damit verschiedene Builds entstehen. |
| Ausrüstung | Bekommt bei Bedarf **mehr Werte** und Wege, Zauber oder Spielstil zu beeinflussen. |
| Zielen | **Überall von Hand**, auch im Dungeon. |
| Platz der Runen | **Eigenes Zauber-Menü wie in PoE**, nicht mehr im Stab und nicht in der Ausrüstung. Grund: Es soll mehrere Waffen geben, und beim Waffentausch sollen die Zauber bleiben. Das ersetzt die Zeile „Platz der Runen: Im Stab“ im Stäbe-PRD. |
| Talentbäume je Zauber | **Bleiben** neben Runen und Passivbaum. |

Vorschlag von Claude Code, noch nicht bestätigt: Umfang der Kampagne (3 Akte mit je 5 Zonen), Akt-Bosse, Dungeon-Karten als Items. Siehe Abschnitt 9.

---

## 1. Ziel

1. **Ein Weg durch das Spiel.** Heute wählt man einen von zwei Dungeons und eine Stufe. Künftig führt eine Kampagne von Zone zu Zone, jede mit eigenem Ziel, und endet im Endgame.
2. **Der Build ist der ganze Charakter.** Vier Zauber statt einem, jeder mit eigenen Runen, dazu Passivbaum, Talentbäume, Berufung und Ausrüstung. Nichts davon würfelt der Lauf neu.
3. **Der Spieler spielt selbst.** Zielen von Hand, Zauber auf Tasten, Verteidigung und Verstärkung zur richtigen Zeit.
4. **Waffe und Zauber sind getrennt.** Ein neuer Stab ändert Schaden und Eigenschaft, nicht die Zauber.
5. **Das Endgame trägt lange.** Dungeons mit gewürfelten Erschwernissen: Wer mehr riskiert, bekommt mehr Beute.

---

## 2. Ist-Stand (gelesen am 17.12.2026)

| Bereich | Heute | Datei |
|---|---|---|
| Dungeons | Zwei: Krypta (feste Arena) und Friedhof (unendliche Karte). Ein Dungeon ist eine `DungeonDef` mit Stufen, Wellen oder Director, Endbedingung, Modifikatoren und Überschreibungen je Stufe. | `config/dungeon/dungeon_def.gd`, `dungeons/*.tres` |
| Endbedingungen | Steckbar: alle besiegen, Zeit überleben, Boss besiegt, Tod der Figur. | `*_end_condition.gd` |
| Modifikatoren | Drei: Schwarm, Zerbrechlich, Lange Laser. Dazu Elite-Affixe. | `config/dungeon/modifiers/` |
| Bosse | Vier in der Boss-Arena: Warlock, Deathknight, Seelenhirte, Archivar. | `features/boss_arena/` |
| Charakter-Level | **Vorhanden.** EP aus den Gesamt-Kills (1 EP je Kill, egal welcher Gegner), Tabelle `xp_per_level`, ein Passivpunkt je Level, Höchstlevel 100. | `domain/meta/character_level.gd`, `config/meta/passive_tree_config.gd` |
| Zielen | Im Dungeon schießt der Start-Zauber von selbst auf den nächsten Gegner (`FireballAutoCast` in `StartSpell`), im Boss-Kampf per Maus. Die Balancing-Simulation benutzt denselben Auto-Takt. | `domain/dungeon/start_spell.gd`, `domain/balancing/dungeon_run_simulation.gd` |
| Fähigkeitenleiste | Plätze für `fire`, `ability_secondary` (gebundener Zauber), `blink` und die noch leeren `ability_1` bis `ability_3`. | `config/ability_bar_config.tres` |
| Zauber | Fertigkeits-Runen für Feuerball, Kettenblitz, Pulsschlag, Frostlanze, Glutstrahl, Glutgeister und Runenmine. Feuerwelle, Flammenmantel und Meteorschauer sowie ihre Verschmelzungen kommen nur über Level-up-Karten. Alle machen Schaden. | `domain/dungeon/dungeon_ability.gd`, `config/runes/rune_catalog.tres` |
| Platz der Runen | Im Stab: 1 Fertigkeits-Rune, 1 bis 4 Unterstützungs-Runen (nach Stabart und Qualität), Boss-Stäbe mit Bindungsplätzen für Auslöser und gebundenen Zauber. | `config/runes/staff_item_def.gd`, `staff_config.gd` |
| Waffen | Acht Stäbe, jeder mit Angriffsschaden und einer Eigenschaft. Andere Waffenarten gibt es nicht. | `config/items/*staff*.tres` |
| Charakterwerte | Elf `Stats.StatKey`, darunter Flächenwirkung, Zustandsstärke und Barriere. Rüstung oder Widerstände der Figur gibt es nicht. | `domain/stats.gd` |
| Spielstand | `schema_version` 38, Migration in `save_migration.gd`. | `domain/save_data.gd` |

---

## 3. Zauber-Menü (ersetzt die Runenplätze im Stab)

### 3.1 Aufbau

Ein eigenes Fenster „Zauber“ mit **vier Zauberplätzen**:

| Platz | Taste (InputMap) | Frei ab |
|---|---|---|
| Hauptzauber | `fire` (Linksklick, gehalten = Dauerfeuer) | Beginn |
| Zauber 1 | `ability_1` | Kampagne, Akt 1 |
| Zauber 2 | `ability_2` | Kampagne, Akt 2 |
| Zauber 3 | `ability_3` | Kampagne, Akt 3 |

Jeder Platz nimmt **eine Fertigkeits-Rune** und darunter **Unterstützungs-Runen** auf. Unterstützungen wirken nur auf den Zauber ihres Platzes. Blink bleibt auf `blink` und steht nicht im Menü.

### 3.2 Regeln

- Eine Rune liegt in höchstens einem Platz. Dieselbe Fertigkeits-Rune kann nicht zweimal wirken.
- Runen lassen sich jederzeit außerhalb eines Laufs herausnehmen und umstecken (wie heute).
- Eine Unterstützungs-Rune passt nur, wenn ihre Tags zum Zauber passen (heutige Prüfung über `AbilityTag`).
- Runenstufen, Verschmelzen, verderbte Runen und Runenwörter bleiben. Ein Runenwort entsteht aus den Runen **eines** Platzes.
- **Zahl der Unterstützungs-Plätze je Zauberplatz:** kommt nicht mehr vom Stab. Vorschlag: 2 zu Beginn, bis zu 4, freigeschaltet über Kampagnen-Belohnungen und Schwarzglut (offene Frage F1).

### 3.3 Was aus dem Stab wird

Der Stab behält **Angriffsschaden, Eigenschaft und Akzentfarbe**. `support_slot_count`, `support_slot_count_max` und die Zuschläge nach Qualität entfallen; die Qualität eines Stabs wirkt dann nur noch auf seinen Schaden. Die Bindungsplätze der Boss-Stäbe (Auslöser und gebundener Zauber) bleiben vorerst am Stab, weil sie dessen Eigenschaft sind (offene Frage F2). Weitere Waffenarten bekommen ein eigenes PRD; das Zauber-Menü kennt nur „die Waffe“, nicht „den Stab“.

### 3.4 Spielstand

Schema 39. Die Migration legt die Runen des Stabs im aktiven Raster in den Hauptzauber; Runen aus anderen Stäben kommen ins Runen-Lager. Keine Rune geht verloren; dazu gibt es einen Test mit einem Spielstand der Version 38.

### 3.5 Regeln-Fenster und Enzyklopädie

Die Seiten zu Stab und Runen werden umgeschrieben (Regel 12). Das Zauber-Menü bekommt einen `EncyclopediaButton` und eine eigene Akzentfarbe (Regel 14).

---

## 4. Zauberleiste und Zielen von Hand

- **Zielen:** Im Dungeon wirkt der Hauptzauber wie im Boss-Kampf zur Maus, gehalten als Dauerfeuer. Dungeon und Boss-Arena benutzen danach denselben Weg vom Tastendruck zum Wurf; die zwei getrennten Code-Wege werden zusammengeführt.
- **Tasten 1 bis 3:** wirken den Zauber ihres Platzes zur Maus, jeder mit eigener Abklingzeit. Die Werte kommen aus den Endwerten des Charakters (Regel 9).
- **Zauber, die heute von selbst laufen** (Glutgeister, Flammenmantel): Auf einer Taste werden sie für eine Dauer gezündet und haben danach eine Abklingzeit. Die genaue Regel steht im PRD der jeweiligen Etappe.
- **Simulation:** `DungeonRunSimulation` zielt weiter auf den nächsten Gegner, als Annahme über den Spieler. Der Auto-Takt zieht dafür aus dem Spiel in die Simulation um.
- **Fadenkreuz und Anzeige:** Das Fadenkreuz der Boss-Arena gilt auch im Dungeon. Die Leiste zeigt je Platz Symbol, Taste und Abklingzeit.

---

## 5. Charakter-Level und Level-up-Karten

- **Karten raus:** In Kampagne und Dungeons gibt es keine Level-up-Karten, keine EP-Kugeln und kein Level im Lauf mehr. Der Code bleibt hinter einem Schalter der Zone (`uses_run_upgrades`), damit zusätzlicher Inhalt ihn später nutzen kann.
- **Karten-Zauber werden Runen:** Feuerwelle, Flammenmantel und Meteorschauer bekommen Fertigkeits-Runen. Die Verschmelzungen (Feuersturm, Glutbeben, Weltenbrand) bleiben beim Karten-Modus (offene Frage F3).
- **EP nach Gegnerstufe:** Heute gibt jeder Kill 1 EP. Künftig hängen die EP von der Stufe der Zone ab, damit späte Zonen schneller leveln als frühe. Die Tabelle `xp_per_level` wird neu geschrieben, sodass die Kampagne bei einem geplanten Level endet (Vorschlag: Akt 1 Level 15, Akt 2 Level 28, Akt 3 Level 40; Endgame bis 100).
- **Passivpunkte:** bleiben bei einem Punkt je Level.

---

## 6. Neue Zauber

Eigenes PRD vor Etappe 4. Richtung:

| Art | Vorschläge |
|---|---|
| Defensiv | Barriere-Schild (nutzt den vorhandenen Wert Barriere), Aschegestalt (kurz unverwundbar), Frostnova (stößt weg und verlangsamt) |
| Verstärkung | Brandopfer (Leben gegen Schaden), Fluchmal (markierte Gegner nehmen mehr Schaden), Zeitriss (Abklingzeiten laufen schneller) |
| Schaden auf Taste | Feuerwelle, Flammenmantel, Meteorschauer als Runen (Abschnitt 5) |

Jeder neue Zauber braucht: Config mit Akzentfarbe, Fertigkeits-Rune, passende Unterstützungs-Runen, Talentbaum, Eintrag im Regeln-Fenster und in der Enzyklopädie.

---

## 7. Kampagne und Endgame

### 7.1 Kampagne

- **Umfang (Vorschlag):** 3 Akte mit je 5 Zonen. Gebaut wird zuerst nur Akt 1.
- **Zone:** eine `DungeonDef` mit fester Gegnerstufe, kurzem Lauf (3 bis 5 Minuten) und einem Ziel. Eine `CampaignDef` ordnet die Zonen zu Akten und nennt je Zone Voraussetzung und Belohnung des ersten Abschlusses (Rune, Zauberplatz, Unterstützungs-Platz, Station).
- **Abwechslung aus Bausteinen:** Biom (Tileset, Deko, Gegner-Pool) mal Ziel mal Ereignisse. Neue Ziele als Endbedingungen: Ausgang erreichen, Altäre zerstören, Elite jagen. Die Karte entsteht je Lauf aus einem Seed (`MapChunkPlanner`).
- **Akt-Bosse:** Warlock (Akt 1), Deathknight (Akt 2), Seelenhirte (Akt 3). Der Archivar ist der Endgegner des Endgames.
- **Oberfläche:** Eine Akt-Karte mit Knoten ersetzt die Dungeon-Auswahl. Erledigte Zonen bleiben zum Farmen wählbar.

### 7.2 Endgame

- Krypta und Friedhof (später weitere) sind die „Maps“. Es droppen **Dungeon-Karten** als Items mit Stufe und gewürfelten Modifikatoren; mehr Modifikatoren geben mehr Beute.
- Die heutigen Stufen der Dungeons werden die Stufen der Karten. Dafür braucht es deutlich mehr als die drei vorhandenen Modifikatoren.

---

## 8. Ausrüstung

Eigenes PRD vor Etappe 7. Richtung: Affixe wie „+1 Stufe für Feuer-Runen“, Boni auf Zauberarten und auf einzelne Zauberplätze, dazu eine Verteidigung der Figur (Rüstung, Widerstände), sobald es defensive Zauber gibt. Jeder neue Charakterwert muss von einer Fähigkeit benutzt werden (Regel 9).

---

## 9. Etappen

| Nr. | Inhalt | PRD |
|---|---|---|
| 1 | Zauber-Menü: Runen aus dem Stab lösen (Logik, Spielstand 39, Fenster) | dieses, Abschnitt 3 |
| 2 | Zauberleiste mit den Tasten 1 bis 3, Zielen von Hand im Dungeon | dieses, Abschnitt 4 |
| 3 | Karten aus dem Hauptspiel, Karten-Zauber als Runen, EP nach Gegnerstufe | dieses, Abschnitt 5 |
| 4 | Defensive und verstärkende Zauber | eigenes PRD |
| 5 | Kampagne: Gerüst, neue Ziele, Akt 1 | eigenes PRD |
| 6 | Endgame: Dungeon-Karten, neue Modifikatoren | eigenes PRD |
| 7 | Affixe, Verteidigung, weitere Waffenarten | eigenes PRD |
| 8 | Akt 2 und 3 | eigenes PRD |

Jede Etappe endet mit grünem `tools/check.ps1`, Bericht und Stopp. Logik und Szenen in getrennten Commits (Regel 7).

**Balancing (Regel 13):** Ohne Karten fehlt im Lauf ein großer Teil der Stärke, mit vier Zaubern kommt neue dazu. Nach Etappe 3 werden Gegnerwerte, empfohlene Stärke und die Referenzfiguren der Leiter neu gemessen. Die vier Budget-Grenzen in `balancing_ladder.tres` bleiben unverändert, bis Daniel etwas anderes entscheidet; bis dahin zählt Neues wie in den letzten PRDs nicht zur gemessenen Stärke (Faktor 1, Gewicht 0).

---

## 10. Offene Fragen

| Nr. | Frage | Vorschlag |
|---|---|---|
| F1 | Wie viele Unterstützungs-Plätze hat ein Zauberplatz, und wie schaltet man sie frei? | 2 zu Beginn, höchstens 4; je einer über Kampagnen-Belohnungen und über Schwarzglut. |
| F2 | Bleiben Auslöser und gebundener Zauber an den Boss-Stäben, oder ziehen sie auch ins Zauber-Menü? | Am Stab lassen, sie sind dessen Besonderheit. |
| F3 | Was wird aus den Verschmelzungen (Feuersturm, Glutbeben, Weltenbrand)? | Bleiben im Karten-Modus, später vielleicht als Runenwörter. |
| F4 | Umfang der Kampagne: 3 Akte mit je 5 Zonen? | Ja, zuerst nur Akt 1. |
| F5 | Ist die Kampagne einmalig, mit frei wiederholbaren Zonen? | Ja. |
| F6 | Ändern sich die Budget-Anteile, weil Karten wegfallen und der Passivbaum wichtiger wird? | Erst nach der Messung in Etappe 3 entscheiden. |
| F7 | Bestehende Spielstände: Das Level kommt heute aus den Gesamt-Kills. Bleibt es beim Umstieg erhalten? | Ja, die EP werden einmalig aus den Kills übernommen und danach als eigene Zahl gespeichert. |
