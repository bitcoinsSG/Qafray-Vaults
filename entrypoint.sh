#!/bin/bash
set -e

# Set environment variables for OpenSSL and library paths
export OPENSSL_CONF=/etc/ssl/openssl.cnf
export LD_LIBRARY_PATH=/usr/local/lib:/usr/lib/x86_64-linux-gnu:/usr/lib/x86_64-linux-gnu/ossl-modules:$LD_LIBRARY_PATH

# Debug: Show provider information
echo "Loaded providers:"
openssl list -providers

# Function to generate a SPHINCS+ key pair
generate_key() {
    local ALGORITHM="$1"
    local OUTPUT_FILE="${2:-$ALGORITHM.key}"
    local PUB_FILE="${OUTPUT_FILE%.*}.pub"
    
    echo "Generating $ALGORITHM key pair..."
    if ! openssl genpkey -algorithm "$ALGORITHM" -out "$OUTPUT_FILE"; then
        echo "Error: Failed to generate private key for $ALGORITHM"
        exit 1
    fi
    if ! openssl pkey -in "$OUTPUT_FILE" -pubout -out "$PUB_FILE"; then
        echo "Error: Failed to extract public key from $OUTPUT_FILE"
        exit 1
    fi
    echo "Private key: $OUTPUT_FILE"
    echo "Public key:  $PUB_FILE"
}

# Function to sign a message with a private key
sign_message() {
    local KEY_FILE="$1"
    local INPUT_FILE="$2"
    local SIG_FILE="${3:-$INPUT_FILE.sig}"
    
    echo "Signing $INPUT_FILE with $KEY_FILE..."
    if ! openssl dgst -sign "$KEY_FILE" -out "$SIG_FILE" "$INPUT_FILE"; then
        echo "Error: Failed to sign $INPUT_FILE with $KEY_FILE"
        exit 1
    fi
    echo "Signature: $SIG_FILE"
}

# Function to verify a message with a public key
verify_message() {
    local PUB_FILE="$1"
    local INPUT_FILE="$2"
    local SIG_FILE="$3"
    
    echo "Verifying $INPUT_FILE with $PUB_FILE and $SIG_FILE..."
    if ! openssl dgst -verify "$PUB_FILE" -signature "$SIG_FILE" "$INPUT_FILE"; then
        echo "Error: Verification failed for $INPUT_FILE"
        exit 1
    fi
    echo "Verification successful"
}

# Main command handler
case "$1" in
    list)
        echo "Available SPHINCS+ algorithms:"
        openssl list -signature-algorithms | grep sphincs | sort
        ;;
    genkey)
        generate_key "$2" "$3"
        ;;
    sign)
        sign_message "$2" "$3" "$4"
        ;;
    verify)
        verify_message "$2" "$3" "$4"
        ;;
    *)
        # Default: generate key pair with sphincssha2192fsimple
        generate_key "sphincssha2192fsimple" "qafray-vault.key"
        ;;
esac

