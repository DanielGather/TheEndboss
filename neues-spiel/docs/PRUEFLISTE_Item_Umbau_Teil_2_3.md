# Prüfliste Item-Umbau Teil 1 (Nachtrag), Teil 2 und Teil 3 (07.12.2026)

Alles auf `main`, **nicht gepusht** (66 Commits seit der Prüfliste von Teil 1). `tools/check.ps1` nach der
letzten Etappe: 12251 Tests, rot nur die zwei bekannten Stab-Tests in `test_reference_builds.gd`.
Details je Etappe in `docs/migration/NOTES.md` (Abschnitte „Angriffsschaden in Prozent …“, „Item-Umbau
Teil 2, Etappen 1–3 / 4 / 5–6 / 7“, „Item-Umbau Teil 3, Etappen 1–3 / 4–5 / 6–7 / 8“), Haken in `PLAN.md`.
Teil 1 steht weiter in `docs/PRUEFLISTE_Item_Affixe.md`.

**Godot-Editor und Spiel** liefen die ganze Nacht offen: beim Öffnen „neu laden“, keine alten Szenen-Tabs
speichern, das Spiel neu starten.
**Spielstand:** Version 38 (neu: Verderbnis und dritter Affix). Ein Spielstand von Version 37 wird beim
Laden ohne Verlust umgestellt.
**Einstellungen:** Ein Screenshot-Lauf hatte deinen Fenster-Modus auf „Seitenleiste“ gestellt; er ist von
Hand wieder auf „schwebend“ gesetzt. Falls er anders war, bitte in den Einstellungen umstellen.

## 1. Anzeige (Nachtrag Teil 1)

1. Angriffsschaden steht überall in Prozent: Werteübersicht „121,7 %“, Aufschlüsselung „Stab … ·
   Ausrüstung …“, Stab „Angriffsschaden des Stabs: 122,4 % (+20 % Qualität)“, Affixe „+12 % (T1, 12–15)“.
2. Die Affix-Zeile rechnet den Rahmen ein: Handschuhe im Blutrausch-Rahmen „Angriffsschaden +21,7 % (T1,
   18–23 · +5 % Qualität · +15 % Rahmen)“. Stück aus dem Rahmen → Aufschlag verschwindet.
3. Werteübersicht schreibt jetzt Komma („0,05/s“).
4. Die Schadens-Zeile der Fertigkeit („Dungeon 1,22 · Boss 1,22“) bleibt eine Zahl (Schaden je Treffer).
- **Neu (08.12.), breite Tier-Fenster:** Schon in der Krypta Stufe 1 fallen Stücke mit gemischten Tiers
  (T6 57 %, T5 29 %, T4 14 % je Wert, ein Stück kann z. B. T6, T5 und T4 zugleich tragen), im Friedhof
  Stufe 1 T4 bis T1. Die Seite „Beute“ (i der Dungeon-Auswahl) und „Ausrüstung und Affixe“ nennen die
  Chancen je Stufe.

## 2. Teil 2: Schmiede als Werkbank

5. **Essenzen fallen im Dungeon** (Elite mit 10 %, Truhen 1–2, Schatz-Goblin 2), je nach Stufe bessere.
   Einschmelzen gibt die Essenz nach dem **Durchschnitts-Tier** des Stücks (gerundet, ein halbes Tier
   zählt zum schlechteren; Daniel 08.12.), nicht mehr nach Qualität: T6/T6/T4 → T5 → Mittlere Essenz.
6. Schmiede öffnen: links das Stück (hineinziehen oder Rechtsklick im Raster), rechts die Schritte.
   - **Neu würfeln:** Essenz wählen, Tier-Fenster und Chancen je Affix stehen da, Kosten mit Barren
     (Kupfer für Krypta/Warlock, Eisen für Friedhof/Deathknight). Herkunfts-Grenze: Krypta T4, Warlock T3,
     Friedhof und Deathknight T1. „+1 Geschoss“ nur mit Überragender/Glorreicher Essenz.
   - **Sockel hinzufügen:** Geisteressenz 1/2/4/8, höchstens 4, nur Kopf, Schultern, Hals, Ring.
   - **Qualität neu würfeln:** 3 Knochenstaub, Rückfrage ab Meisterwerk; Kunstwerk-Effekt kommt und geht.
   - **Verderben:** 1 Schwarzglut, Rückfrage; fünf Ausgänge (dritter Affix 25, Überladen 20, Umbruch 15,
     Nichts 30, Zerfall 10). Danach nur noch Sockel, Prägen, Einschmelzen, Verkaufen, Anlegen.
   - Schauspiel: alte Zeilen lösen sich in Glut auf, neue setzen sich zusammen; beim Verderben Risse und je
     Ausgang ein eigenes Ende. Klick oder Esc überspringt. Töne vorläufig (vorhandene Dateien, andere Tonhöhe).
7. Verderbte Stücke tragen die Riss-Marke im Raster, „Verderbt“ im Infokasten und im Detail-Fenster.
8. **Knochenstaub** (früher „Knochen“) ist aus dem Laden und fällt nur noch beim Deathknight.
9. Seite **„Schmiede“** im Regeln-Fenster und in der Enzyklopädie (Kapitel „Handwerk“), Begriffe Umschmieden,
   Herkunfts-Grenze, Überladen (Ausrüstung), Zerfall.
10. Dev: Zeile „Werkbank“ im Item-Geber – „Werkbank kostenlos“ und „Verderben: Ausgang erzwingen“.

## 3. Teil 3: Boss-Ressourcen und Unikate

