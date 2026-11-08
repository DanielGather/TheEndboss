# Patchnotes

## 0.1.6 – 08.11.2026
- Neu: Im Juwelier-Fenster steht unter dem Herstellen-Knopf eines Schmuckstücks eine Kurzzeile mit deinen aktuellen Chancen, zum Beispiel „Meisterwerk 4 % · Kunstwerk 0,1 % · garantiert Meisterwerk in 12“
- Neu: Neben dem Skill-Stand gibt es ein „i“. Ein Klick öffnet ein großes Fenster mit allen Qualitätsstufen (Bonus und Chance für das gewählte Rezept), dem Stand der Meisterwerk-Garantie und allen sechs Kunstwerk-Effekten mit ihren Zahlen
- Neu: Wird ein Schmuckstück Erlesen oder Meisterwerk, blitzt sein Symbol im Juwelier-Fenster in der Farbe der Stufe auf. Ein Kunstwerk öffnet ein eigenes Fenster mit Goldrand, Werten und seinem Effekt samt Erklärung; Klick oder Esc schließt es
- Neu: Kunstwerk-Effekte im aktiven Inventar werden jetzt angezeigt: im Dungeon-Charakterfenster (Tab) als Abschnitt „Kunstwerk-Effekte“ mit Erklärung, im Boss-Kampf als kleine Leiste unten links neben den Spells (Erklärung beim Darüberfahren) und im Regeln-Fenster auf einer eigenen Seite „Kunstwerk-Effekte“. Ein Kunstwerk im Lager zählt nicht. Alle sechs Effekte wirken im aktiven Raster in Dungeon und Boss-Kampf
- Neu: Zwillingsfeuer wirkt im Dungeon und im Boss-Kampf: Jeder 3. Feuerball-Schuss feuert 80 ms später einen zweiten Feuerball hinterher, 8 Grad versetzt und mit eigenem Schadens- und Krit-Wurf. Er heilt nur zu 30 % mit Lebensraub und zählt nie als Fehlschuss
- Neu: Glutkern wirkt im Dungeon und im Boss-Kampf: Jeder 10. Feuerball sieht größer und heller aus und explodiert beim Einschlag mit dem Schaden des Treffers (ohne Krit). Im Dungeon trifft die Explosion alle Gegner im Radius 90, im Boss-Kampf gibt sie Zusatzschaden, wenn der Boss im Radius ist. Lebensraub daraus zählt zu 30 %
- Neu: Funkenschild wirkt im Dungeon und im Boss-Kampf: Du startest mit 5 Ladungen, jeder Treffer, der dir Schaden machen würde, verbraucht eine Ladung statt Leben. Danach bist du 0,4 s unverwundbar, damit ein Schwarm nicht alle Ladungen auf einmal verbraucht. Im Boss-Kampf zeigt die Leiste unten links die übrigen Ladungen
- Neu: Phönixfeder wirkt im Dungeon und im Boss-Kampf: Einmal pro Lauf überlebst du tödlichen Schaden mit 30 % Leben, bist 2 s unverwundbar, und eine Feuer-Explosion im Radius 150 trifft Gegner (im Boss-Kampf den Boss, wenn er im Radius ist) mit dem doppelten Angriffsschaden. Im Dungeon greift sie vor der Phönixasche, beide zusammen beleben dich zweimal. Im Boss-Kampf zeigt die Leiste die verbrauchte Feder abgeblendet
- Neu: Krit-Glut wirkt im Dungeon und im Boss-Kampf: Jeder kritische Treffer verkürzt die laufenden Abklingzeiten um 150 ms (im Dungeon aller Fähigkeiten, im Boss-Kampf von Feuerball und Blink), höchstens alle 100 ms
- Neu: Schmelzpunkt wirkt im Dungeon und im Boss-Kampf: Jeder Treffer auf dasselbe Ziel erhöht den Schaden aller deiner Fähigkeiten auf dieses Ziel um 3 %, bis zu 10 Stapel (+30 %). Die Stapel verfallen, wenn das Ziel 3 s nicht getroffen wird

