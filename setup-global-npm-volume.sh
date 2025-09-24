#!/bin/sh
# Universal Docker Volume Manager for Global NPM Packages
# Can be used across projects and containers

set -e

# Default values with environment variable support
DEFAULT_IMAGE="${NPM_GLOBAL_IMAGE:-node:18-alpine}"
DEFAULT_VOLUME_PREFIX="${NPM_GLOBAL_VOLUME_PREFIX:-npm_global}"
DEFAULT_PACKAGES="${NPM_GLOBAL_PACKAGES:-opencode-ai commitizen husky}"
DEFAULT_REGISTRY="${NPM_GLOBAL_REGISTRY:-}"
DEFAULT_USER="${NPM_GLOBAL_USER:-node}"
DEFAULT_UID="${NPM_GLOBAL_UID:-1000}"
DEFAULT_GID="${NPM_GLOBAL_GID:-1000}"
DEFAULT_NPM_CONFIG="${NPM_GLOBAL_CONFIG:-}"
DEFAULT_CACHE_DIR="${NPM_GLOBAL_CACHE_DIR:-/tmp/.npm}"
DEFAULT_REMOVE_CONTAINER="${NPM_GLOBAL_REMOVE_CONTAINER:-true}"
DEFAULT_REMOVE_IMAGE="${NPM_GLOBAL_REMOVE_IMAGE:-false}"

# Parse command line arguments
PACKAGES=""
PACKAGES_FILE=""
PACKAGE_FORMAT="txt"
FORCE_INIT=false
SHOW_HELP=false
SYNC_HOST_CONFIG=false
IMAGE="$DEFAULT_IMAGE"
VOLUME_PREFIX="$DEFAULT_VOLUME_PREFIX"
NPM_VOLUME=""
CONFIG_VOLUME=""
LOCAL_VOLUME=""
REGISTRY="$DEFAULT_REGISTRY"
USER_NAME="$DEFAULT_USER"
USER_ID="$DEFAULT_UID"
GROUP_ID="$DEFAULT_GID"
ENV_VARS=""
NPM_ENV_VARS=""
NPM_CONFIG="$DEFAULT_NPM_CONFIG"
CACHE_DIR="$DEFAULT_CACHE_DIR"
REMOVE_CONTAINER="$DEFAULT_REMOVE_CONTAINER"
REMOVE_IMAGE="$DEFAULT_REMOVE_IMAGE"

while [ $# -gt 0 ]; do
    case $1 in
        --packages|-pk)
            PACKAGES="$2"
            shift 2
            ;;
        --packages-file|-pf)
            PACKAGES_FILE="$2"
            shift 2
            ;;
        --package-format|-fmt)
            PACKAGE_FORMAT="$2"
            shift 2
            ;;
        --force|-f)
            FORCE_INIT=true
            shift
            ;;
        --sync-config|-sc)
            SYNC_HOST_CONFIG=true
            shift
            ;;
        --image|-i)
            IMAGE="$2"
            shift 2
            ;;
        --volume-prefix|-vp)
            VOLUME_PREFIX="$2"
            shift 2
            ;;
        --npm-volume|-nv)
            NPM_VOLUME="$2"
            shift 2
            ;;
        --config-volume|-cv)
            CONFIG_VOLUME="$2"
            shift 2
            ;;
        --local-volume|-lv)
            LOCAL_VOLUME="$2"
            shift 2
            ;;
        --registry|-r)
            REGISTRY="$2"
            shift 2
            ;;
        --user|-u)
            USER_NAME="$2"
            shift 2
            ;;
        --uid|-uid)
            USER_ID="$2"
            shift 2
            ;;
        --gid|-gid)
            GROUP_ID="$2"
            shift 2
            ;;
        --env|-e)
            ENV_VARS="$ENV_VARS $2"
            shift 2
            ;;
        --npm-env|-ne)
            NPM_ENV_VARS="$NPM_ENV_VARS $2"
            shift 2
            ;;
        --npm-config|-nc)
            DEFAULT_NPM_CONFIG="$2"
            shift 2
            ;;
        --cache-dir|-cd)
            DEFAULT_CACHE_DIR="$2"
            shift 2
            ;;
        --no-cache)
            DEFAULT_CACHE_DIR=""
            shift
            ;;
        --remove-container|-rc)
            REMOVE_CONTAINER=true
            shift
            ;;
        --keep-container|-kc)
            REMOVE_CONTAINER=false
            shift
            ;;
        --remove-image|-ri)
            REMOVE_IMAGE=true
            shift
            ;;
        --keep-image|-ki)
            REMOVE_IMAGE=false
            shift
            ;;
        --verbose|-v)
            set -x
            shift
            ;;
        --help|-h)
            SHOW_HELP=true
            shift
            ;;
        *)
            echo "Unknown option: $1"
            exit 1
            ;;
    esac
