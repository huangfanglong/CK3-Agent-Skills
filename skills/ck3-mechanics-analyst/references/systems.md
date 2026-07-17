# CK3 Systems Deep Reference (1.19)

Per-system notes: what it does, owner files, how it hooks into the rest of the game, modding leverage points, and balance notes. Treat paths as relative to the installed `CK3_GAME_DIR`.

## Characters & identity

### Traits (`common/traits/00_traits.txt`, ~16.5k lines)
- Categories: `personality` (AI values + opinion + compatibility), `education` (5 tracks × 4 levels, `group`/`level` keys), `lifestyle` (from perk trees), `commander`, `health`/`physical` (genetic: `genetic = yes`, inheritance chances, `birth =` chance), `fame`, `descendant_of`, plus leveled trait *tracks* (e.g. blademaster-style `track = { 25 = {...} }`).
- Key fields: skill modifiers, `same_opinion`/`opposite_opinion`/`compatibility`, `ai_energy/ai_boldness/ai_compassion/ai_greed/ai_honor/ai_rationality/ai_sociability/ai_vengefulness/ai_zeal` (−100..100, drive ALL AI personality math), `culture_modifier`/`faith_modifier` (parameter-gated), `flag` (checked by script elsewhere), `desc` composition, `ruler_designer_cost`.
- Balance: personality traits keep skill mods within ±4; opinion within ±20; AI values are the real behavioral lever. New genetic traits: mind the reinforcement economy (pos/neg compat constants at file top).
- Interconnects: stress_impact blocks reference trait keys; events branch on traits everywhere; traditions/doctrines gate on trait flags.

### Lifestyles (`lifestyles`, `lifestyle_perks`, `focuses`)
- 5 lifestyles × 3 trees × 9 perks + capstone trait. XP from focus (passive) + events + `add_X_lifestyle_xp`.
- Perk fields: `tree`, `position`, `parent`, `effect`/`character_modifier`, `can_be_picked`.
- Balance: a perk ≈ one moderate permanent modifier OR one unlocked action. Capstones = build-defining. Vanilla pace: ~1 perk/2-3 years; don't inflate XP without extending trees.
- AGOT adds whole trees — copy their tree file structure if adding one.

### Dynasties & houses (`dynasty_legacies`, `dynasty_perks`, `house_unities`, `house_aspirations` [AGOT custom], `dynasty_houses`)
- Renown economy: living adult members + title tiers → renown/month → legacy tracks (permanent, dynasty-wide).
- House unity (1.11, clan gov): unity level gates house interactions.
- Balance: legacies are forever — vanilla keeps per-perk power ≈ half a tradition.

## Realm & politics

### Titles (`landed_titles`, `history/titles`)
- Nested de jure tree `e_ > k_ > d_ > c_ > b_`; county capital baronies; `capital =`, title flags, `can_create` triggers, elective-succession `title_history`.
- Landless titular titles: `landless = yes`; mercenaries/holy orders are titles with `special` blocks.

### Laws (`laws`)
- Groups (crown authority, succession, gender, tribal obligations); fields: `can_pass`, `pass_cost`, `on_pass`, `succ =` for succession laws, `modifier`.
- Succession realm laws vs title succession laws differ — title laws applied via `add_title_law`.

### Vassal contracts → subject contracts (`subject_contracts` since 1.16-ish; check folder)
- Per-vassal obligation sliders (taxes/levies) + special contracts (scutage, march, palatinate); fields: obligation levels with `tax`/`levies`/`vassal_opinion`, `flag`s.
- Feudal only; clan uses tax jurisdictions (tax_slots), tribal uses raid/prestige economy, administrative (1.16) uses governorships + influence, nomadic (1.18) uses herd + confederations.

### Governments (`governments`)
- Mostly flag-bags: `government_has_flag government_is_X` gates content everywhere. Creating a new government is heavyweight (needs vassal-relationship, succession, UI support) — prefer flags + parameter checks on an existing one unless doing a total conversion.

