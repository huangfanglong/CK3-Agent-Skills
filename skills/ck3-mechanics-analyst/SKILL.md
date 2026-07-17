---
name: ck3-mechanics-analyst
description: Deep understanding of Crusader Kings III game systems — realm management, laws and vassal contracts, warfare and men-at-arms, schemes and intrigue, religion and faith doctrines, culture and traditions, character traits, lifestyle perks, succession, activities, court, artifacts, legends, epidemics, situations, and landless adventurers — including which files own each system, how systems interconnect, and how to design new mechanics that are fun and balanced. Use this skill whenever designing a new CK3 mod mechanic, rebalancing an existing one, answering "how does system X work under the hood", or deciding which vanilla system to build a feature on top of.
---

# CK3 Mechanics Analyst

System-level understanding of CK3 systems through 1.19 "Scribe": what each mechanic does, where it lives in `common/`, how systems hook into each other, and how to design changes that are balanced and fun. Resolve vanilla through `CK3_GAME_DIR` and optional AGOT examples through `CK3_AGOT_DIR`; verify both against the user's installed version.

## How to analyze any system (the method)

1. **Read the `.info` schema** in the owning `common/` folder (e.g. `_traits.info`, `_decisions.info`).
2. **Read 1-2 vanilla definitions** end-to-end — vanilla is the design document.
3. **Trace the hooks**: grep `common/on_action/` for the system's on_actions; grep `events/` for its event namespaces; check `common/scripted_effects/` for its helper effects.
4. **Check AGOT's version** of the same folder to see how a big mod extends/replaces it.
5. Only then design. Most "new mechanics" are best built as a *composition* of existing primitives (traits + modifiers + events + decisions + on_actions) rather than new databases.

## System map — owner folders and interconnections

Full per-system detail: `references/systems.md`. Summary table:

| System | Owner folder(s) in `common/` | Key hooks |
|---|---|---|
| Traits | `traits` (monolithic `00_traits.txt`) | opinion, AI values (`ai_boldness`…), `culture_modifier`, education tracks, trait flags checked everywhere |
| Lifestyles & perks | `lifestyles`, `lifestyle_perks`, `focuses` | XP via `add_<x>_lifestyle_xp`, perk trees gate effects/schemes/decisions |
| Realm: laws | `laws` | succession + authority; `can_pass`, `on_pass`, costs |
| Vassal relations | `subject_contracts` (was vassal_contracts), `vassal_stances`, `opinion_modifiers` | taxes/levies; stance-driven AI |
| Government | `governments`, `government flags` | gates most mechanics via `government_has_flag` |
| Landless/nomad (1.18-1.19) | `domiciles`, `confederation_types`, situations | adventurers, nomads; `situation/` for steppe |
| Titles & de jure | `landed_titles`, `history/titles` | tier system, capital, laws on titles |
| Council | `council_positions`, `council_tasks` | tasks fire events, modifiers |
| Court | `court_positions`, `court_amenities`, `court_types`, `courtier_guest_management` | grandeur, positions grant modifiers/effects |
| Schemes | `schemes` + `events/scheme_events` | phases since 1.10: `odds`, agents, secrecy, `on_phase_completed` |
| Secrets & hooks | `secret_types`, `hook_types` | blackmail economy; secrets fuel schemes |
| Warfare | `casus_belli_types`, `men_at_arms_types`, `combat_effects`, `ai_war_stances` | CB = war goal + cost + outcome effects; MaA counters; terrain |
| Religion | `religion/` (doctrines, holy sites, fervor, GHW) | doctrines gate marriage/crime/gender rules globally |
| Culture | `culture/` (pillars, traditions, innovations, eras) | traditions = modifier bundles + parameter flags; innovations gate tech |
| Succession | `succession_election`, `succession_appointment`, title laws | partition dynamics drive early-game difficulty |
| Dynasty | `dynasty_legacies`, `dynasty_perks`, `house_unities`, `house_aspirations` | renown economy |
| Activities | `activities/` | phased events, options, pulse actions; travel integration |
| Travel | `travel` | danger events, entourage |
| Artifacts | `artifacts` + `events/artifacts` | creation via inspirations, modifiers while equipped |
| Legends (1.11) | `legends` | promotion economy, provinces spread |
| Epidemics (1.12) | `epidemics` | province infection, resistance |
| Struggles | `struggle` | phase-shifting regional rule changes |
| Situations (1.18+) | `situation/` | regional multi-actor frameworks (steppe) |
| Legitimacy (1.11) | `legitimacy` | levels gate vassal behavior |
| Economy | `buildings`, `holdings`, `great_projects` (AGOT), `raids` | building slots, terrain gating |

