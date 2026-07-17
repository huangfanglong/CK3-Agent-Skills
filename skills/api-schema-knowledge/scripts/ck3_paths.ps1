function Get-CK3SteamRoots {
    $roots = [System.Collections.Generic.List[string]]::new()

    foreach ($candidate in @(
        $env:STEAM_PATH,
        $(if ($env:ProgramFiles) { Join-Path $env:ProgramFiles "Steam" }),
        $(if (${env:ProgramFiles(x86)}) { Join-Path ${env:ProgramFiles(x86)} "Steam" }),
        $(if ($HOME) { Join-Path $HOME ".steam/steam" }),
        $(if ($HOME) { Join-Path $HOME ".local/share/Steam" }),
        $(if ($HOME) { Join-Path $HOME "Library/Application Support/Steam" })
    )) {
        if ($candidate -and (Test-Path -LiteralPath $candidate) -and -not $roots.Contains($candidate)) {
            $roots.Add($candidate)
        }
    }

    if ($PSVersionTable.PSEdition -eq "Desktop" -or $env:OS -eq "Windows_NT") {
        foreach ($registryPath in @(
            "HKCU:\Software\Valve\Steam",
            "HKLM:\SOFTWARE\WOW6432Node\Valve\Steam",
            "HKLM:\SOFTWARE\Valve\Steam"
        )) {
            try {
                $properties = Get-ItemProperty -LiteralPath $registryPath -ErrorAction Stop
                $steamPath = if ($properties.SteamPath) { $properties.SteamPath } else { $properties.InstallPath }
                if ($steamPath -and (Test-Path -LiteralPath $steamPath) -and -not $roots.Contains($steamPath)) {
                    $roots.Add($steamPath)
                }
            } catch {
                # Steam may not be registered for this user or architecture.
            }
        }
    }

    return $roots
}

function Get-CK3SteamLibraries {
    param([string[]]$SteamRoots)

    $libraries = [System.Collections.Generic.List[string]]::new()
    foreach ($root in $SteamRoots) {
        if (-not $libraries.Contains($root)) { $libraries.Add($root) }

        $vdf = Join-Path $root "steamapps/libraryfolders.vdf"
        if (-not (Test-Path -LiteralPath $vdf)) { continue }

        $raw = Get-Content -LiteralPath $vdf -Raw
        foreach ($match in [regex]::Matches($raw, '"path"\s+"([^"]+)"')) {
            $library = $match.Groups[1].Value -replace '\\\\', '\'
            if ((Test-Path -LiteralPath $library) -and -not $libraries.Contains($library)) {
                $libraries.Add($library)
            }
        }
    }
    return $libraries
}

function Resolve-CK3Paths {
    [CmdletBinding()]
    param(
        [string]$InstallDir,
        [string]$GameDir,
        [string]$UserDataDir,
        [string]$LogsDir,
        [string]$ModDir,
        [string]$WorkshopDir,
        [string]$AgotDir,
        [switch]$RequireLogs,
        [switch]$RequireGame
    )

    if (-not $InstallDir) { $InstallDir = $env:CK3_INSTALL_DIR }
    if (-not $GameDir) { $GameDir = $env:CK3_GAME_DIR }
    if (-not $UserDataDir) { $UserDataDir = $env:CK3_USER_DATA_DIR }
    if (-not $LogsDir) { $LogsDir = $env:CK3_LOGS_DIR }
    if (-not $ModDir) { $ModDir = $env:CK3_MOD_DIR }
    if (-not $WorkshopDir) { $WorkshopDir = $env:CK3_WORKSHOP_DIR }
    if (-not $AgotDir) { $AgotDir = $env:CK3_AGOT_DIR }

    if (-not $GameDir -and $InstallDir) {
        $GameDir = Join-Path $InstallDir "game"
    }

    $steamRoots = @(Get-CK3SteamRoots)
    $steamLibraries = @(Get-CK3SteamLibraries -SteamRoots $steamRoots)

    if (-not $GameDir) {
        foreach ($library in $steamLibraries) {
            $candidate = Join-Path $library "steamapps/common/Crusader Kings III/game"
            if (Test-Path -LiteralPath $candidate) {
                $GameDir = $candidate
                break
            }
        }
    }

    if (-not $InstallDir -and $GameDir) {
        $InstallDir = Split-Path -Parent $GameDir
    }

    if (-not $UserDataDir) {
        $documents = [Environment]::GetFolderPath("MyDocuments")
        if ($documents) {
            $candidate = Join-Path $documents "Paradox Interactive/Crusader Kings III"
            if (Test-Path -LiteralPath $candidate) { $UserDataDir = $candidate }
        }

        if (-not $UserDataDir -and $HOME) {
            foreach ($candidate in @(
                (Join-Path $HOME ".local/share/Paradox Interactive/Crusader Kings III"),
                (Join-Path $HOME "Documents/Paradox Interactive/Crusader Kings III")
            )) {
                if (Test-Path -LiteralPath $candidate) {
                    $UserDataDir = $candidate
                    break
                }
            }
        }
    }

    if (-not $LogsDir -and $UserDataDir) { $LogsDir = Join-Path $UserDataDir "logs" }
    if (-not $ModDir -and $UserDataDir) { $ModDir = Join-Path $UserDataDir "mod" }

    if (-not $WorkshopDir) {
        if ($GameDir) {
            $ck3Install = Split-Path -Parent $GameDir
            $commonDir = Split-Path -Parent $ck3Install
            $steamApps = Split-Path -Parent $commonDir
            $candidate = Join-Path $steamApps "workshop/content/1158310"
            if (Test-Path -LiteralPath $candidate) { $WorkshopDir = $candidate }
        }

        if (-not $WorkshopDir) {
            foreach ($library in $steamLibraries) {
                $candidate = Join-Path $library "steamapps/workshop/content/1158310"
                if (Test-Path -LiteralPath $candidate) {
                    $WorkshopDir = $candidate
                    break
                }
            }
        }
    }

    if (-not $AgotDir -and $WorkshopDir) {
        $candidate = Join-Path $WorkshopDir "2962333032"
        if (Test-Path -LiteralPath $candidate) { $AgotDir = $candidate }
    }

    if ($RequireLogs -and (-not $LogsDir -or -not (Test-Path -LiteralPath $LogsDir))) {
        throw "Could not locate CK3 logs. Set CK3_LOGS_DIR (or pass -LogsDir) and run script_docs in CK3 debug mode."
    }
    if ($RequireGame -and (-not $GameDir -or -not (Test-Path -LiteralPath $GameDir))) {
        throw "Could not locate CK3's game directory. Set CK3_GAME_DIR or CK3_INSTALL_DIR (or pass -GameDir)."
    }

    $version = $null
    if ($InstallDir) {
        $launcherSettings = Join-Path $InstallDir "launcher/launcher-settings.json"
        if (Test-Path -LiteralPath $launcherSettings) {
            try { $version = (Get-Content -LiteralPath $launcherSettings -Raw | ConvertFrom-Json).rawVersion } catch { }
        }
    }

    [pscustomobject]@{
        InstallDir = $InstallDir
        GameDir = $GameDir
        UserDataDir = $UserDataDir
        LogsDir = $LogsDir
        ModDir = $ModDir
        WorkshopDir = $WorkshopDir
        AgotDir = $AgotDir
        GameVersion = $version
    }
}