### Council (`council_positions`, `council_tasks`)
- Positions: `skill`, `auto_fill`, valid-holder triggers, `modifier` to liege. Tasks: progress, `on_finish_task_effect`, monthly events. Spouse councillor is a position.

### Court (`court_positions`, `court_amenities`, `court_types`, royal court grandeur)
- Court positions: salary (`salary`), aptitude formula, holder modifiers, `is_shown`/valid triggers, revoke/appoint effects. Cheap way to add flavor roles.
- Grandeur: amenity costs vs expectations by tier; court type bonuses.

### Legitimacy (`legitimacy`, 1.11)
- 5 levels; gained by matching expectations (wars won, marriages, activities), lost by defeats/low-born succession. Gates: vassal refusal behaviors, faction appetite. New content granting legitimacy should be rare/expensive — it's a strong currency.

## Intrigue

### Schemes (`schemes`, reworked 1.10 phases)
- Fields: `category` (hostile/contract/personal), `target_type`, `phases_per_agent_charge`, `odds_prediction` base + modifiers, agent slots + `agent_join_chance`, `valid_agent`, secrecy, `on_phase_completed`/`on_completed`/`on_exposed` firing event chains, `illegal`/discovery.
- Scheme events live in `events/scheme_events/`; the scheme object is a scope (`scheme_target`, `scheme_owner`).
- Balance: success odds vanilla-capped (~95); counterweight = secrecy exposure → hooks/rivalries/tyranny.

### Secrets & hooks (`secret_types`, `hook_types`)
- Secrets: `category`, is_shunned/criminal per faith doctrines, exposure effects. Hooks: weak (one favor) vs strong (indefinite leverage), `expiration_days`.
- Blackmail economy: a new secret type instantly integrates with existing blackmail/expose interactions — very high leverage for flavor mods.

## Warfare

### Casus belli (`casus_belli_types`, `casus_belli_groups`)
- Fields: `group`, `allowed_for_character`/`allowed_against_character`, `valid_to_start`, target validation, `cost` (prestige/piety/gold), `on_declaration`, `on_victory/defeat/white_peace` (+`_desc`), `war_name`, ticking-warscore `max_ticking_war_score`, `ai_score`.
- Outcome effects run in war scope with `scope:attacker`, `scope:defender`, `scope:claimant`.
- Balance: CB cost ≈ value of what's won; conquest CBs are gated by innovations/doctrines/government — respect those gates or AI blobs.

### Men-at-arms (`men_at_arms_types`)
- Fields: `type` (skirmishers/heavy_infantry/pikemen/archers/light_cavalry/heavy_cavalry/archer_cavalry/camel_cavalry/elephant_cavalry/siege_weapon), `damage`/`toughness`/`pursuit`/`screen`, terrain modifiers (`terrain_bonus`), counters, `buy_cost`/`low_maintenance_cost`/`high_maintenance_cost`, `stack`, `can_recruit` (culture/innovation/faith gates).
- Counter triangle is the balance backbone: new MaA must counter something and be countered, and cost-per-effective-damage should track vanilla peers (compare with `huscarls`, `cataphracts`).

### Combat (`combat_effects`, terrain, commander traits, advantage)
- Advantage sources: commander martial, traits, terrain, MaA `counter`; phase events (`combat_phase_events`) add flavor + wounds/kills.

## Faith & culture

### Religion (`common/religion/`)
- Hierarchy: religion family → religion → faith. Faiths: doctrines (marriage, crime, gender, clergy, pluralism, special tenets ×3), holy sites (modifiers), fervor, `religious_head`, GHW eligibility, virtues/sins (trait links!).
- Tenets are the flavor engine (e.g. `human_sacrifice`, `communal_identity`) — a new tenet = doctrine block with `parameters` + modifiers; parameters are checked by script/events across the game (`has_doctrine_parameter`).
- Faith creation/reformation costs piety by deviation count. Balance new tenets against vanilla power tier (warmonger/communion strong; esotericism flavor).

