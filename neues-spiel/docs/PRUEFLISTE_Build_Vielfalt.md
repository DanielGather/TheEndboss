# Prüfliste Build-Vielfalt (sechs PRDs, Nacht 03. bis 05.12.2026)

Stand: 05.12.2026, Branch `feat/elemente-zustaende` (262 Commits vor `main`, kein Upstream, **nichts gepusht**).
Quelle: `docs/migration/NOTES.md` (Abschnitte ab „Elemente und Zustände“) und `docs/migration/PLAN.md`.
Die Angaben in Klammern nennen die Etappe, z. B. (E7) oder (N2) für „Nachbesserung 2“. Dort steht das Genaue in NOTES.

---

## 1. Kurzüberblick

**PRD 1 – Elemente und Zustände** (`PRD_Elemente_Zustaende.md`)
Es gibt jetzt Feuer, Frost und Blitz. Gegner haben Schwächen und Resistenzen, an den Schadenszahlen als ▲/▼ zu sehen. Ab Stufe 5 und bei Elites werden sie stärker. Jeder Feuertreffer setzt in Brand. Die Wechsel-Runen „Frostwechsel“ und „Blitzwechsel“ machen den Feuerball zu Frost (Unterkühlung, Einfrieren) oder Blitz (Schock: Krits +25 %). Am Boss gibt es Brand, Schock und eine Frostleiste („spröde“). Neu sind außerdem die Werte Wirkungsbereich und Zustandsstärke mit den Rahmen-Typen „Weite“ und „Nachwirkung“ und die Einstellung „Blitzen verringern“.

**PRD 2 – Kettenblitz und Pulsschlag** (`PRD_Zauber_Kettenblitz_Pulsschlag.md`)
Zwei neue Start-Zauber ersetzen im Stab den Feuerball. Den Kettenblitz gibt es beim ersten Warlock-Sieg, den Pulsschlag beim ersten Deathknight-Sieg, danach beide beim Händler. Dazu kommen 15 Unterstützungs-Runen (Ketten-, Geschoss-, Flächen- und Tausch-Runen). Hinweise „Wirkt nicht mit …“ stehen überall dort, wo etwas nur mit einem bestimmten Zauber wirkt.

**PRD 3 – Barriere, Schwarzglut, Verderben** (`PRD_Barriere_Schwarzglut_Verderben.md`)
Der neue Wert Barriere fängt Schaden vor dem Leben ab und lädt sich nach 4 s ohne Treffer wieder auf. Er kommt vom Rahmen-Typ „Schutz“. Das neue Material Schwarzglut gibt es aus Boss-Siegen ab Stufe 3, von Elites, vom Goblin und aus dem Zerlegen von Runen. Beim Juwelier verdirbt es eine Rune mit fünf möglichen Ausgängen und 15 Zusatzboni. Runen gehen jetzt bis Stufe 6, die Grenze für die Zahl der Geschosse ist weg.

**PRD 4 – Berufungen, Schlüsselknoten, Meisterschaften** (`PRD_Berufungen_Passivbaum.md`)
Nach dem ersten Deathknight-Sieg wählt man eine Berufung: Pyromant, Sturmrufer oder Blutmagier. Jede hat 8 Knoten und zwei Kernregeln, von denen man eine nimmt. Punkte gibt es je Boss-Stufe, höchstens 6. Ein Wechsel kostet 3 Schwarzglut. Der Passivbaum bekommt dazu:
- 7 neue Cluster
- 7 Schlüsselknoten (Kaltes Blut, Zauberecho, Gleichklang, Ruhepol, Reine Lehre, Am Abgrund, Geisterhaut)
- eine Große Fassung
- Sektor-Schwellen
- 24 Meisterschaften

**PRD 5 – Zauber, Auslöser, Runenwörter** (`PRD_Zauber2_Ausloeser_Runenwoerter.md`)
Vier neue Start-Zauber: Frostlanze, Glutstrahl, Glutgeister und Runenmine. Dazu drei neue Berufungen (Frostweber, Runenmeister, Seelenrufer), das Cluster „Gefolge“ mit dem Schlüsselknoten Herdenführer und für Boss-Stäbe einen Zweitzauber. Der Zweitzauber hat einen Bindungsplatz und einen Auslöser-Platz und wird über 5 Auslöser-Runen gewirkt. Neu sind außerdem 10 Runenwörter, die man durch Bilden oder mit der Runentafel entdeckt.

**PRD 6 – Talentbäume der neuen Zauber** (`PRD_Talentbaeume_Zauber.md`)
Alle sieben Zauber haben jetzt einen eigenen Baum mit 8 Rängen (200 bis 15.000 Kills). In Rang 4 wählt man eine von drei Formen, dazu gibt es Vertiefungen und eine Meisterkarte. Kills zählen für den Zauber, der getroffen hat. Der Talente-Screen hat links eine Leiste je Zauber und eine stumme Vorschau der Formen. Im Boss-Kampf wirken die neuen Bäume nicht.

**Spielstand: Schema 27 → 34** (laut NOTES; der Auftrag nannte 26 → 34)
Schritt 26 → 27 gehört noch zum Stäbe-PRD vom 29.11. Vor PRD 1 stand der Spielstand schon auf 27 (NOTES, PRD 3, E0).

| Schritt | PRD / Etappe | Inhalt |
|---|---|---|
| 27 → 28 | PRD 3, E5 | verderbte Runen als Einzelstücke, `instance_id` je Runenplatz |
| 28 → 29 | PRD 4, E2 | Berufung |
| 29 → 30 | PRD 4, E5 | **Passivbaum geleert** (alle Punkte frei; Relikte, Berufung, Level, Kills bleiben) |
| 30 → 31 | PRD 4, E7 | Meisterschaften |
| 31 → 32 | PRD 5, E7 | **Passivbaum erneut geleert** (Cluster Gefolge) |
| 32 → 33 | PRD 5, E9 | Bindungs- und Auslöser-Platz im Stab |
| 33 → 34 | PRD 5, E14 | bekannte Runenwörter |

PRD 1, 2 und 6 haben kein neues Spielstand-Feld.

---

## 2. Zuerst prüfen (die wichtigsten Punkte)

1. **Spielstand lädt.** Den alten Spielstand vorher kopieren, dann starten. Prüfen:
   - Er lädt (27 → 34).
   - Die Patchnotes nennen das Zurücksetzen.
   - Alle Passivpunkte sind frei.
   - Relikte stehen beim Juwelier als „nicht vergeben, wirkt nicht“.
   - Stäbe tragen ihre Runen.
   - Fertigkeits-Runen für frühere Boss-Siege liegen ohne eigene Meldung in Tasche oder Lager.
   - Neu laden gibt sie nicht doppelt.
2. **Budget-Tests: 2 rot, wie vor der Nacht.** Beide liegen in `test_reference_builds.gd` und sind seit dem Hirtenstab (30.11.) rot. Sie warten auf deine Stab-Werte. Die Grenzen 55/18/12/15 % sind nicht angefasst (Regel 13).
3. **Nichts Neues zählt zur gemessenen Stärke.** Simulation und `PlayerPower` sehen die neuen Quellen nicht, der Budget-Test also auch nicht. Das sind:
   - Zustände, Wirkungsbereich, Zustandsstärke, Barriere
   - Runenstufen 4–6, Boni verderbter Runen
   - Berufungen, Schlüsselknoten, Meisterschaften, Sektor-Schwellen
   - alle sechs neuen Zauber und ihre Talente, Zweitzauber, Runenwörter

   Die echte Stärke liegt also über dem Messwert. Bitte entscheiden, ob und wann gemessen wird.
