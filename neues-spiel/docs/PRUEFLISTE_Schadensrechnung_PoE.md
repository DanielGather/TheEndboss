# Prüfliste: Schadensrechnung wie PoE

Stand 07.12.2026 nachts. Alle 5 Etappen aus `docs/PRD_Schadensrechnung_PoE.md` sind fertig und lokal
in `main` committet. **Nichts gepusht.**

## Was jetzt gilt

```
Treffer = (Grundschaden des Zaubers × Stab + flacher Grundschaden)
          × (1 + Summe aller Prozente)
          × Preise und andere „mehr“-Faktoren
```

- Der **Stab** ist der Grundwert (Stab × Qualität), z. B. 1 oder 1,5.
- **Ein Topf**: Angriffsschaden der Ausrüstung und der flachen Passivbaum-Knoten, Runen, Talente,
  Karten, Relikte und Stabeigenschaft werden zusammengezählt und einmal malgenommen.
- Woher die 0,57 im Beispiel kommt: +12 % (Ausrüstung) + 45 % (Schwere Glut) = 57 % = 0,57.
  Stab 1,5 × (1 + 0,57) = 2,36.
- Weiter als eigene Faktoren: Preise der Runen (× 0,7), Schlüsselknoten auf den Endwert
  („−15 % Angriffsschaden“), Tausch-Runen, Krit.
- **Keine Werte geändert** (Ausrüstung, Stäbe, Runen, Karten, Grenzen der Balancing-Leiter).

## Im Spiel prüfen

1. **Charakter-Fenster**, Zeile Angriffsschaden: Gesamtwert in Prozent wie bisher. Im Infokasten
   steht z. B. „Stab 1,02 · Ausrüstung +9,2 % · Gesamt 111,2 %“.
2. **Schaden pro Treffer** (Fähigkeit anklicken):
   - erste Zeile „Stab: <Name>: 1,5“ als Zahl;
   - dann „Ausrüstung und Passivbaum: +12 %“;
   - die Summe der Zuschläge enthält diese Prozente.
   - Unten im Hinweis steht die Rechnung mit Beispiel.
3. **Lauf-Werte im Dungeon** (Esc): Angriffsschaden in Prozent, Ausrüstung schon eingerechnet.
4. **Treffer im Dungeon und Boss-Kampf** passen zu den Zahlen in „Schaden pro Treffer“. Die Tests
   sichern das ab, aber bitte einmal mit einem Stab 1,5 und vielen Prozenten schauen.
5. **Regeln-Fenster / Enzyklopädie**, Begriff „Schaden pro Treffer“: erklärt den einen Topf.
6. **Gefühl**: Mit Stab 1 und wenig Prozenten bist du etwas schwächer als vorher (1,57 statt 1,62
   im Beispiel), mit hohem Stab oder viel flachem Grundschaden stärker. Das ist die PoE-Logik.

## Rote Tests (alle Budget, bewusst nicht angefasst, Regel 13)

| Prüfung | Vorher | Jetzt | Grenze |
|---|---|---|---|
| Anteil Stab + Runen an der Stärke | (grün) | 16,4 % | 12–15 % |
| Drei Runen in irgendeinem Stab | 18,4 % (schon rot) | 24,3 % | ≤ 15 % |
| Kennzahl stärkster Stab | 1466 statt 1609 (schon rot) | 1430 statt 1820 | Gleichheit |
| Suche nach dem stärksten Build | grün | 130,9 < 142,3 | ≥ |

Dazu rot, weil sie dieselbe Budget-Meldung sehen:
- echtes Inhalts-Budget;
- `power_budget` Stab und Runen;
- Debug-Leiter: „Budget überschritten: Stab und Runen geben 16 % der Stärke, Budget 15 %“;
- `test_within_the_budget_there_is_no_problem`;
- `test_without_balancing_data_there_is_nothing_to_check`.

**Warum:** Runen-Prozente wirken jetzt auf den ganzen Stab-Grundwert und liegen im selben Topf wie
die Ausrüstung. Dadurch hebt ein starker Stab alle Runen mit, und der Anteil von Stab und Runen
steigt.

**Deine Entscheidung:** Entweder Runen oder Stäbe drosseln, oder die Grenze bewusst neu festlegen.
Das darfst nur du (Regel 13).

## Offene Punkte

- **Flacher Grundschaden wird auch vom Stab malgenommen**, weil er laut Rechnung nach dem Stab dazu
  kommt: (Zauber × Stab + flach). Gewollt laut PRD, aber bitte bestätigen.
- **Blutmagie und Lebensquell** zählen weiter zum Grundwert. Sie wurden nicht umgebaut.
- **Nicht umgebaut**: Qualitäts-Optik, Phönixfeder und andere Schmiede-Effekte. Sie lesen den
  Angriffsschaden wie bisher. Bitte im Spiel schauen, ob sie sich richtig anfühlen.
- Die Simulation der Balancing-Leiter rechnet mit derselben Formel. Die Zielstärken der Bosse wurden
  nicht neu eingestellt.
