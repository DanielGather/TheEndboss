# Konzept – Crafting-Qualität (Vorstufe für ein PRD)

**Stand:** 07.11.2026 · Konzept v2 (ersetzt die Qualitäts-Teile aus `KONZEPT_Talente_Meisterschaft.md` und `PRD_Talente_Meisterschaft_Qualitaet.md`)
**Reihenfolge:** erst `PRD_Juwelier_v2_Schmuck_Freischaltung.md` umsetzen, dann dieses Konzept als eigenes PRD.
**Alle Zahlen sind Startwerte** und kommen in eine Config-Resource (`.tres`), nicht in den Code.

## Entscheidungen (Daniel, 07.11.2026)

- **5 Qualitätsstufen** inkl. Normal (bestätigt): Normal → Gut → Erlesen → Meisterwerk → Kunstwerk.
- **Mitleids-Zähler für Meisterwerk:** nach **30 Herstellungen** ohne mindestens Meisterwerk ist die nächste garantiert mindestens Meisterwerk (der Wurf auf Kunstwerk findet trotzdem statt). Zähler pro Beruf, im Spielstand gespeichert, Schwelle in der Config einstellbar; Meisterwerk oder Kunstwerk setzt ihn auf 0. Anzeige am Rezept: „Garantiert Meisterwerk in X Herstellungen“.
- **Kunstwerk** ist das Höchste: **0,1 % Chance**, fest, **kein Mitleids-Zähler**. Bekommt zusätzlich einen Sondereffekt (noch offen).
- **Meisterwerk:** 3–5 % Chance.
- Qualität gilt für hergestellte Ausrüstung aus Schmiede und Juwelier (Schmuck). Rahmen haben keine Qualität.
- **Umsetzung zuerst nur im Juwelier (Schmuck).** Die Schmiede bekommt Qualität und Kunstwerk-Effekte später.
- **Kunstwerk-Effekt:** wird beim Herstellen zufällig aus einem Pool gezogen und an der Instanz gespeichert. Gleicher Effekt stapelt nicht.
- **Infobox im Juwelier (Pflicht):** zeigt alle Qualitätsstufen mit Bonus und den **aktuellen Chancen** für das gewählte Rezept, den Mitleids-Zähler und **alle möglichen Kunstwerk-Effekte mit Erklärung**. Texte kommen aus der Config (wie beim Regeln-Fenster, Regel 12).
- Gewählte Effekte für den Pool (07.11.): **Zwillingsfeuer** (Feuerball wird doppelt geschossen), **Glutkern** (jeder 10. Feuerball explodiert), **Funkenschild** (absorbiert 5–10 Treffer, soll sich mächtig anfühlen), **Krit-Glut** (Krits verkürzen Abklingzeiten kurz). Weitere Ideen siehe Abschnitt „Ideen-Pool“.

## Startwerte (Vorschlag)

| Stufe | Farbe | Bonus auf alle Werte des Items | Chance (Start → max.) |
|---|---|---|---|
| Normal | Grau | ±0 % | Rest |
| Gut | Grün | +5 % | 25 % → 30 % |
| Erlesen | Blau | +10 % | 10 % → 15 % |
| Meisterwerk | Violett | +20 % | 3 % → 5 % |
| Kunstwerk | Gold + Glanz | +30 % + Sondereffekt | 0,1 % (fest) |

- Die Chance steigt von „Start“ bis „max.“ mit dem Abstand **Berufslevel − Rezept-Level** (z. B. voll bei +10 Level). Bei Kunstwerk steigt sie nicht.
- Gewürfelt wird von oben nach unten: Kunstwerk, Meisterwerk, Erlesen, Gut, sonst Normal.
- Zum Vergleich: Upgrade-Stufen geben +5 % je Schritt, ein Rahmen +10 % (voll +20 %).

## Technik (Andockpunkte im Code)

- Qualität gehört zur **Instanz** (wie `item_upgrades` im Spielstand), gespeichert je `instance_id`. Zerstören entfernt sie mit.
- Gewürfelt wird in `apply_smithing_craft` / `apply_jewelcrafting_craft` mit `RandomNumberGenerator` als Parameter (Regel 5).
- Wirkt als eigener Faktor in `CharacterStats` / `ActiveItem`: Basiswert × Qualität × Upgrade × Rahmen.
- Neue Schema-Version des Spielstands; alte Items = Normal.
- Anzeige: Name mit Qualität („Kupferring (Meisterwerk)“), Randfarbe im Raster, Tooltip mit Bonus. Herstell-Moment: Aufblitzen ab Erlesen, eigenes Pop-up mit Sound bei Kunstwerk.

## Offen

- Endgültiger Start-Pool und Zahlen je Effekt (Ideen-Pool unten).

## Ideen-Pool Kunstwerk-Effekte (Feuer-Thema, wirken in Dungeon und Boss)
**Mit vorhandenen Mechaniken machbar:**
- Zwillingsfeuer, Glutkern, Funkenschild, Krit-Glut (gewählt, s. o.)
- **Phönixfeder:** einmal pro Lauf/Kampf beim Tod mit 30 % Leben wiederbeleben (Phönixasche gibt es schon im Dungeon)
- **Ascheregen:** alle X Sekunden schlägt ein kleiner Meteor beim nächsten Gegner ein (Meteorschauer vorhanden)
- **Überhitzung:** alle 30 s für 5 s deutlich kürzere Abklingzeiten
- **Schmelzpunkt:** Treffer auf dasselbe Ziel erhöhen den Schaden stapelnd (z. B. +3 % je Treffer, max. 10) – stark gegen Bosse und Elites
**Braucht neue Mechanik:**
- **Brandmal:** Krits setzen Ziele in Brand (Schaden über Zeit) – braucht einen Brand-Status
- **Glutspur:** beim Laufen bleibt brennender Boden zurück (Gefahrenzonen-Logik gibt es schon beim Warlock)
- **Flammenherz:** Treffer/Kills laden eine Leiste; voll = Feuer-Nova um den Spieler
- **Feuerschweif:** der Feuerball zieht eine kurze brennende Spur hinter sich
- **Hitzewelle:** Blink löst am Start- und Zielpunkt eine Explosion aus (nur wo es Blink gibt)

Talente erhöhen später die Chancen (nicht Teil dieses PRDs).

## Boss-Beute (entschieden 07.11.2026)
- Boss-Items bekommen **keine Qualität**.
- Sie werden später über ein **eigenes Verbesserungs-System** stärker (z. B. separates Crafting oder spezielle Ressourcen zum Farmen). Eigenes Konzept, nicht Teil des Qualitäts-PRDs.
