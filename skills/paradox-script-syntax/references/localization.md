# Localization Syntax (CK3 1.19)

## File rules (violating any = silent failure)

- Path: `localization/<language>/**/*_l_<language>.yml` — e.g. `localization/english/mymod_l_english.yml`
- Encoding: **UTF-8 with BOM** (PowerShell: `Set-Content -Encoding utf8BOM`; VS Code: "UTF-8 with BOM" in status bar)
- First line: `l_english:` (matching the language)
- Entry format: one leading space, `key:VERSION "text"` — version number is arbitrary (bump when you change the string; used by translators):

```yaml
l_english:
 mymod.0001.t:0 "An Unexpected Visitor"
 mymod.0001.desc:0 "As [ROOT.Char.GetFirstName] surveys the hall, a stranger approaches..."
 mymod.0001.a:0 "Welcome them."
```

- Overriding vanilla keys: file must live under `localization/replace/<lang>/` (or `<lang>/replace/`).
- US spelling `localization` in the path.

## Dynamic text — the three bracket systems

### `[Function.Chains]` — data functions

Square brackets call data functions on scopes/promotes. Common:

```
[ROOT.Char.GetFirstName]  [ROOT.Char.GetLadyLord]  [ROOT.Char.GetHerHis]
[mylord.GetTitledFirstName]           # saved scope by name (from save_scope_as = mylord)
[scheme_target.GetSheHe]
[ROOT.Char.GetFaith.GetAdjective]  [ROOT.Char.GetCulture.GetName]
[GetTrait('brave').GetName( CHARACTER.Self )]
[title.GetNameNoTier]  [county.GetName]
```

- In **event/decision loc**, saved scopes are referenced bare by their scope name; `ROOT` is available. Verify function names in `logs/data_types/data_types_*.txt` (dumped by `dump_data_types`) — this is the exact list for the current version.
- Formatting args after `|`: `[ROOT.Char.GetName|U]` (uppercase first), `|L` lower, `|P` positive-color, `|N` negative, `|V` variable-color, `|E` game-concept link, `|1` decimal places for numbers: `$VALUE|1$`.

### `$key$` — cross-reference / variables

- `$other_loc_key$` embeds another loc key's text.
- `$VALUE$`, `$NAME$` etc. inside effect/trigger custom loc receive values passed by code (e.g. opinion modifiers get `$VALUE$`).
- Special: `$k_england$` style does NOT work — titles need functions.

### `#formatting ... #!` — text styling

```
#P good text#!    # positive/green      #N negative/red      #X alert/red
#weak subdued#!   #bold bold#!          #italic italic#!     #V variable-blue#!
#EMP emphasis#!   #warning warning#!    #F flavor#! (also #flavor)
```

Close every one with `#!`. Nesting works: `#P [ROOT.Char.GetName]#!`.

### Icons

`@gold_icon!`, `@prestige_icon!`, `@piety_icon!`, `@stress_icon!`, `@warning_icon!`, `@crown_icon!` — inline texture refs defined in gui; format `@key!`.

### Line breaks / escapes

`\n` newline; `\"` literal quote inside the string.

## Game concepts

`[intrigue|E]` / `[GetGameConcept('scheme')...]` link to the in-game encyclopedia; concepts defined in `common/game_concepts/`. Using `|E` on a concept key is the common shorthand.

## Customizable localization (`common/customizable_localization/`)

Script-driven text selection callable from loc as a function:

```
# common/customizable_localization/mymod_cloc.txt
mymod_GetGreeting = {
	type = character
	text = { trigger = { has_trait = arrogant }  localization_key = mymod_greeting_arrogant }
	text = { localization_key = mymod_greeting_default }   # fallback last
}
```

Called as `[ROOT.Char.Custom('mymod_GetGreeting')]` or with a target: `Custom2('key', SCOPE)`. Existing custom loc list: `logs/custom_localization.log`.

## Effect/trigger localization

`common/effect_localization/` and `common/trigger_localization/` define how custom scripted effects/triggers render in auto-generated tooltips (`first_valid`, `global`/`first`/`third` person forms). Needed when a scripted effect shows an ugly fallback in tooltips.

## Checklist for new loc

- [ ] BOM present, `_l_english.yml` suffix, `l_english:` header
- [ ] One leading space before each key
- [ ] Every `#tag` closed with `#!`; every `[` chain valid per data_types dump
- [ ] Copied to other language folders (same content) so non-English users see English instead of raw keys
- [ ] Vanilla-key overrides in `replace/`
