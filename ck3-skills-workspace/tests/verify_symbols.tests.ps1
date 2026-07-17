param(
    [string]$LogsDir
)

$verifier = Join-Path $PSScriptRoot "../verify_symbols.ps1"
$tempDir = Join-Path ([IO.Path]::GetTempPath()) "ck3_verify_symbols_tests_$PID"
[void](New-Item -ItemType Directory -Path $tempDir)

function Invoke-Case {
    param(
        [string]$Name,
        [string]$Content,
        [int]$ExpectedExit,
        [string]$ExpectedOutput
    )

    $file = Join-Path $tempDir "$Name.txt"
    [IO.File]::WriteAllText($file, $Content, [Text.UTF8Encoding]::new($false))

    $arguments = @("-NoProfile", "-File", $verifier, "-Path", $file)
    if ($LogsDir) { $arguments += @("-LogsDir", $LogsDir) }
    $hostExecutable = (Get-Process -Id $PID).Path
    $output = (& $hostExecutable @arguments 2>&1) -join "`n"
    $actualExit = $LASTEXITCODE

    if ($actualExit -ne $ExpectedExit -or $output -notmatch $ExpectedOutput) {
        throw "$Name failed. Expected exit $ExpectedExit and /$ExpectedOutput/. Actual exit $actualExit.`n$output"
    }
    Write-Output "PASS: $Name"
}

try {
    Invoke-Case -Name "known_rhs_content" -ExpectedExit 0 -ExpectedOutput "CLEAN" -Content @'
test_event = {
	trigger = {
		has_trait = brave
	}
}
'@

    # Deliberately documents the checker boundary: RHS data IDs are not parsed.
    Invoke-Case -Name "rhs_content_is_out_of_scope" -ExpectedExit 0 -ExpectedOutput "CLEAN" -Content @'
test_event = {
	trigger = {
		has_trait = definitely_fake_trait
	}
}
'@

    Invoke-Case -Name "unknown_scalar_effect" -ExpectedExit 1 -ExpectedOutput "definitely_fake_scalar_effect" -Content @'
test_event = {
	immediate = {
		definitely_fake_scalar_effect = yes
	}
}
'@

    Invoke-Case -Name "unknown_block_effect" -ExpectedExit 1 -ExpectedOutput "definitely_fake_block_effect" -Content @'
test_event = {
	immediate = {
		definitely_fake_block_effect = {
			target = root
		}
	}
}
'@

    Invoke-Case -Name "trait_used_as_key" -ExpectedExit 1 -ExpectedOutput "brave" -Content @'
test_event = {
	trigger = {
		brave = yes
	}
}
'@
} finally {
    Remove-Item -LiteralPath $tempDir -Recurse -Force -ErrorAction SilentlyContinue
}
