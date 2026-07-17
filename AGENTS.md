# AGENTS.md - Crusader Kings III Modding Skills

Guidance for agents using this repository to build, maintain, and debug Crusader Kings III (CK3) mods.

## Resolve the local environment first

Never assume a drive letter, Steam library, username, or Documents location. Before reading game files or writing a mod, resolve the user's paths in this order:

1. Explicit path supplied by the user.
2. Environment variables listed below.
3. Automatic discovery by `skills/api-schema-knowledge/scripts/ck3_paths.ps1`.
4. Ask the user for the missing path.

| Variable | Meaning | Expected target |
|---|---|---|
| `CK3_INSTALL_DIR` | CK3 installation root | Directory containing `game/`, `launcher/`, and `binaries/` |
| `CK3_GAME_DIR` | Vanilla data root | Usually `$CK3_INSTALL_DIR/game` |
| `CK3_USER_DATA_DIR` | CK3 user-data root | Directory containing `logs/`, `mod/`, and `save games/` |
| `CK3_LOGS_DIR` | Generated logs and script docs | Usually `$CK3_USER_DATA_DIR/logs` |
| `CK3_MOD_DIR` | Local `.mod` descriptors and local mods | Usually `$CK3_USER_DATA_DIR/mod` |
| `CK3_WORKSHOP_DIR` | CK3 Workshop content root | Steam Workshop app directory for app ID `1158310` |
| `CK3_AGOT_DIR` | Optional AGOT reference checkout | Workshop item `2962333032`, if installed |

On Windows, `CK3_USER_DATA_DIR` normally resolves from the operating system's Documents folder, including redirected or OneDrive-backed Documents. Steam libraries are discovered from Steam's registry entry and `libraryfolders.vdf`. Linux and macOS Steam defaults are also checked.

Repository-local paths are relative to this file:

- Skills: `./skills/`
- API lookup: `./skills/api-schema-knowledge/scripts/ck3_lookup.ps1`
- Evaluation helpers: `./ck3-skills-workspace/`

## Determine the current game version

Read `launcher/launcher-settings.json` under `CK3_INSTALL_DIR` and use `rawVersion`. Do not assume the version stated in a wiki, mod descriptor, or this repository is still current. These skills were authored against CK3 1.19 "Scribe", but API symbols and database layouts must always be verified against the user's installed version.

## Reference priority (highest to lowest)

1. **Fresh `script_docs` dumps** in `CK3_LOGS_DIR` - authoritative effects, triggers, event targets, scope types, modifiers, and on_actions for the running game. Regenerate after every patch.
2. **Installed vanilla files** in `CK3_GAME_DIR` - real working script. Read each database's `_<name>.info` schema before using an unfamiliar database.
3. **AGOT**, when `CK3_AGOT_DIR` exists and its `supported_version` matches the installed game - strong reference for large-scale and total-conversion patterns.
4. **CK3 wiki** - https://ck3.paradoxwikis.com/Modding and its scripting pages. Useful prose, but community-maintained and potentially stale.
5. **Other installed mods** - verify `supported_version` before trusting their script.
6. **OldEnt GitHub dumps** - historical comparison only; they are several years out of date.

## Skills (use them)

- Any CK3 API question, or before emitting a trigger/effect/scope/modifier name: `api-schema-knowledge`. Never guess API names.
- Writing or editing events, decisions, scripted effects/triggers, values, on_actions, or localization: `paradox-script-syntax`.
- Mod setup, file placement, load order, overrides, or a mod that does not load: `ck3-modding-expert`.
- Designing or balancing mechanics and understanding vanilla systems: `ck3-mechanics-analyst`.

The skills compose. A new decision normally uses `ck3-modding-expert` for placement, `paradox-script-syntax` for structure, and `api-schema-knowledge` for every API symbol.

## Hard rules

1. **Never edit anything in `CK3_INSTALL_DIR` or `CK3_GAME_DIR`.** Treat installed game files as read-only references. Put changes in a mod folder.
2. **Never invent API names.** Verify symbols against fresh dumps or installed vanilla usage.
3. **Localization files** must use UTF-8 with BOM, `*_l_english.yml` naming, `l_english:` as the first line, and the US spelling `localization`. Vanilla-key replacements belong under a `replace/` localization path.
4. Avoid full-file overrides when a single-object override works. Script databases use LIOS; GUI types/templates use FIOS. on_action `events`, `random_events`, and `on_actions` lists append; chain a custom on_action instead of redefining a vanilla `effect`.
5. After changes, inspect `error.log` and `database_conflicts.log` under `CK3_LOGS_DIR`.
6. Prefix mod files and identifiers with a unique mod prefix.

## Development workflow

- Launch with `-debug_mode -develop` for tooltips, console access, Explorer, and hot reload.
- Regenerate API data after every patch: run `script_docs` and `dump_data_types` in the game console.
- Create initial descriptors through the launcher when practical, then mirror the vanilla directory structure inside the mod.
- A `.mod` descriptor may use `path="mod/my-mod"` when the mod folder is under `CK3_MOD_DIR`, avoiding a machine-specific absolute path. If an external workspace path is necessary, generate that descriptor locally and do not commit it.
