# Bericht – PRD Karten, Builds und Entwicklungen, Phase B

Etappen-Berichte zu `PRD_Karten_Builds_Entwicklungen.md` (Version 1.1), Etappen B2 bis B6. Phase A steht in `BERICHT_Karten_Builds_Phase_A.md`.

## Vorab

- **Auftrag (Daniel, 11.12.2026):** Phase B ab B2 auf demselben Branch `claude/karten-builds-phase-a`. B2 bis B6 laufen ohne Stopp; Entscheidungen treffe ich selbst und nenne sie hier. Am Ende von B6 kommt die Prüfliste, dann Stopp. B7 (EXP-Karten) wartet auf Daniels Entscheidung zum offenen Punkt 1.
- **B1 bleibt vorerst leer:** Daniel hat Phase A noch nicht getestet. Seine Änderungen kommen später als eigene Etappe.
- **Ausgangslage der Tests:** wie am Ende von Phase A, rot nur die 7 bekannten Budget-Tests aus der Schadensrechnung PoE.

## Etappe B2: Zauberkarten und Entwicklungen der fünf Zauber

### Zauberkarten (PRD 9.2)

Je Zauber 4 Zauberkarten (Pool Zauber, gewöhnlich, höchstens 3-mal je Lauf):

| Zauber | Karten |
| --- | --- |
| Pulsschlag | Pulswucht (+12 % erhöhter Schaden), Pulsweite (+10 % AOE-Radius), Pulstakt (−8 % Abklingzeit), Pulsglut (+15 % Zustandsstärke) |
| Frostlanze | Eisspitze (+12 %), Doppellanze (+1 Geschoss), Kältehauch (+12 % Kälte der Lanze), Eisbohrer (+1 Gegner durchschlagen) |
| Glutstrahl | Strahlhitze (+12 %), Fernstrahl (+10 % Reichweite), Vorglühen (heizt 15 % schneller auf), Strahlglut (+15 % Zustandsstärke) |
| Glutgeister | Glutbiss (+12 %), Geisterruf (+1 Glutgeist), Jagdtrieb (Geister greifen 10 % schneller an), Glutleben (Geister leben 15 % länger) |
| Runenmine | Sprengkraft (+12 %), Runenvorrat (+1 Mine gleichzeitig), Scharfmachen (Minen 15 % schneller scharf), Sprengradius (+10 % AOE-Radius) |

Wo es schon einen passenden Effekt gab, nutzt die Karte ihn. Neu ist `SpellCardStatEffect` für
Zustandsstärke, Aufheizen, Zeit bis scharf und Angriffstempo der Geister.

Entscheidungen:
- Zustandsstärke der Zauberkarten zählt in einen eigenen Topf (`card_status_power_percent`), der zur
  Zustandsstärke der Werte addiert wird (wie die Rune der Umwandlung).
- Jagdtrieb nutzt nicht den Geister-Schub der Begleiter-Karten, sondern ein eigenes Feld; sonst
  hätte der Text „Begleiter …“ gelautet.
- Scharfmachen senkt die Zeit bis scharf; sie fällt nie unter 10 % der Config.

### Frostlanze: Eisspiegel, Kältestau, Eisregen

- Eisspiegel (1 Spiegel, 50 %) und Spiegelsaal (3 Spiegel, 50 %): Die Spiegel kreisen nicht, sie
  stehen gleichmäßig verteilt in 44 px um die Figur und werfen auf das Ziel des eigenen Wurfs.
- Kältestau (bis 6, 110 %) und Lanzenwall (bis 12, 130 %): Jeder eigene Wurf wird gesammelt; alle
  4 s fliegen alle gesammelten als **eigene Würfe** (mit Talenten, Blinkfeuer, Seelenernte,
  Relikten) auf die nächsten Ziele, bei weniger Zielen wieder von vorn. Würfe über der Grenze
  verfallen. Ohne Ziel in Reichweite warten sie. Die gesammelten Lanzen schweben sichtbar über der
  Figur.