4. **PRD 6 Block B ist nur von Claude freigegeben.** Die Bäume von Frostlanze, Glutstrahl, Glutgeistern und Runenmine (je 20 Talente) stehen als „vorläufig freigegeben durch Claude Code im Auftrag, Daniels Prüfung steht aus“ in `docs/PRD_Talentbaeume_Zauber.md` Version 2. Zu lesen sind Abschnitt 7, die Dopplungs-Prüfung 7.5 und die Prüfliste 13. Umgesetzt ist das schon (E9–E13b).
5. **Scheiterhaufen (Pyromant) hat keine Obergrenze.** Neuer Brand addiert seinen Schaden je Takt auf den laufenden. Mit schnellen Feuer-Fähigkeiten stapelt das sehr hoch (PRD 4, E3). Obergrenze ja oder nein?
6. **Gabelblitz und Überspannung in Horden.** Überspannung bringt 4,0–4,7 statt 2,7 Anteile je Wurf. Mit Schnellfeuer und viel Abklingzeit-Verringerung entstehen rund 90 Glieder/s, fast das Doppelte der gemessenen Last (PRD 2, E7). Stärke und Bildrate im Friedhof prüfen.
7. **Leuchtfeuer (Glutstrahl-Form) macht Talente wirkungslos.** Kühler Kopf, Funkenhitze und Funkenschritt wirken damit nicht. In Rang 6 wirkt nur Hitzeschild, in Rang 8 nur Wärmequelle. Der Talente-Screen sagt das nicht (PRD 6, E10; Nachbesserung 10 in E11). Leuchtfeuer-Fassungen bauen oder so lassen?
8. **Geisterhaut** (Schlüsselknoten): Leben 1, große Barriere, die sich mit 25 %/s wieder auflädt. Heilkarten und Lebensraub sind wertlos (bewusst). Mit Aderlass zahlt die Barriere, ist sie leer, verpufft der Wurf (PRD 4, E6). Zu stark? Auch gegen die Prozent-Treffer des Archivars prüfen.
9. **Zauberecho** (Schlüsselknoten): jeder Wurf kommt ein zweites Mal, dafür ×1,8 Abklingzeit, netto rund +11 % Würfe. Mit Zwillingspuls gibt es 4 Pulse je Wurf (PRD 4, E6; PRD 6, E6).
10. **Am Abgrund und die „unter 35 %“-Talente.** Mit Am Abgrund steht das Leben dauerhaft bei 35 %. Dann gelten Letzter Schlag, Notfrost, Letztes Geleit und Letzte Reserve immer. Mit Schmerzrausch zählen 65 % fehlendes Leben sofort voll (PRD 4, E6; PRD 6, E8).
11. **Pulsschlag im Boss-Kampf:** Ist Radius 150 gegen Nahkampf-Angriffe spielbar? Lebensraub (Koeffizient 1) heilt je getroffenem Ziel, ohne Heil-Deckel im Boss-Kampf (PRD 2, E4).
12. **Keine Geschoss-Grenze mehr, Mehrfachprojektile 4–6 fächern bis ±100°.** Daneben gehende Geschosse heilen Warlock und Deathknight. 60 Geschosse in der größten Horde kosten etwa 17,5 ms je Bild (PRD 3, E4).
13. **Feuer gegen Kultisten:** Feuer-Resistenz bis 75 % in hohen Krypta-Stufen, bei Elites schon ab Stufe 7. Reine Feuer-Builds könnten an eine Wand laufen (PRD 1, E2).
14. **Wechsel-Rune entwertet Brand und Lauffeuer.** Diese Feuerball-Talente sind dann grau und wirkungslos. Sollen sie später auf Kälte bzw. Schock umgemünzt werden (PRD 1, E6)?
15. **Herdenführer, Erbe, Salve:**
    - Herdenführer: Begleiter ×2, alles andere ×0,3 (PRD 5, E7).
    - Erbe: Projektil-Runen machen die Glutgeister stärker, ungemessen (PRD 5, E6).
    - Die Salve gibt Glutstrahl und Glutgeistern +15 % ohne Preis (PRD 5, E8).
16. **Runenmine kostet 600 Gold** (laut PRD 4.7; der Auftrag nannte 300 wie bei den anderen). Zündet sie gegen Fernkämpfer oft genug (PRD 5, E4)?
17. **Frostweber und die Frostlanzen-Formen:** Eispanzer füllt sich nicht durch Schockfrost, Frostkern, Frostkaskade und Frostsaat. Bruchkante löst keinen Scherbenregen aus. Der Zeitzünder explodiert ohne Form. Alle drei Punkte widersprechen dem PRD (PRD 6, E9).
18. **Leistung:**
    - Im ganzen Passivbaum dauert ein Bild rund 56 ms, etwa 18 Bilder/s beim Ziehen und Zoomen (PRD 4, E8).
    - Das Akzeptanzkriterium „Bildzeit ≤ 10 %“ von PRD 5 ist nicht abgehakt: nicht alle Zauber zugleich gemessen, Auslöser-Effekte an der Obergrenze 1,9 ms (PRD 5, E15).
19. **Achtung bei den Debug-Knöpfen der Berufung:** „Berufung freischalten“ und „+1 Berufungspunkt“ schreiben echte Boss-Siege in den Spielstand. Nur mit einem Test-Spielstand nutzen (PRD 4, E9).

---

## 3. und 4. Je PRD: Prüfpunkte im Spiel und Entscheidungen

Häufig gebrauchte Einstellungen: „UI-Größe 130 %“, „Animationen reduzieren“, „Blitzen verringern“. Nach dem Umschalten von „Blitzen verringern“ einen **neuen** Lauf oder Kampf starten.

### PRD 1 – Elemente und Zustände

So kommst du hin:
- Frost- und Blitzwechsel kaufst du beim Händler unter „Kaufen“ für je 120 Gold.
- „Weite“ und „Nachwirkung“ entstehen nur beim Herstellen von Rahmen (je rund 8 %).
- Im Debug-Build legt **F7** im Lauf einen Zustand auf alle Gegner.
- Das Übungsziel gibt es in der Arena ohne Boss.

**Dungeon**
- [ ] Krypta mit Feuerball: An Kultisten stehen „▼“ (grau bzw. gedämpftes Gold), an Skeletten normale Zahlen. Im Friedhof stehen an Ghulen „▲“, sie sterben spürbar schneller. Sind die Zeichen lesbar? (E2, E7)
- [ ] Elite-Kultisten halten deutlich mehr aus. Ab Stufe 5 werden Kultisten zäher (Stufe 5: 30 %, Elite 60 %, Deckel 75 %). (E2)
- [ ] Feuerwelle oder Flammenmantel ohne Brand-Talent: Gegner lodern bis etwa 3 s nach dem letzten Treffer, mit einer Brand-Zahl je Sekunde. Talent „Brand“ fühlt sich wie vorher an (15 %). Lauffeuer springt nur von Gegnern, die der Feuerball entzündet hat (Flammenzunge im Bogen). (E3, E7, E7a)
- [ ] Frostwechsel: türkises Geschoss mit Kristallen, Reifring beim Einschlag. Gegner werden langsamer, frieren ein (Eisblock) und zerspringen beim Auftauen oder Tod mit Ton. Danach sind sie 4 s immun. Kein Brand. (E6, E7, E7a)
- [ ] Blitzwechsel: gelbes, zuckendes Geschoss, Bögen über den Gegnern. Krits auf geschockte Gegner sind rund 25 % stärker, mit „★“ und einem Blitz von oben. Mit Wechsel-Rune brennen Feuerwelle, Mantel, Meteore, Pfützen und Kunstwerke weiter. (E6, E7a)
- [ ] Mit „Weite“ sind Feuerwelle, Mantel, Meteore, Feuersturm und Glutbersten sichtbar größer. Mit „Nachwirkung“ sind die Brand-Zahlen größer. (E5)
- [ ] Große Friedhof-Horde mit Frost oder Blitz: flüssig, nicht zu unruhig? Lassen sich die Zustände **ohne Farbe** an Form und Bewegung unterscheiden? Das Akzeptanzkriterium 5b ist ausdrücklich deine Prüfung. (E7, E7b, E8)
- [ ] F7: jeden Zustand einmal auf alle legen. (E8)

**Boss-Kampf**
- [ ] Ohne Rune brennt der Boss nach Treffern (kleine orange Zahl je Sekunde). Im immunen Zustand (Seelenernte, Archivar-Zwischenphase) gibt es keinen Brand. Der Schild des Deathknight schluckt Brand-Takte. (E6a)
- [ ] Frostwechsel:
  - Unter der Lebensleiste liegt die Frostleiste.
  - Ist sie voll, ist der Boss 5 s spröde (+20 % Schaden, Eis mit Rissen, Scherben), danach ist die Leiste 5 s gesperrt.
  - Bei allen vier Bossen auf Platz und Lesbarkeit prüfen, besonders beim Deathknight mit Schild- und Zauberleiste.
  - Wirkt der Reif am gerasterten Warlock-Bild körnig? (E6a, E7)
- [ ] Blitzwechsel: Krits nach dem ersten Blitztreffer sind rund 25 % größer. Der Feuerball brennt nicht mehr, Glutorbit und Rachefeuer brennen weiter. (E6a, E7a)
- [ ] Übungsziel: Brand-Zahlen und Frostleiste unter dem Kreis. Die Takte zählen im Gesamtschaden, nicht bei „Treffer“. (E6a)

