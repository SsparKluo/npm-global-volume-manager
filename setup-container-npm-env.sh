#!/bin/sh
# Container NPM Environment Setup Script
# This script configures npm global settings and PATH for containers
# that use the external volumes created by setup-global-npm-volume.sh

set -e

# Default values with environment variable support
DEFAULT_USER="${NPM_CONTAINER_USER:-node}"
DEFAULT_USER_ID="${NPM_CONTAINER_UID:-1000}"
DEFAULT_GROUP_ID="${NPM_CONTAINER_GID:-1000}"
DEFAULT_NPM_GLOBAL_DIR="${NPM_GLOBAL_DIR:-/home/$DEFAULT_USER/.npm-global}"
DEFAULT_CONFIG_DIR="${NPM_CONFIG_DIR:-/home/$DEFAULT_USER/.config}"
DEFAULT_LOCAL_DIR="${NPM_LOCAL_DIR:-/home/$DEFAULT_USER/.local}"
DEFAULT_SHELL_CONFIG="${SHELL_CONFIG:-bashrc}"

# Parse command line arguments
USER_NAME="$DEFAULT_USER"
USER_ID="$DEFAULT_USER_ID"
GROUP_ID="$DEFAULT_GROUP_ID"
NPM_GLOBAL_DIR="$DEFAULT_NPM_GLOBAL_DIR"
CONFIG_DIR="$DEFAULT_CONFIG_DIR"
LOCAL_DIR="$DEFAULT_LOCAL_DIR"
SHELL_CONFIG="$DEFAULT_SHELL_CONFIG"
FORCE_SETUP=false
SHOW_HELP=false
VERBOSE=false
VERIFY_ONLY=false

while [ $# -gt 0 ]; do
    case $1 in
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
        --npm-dir|-nd)
            NPM_GLOBAL_DIR="$2"
            shift 2
            ;;
        --config-dir|-cd)
            CONFIG_DIR="$2"
            shift 2
            ;;
        --local-dir|-ld)
            LOCAL_DIR="$2"
            shift 2
            ;;
        --shell-config|-sc)
            SHELL_CONFIG="$2"
            shift 2
            ;;
        --force|-f)
            FORCE_SETUP=true
            shift
            ;;
        --verbose|-v)
            VERBOSE=true
            shift
            ;;
        --verify-only|-vo)
            VERIFY_ONLY=true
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

# Show help if requested
if [ "$SHOW_HELP" = true ]; then
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Container NPM Environment Setup Script"
    echo ""
    echo "This script configures npm global settings and PATH for containers"
    echo "that use external volumes created by setup-global-npm-volume.sh"
    echo ""
    echo "OPTIONS:"
    echo "  User Configuration:"
    echo "    --user, -u USER               Container username [default: $DEFAULT_USER]"
    echo "    --uid, -uid UID               Container user ID [default: $DEFAULT_USER_ID]"
    echo "    --gid, -gid GID               Container group ID [default: $DEFAULT_GROUP_ID]"
    echo ""
    echo "  Directory Configuration:"
    echo "    --npm-dir, -nd DIR            NPM global directory [default: $DEFAULT_NPM_GLOBAL_DIR]"
    echo "    --config-dir, -cd DIR         Config directory [default: $DEFAULT_CONFIG_DIR]"
    echo "    --local-dir, -ld DIR          Local directory [default: $DEFAULT_LOCAL_DIR]"
    echo ""
    echo "  Shell Configuration:"
    echo "    --shell-config, -sc FILE      Shell config file [default: $DEFAULT_SHELL_CONFIG]"
    echo "                                   Options: bashrc, zshrc, profile, bash_profile"
    echo ""
    echo "  General Options:"
    echo "    --force, -f                   Force reconfiguration"
    echo "    --verbose, -v                 Enable verbose output"
    echo "    --verify-only, -vo            Only verify current setup"
    echo "    --help, -h                    Show this help message"
    echo ""
    echo "ENVIRONMENT VARIABLES:"
    echo "  NPM_CONTAINER_USER              Default container username"
    echo "  NPM_CONTAINER_UID              Default container user ID"
    echo "  NPM_CONTAINER_GID              Default container group ID"
    echo "  NPM_GLOBAL_DIR                 Default npm global directory"
    echo "  NPM_CONFIG_DIR                 Default config directory"
    echo "  NPM_LOCAL_DIR                  Default local directory"
    echo "  SHELL_CONFIG                   Default shell config file"
    echo ""
    echo "DESCRIPTION:"
    echo "  This script configures the container environment to use external"
    echo "  npm global volumes. It sets up npm configuration, updates PATH,"
    echo "  and ensures proper permissions for the mounted volumes."
    echo ""
    echo "EXAMPLES:"
    echo "  $0                                                  # Use defaults"
    echo "  $0 --user appuser --uid 1001 --gid 1001"
    echo "  $0 --npm-dir /custom/npm/dir --shell-config zshrc"
    echo "  $0 --verify-only                                   # Check current setup"
    echo "  $0 --force --verbose                               # Force reconfiguration"
    echo ""
    exit 0
