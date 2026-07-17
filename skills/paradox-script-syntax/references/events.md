# Event Anatomy (CK3 1.19)

Schema doc: `game/events/_events.info`. Events live anywhere under `events/`; the file must declare the namespace it uses.

## Minimal working character event

```
namespace = mymod

mymod.0001 = {
	type = character_event
	title = mymod.0001.t
	desc = mymod.0001.desc
	theme = intrigue

	left_portrait = {
		character = root
		animation = scheme
	}

	trigger = {
		is_adult = yes
	}

	immediate = {
		# runs when event is created (before display); do setup + scope saving here
		random_courtier = {
			limit = { is_adult = yes }
			save_scope_as = mymod_target
		}
	}

	option = {
		name = mymod.0001.a
		scope:mymod_target = { add_opinion = { modifier = respect_opinion target = root } }
	}
	option = {
		name = mymod.0001.b
		add_stress = minor_stress_gain
	}
}
```

Every loc key referenced (`mymod.0001.t`, `.desc`, `.a`, `.b`) must exist in `localization/english/.../mymod_events_l_english.yml`.

## Keys reference

| Key | Notes |
|---|---|
| `type` | `character_event` (default), `letter_event`, `court_event`, `activity_event`, `duel_event`, `fullscreen_event`, `empty` (no window) |
| `hidden = yes` | No window; only `trigger`/`immediate` run. Used for bookkeeping events |
| `scope` | Expected root scope type when not character (e.g. `scope = none` for global hidden events) |
| `title`, `desc` | Loc keys. `desc` supports composition: `desc = { first_valid = { triggered_desc = { trigger = {...} desc = key } desc = fallback_key } }` |
| `theme` | Frames + default background/sound: `intrigue`, `diplomacy`, `martial`, `stewardship`, `learning`, `faith`, `love`, `family`, `death`, `crown`, `dungeon`, `feast_activity`, `hunt_activity`, `nomads`, ... (verify in `common/event_themes/`) |
| `override_background = { reference = x }` | From `common/event_backgrounds/` |
| `left_portrait`/`right_portrait`/`center_portrait`/`lower_left_portrait`... | `{ character = <target> animation = <key> }`; animations from `common/scripted_animations/` + portrait animation list (e.g. `personality_bold`, `disbelief`, `scheme`, `flirtation`, `sadness`) |
| `trigger` | Checked when something tries to fire the event; failing = event doesn't fire (for on_action `random_events`, weight redistributed) |
| `immediate` | Effects on creation. Save scopes here for use in desc/portraits/options |
| `option` | See below |
| `after` | Effects after an option is chosen (any option) |
| `on_trigger_fail` | Effects if trigger fails when queued |
| `cooldown = { years = 5 }` | Per-character re-fire block |
| Letter events | Use `opening`, `sender` instead of portraits |

## Options

```
option = {
	name = mymod.0001.a                 # loc key; can also be { text = key trigger = {...} } list for variant labels
	trigger = { is_ai = no }            # option only shown if true
	show_as_unavailable = { gold < 50 } # shown greyed-out instead of hidden
	<effects>
	stress_impact = {                    # personality-based stress
		base = minor_stress_gain
		brave = minor_stress_loss
		craven = medium_stress_gain
	}
	ai_chance = {
		base = 50
		modifier = { add = 25 has_trait = ambitious }
	}
}
```

- Highlighting a choice's consequence for another scope: run effects inside `scope:x = { ... }`.
- Nested chains: `trigger_event = { id = mymod.0002 days = { 3 7 } }` inside an option.

## Firing events

1. **on_action** (preferred for organic firing) — see `on-actions.md`.
2. `trigger_event` from any effect (decision, interaction, another event).
3. Console `event mymod.0001` (testing).
4. **Never rely on** legacy CK2-style MTTH; CK3 events are pull-based (on_actions with `random_events` + weights).

## Event chain state

Pass data along a chain with saved scopes (`save_scope_as` in `immediate`, read in later events of the same chain) or variables for longer-lived state. Saved scopes survive across `trigger_event` hops within the chain.
