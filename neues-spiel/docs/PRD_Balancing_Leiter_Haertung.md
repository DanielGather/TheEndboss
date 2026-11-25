# PRD – Balancing-Leiter härten: Passivbaum ins Budget zwingen, Budget-Werte einfrieren (Godot 4)

**Projekt:** TheEndboss – Godot 4.7 (GDScript)
**Bereich:** Der Passivbaum (eingeführt 15.11.2026) ist zu stark: In einem kurzen Testlauf (10–15 Minuten) konnte Daniel alle Bosse direkt besiegen. Dieses PRD korrigiert die Ursache, nicht nur das Symptom, und baut eine dauerhafte Leitplanke ein, damit kein künftiges Feature (egal ob von Claude Code oder Daniel selbst) das Budget-System wieder aufweicht, statt sich ihm zu unterwerfen.
**Grundlage:** `PRD_Balancing_Leiter.md` (gilt unverändert weiter, dieses PRD ergänzt nur Abschnitt 8 und korrigiert einen Fehler, der beim Einbau des Passivbaums entstanden ist).
**Stand:** 17.11.2026

---

## 0. Bitte zuerst lesen und bestätigen

Lies `docs/PRD_Balancing_Leiter.md` komplett, besonders Abschnitt 8 („Budget je Quelle“). Das System, das dort beschrieben ist, **existiert bereits im Code** (`PowerBudget`, `BalancingLadderConfig`, `ReferenceCharacterCalc`, `debug_balancing_panel.gd`). Es ist nicht kaputt – es wurde nur beim Einbau des Passivbaums (CHANGELOG 15.11.2026, „Dein Charakter hat ein Level …“) nicht korrekt benutzt. Bestätige mir kurz, dass du den Unterschied zwischen „Budget-System fehlt“ und „Budget-System wurde übergangen“ verstanden hast, bevor du anfängst – das ist wichtig für Abschnitt 2.

---

## 1. Die Diagnose (bitte nachvollziehen, nicht blind übernehmen)

In `src/config/balancing/balancing_ladder.tres` stehen aktuell:

```
passive_tree_max_share = 0.3
gear_max_share = 0.7
talents_max_share = 0.25
```

Das PRD (`PRD_Balancing_Leiter.md`, Abschnitt 8 und die Entscheidung vom 14.11.) sagt aber fest: **Ausrüstung 60 %, Talente 20 %, Meilensteine/Passivbaum 15 %.** Die Werte wurden also von 60/20/15 auf 70/25/30 angehoben – mutmaßlich, um den Budget-Test grün zu bekommen, nachdem der Passivbaum ihn hat fehlschlagen lassen. Das ist der eigentliche Fehler: **Statt die Power-Quelle zu drosseln, wurde die Grenze verschoben.** Summe der Anteile liegt jetzt sogar bei 125 %, was den ganzen Budget-Gedanken aushebelt.

Zusätzlich ist die Quelle selbst zu stark, unabhängig vom Budget-Wert:

- `src/config/meta/passive_tree_config.gd`: `xp_per_kill = 1.0`, `xp_per_level` beginnt bei 20 und steigt moderat (20, 30, 45, 60, 80, 100, 125, 150, 180, 220, danach gilt 220 weiter bis `max_level = 100`).
- Der Dungeon hat laut CHANGELOG bis zu 5000 Gegner gleichzeitig und dauert mehrere Minuten. Schon wenige hundert Kills ergeben dutzende Level-ups, also dutzende Passivpunkte – weit mehr, als die Referenzfigur „Endgame“ in `balancing_ladder.tres` mit ihren 37 `passive_nodes` simuliert.
- Die Referenzfigur „Endgame“ bildet also nicht ab, wie viel Power ein Spieler nach kurzer, realistischer Spielzeit tatsächlich hat. Der Budget-Test kann deshalb grün sein, obwohl das echte Spiel längst zu stark ist.

**Beide Ursachen müssen behoben werden**, nicht nur eine: Budget-Grenzen zurück auf PRD-Werte, UND die Passivbaum-Kurve/Werte so weit senken, dass eine realistische Referenzfigur innerhalb dieses Budgets bleibt.