**Fenster/UI**
- [ ] Charakter-Screen: neue Zeilen „Wirkungsbereich ◎“ und „Zustandsstärke ✺“. Sind die Zeichen aus der Ersatzschrift lesbar? Gibt es einen Tooltip? (E5)
- [ ] Alte Rahmen behalten ihren Typ. Weite- und Nachwirkung-Rahmen haben einen gelben bzw. aschweißen Griff, der Wert steigt je belegtem Feld. (E5)
- [ ] Händler „Kaufen“, Gruppe „Fähigkeiten“: Karten in Reihen zu 3 + 2, bei 1280×720 und 1920×1080 läuft nichts über. (E6)
- [ ] Runen-Fenster: Bei zwei Wechsel-Runen ist die hintere grau mit Hinweis. Plätze tauschen tauscht das Element. Mit Wechsel-Rune sind die Talente „Brand“ und „Lauffeuer“ grau („Dein Zauber ist nicht Feuer“). (E6, E7)
- [ ] „Blitzen verringern“: Blitze sind dunkler, das Blitz-Geschoss flackert höchstens etwa 3-mal je Sekunde, Schock und Brand sind ruhiger. Die Einstellung bleibt nach einem Neustart erhalten. (E7a, E7b, E8)
- [ ] Töne anhören: Frieren, Zerspringen, Kälte, Schock bzw. Blitzeinschlag, Lauffeuer. Lautstärke und Häufigkeit passend? (E7a)

**Regeln/Enzyklopädie**
- [ ] Esc → Dungeon-Regeln → „Elemente und Zustände“: Die Überschriften in Orange, Türkis und Gelb sind lesbar, die Zahlen stimmen (3 s, 5 %, 40 %, 1,5 s, 25 %, 5 s, 20 %). Seite „Gegner“: Skelett mit Frost-Resistenz 25 % und Blitz-Schwäche 25 %, auf Stufe 12 Frost 65 %. (E8)
- [ ] Rahmen-„i“ zeigt Weite und Nachwirkung. „Stäbe und Runen“ zeigt die beiden Wechsel-Runen (vor dem Fund „???“). Unter „Begriffe“ stehen elf neue Einträge. In der Enzyklopädie findet die Suche „Schock“ die Seite. (E5, E6, E8)

**Von Claude Code entschieden – bitte bestätigen oder ändern**
- Resistenz: ab Stufe 5 +5 Punkte je Stufe, Deckel 75 %, Elite ×2. Takte (Pfützen, Brand) zeigen kein ▲/▼. (E2)
- Grund-Brand 5 %/s für 3 s; es gilt der stärkere Brand. Kälte ist voll nach Treffern über 40 % des Lebens, bis 40 % langsamer. Einfrieren 1,5 s (Elite 0,75 s), danach 4 s immun. Schock 4 s, Krits +25 %. (E3, E4)
- Schild-Elites lassen sich einfrieren, weil die Kälte vor dem Schild rechnet. Eingefrorene lassen sich wegstoßen. (E4)
- Rahmen: Weite +2,5 %, Nachwirkung +5 % je Feld. Beide Werte gehen von 0 bis 200 %. Alte Rahmen-Typen werden dadurch etwas seltener (Leben 8 % statt 9,5 %). (E5)
- Wirkungsbereich vergrößert nicht: Pfützen, Relikte, Kunstwerke, Splitter und die Sprungweite von Lauffeuer. (E5)
- Wechsel-Runen: Stufe 2 +15 %, Stufe 3 +30 % Zustandsstärke, 120 Gold. Nur die vordere wirkt. (E6)
- **Widerspruch in NOTES, bitte im Spiel klären:** Laut E6a haben Zwilling (Zwillingsfeuer) und Glutkern-Explosion im Boss-Kampf das Element der Rune. Laut E7a schlagen sie nur im Aussehen der Rune ein, ihr Schaden bleibt Feuer. Prüfen: Frostwechsel und Zwillingsfeuer im Boss-Kampf. Füllt der Zwilling die Frostleiste?
- Schwäche und Resistenz stehen in der Enzyklopädie offen, sobald der Dungeon frei ist. Die Alternative wäre „verdeckt bis zum ersten Kill“, das bräuchte ein Spielstand-Feld. (E8)
- „Blitzen verringern“: Lichtblitze ×0,25, höchstens 3 Wechsel je Sekunde (WCAG 2.3.1). (E7b)
- Töne sind ein Vorschlag aus deinem Ordner `02_Zauber`. Der Brand hat bewusst keinen Ton. (E7a)

### PRD 2 – Kettenblitz und Pulsschlag

So kommst du hin: Dev-Panel → Item-Geber → „[Rune] …“, dann im Runen-Fenster einsetzen. Im Lauf gibt es im Debug-Build „Start-Zauber wechseln“.

**Dungeon**
- [ ] Gegentest Feuerball: Er schießt unverändert, Salve, Blinkfeuer, Glutsprung und Aschenwirbel wirken wie vorher. (E2)
- [ ] Kettenblitz: Gelbe Zacken springen zu bis zu 4 Gegnern, die Zahlen nehmen ab. Bei Krit blitzt die Umgebung auf. Der Wurf selbst ist still. (E3, E6)
- [ ] Pulsschlag: Ein glutroter Ring alle rund 1,1 s, sobald ein Gegner im Radius 150 ist. Innen ist der Schaden größer. Ist ein Puls kritisch, sind alle seine Zahlen kritisch. Leben und Lebensraub im Nahkampf beobachten. (E4, E6)
- [ ] Ketten-Runen: Verzweigung (mehr Sprünge, kleinere Zahlen), Gabelblitz (der erste Einschlag verzweigt sich, längere Abklingzeit), Überspannung (Zahlen wachsen entlang der Kette). (E7)
- [ ] Feuerball mit Abpraller prallt am Rand ab (Friedhof: am Bildrand). Mit Zielsuche biegt er zu Gegnern, fliegt langsamer und hat einen gebogenen Schweif. (E7)
- [ ] Flächen-Runen am Pulsschlag:
  - Sammellinse, Ausdehnung, Pulsieren verändern Ring und Zahlen wie beschrieben.
  - Verweilen: glühender Boden, bis zu 4 Böden stapeln sich.
  - Strudel zieht Gegner heran; Bosse und feste Gegner bleiben stehen. (E8)
- [ ] Tausch-Runen:
  - Blutmagie: mehr Schaden bei viel Leben.
  - Sturmschritt: mehr Schaden im Laufen.
  - Kalte Präzision: nie Krit.
  - Alles auf Krit: kleine normale, sehr große Krit-Zahlen.
  - Lebensquell: langsamere Heilung. (E9)
- [ ] Große Friedhof-Horde: Bildrate und Häufigkeit der Töne mit beiden Zaubern, besonders Kettenblitz mit Verzweigung, Gabelblitz und Schnellfeuer. (E6, E7)

**Boss-Kampf**
- [ ] Gegentest Feuerball: Dauerfeuer, Fadenkreuz, Spiegelbild, Käfigwand des Seelenhirten. Die Leiste unten zeigt das Bild des Zaubers im Stab. (E1, E5)
- [ ] Kettenblitz auf den Boss: ein Einschlag und drei kleinere (30 %) von oben. Daneben gezielt zuckt der Blitz zum Mauszeiger, der Warlock heilt sich nicht. Mit Gabelblitz gibt es einen Einschlag mehr bzw. einen Treffer auf ein Add. (E3, E7)
- [ ] Pulsschlag:
  - Zahlen gibt es nur, wenn der Boss in den Kreis ragt.
  - Archivar: Er trifft nur das nächste Siegel bzw. den nächsten Kristall.
  - Deathknight: Die Glieder des Todesgriffs werden mitgetroffen.
  - Mit Verweilen liegt der Boden unter Figur und Boss, an Siegeln gibt es keine Takte, im Käfig keinen Boden. (E4, E8)
- [ ] Abpraller: Der Warlock heilt sich erst nach dem letzten Abprall. Mit Zielsuche fliegt der Feuerball geradeaus auf ein anvisiertes Siegel. (E7, E8)

**Fenster/UI**
- [ ] Runen-Bilder im Lager: Kettenblitz (gelb, Zacken), Pulsschlag (rot, Ringe), 15 Glyphen ohne Doppel. Unpassende Runen sind abgeblendet, mit Grund („Wirkt nicht mit Kettenblitz (braucht Projektil)“). (E3–E9)
- [ ] „Wirkt nicht mit …“ erscheint bei Passivbaum-Tooltips (Scharfschütze, Aschenmeer, Windglut), Feuerball-Talenten, Kunstwerken (Zwillingsfeuer, Glutkern, Spiegelbild) und Relikten („Benötigt: Feuerball“). (E5, E10)
- [ ] Neuer Spielstand: Der erste Warlock-Sieg nennt im Ergebnisfenster die Rune. Bei vollem Lager steht „wartet …“, der Händler zeigt „Kommt geschenkt, sobald Platz ist.“ (E5, E10)
- [ ] Händler, Gruppe „Fähigkeiten“: Verzweigung, Ausdehnung und Blutmagie für je 120 Gold, Kettenblitz und Pulsschlag für je 300 Gold. Vor dem Boss-Sieg gesperrt. Bei 130 % stehen die Karten in einer eigenen Reihe: in Ordnung? (E9)
- [ ] Charakter: Mit „Alles auf Krit“ wird der Krit-Schaden relativ angezeigt (z. B. 343 % statt 240 %). Verständlich? (E9)
- [ ] „Blitzen verringern“: Die Zacken zucken nicht mehr, Licht und Aufblitzen sind schwächer. (E6)

