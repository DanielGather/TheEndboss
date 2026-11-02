# PRD – Dungeon-Überarbeitung: Skalierung, Stufen & Wellen-Director

**Projekt:** Idle-Game (Vite + React + TypeScript, Zustand, PixiJS, Supabase)
**Feature-Modul:** `dungeon` (Erweiterung/Überarbeitung)
**Voraussetzungen:** PRD „Dungeon (Survival-Modus)" v1.1 und PRD „Charakter: Werte & Ausrüstungsslots" sind umgesetzt (`getFinalStats()`, `computeEffectiveAbilityStats`, Wellen-System, EXP/Level-up)
**Stand:** 02.11.2026 · Version 1.0

---

## 1. Ziel

Der Dungeon-Modus wird so umgebaut, dass beliebig viele Dungeons **ohne eigenen Code** entstehen können und trotzdem bei jeder Charakterstärke eine Herausforderung bleiben:

1. **Stufen (Tiers):** Jeder Dungeon kann auf beliebig vielen Schwierigkeitsstufen gespielt werden. Der Spieler wählt die Stufe selbst. Eine geschaffte Stufe schaltet die nächste frei. Gegner passen sich **nicht** automatisch an den Spieler an. Dadurch bleibt spürbar, dass bessere Items stärker machen.
2. **Formel-Skalierung:** Gegnerwerte werden aus Basiswert × Stufen-Kurve × Zeit-Kurve berechnet statt pro Dungeon eingetragen.
3. **Wellen-Director:** Ein Punktebudget (Credits) entscheidet laufend, welche und wie viele Gegner kommen. Ein Dungeon definiert nur noch seinen Gegner-Pool und ein paar Parameter.
4. **Elites, Affixe & Dungeon-Modifikatoren:** sorgen für Abwechslung und Herausforderung statt nur höherer HP.
5. **Spielerstärke (Power) & empfohlene Stärke:** eine Kennzahl, mit der Spieler und Daniel sehen, wie gut ein Charakter zu einer Stufe passt.
6. **Balancing-Vorschau (Dev):** eine Tabelle über alle Stufen, damit Daniel Kurven prüfen kann, ohne jede Stufe zu spielen.

**Grundprinzip – jeder Wert ist einzeln anpassbar:**
Es gibt **keine Magic Numbers im Code.** Jeder Zahlenwert in diesem PRD steht in einer Config-Datei. Zusätzlich gilt eine **Override-Hierarchie** (Abschnitt 4): Jeder globale Wert kann pro Gegnertyp, pro Dungeon, pro Gegnertyp in einem bestimmten Dungeon und pro einzelner Stufe überschrieben werden, ohne dass Code geändert wird.

**Vor dem Start:** Bestehenden Dungeon-Code lesen (Wellen-Spawning in `DungeonWorld.ts`, `EnemyController.ts`, `dungeon.config.ts`, `dungeon-enemies.config.ts`, `computeEffectiveAbilityStats`). Bestehende Strukturen erweitern statt parallel neu bauen. Das bisherige feste Wellen-System bleibt als „Scripted Waves" erhalten (Abschnitt 7.5).

---

## 2. Scope

