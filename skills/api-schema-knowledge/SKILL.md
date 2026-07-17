---
name: api-schema-knowledge
description: Exact, version-accurate knowledge of the CK3 script API — every valid effect, trigger, event target, scope type, modifier, on_action, and localization data function, with parameter shapes and supported scopes, sourced from the installed game's own script_docs dumps. Use this skill EVERY time CK3 script is about to be written or reviewed, whenever there is any doubt whether a trigger/effect/scope/modifier exists or what parameters it takes, and for questions like "is there an effect that does X" or "what scope does Y work in". Never answer CK3 API questions from memory — consult this skill instead.
---

# CK3 API Schema Knowledge

LLMs hallucinate Paradox script symbols — plausible-looking effects such as `add_dread_level`, or CK2/EU4/Imperator syntax that never worked in CK3. This is the #1 cause of broken generated mods. This skill eliminates it: **the game itself documents its complete API**, and those dumps are on disk for the exact installed version.

## The prime directive

**A symbol may appear in generated script only if it has been verified this session** against (a) the dumps below, or (b) real usage in the installed vanilla files. When reviewing existing script, unverified symbols are findings, not background noise. "It looks right" and "it was on the wiki" are not verification — the wiki lags patches and memory blends games.

## Authoritative sources

Resolve `CK3_LOGS_DIR` through `scripts/ck3_paths.ps1` (explicit parameters → environment variables → auto-discovery). All generated API files are under that directory:

| File | Contains |
|---|---|
| `effects.log` | Every effect: description, parameter block shape, **Supported Scopes** |
| `triggers.log` | Every trigger: description, comparison operators supported (`Traits: <, <=, =, ...`), Supported Scopes, Supported Targets |
| `event_targets.log` | Every scope transition/link (`liege`, `primary_title`, `culture`, `title:x`, ...): input → **Output Scopes**, whether usable as data (`Requires Data`), global link or not |
| `event_scopes.log` | The scope *types* themselves and their capabilities |
| `modifiers.log` | Every static modifier key usable in modifier blocks (`monthly_income_mult`, `martial`, ...) |
| `on_actions.log` | Every engine on_action with its root scope and provided scopes |
| `custom_localization.log` | Existing customizable localization keys |
| `data_types\data_types_*.txt` | Every `[Bracket.Function]` for localization/GUI (from `dump_data_types`) |

These regenerate via console (`-debug_mode`): `script_docs` + `dump_data_types`. **After any game patch, ask the user to regenerate before trusting the dumps.** Compare dump mtimes with the installed version in `$CK3_INSTALL_DIR/launcher/launcher-settings.json`.

## How to verify — the lookup script

```powershell
./skills/api-schema-knowledge/scripts/ck3_lookup.ps1 <symbol>
./skills/api-schema-knowledge/scripts/ck3_lookup.ps1 -Symbol "*dread*"  # wildcard names
./skills/api-schema-knowledge/scripts/ck3_lookup.ps1 -Symbol stress -Grep
./skills/api-schema-knowledge/scripts/ck3_lookup.ps1 <symbol> -Usage     # vanilla + optional AGOT examples
```

When the skill is installed outside this repository, resolve the script relative to this `SKILL.md`. For a non-standard installation, pass `-LogsDir`, `-GameDir`, or `-AgotDir`, or set the corresponding `CK3_*` environment variable. Use `-ShowPaths` to inspect discovery.

Output includes the entry's kind (EFFECT/TRIGGER/EVENT TARGET/MODIFIER/ON_ACTION), documented parameter shape, and Supported Scopes. `NOT FOUND` means **do not use it** — search by concept (`-Grep`) to find what actually exists.

Batch-verify a whole file you just wrote: extract each effect/trigger/scope-transition token you used and run lookups (loop over names, or one `-Grep` per uncertain concept). For loc `[Functions]`, grep `data_types\*.txt` directly:

```powershell
. ./skills/api-schema-knowledge/scripts/ck3_paths.ps1
$paths = Resolve-CK3Paths -RequireLogs
Get-ChildItem (Join-Path $paths.LogsDir "data_types") | Select-String "GetFirstName"
```

## Verification workflow when writing script

1. Draft the logic in pseudo-terms ("give target character dread, then check liege's opinion").
2. Look up each operation: `ck3_lookup.ps1 -Symbol "*dread*"` → `add_dread` (effect, character scope); `-Symbol "*opinion*"` → `opinion = { target = X value >= N }` trigger.
3. **Check Supported Scopes against your current scope.** An effect valid only on `character` inside a `county` block is an error even though the name exists. Track the scope chain while writing (see paradox-script-syntax skill for scope rules).
4. For anything with a block parameter, copy the *documented shape verbatim* from the dump entry, then fill values.
5. When docs are terse or ambiguous, pull real usage: `-Usage` flag, or grep vanilla `common/`+`events/` — vanilla usage is ground truth for how parameters combine.
6. Names of *content* objects (traits, modifiers-by-name, doctrines, innovations, event ids, script values) are **not** in these dumps — they're data. Verify those against the defining vanilla/mod file (e.g. trait keys in `common/traits/00_traits.txt`, named opinion modifiers in `common/opinion_modifiers/`).

## Known hallucination traps

- `add_dread` exists; `add_dread_level` does not (dread *levels* are computed; see trigger `has_dread_level_towards`).
- `save_scope_as` (effect) vs `save_temporary_scope_as` (usable where effects can't persist); in triggers use `save_temporary_scope_as`/`add_to_temporary_list`.
- CK2-isms that don't exist in CK3: `trait = x` (use `has_trait`), `wealth` (use `gold`/`add_gold`), `prestige = 100` as effect (use `add_prestige`), `character_event = {...}` firing (use `trigger_event`).
- `set_character_faith` exists — but check its siblings (`set_character_faith_with_conversion`, `set_character_faith_history`) before choosing; the dump lists all variants with their differences.
- Modifier keys ≠ effects: `monthly_income_mult` belongs in a `modifier = { }` block/static modifier, never as a standalone effect.
- Iterator bases vary by scope: `every_courtier` needs character scope; `every_county_province` needs county. The dump's Supported Scopes line on the `any_*` trigger tells you the base's requirement for all four iterator forms.

## Fallback sources (in order, only when dumps can't answer)

1. Vanilla `game/common/` + `game/events/` — real usage (always pairs with dump lookup anyway).
2. `_<db>.info` schema files in vanilla folders — for *database key* schemas (decision fields, trait fields), which script_docs does not cover.
3. AGOT (Workshop item `2962333032`) — advanced/undocumented technique when installed and version-compatible.
4. CK3 wiki (https://ck3.paradoxwikis.com/ — Effects, Triggers, Scopes, Modifier list pages) — good prose explanations, may lag current patch.
5. OldEnt GitHub dump repo — ~3 years stale; historical comparison only.
