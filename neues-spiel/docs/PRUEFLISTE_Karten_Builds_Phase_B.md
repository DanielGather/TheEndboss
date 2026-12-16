# Prüfliste Karten, Builds und Entwicklungen – Phase B (11.12.2026)

Branch `claude/karten-builds-phase-a` (gepusht, nicht in `main` gemergt). Etappen B2 bis B6 aus
`docs/PRD_Karten_Builds_Entwicklungen.md` sind umgesetzt, ohne Stopp dazwischen. Jede Entscheidung,
die ich selbst getroffen habe, steht mit Grund in `docs/BERICHT_Karten_Builds_Phase_B.md`. B1 ist
leer (deine Änderungen nach dem Test von Phase A), B7 (EXP-Karten) wartet auf deine Entscheidung.
Danach ist Stopp.

**Tests:** `tools/check.ps1` nach B6: Ergebnis am Ende dieser Liste. Rot dürfen nur die 7
bekannten Budget-Tests aus der Schadensrechnung PoE sein; die Grenzen sind unverändert (Regel 13).

**Godot-Editor:** Falls er offen war, bei der Frage „neu laden“ zustimmen.

**Abkürzung:** F7 (nur Debug-Build): „Alle Wegmarken freischalten“, „Level setzen“, „Zauberrang +1“.

## 1. Zauberkarten und Entwicklungen der fünf Zauber (B2)

1. Pulsschlag, Frostlanze, Glutstrahl, Glutgeister und Runenmine haben je vier Zauberkarten
   (höchstens 3-mal, jede hebt den Zauberrang).
2. Rang 5 bietet die drei Entwicklungen des Zaubers an, Rang 10 die Vollendung. Je Zauber einmal
   ansehen:
   - Frostlanze: Eisspiegel, Kältestau, Eisregen.
   - Pulsschlag: Pulsstein, Schrittpuls, Fernpuls.
   - Runenmine: Runenträger, Minenteppich, Leichenrune.
   - Glutstrahl: Glutturm, Hitzestöße, Glutsäule.
   - Glutgeister: Geisterhort, Ansturm, Seelenbindung.
3. Die Träger (Spiegel, Steine, Golems, Türme, Säulen, Horte) sind zu sehen und werfen mit der
   Gestalt deiner Talente.
4. Mechanik-Karten für Strahl (Hitzeschub, Breiter Strahl, Strahlteilung), Begleiter (Verstärkung,
   Elementerbe, Glutzerfall) und Falle (Fallenvorrat, Funkenstrecke, Minenleger) kommen nur mit
   ihrer Art.
5. Werte-Karten: Aurenglut, Geisterkraft, Fallenkunde, Strahlkraft, Präzise Fallen, Glutfokus,
   Taktwerk, Ausdauer.
6. Engführung kostet jetzt auch einen Begleiter und eine Falle.
7. Die Karte „Hitzestau“ heißt jetzt Hitzeschub (der Name war schon vergeben).

## 2. Frost (B3)

8. Frostlanzen-Lauf: Klirrende Kälte, Tiefschlaf, Splittertod, Frostbiss, Sprödbruch und Frostkraft
   kommen ins Angebot, Feuer- und Blitz-Karten nicht.
9. Splittertod: Stirbt ein Eingefrorener, fliegen Scherben auf 3 Gegner in der Nähe. **Das hat jetzt
   ein eigenes Bild** (nachgereicht 16.12.): Der Eisblock birst mit einem kalten Blitz und losen
   Eiszacken, und je Ziel fliegt eine Eisscherbe mit Reifspur zum Getroffenen und zerstiebt dort.
   Bitte im Spiel ansehen; die Werte stehen in `L_card_reactions` in `dungeon_abilities.tres`.
10. Frost-Formen: Welle, Mantel und Schauer werden zu Eiswelle, Eismantel und Hagelsturm. **Bitte
    die Optik ansehen** (Eiszacken am Rand, Reif-Glitzern, Ring aus Eiszacken, Hagel mit Spur und
    Scherben, Kristalle im Frostkrater). Ich habe sie nur in Tests gesehen, nicht im Spiel.
11. Mit „Blitzen verringern“ glitzert der Reif seltener und blasser.
12. Relikt „Vorbestimmung: Feuermantel“ gibt im Frost-Lauf den Eismantel.

## 3. Reaktionen, Wandelkarten, Verschmelzungen (B4)

13. Wandelkarten: Kalte Glut (Feuer-Start), Tauwetter und Frostfunke (Frost-Start), Eisiges Feuer
    (Blitz-Start). Höchstens eine je Lauf.