- Eisregen (jede 3. Lanze, 100 %) und Blizzard (jede): wie Himmelsfeuer, aber auf den kältesten
  Gegner in 450 px. Reihenfolge: zuerst Eingefrorene, dann die meiste Kälte, dann das meiste Leben.
- Obergrenzen: Jeder Spiegel-Wurf ist ein eigener Wurf mit höchstens 15 Lanzen (Eisspeer-Fächer);
  die Spiegel teilen sich die 15 nicht. Eiswände bleiben bei höchstens 3, die älteste schmilzt.
- Die Träger-Marker (Spiegel, gesammelte Lanzen und die späteren Steine, Türme, Horte, Golems)
  zeichnet `SpellCarriersView` aus `SpellCarriersLook.markers`.

### Pulsschlag: Pulsstein, Schrittpuls, Fernpuls

- Pulsstein (bis 3 Steine, je 50 %) und Steinkreis (bis 5, je 50 %, 80 % im Kreis): Alle 5 s kommt
  ein Stein an die Stelle der Figur, der älteste verschwindet über der Höchstzahl. „Im Kreis“ heißt:
  mindestens 3 Steine, und die Figur steht näher an ihrer Mitte als die Steine im Schnitt.
- Schrittpuls und Marschtakt: Die Abklingzeit ist immer doppelt so lang; je 150 px gelaufen ist sie
  sofort um (also kein zweiter Weg, Aderlass, Zauberecho und „jeder n-te Wurf“ zählen wie sonst).
  Die 2 Pulse des Marschtakts nach einem Blink sind eigene Pulse (Taktgefühl, Glutstau zählen),
  aber kein Wurf (kein Auslöser, keine Abklingzeit).
- Fernpuls: Jeder zweite eigene Puls entsteht an der Mitte der größten Gruppe in 400 px (ohne
  Gruppe bei der Figur); er bleibt ein eigener Wurf. Pulsregen: jeder Puls bei dir und ein Träger
  mit 60 % an der Gruppe. Die Gruppe misst sich mit dem Radius des Pulses.
- Träger-Pulse (Steine, Pulsregen) haben die volle Gestalt (Feuerwalze in deine Laufrichtung,
  Implosion mit Mittelschlag am Stein, Zwillingspuls bleibt am Stein), zählen aber nicht für
  Taktgefühl, Dreiklang und Glutstau und verbrauchen kein Blinkfeuer.
- Entscheidung: Der Pulsschlag löst jetzt auch aus, wenn ein Gegner nur im Kreis eines Steins oder
  an der Gruppe des Fernpulses ist; sonst wären die Entwicklungen ohne Gegner bei der Figur stumm.
  Ein eigener Puls bei der Figur ist dann manchmal leer (für Glutstau zählt er wie jeder leere).

### Runenmine: Runenträger, Minenteppich, Leichenrune

- Runenträger (1 Golem, jede 2. Mine) und Pioniertrupp (2 Golems, jede Mine, reihum): Die Golems
  laufen mit 90 px/s zur größten Gruppe (Gruppe so groß wie eine Explosion; bei zwei Golems jeder
  zu einer eigenen). Das Legen wird verlegt, nicht verdoppelt; die Minen zählen zur Höchstzahl.
- Minenteppich: Je 4 Legen werden gesammelt, dann liegen 4 Minen auf einmal in einer Linie in
  Laufrichtung (60 px Abstand) – gleich viele Minen pro Zeit (bei 1,6 s Abklingzeit etwa alle
  6,4 s statt der 5 s im PRD; der Takt hängt an der Abklingzeit, nicht an einem eigenen Zähler).
  Sperrgürtel: nach je 4 Legen zwei Linien aus je 4 Minen links und rechts, je 60 % (also mehr
  Minen als ohne, aber weniger Schaden je Mine). Eine ganze Linie darf über der Höchstzahl liegen.