## 0.1.5 – 08.11.2026
- Neu: Der Juwelier stellt jetzt Schmuck her. Der Kupferring (ab Level 1, 2 Kupferbarren) gibt +1,5 % Krit-Chance, die Kupferkette (ab Level 3, 3 Kupferbarren, belegt 1 x 2 Felder) +5 % Krit-Schaden und der Kupfer-Siegelring (ab Level 8, 4 Kupferbarren) +1 % Krit-Chance und +3 % Krit-Schaden. Schmuck landet im Lager, lässt sich ins aktive Raster legen, drehen, verbessern und zerstören; Ringe in einer Fassung bekommen den Rahmenbonus
- Neu: Im Juwelier-Fenster gibt es die Gruppe „Schmuck“ vor den Rahmen. Bei Schmuck zeigt die Detailansicht seine Werte statt der Formvorschau
- Geändert: Rahmen werden jetzt mit dem Juwelier-Level freigeschaltet: Level 1 Fassung, Schiene, Stab und Kupferner Keilrahmen, Level 2 Winkel und Achteck, Level 3 Doppelfassung und Zickzack, Level 4 T-Stück und Stiefel, Level 5 Kreuz und Riegel, Level 7 Schräge Doppelfassung und Kristall, Level 9 Dreifachfassung und Treppe, Level 11 Säulenrahmen und Brust und Ring, Level 13 Blitz. In jeder Gruppe sind die Rezepte nach Level sortiert
- Geändert: Rahmen kosten und geben mehr XP nach Größe: klein 10 Kupferbarren und 25 XP, mehrfach 15 Kupferbarren und 35 XP, groß 20 Kupferbarren und 60 XP. Der Kupferne Keilrahmen kostet damit nur noch 20 statt 30 Kupferbarren
- Geändert: Der Juwelier hat eine neue XP-Kurve ohne Knick bei Level 9 auf 10; Level 13 ist nach 2.400 XP erreicht. Bei bestehenden Spielständen bleibt das Level, bis du das nächste Mal etwas herstellst, dann wird es aus deinen XP neu berechnet
- Neu: Schaltet ein Level-up des Juweliers neue Rezepte frei, nennt die Meldung sie („Neu: Kreuz, Riegel“)
- Neu: Schmuck aus dem Juwelier bekommt beim Herstellen eine Qualität: Normal, Gut (+5 % auf alle Werte), Erlesen (+10 %), Meisterwerk (+20 %) oder Kunstwerk (+30 %, sehr selten: 0,1 %). Die Chancen steigen, je weiter dein Juwelier-Level über dem Level des Rezepts liegt (am höchsten 10 Level darüber). Wer 30 Mal hintereinander kein Meisterwerk hergestellt hat, bekommt beim nächsten Mal garantiert mindestens ein Meisterwerk. Rahmen haben keine Qualität
- Neu: Die Qualität ist überall zu sehen: als farbiger Rand im Inventar (Gut grün, Erlesen blau, Meisterwerk violett, Kunstwerk gold mit Glanz), im Infokasten mit Name, Stufe und Bonus, im Fenster nach dem Rechtsklick auf ein Item und in der Meldung nach dem Herstellen. Die Qualität wirkt auf alle Werte des Items und rechnet mit Verbesserungen und Rahmen zusammen
- Neu: Ein Kunstwerk bekommt außerdem einen zufälligen Effekt (Zwillingsfeuer, Glutkern, Funkenschild, Krit-Glut, Phönixfeder oder Schmelzpunkt), der mit Erklärung angezeigt wird. Die Effekte wirken noch nicht im Spiel, sie folgen in einem späteren Update
- Geändert: Der Spielstand hat eine neue Version, damit er die Qualität der Items speichern kann. Alte Spielstände laden weiter, alle bisherigen Items sind Normal
- Neu: Items im Inventar lassen sich zerstören. Rechtsklick auf ein Item (im aktiven Raster oder im Lager) wählt es, im Fenster daneben gibt es den Knopf „Zerstören“. Nach einer Rückfrage („Ja, zerstören“ oder „Abbrechen“) ist das Item samt seiner Verbesserungsstufe weg; Material kommt nicht zurück
- Behoben: Beim Level-up erscheint derselbe Wert (zum Beispiel Glühende Macht) nie mehr zweimal, auch nicht in verschiedenen Seltenheiten
- Neu: Beim Level-up lassen sich die Karten neu würfeln (Knopf unter den Karten oder Taste R, 5 Mal pro Lauf)
- Neu: Zwei neue Upgrade-Karten für den Dungeon: „Scharfes Auge“ (+3 / +5 / +8 / +15 % Krit-Chance) und „Tödliche Wucht“ (+10 / +15 / +25 / +40 % Krit-Schaden) in Normal, Selten, Episch und Legendär
- Neu: Im Dungeon öffnet Tab ein Charakterfenster mit allen Werten des Laufs: Leben, Regeneration, Lebensraub, Schaden mit Plus-Schaden, Krit-Chance, Krit-Schaden, Abklingzeit, Tempo, AOE-Radius, Aufsammelradius und was die gewählten Upgrades sonst bringen. Der Lauf ist dabei angehalten; Tab oder Esc schließt es
- Neu: Der Feuersturm zeigt, wie viel mehr Schaden Gegner im Wirbel nehmen (Fähigkeiten-Leiste und Regeln-Fenster)