done

# Set default volume names if not specified
if [ -z "$NPM_VOLUME" ]; then
    NPM_VOLUME="${VOLUME_PREFIX}_npm"
fi
if [ -z "$CONFIG_VOLUME" ]; then
    CONFIG_VOLUME="${VOLUME_PREFIX}_config"
fi
if [ -z "$LOCAL_VOLUME" ]; then
    LOCAL_VOLUME="${VOLUME_PREFIX}_local"
fi

# Read packages from file if specified
if [ -n "$PACKAGES_FILE" ]; then
    if [ ! -f "$PACKAGES_FILE" ]; then
        echo "❌ Error: Packages file '$PACKAGES_FILE' not found"
        exit 1
    fi
    
    if [ ! -r "$PACKAGES_FILE" ]; then
        echo "❌ Error: Packages file '$PACKAGES_FILE' is not readable"
        exit 1
    fi
    
    case "$PACKAGE_FORMAT" in
        "txt")
            PACKAGES=$(tr '\n' ' ' < "$PACKAGES_FILE" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//' | sed 's/[[:space:]]\+/ /g')
            # Remove empty lines and comments
            PACKAGES=$(echo "$PACKAGES" | sed 's/#.*$//' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//' | tr ' ' '\n' | grep -v '^$' | tr '\n' ' ')
            ;;
        "json")
            if command -v jq >/dev/null 2>&1; then
                if ! jq empty "$PACKAGES_FILE" 2>/dev/null; then
                    echo "❌ Error: Invalid JSON format in '$PACKAGES_FILE'"
                    exit 1
                fi
                PACKAGES=$(jq -r '.packages[]?' "$PACKAGES_FILE" 2>/dev/null | tr '\n' ' ')
            else
                echo "❌ Error: jq is required for JSON format but not installed"
                echo "   Install with: apt-get install jq (Ubuntu/Debian) or brew install jq (macOS)"
                exit 1
            fi
            ;;
        "yaml")
            if command -v yq >/dev/null 2>&1; then
                if ! yq eval '.' "$PACKAGES_FILE" >/dev/null 2>&1; then
                    echo "❌ Error: Invalid YAML format in '$PACKAGES_FILE'"
                    exit 1
                fi
                PACKAGES=$(yq '.packages[]?' "$PACKAGES_FILE" 2>/dev/null | tr '\n' ' ')
            else
                echo "❌ Error: yq is required for YAML format but not installed"
                echo "   Install with: pip install yq (Python) or go install github.com/mikefarah/yq/v4@latest (Go)"
                exit 1
            fi
            ;;
        *)
            echo "❌ Error: Unsupported package format '$PACKAGE_FORMAT'. Supported: txt, json, yaml"
            exit 1
            ;;
    esac
    
    if [ -z "$PACKAGES" ]; then
        echo "❌ Error: No packages found in file '$PACKAGES_FILE'"
        exit 1
    fi
    
    # Validate package names
    for package in $PACKAGES; do
        if ! echo "$package" | grep -qE '^[a-zA-Z0-9@._-]+$'; then
            echo "❌ Error: Invalid package name '$package'"
            exit 1
        fi
    done
fi

# Set default packages if none specified
if [ -z "$PACKAGES" ]; then
    PACKAGES="$DEFAULT_PACKAGES"
