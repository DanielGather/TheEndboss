# Prüfliste Item-Umbau Teil 1 (PRD_Item_Affixe, 06./07.12.2026)

Alles auf `main`, **nicht gepusht**. Teil 1 ist umgesetzt (Etappen 0–11 samt Abbau des Herstellens,
Verbesserns, Veredelns und der Stations-Level). `tools/check.ps1`: rot nur die zwei bekannten Stab-Tests in
`test_reference_builds.gd` (siehe 4.). Details je Schritt in `docs/migration/NOTES.md` (Abschnitte
„Item-Umbau Teil 1 …“, „Abbau 1–3“, „Inhalts-Tausch“, „Etappe 10: Anzeige“, „Etappe 11“), Haken in
`docs/migration/PLAN.md`.

**Godot-Editor:** War während der Arbeit offen. Beim Öffnen „neu laden“ wählen und **keine offenen
Szenen-Tabs speichern** (das Verbessern-Fenster heißt jetzt `item_detail_panel.tscn`; ein alter Tab
`upgrade_panel.tscn` würde die gelöschte Datei wieder anlegen).

**Spielstand:** Version 37. Spielstände von Version 35/36 (die letzten Tage) werden beim Laden umgestellt;
ältere laden nicht mehr („Neu anfangen“). Ein Spielstand der Version 36 aus der Zeit **vor** dem
Inhalts-Tausch, in dem noch Kupfer- oder Eisenteile liegen, wird abgelehnt – dann neu anfangen.

## 1. Im Spiel prüfen

### Neue Figur und Beute im Dungeon
1. Neu anfangen, Krypta Stufe 1: Die ersten zwei Toten lassen je ein einfaches Teil fallen (Handschuhe
   mit Angriffsschaden, Brustpanzer mit Leben). Danach fällt Ausrüstung selten: Truhen, Elite,
   Schatz-Goblin, normale Gegner sehr selten.
2. Gefundene Teile liegen am Boden und **leuchten in der Qualitätsfarbe** (Normal leuchtet nicht). Ist
   das Leuchten im echten Dungeon gut zu sehen, nicht zu stark? Mit „Bewegung reduzieren“ pulsiert es
   nicht.
3. Laufende: Die Beuteliste nennt jedes Stück mit Qualität, Tiers und Sockeln.
4. Lager voll: Funde warten; über dem Lager steht „N Funde warten auf Platz“ mit Knopf zum Ablegen.

### Infokasten, Detail-Fenster, Charakter
5. Drüberfahren über ein Stück: Name in Qualitätsfarbe, oben der Grundwert, darunter zwei Affixe.
   Jede Zeile: **Wert, der wirkt** (mit Qualität), dahinter „(T2, 30–39 · +20 % Qualität)“; bei Normal
   ohne Aufschlag. Effekt-Affixe als Satz („+11,4 % Frostschaden …“). Tier-Vermerk in Rosa, kräftig (T1)
   bis gedämpft (T6) – lesbar?
6. Rechtsklick auf ein Stück: Detail-Fenster mit denselben Zeilen und Einschmelzen, Verkaufen,
   Zerstören. Es gibt kein „Verbessern“ und keine „+N“-Marke mehr.
7. Stab: Infokasten „Angriffsschaden des Stabs: 1,22 (+20 % Qualität)“; der Schaden in der
   Werteübersicht steigt mit der Qualität.
8. Charakter-Fenster: Block **„Weitere Boni“** mit allen Effekt-Affixen der angelegten Stücke,
   zusammengezählt. Stück ins Lager → Zeile verschwindet.

### Boss
9. Warlock und Deathknight: Die Beute-Karten zeigen die gewürfelten Werte des angebotenen Stücks; das
   gewählte Stück liegt genau so im Lager. „i“ der Boss-Auswahl, Seite „Beute“: Pools und Tier-Fenster
   der gewählten Stufe.

### Stationen
10. Schmiede: nur noch Fächer (Werkbank fürs Umschmieden folgt in Teil 2). Juwelier: nur Rahmen, alle
    frei. Schmelzofen: Eisen schmelzen erst nach Krypta Stufe 1, Mithril gesperrt; nirgends Level oder
    XP, kein Gesamtlevel in der Seitenleiste.

### Regeln-Fenster, Enzyklopädie, Dev
11. Regeln-Fenster (Esc) und Enzyklopädie (Kapitel „Handwerk“): Seite **„Ausrüstung und Affixe“** –
    Aufbau, Tiers, Bereiche je Affix, Pools je Teil, Tiers je Dungeon-Stufe und Boss, Qualität und
    Sockel. Ist sie zu dicht? Bei 1280×720 reicht die rechte Spalte bis an die Bildlaufleiste.