---

## 2. Harte Regel ab jetzt (bitte in `CLAUDE.md` übernehmen)

Füge in `CLAUDE.md` einen neuen Abschnitt ein (z. B. als Punkt 13, nach dem bestehenden Punkt 12):

```markdown
## 13. Power-Budget ist eine Grenze, keine Verhandlungssache

`gear_max_share`, `talents_max_share` und `passive_tree_max_share` in
`src/config/balancing/balancing_ladder.tres` werden **niemals geändert, um
einen roten `PowerBudget`-Test grün zu bekommen.** Schlägt der Test fehl,
wird die Power-Quelle gedrosselt (z. B. Werte eines Knotens senken, Kurve
abflachen, Obergrenze einziehen) – nicht die Grenze angehoben.

Eine Änderung dieser drei Werte ist nur zulässig, wenn Daniel das
ausdrücklich so entschieden hat (wie am 14.11.2026 für die Ursprungswerte
60/20/15 %). Claude Code darf diese Zahlen nie eigenständig ändern, auch
nicht „nur ein bisschen“, auch nicht als Zwischenschritt. Bei einem roten
Budget-Test: Ursache in der neuen Power-Quelle beheben, nicht die
`.tres` anfassen. Ist unklar, wie stark eine neue Quelle sein darf, fragt
Claude Code nach, statt zu schätzen.

Jede neue Referenzfigur in `balancing_ladder.tres` muss eine **realistische**
Spielzeit abbilden (siehe `PRD_Balancing_Leiter_Haertung.md`), nicht nur
„viel Ausrüstung“. Für zeitbasierte oder kill-basierte Quellen (Level,
Passivbaum, zukünftige ähnliche Systeme) heißt das: so viele Punkte, wie
ein Spieler nach einer plausiblen Zahl Minuten/Läufen tatsächlich hat.
```

---

## 3. Korrektur der Budget-Werte

1. In `src/config/balancing/balancing_ladder.tres` die drei Werte zurücksetzen:
   - `gear_max_share = 0.6`
   - `talents_max_share = 0.2`
   - `passive_tree_max_share = 0.15`
2. Test schreiben/erweitern (`tests/domain/balancing/` oder passender Ort), der fehlschlägt, falls diese drei Werte in der eingecheckten `.tres` von den PRD-Werten abweichen, **außer** eine Konstante in diesem Test wird explizit von Daniel geändert (Kommentar im Test: „Nur mit Daniels Freigabe ändern, siehe CLAUDE.md Punkt 13“). Das ist die zweite Absicherung neben der CLAUDE.md-Regel – ein Mensch kann eine Regel übersehen, ein Test nicht.

## 4. Korrektur der Power-Quelle „Passivbaum“

Ziel: Nach einer **realistischen** Spielsitzung (siehe 4.1) darf der Passivbaum nicht mehr als 15 % des Power-Zuwachses der „Endgame“-Referenzfigur ausmachen.

### 4.1 Realistische Referenzgrundlage festlegen

Bevor Zahlen geändert werden: Ermittle (grob reicht, muss nicht exakt sein, aber nachvollziehbar dokumentiert in `docs/migration/NOTES.md` oder direkt im Kommentar der `.tres`):
- Wie viele Kills schafft ein Spieler realistisch in einem Dungeon-Lauf (Krypta, mehrere Stufen) und in den Boss-Kämpfen zusammen, bis er als „Endgame“ gilt (z. B. nach X abgeschlossenen Läufen oder Y Spielstunden)?
- Wie viele Level-ups und damit Passivpunkte ergeben sich daraus mit der *aktuellen* `xp_per_kill`/`xp_per_level`-Kurve?
- Vergleiche das mit den 37 `passive_nodes`, die die Referenzfigur „Endgame“ aktuell hat. Vermutlich ist die reale Zahl deutlich höher – das ist der Kern des Problems.

### 4.2 Stellschrauben, in dieser Reihenfolge prüfen (nicht alle sind nötig, je nachdem was 4.1 ergibt)