fi

# Show help if requested
if [ "$SHOW_HELP" = true ]; then
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Universal Docker Volume Manager for Global NPM Packages"
    echo ""
    echo "OPTIONS:"
    echo "  Package Management:"
    echo "    --packages, -pk PACKAGES       Space-separated list of packages to install"
    echo "    --packages-file, -pf FILE      Read packages from file"
    echo "    --package-format, -fmt FORMAT  Package file format (txt|json|yaml) [default: txt]"
    echo ""
    echo "  Docker Configuration:"
    echo "    --image, -i IMAGE              Docker base image [default: $DEFAULT_IMAGE]"
    echo "    --volume-prefix, -vp PREFIX    Volume name prefix [default: $DEFAULT_VOLUME_PREFIX]"
    echo "    --npm-volume, -nv VOLUME       NPM global volume name"
    echo "    --config-volume, -cv VOLUME    Config volume name"
    echo "    --local-volume, -lv VOLUME     Local data volume name"
    echo ""
    echo "  NPM Configuration:"
    echo "    --registry, -r URL            NPM registry URL"
    echo "    --npm-env, -ne VAR=VALUE      NPM environment variables"
    echo "    --npm-config, -nc CONFIG    Additional npm config (key=value,key2=value2)"
    echo "    --cache-dir, -cd DIR        NPM cache directory"
    echo "    --no-cache                  Disable npm cache"
    echo "    --verbose, -v               Enable verbose output"
    echo ""
    echo "  Cleanup Options:"
    echo "    --remove-container, -rc     Remove temporary container [default: $DEFAULT_REMOVE_CONTAINER]"
    echo "    --keep-container, -kc       Keep temporary container"
    echo "    --remove-image, -ri         Remove Docker image [default: $DEFAULT_REMOVE_IMAGE]"
    echo "    --keep-image, -ki           Keep Docker image"
    echo ""
    echo "  User Configuration:"
    echo "    --user, -u USER               Container username [default: $DEFAULT_USER]"
    echo "    --uid, -uid UID               Container user ID [default: $DEFAULT_UID]"
    echo "    --gid, -gid GID               Container group ID [default: $DEFAULT_GID]"
    echo ""
    echo "  General Options:"
    echo "    --force, -f                   Force reinitialization of volumes"
    echo "    --sync-config, -sc            Sync host ~/.config to volume"
    echo "    --env, -e VAR=VALUE           Set environment variables"
    echo "    --help, -h                    Show this help message"
    echo ""
    echo "ENVIRONMENT VARIABLES:"
    echo "  NPM_GLOBAL_IMAGE               Default Docker image"
    echo "  NPM_GLOBAL_VOLUME_PREFIX       Default volume prefix"
    echo "  NPM_GLOBAL_PACKAGES            Default package list"
    echo "  NPM_GLOBAL_REGISTRY            Default NPM registry"
    echo "  NPM_GLOBAL_USER                Default container user"
    echo "  NPM_GLOBAL_UID                Default container user ID"
    echo "  NPM_GLOBAL_GID                Default container group ID"
    echo "  NPM_GLOBAL_CONFIG            Default npm configuration"
    echo "  NPM_GLOBAL_CACHE_DIR        Default npm cache directory"
    echo "  NPM_GLOBAL_REMOVE_CONTAINER Remove temporary container [default: $DEFAULT_REMOVE_CONTAINER]"
    echo "  NPM_GLOBAL_REMOVE_IMAGE     Remove Docker image [default: $DEFAULT_REMOVE_IMAGE]"
    echo ""
    echo "DESCRIPTION:"
    echo "  This script creates external Docker volumes for global npm packages and"
    echo "  installs the specified packages in them. It supports custom Docker images,"
    echo "  volume naming, and configuration sync from host to container."
    echo ""
    echo "EXAMPLES:"
    echo "  $0                                                  # Use defaults"
    echo "  $0 --image node:20-alpine --packages 'typescript prettier'"
    echo "  $0 --volume-prefix myproject --packages-file packages.txt"
    echo "  $0 --registry https://registry.npmjs.org/ --sync-config"
    echo "  $0 --user appuser --uid 1001 --gid 1001 --force"
    echo "  $0 --npm-config 'save-exact=true,progress=false' --cache-dir /tmp/npm-cache"
    echo "  $0 --no-cache --verbose"
    echo "  $0 --remove-image --keep-container"
    echo "  $0 --remove-container --keep-image"
    echo ""
    echo "PACKAGE FILE FORMATS:"
    echo "  TXT: One package per line"
    echo "  JSON: {\"packages\": [\"pkg1\", \"pkg2\"]}"
    echo "  YAML: packages: [pkg1, pkg2]"
    echo ""
    exit 0
