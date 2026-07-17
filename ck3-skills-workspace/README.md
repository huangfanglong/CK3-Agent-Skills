# Skill Evaluation Workspace

This directory contains reusable evaluation inputs and validation helpers for the CK3 skills.

## Committed files

- `evals/evals.json` - portable prompts and assertions
- `verify_symbols.ps1` - heuristic API-symbol checker using the user's fresh `script_docs` dumps

## Local generated files

Evaluation iterations, transcripts, timing data, grading output, PIDs, and viewer artifacts are ignored by Git because they contain local paths and are reproducible.

## Verify generated script

From the repository root:

```powershell
./ck3-skills-workspace/verify_symbols.ps1 -Path ./path/to/generated_script.txt
```

Path resolution follows the same explicit parameter → `CK3_*` environment variable → auto-discovery order as `ck3_lookup.ps1`:

```powershell
./ck3-skills-workspace/verify_symbols.ps1 `
  -Path ./path/to/generated_script.txt `
  -LogsDir $customLogsDir
```

This checker is intentionally heuristic. It verifies API-like left-hand-side tokens, but it does not inspect right-hand-side content IDs. Traits, doctrines, script values, modifiers-by-name, court positions, event IDs, and similar data keys still require manual verification against their defining files. A `CLEAN` result means only that the checked left-hand-side tokens passed.
