#!/usr/bin/env bash
set -euo pipefail

# Agentix Installer
# Usage: curl -fsSL https://raw.githubusercontent.com/awhereai/agentix/main/install.sh | bash

VERSION="${AGENTIX_VERSION:-latest}"
INSTALL_DIR="${AGENTIX_INSTALL_DIR:-$HOME/.local/bin}"
REPO="awhereai/agentix"
BUILD_FROM_SOURCE="${AGENTIX_BUILD_FROM_SOURCE:-false}"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
DIM='\033[2m'
NC='\033[0m' # No Color

info() {
    echo -e "${CYAN}==>${NC} $1"
}

success() {
    echo -e "${GREEN}✓${NC} $1"
}

warn() {
    echo -e "${YELLOW}!${NC} $1"
}

error() {
    echo -e "${RED}✗${NC} $1" >&2
    exit 1
}

# Detect OS
detect_os() {
    case "$(uname -s)" in
        Linux*)  OS="unknown-linux-gnu" ;;
        Darwin*) OS="apple-darwin" ;;
        MINGW*|MSYS*|CYGWIN*) error "Windows is not yet supported. Please use WSL or PowerShell installer." ;;
        *)       error "Unsupported operating system: $(uname -s)" ;;
    esac
}

# Detect architecture
detect_arch() {
    case "$(uname -m)" in
        x86_64|amd64) ARCH="x86_64" ;;
        arm64|aarch64) ARCH="aarch64" ;;
        *)            error "Unsupported architecture: $(uname -m)" ;;
    esac
}

# Get target triple
get_target() {
    TARGET="${ARCH}-${OS}"
}

# Check for required commands
check_requirements() {
    for cmd in curl tar; do
        if ! command -v "$cmd" &> /dev/null; then
            error "Required command not found: $cmd"
        fi
    done
}

# Create install directory
ensure_install_dir() {
    if [[ ! -d "$INSTALL_DIR" ]]; then
        info "Creating install directory: $INSTALL_DIR"
        mkdir -p "$INSTALL_DIR"
    fi
}

# Get latest version from GitHub
get_latest_version() {
    local latest
    latest=$(curl -fsSL "https://api.github.com/repos/${REPO}/releases" 2>/dev/null | \
        grep -o '"tag_name": "v[^"]*"' | \
        head -1 | \
        sed 's/"tag_name": "v\([^"]*\)"/\1/')

    if [[ -z "$latest" ]]; then
        echo ""
    else
        echo "$latest"
    fi
}

# Download and install binary
install_from_release() {
    local tmp_dir
    tmp_dir=$(mktemp -d)
    trap "rm -rf $tmp_dir" EXIT

    local version="$1"
    local archive_name="agentix-${version}-${TARGET}.tar.gz"
    local download_url="https://github.com/${REPO}/releases/download/v${version}/${archive_name}"

    info "Downloading agentix v${version} for ${TARGET}..."
    echo -e "    ${DIM}${download_url}${NC}"

    if curl -fsSL "$download_url" -o "$tmp_dir/agentix.tar.gz" 2>/dev/null; then
        info "Extracting..."
        tar -xzf "$tmp_dir/agentix.tar.gz" -C "$tmp_dir"

        info "Installing to $INSTALL_DIR..."
        cp "$tmp_dir/agentix" "$INSTALL_DIR/agentix"
        chmod +x "$INSTALL_DIR/agentix"
        return 0
    else
        return 1
    fi
}

# Build from source
build_from_source() {
    local tmp_dir
    tmp_dir=$(mktemp -d)
    trap "rm -rf $tmp_dir" EXIT

    if ! command -v cargo &> /dev/null; then
        error "Rust/Cargo not found. Please install Rust first: https://rustup.rs"
    fi

    info "Cloning repository..."
    if ! git clone --depth 1 "https://github.com/awhereai/contextual.git" "$tmp_dir/contextual" 2>/dev/null; then
        error "Failed to clone repository"
    fi

    info "Building agentix (this may take a moment)..."
    cd "$tmp_dir/contextual/apps/agentix"
    if ! cargo build --release 2>/dev/null; then
        error "Build failed"
    fi

    info "Installing to $INSTALL_DIR..."
    cp "target/release/agentix" "$INSTALL_DIR/agentix"
    chmod +x "$INSTALL_DIR/agentix"
}

# Add to PATH instructions
print_path_instructions() {
    local shell_config=""
    local shell_name="${SHELL##*/}"

    case "$shell_name" in
        bash) shell_config="$HOME/.bashrc" ;;
        zsh)  shell_config="$HOME/.zshrc" ;;
        fish) shell_config="$HOME/.config/fish/config.fish" ;;
        *)    shell_config="your shell config" ;;
    esac

    if [[ ":$PATH:" != *":$INSTALL_DIR:"* ]]; then
        echo
        warn "Add agentix to your PATH by adding this line to $shell_config:"
        echo
        if [[ "$shell_name" == "fish" ]]; then
            echo "    set -gx PATH \$PATH $INSTALL_DIR"
        else
            echo "    export PATH=\"\$PATH:$INSTALL_DIR\""
        fi
        echo
        echo "Then restart your terminal or run: source $shell_config"
    fi
}

main() {
    echo
    echo -e "${CYAN}┌─────────────────────────────────┐${NC}"
    echo -e "${CYAN}│${NC}  ${CYAN}Agentix Installer${NC}              ${CYAN}│${NC}"
    echo -e "${CYAN}│${NC}  Interactive AI Agent Terminal  ${CYAN}│${NC}"
    echo -e "${CYAN}└─────────────────────────────────┘${NC}"
    echo

    detect_os
    detect_arch
    get_target
    check_requirements
    ensure_install_dir

    local installed=false

    # Try to download pre-built binary first (unless forced to build)
    if [[ "$BUILD_FROM_SOURCE" != "true" ]]; then
        if [[ "$VERSION" == "latest" ]]; then
            info "Checking for latest release..."
            VERSION=$(get_latest_version)
        fi

        if [[ -n "$VERSION" ]]; then
            if install_from_release "$VERSION"; then
                installed=true
            else
                warn "Pre-built binary not available for ${TARGET}"
            fi
        else
            warn "No releases found"
        fi
    fi

    # Fall back to building from source
    if [[ "$installed" != "true" ]]; then
        info "Building from source..."
        build_from_source
    fi

    echo
    success "Agentix installed successfully!"
    echo
    echo -e "    Run ${CYAN}agentix${NC} to start"

    print_path_instructions
    echo
}

main "$@"