- Leichenrune (50 %) und Kettenfeld (80 %): Stirbt ein Gegner, den in diesem Bild eine Mine traf,
  liegt an seiner Stelle eine scharfe Mine, höchstens 3 je Sekunde. Wer nur von Leichenrunen
  getroffen wurde, zählt nur mit Kettenfeld. Die neue Mine würfelt ihren Schaden selbst (ohne
  Blinkfeuer), sie zählt nicht zur Höchstzahl und löst keine Folge-Talente aus (Nachbeben,
  Doppelsprung, Zweitzündung).

### Glutstrahl: Glutturm, Hitzestöße, Glutsäule

- Glutturm (höchstens 2) und Turmkette (höchstens 3): Abweichung vom PRD. „Alle 6 s, 5 s lang,
  höchstens 2“ ergibt nie zwei Türme zugleich. Deshalb brennt ein Turm 12 s (Turmkette 18 s),
  sodass bei 6 s Takt wirklich 2 bzw. 3 Türme stehen. Jeder Turm ist ein eigener Glutstrahl mit
  eigener Hitze und der vollen Gestalt (Prisma, Schweißbrenner, Leuchtfeuer), mit 60 %, ohne als
  eigener Wurf zu zählen (kein Aderlass, keine Auslöser je Wurf, kein Blinkfeuer). Die Linien der
  Turmkette (18 px breit) treffen je Takt des Strahls jeden darauf mit 20 % (Teil „Nebenstrahl“ im
  Damage-Meter).
- Hitzestöße (1 s an, 0,5 s aus) und Dauerglut (2 s an, 0,5 s aus): In der Pause geht der eigene
  Strahl aus und zählt auch keine Würfe. Jeder neue Stoß beginnt mit voller Hitze; bei Dauerglut
  bleibt die Hitze in der Pause einfach stehen.
- Glutsäule (alle 3 s, 1 s lang, Umkreis 50, 100 % je Takt) und Säulenfeld (3 Säulen unter
  verschiedenen Gegnern; stirbt ihr Gegner, wandert die Säule mit 120 px/s zum nächsten). Mit
  Leuchtfeuer entsteht die Säule am Gegner, der der Spitze des kreisenden Strahls am nächsten ist
  (der PRD-Zusatz „kreist um das Ziel“ ist nicht eigens gebaut). Die Säule nimmt den Schaden je
  Takt ohne Hitze und ohne Seelenernte.
- Stärke: Zwei Türme, die dauernd stehen, geben grob +120 % Strahlschaden (2 × 60 %), mehr als die
  etwa +50 % nach dem PRD-Wortlaut. Das ist bewusst so, damit „höchstens 2“ überhaupt eintritt;
  Daniel prüft das im Spieltest (sonst: Türme 6 s Takt, 8 s Brenndauer).
- Offen: Hitzestöße mit Leuchtfeuer sind ein reiner Verlust (ein Drittel Pause, keine Hitze, die
  ein Stoß füllen könnte). Die Karte bleibt im Angebot; Daniel entscheidet, ob sie bei Leuchtfeuer
  gesperrt wird.
- Die Strahlen der Türme sind stumm (sonst Zünd- und Weißglut-Geräusch je Turm).

### Glutgeister: Geisterhort, Ansturm, Seelenbindung

- Geisterhort (1 Hort, bis 3 Geister, alle 5 s einer) und Geisterburg (2 Horte, 130 %): Ein
  fester Hort taugt auf der endlosen Karte nicht. Darum entsteht ein neuer Hort an der Figur,
  sobald sie mehr als 400 px von allen Horten weg ist; der älteste weicht. Jeder Hort ist ein
  eigener Glutgeister-Zauber mit fester Zahl Geister und der vollen Gestalt (Schwarm, Koloss,
  Irrlichter, Seelenrufer, Seelenernte), mit eigener Optik; seine Angriffe zählen nicht als Wurf
  (kein Aderlass, keine Heilung). Die Hort-Geister zählen nicht zur Höchstzahl. Mit Koloss wird
  der Hort so zum „kleinen Koloss“ aus dem PRD.
