---
name: paradox-script-syntax
description: Mastery of the Paradox/Jomini scripting language used by Crusader Kings III — writing syntactically and semantically correct events, decisions, character interactions, scripted effects/triggers, script values, on_actions, modifiers, and localization. Covers scopes and scope chains, limit blocks, save_scope_as, hidden_effect, trigger_if/else, list iterators (any_/every_/random_/ordered_), variables, and $PARAMETER$ substitution. Use this skill whenever writing or reviewing ANY CK3 script (.txt in common/ or events/, .yml localization) — even a one-line change — and whenever debugging why a script compiles but behaves wrongly.
---

# Paradox Script Syntax (CK3 / Jomini)

The scripting language of CK3. It looks like config, but it's a real language with evaluation contexts (scopes), two disjoint sublanguages (triggers vs effects), and sharp edges. This file covers the core; deep dives live in `references/`.

**Cardinal rule**: every trigger, effect, event target, and modifier name you write must exist in the current game version. Use the **api-schema-knowledge** skill to verify — never write from memory. Syntax below is stable; the *vocabulary* changes every patch.

## Language basics

- Blocks: `key = { ... }`; comparisons: `=`, `>`, `>=`, `<`, `<=`, `!=`; equality-check `==` exists in triggers.
- Comments: `#` to end of line. No block comments.
- `yes`/`no` are the booleans. Numbers may be negative/decimal. Strings quoted only when containing spaces/special chars (file paths, loc text).
- File-local constants: `@cooldown_years = 5` at top of file, used as `years = @cooldown_years`. Math form: `@[cooldown_years * 2]`.
- Case-sensitive. Duplicate keys in one block are usually allowed and mean "again" (e.g. two `modifier = { }` blocks).

## The two sublanguages: triggers vs effects

**Triggers** (conditions; read-only) live in: `trigger`, `is_shown`, `is_valid`, `limit`, `potential`, `ai_potential`, `is_valid_showing_failures_only`, `can_use`, and every `any_*` block.
**Effects** (mutations) live in: `effect`, `immediate`, `on_accept`, option bodies, `on_actions`' `effect`, scripted effects.

Never mix them: `add_gold = 100` inside a trigger block or `is_adult = yes` inside an effect block are both errors. Conditional logic differs by context:

| Context | Construct |
|---|---|
| Trigger block | `AND`/`OR`/`NOT`/`NOR`/`NAND`, `trigger_if = { limit = { <cond> } <then-conds> }` + `trigger_else_if`/`trigger_else` |
| Effect block | `if = { limit = { <cond> } <effects> }` + `else_if`/`else`; `random = { chance = 50 ... }`; `random_list = { 10 = {...} 90 = {...} }` |

`limit = { ... }` is **the** conditional gate inside effects and inside list iterators — it always contains triggers.

## Scopes — the evaluation context

Every block evaluates against a current scope object (character, title, province, culture, faith, war, scheme, activity, artifact, army, combat, dynasty, house, secret, story, travel_plan, holy_order, epidemic, legend, situation, accolade, task_contract, confederation, court_position, great_holy_war, casus_belli, inspiration, struggle, vassal_contract/obligation levels, and value/bool/flag pseudo-scopes).