**Regeln/Enzyklopädie**
- [ ] Esc → Regeln → „Runen“: Abschnitte für Feuerball, Kettenblitz und Pulsschlag mit „Im Dungeon“ und „Im Boss-Kampf“ (15/11/14 passende Runen), dazu „Was wirkt mit welchem Zauber“ und die Quellen- und Händler-Zeilen. Die Elemente-Seite sagt nicht mehr „alles ist Feuer“. (E5, E10)
- [ ] Enzyklopädie ohne gefundene Fertigkeits-Rune: Kettenblitz und Pulsschlag stehen als „???“, auch in fremden Texten. (E10)

**Von Claude Code entschieden – bitte bestätigen oder ändern**
- „Boss besiegt“ heißt `highest_cleared_tier > 0`. Nach „Neustart (Statistiken behalten)“ kommt die Rune erst mit dem nächsten Sieg. (E0, E5)
- Kettenblitz: Sprung-Umkreis 200 (von Rand zu Rand gemessen), in der Arena Reichweite 1200 statt 520. Blinkfeuer macht die ganze Kette kritisch. Seelenernte zählt je Treffer (bis 4 Stapel je Wurf). (E3)
- Pulsschlag: Der Abfall zum Rand (50 %) wird vom Rand des Ziels gemessen. In der Arena gilt Radius 150 von der Mitte der Figur, der Puls verfehlt nie. (E4)
- Akzentfarben: Kettenblitz `#FFD647`, Pulsschlag `#C71F1A` (in der Liste heller `#FF7366`). (E3, E4)
- Krit-Glut wirkt einmal je Wurf. Licht nur bei Krits, höchstens 2 zugleich. (E5, E6)
- Preis von Gabelblitz +20/+15/+25 % (PRD: +15/+20/+25 %). Gegen den Boss allein wird die Gabel zu einem Einschlag mit 30 %. (E7)
- Preise, die im Effekt der Rune stehen, erlassen Blutpakt und Runengeflecht nicht. Das betrifft Überspannung, Abpraller, Zielsuche, Sammellinse, Pulsieren und alle Tausch-Runen. (E7–E9)
- Siegel und Kristalle sind kein Sprungziel und kein Ziel der Zielsuche. Abpraller zieht je Abprall multiplikativ ab. (E7)
- Strudel zieht in der Arena nicht, die Ziele zählen nur näher an der Mitte. Verweilen macht 20 %/s, höchstens 4 Böden. Radius-Abzüge höchstens −60 %. (E8)
- Kalte Präzision sperrt auch Blinkfeuer, der „Letzte Funke“ macht aber weiter kritisch. (E9)
- Beute: neue Runen mit Gewicht 0,6, Runen-Chancen ×1,4 (Silber 21 %, Gold 70 %, Boss 35 %). Jede ältere Rune fällt dadurch 30 % seltener. (E9)
- Händler: Fertigkeits-Rune 300 Gold, höchstens 1 in Tasche und Lager, vor dem Sieg sichtbar, aber gesperrt. (E9)

### PRD 3 – Barriere, Schwarzglut, Verderben

So kommst du hin: Debug-Build, **F2** (Debug-Schublade) → Debug-Item-Geber. Dort gibt es:
- „+10 Schwarzglut“
- die Zeile „verderbte Rune“ (Rune, Stufe 1–4, Bonus) mit „[Verderbt] ins Lager“
- „Rahmen-Typ: Schutz“

**Dungeon**
- [ ] Schutz-Rahmen ins Raster legen: oben links „◈ Barriere: 20 / 20“, ein Balken über der Figur und ein Ring um sie. Bei Treffern sinkt erst die Barriere. Bricht sie, gibt es Scherben und Klirren. Nach 4 s ohne Treffer baut sie sich wieder auf. (E1, E2)
- [ ] Stab mit Mehrfachprojektile 3 und Feuerring 3 schießt 12 statt 9 Feuerbälle. Der Lehrmeister-Stab mit Schwere Glut 3 trifft spürbar härter. Bildrate mit vielen Geschossen in großer Horde? Ab 24 Geschossen in der Luft fehlt die Funkenspur. (E4)
- [ ] Boni verderbter Runen (Dev-Geber):
  - Goldader: Münzen fallen, Ergebnis zeigt „Gold-Kugeln: +N Gold“.
  - Nachbrenner: längere Zustände.
  - Elementgeprägt: zwei Schadenszahlen.
  - Schildfunke: füllt die Barriere.
  - Aderlass: −1 % Leben je Wurf, nie unter 1.
  - Instabil: etwa jeder 7. Wurf doppelt, etwa jeder 10. verpufft violett.
  - Glaskern: Treffer kosten mehr Leben. (E7, E8, E9)
- [ ] Schwarzglut-Fund (1 % je Elite, 10 % beim Goblin): blitzt auf, „Schwarzglut!“, steht in der Beuteliste. Nur zufällig prüfbar. (E3)

**Boss-Kampf**
- [ ] Barriere beim Warlock: cyanfarbener Balken „◈ 20“ über der Lebensleiste, Ring um die Figur, Welle bei Treffern, Scherben beim Bruch. Ist der Ring zu groß oder zu kräftig? Die Werte stehen in `barrier_config.tres` → `look`. (E2)
- [ ] Eine tödliche Mechanik (z. B. beim Archivar) tötet trotz Barriere. (E1)
- [ ] Schwarzglut nach dem Sieg: Stufe 3 gibt 1, Stufe 4 gibt 2, der Archivar immer 1. (E3)
- [ ] Mehrfachprojektile 4–6 gegen Warlock und Deathknight: Heilen zu viele vorbeifliegende Geschosse den Boss? Wäre ein engerer Fächer besser? (E4)
- [ ] Instabil, Aderlass und Glaskern auch im Boss-Kampf. (E8, E9)

**Fenster/UI**
- [ ] Charakter: „Barriere ◈“ mit Tooltip. Juwelier-„i“ zu den Rahmen: „Schutz (7,4 %) – Barriere +5 je belegtes Feld“. Der Schutz-Rahmen hat einen cyanfarbenen Griff. (E1)
- [ ] Schwarzglut im Lager: schwarzer Klumpen mit roten Rissen, Text „Glut, die nicht wärmt, sondern frisst.“ (E3)
- [ ] Juwelier → „Schwarzglut…“:
  - Reiter „Verderben“ und „Zerlegen“, fünf Chancen, „Zerbricht“ in Gefahrenfarbe.
  - Bei der Rückfrage hat „Abbrechen“ den Fokus.
  - Das Schauspiel dauert rund 2,1 s je Ausgang; überspringen mit Klick und mit Esc. Esc wirkt der Reihe nach.
  - Umformung und Zerbricht sieht man nur beim echten Verderben (je 10 %). (E9)
- [ ] Rahmen verderbter Runen (karmesinrot, glimmende Risse) im Lager, in den Plätzen und in „Rune wählen“. Bei 1×1-Feldern zu kräftig? Bei 130 % nichts abgeschnitten? (E9)
- [ ] Zerlegen: Runen unter Stufe 3 sind gesperrt. Eine verderbte Rune gibt +1 Schwarzglut, mit Rückfrage. (E9)
- [ ] Platz-Tooltip im Lehrmeister-Stab: „Stufe 3 + 1 Lehrmeister = Stufe 4“. Bei Zuschlägen über Stufe 6 der Hinweis „Mehr als Stufe 6 gibt es nicht“. Gefräßig belegt zwei Plätze. Die Leitrune zeigt „Wirkt selbst nicht …“. (E4, E8)

**Regeln/Enzyklopädie**
- [ ] Esc → Regeln → Seite „Schwarzglut und Verderben“ (Chancen, 15 Boni in Farbe, „Stufe 4 + 1 Lehrmeister + 1 Leitrune = Stufe 6“). Claude hat die Seite **nicht im Bild** gesehen. „Begriffe“ hat den Abschnitt „Barriere“, „Stäbe und Runen“ die Stufen 4–6. (E10)
- [ ] Enzyklopädie „Stäbe und Runen“ → Reiter „Schwarzglut und Verderben“: Boni als „???“, bis man sie gefunden hat. Der Knopf im Fenster „Schwarzglut…“ öffnet die Seite. (E10)