### In Scope
- Mehrere Dungeons als reine Config-Einträge (`dungeons.config.ts`) inkl. Dungeon-Auswahl-Screen
- Stufen-System: Stufenwahl, Freischaltung, Speicherung des Fortschritts pro Dungeon
- Generischer Kurven-Typ `ScalingCurve` (none / linear / exponential / table) für alle Skalierungen
- Gegner-Skalierung nach Stufe und Laufzeit für HP, Schaden, Tempo, Angriffstempo, Projektiltempo, EXP
- Override-Hierarchie global → Gegner → Dungeon → Dungeon-Gegner → Stufe, mit Herkunftsanzeige
- Wellen-Director mit Credits, Gegner-Kosten, Gewichtung, Packs, zeitlicher Verfügbarkeit
- Scripted Waves (bisheriges System) als Zusatz-Events, wahlweise oder kombiniert mit Director
- Elite-Gegner mit Multiplikatoren und zufälligen Affixen (v1: 4 Affixe)
- Dungeon-Modifikatoren (wirken auf Gegner, Director oder Spieler)
- Optionale Druckphase („Overtime") für Endlos-Läufe
- Spielerstärke-Formel (Power) + empfohlene Stärke pro Stufe, Anzeige auf dem Start-Screen
- Begrenzungen für In-Run-Upgrades (Stack-Limits, Cooldown-Untergrenze)
- Dev-Screen „Balancing-Vorschau" mit CSV-Export
- Deterministischer Zufall über optionalen Seed (für Tests und Balancing)
- Supabase-Schema für den Dungeon-Fortschritt (vorbereitet, noch nicht aktiv)

### Out of Scope (später)
- Implementierung der Dungeon-Bosse selbst (Verhalten/Sprites). Dieses PRD liefert nur den **Anschluss** (Abschnitt 10), die Bosse balanced Daniel individuell.
- Item-Loot und Belohnungen nach Stufe. Es gibt nur einen vorbereiteten `rewardMultiplier`-Wert (Abschnitt 12).
- Spielerwählbare Zusatz-Flüche (Heat-/Curse-System à la Hades/Vampire Survivors). Das Modifikator-System ist so gebaut, dass das später ohne Umbau geht.
- Bestzeiten/Statistiken pro Stufe → gehören ins PRD „Statistik & Bestzeiten"
- Live-Bearbeitung der Skalierungswerte im laufenden Spiel (Configs werden über Vite-HMR geändert)
- Ranglisten

---

## 3. Begriffe

| Begriff | Bedeutung |
|---|---|
| **Stufe (Tier)** | Ganze Zahl ≥ 1. Stufe 1 = Basiswerte. Jede höhere Stufe skaliert Gegner nach den Stufen-Kurven. |
| **Laufzeit t** | Sekunden seit Laufstart (ohne Pausenzeit im Level-up-Overlay). Für Kurven in **Minuten** umgerechnet. |
| **ScalingCurve** | Generische Kurve, die aus einer Eingabe (Stufe oder Minuten) einen **Multiplikator** berechnet. |
| **Director** | System, das Credits ansammelt und dafür Gegner spawnt. |
| **Credits** | Budgetpunkte. Jeder Gegner hat Spawn-Kosten. |
| **Elite** | Verstärkte Variante eines normalen Gegners mit Multiplikatoren und 1–n Affixen. |
| **Affix** | Zusätzliche Eigenschaft eines Elites (z. B. schnell, explodiert beim Tod). |
| **Modifikator** | Dungeon-weite Regel (z. B. „Laser 30 % länger"). |
| **Power** | Kennzahl der Spielerstärke aus `getFinalStats()` + aktiver Fähigkeit. |
| **Empfohlene Stärke** | Power, ab der eine Stufe als „angemessen" gilt. |

---

## 4. Override-Hierarchie (Kernprinzip)

Jeder Skalierungs-, Director-, Elite- und Gegnerwert wird über **eine** zentrale Funktion aufgelöst:

```ts
resolveDungeonValues(dungeonId: string, enemyId: string | null, tier: number): ResolvedValues
```

**Reihenfolge (spätere Ebene überschreibt frühere, nur für die Keys, die sie setzt):**

| # | Ebene | Ort | Beispiel |
|---|---|---|---|
| 1 | Global | `dungeon-scaling.config.ts` | HP wächst ×1,18 pro Stufe |
| 2 | Gegnertyp | `dungeon-enemies.config.ts` → `enemy.scaling` | Magier-HP wächst nur ×1,12 pro Stufe |
| 3 | Dungeon | `dungeons.config.ts` → `dungeon.scaling` | In der Krypta wächst Schaden ×1,14 |
| 4 | Dungeon-Gegner | `dungeon.enemyOverrides[enemyId]` | In der Krypta hat der Skelett-Nahkämpfer +50 % Basis-HP |
| 5 | Stufe | `dungeon.tierOverrides[tier]` (optional auch `enemyOverrides` darin) | Stufe 10 der Krypta: Elite-Chance fest 25 % |

**Regeln:**
- Alle Overrides sind `DeepPartial<…>`: Es werden nur die angegebenen Keys überschrieben (Deep-Merge), alles andere kommt aus der Ebene darunter.
- Arrays (z. B. `table` einer Kurve, `enemyPool`) werden **komplett ersetzt**, nicht zusammengeführt.
- `resolveDungeonValues` liefert für jeden Endwert zusätzlich die **Herkunft** (`'global' | 'enemy' | 'dungeon' | 'dungeonEnemy' | 'tier'`). Die Balancing-Vorschau zeigt sie an (analog zur Aufschlüsselung im Charakter-Screen).
- Die Funktion ist rein (keine Seiteneffekte) und unit-getestet.
- Ergebnis pro (Dungeon, Gegner, Stufe) beim Laufstart einmal berechnen und cachen. Nicht pro Frame neu mergen.

---

## 5. Kurven: `ScalingCurve`

Alle Skalierungen nutzen denselben Typ. Er berechnet einen **Multiplikator** (1 = keine Veränderung).

```ts
type ScalingCurve =
  | { mode: 'none' }                                         // immer 1
  | { mode: 'linear'; perStep: number; min?: number; max?: number }
      // 1 + perStep × x            z. B. perStep 0.05 → +5 % pro Schritt
  | { mode: 'exponential'; factor: number; min?: number; max?: number }
      // factor ^ x                 z. B. factor 1.18 → ×1,18 pro Schritt
  | { mode: 'table'; values: number[]; beyond: 'clamp' | 'extrapolateLast'; extrapolateFactor?: number; min?: number; max?: number };
      // values[x] direkt als Multiplikator
      // beyond 'clamp': nach dem Tabellenende bleibt der letzte Wert
      // beyond 'extrapolateLast': letzter Wert × extrapolateFactor^(x − letzterIndex)

evalCurve(curve: ScalingCurve, x: number): number   // reine Funktion, danach auf [min, max] begrenzt
```

**Eingabe x:**
- Stufen-Kurven: `x = tier − 1` (Stufe 1 ergibt immer 1).
- Zeit-Kurven: `x = Laufzeit in Minuten` (Kommazahl, z. B. 2,5).
- Overtime-Kurven: `x = Minuten seit Beginn der Overtime`.

Bei `table` mit Kommazahl-Eingabe (Zeit) wird zwischen den Einträgen **linear interpoliert**. Bei Stufen ist x immer ganzzahlig.

---

## 6. Gegner-Skalierung

### 6.1 Skalierbare Werte

| Scaling-Key | Wirkt auf (aus `EnemyDef`) | Richtung |
|---|---|---|
| `hp` | `hp` | Multiplikator > 1 = mehr HP |
| `damage` | `contactDamage`, `arrowDamage`, `laserDamage`, Explosionsschaden (Affix) | > 1 = mehr Schaden |
| `moveSpeed` | `moveSpeedPx` | > 1 = schneller |
| `attackSpeed` | `contactDamageCooldownMs`, `attackCooldownMs`, `laserCooldownMs` | > 1 = schneller: **Cooldown ÷ Multiplikator** |
| `projectileSpeed` | `arrowSpeedPx` | > 1 = schneller |
| `xpReward` | `xpReward` | > 1 = mehr EXP (Default `none`, siehe Hinweis) |

Pro Key gibt es eine **Stufen-Kurve**, eine **Zeit-Kurve** und harte **Grenzwerte**:

```ts
type StatScaling = {
  perTier: ScalingCurve;
  perMinute: ScalingCurve;
  overtime?: ScalingCurve;        // nur aktiv während Druckphase (Abschnitt 9)
};

type EnemyScalingConfig = {
  hp: StatScaling;
  damage: StatScaling;
  moveSpeed: StatScaling;
  attackSpeed: StatScaling;
  projectileSpeed: StatScaling;
  xpReward: StatScaling;
  limits: {                        // absolute Grenzen NACH allen Multiplikatoren
    moveSpeedPxMax: number;        // Gegner nie schneller als X px/s
    attackCooldownMsMin: number;   // kein Angriffs-Cooldown unter X ms
    projectileSpeedPxMax: number;
    laserTelegraphMsMin: number;   // Vorwarnzeit des Lasers wird nie kürzer
  };
  timeScalingAppliesAt: 'spawn' | 'continuous';  // Default 'spawn'
};
```

### 6.2 Berechnung

```
endwert = basiswert(EnemyDef, ggf. per Override geändert)
        × evalCurve(perTier, tier − 1)
        × evalCurve(perMinute, minuten)
        × evalCurve(overtime, minutenSeitOvertime)     (nur in der Druckphase, sonst 1)
        × eliteMultiplikator                            (nur Elites, Abschnitt 8)
        × affixMultiplikatoren                          (nur Elites mit passendem Affix)
        × modifikatorMultiplikatoren                    (Dungeon-Modifikatoren, Abschnitt 8.4)
→ danach auf limits begrenzen
```

- Umsetzung als reine Funktion `computeEnemyStats(enemyDef, resolved, tier, minutes, overtimeMinutes, eliteInfo, modifiers): EnemyRuntimeStats` + Unit-Tests.
- `timeScalingAppliesAt: 'spawn'` (Default): Ein Gegner bekommt seine Werte beim Spawnen und behält sie. `'continuous'`: Werte werden in einem festen Intervall (`continuousUpdateMs`) neu berechnet. Vorbereitet, Default aus.
- **Basiswerte pro Dungeon ändern:** Über `enemyOverrides[enemyId].base` lassen sich die Basiswerte aus `EnemyDef` pro Dungeon überschreiben (z. B. `{ base: { hp: 45 } }`), ohne den Gegnertyp global zu ändern.

> **Hinweis EXP:** Wächst `xpReward` mit der Stufe, levelt der Spieler auf hohen Stufen im Lauf schneller und wird dadurch zusätzlich stärker. Deshalb Default `none`. Wer das will, kann die Kurve einschalten.

### 6.3 Default-Werte (Vorschlag, alles anpassbar)

```ts
export const DUNGEON_ENEMY_SCALING: EnemyScalingConfig = {
  hp:              { perTier: { mode: 'exponential', factor: 1.18 }, perMinute: { mode: 'linear', perStep: 0.08 } },
  damage:          { perTier: { mode: 'exponential', factor: 1.10 }, perMinute: { mode: 'linear', perStep: 0.04 } },
  moveSpeed:       { perTier: { mode: 'linear', perStep: 0.01, max: 1.5 }, perMinute: { mode: 'linear', perStep: 0.02, max: 1.3 } },
  attackSpeed:     { perTier: { mode: 'linear', perStep: 0.01, max: 1.5 }, perMinute: { mode: 'none' } },
  projectileSpeed: { perTier: { mode: 'linear', perStep: 0.01, max: 1.4 }, perMinute: { mode: 'none' } },
  xpReward:        { perTier: { mode: 'none' }, perMinute: { mode: 'none' } },
  limits: {
    moveSpeedPxMax: 320,
    attackCooldownMsMin: 400,
    projectileSpeedPxMax: 700,
    laserTelegraphMsMin: 250,
  },
  timeScalingAppliesAt: 'spawn',
};
```

**Begründung der Defaults:** HP wächst schneller als Schaden. So werden hohe Stufen länger und fordernder, aber nicht unfair (keine Sofort-Tode). Tempo-Werte wachsen nur linear und sind gedeckelt, damit das Ausweichen spielbar bleibt.

---

## 7. Wellen-Director

### 7.1 Prinzip

Der Director bekommt laufend Credits und gibt sie für Gegner aus dem Pool des Dungeons aus. Dichte und Mischung entstehen dadurch automatisch, statt Welle für Welle eingetragen zu werden.

### 7.2 Config

```ts
type DirectorConfig = {
  enabled: boolean;
  tickMs: number;                     // wie oft der Director einkaufen darf
  startDelaySec: number;              // Schonfrist am Anfang
  startingCredits: number;
  baseCreditsPerSec: number;
  creditsPerTier: ScalingCurve;       // Multiplikator auf die Credit-Rate je Stufe
  creditsPerMinute: ScalingCurve;     // Multiplikator auf die Credit-Rate je Laufzeit
  creditsOvertime?: ScalingCurve;     // nur in der Druckphase
  maxBankedCredits: number;           // Obergrenze des Kontos (verhindert Riesen-Spawn nach Cap-Phase)
  maxSpawnsPerTick: number;           // Performance-/Fairness-Schutz
  spawnSides: ('top' | 'right' | 'bottom' | 'left')[];  // erlaubte Map-Seiten
  packSpreadPx: number;               // Streuung der Gegner eines Packs um den Spawnpunkt
};

type EnemyPoolEntry = {
  enemyId: string;
  weight: number;                     // Grundgewicht bei der Zufallsauswahl
  weightPerMinute?: ScalingCurve;     // Gewicht verändert sich mit der Zeit (z. B. Magier werden häufiger)
  cost?: number;                      // überschreibt enemy.spawnCost für diesen Dungeon
  packSize: { min: number; max: number };
  availableFromSec?: number;          // erst ab dieser Laufzeit im Pool
  availableUntilSec?: number;
  minTier?: number;                   // erst ab dieser Stufe im Pool
  maxAlive?: number;                  // max. gleichzeitig lebend von diesem Typ
};
```

Neues Feld in `EnemyDef`:

```ts
spawnCost: number;                    // Credits pro Exemplar (Default-Vorschlag: melee 1, ranged 3, mage 5)
```

### 7.3 Ablauf pro Director-Tick

```
1. Credit-Rate = baseCreditsPerSec × evalCurve(creditsPerTier, tier−1) × evalCurve(creditsPerMinute, min) × (Overtime-Faktor)
2. Konto += Rate × vergangene Zeit, begrenzt auf maxBankedCredits
3. Bis zu maxSpawnsPerTick-mal:
   a. Kandidaten = Pool-Einträge, die zeitlich/stufenmäßig verfügbar sind, deren maxAlive nicht erreicht ist
      und deren Kosten × packSize.min ≤ Konto
   b. Keine Kandidaten oder globales maxTotalAliveEnemies erreicht → Tick beenden (Credits bleiben im Konto)
   c. Eintrag gewichtet zufällig wählen (Gewicht = weight × evalCurve(weightPerMinute, min))
   d. Pack-Größe zufällig in [min, max], begrenzt auf das, was das Konto und maxAlive zulassen
   e. Pro Exemplar Elite-Wurf (Abschnitt 8.1); ein Elite kostet cost × elite.costMultiplier.
      Reicht das Konto dafür nicht, wird das Exemplar normal gespawnt.
   f. Spawnpunkt auf einer zufälligen erlaubten Seite, Exemplare des Packs mit packSpreadPx gestreut
   g. Konto −= Gesamtkosten
```

Umsetzung als `DirectorController.ts`. Die Auswahllogik (a–e) zusätzlich als reine Funktion `planSpawns(state, pool, rng): SpawnPlan` + Unit-Tests mit festem Seed.

### 7.4 Default-Werte (Vorschlag)

```ts
export const DUNGEON_DIRECTOR_DEFAULTS: DirectorConfig = {
  enabled: true,
  tickMs: 500,
  startDelaySec: 2,
  startingCredits: 5,
  baseCreditsPerSec: 1.2,
  creditsPerTier: { mode: 'linear', perStep: 0.03, max: 2.5 },
  creditsPerMinute: { mode: 'linear', perStep: 0.35 },
  maxBankedCredits: 60,
  maxSpawnsPerTick: 4,
  spawnSides: ['top', 'right', 'bottom', 'left'],
  packSpreadPx: 60,
};
```

Die Stufe erhöht die Credit-Rate bewusst nur leicht (+3 % pro Stufe). Der Großteil der Stufen-Schwierigkeit kommt über die Gegnerwerte. Sonst würde die Schwierigkeit doppelt wachsen (mehr **und** stärkere Gegner).

### 7.5 Scripted Waves (bisheriges System)

Das bestehende `DungeonWave`-System bleibt erhalten und wird erweitert:

```ts
type DungeonWave = {
  startAtSec: number;
  endAtSec?: number;
  label?: string;                    // optional als Banner im HUD, z. B. "Horde!"
  spawns: {
    enemyId: string;
    count: number;
    intervalMs: number;
    maxAlive?: number;
    eliteChanceOverride?: number;    // 0–1, sonst normale Elite-Chance
  }[];
  minTier?: number;                  // Welle nur ab dieser Stufe
};

type SpawnMode = 'director' | 'scripted' | 'hybrid';
```

- `'scripted'`: Verhalten wie bisher (v1.1). Gegnerwerte werden trotzdem nach Stufe/Zeit skaliert.
- `'director'`: nur Director.
- `'hybrid'` (Default für neue Dungeons): Director läuft dauerhaft, Scripted Waves kommen als feste Events dazu.
- Scripted-Gegner kosten **keine** Credits, zählen aber zu `maxTotalAliveEnemies`.

**Migration:** Die bestehenden Wellen aus `dungeon.config.ts` (v1.1) werden in den ersten Dungeon-Eintrag als `scriptedWaves` mit `spawnMode: 'scripted'` übernommen. Damit spielt sich der bisherige Dungeon nach dem Umbau zunächst unverändert (nur mit Stufe 1).

---

## 8. Elites, Affixe & Modifikatoren

### 8.1 Elite-Chance

```ts
type EliteConfig = {
  enabled: boolean;
  baseChance: number;                 // 0–1, z. B. 0.02 = 2 %
  chancePerTier: ScalingCurve;        // additiver Bonus wird so berechnet: siehe unten
  chancePerMinute: ScalingCurve;
  maxChance: number;                  // harte Obergrenze, z. B. 0.35
  costMultiplier: number;             // Elite kostet × Credits
  multipliers: {                      // zusätzlich zur normalen Skalierung
    hp: number;                       // z. B. 4
    damage: number;                   // z. B. 1.5
    sizeScale: number;                // z. B. 1.35 (Darstellung + Hitbox)
    xpReward: number;                 // z. B. 5
  };
  affixCount: { fromTier: number; min: number; max: number }[];  // Anzahl Affixe abhängig von der Stufe
  minTierForElites: number;           // vorher keine Elites
  visual: { outlineWidthPx: number; glow: boolean };
};
```

**Formel:**
```
eliteChance = min(maxChance, baseChance × evalCurve(chancePerTier, tier−1) × evalCurve(chancePerMinute, minuten))
```

**Default-Vorschlag:**
```ts
export const DUNGEON_ELITE_DEFAULTS: EliteConfig = {
  enabled: true,
  baseChance: 0.02,
  chancePerTier: { mode: 'linear', perStep: 0.10 },
  chancePerMinute: { mode: 'linear', perStep: 0.25 },
  maxChance: 0.35,
  costMultiplier: 4,
  multipliers: { hp: 4, damage: 1.5, sizeScale: 1.35, xpReward: 5 },
  affixCount: [
    { fromTier: 1,  min: 1, max: 1 },
    { fromTier: 10, min: 1, max: 2 },
    { fromTier: 20, min: 2, max: 3 },
  ],
  minTierForElites: 1,
  visual: { outlineWidthPx: 3, glow: true },
};
```

### 8.2 Affixe (v1: 4 Stück)

```ts
type AffixDef = {
  id: string;
  name: string;                       // Anzeige (z. B. über dem Gegner oder im Tooltip)
  color: string;                      // Outline-Farbe
  weight: number;                     // Häufigkeit bei der Zufallsauswahl
  minTier: number;
  incompatibleWith?: string[];        // Affix-IDs, die nicht zusammen vorkommen dürfen
  allowedArchetypes?: ('melee' | 'ranged' | 'mage')[];   // leer = alle
  effect:
    | { type: 'statMultiplier'; stat: 'hp' | 'damage' | 'moveSpeed' | 'attackSpeed'; multiply: number }
    | { type: 'deathExplosion'; telegraphMs: number; radiusPx: number; damage: number; scalesWithDamage: boolean }
    | { type: 'shield'; shieldPercentOfHp: number; regenDelayMs: number; regenPercentPerSec: number }
    | { type: 'split'; count: number; childHpMultiplier: number; childSizeScale: number; childCanBeElite: false };
};
```

| ID | Name | Effekt (Default) |
|---|---|---|
| `swift` | Flink | `moveSpeed` × 1,4 (begrenzt durch `limits.moveSpeedPxMax`) |
| `explosive` | Explosiv | beim Tod nach 600 ms Vorwarnung (sichtbarer Kreis) Explosion mit Radius 90 px, Schaden 15, skaliert mit `damage` |
| `shielded` | Geschützt | Schild mit 50 % der Max-HP, regeneriert nach 3 s ohne Treffer mit 20 %/s. Sichtbar als zweiter Balken oder Ring. |
| `splitting` | Teilend | zerfällt beim Tod in 2 kleinere Kopien (40 % HP, Größe × 0,7), die selbst keine Elites sind und keine weiteren Teilungen auslösen |

Alle Affix-Werte in `dungeon-affixes.config.ts`. Neue Affixe mit den vorhandenen Effekttypen = nur ein Config-Eintrag.

### 8.3 Darstellung
- Elite: Platzhalter-Form/Sprite × `sizeScale`, Outline in der Farbe des ersten Affix (`outlineWidthPx`), optional Glow.
- Bei mehreren Affixen: mehrfarbiger Ring oder kleine Farbpunkte über dem Gegner (Umsetzung frei, aber sauber im Rendering-Layer getrennt).

### 8.4 Dungeon-Modifikatoren

```ts
type ModifierEffect =
  | { target: 'enemy'; enemyIds?: string[]; archetypes?: ('melee'|'ranged'|'mage')[];
      stat: 'hp' | 'damage' | 'moveSpeed' | 'attackSpeed' | 'projectileSpeed' | 'xpReward'
          | 'laserDurationSec' | 'laserLengthPx' | 'laserWidthPx' | 'preferredRangePx';
      multiply: number }
  | { target: 'director'; key: 'creditsPerSec' | 'eliteChance' | 'maxTotalAliveEnemies'; multiply: number }
  | { target: 'player'; stat: StatKey; multiply: number };   // wirkt nur im Lauf, auf getFinalStats() drauf

type DungeonModifierDef = {
  id: string;
  label: string;
  description: string;                // wird auf Dungeon-Auswahl und Start-Screen angezeigt
  icon?: string;
  effects: ModifierEffect[];
};
```

Beispiele (in `dungeon-modifiers.config.ts`):
- `long_lasers` – „Gebündelte Magie": Magier `laserDurationSec` × 1,3, `laserLengthPx` × 1,2
- `swarm` – „Schwarm": Director `creditsPerSec` × 1,4, Nahkämpfer `hp` × 0,7
- `fragile` – „Zerbrechlich": Spieler `maxHp` × 0,8

Modifikatoren werden pro Dungeon fest zugeordnet (`dungeon.modifiers`) und können zusätzlich pro Stufe ergänzt werden (`tierOverrides[n].addModifiers`).

---

## 9. Druckphase (Overtime)

Optional pro Dungeon. Vor allem für Endlos-Läufe (`endCondition: playerDeath`): Ab einem Zeitpunkt steigt der Druck exponentiell, bis jedes Build verliert. Bei Endlos-Läufen zählt dann, wie lange man überlebt.

```ts
type OvertimeConfig = {
  enabled: boolean;
  startAtSec: number;
  hp: ScalingCurve;                   // x = Minuten seit Overtime-Start
  damage: ScalingCurve;
  credits: ScalingCurve;
  bannerText: string;                 // HUD-Hinweis beim Start, z. B. "Die Dunkelheit erwacht…"
};
```

Default-Vorschlag (nur in Endlos-Dungeons aktiv):
```ts
{ enabled: true, startAtSec: 600,
  hp:      { mode: 'exponential', factor: 1.6 },
  damage:  { mode: 'exponential', factor: 1.35 },
  credits: { mode: 'exponential', factor: 1.3 },
  bannerText: 'Die Dunkelheit erwacht …' }
```

---

## 10. Dungeons als Config

```ts
type DungeonDef = {
  id: string;
  name: string;
  description: string;
  icon?: string;
  backgroundId?: string;               // Tilemap/Hintergrund, falls vorhanden (PRD Tilemap)
  sortOrder: number;
  unlockRequirement?: { dungeonId: string; tier: number };   // z. B. erst nach Krypta Stufe 5

  tiers: {
    min: number;                       // meist 1
    max: number | null;                // null = unbegrenzt
  };

  endCondition: DungeonEndCondition;   // aus v1.1, erweitert um 'bossKilled' (siehe unten)
  spawnMode: SpawnMode;
  enemyPool: EnemyPoolEntry[];
  scriptedWaves?: DungeonWave[];
  modifiers?: string[];                // IDs aus dungeon-modifiers.config.ts
  overtime?: DeepPartial<OvertimeConfig>;

  // Overrides (Abschnitt 4)
  scaling?: DeepPartial<EnemyScalingConfig>;
  director?: DeepPartial<DirectorConfig>;
  elite?: DeepPartial<EliteConfig>;
  power?: DeepPartial<RecommendedPowerConfig>;
  maxTotalAliveEnemies?: number;
  enemyOverrides?: Record<string, {
    base?: Partial<EnemyDef>;          // Basiswerte nur in diesem Dungeon
    scaling?: DeepPartial<EnemyScalingConfig>;
  }>;
  tierOverrides?: Record<number, {
    scaling?: DeepPartial<EnemyScalingConfig>;
    director?: DeepPartial<DirectorConfig>;
    elite?: DeepPartial<EliteConfig>;
    enemyOverrides?: DungeonDef['enemyOverrides'];
    addModifiers?: string[];
    enemyPool?: EnemyPoolEntry[];      // ersetzt den Pool für diese Stufe komplett
  }>;

  // Boss-Anschluss (Boss-Implementierung = eigenes PRD)
  boss?: {
    bossId: string;
    spawnAtSec: number;
    stopDirectorDuringBoss: boolean;
    scaleWithTier: boolean;            // false = Daniel balanced den Boss komplett selbst
    scaling?: DeepPartial<Pick<EnemyScalingConfig, 'hp' | 'damage'>>;   // nur wenn scaleWithTier
  };

  rewardMultiplier?: ScalingCurve;     // vorbereitet für späteres Loot (Abschnitt 12)
};

type DungeonEndCondition =
  | { type: 'survivalTimer'; durationSec: number }
  | { type: 'playerDeath' }
  | { type: 'bossKilled' };            // neu, setzt dungeon.boss voraus
```

**Stufe geschafft** = Endbedingung erfüllt, ohne dass der Spieler stirbt (`survivalTimer` abgelaufen oder `bossKilled`). Bei `playerDeath` (Endlos) gilt eine Stufe als geschafft, wenn `endlessClearAtSec` erreicht wurde (eigener Config-Wert pro Dungeon, Default 300).

### Beispiel-Konfiguration (Vorschlag)

> Gegner-IDs an die tatsächlichen IDs im Code anpassen.

```ts
export const DUNGEONS: DungeonDef[] = [
  {
    id: 'crypt',
    name: 'Krypta',
    description: 'Skelette ohne Ende. Bleib in Bewegung.',
    sortOrder: 1,
    tiers: { min: 1, max: null },
    endCondition: { type: 'survivalTimer', durationSec: 300 },
    spawnMode: 'hybrid',
    enemyPool: [
      { enemyId: 'skeleton_melee', weight: 10, packSize: { min: 2, max: 5 } },
      { enemyId: 'goblin_ranged',  weight: 3,  packSize: { min: 1, max: 2 }, availableFromSec: 30, maxAlive: 8 },
      { enemyId: 'cultist_mage',   weight: 1,  packSize: { min: 1, max: 1 }, availableFromSec: 90, maxAlive: 3,
        weightPerMinute: { mode: 'linear', perStep: 0.3 } },
    ],
    scriptedWaves: [
      { startAtSec: 150, label: 'Horde!', spawns: [{ enemyId: 'skeleton_melee', count: 30, intervalMs: 150 }] },
    ],
    enemyOverrides: {
      skeleton_melee: { base: { hp: 25 } },
    },
    tierOverrides: {
      10: { elite: { baseChance: 0.05 } },
    },
  },
  {
    id: 'mage_tower',
    name: 'Turm der Kultisten',
    description: 'Magier dominieren. Achte auf die Laser.',
    sortOrder: 2,
    unlockRequirement: { dungeonId: 'crypt', tier: 5 },
    tiers: { min: 1, max: 30 },
    endCondition: { type: 'survivalTimer', durationSec: 360 },
    spawnMode: 'director',
    modifiers: ['long_lasers'],
    enemyPool: [
      { enemyId: 'skeleton_melee', weight: 4, packSize: { min: 1, max: 3 } },
      { enemyId: 'cultist_mage',   weight: 4, packSize: { min: 1, max: 2 }, maxAlive: 8 },
    ],
    scaling: { damage: { perTier: { mode: 'exponential', factor: 1.12 } } },
  },
];
```

---

## 11. Spielerstärke (Power) & empfohlene Stärke

### 11.1 Power-Formel

Reine Funktion `computePlayerPower(finalStats, activeAbility, config): { power, dps, ehp }`. Grundlage sind die Werte **beim Betreten** (ohne In-Run-Upgrades).

```
effSchaden   = baseDamage × (attackDamage / attackDamageBasis)                (Formel aus PRD v1.1)
effCooldownS = baseCooldownMs × (1 − cooldownReduction) / 1000
critFaktor   = 1 + critChance × (critDamage − 1)
DPS          = effSchaden × critFaktor × projektileProSchuss / effCooldownS

EHP          = (maxHp + hpRegen × regenWindowSec) × (1 + lifesteal × lifestealWeight)

roh          = DPS ^ dpsWeight × EHP ^ ehpWeight
power        = roh × normalisierung
```

```ts
type PowerConfig = {
  dpsWeight: number;                  // Default 0.5
  ehpWeight: number;                  // Default 0.5 (0.5/0.5 = geometrisches Mittel)
  regenWindowSec: number;             // wie viele Sekunden Regeneration ins EHP einfließen, Default 30
  lifestealWeight: number;            // Default 3
  normalizeToDefaultCharacter: boolean;   // true: Charakter mit Config-Basiswerten ohne Ausrüstung = normalizedValue
  normalizedValue: number;            // Default 100
  displayRounding: number;            // Default 1
};
```

### 11.2 Empfohlene Stärke pro Stufe

```ts
type RecommendedPowerConfig = {
  mode: 'derived' | 'curve' | 'table';
  base: number;                       // empfohlene Power auf Stufe 1, Default 100
  curve?: ScalingCurve;               // nur mode 'curve'
  table?: number[];                   // nur mode 'table', Index 0 = Stufe 1
  referenceEnemyId?: string;          // nur mode 'derived', Default: erster Pool-Eintrag
  ratingThresholds: {                 // Verhältnis Spieler-Power / empfohlene Power
    veryHard: number;                 // < 0.8  → „Sehr schwer" (rot)
    hard: number;                     // < 1.0  → „Schwer" (orange)
    fair: number;                     // < 1.3  → „Angemessen" (grün)
                                      // ≥ fair → „Leicht" (grau)
  };
};
```

- **`derived` (Default):** `empfohlen(tier) = base × sqrt(hpMult(tier) × damageMult(tier))` des Referenz-Gegners in diesem Dungeon (nach Overrides). Damit wächst die Empfehlung automatisch mit, wenn Daniel die Gegnerkurven ändert, und muss nicht separat gepflegt werden.
- **`curve` / `table`:** manuell vorgeben, z. B. wenn ein Dungeon bewusst schwerer sein soll, als die Formel sagt.
- Overrides pro Dungeon (`dungeon.power`) und pro Stufe möglich wie alle anderen Werte.

---

## 12. In-Run-Upgrades: Begrenzungen

Problem aus v1.1: „Cooldown-Reduktion 50 %" wirkt multiplikativ bei jeder Wahl (5× gewählt → 3 % Cooldown = 32-facher Schaden). Das kann keine Gegnerkurve auffangen.

Erweiterung `AbilityUpgradeOption`:
```ts
maxStacks?: number;                   // max. Anzahl Wahlen dieser Option pro Lauf, danach nicht mehr angeboten
```

Erweiterung `effect.cooldownReduction`:
```ts
{ type: 'cooldownReduction'; percent: number; stacking: 'multiplicative' | 'additive' }
// additive: Multiplikator = 1 − Σ percent/100
```

Neue globale Grenzen in `dungeon.config.ts`:
```ts
leveling: {
  …bestehende Werte,
  limits: {
    minCooldownMultiplier: 0.25,      // Cooldown im Lauf nie unter 25 % des Werts beim Betreten
    maxAdditionalProjectiles: 8,
  },
}
```

Default-Vorschlag: `fireball_cooldown_reduction` auf `percent: 20`, `stacking: 'multiplicative'`, `maxStacks: 5`. Alles in der Config änderbar.

**Belohnung (vorbereitet):** `dungeon.rewardMultiplier` (ScalingCurve über Stufe) wird berechnet und im Ergebnis-Objekt des Laufs mitgegeben, aber in v1 noch nicht genutzt. Ein späteres Loot-PRD liest ihn aus.

---

## 13. Fortschritt & Speicherung

### 13.1 Store (Slice `dungeonProgress`, persistiert)

```ts
type DungeonProgressState = {
  schemaVersion: number;
  byDungeon: Record<string, {
    highestClearedTier: number;       // 0 = noch keine Stufe geschafft
    lastSelectedTier: number;
  }>;
};
```

- Speicherung über das bestehende Save-Adapter-Muster (lokal jetzt, Supabase später).
- Fehlende Dungeons im Spielstand = `{ highestClearedTier: 0, lastSelectedTier: tiers.min }`.
- Laufzeit-State des aktuellen Laufs (Stufe, Credits, Overtime-Status) bleibt im nicht-persistierten `dungeonRunSlice`.

### 13.2 Freischaltung

```ts
// dungeon.config.ts
tiers: {
  unlockMode: 'sequential' | 'all',   // 'all' z. B. für Tests
  startUnlocked: 1,                   // diese Stufe ist ohne Fortschritt wählbar
  unlockAhead: 1,                     // wählbar bis highestClearedTier + unlockAhead
}
```

Im Dev-Modus zusätzlich Schalter „alle Stufen freischalten" (`devTools.dungeonUnlockAll`).

### 13.3 Supabase (vorbereitet, noch nicht aktiv)

```sql
create table public.dungeon_progress (
  user_id              uuid not null references auth.users(id) on delete cascade,
  dungeon_id           text not null,
  highest_cleared_tier int  not null default 0,
  last_selected_tier   int  not null default 1,
  updated_at           timestamptz not null default now(),
  primary key (user_id, dungeon_id)
);
alter table public.dungeon_progress enable row level security;
create policy "own dungeon progress" on public.dungeon_progress
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
```

> **Anti-Cheat-Hinweis (später, wichtig für Steam-Ranglisten):** `highestClearedTier` wird clientseitig geschrieben und ist manipulierbar. Sobald Ranglisten kommen, Freischaltungen über eine Edge Function mit Plausibilitätsprüfung laufen lassen.

---

## 14. UI

### 14.1 Dungeon-Auswahl (neu)
- Sidebar „Dungeon" öffnet zuerst eine Liste aller Dungeons (`sortOrder`).
- Karte pro Dungeon: Name, Beschreibung, Modifikatoren (Icon + Label, Tooltip mit Beschreibung), höchste geschaffte Stufe.
- Gesperrte Dungeons ausgegraut mit Hinweis, z. B. „Schalte frei: Krypta Stufe 5".

### 14.2 Start-Screen (erweitert)
- Stufenwahl: `−` / `+` und Direkteingabe, begrenzt auf freigeschaltete Stufen. Vorauswahl `lastSelectedTier`.
- Anzeige: **Deine Stärke** (Power) und **Empfohlen** für die gewählte Stufe, dazu die Bewertung (Sehr schwer / Schwer / Angemessen / Leicht) in Farbe.
- Tooltip auf Power: Aufschlüsselung DPS / EHP.
- Aktive Modifikatoren der Stufe.
- Aktive Fähigkeit (wie bisher), Button „Dungeon betreten".

### 14.3 HUD (erweitert)
- Zusätzlich: aktuelle Stufe (z. B. „Krypta · Stufe 7").
- Banner für Scripted Waves mit `label` und für den Start der Overtime (`bannerText`), ca. 2 s sichtbar (`dungeon.ui.bannerDurationMs`).
- Elites sichtbar unterscheidbar (Abschnitt 8.3).

### 14.4 Ergebnis-Screen (erweitert)
- Zusätzlich: Stufe, „Stufe geschafft ✓ / nicht geschafft", ggf. „Stufe X freigeschaltet!".
- Button „Nächste Stufe" (wenn freigeschaltet) und „Nochmal".

### 14.5 Dev-Screen „Balancing-Vorschau"
Nur sichtbar bei `import.meta.env.DEV` oder `devTools.dungeonBalancing = true`.

- Auswahl: Dungeon, Gegnertyp, Stufenbereich (von/bis, Default 1–50), Minute (Default 0).
- Tabelle pro Stufe:

| Spalte | Inhalt |
|---|---|
| Stufe | |
| HP / Schaden / Tempo | Endwerte des gewählten Gegners zur gewählten Minute (ohne Elite) |
| Elite-HP | HP als Elite |
| Credits/s | bei Minute 0, 2, 5 |
| Elite-Chance | bei Minute 0 und 5 |
| Empf. Stärke | |
| Treffer bis Kill | Gegner-HP ÷ effektiver Spielerschaden (aktueller Charakter, ohne Upgrades) |
| Treffer bis Tod | Spieler-maxHp ÷ Gegnerschaden pro Treffer |
| Bewertung | Bewertung des aktuellen Charakters für diese Stufe |

- Hover auf eine Zelle zeigt die **Herkunft** jedes Faktors (global / Gegner / Dungeon / Dungeon-Gegner / Stufe) und die einzelnen Multiplikatoren.
- Button **„Als CSV exportieren"** (für eigene Auswertungen in Excel).
- Alle Berechnungen nutzen exakt dieselben reinen Funktionen wie das Spiel (`resolveDungeonValues`, `computeEnemyStats`, `computePlayerPower`), keine Duplikate.

---

## 15. Zufall & Reproduzierbarkeit

- Alle Zufallsentscheidungen (Pool-Auswahl, Pack-Größe, Elite-Wurf, Affix-Wahl, Spawnseite) laufen über einen gemeinsamen RNG-Dienst des Laufs.
- `dungeon.debug.rngSeed?: number`: Ist er gesetzt, ist jeder Lauf mit gleicher Stufe und gleichen Eingaben reproduzierbar (für Tests und Balancing). Nicht gesetzt = zufälliger Seed pro Lauf.

---

## 16. Dateistruktur (Vorschlag)

```
src/features/dungeon/
  config/
    dungeon.config.ts                   ← Map, Leveling (+ limits), Stufen-Freischaltung, UI-Banner, Debug-Seed, globale Caps
    dungeons.config.ts                  ← NEU: alle Dungeon-Definitionen inkl. Overrides (HIER Dungeons anlegen)
    dungeon-scaling.config.ts           ← NEU: globale Gegner-Skalierung, Limits (HIER Kurven anpassen)
    dungeon-director.config.ts          ← NEU: Director-Defaults
    dungeon-elites.config.ts            ← NEU: Elite-Chance, Multiplikatoren, Affix-Anzahl
    dungeon-affixes.config.ts           ← NEU: Affix-Definitionen
    dungeon-modifiers.config.ts         ← NEU: Dungeon-Modifikatoren
    dungeon-power.config.ts             ← NEU: Power-Formel, empfohlene Stärke, Bewertungsschwellen
    dungeon-enemies.config.ts           ← erweitert: spawnCost, optional scaling je Gegner
    dungeon-ability-upgrades.config.ts  ← erweitert: maxStacks, stacking
  model/
    scalingCurve.ts (+ .test.ts)        ← ScalingCurve, evalCurve
    resolveDungeonValues.ts (+ .test.ts)← Override-Hierarchie inkl. Herkunft
    computeEnemyStats.ts (+ .test.ts)
    planSpawns.ts (+ .test.ts)          ← Director-Auswahllogik (rein, Seed)
    rollElite.ts (+ .test.ts)           ← Elite-Wurf + Affix-Auswahl
    computePlayerPower.ts (+ .test.ts)
    recommendedPower.ts (+ .test.ts)
    deepMerge.ts (+ .test.ts)
    types/ …                            ← DungeonDef, DirectorConfig, EliteConfig, AffixDef, ModifierDef …
  engine/
    DungeonWorld.ts                     ← erweitert: Spawn-Modus, Overtime, Boss-Hook
    DirectorController.ts               ← NEU
    ScriptedWaveController.ts           ← ausgelagert aus DungeonWorld (bisherige Logik)
    EnemyController.ts                  ← erweitert: Runtime-Stats, Affix-Verhalten
    AffixController.ts                  ← NEU: Explosion, Schild, Teilung
    Rng.ts                              ← NEU: seedbarer Zufall
  store/
    dungeonRunSlice.ts                  ← erweitert: tier, credits, overtime
    dungeonProgressSlice.ts             ← NEU, persistiert
    migrations.ts
  save/
    DungeonProgressSaveAdapter.ts / Local… / Supabase… (Stub)
  ui/
    DungeonSelectScreen.tsx             ← NEU
    DungeonStartScreen.tsx              ← erweitert: Stufenwahl, Power-Anzeige
    DungeonHud.tsx                      ← erweitert: Stufe, Banner
    DungeonResultScreen.tsx             ← erweitert
    dev/BalancingPreview.tsx            ← NEU
supabase/migrations/xxxx_dungeon_progress.sql
```

In allen Config-Dateien deutsche Kommentare mit Einheit und Beispiel je Wert (z. B. `// Faktor pro Stufe: 1.18 = +18 % HP je Stufe, Stufe 10 ≈ ×4,4`).

---

## 17. Akzeptanzkriterien

**Kurven & Overrides**
1. `evalCurve` liefert für alle vier Modi korrekte Werte inkl. min/max, Tabellen-Interpolation bei Kommazahlen und beiden `beyond`-Varianten (Unit-Tests).
2. `resolveDungeonValues` wendet die Ebenen in der Reihenfolge global → Gegner → Dungeon → Dungeon-Gegner → Stufe an. Nur gesetzte Keys werden überschrieben, Arrays komplett ersetzt. Die Herkunft jedes Werts stimmt (Unit-Tests für jede Ebene).
3. Jeder Zahlenwert aus diesem PRD lässt sich in einer Config-Datei ändern und wirkt im nächsten Lauf ohne weitere Codeänderung.

**Skalierung**
4. Auf Stufe 1, Minute 0, ohne Elite/Modifikatoren hat jeder Gegner exakt seine Basiswerte.
5. Höhere Stufen erhöhen Gegnerwerte gemäß Kurve (Stichprobe: Stufe 10 mit Default-HP-Faktor 1,18 ≈ ×4,43).
6. Zeit-Skalierung wirkt beim Spawn. Später gespawnte Gegner sind stärker, schon lebende verändern sich nicht (bei `'spawn'`).
7. `limits` werden nie überschritten (Tempo-Max, Cooldown-Min, Laser-Vorwarnzeit-Min), auch nicht mit Elite, Affix und Modifikator zusammen.
8. `attackSpeed` > 1 verkürzt Cooldowns (Division), nicht umgekehrt.

**Director & Waves**
9. Mit `spawnMode: 'director'` spawnen Gegner nur aus dem Pool, unter Beachtung von Kosten, Gewicht, `availableFromSec/UntilSec`, `minTier`, `maxAlive` und `maxTotalAliveEnemies`.
10. Das Credit-Konto überschreitet nie `maxBankedCredits`. Pro Tick werden höchstens `maxSpawnsPerTick` Spawn-Vorgänge ausgeführt.
11. Gegner eines Packs erscheinen gestreut um denselben Randpunkt auf einer erlaubten Seite.
12. `'scripted'` verhält sich wie v1.1, nur mit skalierten Werten. `'hybrid'` kombiniert beide. Scripted-Gegner kosten keine Credits.
13. Der migrierte Bestands-Dungeon spielt sich auf Stufe 1 wie vor dem Umbau.
14. `planSpawns` liefert mit gleichem Seed und gleichem Zustand identische Ergebnisse (Unit-Test).

**Elites, Affixe, Modifikatoren, Overtime**
15. Elites erscheinen mit der berechneten Chance (begrenzt durch `maxChance`), haben die Elite-Multiplikatoren, die konfigurierte Anzahl Affixe je Stufe und sind visuell erkennbar.
16. Inkompatible Affixe erscheinen nie zusammen. `minTier` und `allowedArchetypes` werden beachtet.
17. Alle vier Affixe funktionieren wie beschrieben (Flink, Explosiv mit sichtbarer Vorwarnung, Geschützt mit Regeneration, Teilend ohne Kettenreaktion).
18. Modifikatoren wirken auf das jeweilige Ziel (Gegner/Director/Spieler) und werden auf Auswahl- und Start-Screen angezeigt. Spieler-Modifikatoren verändern nur den Lauf, nicht die gespeicherten Charakterwerte.
19. Die Overtime startet zum konfigurierten Zeitpunkt mit Banner und erhöht HP, Schaden und Credits gemäß ihren Kurven.

**Power & Fortschritt**
20. `computePlayerPower` ergibt für den Standard-Charakter ohne Ausrüstung genau `normalizedValue` (bei `normalizeToDefaultCharacter: true`). Bessere Ausrüstung erhöht die Power (Unit-Tests).
21. Die empfohlene Stärke im Modus `derived` passt sich automatisch an, wenn die HP-/Schadenskurve des Referenz-Gegners geändert wird.
22. Der Start-Screen zeigt Power, empfohlene Stärke und die richtige Bewertung gemäß `ratingThresholds`.
23. Eine geschaffte Stufe schaltet gemäß `unlockMode`/`unlockAhead` die nächste frei. Der Fortschritt übersteht ein Neuladen. Ein alter Spielstand ohne Fortschrittsdaten lädt fehlerfrei.
24. `unlockRequirement` sperrt Dungeons korrekt, inkl. Hinweistext.

**Upgrades**
25. `maxStacks` blendet eine Option nach Erreichen aus. `minCooldownMultiplier` und `maxAdditionalProjectiles` werden nie unterschritten bzw. überschritten.

**Dev & Technik**
26. Die Balancing-Vorschau zeigt alle Spalten für den gewählten Bereich, die Herkunft per Hover, und exportiert eine korrekte CSV.
27. Bei 150 gleichzeitigen Gegnern inkl. Elites/Affix-Effekten bleibt das Spiel flüssig (Pooling wie bisher, Werte gecacht statt pro Frame berechnet).
28. Supabase-Migration liegt im Repo, wird nicht ausgeführt. Der Adapter-Stub implementiert das Interface.
29. `npm run build`, Typecheck und alle Unit-Tests laufen fehlerfrei.

---

## 18. Umsetzungsreihenfolge

1. **Grundlagen:** `ScalingCurve` + `evalCurve`, `deepMerge`, Typen, alle neuen Config-Dateien mit Default-Werten, Tests
2. **Override-Hierarchie:** `resolveDungeonValues` inkl. Herkunft + Tests
3. **Gegner-Skalierung:** `computeEnemyStats`, Anbindung an `EnemyController` (Spawn-Snapshot, Limits)
4. **Dungeons als Config:** `dungeons.config.ts`, Migration des Bestands-Dungeons als `scripted`, `ScriptedWaveController` auslagern
5. **Director:** `Rng`, `planSpawns` + Tests, `DirectorController`, Spawn-Modi
6. **Fortschritt:** `dungeonProgressSlice`, Save-Adapter, Freischaltlogik
7. **UI:** Dungeon-Auswahl, Start-Screen mit Stufenwahl, HUD, Ergebnis-Screen
8. **Power:** `computePlayerPower`, empfohlene Stärke, Anzeige auf dem Start-Screen
9. **Elites & Affixe:** `rollElite`, `AffixController`, Darstellung
10. **Modifikatoren & Overtime**
11. **Upgrade-Limits** (`maxStacks`, `limits`, `stacking`)
12. **Balancing-Vorschau** (Dev) inkl. CSV
13. **Boss-Hook** (`boss`, `bossKilled`): nur Schnittstelle, Boss selbst folgt eigenem PRD
14. Supabase-Migration + Adapter-Stub
15. Performance-Pass und Akzeptanzkriterien durchtesten

---

## 19. Offene Punkte / Entscheidungen für später

- Endgültige Kurvenwerte: Die Defaults sind Startpunkte. Über die Balancing-Vorschau abstimmen, sobald die Item-Upgrade-Kurve feststeht. **Faustregel:** Bringt ein Item-Upgrade z. B. +10 % Power und steigt die empfohlene Stärke pro Stufe um ca. 14 %, braucht der Spieler etwa 1,4 Upgrades pro Stufe.
- Belohnungen pro Stufe (Loot, Materialien) → eigenes PRD, nutzt `rewardMultiplier`.
- Spielerwählbare Flüche/Heat (Modifikatoren freiwillig zuschalten gegen mehr Belohnung).
- Bestzeiten und höchste Stufe in die Statistik übernehmen (PRD „Statistik & Bestzeiten").
- Boss-Verhalten und -Werte pro Dungeon (eigenes PRD je Boss bzw. Boss-Framework).
- Sollen Gegner auch während des Laufs mitwachsen (`'continuous'`)? Vorbereitet, Default aus.
- Weitere Affixe (z. B. vampirisch, teleportierend, Aura) und dafür eventuell neue Effekttypen.
- Serverseitige Absicherung der Freischaltungen für Steam-Ranglisten.