- Ansturm (140 %) und Geistersturm (statt „Sturmangriff“, so heißt schon der Angriff des
  Deathknights): Alle Geister stoßen gemeinsam auf den nächsten Gegner, statt sich die nächsten
  Gegner zu teilen; das gibt mehr Schaden am einen Ziel, aber weniger Breite. Beim Geistersturm
  trifft jeder dritte Ansturm doppelt.
- Seelenbindung (1) und Geisterketten (3): Jede Bindung ist ein eigener Geist (ein eigener
  Glutgeister-Zauber mit einem Geist und voller Gestalt), der von seinem Gegner aus im doppelten
  Takt (`rate_factor` 2) mit 50 % angreift; gebunden wird der Gegner mit dem meisten Leben in
  Reichweite (es gibt keinen Elite-Merker am Ziel; Eliten haben ohnehin das meiste Leben). Die
  Bindung kommt zu den Geistern dazu, sie nimmt keinen weg; deshalb nur 50 % je Stoß.
- Kills der Hort- und Bindungs-Geister zählen nicht für Geisterschwarm, Jagdfieber und Zwielicht
  (die Geister erfahren keine Tode).

### Mechanik-Karten für Kanal, Begleiter und Falle (PRD 7)

| Karte | Seltenheit | Wirkung |
| --- | --- | --- |
| Hitzeschub | selten | Je 0,5 s am selben Ziel +5 % Schaden des Strahls, höchstens +40 % |
| Breiter Strahl | gewöhnlich, 2-mal | Strahl 12 px breit, Gegner auf der Linie nehmen 30 % je Takt (höchstens 3) |
| Strahlteilung | episch | Stirbt das Ziel, trifft der Strahl 1 s lang zusätzlich den nächsten Gegner (100 %) |
| Verstärkung | selten, 2-mal | +1 Begleiter, auch über die Höchstzahl |
| Elementerbe | selten | Begleiter legen ihren Zustand 25 % stärker auf |
| Glutzerfall | selten | Begleiter explodieren beim Erlöschen (Umkreis 60, 80 %) |
| Fallenvorrat | gewöhnlich, 3-mal | +1 Falle gleichzeitig |
| Funkenstrecke | selten | Zündet eine Falle, zünden Fallen im Umkreis 80 mit; mit der Rune Kettenzündung 140 |
| Minenleger | episch | Jeder Blink legt eine Falle am Startpunkt |

Entscheidungen:
- „Aufladung“ aus dem PRD heißt **Hitzeschub**: „Aufladen“ ist schon die Blitz-Wandlung des Mantels, „Hitzestau“ ein Schmiede-Kunstwerk und „Glutstau“ eine Meisterschaft.
- Breiter Strahl nutzt die Linie von Streifglut (Talent); beide zusammen machen die Linie breiter,
  Anteil und Höchstzahl nimmt das Stärkere.
- Glutzerfall nutzt das Erlöschen von Glutbrand (Talent), ohne die Lebenszeit zu kürzen.
- Minenleger verlangt nur „Falle“: Keine Fähigkeit trägt den Tag Bewegung, also wäre die Karte
  mit „Bewegung + Falle“ nie gekommen. Die Mine am Startpunkt ist ein eigener Wurf ohne Aderlass.
- Engführung (Preis der Karte) nimmt jetzt auch einen Begleiter und eine Falle gleichzeitig weg,
  nie unter eins, und kommt auch mit Begleitern oder Fallen ins Angebot.

### Gezielte Karten, die in Phase A fehlten (PRD 5.2)

- Aurenglut (Aura), Geisterkraft (Begleiter), Fallenkunde (Falle), Strahlkraft (Kanal): 4 / 10 / 18
  / 35 % erhöhter Schaden nur für diese Art.
- Präzise Fallen: 6 / 10 / 16 Punkte Krit-Chance für Fallen.
- Glutfokus: 20 / 30 / 50 Punkte Krit-Schaden nur für Strahlen. Dafür kann `CritDamageBonusEffect`
  jetzt auf Tags beschränkt werden (0 = alles wie bisher).
- Taktwerk: 8 / 15 / 25 % kürzere Abklingzeit für Auren und Strahlen (Kennwert Takt).
  `CooldownReductionEffect` kann jetzt ebenso auf Tags beschränkt werden.