## 0.1.4 – 06.11.2026
- Behoben: Die Boss-Seite ragte über den Bildschirm hinaus. In der Boss-Auswahl stehen Name und Versuche/Siege jetzt übereinander, daneben der Knopf „Kampf beginnen“, und die Loot-Spalte ist schmaler (die langen Debug-Knöpfe darunter brechen um), damit die Seite in den Bildschirm passt
- Geändert: Die komplette Oberfläche ist neu gestaltet, ohne dass sich Funktionen ändern. Tieferer, ruhigerer Hintergrund, weich abgesetzte Panels und Kacheln mit feinen Rändern und größeren Rundungen, ein frisches Smaragdgrün als Akzentfarbe, Knöpfe mit klaren Zuständen (Hover, gedrückt, deaktiviert) und ein sichtbarer Fokusring für die Tastaturbedienung. Die Navigation links ist zurückhaltend, der aktive Eintrag ist getönt und hat einen Akzentrand. Tooltips, Dialoge und das Regeln-Fenster haben Schatten, die Raster im Inventar passen farblich dazu

## 0.1.3 – 03.11.2026
- Behoben: Die Profil-Ansicht ragte über den Bildschirm hinaus. Die Beschriftungen der Account-Stats brechen jetzt um, damit Profil und Seitenspalte nebeneinander passen
- Behoben: Das Juwelier-Fenster ragte bei manchen Rahmen (zum Beispiel Kupferner Keilrahmen, Schräge Doppelfassung) über den Bildschirm hinaus. Lange Rahmennamen brechen jetzt um, die Rezeptliste scrollt in einem eigenen Bereich, und die Seitenspalte ist im Juwelier-Fenster ausgeblendet, damit die Breite reicht
- Neu: 18 neue Rahmen für den Juwelier: Kristall, Treppe, Blitz, Riegel, Säulenrahmen (Groß), Fassung, Schiene, Winkel, Achteck, Stiefel, Stab, T-Stück, Zickzack, Kreuz, Doppelfassung (Klein) sowie Dreifachfassung, Schräge Doppelfassung und Brust und Ring (Mehrfach). Jeder kostet 10 Kupferbarren, gibt 15 XP und hat dieselben Boni wie der Keilrahmen (+10 %, bei vollem Rahmen +20 %). Das Juwelier-Fenster zeigt die Rahmen nach Groß, Klein und Mehrfach sortiert
- Geändert: Das Verbessern-Fenster zeigt die Werte des gewählten Items auch auf der höchsten Stufe (und bei Items ohne Stufen) unter „Aktuelle Werte“, nicht mehr nur die der nächsten Stufe
- Neu: Rahmen im Inventar. Die Bonusfelder eines Rahmens sind leicht getönt (mit dünnem Rand, auch unter Items), am Rahmen steht der Füllstand („6 / 9“, bei vollem Rahmen „9 / 9 ✓“), und ein voller Rahmen leuchtet sanft. Beim Ziehen leuchten die Bonusfelder grün, auf denen ein Item komplett läge; beim Ziehen eines Rahmens siehst du seine Bonusfelder. Im Lager sind Rahmen gedämpft. Die Infokästen nennen die Boni und den Stand des Rahmens, Items im Rahmen zeigen „Kupferner Keilrahmen: +10 %“ und ihre Werte samt Bonus
- Neu: Juwelier. Der neue Beruf stellt Rahmen her; der Kupferne Keilrahmen kostet 30 Kupferbarren (15 XP) und landet im Lager. Items, die komplett in den Bonusfeldern eines Rahmens liegen, bekommen +10 % auf alle Werte, bei vollem Rahmen +20 %. Rahmen wirken nur im aktiven Raster, und die Werteübersicht zeigt den Rahmenbonus als eigene Quelle. Das aktive Raster ist jetzt 8 x 6 groß
- Neu: Items lassen sich beim Ziehen im Inventar mit F spiegeln (links und rechts vertauscht), zusätzlich zum Drehen mit R. Die Spiegelung bleibt nach dem Ablegen und beim Neustart erhalten. Der Hinweis unter den Rastern nennt beide Tasten
- Geändert: Die Anzeige „Welle N“ oben links im Dungeon ist weg, weil es keine durchgezählten Wellen mehr gibt. Hinweise bei Wellen mit Namen (zum Beispiel „Horde!“) erscheinen weiter
- Neu: Modifikatoren zum Zuschalten. In der Dungeon-Leiste stehen neben den Stufen Schalter („Gebündelte Magie“, „Schwarm“, „Zerbrechlich“), mit denen du den Lauf freiwillig schwerer machst. Dafür fallen mehr Items: Schwarm +25 %, Zerbrechlich +20 %, Gebündelte Magie +15 %, bei mehreren zusammengezählt. EXP bleibt gleich. Die Leiste zeigt die gewählten Modifikatoren und den Beute-Bonus, „Wiederholen“ und „Nächste Stufe“ behalten die Wahl, und die Dungeon-Regeln erklären sie. Die Wahl gilt, solange das Dungeon-Fenster offen ist
- Behoben: Magier (Kultisten) und Schützen kommen in der Krypta jetzt wirklich vor. Sie waren für den Director zu teuer und wurden fast nie gekauft (Kosten jetzt je 2)
- Neu: Schaden, AOE-Radius und Bewegungsgeschwindigkeit sind jetzt Karten in vier Seltenheiten, die beim Level-up zufällig erscheinen: Normal (+2 %), Selten (+5 %), Episch (+9 %) und Legendär (+20 %, selten, mit Glanz). Die Karten „Glühende Macht“, „Weite Flammen“ und die neue „Schnelle Füße“ haben kein Limit pro Lauf. Die neue Seltenheit Episch hat eine violette Farbe
- Geändert: Der Infokasten des Feuersturms zeigt jetzt Aura-Schaden, Puls-Schaden und den Radius des Pulses
- Behoben: Der Feuersturm ist nach der Verschmelzung nicht mehr kleiner als Flammenmantel und Feuerwelle vorher. Er übernimmt den größeren der beiden AOE-Radien mit allen Boni
- Geändert: Der Feuersturm macht doppelt so viel Schaden (Wirbel und Puls)
- Geändert: Flammenmantel und Feuerwelle sehen jetzt zum Feuersturm passend aus. Der Mantel ist eine Feuerfläche mit drehendem Ring, kreisenden Flammen und Glut nach innen (statt eines grünen Kreises). Die Feuerwelle ist eine Flammenwelle, die von dir nach außen läuft: ein durchgehendes Flammenband mit Partikeln, ohne Lücken
- Geändert: Elite-Affixe: „Explosiv“ hat den dreifachen Radius (270 statt 90) und doppelten Schaden (30), „Teilend“ macht den Elite noch größer (um 40 % statt 20 %), die Kopien haben mehr Leben (120 % statt 40 %) und sind größer (0,9 statt 0,7), „Teleportierend“ landet näher am Spieler (150 statt 250)
- Neu: Der Infokasten jeder Fähigkeit sagt jetzt, womit man sie verbessert. Die Dungeon-Regeln (Esc, „Dungeon-Regeln“) sind ein eigenes Menü mit linker Leiste: Überblick, Fähigkeiten, Upgrades, Werte, Gegner, Elite-Gegner, Affixe und Beute. Das Fenster füllt fast den ganzen Bildschirm, hat einen undurchsichtigen Hintergrund, und lange Texte brechen um, statt über den Rand zu laufen. Bei den Werten (Schaden, AOE-Radius, ...) erklärt ein „i“, welche Fähigkeiten betroffen sind und was den Wert erhöht; die Upgrades zeigen ihre Beschreibung mit der Farbe ihrer Seltenheit, jeder Gegner eine eigene Karte mit Leben, Schaden, Lauftempo und EXP, die Elites ihre Stärke
- Geändert: Einheitliche Begriffe bei Größen: „AOE-Radius“ (Feuerwelle, Flammenmantel, Meteorschauer, Feuersturm; ersetzt „Fläche“ und „Radius“), „Aufsammelradius“ (EXP-Orbs) und „Explosionsradius“ (Feuerball). „Weite Flammen“ und die Texte der Fähigkeiten nutzen diese Begriffe
- Geändert: Level-ups kommen ab Level 10 schneller, die EXP-Kurve steigt flacher an. Bei jedem Level-up gibt es jetzt 4 statt 3 Karten zur Auswahl
- Geändert: Hinweise im Dungeon (Wellen, Horden, Endlos-Modus) erscheinen jetzt groß in der Bildschirmmitte statt klein am oberen Rand
- Geändert: Die Krypta hat weniger feste Wellen. In den ersten 3 Minuten kommt keine, danach je eine Horde mit 100 Skeletten bei 3:30 und bei 4:15
- Neu: Unten rechts im Spiel gibt es einen Knopf „Patchnotes“, der alle Patchnotes öffnet
- Geändert: Die Krypta wird jetzt von einem Director gesteuert: Er kauft laufend Gegner aus einem Pool (Skelette, Schützen, Magier), mit der Zeit werden es mehr. Dazu kommen feste Ereignisse (zum Beispiel „Horde!“ bei 2 Minuten). Der Lauf endet nach 5 Minuten
- Neu: Dungeon-Stufen. Vor dem Lauf wählst du eine Stufe; jede geschaffte Stufe schaltet die nächste frei. Höhere Stufen haben stärkere Gegner
- Neu: Der Start-Bildschirm des Dungeons zeigt deine Stärke, die empfohlene Stärke der Stufe und eine Bewertung (Sehr schwer, Schwer, Angemessen, Leicht). Nach einem Lauf gibt es „Nächste Stufe“
- Neu: Elite-Gegner. Sie sind größer, haben einen farbigen Ring und mehr Leben, Schaden und EXP. Dazu gibt es Affixe: Explosiv (explodiert beim Tod nach einer sichtbaren Warnung), Flink, Geschützt (Schild), Teilend (zerfällt in zwei kleinere Gegner) und Teleportierend
- Geändert: Elite-Gegner sind jetzt deutlich größer (75 % statt 35 %), mit dem Affix Teilend noch etwas mehr. Die kleineren Kopien nach der Teilung behalten den Ring des Elites, damit man sie weiter erkennt
- Neu: Am Ende einer geschafften Stufe kannst du „Endlos weiterspielen“. Dann wird es mit jeder Minute schwieriger, bis du fällst; die Stufe zählt als geschafft
- Geändert: Das Dungeon-Fenster ist neu gestaltet. „Dungeon“ in der Navigation öffnet rechts eine lange Leiste je Dungeon mit Name, Fortschritt, der Reihe der Stufen zum Anklicken (die nächsten gesperrt zur Vorschau), deiner Stärke gegen die Empfehlung und „Dungeon betreten“. Der Lauf beginnt sofort
- Neu: Unten links gibt es einen Knopf „Beenden“, der das Spiel schließt
- Geändert: Ein neuer Charakter beginnt ohne Items (vorher lagen Eisenhut, Kupferhandschuhe und Kupferstiefel im Lager)
- Behoben: Das Fenster war höher als der Bildschirm, sodass der Titel oben und der Patchnotes-Knopf unten abgeschnitten waren. Die rechte Spalte (Loot) scrollt jetzt selbst
- Geändert: Level-up-Upgrades haben Grenzen: Die Abklingzeit sinkt im Lauf nicht unter 25 % und es gibt höchstens 8 zusätzliche Projektile
- Neu: Level-up-Karten haben eine Seltenheit (Gewöhnlich, Selten, Episch, Legendär) mit eigener Farbe und Glanz. Sie zeigen die Stufe des Upgrades, fliegen kurz ein und lassen sich auch mit den Zifferntasten wählen. Pech wird ausgeglichen: Nach mehreren Level-ups ohne seltene Karte steigt die Chance darauf
- Neu: Viele neue Upgrades mit mehreren Stufen, zum Beispiel Mehrfachschuss, Schnellzauber, Glühende Macht, Breite Flammen, Magnetismus, Feuermantel, Feuerwelle und Glutherz. Eine Leiste unten zeigt, was du in diesem Lauf gewählt hast
- Neu: Funkenseelen (Funken, die Gegner suchen), Phönixasche (einmal wiederbeleben) und die Verschmelzung Feuersturm aus Feuermantel und Feuerwelle auf der höchsten Stufe, mit Kamerawackeln
- Neu: Magier belegen dich mit Geisterbrand: Du wirst für kurze Zeit schlechter geheilt. Ein Kreis im Bild und die Farbe der Figur zeigen es
- Geändert: Im Dungeon zählt Ausrüstung bei manchen Werten nur zur Hälfte (Regeneration, Tempo, Lebensraub, Abklingzeit); das Lebensraub-Heilen hat ein Limit je Sekunde. Pro Dungeon und Stufe lässt sich die Gewichtung ändern
- Neu: An jeder Dungeon-Leiste gibt es ein „i“ mit allen Regeln, Werten, Gegnern, Elite-Affixen und der Beute. Mit Klick bleibt die Info angepinnt, im Pausenmenü ist sie auch da

