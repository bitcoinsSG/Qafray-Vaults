#!/bin/bash
set -e

# Script: qafray-vault.sh
# Description: A utility to manage SPHINCS+ key pairs, sign messages, and verify signatures
#              using a Docker container with OpenSSL and oqs-provider.
# Author: [Your Name]
# Date: July 15, 2025

# Constants
DATA_DIR="pqc-data"
CONTAINER_NAME="qafray-vault"
DOCKER_IMAGE="qafray-vault"
DEFAULT_ALGORITHM="sphincssha2192fsimple"
VALID_ALGORITHMS=("sphincssha2192fsimple" "sphincssha2128fsimple" "sphincssha2128ssimple" "sphincsshake128fsimple")

# Function to display help message
show_help() {
    cat << EOF
Usage: $0 [command] [options]

Commands:
  genkey    Generate a SPHINCS+ key pair
  sign      Sign a message with a private key
  verify    Verify a message with a public key
  list      List available SPHINCS+ algorithms
  help      Display this help message

Options for genkey:
  -a ALGORITHM  Specify SPHINCS+ algorithm (default: $DEFAULT_ALGORITHM)
                Valid algorithms: ${VALID_ALGORITHMS[*]}
  -o OUTPUT     Specify output file for private key (default: ALGORITHM.key)

Options for sign:
  -k KEY_FILE   Specify private key file
  -i INPUT      Specify input message file
  -o OUTPUT     Specify output signature file (default: INPUT.sig)

Options for verify:
  -p PUB_FILE   Specify public key file
  -i INPUT      Specify input message file
  -s SIG_FILE   Specify signature file

Examples:
  $0 genkey -a sphincssha2192fsimple -o mykey.key
  $0 sign -k mykey.key -i message.txt -o message.sig
  $0 verify -p mykey.pub -i message.txt -s message.sig
  $0 list
EOF
    exit 0
}

# Function to validate algorithm
validate_algorithm() {
    local ALGORITHM="$1"
    for valid in "${VALID_ALGORITHMS[@]}"; do
        if [[ "$ALGORITHM" == "$valid" ]]; then
            return 0
        fi
    done
    echo "Error: Invalid algorithm '$ALGORITHM'. Valid options: ${VALID_ALGORITHMS[*]}"
    exit 1
}

# Function to ensure data directory exists
ensure_data_dir() {
    if [[ ! -d "$DATA_DIR" ]]; then
        mkdir -p "$DATA_DIR" || {
            echo "Error: Failed to create directory $DATA_DIR"
            exit 1
        }
    fi
}

# Parse command-line arguments
COMMAND=""
ALGORITHM="$DEFAULT_ALGORITHM"
OUTPUT=""
KEY_FILE=""
INPUT_FILE=""
SIG_FILE=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        genkey|sign|verify|list|help)
            COMMAND="$1"
            shift
            ;;
        -a)
            ALGORITHM="$2"
            shift 2
            ;;
        -o)
            OUTPUT="$2"
            shift 2
            ;;
        -k)
            KEY_FILE="$2"
            shift 2
            ;;
        -i)
            INPUT_FILE="$2"
            shift 2
            ;;
        -p)
            PUB_FILE="$2"
            shift 2
            ;;
        -s)
            SIG_FILE="$2"
            shift 2
            ;;
        *)
            echo "Error: Unknown option '$1'"
            show_help
            ;;
    esac
done

# Handle commands
case "$COMMAND" in
    help)
        show_help
        ;;
    genkey)
        ensure_data_dir
        validate_algorithm "$ALGORITHM"
        OUTPUT="${OUTPUT:-$ALGORITHM.key}"
        echo "Running key generation with algorithm $ALGORITHM..."
        docker run -it --rm --user $(id -u):$(id -g) --name "$CONTAINER_NAME" \
            -v "$(pwd)/$DATA_DIR:/data" \
            -w /data \
            "$DOCKER_IMAGE" genkey "$ALGORITHM" "$OUTPUT"
        ;;
    sign)
        ensure_data_dir
        if [[ -z "$KEY_FILE" || -z "$INPUT_FILE" ]]; then
            echo "Error: sign requires -k KEY_FILE and -i INPUT_FILE"
            show_help
        fi
        SIG_FILE="${SIG_FILE:-$INPUT_FILE.sig}"
        echo "Signing $INPUT_FILE with $KEY_FILE..."
        docker run -it --rm --user $(id -u):$(id -g) --name "$CONTAINER_NAME" \
            -v "$(pwd)/$DATA_DIR:/data" \
            -w /data \
            "$DOCKER_IMAGE" sign "$KEY_FILE" "$INPUT_FILE" "$SIG_FILE"
        ;;
    verify)
        ensure_data_dir
        if [[ -z "$PUB_FILE" || -z "$INPUT_FILE" || -z "$SIG_FILE" ]]; then
            echo "Error: verify requires -p PUB_FILE, -i INPUT_FILE, and -s SIG_FILE"
            show_help
        fi
        echo "Verifying $INPUT_FILE with $PUB_FILE and $SIG_FILE..."
        docker run -it --rm --user $(id -u):$(id -g) --name "$CONTAINER_NAME" \
            -v "$(pwd)/$DATA_DIR:/data" \
            -w /data \
            "$DOCKER_IMAGE" verify "$PUB_FILE" "$INPUT_FILE" "$SIG_FILE"
        ;;
    *)
        ensure_data_dir
        echo "Running default key generation with algorithm $DEFAULT_ALGORITHM..."
        docker run -it --rm --user $(id -u):$(id -g) --name "$CONTAINER_NAME" \
            -v "$(pwd)/$DATA_DIR:/data" \
            -w /data \
            "$DOCKER_IMAGE"
        ;;
esac