- Ausdauer: Jeder Zustand, den du auflegst, hält 10 / 20 / 35 % länger (Kennwert Dauer).
  Entscheidung: Die Karte verlängert nur Zustände (Brand, Kälte, Schock, auch Einfrieren), nicht
  die Dauer von Auren, Fallen oder Böden; diese Dauern hängen an keinem gemeinsamen Wert.

### Nachtrag B2 nach der Gesamtprüfung

- Die Gesamtprüfung fand drei rote Tests außerhalb der bekannten sieben Budget-Tests:
  - „Hitzestau“ war schon der Name eines Schmiede-Kunstwerks. Die Strahl-Karte heißt jetzt
    **Hitzeschub**.
  - Zwei alte Tests prüften noch die Engführung nur mit Geschossen und den alten Preistext. Sie
    prüfen jetzt Geschosse, Begleiter und Fallen.

## Etappe B3: Frost

### Element-Karten, Frostkraft und Sprödbruch (PRD 5.2, 5.3, 8.1)

| Karte | Seltenheit | Wirkung |
| --- | --- | --- |
| Klirrende Kälte | gewöhnlich, 3-mal | Kälte 15 % stärker (Kälteaufbau) |
| Tiefschlaf | selten, 2-mal | Einfrieren hält 0,5 s länger |
| Splittertod | episch | Stirbt ein Eingefrorener, treffen Scherben 3 Gegner im Umkreis 150 mit 40 % des tödlichen Treffers |
| Frostbiss | selten | 20 % erhöhter Schaden gegen Eingefrorene |
| Frostkraft | 4 Seltenheiten | 4 / 10 / 18 / 35 % erhöhter Schaden für Frost-Fähigkeiten |
| Sprödbruch | selten | +50 Punkte Krit-Schaden gegen Eingefrorene |

Entscheidungen:
- Splittertod zählt auch, wenn der tödliche Treffer das Einfrieren selbst beendet (Zersplittern):
  Es gilt der Zustand vor dem Treffer. Die Scherben sind Frost-Treffer und lösen keinen weiteren
  Splittertod aus (wie Kurzschluss). Der Umkreis 150 stand nicht im PRD; er ist wie bei Kurzschluss.
- Frostbiss liegt im Element-Platz (Frost), wie Schwelbrand für Feuer als Bedingung wirkt; er
  ist eine Bedingungs-Regel am Treffer, keine Element-Regel.
- Sprödbruch gilt für jeden kritischen Treffer gegen Eingefrorene, auch für Krits, die eine Karte
  erzwingt (Auftakt).

### Frost-Formen (PRD 11)

- Mantel, Welle und Schauer werden im Frost-Lauf zu **Eismantel**, **Eiswelle** und **Hagelsturm**;
  die Verschmelzungen heißen **Eissturm**, **Gletscherbeben** und **Weltenwinter**, die neun
  Wandlungen wie im PRD (Erstarren, Leichenfrost, Frostpanzer, Frostschub, Eisecho, Frostpuls,
  Eisbrocken, Graupelschauer, Frostkrater). Alle Namen sind frei (Test der eindeutigen Namen).
- Die Sperre aus Phase A ist weg: `RunBuild.get_form_element` gibt das Element des Start-Zaubers
  zurück, `offers_forms` und die beiden Abfragen im Würfeln und bei den Start-Karten (Relikt
  „Vorbestimmung“) sind entfernt. Die Tests dazu prüfen jetzt das Gegenteil.
- Daten: `form_variant_frost.tres` (Texte, Anzeigen, Look, Kartenbilder), eingetragen in
  `form_variants` der Fähigkeiten.