fi

echo "========================================="
echo "🚀 Universal NPM Global Volume Setup"
echo "========================================="
echo "📦 Base Image: $IMAGE"
echo "📁 Volume Prefix: $VOLUME_PREFIX"
echo "🗂️  NPM Volume: $NPM_VOLUME"
echo "⚙️  Config Volume: $CONFIG_VOLUME"
echo "📊 Local Volume: $LOCAL_VOLUME"
echo "👤 User: $USER_NAME ($USER_ID:$GROUP_ID)"
echo "📦 Packages: $PACKAGES"
if [ -n "$REGISTRY" ]; then
    echo "🌐 Registry: $REGISTRY"
fi
if [ -n "$PACKAGES_FILE" ]; then
    echo "📄 Package File: $PACKAGES_FILE ($PACKAGE_FORMAT)"
fi
if [ -n "$NPM_CONFIG" ]; then
    echo "🔧 NPM Config: $NPM_CONFIG"
fi
if [ -n "$CACHE_DIR" ]; then
    echo "💾 Cache Dir: $CACHE_DIR"
else
    echo "💾 Cache Dir: Disabled"
fi
echo "========================================="

# Validate input parameters
if [ -z "$IMAGE" ]; then
    echo "❌ Error: Docker image cannot be empty"
    exit 1
fi

if [ -z "$VOLUME_PREFIX" ]; then
    echo "❌ Error: Volume prefix cannot be empty"
    exit 1
fi

if [ -z "$USER_NAME" ]; then
    echo "❌ Error: Username cannot be empty"
    exit 1
fi

# Validate user ID and group ID
if ! echo "$USER_ID" | grep -qE '^[0-9]+$'; then
    echo "❌ Error: Invalid user ID '$USER_ID'. Must be a number"
    exit 1
fi

if ! echo "$GROUP_ID" | grep -qE '^[0-9]+$'; then
    echo "❌ Error: Invalid group ID '$GROUP_ID'. Must be a number"
    exit 1
fi

# Validate volume names (Docker volume naming rules)
for volume in "$NPM_VOLUME" "$CONFIG_VOLUME" "$LOCAL_VOLUME"; do
    if ! echo "$volume" | grep -qE '^[a-zA-Z0-9][a-zA-Z0-9_.-]*[a-zA-Z0-9]$'; then
        echo "❌ Error: Invalid volume name '$volume'. Must match pattern: [a-zA-Z0-9][a-zA-Z0-9_.-]*[a-zA-Z0-9]"
        exit 1
    fi
done

# Check if Docker is available
if ! command -v docker >/dev/null 2>&1; then
    echo "❌ Error: Docker is not installed or not in PATH"
    exit 1
fi

# Check if Docker is running
if ! docker info >/dev/null 2>&1; then
    echo "❌ Error: Docker is not running"
    exit 1
fi

# Validate registry URL if provided
if [ -n "$REGISTRY" ]; then
    if ! echo "$REGISTRY" | grep -qE '^https?://[a-zA-Z0-9.-]+(/[a-zA-Z0-9._-]*)*$'; then
        echo "❌ Error: Invalid registry URL '$REGISTRY'. Must be a valid HTTP/HTTPS URL"
        exit 1
    fi
fi

