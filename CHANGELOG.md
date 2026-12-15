# Changelog

## 1.1.0 (2026-12-15 — Simple 4-Step Interactive Quick-Start Tutorial & Suite Guide API — FU-107)

- **Simple 4-Step Interactive Walkthrough (`ForeverWavesGuideFrame` — `WaveGanttUI.lua`, `WavePlannerUI.lua`, `ForeverWavesCompat.lua`):**
  - Added a clean, draggable, dual-theme **`ForeverWavesGuideFrame`** (`HIGH` strata, `SetToplevel(true)`, `0` overlaps) guiding players in 4 quick steps: (1) 3-Step Plan Wizard & Presets, (2) Groups x Waves x Phases Dashboard, (3) Native In-Game Gantt Chart & Leapfrog Rotation, and (4) Auto-Targeting HUD & Quick Commands with 1-click **`Open Plan Wizard`** and **`Open Gantt Chart`** launchers.
  - Added **`? Guide`** header buttons on BOTH the Wave Dashboard and Gantt Chart, **`/fw guide`** / **`/waves guide`** slash commands, and `ForeverWaves Guide` in `IllusoryBiasHub`.
  - Exposed unified **`ForeverWaves:ShowGuide(step)`** (`NS:ShowGuide` / `WaveGantt:ShowGuide`) for 1-click launching from **`WOWEngine v1.62.0`**'s Core Tutorial Hub, with a smart first-open standalone guard (`"Don't show automatically again"` checkbox; auto-skips when hosted inside `WOWEngine` for zero login-spam popups!).

## 1.0.4 (2026-12-13 — Shared IllusoryBiasHub 3-Tier Minimap Hub, Custom Minimap Emblem & WOWEngine v1.61.11 Parity)

- **Shared 3-Tier Minimap Governance (`IllusoryBiasHub.lua` rev 1 — `ForeverWaves.toc`, `WavePlannerUI.lua`)**:
  - Bundled byte-identical **`IllusoryBiasHub.lua`** (matching **`WOWEngine v1.61.11`** and **`Snuggies v1.0.13`**): displays ForeverWaves' custom round emblem (`Media/ForeverWaves-Icon.tga`) when solo, auto-combines with other IllusoryBias standalones into a single Suite Hub button when 2+ standalones run without `WOWEngine` (+ `/fw separate` opt-out toggle), and cleanly yields to `WOWEngine`'s round emblem when `WOWEngine` is installed.
  - Registered `Wave Planner 2.0` and `Wave Project Plan & Gantt Chart` dynamically into `_G.IllusoryBiasHub:RegisterMatrixCard(...)` for seamless dynamic Matrices Hub integration.

## 1.0.3 (2026-12-13 — AddOn List Grouping, Custom Round TGA Icon & WOWEngine_Waves Sub-Addon Parity)

- **Native AddOn List Grouping & Custom Icon (`ForeverWaves.toc`, `Media/ForeverWaves-Icon.tga`)**:
  - Added `## Group: WOWEngine`, `## Category: Quests`, and custom `128x128` uncompressed 32-bit RGBA emblem **`Media/ForeverWaves-Icon.tga`** (`## IconTexture: Interface\AddOns\ForeverWaves\Media\ForeverWaves-Icon`) so standalone **ForeverWaves** groups cleanly under `WOWEngine` with a crisp round icon in the WoW: Forever (`16001`) AddOn List.
- **Zero-Conflict `WOWEngine_Waves` Sub-Addon Parity (`WavePlannerEngine.lua`, `WaveGanttUI.lua`)**:
  - Extended the single-instance standalone guard to detect both `WOWEngine` and the new modular `WOWEngine_Waves` sub-addon (`addonName == "WOWEngine" or addonName == "WOWEngine_Waves"`), preserving 100% SHA-256 byte-identical parity with **`WOWEngine v1.61.9`** and zero CurseForge folder collision.

## 1.0.2 (2026-12-12 — ERR-061 Mage Comprehension Detection & P1.4 Clarity Fix)

- **Fixed Mage `Comprehension` Detection (`ERR-061` — `ForeverWavesCompat.lua`, `WavePlannerEngine.lua`)**:
  - Added `"Comprehension"`, `"Lockpicking"`, and `"Poisons"` to `SECONDARY_PROF_SET` in `ForeverWavesCompat.lua` plus `C_TradeSkillUI.GetAllProfessionTradeSkillLines()` and `"Comprehend Scroll"` spellbook fallbacks so Mage Comprehension is always detected even when Skills tab headers are collapsed.
  - Updated `WavePlannerEngine.lua` `P1.4` wording to **`"Train Comprehension (Mage Char Lv 6+)"`** and synced byte-identically with **`WOWEngine v1.61.4`**.

## 1.0.1 (2026-12-12 — Event-Burst GC Optimization, Zero-Closure Pooling & WOWEngine v1.61.3 Parity)

- **Quest-Burst GC Optimization (`OPT-2` — `WavePlannerUI.lua`)**:
  - Skipped redundant `ScanCurrentPlayer()` calls on bursty `QUEST_LOG_UPDATE` ticks and coalesced skill, level, and rested-XP scans inside the `0.25s` debounced `ScheduleQuestieDockRefresh()` pass (>95% reduction in event-burst allocations).
- **Zero-Closure Pooled UI Handlers (`OPT-4` — `WavePlannerUI.lua`, `WavePlannerEngine.lua`)**:
  - Bound `OnClick`, `OnEnter`, and `OnLeave` scripts once when pooled dashboard phase pills and wizard rows are created (`0` closures allocated per refresh).
- **Zero-Conflict Bridge & `WOWEngine v1.61.3` Parity (`ForeverWavesCompat.lua`, `WavePlannerEngine.lua`, `WaveGanttUI.lua`)**:
  - Kept `WavePlannerEngine.lua` and `WaveGanttUI.lua` 100% SHA-256 byte-identical with `WOWEngine v1.61.3`.

## 1.0.0 (2026-12-12 — Initial Standalone Release for WoW: Forever 1.60.1)

- **Standalone Modular Architecture (`ForeverWavesCompat.lua`, `ForeverWaves.toc`)**:
  - Built exclusively for **World of Warcraft: Forever (`1.60.1` / `Interface 16001`)** with own `ForeverWavesDB` alt/profession/sub-spec scanner, optional Altoholic/DataStore reader, dual IllusoryBias Navy/Gold & Standard WoW theme engine, and one-time non-destructive import from `WOWEngineDB`.
  - Wired universal **`_G.WOWEngineModules["ForeverWaves"]`** zero-conflict single-instance bridge (automatically suppresses duplicate minimap buttons & HUD bars and syncs theme/plan state when installed alongside `WOWEngine`).
- **Portable Core Modules (`WavePlannerEngine.lua`, `WaveGanttUI.lua`, `WavePlannerUI.lua`)**:
  - Included byte-identical `WavePlannerEngine.lua` (5 presets, 4 toggles, 18-character / 27-spec / 7-sub-spec Horde & Alliance parity, 5 Waves x 19 Phases, 3-step `/waveplan` wizard) and `WaveGanttUI.lua` (`920 x 560` pooled native `/gantt` timeline).
  - Included cleanly decoupled `WavePlannerUI.lua` (`/waves` / `/fw` Groups x Waves x Phases Dashboard, auto-targeting Questie HUD, standalone minimap button, strictly `HIGH` strata + `SetToplevel(true)`, `0` `DIALOG` frames).