**Von Claude Code entschieden – bitte bestätigen oder ändern**
- Schutz: +5 Barriere je Feld (Keilrahmen 20, volle große Fläche 49,5), Gewicht rund 7,4 %. Farbe Cyan `#00f0ff`. (E1)
- Neue Figur startet mit voller Barriere. Ein höheres Maximum füllt nicht auf. Phönixfeder und Phönixasche füllen nur das Leben. (E1)
- Zwei Schwarzglut schon ab Boss-Stufe 4 statt 5 (alle Bosse haben 4 Stufen). Jeder Sieg zählt, auch wiederholte. (E3)
- Stufen 4–6: Mehrfachprojektile fächern bis ±100°, Feuerring +11/15/19, Zielsuche auf Stufe 6 ohne Preis. Die Plausibilitätsgrenze für Schaden und Fläche steigt auf +200 %. (E4)
- Verderbte Stücke lassen sich nicht verkaufen. Ohne freien Lagerplatz wird Verderben immer abgelehnt. Die Umformung kann eine unpassende Rune ergeben. (E5, E6)
- Gleiche Boni addieren sich (2× Erstschlag +80 %). Großwildjäger wirkt in der Arena auch gegen Diener. Brand-Takte lösen keine Boni aus. (E7)
- Gold-Kugeln: 3 Gold + 1 je Stufe über 1. Was am Laufende liegt, verfällt. (E7)
- Instabil: Ein Ausfall verbraucht die Abklingzeit, Aderlass zahlt einmal. Glaskern und Gefräßig wirken bei nicht stapelnden Runen nur einmal. Die Leitrune wirkt auch, wenn sie selbst nicht passt. (E8)
- Alle Töne sind vorläufig aus vorhandenen Dateien. „Ausgang erzwingen“ als Dev-Werkzeug ist nicht gebaut. (E9, E10)

### PRD 4 – Berufungen, Schlüsselknoten, Meisterschaften

So kommst du hin:
- Im Berufungs-Fenster stehen im Debug-Build unter „Debug-Werkzeuge“ die Knöpfe „Berufung freischalten“, „+1 Berufungspunkt“ und „+3 Schwarzglut“. **Achtung: Die ersten beiden schreiben echte Boss-Siege.**
- Schwarzglut gibt auch der Item-Geber (F2).

**Fenster/UI**
- [ ] Vor dem ersten Deathknight-Sieg ist „Berufung“ blass, mit Schloss und Tooltip. Danach ist der Eintrag hell, mit bernsteinfarbenem Punkt, und der Kopf zeigt „n von höchstens 6 verdient“ und „Nächster Punkt: …“. (E4, N4)
- [ ] Auswahl: drei Karten mit gezeichnetem Zeichen. Wahl-Moment 2,2 s: Die Karte wächst, Funken fliegen nach außen. Passt der vorläufige Ton (Legendäre Karte)? Überspringen mit Klick oder Esc. (E4, N4)
- [ ] Baum der Berufung: vergeben mit Klick oder Enter, zurücknehmen mit Rechtsklick oder Entf. Nach einer Kernregel ist die andere durchgestrichen. „Berufung wechseln (3 Schwarzglut)“: Rückfrage, die Punkte bleiben. (E4)
- [ ] Passivbaum: 7 neue Cluster im äußeren Ring (Raureif, Schwarmbrecher, Schutzwall, Siechtum, Weitblick, Großwild, Gewitter), dahinter je ein Schlüsselknoten nach rund 19 Punkten. Abstände gut? Tooltips lesen. (E5, E6)
- [ ] Große Fassung (zwischen Festung und Schutzwall): Ein 1×2-Relikt passt hinein, in eine normale Fassung nicht. (E5, E8)
- [ ] Meisterschafts-Leiste rechts:
  - Ohne großen Knoten „Gesperrt“.
  - Nach Glutkern „Offen“.
  - Gewählt mit kurzem Leuchten.
  - Knoten zurücknehmen ergibt „Ruht“.
  - Drei Meisterschaften zeigen „Nur im Dungeon“. (E8)
- [ ] Sektor-Zähler und grüne Zeile „Sektor-Schwelle …“ im Tooltip. Bei 130 %: verdeckt ein großer Knoten den Zähler „Gewandtheit“? Sind die Zeichen der Schlüsselknoten erst nach dem Zoomen lesbar? (E8)
- [ ] Ziehen und Zoomen im ganzen Baum: Sind rund 18 Bilder/s erträglich? (E8)
- [ ] Bei 130 % mit Debug-Zeile bleibt die Hinweiszeile frei. Nicht im Bild geprüft. (E9)

**Dungeon**
- [ ] Pyromant: Scheiterhaufen (Brandzahlen wachsen mit jedem Feuerball), Feuertod (Flammenzunge vom Toten zu den Nachbarn). (E3)
- [ ] Sturmrufer: Sturmfront (Schock springt auf 2 Nachbarn), Donnerschlag (jeder 10. Treffer, höchstens 2 je Sekunde). (E3)
- [ ] Blutmagier: Überfluss füllt bei vollem Leben die Barriere. Schmerzrausch und Wundfieber geben bei wenig Leben mehr Schaden. (E3)
- [ ] Am Abgrund: Das Leben steht bei 35 %, über der Figur eine Marke. Der HUD-Balken zeigt **keine** Marke. Reicht das? (E6)
- [ ] Geisterhaut: Leiste „1 / 1“, großer Barriere-Balken. Mit Aderlass kostet jeder Wurf Barriere. Zu stark? (E6)
- [ ] Kaltes Blut (Treffer über 4 s verteilt), Zauberecho (Wurf nach rund 0,2 s noch einmal), Ruhepol (im Stehen größere Kreise), Gleichklang (nach Elementwechsel stärker), Reine Lehre (leere Stab-Plätze geben Schaden). (E6)
- [ ] Meisterschaften: Leichter Fuß, Anlauf, Zweite Chance, Erfahrungsfluss, Zweiter Atem, Schutzschicht. Einige davon sind nur auf Regel-Ebene getestet. (E7)

**Boss-Kampf**
- [ ] Feuertod lässt Diener explodieren. Sturmfront springt nicht, wenn nur der Boss da ist. Donnerschlag höchstens 2-mal je Sekunde. (E3)
- [ ] Kaltes Blut: Der Wut-Check tötet trotzdem sofort. Am Nachlauf fängt die Phönixfeder ab. Geisterhaut gegen die Prozent-Treffer des Archivars. (E6)
- [ ] Meisterschaften und Schwellen wirken (außer den drei „Nur im Dungeon“). (E7)

**Regeln/Enzyklopädie**
- [ ] Kapitel „Berufungen“ (Magenta): vor dem Sieg „???“, danach 8 Zeilen je Berufung. „Passivbaum“ hat die Abschnitte „Sektor-Schwellen“ und „Meisterschaften“. Unter „Begriffe“ stehen Berufung, Kernregel, Meisterschaft und Sektor-Schwelle. „Blutmagier“ ist lesbar, auch wenn die Rune „Blutmagie“ noch nicht gefunden ist. (E9)

**Von Claude Code entschieden – bitte bestätigen oder ändern**
- Beide Profil-Resets leeren die Berufung, die nächste Wahl ist dann kostenlos. Fehlen Punkte, fallen die zuletzt vergebenen Knoten weg. (E2)
- Farben: Pyromant Zinnoberrot, Sturmrufer Stahlblau, Blutmagier Dunkelrot. Das Enzyklopädie-Kapitel ist Magenta, gewählt ohne den UI-Skill. (E2, E9)
- Vier Meisterschaften wegen Dopplung ersetzt: Offene Wunde, Heilkraft, Leichter Sprung, Bezwinger. Krit C gibt +15 % Schaden. (E0, E7)
- **Scheiterhaufen ohne Obergrenze.** Schadens-Regeln gelten nur für Treffer, nicht für Takte. Donnerschlag 150 % im Umkreis 70, höchstens 2 je Sekunde. (E3)
- Feuertod in der Arena explodiert mit dem restlichen Brandschaden. Wolkenläufer +5 Tempo. (E3)
- Im Dungeon ist jeder Gegner mit Affix „Elite“. Im Boss-Kampf ist nur der Boss „Boss“. (E5)
- Kaltes Blut: Heilung ×0,7, Sofort-Tod-Mechaniken werden nicht verteilt. Geisterhaut: Barriere +25 %/s, Heilung praktisch wirkungslos. (E6)
- Ruhepol und die Geschoss- und Flächen-Meisterschaften wirken nur auf den Start-Zauber. Am Abgrund +40 % additiv. Gleichklang kostet Builds mit nur einem Element −10 %. (E6, E7)
- Meisterschafts-Wahl ist kostenlos und jederzeit neu. Die Leiste steht immer rechts. (E7, E8)
- Kein Hinweis im Siegbildschirm, nur der Punkt in der Navigation. „Berufungen“ steht nicht im Esc-Regeln-Fenster. (E4, E9)

### PRD 5 – Zauber, Auslöser, Runenwörter

So kommst du hin:
- Item-Geber bzw. Dev-Fenster „Items geben“: Runen, „[Stab] Runenzepter“, „[Auslöser] …“, „+10 Runentafel“, „[Runenwort] Alle aufdecken/vergessen“.
- Dev-Panel im Dungeon: „Zweitzauber auslösen“ (im Boss-Kampf gibt es den Knopf nicht).
- „Start-Zauber wechseln“.

