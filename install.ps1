# Agentix Installer for Windows
# Usage: irm https://raw.githubusercontent.com/awhereai/agentix/main/install.ps1 | iex

$ErrorActionPreference = "Stop"

$Version = if ($env:AGENTIX_VERSION) { $env:AGENTIX_VERSION } else { "latest" }
$InstallDir = if ($env:AGENTIX_INSTALL_DIR) { $env:AGENTIX_INSTALL_DIR } else { "$env:USERPROFILE\.local\bin" }
$Repo = "awhereai/agentix"

function Write-Info { param($Message) Write-Host "==> " -ForegroundColor Cyan -NoNewline; Write-Host $Message }
function Write-Success { param($Message) Write-Host "✓ " -ForegroundColor Green -NoNewline; Write-Host $Message }
function Write-Warn { param($Message) Write-Host "! " -ForegroundColor Yellow -NoNewline; Write-Host $Message }
function Write-Err { param($Message) Write-Host "✗ " -ForegroundColor Red -NoNewline; Write-Host $Message }

function Get-Architecture {
    $arch = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture
    switch ($arch) {
        "X64" { return "x86_64" }
        "Arm64" { return "aarch64" }
        default { throw "Unsupported architecture: $arch" }
    }
}

function Get-Target {
    $arch = Get-Architecture
    return "$arch-pc-windows-msvc"
}

function Get-LatestVersion {
    try {
        $releases = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases" -ErrorAction Stop
        foreach ($release in $releases) {
            if ($release.tag_name -match "^v(.+)$") {
                return $Matches[1]
            }
        }
    } catch {
        return $null
    }
    return $null
}

function Install-FromRelease {
    param($Ver, $Target)

    $archiveName = "agentix-$Ver-$Target.zip"
    $downloadUrl = "https://github.com/$Repo/releases/download/v$Ver/$archiveName"

    Write-Info "Downloading agentix v$Ver for $Target..."
    Write-Host "    $downloadUrl" -ForegroundColor DarkGray

    $tempDir = New-Item -ItemType Directory -Path (Join-Path $env:TEMP "agentix-install-$(Get-Random)")
    $archivePath = Join-Path $tempDir "agentix.zip"

    try {
        Invoke-WebRequest -Uri $downloadUrl -OutFile $archivePath -ErrorAction Stop

        Write-Info "Extracting..."
        Expand-Archive -Path $archivePath -DestinationPath $tempDir -Force

        if (-not (Test-Path $InstallDir)) {
            Write-Info "Creating install directory: $InstallDir"
            New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
        }

        Write-Info "Installing to $InstallDir..."
        Copy-Item (Join-Path $tempDir "agentix.exe") -Destination $InstallDir -Force

        return $true
    } catch {
        return $false
    } finally {
        Remove-Item -Recurse -Force $tempDir -ErrorAction SilentlyContinue
    }
}

function Install-FromSource {
    if (-not (Get-Command cargo -ErrorAction SilentlyContinue)) {
        Write-Err "Rust/Cargo not found. Please install Rust first: https://rustup.rs"
        exit 1
    }

    $tempDir = New-Item -ItemType Directory -Path (Join-Path $env:TEMP "agentix-build-$(Get-Random)")

    try {
        Write-Info "Cloning repository..."
        git clone --depth 1 "https://github.com/awhereai/contextual.git" (Join-Path $tempDir "contextual")
        if ($LASTEXITCODE -ne 0) { throw "Failed to clone repository" }

        Write-Info "Building agentix (this may take a moment)..."
        Push-Location (Join-Path $tempDir "contextual\apps\agentix")
        cargo build --release
        if ($LASTEXITCODE -ne 0) { throw "Build failed" }
        Pop-Location

        if (-not (Test-Path $InstallDir)) {
            Write-Info "Creating install directory: $InstallDir"
            New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
        }

        Write-Info "Installing to $InstallDir..."
        Copy-Item (Join-Path $tempDir "contextual\apps\agentix\target\release\agentix.exe") -Destination $InstallDir -Force
    } finally {
        Remove-Item -Recurse -Force $tempDir -ErrorAction SilentlyContinue
    }
}

function Add-ToPath {
    $currentPath = [Environment]::GetEnvironmentVariable("Path", "User")
    if ($currentPath -notlike "*$InstallDir*") {
        Write-Host ""
        Write-Warn "Add agentix to your PATH by running:"
        Write-Host ""
        Write-Host "    `$env:Path += `";$InstallDir`"" -ForegroundColor White
        Write-Host ""
        Write-Host "To make it permanent, add $InstallDir to your user PATH in System Properties."
    }
}

# Main
Write-Host ""
Write-Host "┌─────────────────────────────────┐" -ForegroundColor Cyan
Write-Host "│  Agentix Installer              │" -ForegroundColor Cyan
Write-Host "│  Interactive AI Agent Terminal  │" -ForegroundColor Cyan
Write-Host "└─────────────────────────────────┘" -ForegroundColor Cyan
Write-Host ""

$target = Get-Target
$installed = $false

# Try to download pre-built binary
if ($Version -eq "latest") {
    Write-Info "Checking for latest release..."
    $Version = Get-LatestVersion
}

if ($Version) {
    if (Install-FromRelease -Ver $Version -Target $target) {
        $installed = $true
    } else {
        Write-Warn "Pre-built binary not available for $target"
    }
} else {
    Write-Warn "No releases found"
}

# Fall back to building from source
if (-not $installed) {
    Write-Info "Building from source..."
    Install-FromSource
}

Write-Host ""
Write-Success "Agentix installed successfully!"
Write-Host ""
Write-Host "    Run " -NoNewline
Write-Host "agentix" -ForegroundColor Cyan -NoNewline
Write-Host " to start"

Add-ToPath
Write-Host ""
