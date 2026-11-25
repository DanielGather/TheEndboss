# PRD: Einschmelzen von Ausrüstung

Stand: 22.11.2026. Status: alle Etappen fertig (22.11.2026), wartet auf Daniels Spieltest.

## 1. Problem

Wer ein bestimmtes Berufslevel, ein Meisterwerk oder ein Kunstwerk will, muss sehr oft herstellen. Dabei
entsteht viel Ausrüstung, die niemand braucht. Heute kann man sie nur **zerstören**, und dafür gibt es
nichts zurück. Jedes Herstellen, das kein Treffer war, fühlt sich deshalb wie verlorene Zeit an.

## 2. Ziel

- Überflüssige Ausrüstung hat einen Wert: Sie bringt einen Teil des Materials zurück und eine neue
  Währung, die **Schmelzessenz**.
- Die Essenz bringt einen dem Ziel näher: In der Schmiede ist sie ein Zusatz mit besseren Qualitätschancen.
- Aufräumen geht schnell: Viele Stücke lassen sich auf einmal einschmelzen.
- Herstellen wird **nicht** gratis: Es kommt immer weniger zurück, als das Stück gekostet hat.

## 3. Regeln

### 3.1 Was man zurückbekommt

Je eingeschmolzenem Stück (Daniel, 22.11.2026):

| Teil | Regel | Wert |
|---|---|---|
| Barren | Anteil der Barren aus dem Rezept, das das Stück herstellt, je Zutat **gerundet** | 20 % (`ingot_refund_share`) |
| Berufs-XP | Anteil der XP des Rezepts, im Beruf des Rezepts (Schmieden oder Juwelier) | 20 % (`xp_refund_share`) |
| Essenz | **eine** Essenz, deren Größe von der Qualität abhängt | Normal und Gut: kleine, Erlesen: mittlere, Meisterwerk: große, Kunstwerk: prächtige |

- Die sechs Essenzen (klein bis glorreich) und was sie tun, stehen in `PRD_Essenzen.md`. Dieses PRD legt
  nur die Items an, weil das Einschmelzen sie erzeugt.
- Ein Stück **ohne Rezept** (Boss-Beute, Dungeon-Beute) gibt nur die Essenz.
- Upgrade-Stufen werden **nicht** erstattet. Das Fenster sagt das vor dem Einschmelzen.
- Beispiel: Eisenhelm (3 Eisenbarren, 48 XP), Qualität Gut → 1 Eisenbarren (0,6 gerundet), 1 kleine
  Essenz, 10 Schmiede-XP (9,6 gerundet).

### 3.2 Was sich einschmelzen lässt

- Nur **Ausrüstung** (`GridEquipmentItemDef`), auch Rahmen und Schmuck. Relikte, Material, Taschen und
  Stationen nicht.
- Ein einzelnes Stück darf in jedem Container liegen (wie beim Zerstören). Beim Massen-Einschmelzen
  (3.4) nur Stücke aus Lager und Taschen, nie aus dem aktiven Raster.
- Geprägte Relikte in den Sockeln gehen verloren (Warnung wie beim Zerstören).
- Barren, Essenz und XP kommen in Taschen und Lager (wie Beute). Passt nicht alles hinein, wird
  **nichts** eingeschmolzen (`SALVAGE_NO_SPACE`).

### 3.3 Essenz in der Schmiede

Steht in `PRD_Essenzen.md` (Zusatz-Auswahl mit „+“, Wirkung je Größe).

### 3.4 Massen-Einschmelzen

- Im Lager steht der Knopf „Einschmelzen…“. Er öffnet ein kleines Fenster:
  - Höchste Stufe, die eingeschmolzen wird (Standard: Gut; wählbar bis Erlesen).
  - Häkchen „auch verbesserte Stücke“ (Standard: aus).
  - Vorschau: Anzahl Stücke, Barren je Sorte, Essenz, XP je Beruf.
  - „Einschmelzen“ mit Rückfrage.
- Nie dabei: Meisterwerke, Kunstwerke, Stücke mit geprägtem Relikt, Stücke im aktiven Raster.

### 3.5 Zerstören bleibt

Zerstören bleibt für Relikte und für alle, die nichts zurückwollen. Bei Ausrüstung steht „Einschmelzen“
im Verbessern-Fenster **vor** „Zerstören“ und zeigt, was zurückkommt.

## 4. Technik

- Config `SalvageConfig` (`src/config/crafting/salvage_config.gd` + `.tres`): Anteile, Essenz je Stufe,
  Item-ID der Essenz, Texte. In `GameContent` als `salvage_config`, `validate()` mit Test.
- Domain `ItemSalvage` (`src/domain/item_salvage.gd`), Muster `plan_*`/`apply_*` (Regel 5):
  - `get_yield(instance_id, state, game_content) -> SalvageYield`: was ein Stück bringt.
  - `plan_salvage(state, instance_ids, game_content) -> Outcome` (Erfolg `SalvagePlan` mit neuem Besitz
    und Summe der Erträge).
  - `apply_salvage(state, plan, game_content) -> CraftResult` (Besitz, XP mit Level-up-Ereignissen,
    Qualität und Effekt der Stücke entfernt).
  - `find_bulk_candidates(...) -> Array[String]` (Etappe 5).
- Fehlercodes: `SALVAGE_UNKNOWN_INSTANCE`, `SALVAGE_NOT_EQUIPMENT`, `SALVAGE_NOTHING_SELECTED`,
  `SALVAGE_NO_SPACE`.
- `GameState.salvage_items(instance_ids)`: wie `destroy_item` (Relikte, Upgrade-Stufen, Qualität
  aufräumen), speichert einmal.
- Kein neues Schema: Essenz ist ein normaler Stapel.

## 5. Etappen

1. **Config und Domain** (fertig 22.11.): `SalvageConfig`, `ItemSalvage` mit Tests.
1b. **Anpassung nach Daniels Antwort** (fertig 22.11.): 20 % / 20 %, die sechs Essenz-Items statt `smelt_essence`,
   Essenz je Stufe als Item-ID statt Menge.
2. **GameState** (fertig 22.11.): `salvage_items`, `check_salvage`, Aufräumen von Relikten, Upgrades, Qualität.
3. **Einzeln einschmelzen** (fertig 22.11.): Knopf im Verbessern-Fenster mit Vorschau und Rückfrage; Ton wie Zerstören.
4. **Massen-Einschmelzen** (fertig 22.11.): `ItemSalvage.find_bulk_candidates`, Fenster mit Stufe, Häkchen, Vorschau,
   Rückfrage.
5. **Abschluss** (fertig 22.11.): Regeln-Fenster (Seite „Einschmelzen“), Changelog, Bericht.

Je Etappe: Tests zuerst, `tools/check.ps1` grün, Commit (Logik und Szenen getrennt), Bericht, Stopp.

## 6. Entscheidungen (22.11.2026)

- 20 % Barren, 20 % XP, „erst mal, ich muss es mir angucken“.
- Essenz nach Qualität (eine Essenz je Stück), Wirkung in `PRD_Essenzen.md`.
- Meisterwerke und Kunstwerke einzeln einschmelzbar (mit Rückfrage), beim Massen-Einschmelzen nie.
- Verkaufen für Gold kommt in ein eigenes PRD (`PRD_Gold.md`, noch nicht geschrieben).
