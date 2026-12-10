#!/usr/bin/env bash
# install.sh - Installer for Linux & macOS

set -euo pipefail

# ANSI color codes
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
RESET='\033[0m'

# Check if running via sudo
if [ -n "${SUDO_USER:-}" ] || ( [ "$(id -u)" -eq 0 ] && [ ! -O "${HOME:-}" ] ); then
  echo -e "${RED}Error: This script should NOT be run with sudo or as root via sudo.${RESET}"
  echo -e "${YELLOW}The statusline installs locally in your home directory (~/.antigravity).${RESET}"
  echo -e "${YELLOW}Running with sudo will cause file permission issues for your user account.${RESET}"
  echo -e "Please run the installation command without sudo:"
  echo -e "${GREEN}curl -fsSL https://raw.githubusercontent.com/weby-homelab/antigravity-cli-statusline/main/install.sh | bash${RESET}"
  exit 1
fi

echo -e "${BLUE}====================================================${RESET}"
echo -e "${GREEN}  Installing Antigravity CLI Statusline (Linux/Mac) ${RESET}"
echo -e "${BLUE}====================================================${RESET}"

# 1. Dependency checks
echo -e "Checking dependencies..."
if ! command -v jq &> /dev/null; then
  echo -e "${RED}Error: 'jq' is not installed. Please install it first (e.g. 'apt install jq' or 'brew install jq').${RESET}"
  exit 1
fi
if ! command -v git &> /dev/null; then
  echo -e "${YELLOW}Warning: 'git' is not installed. Git branch info will not be available.${RESET}"
fi
echo -e "${GREEN}✓ Dependencies checked.${RESET}"

# 2. Setup directory
INSTALL_DIR="${AGY_STATUSLINE_INSTALL_DIR:-$HOME/.antigravity}"
# shellcheck disable=SC2088  # literal tilde patterns are intended
case "$INSTALL_DIR" in
  "~")
    INSTALL_DIR="$HOME"
    ;;
  "~/"*)
    INSTALL_DIR="$HOME${INSTALL_DIR:1}"
    ;;
  "~"*)
    echo -e "${RED}Error: Only '~' and '~/...' home-directory shortcuts are supported.${RESET}" >&2
    exit 1
    ;;
esac

resolve_install_directory() {
  local requested="$1"
  local remaining component candidate resolved="/"

  case "$requested" in
    /*) remaining="${requested#/}" ;;
    *) remaining="${PWD}/${requested}"; remaining="${remaining#/}" ;;
  esac

  while [ -n "$remaining" ]; do
    if [[ "$remaining" == */* ]]; then
      component="${remaining%%/*}"
      remaining="${remaining#*/}"
    else
      component="$remaining"
      remaining=""
    fi

    case "$component" in
      ""|.) continue ;;
      ..) resolved="$(dirname "$resolved")" ;;
      *)
        candidate="${resolved%/}/${component}"
        if [ -d "$candidate" ]; then
          resolved="$(cd -P -- "$candidate" && pwd -P)" || return 1
        else
          resolved="$candidate"
        fi
        ;;
    esac
  done

  printf '%s\n' "$resolved"
}

INSTALL_DIR="$(resolve_install_directory "$INSTALL_DIR")" || {
  echo -e "${RED}Error: Could not resolve the install directory.${RESET}" >&2
  exit 1
}
if [ "$INSTALL_DIR" = "/" ]; then
  echo -e "${RED}Error: The filesystem root cannot be used as an install directory.${RESET}" >&2
  exit 1
fi
PARENT_CHECK_DIR="$INSTALL_DIR"
while [ "$PARENT_CHECK_DIR" != "/" ]; do
  if [ -e "$PARENT_CHECK_DIR/.git" ]; then
    echo -e "${RED}Error: Refusing to install inside a Git working tree.${RESET}" >&2
    exit 1
  fi
  PARENT_CHECK_DIR="$(dirname "$PARENT_CHECK_DIR")"
done
echo -e "Creating directory ${INSTALL_DIR}..."
mkdir -p "$INSTALL_DIR"
INSTALL_DIR="$(cd -- "$INSTALL_DIR" && pwd -P)"