fi

# Enable verbose output if requested
if [ "$VERBOSE" = true ]; then
    set -x
fi

echo "========================================="
echo "🔧 Container NPM Environment Setup"
echo "========================================="
echo "👤 User: $USER_NAME ($USER_ID:$GROUP_ID)"
echo "📦 NPM Global Dir: $NPM_GLOBAL_DIR"
echo "⚙️  Config Dir: $CONFIG_DIR"
echo "📁 Local Dir: $LOCAL_DIR"
echo "🐚 Shell Config: $SHELL_CONFIG"
echo "========================================="

# Validate input parameters
if [ -z "$USER_NAME" ]; then
    echo "❌ Error: Username cannot be empty"
    exit 1
fi

if [ -z "$USER_ID" ]; then
    echo "❌ Error: User ID cannot be empty"
    exit 1
fi

if [ -z "$GROUP_ID" ]; then
    echo "❌ Error: Group ID cannot be empty"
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

# Check if npm is available
if ! command -v npm >/dev/null 2>&1; then
    echo "❌ Error: npm is not available in this container"
    echo "   Please ensure Node.js and npm are installed"
    exit 1
fi

# Verify only mode
if [ "$VERIFY_ONLY" = true ]; then
    echo "🔍 Verifying current NPM environment setup..."
    echo ""
    
    # Check npm global prefix
    current_prefix=$(npm config get prefix)
    echo "📦 Current NPM global prefix: $current_prefix"
    expected_prefix="$NPM_GLOBAL_DIR"
    if [ "$current_prefix" = "$expected_prefix" ]; then
        echo "✅ NPM global prefix is correctly set"
    else
        echo "⚠️  NPM global prefix should be: $expected_prefix"
    fi
    
    # Check PATH
    echo "🛤️  Current PATH: \$PATH"
    if echo "$PATH" | grep -q "$NPM_GLOBAL_DIR/bin"; then
        echo "✅ NPM global bin directory is in PATH"
    else
        echo "⚠️  NPM global bin directory should be in PATH: $NPM_GLOBAL_DIR/bin"
    fi
    
    # Check COLORTERM for truecolor support
    echo "🎨 Current COLORTERM: \$COLORTERM"
    if [ "$COLORTERM" = "truecolor" ]; then
        echo "✅ COLORTERM is set for truecolor (24-bit) support"
    else
        echo "⚠️  COLORTERM should be set to 'truecolor' for 24-bit color support"
    fi
    
    # Check directories exist
    for dir in "$NPM_GLOBAL_DIR" "$CONFIG_DIR" "$LOCAL_DIR"; do
        if [ -d "$dir" ]; then
            echo "✅ Directory exists: $dir"
        else
            echo "⚠️  Directory missing: $dir"
        fi
    done
    
    # Check permissions
    if [ -d "$NPM_GLOBAL_DIR" ]; then
        current_owner=$(stat -c "%u:%g" "$NPM_GLOBAL_DIR" 2>/dev/null || echo "unknown")
        expected_owner="$USER_ID:$GROUP_ID"
        if [ "$current_owner" = "$expected_owner" ]; then
            echo "✅ Directory permissions correct: $dir ($current_owner)"
        else
            echo "⚠️  Directory permissions should be: $expected_owner (current: $current_owner)"
        fi
    fi
    
    # Check installed packages
    if [ -d "$NPM_GLOBAL_DIR" ]; then
        echo ""
        echo "📋 Installed global packages:"
        if npm list -g --depth=0 >/dev/null 2>&1; then
            npm list -g --depth=0
        else
            echo "   No packages found or npm global prefix not set correctly"
        fi
    fi
    
    echo ""
    echo "========================================="
    echo "🔍 Verification completed"
    echo "========================================="
    exit 0
fi

# Check if setup is already done
if [ -f "$NPM_GLOBAL_DIR/.setup_complete" ] && [ "$FORCE_SETUP" = false ]; then
    echo "ℹ️  NPM environment setup already completed"
    echo "   Use --force to reconfigure"
    echo ""
    echo "📋 Current setup:"
    echo "  NPM global prefix: $(npm config get prefix)"
    echo "  NPM global bin: $(npm config get prefix)/bin"
    echo ""
    echo "📦 Installed packages:"
    npm list -g --depth=0 2>/dev/null || echo "   No packages found"
    exit 0
fi

# Create necessary directories
echo "📁 Creating necessary directories..."
mkdir -p "$NPM_GLOBAL_DIR/bin"
mkdir -p "$CONFIG_DIR"
mkdir -p "$LOCAL_DIR"

# Set proper permissions
echo "🔧 Setting proper permissions..."
chown -R "$USER_ID:$GROUP_ID" "$NPM_GLOBAL_DIR" "$CONFIG_DIR" "$LOCAL_DIR"
chmod -R 755 "$NPM_GLOBAL_DIR" "$CONFIG_DIR" "$LOCAL_DIR"