# Check if base image exists, pull if it doesn't
echo "🔍 Checking base image..."
if ! docker images | grep -q "${IMAGE%%:*}" | grep -q "${IMAGE#*:}"; then
    echo "📥 Pulling base image: $IMAGE"
    if ! docker pull "$IMAGE"; then
        echo "❌ Error: Failed to pull image $IMAGE"
        echo "   Please check the image name and your internet connection"
        exit 1
    fi
else
    echo "✅ Base image $IMAGE already exists"
fi

# Test if the image is working
echo "🧪 Testing base image..."
if ! docker run --rm "$IMAGE" sh -c "exit 0" >/dev/null 2>&1; then
    echo "❌ Error: Base image $IMAGE is not working properly"
    exit 1
fi

# Check if external volumes exist, create them if they don't
echo "🔍 Checking external volumes..."

for volume in "$NPM_VOLUME" "$CONFIG_VOLUME" "$LOCAL_VOLUME"; do
    if ! docker volume ls | grep -q "$volume"; then
        echo "📦 Creating external volume: $volume"
        if ! docker volume create "$volume"; then
            echo "❌ Error: Failed to create volume $volume"
            exit 1
        fi
    else
        echo "✅ Volume $volume already exists"
        # Check if volume is accessible
        if ! docker run --rm -v "$volume":/test alpine ls /test >/dev/null 2>&1; then
            echo "⚠️  Warning: Volume $volume exists but may not be accessible"
        fi
    fi
done

# Check if volumes are empty or force reinitialization
echo "🔍 Checking volume contents..."

# Create a temporary container to check volume contents
if docker run --rm -v "$NPM_VOLUME":/data alpine ls /data >/dev/null 2>&1; then
    volume_has_content=$(docker run --rm -v "$NPM_VOLUME":/data alpine sh -c "[ \"\$(ls -A /data)\" ] && echo 'true' || echo 'false'")
    config_volume_has_content=$(docker run --rm -v "$CONFIG_VOLUME":/data alpine sh -c "[ \"\$(ls -A /data)\" ] && echo 'true' || echo 'false'")
    
    if [ "$volume_has_content" = "true" ] && [ "$FORCE_INIT" = false ]; then
        echo "ℹ️  NPM volume already contains packages"
        echo "   Use --force to reinstall packages"
        echo ""
        echo "📋 Currently installed packages:"
        docker run --rm -v "$NPM_VOLUME":/data alpine ls /data
        
        if [ "$SYNC_HOST_CONFIG" = true ] && [ "$config_volume_has_content" = "false" ]; then
            echo ""
            echo "📡 Config volume is empty, will sync host ~/.config..."
        elif [ "$SYNC_HOST_CONFIG" = true ] && [ "$config_volume_has_content" = "true" ]; then
            echo ""
            echo "ℹ️  Config volume already has content, use --force to overwrite"
            echo "   Current config contents:"
            docker run --rm -v "$CONFIG_VOLUME":/data alpine ls -la /data
        fi
        
        if [ "$SYNC_HOST_CONFIG" = false ] || [ "$config_volume_has_content" = "true" ]; then
            exit 0
        fi
    fi
fi

