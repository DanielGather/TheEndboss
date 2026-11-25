# PRD: Essenzen

Stand: 22.11.2026. Status: Entwurf, wartet auf Daniels Freigabe. Folgt auf `PRD_Einschmelzen.md`.

## 1. Ziel

Einschmelzen gibt Essenzen. Zwei gleiche Essenzen werden zu einer größeren. In der Schmiede verbessert eine
Essenz das nächste Stück: bessere Qualität, verstärkte Werte und bei den großen Essenzen Extra-Sockel. So
bringt jedes überflüssige Stück einen dem nächsten guten Stück näher.

## 2. Die sechs Essenzen

| Stufe | Name | Qualität (zusätzlich zu „kein Zusatz“) | Werte verstärken | Extra-Sockel |
|---|---|---|---|---|
| 1 | Kleine Essenz | +5 % Erlesen | – | – |
| 2 | Mittlere Essenz | +10 % Erlesen | 25 % Chance: 1 Wert +10 % | – |
| 3 | Große Essenz | +5 % Meisterwerk | 50 % Chance: 1 Wert +10 % | – |
| 4 | Prächtige Essenz | +8 % Meisterwerk | 2 Werte +5 % | 15 % Chance auf +1 |
| 5 | Überragende Essenz | +12 % Meisterwerk | 2 Werte +10 % | 30 % Chance auf +1 |
| 6 | Glorreiche Essenz | +15 % Meisterwerk, +1 % Kunstwerk | 3 Werte +20 % | 25 % Chance auf +2, sonst +1 |

Daniel: „Die Leiter gefällt mir, Feinschliff kommt später.“ Alle Zahlen stehen in der Config
(`EssenceDef`, eine je Stufe), nichts im Code.

- **Werte verstärken** heißt: zufällige, verschiedene Werte des Stücks (z. B. Leben, Angriff) bekommen
  den Bonus. Er wirkt zusätzlich zu Qualität und Upgrade (Meisterwerk +20 % auf alles, dazu +10 % auf
  einen Wert). Der Tooltip zeigt ihn („Veredelt: Leben +10 %“).
- **Extra-Sockel** kommen zu den Sockeln aus Item-Art und Qualität dazu. **Höchstens 4 Sockel** je Item
  (`SocketConfig.max_sockets`). Ein Meisterwerk kann also mehr als 2 haben.
- **Welche Items Sockel tragen dürfen**, wird begrenzt (offene Frage 1). Ein Item ohne Sockel bekommt auch
  keine Extra-Sockel.

## 3. Essenz-Tasche und Zusammenführen

- Neue Tasche **„Essenz-Tasche“**, nimmt nur Essenzen an. Zum Testen liegt sie **von Anfang an** im Lager
  (wie die anderen Taschen). Wann sie im Spiel freigeschaltet wird, legen wir später fest.
- **Zusammenführen von Hand:** Zieht man in der Essenz-Tasche eine Essenz auf eine gleiche, werden je zwei
  zu einer der nächsten Größe. Bei Stapeln: Aus allen Stück beider Stapel werden so viele Paare wie
  möglich; ein ungerader Rest bleibt liegen (3 + 2 kleine → 2 mittlere + 1 kleine).
- Eine glorreiche Essenz lässt sich nicht weiter zusammenführen; zwei glorreiche stapeln sich normal.
- Passt das Ergebnis nicht in die Tasche, kommt es ins Lager; passt es nirgends hin, passiert nichts
  (`ESSENCE_MERGE_NO_SPACE`).
- Eine glorreiche entspricht 32 kleinen.

## 4. Essenz in der Schmiede

- Das Zusatzfach der Schmiede zeigt ein **„+“**. Ein Klick öffnet ein kleines Pop-up mit allen Zusätzen,
  die man besitzt (Essenzen, Knochen, Geisteressenz): Bild, Name, Menge und **was er bringt**
  (Qualitätschancen, Werte, Sockel, aus der Config). Ein Klick wählt den Zusatz, „Keiner“ nimmt ihn heraus.
- **Eine Essenz je Schmieden**, nicht gestapelt. Sie wird beim Schmieden verbraucht, aus Taschen und Lager.
- Der Wurf: Qualität nach den Chancen des Zusatzes, danach (unabhängig) Werte verstärken und Extra-Sockel
  mit dem übergebenen RNG (Regel 5).
