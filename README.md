![WoW Forever 1.60.1](https://img.shields.io/badge/WoW%3A%20Forever-1.60.1%20%7C%20Interface%2016001-0A192F?style=for-the-badge&labelColor=F5A623)
![Blizzard TOS Compliant](https://img.shields.io/badge/Blizzard%20TOS-100%25%20Compliant-10B981?style=for-the-badge&labelColor=0A192F)
![100% Free MIT](https://img.shields.io/badge/License-MIT%20Free%20Forever-00AEFF?style=for-the-badge&labelColor=0A192F)
![CurseForge Downloads](https://img.shields.io/curseforge/dt/1870035?style=for-the-badge&logo=curseforge&color=F5A623&labelColor=0A192F)

# ForeverWaves — WoW: Forever Wave Planner & Gantt Chart

Standalone multi-alt Wave Leveling Planner, deterministic Roster Optimizer, native In-Game Project Plan / Gantt Chart, and Auto-Targeting Questie HUD built **exclusively for World of Warcraft: Forever (`1.60.1` / `Interface 16001`)**.

- **CurseForge Listing:** [curseforge.com/wow/addons/foreverwaves](https://www.curseforge.com/wow/addons/foreverwaves) (`Project ID 1870035`, `v1.1.0`)

- **100% Free Forever (MIT)** & **100% Blizzard TOS-compliant** (visual guidance and manual clicks only; zero gameplay automation, zero runtime HTTP).
- **Zero-Conflict WOWEngine Companion:** Automatically bridges cleanly via `_G.WOWEngineModules["ForeverWaves"]` when installed alongside **WOWEngine** (shares live theme & plan state, suppresses duplicate minimap buttons & HUD bars, and performs a one-time non-destructive import from `WOWEngineDB`).

## Key Features

- **Simplified 3-Step Wave Plan Wizard (`/waveplan`):** Pick from 5 built-in presets (*IllusoryBias 18 Full Completionist*, *Fast 4-Char Fuel Core*, *8-Char Profession & Sub-Spec Core*, *9-Char All Classes*, *Custom*) or toggle 4 simple checkboxes (*All 9 Classes*, *All 4 Faction Races*, *Every Spec — No Respec*, *Every Profession & 7 Crafting Sub-Specs*) with full Horde & Alliance 1:1 parity.
- **Groups x Waves x Phases Dashboard (`/waves` / `/fw`):** Expandable Groups of 4 (`G1 Fuel -> G2 Anvil -> G3 Loom -> G4 Foundry -> G5 Sanctum`) tracking live auto-detected completion across **5 Macro Waves (`W1–W5`) x 19 Atomic Phases (`P1.1–P5.3`)**, including all 7 WoW: Forever quest-locked crafting sub-specs (`Armorsmith`, `Weaponsmith`, `Gnomish Eng`, `Goblin Eng`, `Elemental LW`, `Tribal LW`, `Dragonscale LW`).
- **Native In-Game Gantt Chart (`/gantt`):** Pooled-row `920 x 560` timeline with collapsible Group/Character rows, All-5-Waves & Active-Wave-Phases zoom modes, color-coded completion bars, a vertical gold Active Milestone Marker Line, supply-chain flow legend, and rich hover tooltips.
- **Auto-Targeting Questie HUD (`/fw hud`):** Automatically focuses the lowest incomplete `Group -> Wave -> Phase` (`Leapfrog` horizontal rested rotation or `Vertical` sprint, plus `[Auto]`/`[Pin]` toggle).
- **4-Step Interactive Quick-Start Guide (v1.1.0):** Built-in walkthrough covering the Plan Wizard, Groups x Waves x Phases Dashboard, Gantt Chart, and Auto-Targeting HUD — re-open anytime via **`? Guide`** or `/fw guide`!
- **Dual Visual Themes (`/fw theme`):** Switch live without `/reload` between **IllusoryBias Navy & Gold** and **Standard WoW** styling.

## Slash Commands

- `/waves` or `/fw` — Toggle Groups x Waves x Phases Dashboard
- `/gantt` — Toggle Wave Project Plan & Gantt Chart
- `/waveplan` — Open Simplified 3-Step Wave Plan Builder Wizard
- `/fw theme` — Switch IllusoryBias Navy/Gold vs. Standard WoW theme
- `/fw hud` — Toggle Auto-Targeting Questie HUD
- `/fw guide` or `/waves guide` — Open the 4-Step Interactive Quick-Start Guide