# Sync host configuration if requested
if [ "$SYNC_HOST_CONFIG" = true ]; then
    echo "📡 Syncing host ~/.config to volume..."
    
    # Check if host ~/.config exists
    if [ -d "$HOME/.config" ]; then
        echo "📁 Found host ~/.config directory, copying to volume..."
        
        # Create a temporary container to sync host config
        sync_container="npm-config-sync-$(date +%s)"
        docker run -d \
            --name "$sync_container" \
            -v "$CONFIG_VOLUME":/target_config \
            -v "$HOME/.config":/host_config:ro \
            --entrypoint /bin/sh \
            alpine \
            -c "while true; do sleep 30; done"
        
        echo "⏳ Waiting for sync container to start..."
        sleep 2
        
        # Intelligent sync: merge configs instead of overwriting
        if [ "$FORCE_INIT" = true ] || ! docker exec "$sync_container" sh -c "[ -d /target_config ] && [ \"\$(ls -A /target_config)\" ]"; then
            echo "📤 Copying host configuration (volume is empty or force mode)..."
            docker exec "$sync_container" sh -c "cp -r /host_config/* /target_config/ 2>/dev/null || true"
            docker exec "$sync_container" sh -c "cp -r /host_config/.[^.]* /target_config/ 2>/dev/null || true"
        else
            echo "🔄 Merging host configuration with existing volume content..."
            # Merge specific config directories that are safe to combine
            for config_dir in npm opencode git yarn; do
                if [ -d "/host_config/$config_dir" ]; then
                    if [ -d "/target_config/$config_dir" ]; then
                        echo "  📁 Merging $config_dir configuration..."
                        # For config files, backup existing and copy host version
                        docker exec "$sync_container" sh -c "mv /target_config/$config_dir /target_config/$config_dir.backup 2>/dev/null || true"
                    fi
                    docker exec "$sync_container" sh -c "cp -r /host_config/$config_dir /target_config/ 2>/dev/null || true"
                fi
            done
        fi
        
        # Set proper permissions
        docker exec "$sync_container" sh -c "chown -R $USER_ID:$GROUP_ID /target_config || true"
        docker exec "$sync_container" sh -c "chmod -R 755 /target_config || true"
        
        echo "✅ Host configuration synced successfully"
        
        # Clean up sync container
        docker rm -f "$sync_container" >/dev/null 2>&1
        
        echo "📋 Synced configuration:"
        docker run --rm -v "$CONFIG_VOLUME":/data alpine ls -la /data
    else
        echo "⚠️  Host ~/.config directory not found, skipping sync"
    fi
    echo ""
fi

# Create a temporary container to install packages
echo "📦 Installing global npm packages in external volumes..."

# Prepare environment variables
ENV_ARGS=""
for env_var in $ENV_VARS; do
    ENV_ARGS="$ENV_ARGS -e $env_var"
done

for npm_env_var in $NPM_ENV_VARS; do
    ENV_ARGS="$ENV_ARGS -e $npm_env_var"
done

# Create temporary container with the volumes mounted
temp_container="npm-installer-$(date +%s)"
VOLUME_MOUNTS="-v $NPM_VOLUME:/home/$USER_NAME/.npm-global -v $CONFIG_VOLUME:/home/$USER_NAME/.config -v $LOCAL_VOLUME:/home/$USER_NAME/.local"

# Add cache directory if specified
if [ -n "$CACHE_DIR" ]; then
    VOLUME_MOUNTS="$VOLUME_MOUNTS -v $CACHE_DIR:/tmp/.npm"
fi

if ! docker run -d \
    --name "$temp_container" \
    $VOLUME_MOUNTS \
    -e NODE_ENV=development \
    $ENV_ARGS \
    --entrypoint /bin/sh \
    "$IMAGE" \
    -c "while true; do sleep 30; done"; then
    echo "❌ Error: Failed to create temporary container"
    exit 1
fi

echo "⏳ Waiting for container to start..."
sleep 3

# Check if container is running
if ! docker ps | grep -q "$temp_container"; then
    echo "❌ Error: Temporary container failed to start"
    docker rm -f "$temp_container" >/dev/null 2>&1
    exit 1
fi

# Configure npm to use correct bin directory
echo "⚙️  Configuring npm for global package installation..."
if ! docker exec "$temp_container" sh -c "npm config set prefix /home/$USER_NAME/.npm-global"; then
    echo "❌ Error: Failed to configure npm prefix"
    docker rm -f "$temp_container" >/dev/null 2>&1
    exit 1
fi

if [ -n "$REGISTRY" ]; then
    echo "🌐 Setting NPM registry to: $REGISTRY"
    if ! docker exec "$temp_container" sh -c "npm config set registry $REGISTRY"; then
        echo "❌ Error: Failed to set npm registry"
        docker rm -f "$temp_container" >/dev/null 2>&1
        exit 1
    fi
fi

# Set cache directory if specified
if [ -n "$CACHE_DIR" ]; then
    echo "💾 Setting NPM cache directory to: $CACHE_DIR"
    if ! docker exec "$temp_container" sh -c "npm config set cache /tmp/.npm"; then
        echo "❌ Error: Failed to set npm cache directory"
        docker rm -f "$temp_container" >/dev/null 2>&1
        exit 1
    fi
