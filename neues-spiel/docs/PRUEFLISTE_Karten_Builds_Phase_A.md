# Prüfliste Karten, Builds und Entwicklungen – Phase A (08.12.2026)

Branch `claude/karten-builds-phase-a` (gepusht, nicht in `main` gemergt). Etappen A0 bis A8 aus
`docs/PRD_Karten_Builds_Entwicklungen.md` sind umgesetzt; Details, Abweichungen und offene Punkte je
Etappe in `docs/BERICHT_Karten_Builds_Phase_A.md`. Danach ist Stopp: Phase B beginnt erst nach deinem
Test.

**Tests:** `tools/check.ps1` nach A8: 12 566 Tests, rot nur die 7 bekannten Budget-Tests aus der Schadensrechnung
PoE (`test_the_real_content_keeps_its_budget`, „fifteen percent“, „strongest build“, „strongest
staff“, „no three runes“, „between twelve and fifteen“, „budget line“). Die Grenzen sind unverändert
(Regel 13). `test_only_legendary_offers_only_legendary_cards_or_fillers` im Dev-Panel ist
zufallsabhängig und war schon vor Phase A wackelig.

**Godot-Editor:** Falls er offen war, bei der Frage „neu laden“ zustimmen.

**Dev-Schalter (F7, nur Debug-Build):** „Alle Wegmarken freischalten“, „Level setzen“ (Zahl, dann
Knopf; überspringt die Wahl je Level, fällige Wegmarken und ein Level-up folgen) und „Zauberrang +1“.
Damit erreichst du jede Wegmarke und jede Entwicklung in wenigen Sekunden.

## 1. Auswahl beim Level-up (A1 bis A3)

1. Kettenblitz-Lauf: keine reine Feuer-Karte (z. B. Langer Brand), „Geladene Macht“ und „Weites Feld“
   statt „Glühende Macht“ und „Weite Flammen“. Feuerball-Lauf umgekehrt.
2. Plätze: eine Karte zum Start-Zauber (Zauberkarte oder seine Art), eine zum Element, der Rest frei.
3. Resonanz: Nach zwei Kettenkarten kommen Kettenkarten spürbar öfter (× 1,5, höchstens × 2).
4. Neue Karten: Werte-Karten (Feuerkraft, Sturmkraft, Geschosswucht, Kettenstärke, Präzise …),
   Mechanik-Karten (Mehrfachschuss, Bohrschuss, Prellschuss, Spürsinn, Prallsplitter, Weiterleitung,
   Fernsprung, Gabelung, Kettenwucht, Rückkopplung, Zweite Schicht, Vergeltung, Zähe Luft, Bebenecho,
   Wirbelsog), Element-Karten (Langer Brand, Flugfeuer, Aschenexplosion, Starkstrom, Kurzschluss,
   Stromfluss), Bedingungs-Karten und „mehr“-Karten (Engführung, Gläserne Macht, Reinheit).
5. Kartentexte sagen „erhöhter“ bzw. „mehr“ Schaden; alles „mehr“ zusammen höchstens × 3.
6. Passivbaum: Der Sammler gibt Lauftempo statt Aufsammelradius.

## 2. Zauberrang und Entwicklungen (A4, A6)

7. Jede Zauberkarte hebt den Zauberrang; die Fähigkeitsleiste zeigt 5 Punkte, ab Rang 5 grüner, ab 10
   goldener Rahmen. Abkürzung: F7 → „Zauberrang +1“.
8. Rang 5: Das nächste Level-up bietet die drei Entwicklungen an, mit Ablehnen-Knopf, ohne neu würfeln
   und verbannen. Ablehnen → im Lauf nie wieder.
9. Rang 10: Vollendung der gewählten Entwicklung, daneben die Verschmelzung, sobald Welle (Feuerball →
   Glutring) bzw. Mantel (Kettenblitz → Gewitterkrone) Stufe 5 hat. Wandelst du Welle oder Mantel
   vorher, warnt die Wandlungs-Karte.
10. **Je Talent-Form × Entwicklung einmal ansehen** (Form im Talentbaum wählen, dann im Lauf über F7 auf
    Rang 5):
    - Feuerball: Sonnenfeuer, Splitterglut, Glutsamen × Feuerkranz, Salvenfeuer, Himmelsfeuer
      (9 Kombinationen), danach je die Vollendung (Sonnensystem, Trommelfeuer, Feuerregen).
    - Kettenblitz: Wanderfunke, Donnerkeil, Gewitterwand × Blitzkugel, Dauerentladung, Leiterbahn
      (9 Kombinationen), danach je die Vollendung (Plasmakugeln, Sturmgewitter, Kaskade).
11. Wandelkarten Glühender Draht (Feuer) und Brennender Sturm (Blitz): zweiter Zustand mit 40 %.
    Plasma (legendär) nur mit Feuer und Blitz im Build.

## 3. Blitz-Formen (A5)

12. Kettenblitz-Lauf: Donnerwelle, Statikfeld und Gewitterwolke statt Feuerwelle, Flammenmantel und
    Meteorschauer; Schock statt Brand, eigene Optik. Ihre Wandlungen und Verschmelzungen tragen
    Blitz-Namen.
