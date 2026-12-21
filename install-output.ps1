# Copies the built files into install\x86\<Configuration>\, ready to copy into the game.
# Usage (from the project root, after building in Visual Studio):
#   .\install-output.ps1                (Release build)
#   .\install-output.ps1 -Configuration Debug
param(
    [ValidateSet("Release", "Debug")]
    [string]$Configuration = "Release"
)

$ErrorActionPreference = "Stop"
$Root = $PSScriptRoot
$Build = Join-Path $Root "build\x86\Release"
$Out = Join-Path $Root "install\x86\$Configuration"

function Copy-Files($From, $To) {
    if (-not (Test-Path -LiteralPath $From)) {
        throw "Missing: $From (build the solution first)"
    }
    New-Item -ItemType Directory -Path $To -Force | Out-Null
    Copy-Item -Path (Join-Path $From "*") -Destination $To -Recurse -Force
}

function Copy-One($From, $ToDir) {
    if (-not (Test-Path -LiteralPath $From)) {
        throw "Missing: $From (build the solution first)"
    }
    New-Item -ItemType Directory -Path $ToDir -Force | Out-Null
    Copy-Item -LiteralPath $From -Destination $ToDir -Force
}

# Programs
Copy-One (Join-Path $Build "$Configuration\MetaHook.exe") $Out
Copy-One (Join-Path $Build "Plugins\CaptionMod\$Configuration\CaptionMod.dll") (Join-Path $Out "svencoop\metahook\plugins")
Copy-One (Join-Path $Build "Plugins\VGUI2Extension\$Configuration\VGUI2Extension.dll") (Join-Path $Out "svencoop\metahook\plugins")

# Game-data files (downloaded and checked during the build)
Copy-Files (Join-Path $Build "MetaHook\assets\svencoop\metahook\gamedata") (Join-Path $Out "svencoop\metahook\gamedata")
Copy-Files (Join-Path $Build "Plugins\CaptionMod\assets\svencoop\metahook\gamedata\captionmod") (Join-Path $Out "svencoop\metahook\gamedata\captionmod")
Copy-Files (Join-Path $Build "Plugins\VGUI2Extension\assets\svencoop\metahook\gamedata\vgui2extension") (Join-Path $Out "svencoop\metahook\gamedata\vgui2extension")

# Resource files that ship with the project
Copy-Files (Join-Path $Root "assets") $Out
Copy-Files (Join-Path $Root "Plugins\VGUI2Extension\assets") $Out
foreach ($mod in @("svencoop", "gearbox", "echoes")) {
    Copy-Files (Join-Path $Root "Plugins\CaptionMod\assets\$mod") (Join-Path $Out $mod)
}

Write-Host "Done. Files are in: $Out"