- Der Juwelier bleibt ohne Zusatz (Daniel: Essenz nur in der Schmiede).

## 5. Technik

- `EssenceDef` (`src/config/crafting/essence_def.gd`): Item-ID, nächste Stufe, Qualitäts-Boni,
  Veredelung (Chance, Anzahl Werte, Prozent), Extra-Sockel (Chancen für +1 und +2), Beschreibungstexte.
  `EssenceConfig` mit den sechs Stufen, `validate()` und Test.
- Die Schmiede liest Essenzen als Zusatz: `ForgeConfig` bekommt die Essenzen dazu, die Chancen sind
  „kein Zusatz“ plus Bonus.
- Spielstand (neues Schema): je Instanz `item_refinements` (Wert → Bonus) und `item_extra_sockets`.
  Werte: `StatCalculator` rechnet die Veredelung ein. Sockel: `SocketRules.count_for` + Extra,
  höchstens `max_sockets`. Einschmelzen und Zerstören vergessen beides.
- `EssenceMerge` in der Domain (`plan_merge`/`apply_merge`), Ziehen in der Tasche ruft es über
  `GameState` auf.
- Regeln-Fenster (Regel 12): neue Seite „Essenzen“ mit allen Stufen und ihrer Wirkung, Begriffe
  „Veredelt“ und „Extra-Sockel“.
- Power-Budget (Regel 13): Die Balancing-Leiter bekommt keine neue Grenze; schlägt der Budget-Test fehl,
  werden die Werte der Essenzen gesenkt, nicht die Grenze.

## 6. Etappen

1. **Config**: `EssenceDef`/`EssenceConfig`, sechs Items, Essenz-Tasche, Tests. Nichts sichtbar außer den
   Items im Debug-Item-Geber.
2. **Zusammenführen (Domain)**: `EssenceMerge` mit Tests.
3. **Zusammenführen (UI)**: Ziehen in der Essenz-Tasche, Ton und kurzes Aufleuchten.
4. **Spielstand**: Veredelung und Extra-Sockel je Instanz, Schema mit Migration, Werte und Sockel
   rechnen sie ein, Tooltip zeigt sie.
5. **Schmiede-Wurf (Domain)**: Essenz als Zusatz, Qualität, Veredelung, Extra-Sockel; Tests mit festem RNG.
6. **Schmiede-UI**: „+“ im Zusatzfach, Pop-up mit Wirkung, Auswahl.
7. **Abschluss**: Regeln-Fenster, Budget-Test, Changelog, Bericht.

Je Etappe: Tests zuerst, `tools/check.ps1` grün, Commit (Logik und Szenen getrennt), Bericht, Stopp.

## 7. Offene Fragen an Daniel

1. ~~Welche Items dürfen Sockel haben?~~ Daniel, 22.11.: „Ringe, Amulette, Schultern, Kopf erstmal“
   (`RING`, `NECK`, `SHOULDERS`, `HEAD`), als Liste in der Config. Daniel, 22.11.: Das gilt für **alle**
   Sockel (Variante A): Hände, Brust, Beine, Füße (und Rahmen) haben keinen Sockel mehr. Relikte, die
   dort schon geprägt sind, kommen beim Laden als wartende Funde zurück (ins Lager, sonst „wartet auf
   Platz“).
2. **Freischalten**: In welcher Reihenfolge kommen Einschmelzen, Essenz-Tasche, die einzelnen Essenzen
   in der Schmiede? Bis dahin ist alles von Anfang an da.
3. **Das alte Zusatzfach (2 × 1)**: Fällt es weg, weil das „+“ direkt aus Taschen und Lager nimmt? Vorschlag:
   ja; was beim Laden noch darin liegt, kommt ins Lager.
4. ~~„Alles zusammenführen“~~: Daniel, 22.11.: ja, zusätzlich zum Ziehen (Etappe 3). Er führt in der
   Tasche von klein nach groß alle Paare zusammen.
5. ~~Ein Feld oder mehrere?~~ Daniel, 22.11.: **ein Feld** mit „+“ für alle Zusätze (Knochen,
   Geisteressenz, Essenzen), einer je Schmieden. Das alte 2 × 1-Fach entfällt (Frage 3 damit erledigt);
   der Zusatz kommt aus Taschen und Lager, was beim Laden noch im alten Fach liegt, kommt ins Lager.
