# VibeDuel Uninstaller for Windows
param(
    [switch]$Help,
    [switch]$Yes,
    [switch]$Quiet
)

$ErrorActionPreference = "Stop"

$MUTED = ""
$RED = "`e[0;31m"
$ORANGE = "`e[38;5;214m"
$NC = "`e[0m"

function Show-Help {
    Write-Host @"
VibeDuel Uninstaller (Windows)

Usage: uninstall.ps1 [options]

Options:
    -h, -Help    Display this help message
    -y, -Yes     Skip confirmation prompt
    -q, -Quiet   Minimal output

Examples:
    irm https://vibeduel.ai/uninstall.ps1 | iex
    irm https://vibeduel.ai/uninstall.ps1 | iex -Yes
"@
}

if ($Help) {
    Show-Help
    exit 0
}

function Print-Message {
    param(
        [string]$Level,
        [string]$Message
    )
    
    if ($Quiet -and $Level -ne "error") { return }
    
    $color = switch ($Level) {
        "info" { $NC }
        "warning" { $ORANGE }
        "error" { $RED }
        default { $NC }
    }
    
    Write-Host "${color}${Message}${NC}"
}

$installDir = Join-Path $env:USERPROFILE ".local\bin"
$dataDir = Join-Path $env:LOCALAPPDATA "vibeduel"
$cacheDir = Join-Path $env:LOCALAPPDATA "vibeduel\cache"
$configDir = Join-Path $env:APPDATA "vibeduel"
$stateDir = Join-Path $env:LOCALAPPDATA "vibeduel\state"

$foundSomething = $false

Print-Message "info" "`nThe following will be removed:`n"

$binaryPath = Join-Path $installDir "vibeduel.exe"
if (Test-Path $binaryPath) {
    Print-Message "info" "  Binary         $binaryPath"
    $foundSomething = $true
}

$dirs = @{
    "Data" = $dataDir
    "Cache" = $cacheDir  
    "Config" = $configDir
    "State" = $stateDir
}

foreach ($entry in $dirs.GetEnumerator()) {
    $padded = $entry.Key.PadRight(14)
    if (Test-Path $entry.Value) {
        Print-Message "info" "  ${padded}$($entry.Value)"
        $foundSomething = $true
    }
}

# Check for PATH modification
$currentPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($currentPath -like "*$installDir*") {
    $foundSomething = $true
    Print-Message "info" "  PATH entry     (from User PATH)"
}

# Also check for old install location
$oldDir = Join-Path $env:USERPROFILE ".vibeduel"
if (Test-Path $oldDir) {
    $padded = "Legacy".PadRight(14)
    Print-Message "info" "  ${padded}$oldDir"
    $foundSomething = $true
}

if (-not $foundSomething) {
    Print-Message "info" "Nothing to uninstall — VibeDuel is not installed.`n"
    exit 0
}

Write-Host ""

if (-not $Yes.IsPresent) {
    $response = Read-Host "${ORANGE}Proceed with uninstall? [y/N]${NC}"
    if ($response -ne "y" -and $response -ne "Y") {
        Print-Message "info" "Aborted."
        exit 0
    }
}

Write-Host ""

# Remove binary
$binaryPath = Join-Path $installDir "vibeduel.exe"
if (Test-Path $binaryPath) {
    Remove-Item -Path $binaryPath -Force
    Print-Message "info" "Removed $binaryPath"
}

# Remove data directories
foreach ($dir in $dirs.Values) {
    if (Test-Path $dir) {
        Remove-Item -Path $dir -Recurse -Force
        Print-Message "info" "Removed $dir"
    }
}

# Remove legacy install location
if (Test-Path $oldDir) {
    Remove-Item -Path $oldDir -Recurse -Force
    Print-Message "info" "Removed $oldDir"
}

# Remove from PATH
$currentPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($currentPath -like "*$installDir*") {
    # Remove the directory from PATH
    $newPath = $currentPath -replace [regex]::Escape("$installDir;?"), ""
    # Clean up any double semicolons
    $newPath = $newPath -replace ";;", ";"
    # Remove leading/trailing semicolons
    $newPath = $newPath.TrimEnd(';')

    [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
    Print-Message "info" "Removed $installDir from PATH"
    Print-Message "warning" "You may need to restart your terminal for PATH changes to take effect."
}

Write-Host ""
Print-Message "info" "VibeDuel has been uninstalled."
Write-Host ""