- Optik: `FormElementLook` hat jetzt einen Stil (Blitz oder Frost). Frost zeichnet mit dem neuen
  `IceCrystalDrawing` statt umzufärben: Eiszacken mit kaltem Schein, hellem Kern und Glanzspitze
  drehen sich am Rand von Eismantel und Eissturm, Reif-Sterne blitzen nacheinander auf, die Front
  der Eiswelle ist ein Ring aus Eiszacken, Hagelbrocken (Sechsecke mit Glanzkante) drehen sich im
  Fall und hinterlassen eine Eis-Spur, beim Einschlag springen Scherben weg, im Frostkrater wachsen
  Kristalle. Mit „Blitzen verringern“ glitzert der Reif seltener und blasser. Alle Zahlen im Look.
- Kartenbilder `eiswelle.png`, `eismantel.png`, `hagelsturm.png` aus
  `tools/card_art/generate_card_art.py` (vorläufig, wie die Blitz-Bilder).

Entscheidungen:
- Der Frostkrater (wie das Spannungsfeld) legt keinen Zustand auf: seine Takte zählen wie
  Brandflächen als Takte. Der Text sagt deshalb nur „trifft“.
- Weites Feld nennt im Frost-Lauf Eiswelle, Eismantel, Hagelsturm und Eissturm.
- Die Optik im Spiel habe ich nicht gesehen (die Tests laufen ohne Bild); sie steht auf der
  Prüfliste.

### Nachtrag B3

- Tests der Eis-Zeichnung (Mantel, Sturm, Welle, Hagel mit Schweif, Scherben und Frostkrater) und
  ein Test, dass Splittertod nur beim Tod auslöst und keine Kette bildet.

## Etappe B4: Reaktionen, Wandelkarten, Verschmelzungen

### Wandelkarten (PRD 8.3)

- **Kalte Glut** (Feuer → Frost), **Tauwetter** (Frost → Feuer), **Frostfunke** (Frost → Blitz)
  und **Eisiges Feuer** (Blitz → Frost): nur Daten, der Effekt aus Phase A ist allgemein. Episch,
  40 % Anteil, 40 % Zustandsstärke, eine Wandelkarte je Lauf (gemeinsame Familie).

### Reaktionen (PRD 8.2)

- **Thermoschock** (Feuer + Frost, legendär): Ein Feuertreffer auf einen Eingefrorenen beendet das
  Einfrieren (wie Zersplittern) und trifft ihn und alle Gegner im Umkreis 90 mit 200 % des
  Treffers als Feuer. Auch ohne Tod, deshalb steht die Prüfung vor der Todes-Abfrage in
  `CardElementEffects.on_landed`.
- **Supraleiter** (Frost + Blitz + Kette, legendär): Von einem Eingefrorenen springt die Kette zum
  nächsten Eingefrorenen ohne Reichweitengrenze und ohne Abzug. Feld `superconducts` in
  `ChainShape`; im Boss-Kampf aus.

Entscheidungen:
- „Feuertreffer“ heißt: Element Feuer und kein Brand-Takt. Mit Tauwetter zählt jeder Treffer des
  Start-Zaubers mit, sonst wäre Thermoschock im Frost-Lauf nie auslösbar.
- Die Flächentreffer der Reaktionen lösen keine weitere Reaktion aus (wie Kurzschluss).
- Supraleiter kommt nur mit einer Kette im Build (Tags Frost, Blitz, Kette); ohne Kette wäre die
  Karte leer.
- Thermoschock und Splittertod zeigten zuerst nur Schadenszahlen. Das Bild ist nachgereicht (siehe
  „Nachtrag: Bild für Splittertod und Thermoschock“).

### Verschmelzungen der übrigen Start-Zauber (PRD 9.5)

- **Schockfront** (Pulsschlag + Welle): Jeder eigene Puls schickt einen Puls mit 60 % und voller
  Gestalt 150 px in Laufrichtung (ein Träger, wartet aufs nächste Bild).
- **Dornenmantel** (Frostlanze + Mantel): Jeder Takt, der trifft, schießt eine Lanze mit 60 % auf
  den kältesten Gegner (eingefroren zählt als am kältesten, bei gleicher Kälte der nächste).
- **Sonnenkorona** (Glutstrahl + Mantel): Jeder Takt trifft jeden Getroffenen zusätzlich mit einem
  Strahlentakt (100 % des Strahlschadens, mit Krit und Element, ohne Hitze).
