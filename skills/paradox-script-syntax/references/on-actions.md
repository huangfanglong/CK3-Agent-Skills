# On_Actions — Wiring Script to Game Occurrences (CK3 1.19)

`common/on_action/` files connect engine/game happenings to your events and effects. The full list of engine-invoked on_actions with their root scopes and provided scopes is in `logs/on_actions.log` (regenerate with console `script_docs`). Never guess an on_action's name or scopes — check the log.

## Anatomy

```
on_birth = {                     # an ENGINE on_action (name fixed, root = newborn)
	trigger = { ... }             # gate (don't redefine on vanilla ones!)
	weight_multiplier = { base = 1 ... }
	events = { mymod.0001 }       # always fired (if event trigger passes)
	random_events = {
		chance_to_happen = 25      # % chance any fires at all
		chance_of_no_event = { value = 0.3 }  # alternative form
		100 = mymod.0002           # weighted pick
		50  = mymod.0003
		1000 = 0                   # weighted "nothing happens"
	}
	first_valid = { mymod.0004 mymod.0005 }   # first whose trigger passes
	on_actions = { mymod_birth_extra }        # chain to custom on_actions
	first_valid_on_action = { ... }
	random_on_action = { ... }
	effect = { ... }              # raw effects
	fallback = other_on_action    # if nothing valid
}

mymod_birth_extra = {            # CUSTOM on_action — you own it fully
	trigger = { ... }
	effect = { ... }
}
```

## The append rule (critical)

Across vanilla + all mods, for the **same** on_action name: `events`, `random_events`, `first_valid`, `on_actions` lists **append**; `trigger` and `effect` **override** (with errors). Therefore:

- **Adding behavior to a vanilla on_action** → append a custom on_action:

```
# common/on_action/mymod_on_actions.txt
on_birth = { on_actions = { mymod_on_birth } }
mymod_on_birth = {
	trigger = { ... }
	effect = { ... }
}
```

- **Custom on_actions you define** are yours; put trigger/effect directly in them.

## Frequently used engine on_actions

(Verify names/scopes in `on_actions.log` — selection only.)

| on_action | Root scope | Fires |
|---|---|---|
| `on_birth` | child | at birth (after age up) |
| `on_birthday` | character | each birthday |
| `on_death` | dying character | at death (before inheritance) |
| `on_marriage` | actor spouse | marriage concluded |
| `on_divorce` | — | |
| `on_game_start` / `on_game_start_after_lobby` | none | new game init (great for mod setup/migration) |
| `on_title_gain` / `on_title_lost` | character (scope:title, scope:previous_holder) | title changes |
| `on_war_started` / `on_war_won_attacker` / ... | war/casus belli scopes | war lifecycle |
| `on_combat_end_winner` / `_loser` | combat side | battles |
| `on_siege_completion` | — | sieges |
| `on_join_court` / `on_leave_court` | character | court churn |
| `on_imprison` / `on_release_from_prison` | character | prison |
| `on_faith_conversion` / `on_character_culture_change` | character | identity changes |
| `random_yearly_playable_pulse` / `quarterly_playable_pulse` / `five_year_playable_pulse` | character | the main flavor-event heartbeat — hook most ambient events here |
| `yearly_global_pulse` | none | global bookkeeping |

Pulse hooks are the idiomatic place for "this should occasionally happen to rulers" content: append a custom on_action to `random_yearly_playable_pulse` and give your events `trigger` blocks; weight redistribution handles the rest.

## Scheduling & maintenance patterns

- Delayed/repeating logic: an on_action can re-schedule itself with `trigger_event = { on_action = mymod_loop days = 30 }` — wait, that form fires *events*; for on_actions use effect `trigger_event` on an event that re-invokes, or `random_on_action`/delayed `run_on_action`-style effects — **check `effects.log` for the current version's scheduling effects (`trigger_event` supports `on_action = <name>` as target since 1.9)**: `trigger_event = { on_action = mymod_loop days = 30 }` is valid inside an effect block.
- Migration/versioning for save compatibility: hook `on_game_start_after_lobby`, check a global variable holding your mod version, run migration effects, bump the variable (AGOT's `agot_maintenance_on_actions.txt` pattern).
- Error suppression/cleanup files as first-class content: a `mymod_maintenance_on_actions.txt` that fixes bad states beats letting errors accumulate.