- `root` = scope where execution started (event's target, decision taker, interaction actor).
- `this` = current scope; `prev` = previous scope in the chain.
- **Scope transitions**: writing an event-target name as a key changes scope for its block: `liege = { add_gold = 50 }`, `primary_title = { ... }`, `capital_county = { ... }`. Chains dot together: `root.capital_county.holder`, `liege.primary_title`.
- Literal links: `character:167` (history char id), `title:k_england`, `culture:norse`, `faith:catholic`, `province:496`, `religion:christianity_religion`.
- **Saved scopes**: `save_scope_as = mylord` (effect) → later `scope:mylord = { ... }` or `scope:mylord.primary_title`. In triggers use `save_temporary_scope_as`. Values: `save_scope_value_as = { name = x value = <script value> }`. Saved scopes live for the current event *chain*; name them with your mod prefix.
- `exists = scope:x` / `exists = liege` guards against missing targets. The `?=` operator is a safe scope transition: `top_liege ?= { ... }` silently no-ops when the target doesn't exist (plain `=` logs errors on nonexistent scopes in some contexts).
- `event_target:`-style long chains that repeat 3+ times → save a scope instead; it's faster and more readable.

Which transitions exist and what they output is version data — check `event_targets.log` via api-schema-knowledge.

## Lists: any_ / every_ / random_ / ordered_

For each list base (`_child`, `_vassal`, `_courtier`, `_ruler`, `_realm_county`, `_held_title`, ...):

- `any_<list>` — **trigger**: `any_child = { count >= 2 age >= 16 }` (conditions inside; extra params `count = all`, `percent >= 0.5`).
- `every_<list>` — **effect**: iterate all matching: `every_vassal = { limit = { opinion = { target = root value < 0 } } add_opinion = { ... } }`.
- `random_<list>` — **effect**: one random match: supports `limit` and `weight = { base = 1 modifier = { add = 10 <triggers> } }`.
- `ordered_<list>` — **effect**: pick by rank: `order_by = <script value>`, `position = 0` / `max = 5`, `check_range_bounds = no`.

`limit` goes **first** inside every_/random_/ordered_. Custom lists: `add_to_list`/`is_in_list`/`every_in_list = { list = x ... }` (temporary, current tick) and global variable lists.

## Variables

- `set_variable = { name = x value = 5 days/years = N }` (or `set_variable = x` for flag-style); on any scope object: `root.var:x`, check `has_variable`, compare `var:x >= 3`, `change_variable = { name = x add = 1 }`.
- Global/local: `set_global_variable`, `set_local_variable` (local = this event chain).
- Variable lists: `add_to_variable_list = { name = x target = scope:y }`, `is_target_in_variable_list`, `every_in_global_variable_list = { name = ... }`.
- Character flags are lighter than variables when you only need a boolean+timeout: `add_character_flag = { flag = x years = 5 }` / `has_character_flag = x`.

## Script values

Named math, defined in `common/script_values/`, usable anywhere a number is accepted (also inline as `value = { ... }` blocks):

```
mymod_bribe_cost = {
	value = 50                        # start
	add = monthly_character_income    # other values/targets allowed
	multiply = 2
	if = { limit = { has_trait = greedy } add = 25 }
	else = { add = 5 }
	min = 10  max = 500
	round = yes  # floor = yes / ceiling = yes
}
```

Evaluated in the *calling* scope; can open scope transitions inside (`liege = { add = ... }`). `value = x` first line resets; order matters top-to-bottom.

## Reuse: scripted effects/triggers with $PARAMETERS$

```
# common/scripted_triggers/mymod_triggers.txt
mymod_rival_values_trigger = {          # call: mymod_rival_values_trigger = { TARGET = liege }
	ai_energy < 0
	$TARGET$ = { ai_energy > 0 }
}
# common/scripted_effects/mymod_effects.txt
mymod_reward_effect = {                  # call: mymod_reward_effect = { AMOUNT = 100 }
	add_gold = $AMOUNT$
	add_prestige = $AMOUNT$
}
```

`$PARAM$` is raw token substitution — it can splice into names (`has_character_flag = seen_$EVENT$`). Optional params: `$PARAM|default$` is NOT supported in CK3 script (that's loc syntax) — instead document required params in a comment at the top (vanilla/AGOT convention). Scripted *modifiers* (`common/scripted_modifiers/`) are the same idea for weight/chance math.

## Tooltip control (in effects)

- `hidden_effect = { ... }` — execute without showing in tooltip (housekeeping: flags, scope saves, variable bookkeeping).
- `show_as_tooltip = { ... }` — show WITHOUT executing (advertise an outcome that `immediate` already applied or a later event applies).
- `custom_tooltip = key` (trigger or effect context) — show loc text instead of auto-generated tooltip; effects version: `custom_tooltip = { text = key <hidden effects> }`.
- `custom_description = { text = key ... }` — trigger equivalent wrapping real conditions.
- Standard pattern: do the real work in `immediate = { hidden_effect = { ... } }`, show the player-facing summary in options via `show_as_tooltip`.

## Common pitfalls (memorize these)

1. **Trigger in effect block / effect in trigger block** — the #1 error class after invented names.
2. `limit` outside an `if`/iterator/`trigger_if` — `limit` is only legal there.
3. Missing `exists` / `?=` guard: `liege = { ... }` on an unlanded character logs errors every tick when used in always-on contexts (modifiers, ai_will_do).
4. `random_list` weights are integers, options are blocks: `random_list = { 10 = { effect } }`, and `modifier = { add/factor ... }` adjusts weights inside each option.
5. Comparing traits: `has_trait = brave`, never `trait = brave` (that's the old CK2 form).
6. Opinion checks are blocks: `opinion = { target = root value >= 50 }`.
7. `trigger_event = { id = mymod.0001 days = 3 }` for delays; bare `trigger_event = mymod.0001` fires instantly-ish (end of current execution, same day).
8. Events must have their **namespace declared** in the same file: `namespace = mymod` and ids `mymod.0001`.
9. `is_shown` (visibility) vs `is_valid` (clickability) in decisions; use `is_valid_showing_failures_only` for conditions that should display as a checklist.
10. Percentages are 0–1 fixed point in most script (`percent >= 0.5`), but 0–100 in `chance_to_happen` and `random = { chance = }`.
11. Loc keys with dynamic text use loc **functions** `[ROOT.Char.GetName]` — square brackets in `.yml` only, never in `.txt` script.
12. Mergeable on_action lists such as `events`, `random_events`, and `on_actions` **append**; redefining `trigger` or `effect` on a vanilla on_action clobbers vanilla behavior and logs errors. Chain a custom on_action instead (see `references/on-actions.md` and the ck3-modding-expert skill).
13. Weight/AI blocks (`ai_will_do`, `weight`, `ai_chance`) take `base`, then `modifier = { add/factor = N <triggers> }` — `factor = 0` vetoes.
14. Booleans from scope: `always = scope:my_bool` works; `scope:my_bool = yes` also works in triggers.

## Where to go deeper

| Topic | File |
|---|---|
| Full event anatomy (types, portraits, themes, options, after, widgets) | `references/events.md` |
| Decisions & character interactions | `references/decisions-interactions.md` |
| Localization syntax (functions, $vars$, #formatting, icons, custom loc) | `references/localization.md` |
| On_actions wiring patterns | `references/on-actions.md` |

Real working examples in bulk: vanilla `events/`, `common/scripted_effects/`, `common/script_values/` (paths in workspace AGENTS.md), and AGOT for advanced patterns. When unsure how a construct behaves, **find it used in vanilla 1.19 script and copy the shape.**