- **Feuerdrachen** (Glutgeister + Schauer): Jeder Einschlag des Schauers trifft alle Gegner im
  Umkreis des Schauers mit 150 % eines Geisterstoßes.
- **Minenwelle** (Runenmine + Welle): Jede Welle legt in 4 Richtungen alle 120 px eine Mine mit
  60 %, so weit die Welle reicht (die Höchstzahl der Minen gilt).
- Wie in A6: Zusatz-Fähigkeit wirkt weiter wie auf Stufe 5 und belegt keinen Platz mehr. Neue
  Felder `spacing_px` und `strength_format` in `SpellFusionEffect`.

Entscheidungen (das PRD sagt je Verschmelzung nur einen Satz):
- „Welle in Laufrichtung“ ist ein Puls des Pulsschlags vor dir, keine Feuerwelle: Verschmelzungen
  werfen den Start-Zauber mit Gestalt.
- Sonnenkorona und Feuerdrachen waren zuerst direkte Treffer ohne eigenes Bild. Das Bild ist
  nachgereicht (siehe „Nachtrag: Bild für Sonnenkorona und Feuerdrachen“).

## Etappe B5: Übrige Wegmarken (PRD 10.2, 10.3, 10.5)

- **Beschwörer** (Pfad, Tags Begleiter und Falle): Verstärkung und Fallenvorrat aus B2 mit je 2.
  Frei nach 500 Kills mit Glutgeistern und Runenmine zusammen: `SPELL_KILLS` darf jetzt mehrere
  Zauber mit Komma nennen, die Kills zählen zusammen (keine neue Art von Meilenstein).
- **Winterherz** (Pfad Frost): Klirrende Kälte mit 100 % und Splittertod mit 5 Zielen, 30 %,
  Umkreis 90 („explodieren in Kälte“: die Scherben sind Frost und kühlen ab). Eine stärkere
  Splittertod-Karte gilt ganz, wie bei Glutseele. Frei nach 500 Kills an Eingefrorenen.
- **Permafrost** (Schlüsselstein Frost): Wer mit Permafrost einfriert, bleibt eingefroren, bis er
  stirbt oder zersplittert (Thermoschock, Talente der Frostlanze). Frei, sobald Winterherz einmal
  gewählt wurde.

Entscheidungen:
- „Elite halb so lang“ lese ich als: Elite frieren so lange ein wie ohne Permafrost, und das ist
  schon die halbe Dauer (`freeze_elite_duration_factor` 0,5). Sie bleiben nicht bis zum Tod.
- „Dungeon-Bosse nie“: Dungeon-Bosse gibt es im Lauf noch nicht als Gegner (nur `BossHook`).
  Sobald sie kommen, muss Permafrost sie ausnehmen (Prüfliste).
- „Sie übernehmen das Element“ (Beschwörer): Begleiter und Fallen sind die Start-Zauber
  Glutgeister und Runenmine und treffen schon mit dem Element der Werte; nichts zu tun.

## Etappe B6: Regeln-Fenster, Enzyklopädie, Prüfliste

- Die Seiten „Zauber und Karten“ und „Wegmarken“ bauen sich aus den Configs: Die neuen
  Entwicklungen, Verschmelzungen, Frost-Formen und Wegmarken stehen ohne neuen Code darauf, die
  neuen Karten auf der Seite der Upgrades. Neu ist nur eine Zeile in den Regeln der Auswahl, die
  die drei Reaktionen mit ihren Elementen nennt, und Tests für Frost-Formen und Reaktionen.
- Prüfliste: `docs/PRUEFLISTE_Karten_Builds_Phase_B.md`.
- Gesamtprüfung: 12 695 Tests, rot nur die 7 bekannten Budget-Tests.

## Nachtrag: Bild für Sonnenkorona und Feuerdrachen (11.12.2026)

Auftrag von Daniel: Beide Verschmelzungen bekommen ein eigenes Bild.