fi

# Apply additional npm configuration if provided
if [ -n "$NPM_CONFIG" ]; then
    echo "🔧 Applying additional NPM configuration..."
    # Use printf and pipe instead of bash-specific <<< syntax
    printf "%s\n" "$NPM_CONFIG" | IFS=',' read -r config_pairs
    # Process each config pair
    echo "$NPM_CONFIG" | tr ',' '\n' | while IFS= read -r config_pair; do
        key=$(echo "$config_pair" | cut -d'=' -f1)
        value=$(echo "$config_pair" | cut -d'=' -f2-)
        if [ -n "$key" ] && [ -n "$value" ]; then
            echo "  Setting $key=$value"
            if ! docker exec "$temp_container" sh -c "npm config set $key '$value'"; then
                echo "⚠️  Warning: Failed to set npm config $key=$value"
            fi
        fi
    done
fi

if ! docker exec "$temp_container" sh -c "mkdir -p /home/$USER_NAME/.npm-global/bin"; then
    echo "❌ Error: Failed to create npm global bin directory"
    docker rm -f "$temp_container" >/dev/null 2>&1
    exit 1
fi

if ! docker exec "$temp_container" sh -c "echo 'export PATH=/home/$USER_NAME/.npm-global/bin:\$PATH' >> /home/$USER_NAME/.bashrc"; then
    echo "❌ Error: Failed to update PATH in bashrc"
    docker rm -f "$temp_container" >/dev/null 2>&1
    exit 1
fi

if ! docker exec "$temp_container" sh -c "npm config set prefix /home/$USER_NAME/.npm-global --global"; then
    echo "❌ Error: Failed to set global npm prefix"
    docker rm -f "$temp_container" >/dev/null 2>&1
    exit 1
fi

# Install packages in the container
echo "📥 Installing packages: $PACKAGES"
FAILED_PACKAGES=""
for package in $PACKAGES; do
    echo "📦 Installing $package..."
    if docker exec "$temp_container" npm install -g "$package"; then
        echo "✅ Successfully installed $package"
    else
        echo "❌ Failed to install $package"
        FAILED_PACKAGES="$FAILED_PACKAGES $package"
    fi
done

# Check if any packages failed to install
if [ -n "$FAILED_PACKAGES" ]; then
    echo ""
    echo "⚠️  The following packages failed to install:$FAILED_PACKAGES"
    echo "   This might be due to network issues or incompatible packages"
    echo "   You can try installing them manually later"
    echo ""
    read -p "Continue anyway? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        docker rm -f "$temp_container" >/dev/null 2>&1
        exit 1
    fi
fi

# Set up configuration directories in the volumes
echo "⚙️  Setting up configuration directories..."
docker exec "$temp_container" sh -c "mkdir -p /home/$USER_NAME/.config || true"
docker exec "$temp_container" sh -c "mkdir -p /home/$USER_NAME/.local || true"
docker exec "$temp_container" sh -c "chmod -R 755 /home/$USER_NAME/.config || true"
docker exec "$temp_container" sh -c "chmod -R 755 /home/$USER_NAME/.local || true"
docker exec "$temp_container" sh -c "chmod -R 755 /home/$USER_NAME/.npm-global || true"

# Fix permissions for synced host configuration
if [ "$SYNC_HOST_CONFIG" = true ]; then
    echo "🔧 Fixing permissions for synced configuration..."
    docker exec "$temp_container" sh -c "chown -R $USER_ID:$GROUP_ID /home/$USER_NAME/.config || true"
    docker exec "$temp_container" sh -c "find /home/$USER_NAME/.config -type f -name '*.json' -exec chmod 644 {} \; || true"
    docker exec "$temp_container" sh -c "find /home/$USER_NAME/.config -type d -exec chmod 755 {} \; || true"
    echo "✅ Configuration permissions fixed"
fi