# Configure npm global prefix
echo "⚙️  Configuring npm global prefix..."
npm config set prefix "$NPM_GLOBAL_DIR"
npm config set prefix "$NPM_GLOBAL_DIR" --global

# Update PATH in shell configuration
echo "🛤️  Updating PATH in shell configuration..."

# Determine shell config file path
case "$SHELL_CONFIG" in
    "bashrc")
        SHELL_CONFIG_FILE="/home/$USER_NAME/.bashrc"
        ;;
    "zshrc")
        SHELL_CONFIG_FILE="/home/$USER_NAME/.zshrc"
        ;;
    "profile")
        SHELL_CONFIG_FILE="/home/$USER_NAME/.profile"
        ;;
    "bash_profile")
        SHELL_CONFIG_FILE="/home/$USER_NAME/.bash_profile"
        ;;
    *)
        echo "❌ Error: Invalid shell config file '$SHELL_CONFIG'"
        echo "   Valid options: bashrc, zshrc, profile, bash_profile"
        exit 1
        ;;
esac

# Create shell config file if it doesn't exist
if [ ! -f "$SHELL_CONFIG_FILE" ]; then
    echo "📄 Creating shell config file: $SHELL_CONFIG_FILE"
    touch "$SHELL_CONFIG_FILE"
    chown "$USER_ID:$GROUP_ID" "$SHELL_CONFIG_FILE"
    chmod 644 "$SHELL_CONFIG_FILE"
fi

# Add PATH export to shell config if not already present
PATH_EXPORT="export PATH=\"$NPM_GLOBAL_DIR/bin:\$PATH\""
if ! grep -q "$PATH_EXPORT" "$SHELL_CONFIG_FILE"; then
    echo "📝 Adding PATH export to $SHELL_CONFIG_FILE"
    echo "" >> "$SHELL_CONFIG_FILE"
    echo "# NPM Global Packages PATH" >> "$SHELL_CONFIG_FILE"
    echo "$PATH_EXPORT" >> "$SHELL_CONFIG_FILE"
else
    echo "✅ PATH export already present in $SHELL_CONFIG_FILE"
fi

# Add COLORTERM environment variable for truecolor support
COLORTERM_EXPORT="export COLORTERM=truecolor"
if ! grep -q "$COLORTERM_EXPORT" "$SHELL_CONFIG_FILE"; then
    echo "🎨 Adding COLORTERM truecolor support to $SHELL_CONFIG_FILE"
    echo "" >> "$SHELL_CONFIG_FILE"
    echo "# Terminal Truecolor Support (24-bit color)" >> "$SHELL_CONFIG_FILE"
    echo "$COLORTERM_EXPORT" >> "$SHELL_CONFIG_FILE"
else
    echo "✅ COLORTERM truecolor support already present in $SHELL_CONFIG_FILE"
fi

# Set current PATH for this session
export PATH="$NPM_GLOBAL_DIR/bin:$PATH"

# Set COLORTERM for truecolor support in current session
export COLORTERM=truecolor

# Mark setup as complete
echo "✅ Marking setup as complete..."
touch "$NPM_GLOBAL_DIR/.setup_complete"
chown "$USER_ID:$GROUP_ID" "$NPM_GLOBAL_DIR/.setup_complete"

# Verify setup
echo "🔍 Verifying setup..."
echo "  NPM global prefix: $(npm config get prefix)"
echo "  NPM global bin: $(npm config get prefix)/bin"
echo "  PATH includes npm bin: $(echo $PATH | grep -q "$NPM_GLOBAL_DIR/bin" && echo 'yes' || echo 'no')"
echo "  COLORTERM truecolor support: $(echo $COLORTERM | grep -q 'truecolor' && echo 'yes' || echo 'no')"

# List installed packages
echo ""
echo "📦 Available global packages:"
if npm list -g --depth=0 >/dev/null 2>&1; then
    npm list -g --depth=0
else
    echo "   No packages found"
fi

echo ""
echo "========================================="
echo "🎉 Container NPM Environment Setup completed successfully!"
echo "========================================="
echo ""
echo "What was configured:"
echo "  ✅ NPM global prefix set to: $NPM_GLOBAL_DIR"
echo "  ✅ PATH updated in: $SHELL_CONFIG_FILE"
echo "  ✅ COLORTERM truecolor support enabled in: $SHELL_CONFIG_FILE"
echo "  ✅ Directories created and permissions set"
echo "  ✅ Current session PATH and COLORTERM updated"
echo ""
echo "To use the global packages:"
echo "  1. Restart your shell or run: source $SHELL_CONFIG_FILE"
echo "  2. Or use the packages directly: npm list -g"
echo ""
echo "To verify the setup:"
echo "  $0 --verify-only"
echo ""
echo "To force reconfiguration:"
echo "  $0 --force"
echo ""