- **Neue Ansicht `SpellFusionView`:** Sie ist ein Kind der Ansicht des Start-Zaubers. So
  verschwindet sie mit ihr, und der `DungeonSpellcaster` braucht kein neues Feld (969 von 1000
  Zeilen).
- **Neuer Look `SpellFusionLook`** an `SpellFusionEffect.look`, mit allen Werten (Regel 8).
- **Sonnenkorona:** Die Figur glüht bei jedem Takt kurz auf, und Strahlen schießen zu jedem
  Getroffenen. Sie nutzen den Shader des Glutstrahls, wachsen in 60 ms bis zum Ziel und sind nach
  200 ms weg. Ein Takt des Mantels dauert 500 ms, die Korona blinkt also und wird kein dauernder
  Stern. Am Ziel stieben Funken. Es gibt höchstens 12 Strahlen, weitere Getroffene bekommen keinen
  eigenen.
- **Feuerdrachen:** Je Einschlag läuft ein Glutring in 260 ms bis an den Rand der Fläche. Ein
  Feuergeist bricht mit Funken aus dem Krater, steigt in 380 ms im Bogen auf und zerstiebt. Es gibt
  höchstens 6 Geister zugleich.
- **Entscheidung:** In der Prüfliste stand „stürzender Geist“. Der Geist steigt jetzt aber auf,
  statt zu stürzen: Der Schaden fällt im Augenblick des Einschlags. Ein Sturz käme erst danach an.
  Ring und Ausbruch zeigen den Treffer genau dann, wenn die Zahlen erscheinen.
- **Licht:** Es kommt aus einem Vorrat von 4 Lichtern. „Blitzen verringern“ dämpft Licht und
  Glühen.
- **Andere Elemente:** Fehlt Feuer, färbt die Zustandsfarbe des Elements beides, zum Beispiel mit
  einer Wandelkarte.
- **Ton:** Neue Töne gibt es keine.
- **Tests:** Ansicht, Look, Zuordnung der Ziele und Welt (Strahlen mit Korona und ohne,
  Feuergeist je Einschlag).

## Nachtrag: Bild für Splittertod und Thermoschock (16.12.2026)

Auftrag von Daniel: Beide Reaktionen bekommen ein eigenes Bild.

- **Domain:** `CardElementEffects` merkt sich je Auslösung einen `CardReactionBurst` (Art, Ort,
  Umkreis, Orte der Ziele). `DungeonWorld` holt sie nach jedem Treffer mit `take_bursts` ab. Es
  warten höchstens 64, weil die Balancing-Simulation sie nie abholt.
- **Neue Ansicht `CardReactionView`** über allen Gegnern, angelegt von `DungeonEnemies`.
- **Neuer Look `CardReactionLook`** an `DungeonAbilitiesConfig.card_reaction_look`, mit allen Werten
  (Regel 8).
- **Splittertod:** Der Eisblock birst in 320 ms mit kaltem Blitz und losen Eiszacken. Je Ziel fliegt
  eine Eisscherbe mit Reifspur in 240 ms zum Getroffenen und zerstiebt dort. Der Schaden fällt schon
  beim Auslösen, die Scherbe kommt also kurz nach der Zahl an. Höchstens 8 zugleich.
- **Thermoschock:** Weißglühender Blitz in der Mitte, die Feuerwalze läuft in 220 ms bis an den Rand
  der Fläche, dazu Eisbrocken, Dampf und Glutfunken. Nach 420 ms ist alles weg. Höchstens 6 zugleich.
- **Licht:** Es kommt aus einem Vorrat von 4 Lichtern. „Blitzen verringern“ dämpft Licht und
  Aufblitzen.
- **Ton:** Neue Töne gibt es keine. Der Thermoschock zeigt weiterhin auch das blaue Zersplittern der
  Frostlanze mit seinem Ton.
- **Tests:** Auslösung in der Domain, Look, Ansicht und Welt (mit Karte und ohne).
- **Angesehen** in Einzelbildern, auch aus dem echten Dungeon. Ein gespielter Lauf steht noch aus.