## 0.1.2 – 01.11.2026
- Neu: Patchnotes im Spiel. Nach einem Update erscheinen die Neuerungen einmal automatisch, ein Klick auf die Versionsnummer oben rechts zeigt sie jederzeit wieder
- Neu: Die Lebensbalken im Boss-Kampf sind dicker und zeigen das Leben als Zahl (bei dir und beim Boss)
- Neu: Lebensraub zeigt im Boss-Kampf eine grüne Heilzahl über deiner Figur
- Neu: Die Auswahl beim Level-up im Dungeon besteht aus drei großen Kacheln nebeneinander. Farben zeigen, ob ein Upgrade eine neue Fähigkeit, eine Verbesserung oder nur Werte bringt, und wie oft es noch wählbar ist
- Neu: Am unteren Rand des Dungeons zeigt eine kleine Leiste deine Fähigkeiten mit ihrer Abklingzeit. Fährst du mit der Maus darüber, siehst du Schaden, Abklingzeit, Radius und weitere Werte, auch im Pausenmenü
- Geändert: „Schnellere Zauber“ verkürzt jetzt die Abklingzeit aller Fähigkeiten, nicht nur die des Feuerballs
- Geändert: Prozentwerte im Charakterfenster zeigen eine Nachkommastelle, zum Beispiel 7,2 %
- Geändert: Im Dungeon kommen deutlich mehr Gegner und höchstens 5000 gleichzeitig
- Geändert: Der Hinweis zur Pause-Taste unten im Dungeon ist weg

## 0.1.1 – 01.11.2026
- Geändert: Nur die Versionsnummer wurde angehoben, das Spiel ist sonst unverändert

## 0.1.0 – 01.11.2026
- Erste Testversion
