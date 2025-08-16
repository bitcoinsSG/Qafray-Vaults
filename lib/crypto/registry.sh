#!/bin/bash
# Algorithm registry for post-quantum cryptographic algorithms

# Algorithm discovery and validation
list_algorithms() {
    local family_filter="$1"
    local security_filter="$2"
    
    echo "Available Post-Quantum Algorithms:"
    echo "=================================="
    echo
    
    local algorithms=()
    
    # Extract algorithm names from configuration
    for key in "${!ALGORITHM_CONFIG[@]}"; do
        if [[ "$key" =~ ^([^.]+\.[^.]+\.[^.]+\.[^.]+)\.openssl_name$ ]]; then
            local algo="${BASH_REMATCH[1]}"
            
            # Apply filters
            if [[ -n "$family_filter" ]]; then
                [[ "$algo" =~ ^${family_filter}\. ]] || continue
            fi
            
            if [[ -n "$security_filter" ]]; then
                local security_bits
                security_bits="$(get_algorithm_config "$algo" "security_bits")"
                [[ "$security_bits" == "$security_filter" ]] || continue
            fi
            
            algorithms+=("$algo")
        fi
    done
    
    # Sort and display
    if [[ ${#algorithms[@]} -gt 0 ]]; then
        printf '%s\n' "${algorithms[@]}" | sort | while read -r algo; do
            display_algorithm_info "$algo"
        done
    else
        echo "No algorithms found matching criteria"
    fi
}

display_algorithm_info() {
    local algorithm="$1"
    local openssl_name security_bits hash_function variant description
    local key_size sig_size
    
    openssl_name="$(get_algorithm_config "$algorithm" "openssl_name")"
    security_bits="$(get_algorithm_config "$algorithm" "security_bits")"
    hash_function="$(get_algorithm_config "$algorithm" "hash_function")"
    variant="$(get_algorithm_config "$algorithm" "variant")"
    description="$(get_algorithm_config "$algorithm" "description")"
    key_size="$(get_algorithm_config "$algorithm" "key_size")"
    sig_size="$(get_algorithm_config "$algorithm" "sig_size")"
    
    echo "Algorithm: $algorithm"
    echo "  Description: $description"
    echo "  OpenSSL Name: $openssl_name"
    echo "  Security Level: $security_bits bits"
    echo "  Hash Function: $hash_function"
    echo "  Variant: $variant"
    echo "  Key Size: $key_size bytes"
    echo "  Signature Size: $sig_size bytes"
    echo
}

# Validate algorithm exists and is configured
validate_algorithm() {
    local algorithm="$1"
    
    # Check algorithm name format
    validate_algorithm_name "$algorithm"
    
    # Check if algorithm is configured
    local openssl_name
    openssl_name="$(get_algorithm_config "$algorithm" "openssl_name")"
    
    if [[ -z "$openssl_name" ]]; then
        log_error "Algorithm '$algorithm' not found in configuration"
        echo
        echo "Available algorithms:"
        list_algorithms | grep "Algorithm:" | sed 's/Algorithm: /  /'
        die "Use 'qafray-vault list' to see all available algorithms"
    fi
    
    log_info "Validated algorithm: $algorithm (OpenSSL: $openssl_name)"
    return 0
}

# Get algorithm families
list_algorithm_families() {
    local families=()
    
    for key in "${!ALGORITHM_CONFIG[@]}"; do
        if [[ "$key" =~ ^([^.]+)\. ]]; then
            local family="${BASH_REMATCH[1]}"
            if [[ ! " ${families[*]} " =~ " ${family} " ]]; then
                families+=("$family")
            fi
        fi
    done
    
    printf '%s\n' "${families[@]}" | sort
}

# Get security levels for a family
list_security_levels() {
    local family="$1"
    local levels=()
    
    for key in "${!ALGORITHM_CONFIG[@]}"; do
        if [[ "$key" =~ ^${family}\.([^.]+)\.([0-9]+)\.([^.]+)\.security_bits$ ]]; then
            local level="${BASH_REMATCH[2]}"
            if [[ ! " ${levels[*]} " =~ " ${level} " ]]; then
                levels+=("$level")
            fi
        fi
    done
    
    printf '%s\n' "${levels[@]}" | sort -n
}

# Algorithm selection helpers
suggest_algorithm() {
    local use_case="$1"
    
    case "$use_case" in
        "fast"|"performance")
            echo "sphincs.sha2.128.fast"
            ;;
        "secure"|"security")
            echo "sphincs.sha2.256.simple"
            ;;
        "balanced"|"recommended"|*)
            echo "sphincs.sha2.192.fast"
            ;;
    esac
}

# Get recommended algorithm for Bitcoin use case
get_bitcoin_recommended_algorithm() {
    # 192-bit security is recommended for Bitcoin as it provides
    # good balance between security and signature size
    echo "sphincs.sha2.192.fast"
}

# Algorithm compatibility checks
check_algorithm_compatibility() {
    local algorithm="$1"
    local use_case="$2"
    
    local security_bits
    security_bits="$(get_algorithm_config "$algorithm" "security_bits")"
    
    case "$use_case" in
        "bitcoin")
            if [[ "$security_bits" -lt 128 ]]; then
                log_warn "Algorithm $algorithm provides less than 128-bit security"
                return 1
            fi
            ;;
        "long-term")
            if [[ "$security_bits" -lt 256 ]]; then
                log_warn "Algorithm $algorithm may not provide sufficient long-term security"
                return 1
            fi
            ;;
    esac
    
    return 0
}