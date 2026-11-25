# Leitfaden: neuer Boss oder neuer Dungeon

Grundlage ist `docs/PRD_Balancing_Leiter.md`. Kurz gesagt: Jeder Inhalt hat eine Zielstärke, und neuer Inhalt liegt eine Sprosse über dem vorigen. Alter Inhalt wird mit der Zeit leicht, und das ist gewollt. Wer es schwer will, wählt eine höhere Stufe und bekommt mehr Beute.

**Werkzeug:** Im Debug-Build gibt es neben der Balancing-Vorschau den Knopf „Balancing-Leiter“. Er zeigt jede Referenzfigur (`src/config/balancing/balancing_ladder.tres`) gegen jede Dungeon- und Boss-Stufe, dazu die Budget-Prüfung. Zahlen änderst du nur in `.tres`, danach öffnest du das Fenster neu.

**Simulation:** Der Knopf „Balancing-Simulation“ rechnet dieselben Figuren gegen dieselben Stufen wirklich durch (`docs/PRD_Balancing_Simulation.md`): viele Kämpfe und Dungeon-Läufe mit der echten Logik der Bosse und Gegner, daraus die Erfolgsquote, die Kampfdauer und das Restleben. Die Annahmen (Ausweich-Chance je Mechanik, Läufe je Zelle, Zeitschritt) stehen in `src/config/balancing/simulation_assumptions.tres`.

## Die Leiter

| Sprosse | Inhalt | Zielstärke Stufe 1 (Stand 14.11.2026) |
|---|---|---|
| 1 | Krypta | 100 |
| 2 | Warlock | 150 |
| 3 | Dungeon 2 (Eisen) | noch offen |
| 4 | Deathknight | 335 (19.11.2026, = Mittleres Gear) |
| 5 | Dungeon 3 | noch offen |
| 6 | Seelenhirte | 420 (19.11.2026, = Endgear) |
| 7 | Archivar | keine (Mechanik-Boss ohne Stufen, Daniel 25.11.2026; Ausrüstung soll kaum helfen) |

Tore: Stufe 1 eines Dungeons schaltet den nächsten Dungeon frei (`DungeonDef.unlock_requirement`). Bosse sind immer spielbar.

## Checkliste: neuer Boss

1. **Stufen:** Lege eine `BossTierConfig` an (Vorlage `src/config/boss_tiers/warlock_tiers.tres`) und hänge sie an die `BossEncounterConfig` (`tiers`). Es gibt 4 Stufen: Stufe 1 ohne Affix, ab Stufe 2 je Stufe ein Affix mehr. Die Belohnung steht je Stufe (`extra_offered_items`, `loot_quality`).
2. **Zielstärke von Stufe 1** (`base_recommended_power`) liegt über der des Dungeons davor.
3. **Kampfdauer mit Zielstärke:** 60–120 s. Ausnahme Archivar: Phasen nach Zeit, Kampf bis 8 Minuten (PRD Boss4, C1).
4. **Treffer bis Tod mit Zielstärke:** 4–8 Treffer durch normale Angriffe.
5. **Mindestens eine Mechanik, gegen die Werte wenig helfen:** Schaden in Prozent des maximalen Lebens, eine Heilbremse oder eine Fläche, die man verlassen muss.
6. **Ein Schadens-Check:** Wut-Timer oder Ziele, die rechtzeitig fallen müssen.
7. **Affixe:** Welche allgemeinen Affixe (`src/config/boss_tiers/boss_affixes.tres`) passen nicht zum Boss? Ein Affix, das der Boss schon eingebaut hat (z. B. Seelenkälte beim Seelenhirten), kommt nicht auf seine Stufen.
8. **Beute:** Die Beutetabelle (`BossLootTable`) ist für alle 4 Stufen sinnvoll. In der Leiter-Tabelle soll eine Figur mit dieser Beute ungefähr die Zielstärke des nächsten Inhalts erreichen. Dafür eine Referenzfigur „mit Beute bis hier“ anlegen.
9. **Regeln-Fenster:** Mechaniken und Zahlen erklärt (Regel 12). Stufen und Affixe erscheinen von selbst auf der Seite „Stärke und Stufen“.
10. **Simulierbar (Pflicht):** Jede Mechanik des Bosses ist eine reine `domain/`-Klasse ohne Node (Regel 5), sonst kann die Simulation sie nicht laufen lassen. Der Zustand des Bosses meldet jeden Treffer an die Figur mit seiner Mechanik an den `PlayerHitFilter` (neue Mechanik: Eintrag in `CombatMechanic.Kind` und eine Ausweich-Chance in `SimulationAssumptionsConfig`). Der Boss bekommt eine Hülle `Simulated<Boss>` (Vorlage `src/domain/balancing/simulated_warlock.gd`) und einen Eintrag in `BossSimulationRunner.create_boss`; seine Configs kommen in die Annahmen, ein Test vergleicht sie mit seiner Szene. Der Test `test_every_boss_and_dungeon_can_be_simulated` wird sonst rot.
11. **Simulation laufen lassen (Pflicht, nicht nur zur Kontrolle):** Nach jedem neuen Boss, Affix, Passivknoten, Talent oder Kunstwerk die Simulation im Debug-Build neu rechnen und die Erfolgsquoten der Referenzfiguren mit der Leiter vergleichen. Stufe 1 soll mit der passenden Figur gut zu schaffen sein, die höchste Stufe nur mit der stärkeren.

Punkt 3 und 4 rechnet die Leiter-Tabelle noch nicht aus, weil Leben und Angriffe der Bosse in ihren Szenen-Configs stehen. Bis dahin von Hand prüfen: Leben des Bosses ÷ Schaden pro Sekunde der Referenzfigur (Tooltip der Stärke) und effektives Leben ÷ Schaden des stärksten Angriffs.

## Checkliste: neuer Dungeon

1. **4 Stufen** (`max_tier = 4`). Das Tor zum Dungeon davor ist eingetragen.
2. **Zielstärke von Stufe 1** liegt über der des Bosses davor (`RecommendedPowerConfig`, über eine Überschreibung je Dungeon).
3. **Drops** passen zur Leiter (Dungeon 2: Eisen). Der Zuschlag je Stufe steht in `drop_chance_bonus_points_per_tier`, Start 10 Prozentpunkte.
4. **Simulierbar (Pflicht):** Neue Gegner, Affixe und Fähigkeiten sind reine `domain/`-Klassen ohne Node (Regel 5); ein Angriff auf die Figur nennt seine Mechanik (`EnemyAttackResult.mechanic`, neue Mechanik wie beim Boss). Dann läuft der Dungeon ohne weiteres Zutun in der Simulation (`DungeonRunSimulation`). Danach die Simulation neu rechnen.

## Budget

`BalancingLadderConfig` legt fest, wie viel Anteil an der Stärke jede Quelle bei der Figur „Endgear“ höchstens haben darf (Ausrüstung 60 %, Talente 20 %, Passivbaum 15 %; nur Daniel ändert diese Grenzen, CLAUDE.md Punkt 13). Der Test `test_power_budget.gd` und die Zeile unter der Leiter-Tabelle melden jede Quelle über ihrem Budget. Neue Talente bekommen ihre geschätzte Wirkung über `power_dps_factor` und `power_ehp_factor` am Knoten.