# Verify installation
echo "🔍 Verifying installation..."
for package in $PACKAGES; do
    package_name=$(echo "$package" | cut -d'@' -f1)
    if docker exec "$temp_container" sh -c "command -v $package_name >/dev/null 2>&1"; then
        version=$(docker exec "$temp_container" "$package_name" --version 2>/dev/null || echo "version unknown")
        echo "✅ $package_name: $version"
    else
        echo "⚠️  $package_name not found in PATH"
    fi
done

# List installed packages
echo ""
echo "📋 All installed global packages:"
docker exec "$temp_container" npm list -g --depth=0

# Clean up - Interactive options
echo ""
echo "========================================="
echo "🧹 Cleanup Options"
echo "========================================="

# Container cleanup
if [ "$REMOVE_CONTAINER" = true ]; then
    echo "📦 Temporary container: $temp_container"
    read -p "Remove temporary container? [Y/n]: " -r remove_container_answer
    if [[ $remove_container_answer =~ ^[Nn]$ ]]; then
        echo "📋 Keeping temporary container: $temp_container"
        echo "   You can remove it later with: docker rm -f $temp_container"
    else
        echo "🗑️  Removing temporary container..."
        if docker rm -f "$temp_container" >/dev/null 2>&1; then
            echo "✅ Temporary container removed successfully"
        else
            echo "⚠️  Warning: Failed to remove temporary container"
        fi
    fi
else
    echo "📋 Keeping temporary container: $temp_container (as requested)"
    echo "   You can remove it later with: docker rm -f $temp_container"
fi

# Image cleanup
if [ "$REMOVE_IMAGE" = true ]; then
    echo ""
    echo "🖼️  Docker image: $IMAGE"
    read -p "Remove Docker image? [y/N]: " -r remove_image_answer
    if [[ $remove_image_answer =~ ^[Yy]$ ]]; then
        echo "🗑️  Removing Docker image..."
        if docker rmi "$IMAGE" >/dev/null 2>&1; then
            echo "✅ Docker image removed successfully"
        else
            echo "⚠️  Warning: Failed to remove Docker image"
            echo "   It might be in use by other containers"
        fi
    else
        echo "📋 Keeping Docker image: $IMAGE"
    fi
else
    echo ""
    echo "📋 Keeping Docker image: $IMAGE (as requested)"
fi

echo ""
echo "========================================="
echo "🎉 Universal NPM Global Volume Setup completed successfully!"
echo "========================================="
echo ""
echo "External volumes created and populated:"
echo "  - $NPM_VOLUME: Contains global npm packages"
echo "  - $CONFIG_VOLUME: Contains user configuration files"
echo "  - $LOCAL_VOLUME: Contains user local data"
echo ""
echo "To use these volumes in your docker-compose.yml:"
echo "  services:"
echo "    your-service:"
echo "      volumes:"
echo "        - $NPM_VOLUME:/home/$USER_NAME/.npm-global"
echo "        - $CONFIG_VOLUME:/home/$USER_NAME/.config"
echo "        - $LOCAL_VOLUME:/home/$USER_NAME/.local"
echo "      environment:"
echo "        - PATH=/home/$USER_NAME/.npm-global/bin:\$PATH"
echo ""
echo "Example usage:"
echo "  docker run --rm \\"
echo "    -v $NPM_VOLUME:/home/$USER_NAME/.npm-global \\"
echo "    -v $CONFIG_VOLUME:/home/$USER_NAME/.config \\"
echo "    -v $LOCAL_VOLUME:/home/$USER_NAME/.local \\"
echo "    -e PATH=/home/$USER_NAME/.npm-global/bin:\$PATH \\"
echo "    $IMAGE \\"
echo "    $package_name --help"
echo ""
echo "Note: Global npm packages are installed in /home/$USER_NAME/.npm-global"
echo "      This avoids permission issues and allows proper volume mounting"
echo ""
echo "Cleanup commands:"
echo "  Remove volumes: docker volume rm $NPM_VOLUME $CONFIG_VOLUME $LOCAL_VOLUME"
echo "  Remove container: docker rm -f $temp_container"
echo "  Remove image: docker rmi $IMAGE"
echo ""