#!/bin/bash
# Common utility functions for Qafray Vault

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1" >&2
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1" >&2
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1" >&2
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1" >&2
}

# Error handling
die() {
    log_error "$1"
    exit 1
}

# File operations
ensure_directory() {
    local dir="$1"
    local mode="${2:-755}"
    
    if [[ ! -d "$dir" ]]; then
        mkdir -p "$dir" || die "Failed to create directory: $dir"
        chmod "$mode" "$dir"
        log_info "Created directory: $dir"
    fi
}

validate_file_exists() {
    local file="$1"
    local description="${2:-file}"
    
    [[ -f "$file" ]] || die "$description not found: $file"
}

validate_file_readable() {
    local file="$1"
    local description="${2:-file}"
    
    validate_file_exists "$file" "$description"
    [[ -r "$file" ]] || die "$description not readable: $file"
}

secure_file_permissions() {
    local file="$1"
    local mode="${2:-600}"
    
    chmod "$mode" "$file" || die "Failed to set permissions on: $file"
}

# Docker operations
is_docker_available() {
    command -v docker >/dev/null 2>&1
}

check_docker_requirements() {
    is_docker_available || die "Docker is required but not installed"
    
    # Check if docker daemon is running
    docker info >/dev/null 2>&1 || die "Docker daemon is not running"
}

# Data directory management
get_data_dir() {
    echo "${PROJECT_ROOT}/pqc-data"
}

ensure_data_dir() {
    local data_dir
    data_dir="$(get_data_dir)"
    ensure_directory "$data_dir" 700
}

# Algorithm validation
validate_algorithm_name() {
    local algorithm="$1"
    
    # Check if algorithm follows naming convention (family.hash.security.variant)
    if [[ ! "$algorithm" =~ ^[a-z]+\.[a-z0-9]+\.[0-9]+\.[a-z]+$ ]]; then
        die "Invalid algorithm format: $algorithm (expected: family.hash.security.variant)"
    fi
}

# Key file operations  
get_key_path() {
    local algorithm="$1"
    local key_name="${2:-$algorithm}"
    local data_dir
    data_dir="$(get_data_dir)"
    echo "$data_dir/${key_name}.key"
}

get_pubkey_path() {
    local algorithm="$1"
    local key_name="${2:-$algorithm}"
    local data_dir
    data_dir="$(get_data_dir)"
    echo "$data_dir/${key_name}.pub"
}

# Progress indication
show_spinner() {
    local pid=$1
    local delay=0.1
    local spinstr='|/-\'
    
    while ps -p $pid > /dev/null 2>&1; do
        local temp=${spinstr#?}
        printf " [%c]  " "$spinstr"
        local spinstr=$temp${spinstr%"$temp"}
        sleep $delay
        printf "\b\b\b\b\b\b"
    done
    printf "    \b\b\b\b"
}