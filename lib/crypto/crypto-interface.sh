#!/bin/bash
# Cryptographic operations interface

# Main crypto command dispatcher
crypto_command() {
    local command="$1"
    shift
    
    case "$command" in
        genkey)
            crypto_genkey "$@"
            ;;
        sign)
            crypto_sign "$@"
            ;;
        verify)
            crypto_verify "$@"
            ;;
        list)
            crypto_list "$@"
            ;;
        *)
            die "Unknown crypto command: $command"
            ;;
    esac
}

# Generate key pair
crypto_genkey() {
    local algorithm=""
    local output=""
    local help=false
    
    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --algorithm|-a)
                algorithm="$2"
                shift 2
                ;;
            --output|-o)
                output="$2"
                shift 2
                ;;
            --help|-h)
                help=true
                shift
                ;;
            *)
                die "Unknown option for genkey: $1"
                ;;
        esac
    done
    
    if [[ "$help" == true ]]; then
        cat << EOF
Generate a post-quantum cryptographic key pair

Usage: qafray-vault genkey [options]

Options:
  --algorithm, -a ALGO  Algorithm to use (default: $(get_config "default_algorithm"))
  --output, -o NAME     Output key name (default: algorithm name)
  --help, -h            Show this help

Examples:
  qafray-vault genkey --algorithm sphincs.sha2.192.fast
  qafray-vault genkey -a sphincs.sha2.128.fast -o mykey
EOF
        return 0
    fi
    
    # Use default algorithm if not specified
    algorithm="${algorithm:-$(get_config "default_algorithm")}"
    
    # Validate algorithm
    validate_algorithm "$algorithm"
    
    # Set output name
    output="${output:-$algorithm}"
    
    # Ensure data directory exists
    ensure_data_dir
    
    # Generate keys using Docker
    log_info "Generating key pair with algorithm: $algorithm"
    source "$PROJECT_ROOT/lib/common/docker-ops.sh"
    docker_genkey "$algorithm" "$output"
    
    log_success "Key pair generated successfully"
    log_info "Private key: $(get_key_path "$algorithm" "$output")"
    log_info "Public key: $(get_pubkey_path "$algorithm" "$output")"
}

# Sign message
crypto_sign() {
    echo "Sign functionality - to be implemented"
}

# Verify signature
crypto_verify() {
    echo "Verify functionality - to be implemented"
}

# List algorithms
crypto_list() {
    local family=""
    local security=""
    local help=false
    
    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --family|-f)
                family="$2"
                shift 2
                ;;
            --security|-s)
                security="$2"
                shift 2
                ;;
            --help|-h)
                help=true
                shift
                ;;
            *)
                die "Unknown option for list: $1"
                ;;
        esac
    done
    
    if [[ "$help" == true ]]; then
        cat << EOF
List available post-quantum algorithms

Usage: qafray-vault list [options]

Options:
  --family, -f FAMILY     Filter by algorithm family (e.g., sphincs)
  --security, -s BITS     Filter by security level (e.g., 128, 192, 256)
  --help, -h              Show this help

Examples:
  qafray-vault list
  qafray-vault list --family sphincs
  qafray-vault list --security 192
EOF
        return 0
    fi
    
    list_algorithms "$family" "$security"
}