#!/bin/bash
# Configuration management for Qafray Vault

# Configuration variables
declare -A CONFIG
declare -A ALGORITHM_CONFIG

# Default configuration
CONFIG[data_dir]="pqc-data"
CONFIG[docker_image]="qafray-vault"
CONFIG[container_name]="qafray-vault"
CONFIG[default_algorithm]="sphincs.sha2.192.fast"

# Initialize configuration system
init_config() {
    local config_dir="$PROJECT_ROOT/config"
    
    # Load default configuration
    load_default_config
    
    # Load algorithm configurations
    load_algorithm_configs "$config_dir/algorithms"
    
    # Load user configuration if exists
    local user_config="$config_dir/user.conf"
    if [[ -f "$user_config" ]]; then
        source "$user_config"
    fi
}

load_default_config() {
    local default_config="$PROJECT_ROOT/config/default.conf"
    if [[ -f "$default_config" ]]; then
        source "$default_config"
    fi
}

load_algorithm_configs() {
    local algo_config_dir="$1"
    
    if [[ -d "$algo_config_dir" ]]; then
        for config_file in "$algo_config_dir"/*.conf; do
            [[ -f "$config_file" ]] && source "$config_file"
        done
    fi
}

# Configuration getters
get_config() {
    local key="$1"
    local default="$2"
    echo "${CONFIG[$key]:-$default}"
}

get_algorithm_config() {
    local algorithm="$1"
    local property="$2"
    local key="${algorithm}.${property}"
    echo "${ALGORITHM_CONFIG[$key]}"
}

# Show current configuration
show_config() {
    echo "=== Qafray Vault Configuration ==="
    echo
    
    echo "General Settings:"
    for key in "${!CONFIG[@]}"; do
        echo "  $key: ${CONFIG[$key]}"
    done
    
    echo
    echo "Available Algorithms:"
    list_configured_algorithms
}

list_configured_algorithms() {
    local algorithms=()
    
    # Extract unique algorithm names from ALGORITHM_CONFIG
    for key in "${!ALGORITHM_CONFIG[@]}"; do
        if [[ "$key" =~ ^([^.]+\.[^.]+\.[^.]+\.[^.]+)\.openssl_name$ ]]; then
            algorithms+=("${BASH_REMATCH[1]}")
        fi
    done
    
    # Sort and display algorithms
    if [[ ${#algorithms[@]} -gt 0 ]]; then
        printf '%s\n' "${algorithms[@]}" | sort | while read -r algo; do
            local openssl_name security_bits hash_function variant
            openssl_name="$(get_algorithm_config "$algo" "openssl_name")"
            security_bits="$(get_algorithm_config "$algo" "security_bits")"
            hash_function="$(get_algorithm_config "$algo" "hash_function")"
            variant="$(get_algorithm_config "$algo" "variant")"
            
            printf "  %-30s (OpenSSL: %s, %s-bit %s %s)\n" \
                "$algo" "$openssl_name" "$security_bits" "$hash_function" "$variant"
        done
    else
        echo "  No algorithms configured"
    fi
}

# Validate configuration
validate_config() {
    # Check required configuration
    local data_dir
    data_dir="$(get_config "data_dir")"
    [[ -n "$data_dir" ]] || die "data_dir not configured"
    
    # Check Docker configuration
    local docker_image
    docker_image="$(get_config "docker_image")"
    [[ -n "$docker_image" ]] || die "docker_image not configured"
    
    # Validate default algorithm exists
    local default_algo
    default_algo="$(get_config "default_algorithm")"
    if [[ -n "$default_algo" ]]; then
        local openssl_name
        openssl_name="$(get_algorithm_config "$default_algo" "openssl_name")"
        [[ -n "$openssl_name" ]] || log_warn "Default algorithm '$default_algo' not found in configuration"
    fi
}