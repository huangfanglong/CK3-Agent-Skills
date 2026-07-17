# Decisions & Character Interactions (CK3 1.19)

## Decisions (`common/decisions/`, schema: `_decisions.info`)

Player-initiated actions in the decisions panel. Complete realistic shape:

```
mymod_hold_grand_feast_decision = {
	picture = {
		trigger = { culture = { has_cultural_pillar = heritage_byzantine } }
		reference = "gfx/interface/illustrations/decisions/ep3_cerimonial_decision.dds"
	}
	picture = { reference = "gfx/interface/illustrations/decisions/decision_feast.dds" }  # fallback, last picture = default

	desc = mymod_hold_grand_feast_decision_desc
	selection_tooltip = mymod_hold_grand_feast_decision_tooltip
	decision_group_type = major            # from common/decision_group_types
	sort_order = 50
	ai_check_interval = 12                 # months between AI evaluations; 0 = never (player-only)

	cooldown = { years = 5 }

	is_shown = {                           # visibility (cheap conditions)
		is_landed = yes
		is_adult = yes
	}
	is_valid_showing_failures_only = {     # shown as red/green checklist
		is_at_war = no
		is_imprisoned = no
	}
	is_valid = {                           # must pass, not itemized
		gold >= 50
	}

	cost = {
		gold = 150                         # can be a script value name
		prestige = mymod_feast_prestige_cost
		# piety = ...
	}

	effect = {
		custom_tooltip = mymod_hold_grand_feast_decision_effect_tt
		hidden_effect = {
			trigger_event = mymod.0001
		}
	}

	ai_potential = { is_at_war = no }      # cheap AI pre-filter
	ai_will_do = {
		base = 20
		modifier = { add = 30 has_trait = gregarious }
		modifier = { factor = 0 gold < 200 }   # veto
	}
}
```

Notes:
- File naming: numeric prefixes control list order in vanilla (`00_`, `80_major_`, `90_minor_`); yours can be `mymod_decisions.txt`.
- `@`-constants allowed at file top.
- Major decisions (`decision_group_type = major`) get notification banners.
- Loc keys needed: `<key>` (title — implicit), `<key>_desc`, plus any `custom_tooltip` keys, plus `<key>_confirm` (button text) if referenced.
- Common gotcha: forgetting `ai_check_interval` (defaults can make AI never/too often evaluate).

## Character interactions (`common/character_interactions/`)

Actions targeting another character (right-click menu). Key skeleton:

```
mymod_demand_tribute_interaction = {
	category = interaction_category_hostile     # common/character_interaction_categories
	icon = icon_hostile

	is_shown = {
		scope:actor = { is_landed = yes }
		NOT = { scope:recipient = scope:actor }
	}
	is_valid_showing_failures_only = {
		scope:actor = { is_at_war = no }
	}

	cost = { prestige = 100 }                    # paid by actor

	# For interactions needing acceptance:
	ai_accept = {
		base = -25
		modifier = {
			add = 50
			desc = mymod_scared_reason
			scope:recipient = { has_trait = craven }
		}
		opinion_modifier = { who = scope:recipient opinion_target = scope:actor multiplier = 0.5 }
	}

	on_accept = {
		scope:actor = { add_gold = 100 }
		scope:recipient = { remove_short_term_gold = 100 }
	}
	on_decline = {
		scope:recipient = { progress_towards_rival_effect = { CHARACTER = scope:actor OPINION = default_rival_opinion } }
	}

	auto_accept = no                             # yes/trigger block for no-consent actions
	popup_on_receive = yes                       # recipient gets event window
	send_option = { ... }                        # optional checkboxes
	ai_potential = { ... }
	ai_targets = { ai_recipients = vassals }     # who AI considers
	ai_frequency = 12
	ai_will_do = { ... }
}
```

Inside interactions the fixed scopes are `scope:actor`, `scope:recipient` (plus `scope:secondary_actor`/`scope:secondary_recipient` where configured). Loc: `<key>` for the name, `<key>_desc`, notification keys as referenced.

Vanilla reference: `common/character_interactions/` — copy the closest existing interaction and adapt; there are many optional keys (schemes hook in here, marriage/vassalage interactions have special types).