14. Thermoschock (Feuer und Frost): Ein Feuertreffer auf einen Eingefrorenen zerschmettert ihn, die
    Fläche (Umkreis 90) nimmt 200 %. Am leichtesten mit Frostlanze und Tauwetter: Dann zählen die
    Lanzen als Feuertreffer. **Auch das hat jetzt ein eigenes Bild** (nachgereicht 16.12.):
    weißglühender Blitz, Feuerwalze bis an den Rand der Fläche, glühende Eisbrocken, Dampf und
    Glutfunken. Dazu kommt wie bisher das blaue Zersplittern der Frostlanze mit seinem Ton. Bitte im
    Spiel ansehen, ob beides zusammen gefällt; die Werte stehen ebenfalls in `L_card_reactions`.
15. Supraleiter (Frost und Blitz, nur mit Kette): Kettenblitz mit Eisigem Feuer; eingefrorene Gegner
    sind über jede Entfernung verbunden, ohne Abzug.
16. Verschmelzungen ab Rang 10 mit der Zusatz-Fähigkeit auf Stufe 5:
    - Schockfront (Pulsschlag und Welle): ein Puls 150 px in Laufrichtung.
    - Dornenmantel (Frostlanze und Mantel): eine Lanze je Mantel-Takt auf den kältesten Gegner.
    - Sonnenkorona (Glutstrahl und Mantel): jeder Takt trifft jeden im Mantel mit einem
      Strahlentakt.
    - Feuerdrachen (Glutgeister und Schauer): jeder Einschlag ein Geisterstoß im Umkreis.
    - Minenwelle (Runenmine und Welle): Minen alle 120 px in 4 Richtungen.
17. **Sonnenkorona und Feuerdrachen haben jetzt ein eigenes Bild** (nachgereicht 11.12.): Bei der
    Korona glüht die Figur bei jedem Takt auf, und kurze Glutstrahlen schießen zu jedem
    Getroffenen (höchstens 12). Bei den Feuerdrachen läuft je Einschlag ein Glutring bis an den Rand
    der Fläche, und ein Feuergeist bricht aus dem Krater, steigt im Bogen auf und zerstiebt. Bitte im
    Spiel ansehen; die Werte stehen im Look der beiden Verschmelzungen in `dungeon_abilities.tres`.
18. Die Werte (60 %, 100 %, 150 %, 150 px, 120 px) sind Startwerte von mir. Bitte nach Gefühl
    einstellen; sie stehen in `dungeon_abilities.tres`.

## 4. Wegmarken (B5)

19. Beschwörer (Pfad, Begleiter und Fallen): zwei Begleiter und zwei Fallen mehr. Frei nach 500
    Kills mit Glutgeistern und Runenmine zusammen.
20. Winterherz (Pfad Frost): Kälte doppelt, Eingefrorene explodieren beim Tod in Kälte. Frei nach
    500 Kills an Eingefrorenen.
21. Permafrost (Schlüsselstein, frei nach einmal Winterherz): Wer einfriert, bleibt bis zum Tod
    eingefroren. **Meine Lesart von „Elite halb so lang“:** Elite frieren so lange ein wie ohne
    Permafrost (das ist schon die halbe Dauer). Stimmt das so?
22. „Dungeon-Bosse nie“ greift noch nicht: Im Dungeon gibt es noch keine Bosse als Gegner. Kommen
    sie, muss Permafrost sie ausnehmen.

## 5. Regeln-Fenster und Enzyklopädie (B6)

23. Seite „Zauber und Karten“: Entwicklungen, Vollendungen und Verschmelzungen aller sieben
    Start-Zauber, die Formen im Element Blitz und Frost, und die Regeln der Auswahl nennen jetzt die
    drei Reaktionen.
24. Seite „Wegmarken“: Beschwörer, Winterherz und Permafrost mit ihrer Freischaltung; gesperrt in
    der Enzyklopädie als „???“.
25. Alle neuen Karten stehen auf der Seite der Upgrades unter ihrer Seltenheit.

## Ergebnis der Gesamtprüfung

`tools/check.ps1` nach B6: 12 695 Tests, 12 684 grün, rot nur die 7 bekannten Budget-Tests (`test_the_real_content_keeps_its_budget`, „fifteen percent“, „strongest build“, „strongest staff“, „no three runes“, „between twelve and fifteen“, „budget line“). gdformat und gdlint ohne Befund.
