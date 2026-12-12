# Changelog

## 1.0.0 (2026-12-12 — Initial Standalone Release for WoW: Forever 1.60.1)

- **Standalone Modular Architecture (`ForeverWavesCompat.lua`, `ForeverWaves.toc`)**:
  - Built exclusively for **World of Warcraft: Forever (`1.60.1` / `Interface 16001`)** with own `ForeverWavesDB` alt/profession/sub-spec scanner, optional Altoholic/DataStore reader, dual IllusoryBias Navy/Gold & Standard WoW theme engine, and one-time non-destructive import from `WOWEngineDB`.
  - Wired universal **`_G.WOWEngineModules["ForeverWaves"]`** zero-conflict single-instance bridge (automatically suppresses duplicate minimap buttons & HUD bars and syncs theme/plan state when installed alongside `WOWEngine`).
- **Portable Core Modules (`WavePlannerEngine.lua`, `WaveGanttUI.lua`, `WavePlannerUI.lua`)**:
  - Included byte-identical `WavePlannerEngine.lua` (5 presets, 4 toggles, 18-character / 27-spec / 7-sub-spec Horde & Alliance parity, 5 Waves x 19 Phases, 3-step `/waveplan` wizard) and `WaveGanttUI.lua` (`920 x 560` pooled native `/gantt` timeline).
  - Included cleanly decoupled `WavePlannerUI.lua` (`/waves` / `/fw` Groups x Waves x Phases Dashboard, auto-targeting Questie HUD, standalone minimap button, strictly `HIGH` strata + `SetToplevel(true)`, `0` `DIALOG` frames).