11. **Ressourcen** (in der Erz-Tasche): Höllenfunke (Warlock), Frostsiegel (Deathknight), Gebundene Seele
    (Seelenhirte) – Stufe 1 mit 50 % eine, Stufe 2/3/4 sicher 1/2/3; Verbotene Seite (Archivar) immer 2.
    Stehen in der Beute nach dem Sieg und im „i“ unter „Beute“.
12. Vier neue Werkbank-Schritte in der Farbe ihres Bosses:
    - **Nachglühen** (Höllenfunke): Würfe neu, Affixe und Tiers bleiben.
    - **Festhalten** (Frostsiegel + Essenz + Barren): ein gewählter Affix bleibt.
    - **Übertragen** (Gebundene Seele): Quelle in den zweiten Platz, Affix wandert mit Tier und Wurf, die
      Grenze des Ziels deckelt; die Quelle zerfällt.
    - **Auswählen** (Verbotene Seite): drei Optionen im alten Tier, Seite ist beim Zeigen verbraucht.
13. **Unikate** (orange, mit Glanz): Splitterhandschuhe (+2 Geschosse, Geschoss-Zauber nie kritisch, auch
    gegen „Alles auf Krit“) und Glutträger (+40 % Radius, +25 % Schaden für Flächen und Auren; Preis
    **Selbstbrand** 1,5 % Leben je Sekunde, nie tödlich, an der Barriere vorbei). Glut an der Figur und
    laufende Kante an der Lebensleiste. Warnung vor dem Lauf.
14. Fund nur auf Boss-Stufe 4, 2 % je Sieg, spätestens beim 40. Sieg ohne Fund; eigener Fund-Moment mit
    Licht und Ton. Volles Lager → das Unikat wartet.
15. Unikate lassen sich nicht neu würfeln, verderben oder mit Boss-Ressourcen bearbeiten (Sockel und Qualität
    gehen). Verkaufen und Einschmelzen mit eigener Warnung, „Alles einschmelzen“ überspringt sie.
16. Seite **„Unikate“** (Regeln-Fenster, Enzyklopädie „Handwerk“), Begriffe Unikat, Selbstbrand, Nachglühen,
    Festhalten, Übertragen, Auswählen. In der Enzyklopädie heißt ein nie gefundenes Unikat „???“.
17. Dev: „[Unikat] … ins Lager“, „+10“ je Ressource, Zeile „Pech-Ausgleich“ (39 = nächster Sieg auf Stufe 4
    bringt es sicher).

## 4. Von Claude Code entschieden (bitte bestätigen oder ändern)

- Offene PRD-Fragen F1–F8 (Teil 3) nach „Was gilt, bis du antwortest“: Namen, 2 %/40 Siege, Selbstbrand
  1,5 %, Unikate zählen nicht zur gemessenen Stärke, Mengen der Ressourcen, Quelle zerfällt ganz, nur „nie
  Krit“.
- Garantie: **der 40. Sieg** ohne Fund ist sicher (`guarantee_after = 39`). Wenn der 41. gemeint ist: beide
  Werte in `pity_rules.tres` auf 40.
- Verderben braucht eine Spielstand-Umstellung (PRD sagte „ohne Migration“; die strengen Lesefunktionen
  erlauben kein fehlendes Feld).
- Überladen hebt auch den Grundwert; Zerfall entfernt den Affix ganz (kein leerer Platz).
- Verderbte Ausrüstung zählt mit ihren echten Werten zur gemessenen Stärke.
- Seite „Schmiede“ steht auch im Regeln-Fenster (dein Wunsch vom 24.11. galt der alten Schmiede).
- Auswählen: die drei Optionen liegen nur im Speicher; eine zweite Seite ist gesperrt, solange eine Wahl
  wartet. Wird das Spiel beendet, bleibt der alte Affix (die Seite ist weg).
- Unikat-Akzente: Seltenheit Orange, Splitterhandschuhe Eisblau, Glutträger Glutrot.
- Unikat in der Enzyklopädie: nur der Name ist „???“, Effekt und Preis sind lesbar; im „i“ der
  Boss-Auswahl steht es offen (PRD 5.5).
- Verkaufswert: Splitterhandschuhe 360 Gold, Glutträger 120 Gold.

## 5. Offen / bekannt

- **Töne** der Werkbank, des Verderbens und der Boss-Schritte sind vorläufig (vorhandene Dateien).
- **Seitenleisten-Modus:** Die Schmiede ist mit der Werkbank etwa 930 px breit und deckt das Lager fast zu
  (schwebend gibt es das Problem nicht).
- Bei 1280×720 ist die Ausgangsliste des Verderbens recht dicht, Übertragen passt knapp.
- **Bildzeit:** mit dreimal so vielen Geschossen (Splitterhandschuhe) etwa 15 ms statt 11 ms bei 150
  Gegnern – knapp über 60 Bilder/s.
- `UniqueItemDef.power_damage_factor` ist vorbereitet, wird aber nicht gelesen (Unikate zählen nicht zur
  Stärke).
- Aus Teil 1 weiter offen: Seelenhirte und Archivar haben keine Ausrüstungs-Beute, Lichtsäule beim Fund,
  `PlayerPower` ohne Effekt-Affixe, „davon Stab“ im Fertigkeits-Panel ohne Stab-Qualität.

## 6. Balancing (später, „wenn alles steht“)

- Budget-Grenzen unverändert (55 / 18 / 12 / 15 %), die zwei Stab-Tests rot wie vorher (1466 vs. 1609;
  18,4 % > 15 %).
- Mit 4 Sockeln, Qualitäts-Würfen bis Kunstwerk, Verderben (dritter Affix, Überladen) und den Boss-Schritten
  ist mehr erreichbar, als die Referenzfiguren abbilden – das gehört zur Balancing-Runde.
- Selbstbrand mit Geisterhaut ist billig (die Barriere lädt sich schnell auf) – F4.