**Dungeon**
- [ ] Frostlanze: Eiskristall mit Nebelschleppe, durchschlägt 2 Gegner. Ein Treffer auf einen Eingefrorenen zersplittert ihn (Scherben, Ring, Ton, kurze Zeitlupe; ohne Zeitlupe bei „Animationen reduzieren“). (E1, E5)
- [ ] Glutstrahl: haftet am Ziel, wird in rund 5 s weiß und breiter. Die Figur ist 20 % langsamer, solange Gegner in 380 Reichweite sind. Mit „Goldader“ kommen Goldwürfe höchstens etwa einmal je Sekunde. (E2, N2)
- [ ] Glutgeister: Flammen mit Augen stürzen alle 1,2 s auf die zwei nächsten Gegner. Lebensdauer versetzt, Neubildung mit Funken. Rudel bringt mehr Geister, Opferglut lässt sie nach 6 s mit Glutring erlöschen. (E3, E5)
- [ ] Runenmine: alle 1,6 s ein Zeichen, das nach 0,4 s einrastet. Explosion bei Berührung, beim 7. Legen zündet die älteste. Kettenzündung zeigt Zündschnüre. Sog und Zeitzünder im Feuerball-Stab. (E4, E5)
- [ ] Berufungen:
  - Frostweber: Frostregen von Eingefrorenen, Eispanzer füllt die Barriere.
  - Seelenrufer: schnellere Geister; Wiederkehr; Erbe lässt Projektil-Runen in den Glutgeister-Stab. (E6)
- [ ] Herdenführer mit Glutgeistern: Die Zahlen der Geister verdoppeln sich, alles andere trifft mit 30 %. (E7)
- [ ] Zweitzauber über das Dev-Panel: wirkt einmal mit eigener Optik. Ohne Auslöser-Rune fehlt der Knopf. Der Rechtsklick-Platz erscheint nur mit gebundenem Zauber. (E10, E12)
- [ ] Runenwörter nur in der richtigen Reihenfolge, z. B.:
  - Mehrfachprojektile → Schnellfeuer: jeder 5. Wurf doppelt.
  - Feuerring → Schnelle Geschosse: Spirale.
  - Kettenblitz Überspannung → Gabelblitz: Blitzkugel.

  Umgekehrt passiert nichts. Gold-Truhen bringen zu 5 % eine Runentafel. (E13, E14, E15)

**Boss-Kampf**
- [ ] Frostlanze gegen spröden Boss: zweite Zahl je Treffer. Daneben gehende Lanzen heilen den Warlock. Beim Zwillingsfeuer bleibt der zweite Schuss ein Feuerball: gewollt? (E1, E5)
- [ ] Glutstrahl mit gehaltener Maustaste bis 600, Loslassen setzt die Hitze zurück. Spiegelschild des Archivars: höchstens ein Rückwurf je Sekunde. (E2, N2)
- [ ] Glutgeister greifen im Umkreis 600 selbst an. Gehaltene Maustaste gibt einen Befehl auf das Ziel (+25 %). Runenmine: Wurf zum Zeiger (höchstens 350), zündet nach 4 s, im Käfig sofort. (E3, E4)
- [ ] Frostweber: großer Frost-Treffer, wenn „spröde“ endet; Barriere +30 %. (E6)
- [ ] Auslöser:
  - Krit (höchstens alle 1,5 s)
  - Tod (nur Diener)
  - Blink
  - Takt (jeder 6. Wurf)
  - Schmerz (3 s Sperre)

  Ein Faden läuft zur Stabspitze, der Rechtsklick-Platz läuft ab. Widerhall, Todesfunke und Überladung sind gut erkennbar, mit „Blitzen verringern“ ruhiger. (E11, E12)
- [ ] Erster Archivar-Sieg gibt eine Runentafel, der zweite keine. Der Hexer heilt mit Querschläger nur einmal je verfehltem Geschoss. (E14)

**Fenster/UI**
- [ ] Quellen der Fertigkeits-Runen:
  - Frostlanze: erster Seelenhirte-Sieg.
  - Glutstrahl: erster Archivar-Sieg.
  - Glutgeister: Friedhof Stufe 5.
  - Runenmine: Händler, 600 Gold.

  Alte Spielstände bekommen sie nachgereicht. Bilder und Leisten-Symbole ansehen. (E1–E4)
- [ ] Rudel und Opferglut sind vor den Glutgeistern kaufbar, aber wirkungslos. Stört das? (E3)
- [ ] Berufungs-Fenster mit sechs Karten, bei 130 % scrollbar. Bei Runenmeister und Seelenrufer fehlen bei 1280×720 und 130 % 2–3 Zeilen ohne Scrollen. Zeichen mit 90 px groß genug? (E6, N6)
- [ ] Runenmeister:
  - fünfter Stab-Platz
  - Verschmelzen ohne Barren
  - Verderben zerbricht nichts
  - Gebändigte Glut: Aderlass kostet kein Leben, mit Hinweis im Tooltip (E6, N6)
- [ ] Passivbaum: Gefolge (Orange-Gold, links) und das Zeichen von Herdenführer. Die Stärke-Anzeige ändert sich nicht. (E7)
- [ ] Charakter → „Runen im Stab“: „ZWEITZAUBER“ nur bei Boss-Stäben. Ohne Auslöser erscheint der rote Satz „… tut aber nichts …“. Der Händler hat 5 Auslöser-Runen der Stufe 1 für je 250 Gold, drei gleiche verschmelzen. Der Rechtsklick-Platz wirkt eckig neben runden Nachbarn: auch bei 130 % ansehen. (E9, E11, E12)
- [ ] Runenwort bilden: Ton, Funken, Hinweis „Runenwort: Sperrfeuer“ für 8 s. „Runentafel lesen (N)“ deckt ein Wort auf. Sind alle bekannt, bleibt die Tafel liegen. (E14, E15)
- [ ] Gefühl: Lanze 2,2× bei 1,4 s, Strahl 20 % langsamer, Geister 1× je Sekunde. Sind Lanze und Minenzeichen groß genug? Passen die vorläufigen Töne? (E1–E5)

**Regeln/Enzyklopädie**
- [ ] „Stäbe und Runen“: die vier Zauber, „Woher Runen kommen“, „Nur beim Händler: Rudel, Opferglut, Kettenzündung“, „Was wirkt mit welchem Zauber“. Stimmt das mit dem Spielgefühl? (E8)
- [ ] Neue Seiten „Zweitzauber und Auslöser“ und „Runenwörter“ (unbekannte als „???“). Begriffe: Kanal, Aufheizen, Begleiter, Falle, Bindungsplatz, Auslöser, Sperrzeit, Runenwort, Runentafel. (E8, E12, E15)
- [ ] Spielstand ohne Funde: Glutstrahl, Auslöser-Runen, Widerhall, Todesfunke und Überladung stehen als „???“. Die Runenmine ist lesbar. „Eispanzer (???: …)“ zeigt keine Wortreste. Gold-Truhe und Archivar-„i“ nennen die Runentafel. (E8, E11, E15)

**Von Claude Code entschieden – bitte bestätigen oder ändern**
- Die Frostlanze fliegt als Feuerball-Geschoss: Projektil-Runen, Kunstwerke und Relikte wirken, Feuerball-Talente nicht. Scherben 60 % im Umkreis 120. (E1)
- Glutstrahl 0,22× je 150 ms, Aufheizen bis +100 %. Instabil und Zauberecho wirken nicht. Im Boss-Kampf 600 lang. (E2)
- Glutgeister: 2 Geister, 0,6× je 1,2 s, höchstens 8; im Boss-Kampf Umkreis 600. (E3)
- Boss-Mechaniken (Spiegelschild, Laternen, Siegel, Kristalle) zählen bei Strahl, Geistern und Minen nur den ersten Treffer je Wurf. Das weicht von PRD 4.5 ab. (E2–E4)
- Rudel, Opferglut und Kettenzündung gibt es nur beim Händler (120 Gold), wegen der Truhen-Quote 50 % ± 3. (E2–E4)
- Runenmine 600 Gold, höchstens 6 Minen, 2,5× im Umkreis 110. (E4)
- Wechsel-Runen färben Strahl, Geister und Minen nicht um. (E5)
- Frostweber im Boss-Kampf: Scherbenregen 300 % des letzten Treffers, Klamme Glieder −8 % Boss-Schaden. (E6)
- Herdenführer: Begleiter ×2, alles andere ×0,3. Der Baum hat jetzt 333 Knoten. (E7)
- Die Salve gibt Glutstrahl und Glutgeistern +15 % ohne Rhythmus-Nachteil. So lassen? (E8)
- Der gebundene Zauber macht 60 % Schaden, ohne Stab-Runen, Talente und Kunstwerke. (E10)
- Auslöser-Runen gibt es nur beim Händler (250 Gold), höhere Stufen nur durch Verschmelzen. Takt und Blink haben keine Sperrzeit. (E11, E12)
- Runenwort-Stufen 2–4 selbst gesetzt (z. B. Sperrfeuer jeder 4./3./2. Wurf). Herzfeuer-Kosten erlässt Gebändigte Glut nicht. (E13)
- Runentafel: 5 % je Gold-Truhe, solange ein Wort unbekannt ist, sicher beim ersten Archivar-Sieg. Beide Resets löschen die bekannten Wörter. (E14)