12. Begriffe mit „i“: Grundwert, Affix, Tier, Wurf, Qualität.
13. Dungeon-Fenster, Reiter „Beute“: Abschnitt „Ausrüstung“ mit Fundchancen und Tiers der Stufe.
14. Dev (Debug-Build): Item-Geber hat ein Formular „Stück mit gewählten Werten“ (Teil, Grundwert,
    Affixe, Tiers, Würfe, Qualität, Sockel). Im Dungeon-Dev-Panel „Ausrüstung geben“ lässt einen Fund
    fallen.

## 2. Von Claude Code entschieden (bitte bestätigen oder ändern)

- **Infokasten-Zeile** (von dir am 07.12. so gewollt): Endwert vorne, in der Klammer Tier, Bereich des
  Wurfs und Aufschlag. Rahmenbonus **nicht** eingerechnet (eigene Zeile).
- **Qualität skaliert** Grundwert, Charakterwert- und Effekt-Affixe, nicht Stückzahl-Affixe („+1
  Geschoss“ bleibt 1). Seit 07.12. auch den Stabschaden.
- **Leuchten:** ab Gut; Radius 50, Stärke 0,75 (Normal leuchtet nicht).
- **Tier-Farben:** eine Rosa-Reihe, weil Grau/Grün/Blau/Violett/Gold die Qualitäten tragen.
- **Juwelier stellt nur Rahmen her** (ein Schmuck-Rezept ergäbe ein Stück ohne Affixe).
- **Einschmelzen** von Ausrüstung gibt eine Essenz nach **Qualität** des Stücks (PRD 4.10 sagt: nach bestem
  Tier – noch nicht angepasst).
- **Profil-Kachel** heißt „Stücke hergestellt“, der Laden-Bereich „Materialien“.
- **Dev-Formular** prüft nicht, ob ein Stückzahl-Affix auf Stufe 1 schon fallen könnte (alles probierbar).

## 3. Offen / bekannt

- **Angriffsschaden-Anzeige:** Der Wert ist ein Faktor, deshalb „Angriffsschaden +0,03 (T6, 0,03–0,08)“ im
  Infokasten und „1.03“ in der Werteübersicht. Lesbarer wäre „+3 %“ – soll ich das umstellen (beide Stellen)?
- **Werteübersicht** schreibt Dezimalpunkt („199.8“), die neuen Zeilen Komma.
- **Knochen und Geisteressenz** fallen weiter, Knochen wird im Laden verkauft, beide haben zurzeit keine
  Verwendung (Teil 2 gibt ihnen Aufgaben; Knochenstaub aus dem Laden nehmen – deine Entscheidung vom 06.12.,
  noch nicht umgesetzt).
- **Seelenhirte und Archivar** haben keine Ausrüstungs-Beute (keine Quelle) – gewollt?
- **Sockel-Regeltext** beim Prägen (`socket_rule_format`, „ab Meisterwerk …“) beschreibt noch die alte Regel.
- **Effekt-Affixe in der gemessenen Stärke:** `PlayerPower` und Simulation zählen nur Charakterwert-Affixe.
- **Nicht gebaut aus PRD 4.7:** Lichtsäule ab Erlesen und eigener Kunstwerk-Ton beim Fund.
- **Tote Reste:** drei stumme Sound-IDs, Kategorie `ITEM_UPGRADES` ohne Seite, einige alte Kommentare zu
  `SmithingCraft`.

## 4. Balancing (später, „wenn alles steht“)

Budget-Grenzen unverändert (55 / 18 / 12 / 15 %). Rot seit vor dem Umbau, durch den Umbau leicht
verschoben:
- `test_the_budget_figure_carries_the_strongest_staff`: Budget-Figur 1466 (stärkster Stab der Suche
  1609); vor dem Umbau 1378/1535.
- `test_no_three_runes_in_any_staff_break_the_budget_of_staff_and_runes`: höchster Anteil Stab + Runen
  18,4 % (Grenze 15 %), durch die Stab-Qualität von 17,1 % gestiegen.
- Referenzfiguren mit gewürfelten Werten: Endgear-Anteil Ausrüstung 50,9 %; DPS etwas niedriger, EHP
  höher als vorher (NOTES „Inhalts-Tausch“).

## 5. Weiter

Als Nächstes Teil 2 (`PRD_Item_Umschmieden.md`: Schmiede als Werkbank, Essenzen zum Neuwürfeln), dann Teil 3
(`PRD_Boss_Ressourcen_Unikate.md`).