# 3. Copy/Download files
SCRIPT_TARGET="${INSTALL_DIR}/statusline.sh"
EXTRA_ARGS=""
if [ "$#" -gt 0 ]; then
  EXTRA_ARGS=" $*"
fi
printf -v QUOTED_SCRIPT_TARGET '%q' "$SCRIPT_TARGET"
COMMAND_STRING="${QUOTED_SCRIPT_TARGET}${EXTRA_ARGS}"

UNINSTALL_TARGET="${INSTALL_DIR}/uninstall.sh"
SETTINGS_FILE="$HOME/.gemini/antigravity-cli/settings.json"
SETTINGS_DIR="$(dirname "$SETTINGS_FILE")"
STATE_FILE="${SETTINGS_DIR}/statusline_installed_state.json"

if [ -e "$SCRIPT_TARGET" ] || [ -L "$SCRIPT_TARGET" ] || [ -e "$UNINSTALL_TARGET" ] || [ -L "$UNINSTALL_TARGET" ]; then
  if [ -L "$SCRIPT_TARGET" ] || [ -L "$UNINSTALL_TARGET" ]; then
    echo -e "${RED}Error: Refusing to replace an installation target that is a symbolic link.${RESET}" >&2
    exit 1
  fi
  CURRENT_COMMAND=""
  if [ -f "$SETTINGS_FILE" ] && jq empty "$SETTINGS_FILE" 2>/dev/null; then
    CURRENT_COMMAND="$(jq -r '.statusLine.command // empty' "$SETTINGS_FILE" 2>/dev/null || true)"
  fi
  if [[ "$CURRENT_COMMAND" != "$QUOTED_SCRIPT_TARGET" && \
        "$CURRENT_COMMAND" != "$QUOTED_SCRIPT_TARGET "* && \
        "$CURRENT_COMMAND" != "$SCRIPT_TARGET" && "$CURRENT_COMMAND" != "$SCRIPT_TARGET "* ]]; then
    echo -e "${RED}Error: Refusing to overwrite files not referenced by the active statusline settings.${RESET}" >&2
    exit 1
  fi
fi

LOCAL_DIR=""
if [ -f "$0" ] && [ -f "$(dirname "$0")/statusline.sh" ]; then
  LOCAL_DIR="$(cd -P -- "$(dirname "$0")" && pwd -P)"
fi

SCRIPT_TEMP="$(mktemp "${SCRIPT_TARGET}.tmp.XXXXXX")"
if ! UNINSTALL_TEMP="$(mktemp "${UNINSTALL_TARGET}.tmp.XXXXXX")"; then
  rm -f "$SCRIPT_TEMP"
  echo -e "${RED}Error: Could not create a temporary file in ${INSTALL_DIR}.${RESET}" >&2
  exit 1
fi
trap 'rm -f "$SCRIPT_TEMP" "$UNINSTALL_TEMP"' EXIT

RAW_URL="https://raw.githubusercontent.com/weby-homelab/antigravity-cli-statusline/main"

if [ -n "$LOCAL_DIR" ]; then
  if [ "$LOCAL_DIR" = "$INSTALL_DIR" ]; then
    echo -e "${RED}Error: The install directory cannot be the source repository.${RESET}" >&2
    exit 1
  fi
  echo -e "Installing from local files..."
  cp "${LOCAL_DIR}/statusline.sh" "$SCRIPT_TEMP"
  chmod +x "$SCRIPT_TEMP"
  mv -f "$SCRIPT_TEMP" "$SCRIPT_TARGET"
  if [ -f "${LOCAL_DIR}/uninstall.sh" ]; then
    cp "${LOCAL_DIR}/uninstall.sh" "$UNINSTALL_TEMP"
    chmod +x "$UNINSTALL_TEMP"
    mv -f "$UNINSTALL_TEMP" "$UNINSTALL_TARGET"
  fi