### PRD 6 – Talentbäume der neuen Zauber

So kommst du hin: Talente-Screen → Debug-Werkzeuge „+200 Kills“ beim gewählten Zauber (bis 3.500 für die Formen, bis 15.000 für alle Ränge). Zusätzlich „Start-Zauber wechseln“ im Lauf. Für den Zweitzauber: Boss-Stab mit Bindungsplatz und Auslöser-Rune.

**Dungeon** (je Baum Ränge 1–3 kurz anspielen, dann die drei Formen von Rang 4)
- [ ] Kettenblitz:
  - Rückschlag, Leitfähig, Erdung, Nachzucken.
  - Formen: Wanderfunke (Sprünge einzeln alle 0,15 s), Donnerkeil (mehrere Einschläge), Gewitterwand (Bahn durchs Ziel).
  - Kettenreaktion, Sturmlauf, Auge des Sturms. (E3, E4, E7)
- [ ] Pulsschlag:
  - Schubwelle, Kernhitze, Taktgefühl, Randglut, Dornenschlag.
  - Formen: Feuerwalze (Halbkreis in Laufrichtung), Implosion (zieht heran, Mittelschlag), Zwillingspuls (zwei Ringe). (E5, E6)
- [ ] **Fragen Pulsschlag:**
  - Schubwelle + Strudel: Ab Strudel-Stufe 2 gewinnt der Zug. Soll der Stoß gewinnen? (E5)
  - Zwillingspuls und Mittelschlag sind volle Treffer und lösen Auslöser, Widerhall, Meisterschaften und Kunstwerke aus. Gewollt? (E6)
  - Lohnt Glutstau überhaupt? (E6)
- [ ] Frostlanze:
  - Formen: Eisspeer-Fächer (Bogen stark genug? `fan_arc_px`), Gletscher (Eiswand, die nach rund 3 s zerspringt), Frostkern (Kältewelle).
  - Talente: Klirrkälte, Reifbahn, Eisnagel, Schockfrost, Dampfstoß, Eisgeburt, Notfrost. (E9, E13a)
- [ ] Glutstrahl:
  - Formen: Prisma (Nebenstrahlen mit eigener Hitze), Schweißbrenner (Flammenkegel), Leuchtfeuer (kreisender Strahl, mit Gegenlicht zwei).
  - Mit Leuchtfeuer wirkt Hitzeschild, aber Kühler Kopf, Funkenhitze und Funkenschritt nicht. **Entscheiden.** (E10, N10, E13a)
- [ ] Glutgeister:
  - Formen: Geisterschwarm (kleine violette Geister im Gedränge), Koloss (großer Geist mit Stampfring), Irrlichter (Glutkugeln mit Spur).
  - Ist der Koloss groß genug? (E11, E13b)
- [ ] Runenmine:
  - Lockrune: auch Bogenschützen laufen zu scharfen Minen.
  - Formen: Springmine (Glutspur), Glyphenkreis (jedes 5. Legen ein Ring), Zeitbombe (Zündschnur pocht rot).
  - Pechfalle: Ist das Pech zu dunkel, sind die Lockwellen zu unruhig? (E12, E13b)
- [ ] Gebundener Zweitzauber bekommt seinen eigenen Baum: Pulsschlag als Hauptzauber, Feuerball gebunden mit Krit-Auslöser und Rückstoß gewählt, dann stoßen die ausgelösten Feuerbälle zurück. (E1, E5)
- [ ] Meisterkarte der gewählten Form erscheint bei Level-ups als seltene Karte, nur mit diesem Zauber als Hauptzauber. (E4, E6, E9–E12)
- [ ] „Blitzen verringern“ dämpft Bahn, Wellen, Spuren, Kegel, Ringe und Pochen. (E7, E13a, E13b)

**Boss-Kampf**
- [ ] Mit allen neuen Bäumen ändert sich nichts. Boss-Kills zählen für den Start-Zauber. (E1)

**Fenster/UI**
- [ ] Talente-Screen:
  - Links 7 Einträge mit Akzentstreifen.
  - Unbekannte Zauber zeigen Schloss und „???“, die Runenmine erst nach dem Kauf.
  - Bei 130 % bricht die Kostenzeile auf 4 Zeilen um: zu eng? (E2)
- [ ] Jeder Baum hat 8 Ränge, Rang 7 „Meisterkarte“ ist automatisch gewählt. Farben je Baum ansehen. Glutgeister: Gewählt (Orange) und wählbar (Violett) sind gleich hell (1,2 : 1). Ist ein gewähltes Talent trotzdem klar zu erkennen? (E7, E13b)
- [ ] Rang 4: stumme Vorschau über allen zwölf Formen. Mit „Animationen reduzieren“ steht sie still; bei Irrlichtern und Springmine zeigt das stehende Bild kaum die Form. (E7, E13a, E13b)
- [ ] Bei gebundenem Feuerball mit Auslöser fehlt der Hinweis „Wirkt nicht mit Pulsschlag“. Mit Blitzwechsel zeigen die Frost-Talente „Wirkt nicht mit …“. (E1, E9)
- [ ] Ergebnis-Bildschirm: eine Zeile je weiterem Zauber mit Kills, bei neuem Rang „neuer Rang N verfügbar!“. Claude hat das **nicht im Bild** gesehen. (E7)

**Regeln/Enzyklopädie**
- [ ] Seite „Talente“: ein Abschnitt je Zauber. Unbekannte Zauber erscheinen als „???-Talente“, ihre Meisterkarten als „??? – Meisterkarte eines unbekannten Zaubers“. Auf der Upgrade-Seite stehen alle 18 Meisterkarten. „Zweitzauber und Auslöser“ nennt die Talente. (E1, E7, E9–E12)
- [ ] Neuer Spielstand: „Geisterschwarm“ und „Wärmequelle“ sind ausgeschrieben, nicht verdeckt. (E13b)

**Von Claude Code entschieden – bitte bestätigen oder ändern**
- **Block B (PRD Version 2) nur vorläufig von Claude freigegeben**, siehe Abschnitt 2, Punkt 4. (E8)
- Boss-Kills zählen für den Start-Zauber. Kills von Widerhall, Todesfunke, Gewitterzelle und Relikten zählen für keinen Zauber. (E1)
- Rang 1 ist in jedem Baum „+10 % Schaden“. „Im Stand“ heißt 0,5 s nicht bewegt. Die Unter-35-%-Talente gelten mit Am Abgrund immer. (E8)
- Geänderte Talente (Block A):
  - Überlast: +20 % bei höchstens 2 Zielen.
  - Implosion: 50 px Zug, Mittelschlag nach 150 ms.
  - Dauerläufer: endet unter 10 %.
  - Wanderfunke: höchstens 30 Sprünge.
  - Donnerkeil 50 % je Einschlag.
  - Gewitterwand 40 px breit. (E0, E4–E6)
- Brandung 30 % höchstens 1-mal je Sekunde je Gegner. Dornenschlag 50 %, löst nichts aus. Zähes Feuer heilt höchstens 2 % je Puls. (E5, E6)
- Umbenennungen: „Schwarm“ heißt jetzt „Geisterschwarm“, „Kühlung“ heißt „Kühler Kopf“. Fluchtspeer und Fluchtmine sind ersetzt durch Eisgeburt und Letzte Reserve. (E8)
- Frostlanze: Fächer 45 % je Lanze, Gletscher-Takte 15 % alle 0,5 s, Fächer-Bogen nur im Bild. (E9, E13a)
- Glutstrahl: Überhitzen bis +150 %, Plasmaflamme bis +200 %. Leuchtfeuer trifft einmal je Runde mit 5 Takten und sieht immer „mittelheiß“ aus. (E10, E13a)
- Glutgeister: Koloss-Schaden = Zahl der Geister × Stoß, Größe 2,6. Geisterschwarm-Geister leben 6 s. Feuertaufe 200 %. (E11, E13b)
- Runenmine: Die Lockrune lockt auch den Schatzgoblin, Strudel gewinnt. Fesselrune: Elite 0,5 s. Höchstens 8 Glyphen-Minen. (E12)
- Enzyklopädie: keine Seite je Zauber, sondern ein Abschnitt je Zauber auf „Talente“. (E7)

---

