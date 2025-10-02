#!/bin/bash
# setup.sh: Script to prepare the host environment for Docker Pi-hole/Unbound deployment.
set -e # Exit immediately if a command exits with a non-zero status

# --- Configuration ---
# List of configuration directories/files required by docker-compose.yml
CONFIG_DIRS=("etc-pihole" "etc-dnsmasq.d" "unbound-cache" "var-log")
CONFIG_FILES=("unbound.conf")
UID_GID=1000:1000 # Default user/group ID for Pi-hole container

# --- Functions ---

# Function to safely exit on error
handle_error() {
    echo "❌ FATAL ERROR: Setup failed on line $1." >&2
    exit 1
}

# Trap errors and call handle_error with the line number
trap 'handle_error $LINENO' ERR

# Function to check for required environment variables
validate_env_vars() {
    echo "🔍 Validating environment variables from .env..."
    local required_vars=("WEBPASSWORD" "MACVLAN_PARENT_IFACE" "PIHOLE_MACVLAN_IP" "MACVLAN_SUBNET" "MACVLAN_GATEWAY")
    local unset_vars=()
    
    for var in "${required_vars[@]}"; do
        if [ -z "$(eval echo \$"$var")" ]; then
            unset_vars+=("$var")
        fi
    done
    
    if [ ${#unset_vars[@]} -ne 0 ]; then
        echo "❌ The following critical variables are NOT set in the .env file or environment:"
        printf ' - %s\n' "${unset_vars[@]}"
        echo "🚨 Setup aborted. Please populate the .env file."
        exit 1
    fi
}

# --- Execution ---

echo "🔧 Starting environment preparation for Pi-hole/Unbound deployment..."

# 1. Check for Dependencies (Docker)
if ! command -v docker &> /dev/null; then
    echo "❌ Docker is not installed or not in PATH."
    echo "🚨 Setup aborted. Please install Docker."
    exit 1
fi

# 2. Load .env file (if not loaded by the shell already)
if [ -f .env ]; then
    set -a
    source .env
    set +a
else
    echo "❌ .env file not found in the current directory."
    echo "🚨 Setup aborted."
    exit 1
fi

# 3. Validate Critical Environment Variables
validate_env_vars

# Check password strength (optional, but good practice)
if [ ${#WEBPASSWORD} -lt 12 ]; then
    echo "⚠️ WARNING: WEBPASSWORD is less than 12 characters. Use a stronger password."
fi

# 4. Create and set permissions for necessary directories
echo "🔨 Creating required directories and setting permissions (UID/GID: ${UID_GID})..."
for dir in "${CONFIG_DIRS[@]}"; do
    mkdir -p "$dir"
    chown -R $UID_GID "$dir"
    chmod 755 "$dir"
done

# 5. Check for configuration files
for file in "${CONFIG_FILES[@]}"; do
    if [ ! -f "$file" ]; then
        echo "❌ Required configuration file '$file' not found."
        echo "🚨 Setup aborted. Please ensure '$file' is in the current directory."
        exit 1
    fi
done

echo "✅ Environment setup complete. You can now run 'docker compose up -d'."

# Reset error trap
trap - ERR