else
  echo -e "Installing from remote repository..."
  if command -v curl &> /dev/null; then
    echo -e "Downloading statusline.sh using curl..."
    curl -fsSL "${RAW_URL}/statusline.sh" -o "$SCRIPT_TEMP"
    echo -e "Downloading uninstall.sh using curl..."
    curl -fsSL "${RAW_URL}/uninstall.sh" -o "$UNINSTALL_TEMP"
  elif command -v wget &> /dev/null; then
    echo -e "Downloading statusline.sh using wget..."
    wget -qO "$SCRIPT_TEMP" "${RAW_URL}/statusline.sh"
    echo -e "Downloading uninstall.sh using wget..."
    wget -qO "$UNINSTALL_TEMP" "${RAW_URL}/uninstall.sh"
  else
    echo -e "${RED}Error: Neither curl nor wget is installed. Cannot download files.${RESET}"
    exit 1
  fi
  chmod +x "$SCRIPT_TEMP"
  chmod +x "$UNINSTALL_TEMP"
  mv -f "$SCRIPT_TEMP" "$SCRIPT_TARGET"
  mv -f "$UNINSTALL_TEMP" "$UNINSTALL_TARGET"
fi

# 4. Configure settings.json
echo -e "Configuring settings file: ${SETTINGS_FILE}..."
mkdir -p "$SETTINGS_DIR"

if [ -f "$SETTINGS_FILE" ]; then
  # Validate JSON syntax to prevent clobbering malformed configurations
  if ! jq empty "$SETTINGS_FILE" 2>/dev/null; then
    echo -e "${RED}Error: ${SETTINGS_FILE} contains invalid or malformed JSON. Aborting installation.${RESET}" >&2
    exit 1
  fi

  # Preserve initial state snapshot on first install; never overwrite on upgrade
  if [ ! -f "$STATE_FILE" ]; then
    has_statusline=$(jq 'has("statusLine")' "$SETTINGS_FILE")
    if [ "$has_statusline" = "true" ]; then
      orig_val=$(jq '.statusLine' "$SETTINGS_FILE")
      jq -n --argjson orig "$orig_val" '{statusLine_existed: true, original_statusLine: $orig}' > "$STATE_FILE"
    else
      jq -n '{statusLine_existed: false, original_statusLine: null}' > "$STATE_FILE"
    fi
    echo -e "Saved initial state snapshot to ${STATE_FILE}"
  fi

  # Backup existing settings conservatively if no backup exists
  if [ ! -f "${SETTINGS_FILE}.bak" ]; then
    cp "$SETTINGS_FILE" "${SETTINGS_FILE}.bak"
    echo -e "${YELLOW}Backed up original settings to ${SETTINGS_FILE}.bak${RESET}"
  fi

  # Update statusLine while preserving unknown/custom fields (e.g. padding, stack_with_default)
  jq --arg cmd "$COMMAND_STRING" '
    if has("statusLine") and (.statusLine | type == "object") then
      .statusLine += { "type": "command", "command": $cmd, "enabled": true }
    else
      .statusLine = { "type": "command", "command": $cmd, "enabled": true }
    end
  ' "$SETTINGS_FILE" > "${SETTINGS_FILE}.tmp"
  cat "${SETTINGS_FILE}.tmp" > "$SETTINGS_FILE"
  rm -f "${SETTINGS_FILE}.tmp"
else
  # Record state snapshot for new installation
  if [ ! -f "$STATE_FILE" ]; then
    jq -n '{statusLine_existed: false, original_statusLine: null}' > "$STATE_FILE"
  fi
  # Write new config
  echo -e "Creating a new settings.json configuration..."
  jq -n --arg cmd "$COMMAND_STRING" '{ statusLine: { type: "command", command: $cmd, enabled: true } }' > "$SETTINGS_FILE"
fi

# Keep the active install location current without replacing the original statusLine snapshot.
jq --arg install_dir "$INSTALL_DIR" \
  '. + {install_dir: $install_dir, AGY_STATUSLINE_INSTALL_DIR: $install_dir}' \
  "$STATE_FILE" > "${STATE_FILE}.tmp"
cat "${STATE_FILE}.tmp" > "$STATE_FILE"
rm -f "${STATE_FILE}.tmp"

echo -e "${BLUE}====================================================${RESET}"
echo -e "${GREEN}🎉 Installation completed successfully!${RESET}"
echo -e "Start a new antigravity session to see your new statusline."
echo -e "Uninstaller copied to: ${UNINSTALL_TARGET}"
echo -e ""
echo -e "To view the legend of all statusline icons and components, run:"
echo -e "  ${GREEN}${SCRIPT_TARGET} --legend${RESET}"
echo -e "${BLUE}====================================================${RESET}"