### Culture (`common/culture/`)
- Pillars (heritage, language, martial custom, ethos) + traditions (up to 5, each: `parameters` flags + `character_modifier`/`culture_modifier`/`county_modifier` + `cost`) + innovations (era-gated tech unlocking CBs/MaA/laws/buildings) + eras.
- Hybridization/divergence mechanics driven by acceptance + costs.
- Tradition design: parameters gate content (grep vanilla for `has_cultural_parameter`); cost formula uses "piety-like" prestige scaling; strong traditions pair a nerf (e.g. `warrior_culture`: +prowess, no_defensive_advantage-like tradeoffs).

## Succession

- Title succession laws (partition variants, primogeniture family, elective systems, appointment (1.16 admin)) in `laws` + `succession_election` (elective: `elector_vote_strength` script-value-driven candidate scoring) + `succession_appointment`.
- Player-experience note: succession is THE difficulty system pre-primogeniture. Mods easing it (e.g. early primogeniture decision) should price it very high — it removes the core mid-game brake.
- `on_death` inheritance hooks; disinherit/designate-heir interactions consume renown.

## World & narrative systems

### Activities (`common/activities/`, DLC-heavy)
- Structure: `activity_type` with phases, `options` (player picks at planning), guest invites, locales (court DLC), pulse_actions (random flavor during phases), `on_enter_phase`/`on_complete` effects, cost scaling by grandness (activity intents!).
- Heavyweight but the richest framework for "event-driven gatherings" — copy `feast` or `hunt` wholesale and mutate.

### Travel (`common/travel/`)
- Travel plans, danger by terrain, entourage options, travel events (`events/travel_events`). New travel_option = cheap immersion content.

### Artifacts (`common/artifacts/`, `history/artifacts`)
- `artifact_type` (slot: equipped/court), visuals, rarity, durability/maintenance, modifiers, `artifact_claim` logic. Created via `create_artifact` effect + inspirations system (`inspirations`).
- Balance: equipped-slot competition is the natural cap; court artifacts stack — watch aura-style bonuses.

### Legends (1.11, `legends`)
- Legend seeds → promotion (gold/piety/prestige) → spread over provinces → completion bonus + chronicle. `legend_type`, quality tiers, `is_valid_protagonist`, on_completion.

### Epidemics (1.12, `epidemics`)
- `epidemic_type`: infection chance, fatality, character/province modifiers, outbreak on_actions, waning. The Black Death is special-cased with its own historical outbreak handling.

### Struggles (`struggle/`) & Situations (`situation/`, 1.18)
- Struggles: regional phase machines (Iberia, Persia); phases change CB/interaction/decision availability via `parameters`. Involvement lists.
- Situations: newer multi-actor regional framework (steppe 1.18); sub-regions with per-region phases. Check `_situations.info` — this is the modern tool for "regional living world" mods.

### Stories (`story_cycles/`)
- Per-character background state machines with timed effect groups — the standard tool for "this thing evolves over years" (pet, ward arc, building project). Cheap and save-safe.

## Economy

### Holdings & buildings (`holdings`, `buildings`)
- Holding types fix building slots; buildings: era/innovation gates, terrain gates, cost/time, county/holder modifiers, `next_building` chains.
- Adding buildings to existing holdings requires whole-file override of `common/holdings/` (see ck3-modding-expert).
- Balance: vanilla building ROI ≈ 30-80 years payback; special buildings (unique sites) break this deliberately.

### Raids (`raids`) & tribal economy
- Tribal plays prestige-as-currency; raiding gated by `can_raid` scripted rules.

## AI behavior levers (cross-cutting)

- Per-character: trait `ai_*` values; `ai_will_do` on nearly every actionable object; `ai_accept` with `opinion_modifier`/`compare` blocks on interactions.
- Strategic: `ai_war_stances`, `ai_goaltypes`, war `ai_score`.
- The reliable way to make AI use new content: model `ai_will_do` on the closest vanilla analogue, then observe-test; don't invent weight scales.
