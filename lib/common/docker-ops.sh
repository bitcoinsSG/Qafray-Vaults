#!/bin/bash
# Docker operations for cryptographic functions

# Generate key pair using Docker container
docker_genkey() {
    local algorithm="$1"
    local output_name="$2"
    
    # Get OpenSSL algorithm name
    local openssl_name
    openssl_name="$(get_algorithm_config "$algorithm" "openssl_name")"
    
    if [[ -z "$openssl_name" ]]; then
        die "No OpenSSL name configured for algorithm: $algorithm"
    fi
    
    # Check Docker requirements
    check_docker_requirements
    
    # Get configuration
    local docker_image container_name data_dir
    docker_image="$(get_config "docker_image")"
    container_name="$(get_config "container_name")"
    data_dir="$(get_data_dir)"
    
    # Ensure data directory exists
    ensure_data_dir
    
    # Generate key pair in Docker container
    log_info "Running Docker container for key generation..."
    
    docker run -it --rm \
        --user "$(id -u):$(id -g)" \
        --name "$container_name" \
        -v "$data_dir:/data" \
        -w /data \
        "$docker_image" genkey "$openssl_name" "${output_name}.key" || {
        die "Key generation failed in Docker container"
    }
    
    # Verify files were created
    local private_key_file="$data_dir/${output_name}.key"
    local public_key_file="$data_dir/${output_name}.pub"
    
    validate_file_exists "$private_key_file" "Private key"
    validate_file_exists "$public_key_file" "Public key"
    
    # Set secure permissions
    secure_file_permissions "$private_key_file" 600
    secure_file_permissions "$public_key_file" 644
    
    log_success "Key generation completed successfully"
}

# Sign message using Docker container
docker_sign() {
    local key_file="$1"
    local message_file="$2"
    local signature_file="$3"
    
    check_docker_requirements
    validate_file_readable "$key_file" "Private key"
    validate_file_readable "$message_file" "Message file"
    
    local docker_image container_name data_dir
    docker_image="$(get_config "docker_image")"
    container_name="$(get_config "container_name")"
    data_dir="$(get_data_dir)"
    
    log_info "Signing message with Docker container..."
    
    docker run -it --rm \
        --user "$(id -u):$(id -g)" \
        --name "$container_name" \
        -v "$data_dir:/data" \
        -w /data \
        "$docker_image" sign "$(basename "$key_file")" "$(basename "$message_file")" "$(basename "$signature_file")" || {
        die "Message signing failed in Docker container"
    }
    
    validate_file_exists "$signature_file" "Signature file"
    log_success "Message signed successfully"
}

# Verify signature using Docker container
docker_verify() {
    local public_key_file="$1"
    local message_file="$2"
    local signature_file="$3"
    
    check_docker_requirements
    validate_file_readable "$public_key_file" "Public key"
    validate_file_readable "$message_file" "Message file"
    validate_file_readable "$signature_file" "Signature file"
    
    local docker_image container_name data_dir
    docker_image="$(get_config "docker_image")"
    container_name="$(get_config "container_name")"
    data_dir="$(get_data_dir)"
    
    log_info "Verifying signature with Docker container..."
    
    docker run -it --rm \
        --user "$(id -u):$(id -g)" \
        --name "$container_name" \
        -v "$data_dir:/data" \
        -w /data \
        "$docker_image" verify "$(basename "$public_key_file")" "$(basename "$message_file")" "$(basename "$signature_file")" || {
        die "Signature verification failed"
    }
    
    log_success "Signature verification successful"
}

# List available algorithms in Docker container
docker_list_algorithms() {
    check_docker_requirements
    
    local docker_image container_name
    docker_image="$(get_config "docker_image")"
    container_name="$(get_config "container_name")"
    
    log_info "Querying available algorithms from Docker container..."
    
    docker run -it --rm \
        --name "$container_name" \
        "$docker_image" list || {
        log_warn "Failed to query algorithms from Docker container"
    }
}

# Build Docker image if it doesn't exist
ensure_docker_image() {
    local docker_image
    docker_image="$(get_config "docker_image")"
    
    if ! docker image inspect "$docker_image" >/dev/null 2>&1; then
        log_info "Docker image '$docker_image' not found, building..."
        build_docker_image
    fi
}

# Build Docker image
build_docker_image() {
    local docker_image
    docker_image="$(get_config "docker_image")"
    
    check_docker_requirements
    
    log_info "Building Docker image: $docker_image"
    
    docker build \
        --progress=plain \
        -t "$docker_image" \
        "$PROJECT_ROOT/docker/" || {
        die "Failed to build Docker image"
    }
    
    log_success "Docker image built successfully"
}