## Design principles for new mechanics

**Currency framing.** CK3 balance is exchange rates between currencies: gold, prestige, piety, renown, stress, opinion, hooks, legitimacy, time (cooldowns), and opportunity cost. A new mechanic should consume at least one currency and produce another at a rate comparable to vanilla equivalents. Calibrate by finding the closest vanilla analogue and pricing within ±50% of it (e.g. a new decision granting a strong 10-year modifier should cost like `meditate_in_seclusion`, not like a minor sway).

**Choose the cheapest adequate primitive.** Escalation ladder: static modifier → trait → decision → event chain on a pulse → character interaction → activity → scheme → new database object (law, government…). Each step up costs more dev/compat effort. A "become a pirate" feature is a trait + decision + a few pulse events, not a new government type — unless it must change taxation/succession rules.

**AI must play it.** Every player-facing option needs `ai_will_do`/`ai_chance`/`ai_potential` tuned so AI uses it *sometimes*: vanilla's pattern is base 10-100 with trait-driven `add` modifiers and `factor = 0` vetoes for nonsense cases. A mechanic only the player uses warps balance in the player's favor; a mechanic the AI spams floods the log and the world. Sanity-test: observe-mode a few years and watch frequency.

**Stress is the personality tax.** Options that contradict a character's traits should carry `stress_impact` (vanilla scale: minor ≈ 10-25, medium ≈ 35, major ≈ 50+ via named script values like `medium_stress_impact_gain`). This is CK3's core "roleplay enforcement" loop — new content that ignores it feels flat.

**Snowball control.** Vanilla brakes: partition succession, short reigns legitimacy dips, decadent-dynasty drift, scheme secrecy caps, MaA maintenance, tyranny, dread decay. When adding player power (new perk tree, MaA type, income), add a counterweight in the same system or the mid-game becomes a victory lap. Multiplicative modifiers compound across systems — prefer additive where possible and keep multipliers ≤ ×1.2 for stackable sources.

**Fun = decisions under tension**, not bigger numbers: the best CK3 mechanics offer 2-4 options where each is right for *some* character (trait/stress/currency trade-offs), produce stories (chains with consequences that resurface years later via flags/variables + delayed events), and surface through existing UI (decisions panel, interactions, event windows) rather than requiring the player to remember hidden state.

**Balance checklist for any new content:**
- [ ] Priced against nearest vanilla analogue (cost, cooldown, magnitude)
- [ ] AI weights present and observed in test (not never, not every-time)
- [ ] Stress impacts on personality-contradicting options
- [ ] Counterweight for added player power
- [ ] Works for AI-vs-AI (world doesn't degenerate in observer mode over 50 years)
- [ ] Scales across game stages (tribal count vs empire; 867 vs 1178 start)
- [ ] No exploit loop (repeatable action with net-positive currency conversion and no cooldown)

## When designing, steal from AGOT

AGOT implements: dragons (trait+artifact+event ecosystem, 16 effect files), colonization (decision+on_action+event slice), battlefield duels, coronations, house aspirations (custom database), great projects, wildfire, plus rebalanced vanilla systems — each is a masterclass in composing primitives. Find their closest feature to yours and read its file slice (`agot_<feature>_*` across `on_action/`, `scripted_effects/`, `events/`).

For scripting the design → **paradox-script-syntax**; for file placement → **ck3-modding-expert**; for verifying every symbol → **api-schema-knowledge**.
