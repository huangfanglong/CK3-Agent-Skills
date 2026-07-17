<#
.SYNOPSIS
  Check API-like left-hand-side tokens in generated CK3 .txt files against the installed version's script_docs dumps.
  Prints UNKNOWN tokens (candidate hallucinations). Exit code 0 = clean, 1 = unknowns found.
  Heuristic: extracts "key =" tokens and checks against effects/triggers/event_targets/modifiers/
  on_actions dumps plus a whitelist of structural keywords. Content IDs still require manual review.
#>
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string[]]$Path,

    # Explicit paths override environment variables and automatic discovery.
    [string]$LogsDir,
    [string]$UserDataDir
)

$resolver = Join-Path $PSScriptRoot "../skills/api-schema-knowledge/scripts/ck3_paths.ps1"
if (-not (Test-Path -LiteralPath $resolver)) {
    throw "Path resolver not found at $resolver. Run this script from its repository layout or pass a repository copy containing skills/."
}
. $resolver
$resolved = Resolve-CK3Paths -LogsDir $LogsDir -UserDataDir $UserDataDir -RequireLogs
$LogsDir = $resolved.LogsDir

# --- Build known-symbol set from dumps (cached) ---
$dumpFingerprint = (@("effects.log", "triggers.log", "event_targets.log", "on_actions.log", "modifiers.log") |
    ForEach-Object {
        $dump = Join-Path $LogsDir $_
        if (Test-Path -LiteralPath $dump) {
            $item = Get-Item -LiteralPath $dump
            "$($_):$($item.Length):$($item.LastWriteTimeUtc.Ticks)"
        }
    }) -join "|"
$fingerprintBytes = [Text.Encoding]::UTF8.GetBytes($dumpFingerprint)
$sha256 = [Security.Cryptography.SHA256]::Create()
$fingerprint = ([BitConverter]::ToString($sha256.ComputeHash($fingerprintBytes))).Replace("-", "").Substring(0, 16)
$cache = Join-Path ([IO.Path]::GetTempPath()) "ck3_known_symbols_$fingerprint.txt"
if (Test-Path $cache) {
    $known = [System.Collections.Generic.HashSet[string]]::new([string[]](Get-Content $cache))
} else {
    $known = [System.Collections.Generic.HashSet[string]]::new()
    foreach ($f in @("effects.log","triggers.log","event_targets.log","on_actions.log")) {
        $p = Join-Path $LogsDir $f
        if (-not (Test-Path $p)) { continue }
        $entries = (Get-Content $p -Raw) -split "(?m)^-{10,}\s*$"
        foreach ($e in $entries) {
            $t = $e.Trim(); if (-not $t) { continue }
            $name = (($t -split "`r?`n")[0] -split "\s+-\s+", 2)[0].Trim()
            if ($name -match '^[a-zA-Z_][a-zA-Z0-9_]*$') { [void]$known.Add($name) }
        }
    }
    # modifiers.log uses "Tag: <name>" format; $PARAM$ placeholders become wildcard-free skips
    $modLog = Join-Path $LogsDir "modifiers.log"
    if (Test-Path $modLog) {
        foreach ($line in (Get-Content $modLog)) {
            if ($line -match '^Tag:\s*([a-zA-Z_][a-zA-Z0-9_$]*)') {
                $tag = $Matches[1]
                if ($tag -notmatch '\$') { [void]$known.Add($tag) }
            }
        }
    }
    $known | Set-Content $cache
}

# Structural keywords of the language / event & decision & interaction & modifier schemas
$structural = @(
    'namespace','type','title','desc','theme','option','name','trigger','immediate','after','effect',
    'left_portrait','right_portrait','center_portrait','lower_left_portrait','lower_right_portrait','lower_center_portrait',
    'character','animation','override_background','reference','hidden','scope','cooldown','on_trigger_fail',
    'if','else','else_if','limit','AND','OR','NOT','NOR','NAND','trigger_if','trigger_else','trigger_else_if',
    'random','random_list','chance','first_valid','triggered_desc','fallback','custom_tooltip','text',
    'show_as_tooltip','show_as_unavailable','stress_impact','base','ai_chance','modifier','add','factor','multiply','divide','min','max','value','subtract',
    'days','weeks','months','years','id','target','who','opinion_target','multiplier','opinion','level',
    'picture','selection_tooltip','decision_group_type','sort_order','ai_check_interval','is_shown','is_valid',
    'is_valid_showing_failures_only','cost','gold','prestige','piety','renown','ai_potential','ai_will_do','ai_goal',
    'confirm_text','widget','major','minor','count','percent','order_by','position','check_range_bounds',
    'events','random_events','on_actions','first_valid_on_action','random_on_action','chance_to_happen','chance_of_no_event','weight_multiplier','delay',
    'category','icon','ai_accept','on_accept','on_decline','auto_accept','popup_on_receive','send_option','ai_targets','ai_recipients','ai_frequency',
    'flag','round','floor','ceiling','desc','weight','mtth','duration','expiration_date','scale','offset',
    'compare','value_multiplier','trigger_event','on_action','always','exists','this','root','prev','from',
    'yes','no','all','current_date','game_start_date'
) 
foreach ($s in $structural) { [void]$known.Add($s) }

$exitCode = 0
foreach ($file in $Path) {
    if (-not (Test-Path -LiteralPath $file)) { Write-Warning "missing: $file"; continue }
    if ($file -notmatch '\.txt$') { continue }
    $unknown = [System.Collections.Generic.HashSet[string]]::new()
    foreach ($line in (Get-Content -LiteralPath $file)) {
        $code = ($line -split '#', 2)[0]
        # keys being assigned/opened: token = / token = {  ; also scope-transition keys
        foreach ($m in [regex]::Matches($code, '(?<![\w:.$@])([a-z_][a-z0-9_]*)\s*(?:\?=|=|<|>)')) {
            $tok = $m.Groups[1].Value
            if ($known.Contains($tok)) { continue }
            # scope: / var: / trait names on rhs etc are not keys; skip short generic
            if ($tok -match '^(scope|var|local_var|global_var|flag|title|character|culture|faith|religion|province|dynasty|house|list|event_id)$') { continue }
            [void]$unknown.Add($tok)
        }
    }
    if ($unknown.Count -gt 0) {
        # Top-level declarations are user-defined database objects, not API calls.
        # Keep this column-zero requirement: allowing leading whitespace would
        # misclassify nested hallucinated block effects as self-defined objects.
        $raw = Get-Content -LiteralPath $file -Raw
        $selfDefined = [System.Collections.Generic.HashSet[string]]::new()
        foreach ($m in [regex]::Matches($raw, '(?m)^([a-z_][a-z0-9_.]*)\s*=\s*\{')) { [void]$selfDefined.Add($m.Groups[1].Value) }
        foreach ($m in [regex]::Matches($raw, 'namespace\s*=\s*([a-z_][a-z0-9_]*)')) { [void]$selfDefined.Add($m.Groups[1].Value) }
        $final = @($unknown | Where-Object { -not $selfDefined.Contains($_) })
        if ($final.Count -gt 0) {
            Write-Output "=== $file : UNKNOWN TOKENS (verify each manually) ==="
            $final | Sort-Object | ForEach-Object { Write-Output "  $_" }
            $exitCode = 1
        } else {
            Write-Output "=== $file : CLEAN (checked API-like LHS tokens known or top-level-defined) ==="
        }
    } else {
        Write-Output "=== $file : CLEAN (checked API-like LHS tokens) ==="
    }
}
exit $exitCode
