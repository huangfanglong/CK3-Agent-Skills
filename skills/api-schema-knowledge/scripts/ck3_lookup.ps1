<#
.SYNOPSIS
  Look up a CK3 script symbol (effect, trigger, event target, modifier, on_action)
  in the current game version's script_docs dumps, with optional usage examples
  from vanilla and AGOT script.

.EXAMPLE
  .\ck3_lookup.ps1 add_dread
  .\ck3_lookup.ps1 -Symbol "*dread*"            # wildcard search across names
  .\ck3_lookup.ps1 add_dread -Usage             # also show real usage examples
  .\ck3_lookup.ps1 -Symbol stress -Grep         # full-text search of dump entries
#>
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Symbol,

    # Also grep vanilla + AGOT script for real usage examples
    [switch]$Usage,

    # Match Symbol anywhere in entry text (not just the name line)
    [switch]$Grep,

    # Max usage examples to print per source
    [int]$MaxExamples = 5,

    # Explicit paths override environment variables and automatic discovery.
    [string]$LogsDir,
    [string]$GameDir,
    [string]$AgotDir,
    [string]$UserDataDir,
    [string]$WorkshopDir,

    [switch]$ShowPaths
)

. (Join-Path $PSScriptRoot "ck3_paths.ps1")

$resolved = Resolve-CK3Paths -LogsDir $LogsDir -GameDir $GameDir -AgotDir $AgotDir `
    -UserDataDir $UserDataDir -WorkshopDir $WorkshopDir -RequireLogs -RequireGame:$Usage
$LogsDir = $resolved.LogsDir
$GameDir = $resolved.GameDir
$AgotDir = $resolved.AgotDir

if ($ShowPaths) {
    $resolved | Format-List
}

$DumpFiles = [ordered]@{
    "EFFECT"       = "effects.log"
    "TRIGGER"      = "triggers.log"
    "EVENT TARGET" = "event_targets.log"
    "MODIFIER"     = "modifiers.log"
    "ON_ACTION"    = "on_actions.log"
    "CUSTOM LOC"   = "custom_localization.log"
}

$found = $false

foreach ($kind in $DumpFiles.Keys) {
    $path = Join-Path $LogsDir $DumpFiles[$kind]
    if (-not (Test-Path -LiteralPath $path)) {
        Write-Warning "Missing dump: $path  (run 'script_docs' in the game console with -debug_mode)"
        continue
    }

    $content = Get-Content -LiteralPath $path -Raw
    # Most script_docs files use dashed separators. modifiers.log instead emits
    # consecutive "Tag:" records, so normalize both formats to entry strings.
    $entries = if ($kind -eq "MODIFIER") {
        @([regex]::Matches($content, '(?ms)^Tag:\s*([^\r\n]+)\r?\n(.*?)(?=^Tag:|\z)') | ForEach-Object {
            "Tag: $($_.Groups[1].Value.Trim())`n$($_.Groups[2].Value.Trim())"
        })
    } else {
        @($content -split "(?m)^-{10,}\s*$")
    }

    foreach ($entry in $entries) {
        $trimmed = $entry.Trim()
        if (-not $trimmed) { continue }

        # Name = modifier tag, or first token of the first line. on_actions and
        # custom-localization entries terminate their names with a colon.
        $firstLine = ($trimmed -split "`r?`n")[0]
        $name = if ($kind -eq "MODIFIER") {
            $firstLine.Substring(4).Trim()
        } else {
            (($firstLine -split "\s+-\s+", 2)[0].Trim()).TrimEnd(":")
        }

        $match = if ($Grep) {
            $trimmed -like "*$Symbol*"
        } elseif ($Symbol.Contains("*") -or $Symbol.Contains("?")) {
            $name -like $Symbol
        } else {
            $name -eq $Symbol
        }

        if ($match) {
            $found = $true
            Write-Output ""
            Write-Output "=== [$kind] $name ==="
            Write-Output $trimmed
        }
    }
}

if (-not $found) {
    Write-Output "NOT FOUND in any script_docs dump: '$Symbol'"
    Write-Output "=> Do NOT use this symbol. Search for the concept instead:"
    Write-Output "   .\ck3_lookup.ps1 -Symbol '*keyword*'   or   -Symbol keyword -Grep"
}

if ($Usage) {
    $pattern = [regex]::Escape(($Symbol -replace '[\*\?]', ''))
    foreach ($src in @(
        @{ Name = "VANILLA"; Root = $GameDir },
        @{ Name = "AGOT";    Root = $AgotDir }
    )) {
        if (-not $src.Root -or -not (Test-Path -LiteralPath $src.Root)) {
            if ($src.Name -eq "AGOT") {
                Write-Verbose "AGOT not found. Set CK3_AGOT_DIR or pass -AgotDir to include AGOT examples."
            }
            continue
        }
        Write-Output ""
        Write-Output "=== USAGE in $($src.Name) (max $MaxExamples) ==="
        $dirs = @("common", "events") | ForEach-Object { Join-Path $src.Root $_ } | Where-Object { Test-Path -LiteralPath $_ }
        $hits = Get-ChildItem -LiteralPath $dirs -Recurse -Filter *.txt -File -ErrorAction SilentlyContinue |
            Select-String -Pattern "\b$pattern\b" -List:$false |
            Select-Object -First $MaxExamples
        if ($hits) {
            foreach ($h in $hits) {
                $rel = $h.Path.Substring($src.Root.Length + 1)
                Write-Output ("{0}:{1}: {2}" -f $rel, $h.LineNumber, $h.Line.Trim())
            }
        } else {
            Write-Output "(no usage found)"
        }
    }
}