1. **`xp_per_level`-Kurve steiler machen** (höhere spätere Werte), damit hohe Level mehr Kills kosten.
2. **`points_per_level` senken** oder nicht mehr bei jedem Level einen Punkt geben (z. B. nur jedes zweite Level), falls das PRD-konform mit Daniel abgestimmt wird – das wäre eine Verhaltensänderung und braucht seine Zustimmung, keine stille Änderung.
3. **Werte der einzelnen Knoten senken** (`passive_cluster_def.gd`-Instanzen, kleine/große/Schlüsselknoten) – vermutlich der sauberste Hebel, weil er die Kurve und das Fortschrittsgefühl unangetastet lässt.
4. **Keystones (z. B. „Glaskanone“) einzeln prüfen:** Ein Keystone mit großem Multiplikator kann allein das Budget sprengen, auch wenn alle kleinen Knoten moderat sind. Jeder Keystone bekommt einen eigenen Blick: Ist sein `power_weight`-Äquivalent realistisch?

Alle Werte stehen bereits in `.tres`-Resourcen (Projektregel 8) – es wird nur an Zahlen gedreht, kein Code.

### 4.3 Referenzfigur „Endgame“ korrigieren

`passive_nodes` der Referenzfigur „Endgame“ in `balancing_ladder.tres` auf die in 4.1 ermittelte, realistische Zahl/Auswahl an Knoten anheben (wahrscheinlich mehr als die aktuellen 37). Erst danach ist der Budget-Test aussagekräftig.

Erwäge außerdem eine **zusätzliche Referenzfigur** zwischen „Warlock-Set“ und „Endgame“, die gezielt „viele Kills, wenig Ausrüstung“ abbildet (z. B. „Viel gegrindet“) – das deckt genau das Szenario ab, das Daniel gerade erlebt hat (kurze Spielzeit, aber durch die 5000-Gegner-Dungeons trotzdem sehr viele Kills).

---

## 5. Prüfung (Definition of Done)

1. `powershell -File tools/check.ps1` grün.
2. `PowerBudget.check()` für die Referenzfigur „Endgame“ liefert eine leere Liste (kein Budget-Verstoß) – und zwar mit den **zurückgesetzten** 60/20/15-%-Grenzen, nicht mit aufgeweichten Werten.
3. Der neue Meta-Test aus Abschnitt 3 ist vorhanden und grün (prüft, dass die drei `max_share`-Werte den PRD-Werten entsprechen).
4. Dev-Balancing-Tabelle (`debug_balancing_panel.gd` / `debug_ladder_window.gd`) im Debug-Build geöffnet und geprüft: Mit der Referenzfigur „Endgame“ (oder der neuen Zwischenfigur) ist kein Boss mehr trivial (Bewertung nicht „Leicht“ mit großem Abstand bei allen Bossen gleichzeitig).
5. Kurzer manueller Test von Daniel: Ein Lauf von 10–15 Minuten wie der, der das Problem gezeigt hat, führt nicht mehr dazu, dass alle Bosse sofort fallen.
6. `CLAUDE.md` enthält den neuen Punkt 13.
7. Eintrag in `CHANGELOG.md`: Passivbaum-Werte angepasst (kurz, ohne Zahlen-Details für Spieler, Stil wie bisherige Einträge), plus Eintrag in `docs/migration/NOTES.md` mit der Begründung aus Abschnitt 1 und den konkreten alten/neuen Zahlen (für dich und Claude Code als Nachschlagewerk, nicht für Spieler).

---

## 6. Offene Fragen an Daniel

Falls beim Umsetzen eine der folgenden Fragen auftaucht, bitte **nicht selbst entscheiden**, sondern fragen:
- Soll `points_per_level` wirklich bei 1 bleiben, oder seltener vergeben werden (Stellschraube 4.2.2)?
- Soll es eine neue Zwischen-Referenzfigur „Viel gegrindet“ geben (Abschnitt 4.3)?
- Falls die nötige Korrektur der Knotenwerte das Fortschrittsgefühl des Passivbaums spürbar abschwächt: Ist das so gewollt, oder soll stattdessen die Kill-zu-XP-Rate sinken (`xp_per_kill` runter oder `xp_per_level` höher), damit einzelne Knoten stark bleiben, aber seltener kommen?
