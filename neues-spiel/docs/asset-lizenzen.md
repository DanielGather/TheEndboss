# Asset-Lizenzen

Übersicht über alle Grafik-Assets, die tatsächlich in `assets/` liegen, und ihre Lizenz- und Quellenlage. Assets werden pro Phase kopiert (siehe `docs/migration/PLAN.md`, Phasen 5, 7 und 8). Beim Kopieren kommt **pro Ordner eine Zeile** dazu.

- **Status** ist `ungeklärt`, solange Quelle oder Lizenz fehlt. Vor dem Export (Phase 10) muss jede Zeile geklärt sein. Die Quellen kennt nur Daniel.
- Die Momentaufnahme des Referenzprojekts steht in `docs/reference/asset-lizenzen.md` (dort überall „Quelle zu prüfen"). Sie ist nur Hintergrund: Maßgeblich ist diese Tabelle, und sie führt nur, was hier wirklich liegt.

| Ordner/Datei | Phase | Quelle | Lizenz | Status |
|---|---|---|---|---|
| `assets/items/` (`copper_ore.png`, `iron_ore.png`, `copper_ingot.png`, `iron_ingot.png`, je 24×24 px) | 5b | Aus `public/assets/items/` des Referenzprojekts TheIdle kopiert; die ursprüngliche Quelle ist dort nicht dokumentiert | ungeklärt | ungeklärt |
| `assets/charakter/wizard/` (`Wizard_Idle.png`, `Wizard_Walk.png`, `Wizard_Cast.png`, `Wizard_Death.png`, `Wizard_Fireball.png`, Bilder 100×100 px, siehe `docs/sprites.md`) | 7a | Von Daniel abgelegt; byte-identisch mit `public/assets/charakter/wizard/` des Referenzprojekts TheIdle, dort ist die ursprüngliche Quelle nicht dokumentiert (die Quelle kennt nur Daniel) | ungeklärt | ungeklärt |
| `assets/boss/` (`Warlock_Walk.png`, `Warlock_Attack02.png`, `Warlock_Attack02_Effect.png`, `Warlock_Hurt.png`, `Warlock_Death.png`, Bilder 100×100 px, siehe `docs/sprites.md`) | 7a | Von Daniel abgelegt; byte-identisch mit `public/assets/bosses/` des Referenzprojekts TheIdle, dort ist die ursprüngliche Quelle nicht dokumentiert (die Quelle kennt nur Daniel) | ungeklärt | ungeklärt |
