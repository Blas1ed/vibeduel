# VibeDuel Installer for Windows
param(
    [string]$Version = "",
    [switch]$NoModifyPath,
    [switch]$Help
)

$ErrorActionPreference = "Stop"

function Show-Help {
    Write-Host @"
VibeDuel Installer (Windows)

Usage: install.ps1 [options]

Options:
    -h, -Help               Display this help message
    -v, -Version <version>  Install a specific version (e.g., 1.0.180)
    -NoModifyPath           Don't modify PATH environment variable

Examples:
    irm https://vibeduel.ai/install.ps1 | iex
    irm https://vibeduel.ai/install.ps1 | iex -Version 1.0.180
"@
}

if ($Help) {
    Show-Help
    exit 0
}

# Detect architecture
$arch = [System.Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture
switch ($arch) {
    "X64" { $targetArch = "x64" }
    "Arm64" { $targetArch = "arm64" }
    default {
        Write-Error "Unsupported architecture: $arch"
        exit 1
    }
}

$target = "windows-$targetArch"
$filename = "opencode-$target.zip"

# Installation directory (user local)
$installDir = Join-Path $env:USERPROFILE ".local\bin"
New-Item -ItemType Directory -Force -Path $installDir | Out-Null

# Determine version to download
if ($Version) {
    # Remove leading 'v' if present
    $Version = $Version -replace '^v', ''
    $url = "https://github.com/vibeduel-project/vibeduel/releases/download/v${Version}/${filename}"
    $specificVersion = $Version
    
    # Verify the release exists
    try {
        $response = Invoke-WebRequest -Uri "https://github.com/vibeduel-project/vibeduel/releases/tag/v${Version}" -Method Head -UseBasicParsing
        if ($response.StatusCode -eq 404) {
            Write-Error "Release v${Version} not found"
            Write-Host "Available releases: https://github.com/vibeduel-project/vibeduel/releases"
            exit 1
        }
    } catch {
        Write-Error "Could not verify release v${Version}"
        exit 1
    }
} else {
    $url = "https://github.com/vibeduel-project/vibeduel/releases/latest/download/${filename}"
    
    # Fetch latest version
    try {
        $releaseInfo = Invoke-RestMethod -Uri "https://api.github.com/repos/vibeduel-project/vibeduel/releases/latest" -UseBasicParsing
        $specificVersion = $releaseInfo.tag_name -replace '^v', ''
    } catch {
        Write-Error "Failed to fetch version information"
        exit 1
    }
}

Write-Host "`nInstalling vibeduel version: $specificVersion" -ForegroundColor Gray

# Download
$tempDir = Join-Path $env:TEMP "vibeduel_install_$([System.Guid]::NewGuid().ToString())"
New-Item -ItemType Directory -Force -Path $tempDir | Out-Null
$tmpFile = Join-Path $tempDir $filename

try {
    Write-Host "Downloading from $url..." -ForegroundColor Gray
    $ProgressPreference = 'SilentlyContinue'
    Invoke-WebRequest -Uri $url -OutFile $tmpFile -UseBasicParsing
    $ProgressPreference = 'Continue'
    
    # Validate download
    if (-not (Test-Path $tmpFile)) {
        Write-Error "Download failed: $filename not found"
        exit 1
    }
    
    # Extract
    Write-Host "Extracting..." -ForegroundColor Gray
    Expand-Archive -Path $tmpFile -DestinationPath $tempDir -Force
    
    # The archive should contain a binary named 'opencode'
    $extractedBinary = Join-Path $tempDir "opencode.exe"
    
    if (-not (Test-Path $extractedBinary)) {
        # Try without .exe extension
        $extractedBinary = Join-Path $tempDir "opencode"
        if (-not (Test-Path $extractedBinary)) {
            Write-Error "Binary not found in archive (expected: opencode.exe or opencode)"
            exit 1
        }
    }
    
    # Install
    $targetPath = Join-Path $installDir "vibeduel.exe"
    Move-Item -Path $extractedBinary -Destination $targetPath -Force
    
    # Validate installation
    if (-not (Test-Path $targetPath)) {
        Write-Error "Installation validation failed"
        exit 1
    }
    
    Write-Host "Successfully installed to $targetPath" -ForegroundColor Green
    
} finally {
    Remove-Item -Path $tempDir -Recurse -Force -ErrorAction SilentlyContinue
}

# Add to PATH
if (-not $NoModifyPath.IsPresent) {
    $currentPath = [Environment]::GetEnvironmentVariable("Path", "User")
    
    if ($currentPath -notlike "*$installDir*") {
        Write-Host ""
        Write-Host "Adding $installDir to your PATH..." -ForegroundColor Gray
        
        $newPath = "$installDir;$currentPath"
        [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
        
        Write-Host "Successfully added to PATH" -ForegroundColor Green
        Write-Host ""
        Write-Host "IMPORTANT: You need to restart your terminal for the PATH changes to take effect." -ForegroundColor Yellow
        Write-Host "Alternatively, you can run this command in your current session:" -ForegroundColor Yellow
        Write-Host "`$env:Path += `";$installDir`"" -ForegroundColor Cyan
    } else {
        Write-Host "PATH already contains $installDir" -ForegroundColor Gray
    }
}

Write-Host ""
Write-Host "▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄"
Write-Host "█                           █"
Write-Host "█          ▀   █            █"
Write-Host "█  █   █  ▀█   █▀▀▀▄ ▄▀▀▀▄  █"
Write-Host "█   █ █    █   █   █ █▀▀▀▀  █"
Write-Host "█    █    ▄█▄  █▄▄▄▀ ▀▄▄▄▄  █"
Write-Host "█                           █"
Write-Host "█████████████████████████████"
Write-Host "███████ ██████████████▄ █████"
Write-Host "███▀▄▄▄ █ ███ █▀▄▄▄▀███ █████"
Write-Host "███ ███ █ ███ █ ▄▄▄▄███ █████"
Write-Host "███▄▀▀▀ █▄▀▀▀ █▄▀▀▀▀███▄▀▀███"
Write-Host "█████████████████████████████"
Write-Host ""
Write-Host "The free open-source AI coding arena. Based on OpenCode. To start:" -ForegroundColor Gray
Write-Host ""
Write-Host "cd <project>  # Open directory" -ForegroundColor Gray
Write-Host "vibeduel      # Run command" -ForegroundColor White
Write-Host ""
Write-Host "For more information visit https://vibeduel.ai" -ForegroundColor Gray
Write-Host ""