13. **Neu in A8:** Die Karten der Blitz-Formen haben eigene Bilder (Donnerwelle, Statikfeld,
    Gewitterwolke) statt der Flammen-Bilder. Die Bilder sind vorläufig (prozedural erzeugt,
    `tools/card_art/generate_card_art.py`); gefallen sie dir nicht, nehmen wir den neutralen Rahmen
    oder deine eigenen Bilder.

## 4. Wegmarken (A7)

14. Level 10, 20, 30, 40, 50: kurze Zeitlupe, dann das Wegmarken-Fenster mit goldenem Rahmen und drei
    Karten, ohne Ablehnen. Pfeiltasten, Enter, Zifferntasten 1–6. Danach das Level-up dieses Levels.
15. Level 10 Pfade, Level 20 Schlüsselsteine, ab 30 Pakte. Gesperrte Optionen kommen nicht; passen zu
    wenige, füllt Vielseitigkeit auf. F7 → „Alle Wegmarken freischalten“, dann „Level setzen“.
16. Pfade: Sturmschütze, Kettenmeister, Hüter (still stehen → Mantel doppelt so groß), Glutseele,
    Sturmseele. Ein Pfad wirkt nur auf Fähigkeiten seiner Art.
17. Schlüsselsteine: Avatar, Gewitterherz (lange Ketten, je Sprung schwächer), Kritischer Fokus (keine
    Krits, dafür mehr Schaden; nicht mit einer Krit-Rune im Stab), Zauberbund (zweiter Schritt: Zauber
    einer anderen Fertigkeits-Rune wählen; er zaubert mit 60 % mit).
18. Pakte: Opfer (zweiter Schritt: Karte aufgeben, dann Karte auf legendär heben), Erzwungene
    Verschmelzung (zweiter Schritt), Lebenspakt (Heilung halbiert, Belohnungen voll), Krönung.
19. Gewählte Wegmarken stehen im Schadensmesser (mit Stufe 0) und wirken im Werte-Fenster.
20. Ergebnisfenster nach dem Lauf: „Neue Wegmarken-Option freigeschaltet: …“, wenn ein Meilenstein
    erreicht wurde (z. B. 1000 Kills mit dem Kettenblitz → Kettenmeister).
21. **Neu in A8:** Die Wegmarken-Karten haben je Art ein eigenes Bild (Pfad, Schlüsselstein, Pakt),
    ebenfalls vorläufig.
22. Ton der Wegmarke: vorläufig der Level-up-Ton, tiefer.

## 5. Regeln-Fenster und Enzyklopädie (A8)

23. Esc → Dungeon-Regeln: neue Seiten „Zauber und Karten“ (Auswahl mit Plätzen und Resonanz,
    erhöhter und mehr Schaden mit der Grenze, Zauberrang, je Start-Zauber Entwicklungen, Vollendungen
    und Verschmelzungen, Formen im Element Blitz) und „Wegmarken“ (Regeln, jede Option mit
    Freischaltung).
24. Enzyklopädie, Kapitel „Fähigkeiten“: dieselben Seiten. Eine noch gesperrte Wegmarken-Option heißt
    dort „???“; Wirkung und Bedingung bleiben lesbar. Nach F7 → „Alle Wegmarken freischalten“ stehen
    die Namen da.

## 6. Bewusst anders oder offen (bitte entscheiden, wenn es dich stört)

- Relikt „Vorbestimmung: Feuermantel“ und die Laufstatistik „Meteor-Schaden“ sagen auch im
  Blitz-Lauf Feuer. Die Symbole der Formen behalten ihre Form, nur die Farbe wechselt.
- Glutring, Gewitterkrone, Plasma und Glühender Draht haben keine eigene neue Optik (sie nutzen
  Feuerbälle, Kettenblitz, Lauffeuer-Flamme und den normalen Schock).
- Glutring und Gewitterkrone werfen je Richtung bzw. Takt einen ganzen Wurf: mit Zwillingsschuss mehr
  als 8 Feuerbälle.
- Der Zauberbund-Zauber zaubert ohne Talente, Runen, Karten und Zauberrang; sein Element zählt für
  Reaktionen, nicht für Kartennamen. Seine Beschreibung nennt „60 %“ als festen Text.
- Hüter wirkt nur auf Auren, heute also nur auf Mantel und Statikfeld.
- Kritischer Fokus nimmt bei Welle, Mantel, Schauer und Feuersturm die Krit-Chance der Figur.
- Der Hinweis im Wegmarken-Fenster nennt nur ← →; ↑ ↓ wechseln bei mehreren Reihen die Reihe.
- Das Wegmarken-Fenster hat keinen Enzyklopädie-Knopf (wie das Level-up-Fenster im Lauf); die Seite
  steht im Regeln-Fenster (Esc).
- Ton und Kartenbilder sind vorläufig.
- Offene Punkte aus dem PRD (13): Bonus-EXP, aktive Fähigkeiten 4 → 3, Liste der Wegmarken-Level.