## 5. Offene Punkte und bekannte Lücken

**Töne** (alle vorhandenen Töne sind umgestimmte vorhandene Dateien, also vorläufig, und ungehört)
- Ohne Ton:
  - Brand (bewusst), Wurf des Kettenblitzes, Treffer des Pulses (PRD 1, PRD 2)
  - Welle und Aufladen der Barriere (PRD 3)
  - Wurf der Lanze, Stoß und Neubildung der Geister, Legen und Scharfwerden der Mine (PRD 5)
  - Eiswand, Zerspringen, Kältewelle, Kegel, Leuchtfeuer, Stampfring, Glutkugeln, Zündschnur, Lockwellen, Bann (PRD 6)
- Der Wahl-Moment der Berufung nutzt vorläufig „Legendäre Karte“ (PRD 4).
- Neue Töne nur in `audio_config.tres` eintragen.

**Zeichen und Bilder**
- Eigene gezeichnete Zeichen je Talent fehlen (alle sechs neuen Bäume nutzen vorhandene Symbole bzw. Emoji), ebenso eigene Hintergrundmotive je Baum (PRD 6).
- Die Symbole der Elemente sind leer, die Seiten zeigen nur Farbpunkte. ◎ und ✺ kommen aus der Ersatzschrift (PRD 1).
- Keine Porträts der Berufungen, die Zeichen sind im Code gezeichnet. Kein eigener Präge-Effekt der Großen Fassung (PRD 4).
- Am Abgrund hat keine Marke im HUD-Balken. Die Lebensleiste im Fensterkopf für Geisterhaut fehlt (PRD 4).
- Kein eigenes Kampf-Merkmal für die Runenwörter Wintergrab, Gewitterzelle, Herzfeuer und Mahlstrom (PRD 5).
- Für die Schubwelle ist keine eigene Optik gemeldet (in PRD 6, E5 für E7 angekündigt).

**Nicht selbst gesehen**
- Keine der neuen Optiken im echten Gewimmel mit vielen Gegnern.
- Boss-Kampf von Kettenblitz und Pulsschlag (PRD 2) sowie aller vier Zauber aus PRD 5.
- Regeln-Seiten „Schwarzglut und Verderben“ (PRD 3), Enzyklopädie der Berufungen (PRD 4), Regeln-Seite Runen (PRD 2).
- Ergebnis-Bildschirm mit Kills je Zauber (PRD 6).
- Zerspringen der Eiswand (PRD 6).
- Leiste bei 130 % (PRD 5).

**Funktionen ohne Wirkung oder gegen das PRD**
- Eispanzer, Bruchkante und Zeitzünder mit Form (PRD 6, E9, siehe Abschnitt 2, Punkt 17).
- Mit Leuchtfeuer sind drei Glutstrahl-Talente wirkungslos (PRD 6, N10).
- Der Infokasten des Stabs nennt den gebundenen Zauber nicht. Das war nach E12 verschoben und ist dort nicht als erledigt gemeldet (PRD 5, E9).
- „Dungeon-Bosse nie“ bei Eisnagel, Gletscher, Lockrune und Fesselrune gibt es noch nicht. Das muss nachgezogen werden, sobald Dungeon-Bosse kommen (PRD 6).
- Die Infokästen von Runen im Lager listen nur Stufe 1–3 (PRD 3).
- Die Schadenszahl unter Glaskern zeigt den Wert vor dem Zuschlag (PRD 3).

**Leistung**
- Akzeptanzkriterium 7 von PRD 5 (Bildzeit ≤ 10 %) ist nicht abgehakt.
- Lawine + Brandung sind nicht gemessen (PRD 6).
- Im ganzen Passivbaum rund 18 Bilder/s (PRD 4).
- Ohne Geschoss-Grenze rund 17,5 ms je Bild bei 60 Geschossen (PRD 3).

**Dateien an der Grenze** (Zeilen am 05.12. gezählt, öffentliche Funktionen laut NOTES; Grenze 1000 Zeilen bzw. 20 Funktionen)

| Grenze | Datei |
|---|---|
| Zeilen | `dungeon_world.gd` 956, `boss_arena.gd` 959, `item_grid_board.gd` 997, `game_content.gd` 985, `upgrade_strength_texts.gd` 974, `passive_tree_view.gd` 923 |
| öffentliche Funktionen | `passive_tree_view.gd` 20, `PlayerVitals` 20, `FireballFlight` 20, `PlayerSpellcaster` 20, `CharacterRules` 20, `DungeonEnemy` 20, `EmberBeamStartSpell` 19, `pulse_start_spell.gd` 18 |

**Tests nach dem Code** (laut NOTES „Ehrlich“, also nicht vorher rot gesehen)

| PRD | Etappen |
|---|---|
| PRD 1 | E6a |
| PRD 2 | E4, E6–E10 |
| PRD 3 | E5–E8, E10 |
| PRD 4 | E3–E9 |
| PRD 5 | E2–E6, N2, N6 |
| PRD 6 | E3, E9–E12, E13b |

Nicht durch Tests belegt sind unter anderem:
- Meisterschaften Geduld, Zweite Chance, Erfahrungsfluss und Leichter Fuß (nur Regel-Ebene)
- gebundener Kettenblitz mit Form
- gelockter Schatzgoblin
- Kettenzündung der Ring-Minen

**Sonstiges**
- PRD 4: Das Verdecken in der Enzyklopädie achtet nicht auf Wortgrenzen; nur „Blutmagier“ ist abgefangen.
- PRD 3: Einmal erschien „Invalid polygon data, triangulation failed“, danach nicht wieder. Nicht untersucht.
- PRD 2: Kunstwerke mit Treffer- oder Kill-Auslösern wirken weiter nur im Dungeon (bestehendes Verhalten).

---

## 6. Fakten

- **Rote Tests:** Der letzte volle Lauf (`tools/check.ps1` nach PRD 6, E13b) hatte 11 844 Tests: 11 838 grün, 4 riskant/ausstehend, **2 rot**. Beide liegen in `test_reference_builds.gd` und sind seit dem Hirtenstab (30.11.) rot, also schon vor dieser Nacht:
  - `test_the_budget_figure_carries_the_strongest_staff`: Endgear 1378 statt 1490.
  - `test_no_three_runes_in_any_staff_break_the_budget_of_staff_and_runes`: 0,171 > 0,15. NOTES nennt diesen Anteil mal „Talent-Anteil“, mal „Anteil Stab und Runen“; in der Messtabelle hat Endgear Talente 17,1 % und Stab und Runen 13,3 %.
  - Beide warten auf deine Werte für die neuen Stäbe.
- Weitere rote Tests gab es nur zwischendurch, meist Zähl-Tests nach neuen Inhalten. Alle wurden behoben, und der Schlusslauf bestätigt das.
- Die **Budget-Grenzen** 55/18/12/15 % in `balancing_ladder.tres` sind **nicht angefasst** (geprüft mit `git diff main..HEAD`: keine Änderung an `max_share`).
- **Neues zählt nicht zur Stärke:** Alle neuen Quellen haben den Power-Faktor 1 bzw. kein Gewicht. Die Simulation rechnet nur Feuerball und Feuerball-Talente. Die gemessenen Werte der Referenzfiguren sind deshalb unverändert. Das heißt nicht, dass die Neuerungen schwach sind.
- **PLAN.md:** Alle Etappen der sechs PRDs sind abgehakt.
- **Nichts gepusht:** Der Branch `feat/elemente-zustaende` hat keinen Upstream und liegt 262 Commits vor `main`.
- **Einzelne Commits rot:** In PRD 4 und PRD 5 ist ein Logik-Commit allein jeweils rot, weil `.tres` und `.tscn` erst im nächsten Commit kommen (Regel 7). Das ist bei Bisect oder Cherry-Pick wichtig.

## 7. Nachtrag aus der Hauptsitzung (05.12.2026)

- [ ] **Pulsschlag-Optik (PRD 2):** Der Puls-Ring ist recht schmal und das Nachleuchten schwach. Bitte im Dungeon ansehen.
- [ ] **Dein echter Spielstand** (`%APPDATA%\Godot\app_userdata\TheEndboss\savegame.json`) steht schon auf **Schema 34** (zuletzt geschrieben am 05.12.2026, 18:31). Der Passivbaum ist also schon zurückgesetzt. Auf `main` (altes Schema) lädt dieser Stand nicht mehr. Eine Kopie von vor der Umsetzung gibt es nicht, nur `savegame_vor_staebe.json` vom 30.11. Vor einem Wechsel auf `main` deshalb eine Kopie anlegen.
- [ ] Einige Bildpfade in NOTES zeigen auf den Scratchpad der Sitzung (PRD 5 E7/E15). Diese Bilder können gelöscht werden; die von PRD 6 E13 liegen dauerhaft in `%TEMP%\theendboss_screenshots\talente_e13\`.
