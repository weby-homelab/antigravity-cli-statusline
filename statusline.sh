#!/usr/bin/env bash
# statusline.sh - Resilient and Maximized Telemetry Statusline for Antigravity CLI
# Built with premium 256-color powerline theme & instant system diagnostics

set -euo pipefail
export LC_NUMERIC=C
USE_CLASSIC_ICONS=false
CLI_COLS_OVERRIDE=""

SHOW_STATE=true
SHOW_VIM=true
SHOW_BRANCH=true
SHOW_MODEL=true
SHOW_DIR=true
SHOW_CONV=true
SHOW_ACCOUNT=true
SHOW_HOST=true
SHOW_VERSION=true

SHOW_CONTEXT_USAGE=true
SHOW_TOKENS_USAGE=true
SHOW_COST=true
SHOW_SYS=true
SHOW_ARTIFACTS=true
SHOW_SUBAGENTS=true
SHOW_TASKS=true
SHOW_SANDBOX=true
SHOW_QUOTA=true
SHOW_POWER=true

for arg in "$@"; do
  case "$arg" in
    --version|-v)
      echo "Antigravity CLI Statusline v0.3.4"
      exit 0
      ;;
    --legend|-l|legend)
      echo -e "\033[92m\033[1m🚀 Antigravity CLI Maximized Statusline Legend (v0.3.4)\033[0m"
      echo -e "This statusline adapts dynamically to terminal width and displays high-density system & agent telemetry."
      echo -e ""
      echo -e "\033[1mLAYOUTS & AUTO-PACKING:\033[0m"
      echo -e "  - \033[1mSmart Dynamic Line-Packing Engine:\033[0m Telemetry badges automatically pack into cleanly framed boxed rows (╭─, ├─, ╰─) without line wrapping."
      echo -e "  - \033[1mResponsive Bar Widths:\033[0m >= 235 cols use 20-segment context / 15-segment quota bars; narrower terminals use 10 / 8 segments."
      echo -e ""
      echo -e "\033[1mCOMPONENTS & ICONS:\033[0m"
      echo -e "  \033[1mField                Nerd Font      Classic          Description\033[0m"
      echo -e "  ------------------------------------------------------------------------------------"
      echo -e "  State: READY                       ●                Agent is idle, ready for user requests."
      echo -e "  State: THINKING      󰟷              ◆                Agent is processing/thinking."
      echo -e "  State: WORKING                     ⚙                Agent is executing background operations."
      echo -e "  State: TOOL                        🔧               Agent is running a tool."
      echo -e "  State: UNKNOWN                     ⏳               Agent state is unknown or custom."
      echo -e "  Vim Editor Mode      (None)         [MODE]           Active Vim mode (MODE in styled, [MODE] in classic)."
      echo -e "  VCS Branch                         ╱                Current Git branch name (Red + * if dirty)."
      echo -e "  Model                              (None)           Current active LLM model name/ID."
      echo -e "  User Account         👤             (None)           Subscription plan tier & email (>= 130 cols)."
      echo -e "  Host Diagnostics     󰒋              (None)           Hostname & Tailscale IPv4 (>= 110 cols)."
      echo -e "  CLI Version          vX.Y.Z         vX.Y.Z           Antigravity CLI version badge (>= 120 cols)."
      echo -e "  Sandbox Network      󰒙 net-on       ON (net) net-on  Sandbox enabled with internet access."
      echo -e "  Sandbox Restricted   󰴴 net-off      ON (no-net) net-off Sandbox enabled with network disabled."
      echo -e "  Sandbox Off          󰦜 host         OFF host         Sandbox is disabled (runs on host)."
      echo -e "  Context Bar          󱍏              ctx              Context window usage bar (10 or 20 segments)."
      echo -e "  Tokens Sum                         (None)           Total input/output tokens & turn token delta."
      echo -e "  Session Cost                       cost             Estimated session spend in USD (& subagent cost)."
      echo -e "  Sys resources                      sys              Host CPU load average & memory utilization."
      echo -e "  Artifacts                          artifacts        Number of active output artifacts."
      echo -e "  Subagents            󱙺              subagents        Number of spawned active subagents."
      echo -e "  Background Tasks                   tasks            Number of background tasks running."
      echo -e "  Current Directory                  ╱                Current working directory path (shortened)."
      echo -e "  Conversation ID      󰍪              ╱                Short prefix of the current session ID (>= 80 cols)."
      echo -e "  Quota Reset Time     ⌛️             ⌛               Remaining time until LLM quota resets."
      echo -e "  Power Mains (AC)     󰚥              AC               Host is connected to external AC power."
      echo -e "  Power Battery (UPS)  🔋             BAT              Host is running on battery (shows charge %)."
      exit 0
      ;;
    --compact)
      CLI_COLS_OVERRIDE=89
      ;;
    --medium)
      CLI_COLS_OVERRIDE=120
      ;;
    --medium-wide)
      CLI_COLS_OVERRIDE=150
      ;;
    --classic|--no-nerdfont|--compatibility)
      USE_CLASSIC_ICONS=true
      ;;
    --no-state)
      SHOW_STATE=false
      ;;
    --no-vim|--no-vim-mode)
      SHOW_VIM=false
      ;;
    --no-branch|--no-git)
      SHOW_BRANCH=false
      ;;
    --no-model)
      SHOW_MODEL=false
      ;;
    --no-dir|--no-cwd)
      SHOW_DIR=false
      ;;
    --no-conv|--no-conversation)
      SHOW_CONV=false
      ;;
    --no-account|--no-user|--no-plan)
      SHOW_ACCOUNT=false
      ;;
    --no-host)
      SHOW_HOST=false
      ;;
    --no-version)
      SHOW_VERSION=false
      ;;
    --no-context-usage|--no-context)
      SHOW_CONTEXT_USAGE=false
      ;;
    --no-tokens-usage|--no-tokens)
      SHOW_TOKENS_USAGE=false
      ;;
    --no-cost)
      SHOW_COST=false
      ;;
    --no-sys|--no-system|--no-resources)
      SHOW_SYS=false
      ;;
    --no-artifacts)
      SHOW_ARTIFACTS=false
      ;;
    --no-subagents)
      SHOW_SUBAGENTS=false
      ;;
    --no-tasks)
      SHOW_TASKS=false
      ;;
    --no-sandbox)
      SHOW_SANDBOX=false
      ;;
    --no-quota)
      SHOW_QUOTA=false
      ;;
    --no-power)
      SHOW_POWER=false
      ;;
  esac
done

# ─── stdin timeout guard & portable timeout ──────────────────────────────────
# The CLI statusline runner kills the script if stdin hangs indefinitely.
# We read stdin with a short deadline and close it immediately.
run_with_timeout() {
  local timeout_sec="1"
  if [[ "${1:-}" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
    timeout_sec="$1"
    shift
  fi

  if command -v timeout >/dev/null 2>&1; then
    timeout "$timeout_sec" "$@"
    local timeout_status=$?
    if [ "$timeout_status" -ne 127 ]; then
      return "$timeout_status"
    fi
  fi

  # Bounded subshell fallback without GNU timeout (e.g. macOS / BSD)
  "$@" <&0 &
  local target_pid=$!
  (
    sleep "$timeout_sec" 2>/dev/null &
    local sleep_pid=$!
    trap 'kill "$sleep_pid" 2>/dev/null || true; exit 0' TERM INT HUP
    wait "$sleep_pid" 2>/dev/null || exit 0
    kill -TERM "$target_pid" 2>/dev/null || true
    sleep 0.1 2>/dev/null || true
    kill -KILL "$target_pid" 2>/dev/null || true
  ) >/dev/null 2>&1 &
  local timer_pid=$!

  wait "$target_pid" 2>/dev/null
  local target_res=$?

  kill -TERM "$timer_pid" 2>/dev/null || true
  wait "$timer_pid" 2>/dev/null || true
  return $target_res
}

# Pure-bash stdin read with a 1s deadline on Bash 4+ avoids spawning
# readlink+timeout+cat on every refresh while still bounding stalled pipes/FIFOs.
# Fall back to run_with_timeout on Bash 3.2 (macOS) where read -t on pipes has quirks.
INPUT_JSON=""
if [ "${BASH_VERSINFO[0]:-0}" -ge 4 ]; then
  IFS= read -r -d '' -t 1 INPUT_JSON || true
else
  INPUT_JSON=$(run_with_timeout 1 cat 2>/dev/null || true)
fi
if [ -z "${INPUT_JSON//[[:space:]]/}" ]; then
  my_in=$(readlink /proc/self/fd/0 2>/dev/null || true)
  exec 0</dev/null
  # If stdin timed out on a pipe, unblock upstream pipeline sibling
  if [[ "$my_in" =~ ^pipe: ]]; then
    children_list=""
    if [ -r "/proc/$PPID/task/$PPID/children" ]; then
      IFS= read -r children_list < "/proc/$PPID/task/$PPID/children" || true
    fi
    for cpid in $children_list; do
      if [ "$cpid" != "$$" ] && [ "$(readlink "/proc/$cpid/fd/1" 2>/dev/null)" = "$my_in" ]; then
        kill "$cpid" 2>/dev/null || true
      fi
    done
  fi
  INPUT_JSON="{}"
else
  exec 0</dev/null
fi

# ─── ANSI Helpers (Standard colors) ───────────────────────────────────────────
R="\033[0m"         # Reset
B="\033[1m"         # Bold
D="\033[2m"         # Dim
I="\033[3m"         # Italic

# Foreground standard colors for classic fallback
FG_BLACK="\033[30m"
FG_RED="\033[31m"
FG_GREEN="\033[32m"
FG_YELLOW="\033[33m"
FG_BLUE="\033[34m"
FG_MAGENTA="\033[35m"
FG_CYAN="\033[36m"
FG_WHITE="\033[37m"

FG_GRAY="\033[90m"
FG_BRIGHT_RED="\033[91m"
FG_BRIGHT_GREEN="\033[92m"
FG_BRIGHT_YELLOW="\033[93m"
FG_BRIGHT_BLUE="\033[94m"
FG_BRIGHT_MAGENTA="\033[95m"
FG_BRIGHT_CYAN="\033[96m"
FG_BRIGHT_WHITE="\033[97m"

NUM_COLOR="${FG_BRIGHT_WHITE}${B}"

# ─── Parse & Sanitize JSON from stdin (Single jq pass, zero extra forks) ─────
_ESC=$'\033'
_ANSI_RE="${_ESC}"'\[[0-9;]*[a-zA-Z]'

sanitize_var() {
  local _sv_name="$1"
  local _sv_s="${!_sv_name}"
  [ -z "$_sv_s" ] && return 0
  if [[ "$_sv_s" != *[[:cntrl:]]* ]]; then
    return 0
  fi
  while [[ "$_sv_s" =~ $_ANSI_RE ]]; do
    local _sv_m="${BASH_REMATCH[0]}"
    _sv_s="${_sv_s//"$_sv_m"/}"
  done
  _sv_s="${_sv_s//[[:cntrl:]]/}"
  printf -v "$_sv_name" '%s' "$_sv_s"
}

JQ_OUT=""
if ! JQ_OUT=$(jq -r '
    def san: tostring | gsub("\u001b\\[[0-9;]*[a-zA-Z]"; "") | gsub("[[:cntrl:]]"; "");
    ((.agent_state // "idle") | san),
    ((.vim.mode // "") | san),
    (if (.context_window.used_percentage | type == "number") then .context_window.used_percentage else 0 end),
    ((.vcs.branch // "") | san),
    (.vcs.dirty // false),
    ((.vcs.type // "") | san),
    ((.vcs.client // "") | san),
    (.sandbox.enabled // false),
    (.sandbox.allow_network // false),
    (.artifact_count // 0),
    (if .subagents | type == "array" then (.subagents | length) else 0 end),
    (.task_count // 0),
    ((.model.id // "") | san),
    ((.model.display_name // "") | san),
    (.terminal_width // 80),
    ((.cwd // "") | san),
    ((.conversation_id // "") | san),
    ((.product // "") | san),
    (if (.context_window.total_input_tokens | type == "number") then .context_window.total_input_tokens else 0 end),
    (if (.context_window.total_output_tokens | type == "number") then .context_window.total_output_tokens else 0 end),
    (if (.context_window.context_window_size | type == "number") then .context_window.context_window_size else 0 end),
    (if (.context_window.used_percentage | type == "number") and .context_window.used_percentage > 0 and
         (.context_window.context_window_size | type == "number") and .context_window.context_window_size > 0 then
      ((.context_window.used_percentage * .context_window.context_window_size / 100) | round)
    elif (.context_window.total_tokens | type == "number") and .context_window.total_tokens > 0 then
      .context_window.total_tokens
    elif (.context_window.total_input_tokens | type == "number") and .context_window.total_input_tokens > 0 then
      .context_window.total_input_tokens
    else
      ((if (.context_window.total_input_tokens | type == "number") then .context_window.total_input_tokens else 0 end) +
       (if (.context_window.total_output_tokens | type == "number") then .context_window.total_output_tokens else 0 end))
    end),
    (.context_window.remaining_percentage // 100),
    (if .quota["gemini-5h"].remaining_fraction != null then ((.quota["gemini-5h"].remaining_fraction * 1000 | round) / 10) else -1 end),
    (if .quota["gemini-weekly"].remaining_fraction != null then ((.quota["gemini-weekly"].remaining_fraction * 1000 | round) / 10) else -1 end),
    (if .quota["3p-5h"].remaining_fraction != null then ((.quota["3p-5h"].remaining_fraction * 1000 | round) / 10) else -1 end),
    (if .quota["3p-weekly"].remaining_fraction != null then ((.quota["3p-weekly"].remaining_fraction * 1000 | round) / 10) else -1 end),
    (.quota["gemini-5h"].reset_in_seconds // -1),
    (.quota["gemini-weekly"].reset_in_seconds // -1),
    (.quota["3p-5h"].reset_in_seconds // -1),
    (.quota["3p-weekly"].reset_in_seconds // -1),
    ((.version // "") | san),
    ((.plan_tier // "") | san),
    ((.email // "") | san),
    (.context_window.current_usage.input_tokens // 0),
    (.context_window.current_usage.output_tokens // 0),
    (if (.cost | type == "object") then
      if (.cost.total_usd | type == "number") then .cost.total_usd
      elif (.cost.total_usd | type == "string") then (.cost.total_usd | tonumber? // -1)
      elif (.cost.total_cost_usd | type == "number") then .cost.total_cost_usd
      elif (.cost.total_cost_usd | type == "string") then (.cost.total_cost_usd | tonumber? // -1)
      else -1 end
    else -1 end),
    (if (.cost | type == "object") then
      if (.cost.subagent_usd | type == "number") then .cost.subagent_usd
      elif (.cost.subagent_usd | type == "string") then (.cost.subagent_usd | tonumber? // 0)
      else 0 end
    else 0 end),
    (if (.cost | type == "object") and (.cost.estimated == true or .cost.estimated == "true") then "true" else "false" end)
  ' <<< "$INPUT_JSON" 2>/dev/null) || [ -z "$JQ_OUT" ]; then
  JQ_OUT=$'idle\n\n0\n\nfalse\n\n\nfalse\nfalse\n0\n0\n0\n\n\n80\n\n\n\n0\n0\n0\n0\n100\n-1\n-1\n-1\n-1\n-1\n-1\n-1\n-1\n\n\n\n0\n0\n-1\n0\nfalse'
fi

{
  read -r STATE
  read -r VIM_MODE
  read -r USED_PCT
  read -r VCS_BRANCH
  read -r VCS_DIRTY
  read -r VCS_TYPE
  read -r VCS_CLIENT
  read -r SANDBOX
  read -r SANDBOX_NET
  read -r ARTIFACTS
  read -r SUBAGENTS
  read -r BG_TASKS
  read -r MODEL_ID
  read -r MODEL_NAME
  read -r COLS
  read -r CWD
  read -r CONV_ID
  read -r PRODUCT
  read -r INPUT_TOKENS
  read -r OUTPUT_TOKENS
  read -r CTX_LIMIT
  read -r CTX_USED
  read -r REM_PCT
  read -r GEMINI_5H
  read -r GEMINI_WK
  read -r TP_5H
  read -r TP_WK
  read -r GEMINI_5H_RESET
  read -r GEMINI_WK_RESET
  read -r TP_5H_RESET
  read -r TP_WK_RESET
  read -r CLI_VERSION
  read -r PLAN_TIER
  read -r USER_EMAIL
  read -r TURN_INPUT_TOKENS
  read -r TURN_OUTPUT_TOKENS
  read -r COST_TOTAL
  read -r COST_SUBAGENT
  read -r COST_ESTIMATED
} <<< "$JQ_OUT"

# ─── Numeric Payload Sanitization (Defensive against invalid/string JSON values) ──
if ! [[ "$USED_PCT" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then USED_PCT=0; fi
if [ -n "$CLI_COLS_OVERRIDE" ]; then
  COLS="$CLI_COLS_OVERRIDE"
elif [ -n "${COLUMNS:-}" ] && [ "$COLUMNS" -gt 0 ] 2>/dev/null; then
  COLS="$COLUMNS"
fi
if ! [[ "$COLS" =~ ^[0-9]+$ ]] || [ "$COLS" -lt 40 ]; then COLS=80; fi

if ! [[ "$ARTIFACTS" =~ ^[0-9]+$ ]]; then ARTIFACTS=0; fi
if ! [[ "$SUBAGENTS" =~ ^[0-9]+$ ]]; then SUBAGENTS=0; fi
if ! [[ "$BG_TASKS" =~ ^[0-9]+$ ]]; then BG_TASKS=0; fi
if ! [[ "$INPUT_TOKENS" =~ ^[0-9]+$ ]]; then INPUT_TOKENS=0; fi
if ! [[ "$OUTPUT_TOKENS" =~ ^[0-9]+$ ]]; then OUTPUT_TOKENS=0; fi
if ! [[ "$CTX_LIMIT" =~ ^[0-9]+$ ]]; then CTX_LIMIT=0; fi
if ! [[ "$CTX_USED" =~ ^[0-9]+$ ]]; then CTX_USED=0; fi
if [ "$CTX_LIMIT" -eq 0 ] 2>/dev/null && [ "$CTX_USED" -gt 0 ] 2>/dev/null; then
  pct_whole=${USED_PCT%.*}
  pct_whole=${pct_whole:-0}
  if [ "$pct_whole" -gt 0 ]; then
    CTX_LIMIT=$(( CTX_USED * 100 / pct_whole ))
  fi
fi
if ! [[ "$TURN_INPUT_TOKENS" =~ ^[0-9]+$ ]]; then TURN_INPUT_TOKENS=0; fi
if ! [[ "$TURN_OUTPUT_TOKENS" =~ ^[0-9]+$ ]]; then TURN_OUTPUT_TOKENS=0; fi
if ! [[ "$COST_TOTAL" =~ ^[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$ ]]; then COST_TOTAL="-1"; fi
if ! [[ "$COST_SUBAGENT" =~ ^[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$ ]]; then COST_SUBAGENT="0"; fi
if [ "$COST_ESTIMATED" != "true" ]; then COST_ESTIMATED="false"; fi

if ! [[ "$GEMINI_5H" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then GEMINI_5H="-1"; fi
if ! [[ "$GEMINI_WK" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then GEMINI_WK="-1"; fi
if ! [[ "$TP_5H" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then TP_5H="-1"; fi
if ! [[ "$TP_WK" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then TP_WK="-1"; fi

if ! [[ "$GEMINI_5H_RESET" =~ ^[0-9]+$ ]]; then GEMINI_5H_RESET="-1"; fi
if ! [[ "$GEMINI_WK_RESET" =~ ^[0-9]+$ ]]; then GEMINI_WK_RESET="-1"; fi
if ! [[ "$TP_5H_RESET" =~ ^[0-9]+$ ]]; then TP_5H_RESET="-1"; fi
if ! [[ "$TP_WK_RESET" =~ ^[0-9]+$ ]]; then TP_WK_RESET="-1"; fi


CACHE_DIR="${STATUSLINE_CACHE_DIR:-/tmp}"
CACHE_DIR="${CACHE_DIR%/}"
CACHE_DIR="${CACHE_DIR:-/}"
CACHE_UID="${UID:-$(id -u 2>/dev/null || echo 0)}"

# Capture current epoch once without forking `date` on Bash 4.2+
NOW_EPOCH="${EPOCHSECONDS:-}"
if [ -z "$NOW_EPOCH" ]; then
  if [ "${BASH_VERSINFO[0]:-0}" -gt 4 ] || { [ "${BASH_VERSINFO[0]:-0}" -eq 4 ] && [ "${BASH_VERSINFO[1]:-0}" -ge 2 ]; }; then
    printf -v NOW_EPOCH '%(%s)T' -1 2>/dev/null || true
  fi
  if [ -z "$NOW_EPOCH" ]; then
    NOW_EPOCH=$(date +%s 2>/dev/null || echo "")
  fi
fi

_write_cache_atomic() {
  local _wc_file="$1"
  local _wc_content="$2"
  local _wc_tmp
  _wc_tmp=$(mktemp "${_wc_file}.tmp.XXXXXX" 2>/dev/null) || return 0
  if printf '%s' "$_wc_content" > "$_wc_tmp" 2>/dev/null; then
    mv -f "$_wc_tmp" "$_wc_file" 2>/dev/null || rm -f "$_wc_tmp" 2>/dev/null || true
  else
    rm -f "$_wc_tmp" 2>/dev/null || true
  fi
}

_tick_countdown_to() {
  local _tc_out="$1"
  local _tc_val="$2"
  local _tc_file="$3"
  local _tc_now="$NOW_EPOCH"
  local _tc_int_re='^[0-9]{1,18}$'

  if ! [[ "$_tc_val" =~ $_tc_int_re ]] || [ "$(( 10#$_tc_val ))" -le 0 ]; then
    [ -e "$_tc_file" ] && rm -f "$_tc_file" 2>/dev/null || true
    printf -v "$_tc_out" '%s' "-1"
    return
  fi

  local _tc_val_num=$(( 10#$_tc_val ))
  if ! [[ "$_tc_now" =~ $_tc_int_re ]]; then
    printf -v "$_tc_out" '%s' "$_tc_val_num"
    return
  fi
  local _tc_now_num=$(( 10#$_tc_now ))

  if [ -r "$_tc_file" ]; then
    local _tc_cached=""
    IFS= read -r -d '' _tc_cached < "$_tc_file" || true
    _tc_cached="${_tc_cached%$'\n'}"
    local _tc_cache_re='^([0-9]{1,18}):([0-9]{1,18})$'
    if [[ "$_tc_cached" =~ $_tc_cache_re ]]; then
      local _tc_orig_val=$(( 10#${BASH_REMATCH[1]} ))
      local _tc_orig_time=$(( 10#${BASH_REMATCH[2]} ))
      local _tc_elapsed=$(( _tc_now_num - _tc_orig_time ))
      local _tc_live=$(( _tc_orig_val - _tc_elapsed ))
      local _tc_drift=$(( _tc_val_num - _tc_orig_val ))
      if [ "$_tc_drift" -lt 0 ]; then _tc_drift=$(( -_tc_drift )); fi

      if [ "$_tc_elapsed" -lt 0 ] || [ "$_tc_drift" -gt 120 ] || [ "$_tc_live" -le 0 ]; then
        _write_cache_atomic "$_tc_file" "${_tc_val_num}:${_tc_now_num}"$'\n'
        printf -v "$_tc_out" '%s' "$_tc_val_num"
      else
        printf -v "$_tc_out" '%s' "$_tc_live"
      fi
      return
    fi
  fi

  _write_cache_atomic "$_tc_file" "${_tc_val_num}:${_tc_now_num}"$'\n'
  printf -v "$_tc_out" '%s' "$_tc_val_num"
}

# Set dynamic width boundaries
# Wide bars (20/15 segments) require >= 235 columns to fit alongside full telemetry without split
if [ "$COLS" -ge 235 ]; then
  BAR_LEN=20
  QUOTA_BAR_LEN=15
else
  BAR_LEN=10
  QUOTA_BAR_LEN=8
fi

# Define Theme Colors and Icons
if [ "$USE_CLASSIC_ICONS" = "true" ]; then
  DOT_L1="${FG_GRAY} ╱ ${R}"
  DOT_L2="${FG_GRAY} · ${R}"
  ICON_READY="●"
  ICON_THINKING="◆"
  ICON_WORKING="⚙"
  ICON_TOOL="🔧"
  ICON_STATE_UNKNOWN="⏳"
  ICON_VCS="╱"
  ICON_MODEL=""
  ICON_SANDBOX_NET="ON (net)"
  ICON_SANDBOX_NONET="ON (no-net)"
  ICON_SANDBOX_OFF="OFF"
  ICON_CONTEXT_BAR="ctx"
  ICON_ARTIFACTS="artifacts"
  ICON_SUBAGENTS="subagents"
  ICON_TASKS="tasks"
  ICON_DIR="╱"
  ICON_CONV="╱"
  ICON_TOK_SUM=""
  ICON_COST="cost"
  ICON_RESET="⌛"
  ICON_AC="AC"
  ICON_BAT="BAT"
  ICON_SYS="sys"

  # Standard 16-color mappings for classic mode
  BG_READY="${FG_GREEN}"
  FG_READY_TEXT="${B}"
  BG_THINKING="${FG_YELLOW}"
  FG_THINKING_TEXT="${B}"
  BG_WORKING="${FG_CYAN}"
  FG_WORKING_TEXT="${B}"
  BG_TOOL="${FG_MAGENTA}"
  FG_TOOL_TEXT="${B}"
  BG_UNKNOWN="${FG_WHITE}"
  FG_UNKNOWN_TEXT="${B}"

  BG_GIT_CLEAN="${FG_BLUE}"
  FG_GIT_CLEAN_TEXT="${B}"
  BG_GIT_DIRTY="${FG_RED}"
  FG_GIT_DIRTY_TEXT="${B}"

  BG_MODEL="${FG_MAGENTA}"
  FG_MODEL_TEXT=""

  BG_DIR="${FG_CYAN}"
  FG_DIR_TEXT=""

  BG_META="${FG_GRAY}"
  FG_META_TEXT=""

  # Vim editor mode colors (Classic)
  case "$VIM_MODE" in
    NORMAL)
      BG_VIM="${FG_BLUE}${B}"
      ;;
    INSERT)
      BG_VIM="${FG_GREEN}${B}"
      ;;
    VISUAL|VISUAL\ LINE)
      BG_VIM="${FG_MAGENTA}${B}"
      ;;
    *)
      BG_VIM="${FG_CYAN}${B}"
      ;;
  esac
else
  DOT_L1="${FG_GRAY} | ${R}"
  DOT_L2="${FG_GRAY} | ${R}"
  ICON_READY=""
  ICON_THINKING="󰟷"
  ICON_WORKING=""
  ICON_TOOL=""
  ICON_STATE_UNKNOWN=""
  ICON_VCS=""
  ICON_MODEL=""
  ICON_SANDBOX_NET="󰒙"
  ICON_SANDBOX_NONET="󰴴"
  ICON_SANDBOX_OFF="󰦜"
  ICON_CONTEXT_BAR="󱍏"
  ICON_ARTIFACTS=""
  ICON_SUBAGENTS="󱙺"
  ICON_TASKS=""
  ICON_DIR=""
  ICON_CONV="󰍪"
  ICON_TOK_SUM=""
  ICON_COST=""
  ICON_RESET="⌛️"
  ICON_AC="󰚥"
  ICON_BAT="🔋"
  ICON_SYS=""

  # Premium 256-color palette mappings
  BG_READY="\033[48;5;76m"
  FG_READY_TEXT="\033[38;5;232m\033[1m"
  
  BG_THINKING="\033[48;5;214m"
  FG_THINKING_TEXT="\033[38;5;232m\033[1m"
  
  BG_WORKING="\033[48;5;37m"
  FG_WORKING_TEXT="\033[38;5;232m\033[1m"
  
  BG_TOOL="\033[48;5;135m"
  FG_TOOL_TEXT="\033[38;5;255m\033[1m"
  
  BG_UNKNOWN="\033[48;5;244m"
  FG_UNKNOWN_TEXT="\033[38;5;255m\033[1m"
  
  BG_GIT_CLEAN="\033[48;5;33m"
  FG_GIT_CLEAN_TEXT="\033[38;5;255m\033[1m"
  
  BG_GIT_DIRTY="\033[48;5;197m"
  FG_GIT_DIRTY_TEXT="\033[38;5;255m\033[1m"
  
  BG_MODEL="\033[48;5;63m"
  FG_MODEL_TEXT="\033[38;5;255m\033[1m"
  
  BG_DIR="\033[48;5;38m"
  FG_DIR_TEXT="\033[38;5;232m\033[1m"
  
  BG_META="\033[48;5;236m"
  FG_META_TEXT="\033[38;5;250m"

  # Vim editor mode colors (Styled)
  case "$VIM_MODE" in
    NORMAL)
      BG_VIM="\033[48;5;33m"
      FG_VIM="\033[38;5;255m\033[1m"
      ;;
    INSERT)
      BG_VIM="\033[48;5;76m"
      FG_VIM="\033[38;5;232m\033[1m"
      ;;
    VISUAL|VISUAL\ LINE)
      BG_VIM="\033[48;5;135m"
      FG_VIM="\033[38;5;255m\033[1m"
      ;;
    *)
      BG_VIM="\033[48;5;37m"
      FG_VIM="\033[38;5;232m\033[1m"
      ;;
  esac
fi

if [ "$SHOW_BRANCH" = "true" ]; then
  if [ -n "$VCS_BRANCH" ]; then
    VCS_TYPE="${VCS_TYPE:-git}"
  else
    GIT_DIR="${CWD:-.}"
    if [ -d "$GIT_DIR" ]; then
      git_branch=$(run_with_timeout 1 git --no-optional-locks -C "$GIT_DIR" rev-parse --abbrev-ref HEAD 2>/dev/null || echo "")
      if [ -n "$git_branch" ]; then
        VCS_BRANCH="$git_branch"
        sanitize_var VCS_BRANCH
        VCS_TYPE="git"
        git_dirty_out=$(run_with_timeout 1 git --no-optional-locks -C "$GIT_DIR" status --porcelain -uno 2>/dev/null || true)
        if [ -n "$git_dirty_out" ]; then
          VCS_DIRTY="true"
        else
          VCS_DIRTY="false"
        fi
      else
        VCS_TYPE=""
        VCS_DIRTY="false"
      fi
    else
      VCS_TYPE=""
      VCS_DIRTY="false"
    fi
  fi
fi

# ─── Dynamic CPU load & RAM diagnostics (Pure Bash, instant) ────────────────
MEM_PCT=""
LOAD_1M=""
if [ "$SHOW_SYS" = "true" ]; then
  if [ -f /proc/meminfo ]; then
    mem_total=0
    mem_avail=0
    while read -r name value unit; do
      if [ "$name" = "MemTotal:" ]; then
        mem_total=$value
      elif [ "$name" = "MemAvailable:" ]; then
        mem_avail=$value
        break
      fi
    done < /proc/meminfo
    if [ "$mem_total" -gt 0 ]; then
      MEM_PCT=$(( (mem_total - mem_avail) * 100 / mem_total ))
    fi
  fi
  if [ -f /proc/loadavg ]; then
    read -r load_1m rest < /proc/loadavg
    LOAD_1M=$load_1m
  fi
fi

# ─── Helpers for values (Pure Bash, zero subshells) ──────────────────────────
LC_NUMERIC=C printf -v PCT_FMT "%.1f" "$USED_PCT" 2>/dev/null || PCT_FMT="0.0"
PCT_INT=${USED_PCT%.*}; PCT_INT=${PCT_INT:-0}

human_format_to() {
  local _hf_out="$1"
  local _hf_num="$2"
  if [ -z "$_hf_num" ] || [ "$_hf_num" -eq 0 ] 2>/dev/null; then
    printf -v "$_hf_out" '%s' "0"
    return
  fi
  if [ "$_hf_num" -ge 999500 ] 2>/dev/null; then
    printf -v "$_hf_out" '%s.%sM' "$(( (_hf_num + 50000) / 1000000 ))" "$(( ((_hf_num + 50000) % 1000000) / 100000 ))"
  elif [ "$_hf_num" -ge 1000 ] 2>/dev/null; then
    printf -v "$_hf_out" '%s.%sK' "$(( (_hf_num + 50) / 1000 ))" "$(( ((_hf_num + 50) % 1000) / 100 ))"
  else
    printf -v "$_hf_out" '%s' "$_hf_num"
  fi
}

human_format_to INPUT_TOK_FMT "$INPUT_TOKENS"
human_format_to OUTPUT_TOK_FMT "$OUTPUT_TOKENS"
human_format_to CTX_LIMIT_FMT "$CTX_LIMIT"
human_format_to CTX_USED_FMT "$CTX_USED"
human_format_to TURN_INPUT_FMT "$TURN_INPUT_TOKENS"
human_format_to TURN_OUTPUT_FMT "$TURN_OUTPUT_TOKENS"

format_usd_to() {
  local _fu_out="$1"
  local _fu_val="$2"
  if [ -z "$_fu_val" ] || ! [[ "$_fu_val" =~ ^[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$ ]]; then
    printf -v "$_fu_out" '%s' ""
    return
  fi
  local _fu_mant="${_fu_val%%[eE]*}"
  if ! [[ "$_fu_mant" =~ [1-9] ]]; then
    printf -v "$_fu_out" '%s' ""
    return
  fi
  local _fu_exp=0
  if [[ "$_fu_val" == *[eE]* ]]; then
    local _fu_exp_raw="${_fu_val#*[eE]}"
    if [[ "$_fu_exp_raw" == -* ]]; then
      _fu_exp=$(( -10#${_fu_exp_raw#-} ))
    else
      _fu_exp=$(( 10#${_fu_exp_raw#+} ))
    fi
  fi
  local _fu_int_d="$_fu_mant"
  local _fu_frac_d=""
  if [[ "$_fu_mant" == *.* ]]; then
    _fu_int_d="${_fu_mant%%.*}"
    _fu_frac_d="${_fu_mant#*.}"
  fi
  _fu_int_d="${_fu_int_d#"${_fu_int_d%%[!0]*}"}"
  local _fu_digits="${_fu_int_d}${_fu_frac_d}"
  local _fu_dec_pos=$(( ${#_fu_int_d} + _fu_exp ))
  if [ "$_fu_dec_pos" -le -4 ]; then
    printf -v "$_fu_out" '%s' '<$0.0001'
    return
  fi
  local _fu_int_str="0"
  local _fu_frac_str=""
  if [ "$_fu_dec_pos" -le 0 ]; then
    local _fu_z_pad=""
    case "$(( -_fu_dec_pos ))" in
      1) _fu_z_pad="0" ;;
      2) _fu_z_pad="00" ;;
      3) _fu_z_pad="000" ;;
    esac
    _fu_frac_str="${_fu_z_pad}${_fu_digits}"
  elif [ "$_fu_dec_pos" -ge "${#_fu_digits}" ]; then
    local _fu_r_cnt=$(( _fu_dec_pos - ${#_fu_digits} ))
    local _fu_r_pad=""
    if [ "$_fu_r_cnt" -gt 0 ]; then
      printf -v _fu_r_pad "%0*d" "$_fu_r_cnt" 0
    fi
    _fu_int_str="${_fu_digits}${_fu_r_pad}"
    _fu_int_str="${_fu_int_str#"${_fu_int_str%%[!0]*}"}"
    printf -v "$_fu_out" '$%s.00' "${_fu_int_str:-0}"
    return
  else
    _fu_int_str="${_fu_digits:0:$_fu_dec_pos}"
    _fu_frac_str="${_fu_digits:$_fu_dec_pos}"
  fi
  _fu_int_str="${_fu_int_str#"${_fu_int_str%%[!0]*}"}"
  _fu_int_str="${_fu_int_str:-0}"
  _fu_frac_str="${_fu_frac_str}00000"

  if [ "$_fu_int_str" = "0" ] && [ "${_fu_frac_str:0:4}" = "0000" ]; then
    printf -v "$_fu_out" '%s' '<$0.0001'
    return
  fi
  if [ "$_fu_int_str" = "0" ] && [ "$(( 10#${_fu_frac_str:0:5} ))" -lt 995 ]; then
    local _fu_u4=$(( 10#${_fu_frac_str:0:4} ))
    if [ "${_fu_frac_str:4:1}" -ge 5 ]; then
      _fu_u4=$(( _fu_u4 + 1 ))
    fi
    printf -v "$_fu_out" '$0.%04d' "$_fu_u4"
    return
  fi
  local _fu_cents=$(( 10#${_fu_frac_str:0:2} ))
  if [ "${_fu_frac_str:2:1}" -ge 5 ]; then
    _fu_cents=$(( _fu_cents + 1 ))
  fi
  local _fu_dollars=$(( 10#$_fu_int_str + _fu_cents / 100 ))
  local _fu_cents_rem=$(( _fu_cents % 100 ))
  printf -v "$_fu_out" '$%d.%02d' "$_fu_dollars" "$_fu_cents_rem"
}

format_usd() {
  local _fu_res=""
  format_usd_to _fu_res "$1"
  printf '%s' "$_fu_res"
}

shorten_path_to() {
  local _sp_out="$1"
  local _sp_path="$2"
  if [ -z "$_sp_path" ]; then
    printf -v "$_sp_out" '%s' ""
    return
  fi
  _sp_path="${_sp_path/#$HOME/\~}"
  if [ "${#_sp_path}" -gt 25 ]; then
    local _sp_base="$_sp_path"
    while [ "${#_sp_base}" -gt 1 ] && [[ "$_sp_base" == */ ]]; do
      _sp_base="${_sp_base%/}"
    done
    [ "$_sp_base" != "/" ] && _sp_base="${_sp_base##*/}"
    printf -v "$_sp_out" '...%s' "$_sp_base"
  else
    printf -v "$_sp_out" '%s' "$_sp_path"
  fi
}
shorten_path_to CWD_SHORT "$CWD"

visible_len_to() {
  local _vl_out="$1"
  local _vl_str
  printf -v _vl_str '%b' "$2"
  if [[ "$_vl_str" == *"$_ESC"* ]]; then
    while [[ "$_vl_str" =~ $_ANSI_RE ]]; do
      local _vl_m="${BASH_REMATCH[0]}"
      _vl_str="${_vl_str//"$_vl_m"/}"
    done
  fi
  printf -v "$_vl_out" '%s' "${#_vl_str}"
}

# Get Tailscale and Host Info (only displayed at >= 110 cols; Tailscale IP cached 60s)
HOST_INFO=""
if [ "$SHOW_HOST" = "true" ] && [ "$COLS" -ge 110 ]; then
  HOST_NAME=""
  if [ -r /proc/sys/kernel/hostname ]; then
    IFS= read -r HOST_NAME < /proc/sys/kernel/hostname || HOST_NAME=""
  elif [ -n "${HOSTNAME:-}" ]; then
    HOST_NAME="$HOSTNAME"
  else
    HOST_NAME=$(hostname 2>/dev/null || echo "")
  fi
  TS_IP=""
  if [ ! -d /sys/class/net ] || [ -d /sys/class/net/tailscale0 ]; then
    ts_cache="${CACHE_DIR}/agy_ts_ip_${CACHE_UID}"
    ts_hit=0
    if [ -r "$ts_cache" ] && [[ "${NOW_EPOCH:-}" =~ ^[0-9]+$ ]]; then
      ts_cached=""
      IFS= read -r ts_cached < "$ts_cache" || ts_cached=""
      if [[ "$ts_cached" =~ ^([0-9.]*):([0-9]{1,18})$ ]]; then
        ts_age=$(( 10#$NOW_EPOCH - 10#${BASH_REMATCH[2]} ))
        if [ "$ts_age" -ge 0 ] && [ "$ts_age" -le 60 ]; then
          TS_IP="${BASH_REMATCH[1]}"
          ts_hit=1
        fi
      fi
    fi
    if [ "$ts_hit" -eq 0 ] && command -v ip >/dev/null 2>&1; then
      ip_out=$(ip -4 -o addr show dev tailscale0 2>/dev/null || true)
      if [[ "$ip_out" =~ inet\ ([0-9.]+) ]]; then
        TS_IP="${BASH_REMATCH[1]}"
      fi
      if [[ "${NOW_EPOCH:-}" =~ ^[0-9]+$ ]]; then
        _write_cache_atomic "$ts_cache" "${TS_IP}:${NOW_EPOCH}"$'\n'
      fi
    fi
  fi
  if [ -n "$HOST_NAME" ]; then
    if [ -n "$TS_IP" ]; then
      HOST_INFO="${HOST_NAME} (${TS_IP})"
    else
      HOST_INFO="${HOST_NAME}"
    fi
  fi
fi

# ─── Power / Battery Scanner ─────────────────────────────────────────────────
POWER_FMT=""
AC_CONNECTED=0
HAS_SYS_BATTERY=0
SYS_BAT_CAP=""

if [ "$SHOW_POWER" = "true" ]; then
  POWER_DIR="${STATUSLINE_POWER_SUPPLY_DIR:-/sys/class/power_supply}"

  if [ -d "$POWER_DIR" ]; then
    has_ac_adapter=0
    for d in "$POWER_DIR"/*; do
      [ -d "$d" ] || continue
      dev_name="${d##*/}"

      # Skip peripheral devices (mice, keyboards, controllers)
      scope=""
      [ -r "$d/scope" ] && IFS= read -r scope < "$d/scope" || true
      if [ "$scope" = "Device" ] || [[ "$dev_name" =~ ^hidpp_ ]] || [[ "$dev_name" =~ mouse ]] || [[ "$dev_name" =~ keyboard ]]; then
        continue
      fi

      psy_type=""
      [ -r "$d/type" ] && IFS= read -r psy_type < "$d/type" || true

      # Check for AC / Mains / USB chargers
      if [ "$psy_type" = "Mains" ] || [[ "$dev_name" =~ ^(AC|ACAD|ADP|Mains) ]]; then
        has_ac_adapter=1
        if [ -r "$d/online" ]; then
          online_val="0"
          IFS= read -r online_val < "$d/online" || true
          if [ "$online_val" = "1" ]; then
            AC_CONNECTED=1
          fi
        fi
      elif [ "$psy_type" = "USB" ]; then
        if [[ ! "$dev_name" =~ ucsi-source ]]; then
          if [ -r "$d/online" ]; then
            online_val="0"
            IFS= read -r online_val < "$d/online" || true
            if [ "$online_val" = "1" ]; then
              AC_CONNECTED=1
              has_ac_adapter=1
            fi
          fi
        fi
      elif [ "$psy_type" = "Battery" ] || [ "$psy_type" = "UPS" ] || [[ "$dev_name" =~ ^BAT ]]; then
        HAS_SYS_BATTERY=1
        b_status=""
        b_cap=""
        [ -r "$d/status" ] && IFS= read -r b_status < "$d/status" || true
        [ -r "$d/capacity" ] && IFS= read -r b_cap < "$d/capacity" || true
        if [ -n "$b_cap" ] && [ -z "$SYS_BAT_CAP" ]; then
          SYS_BAT_CAP="$b_cap"
        fi
        if [ "$b_status" = "Charging" ] || [ "$b_status" = "Full" ] || [ "$b_status" = "Not charging" ]; then
          AC_CONNECTED=1
        fi
      fi
    done

    # Desktop / server without system battery and without laptop AC adapter
    if [ "$HAS_SYS_BATTERY" -eq 0 ] && [ "$has_ac_adapter" -eq 0 ]; then
      AC_CONNECTED=1
    fi
  elif command -v pmset &>/dev/null; then
    cache_file="${CACHE_DIR}/agy_pmset_cache_${CACHE_UID}"
    pmset_out=""
    now="${NOW_EPOCH:-0}"
    if [ -f "$cache_file" ]; then
      cache_mtime=$(stat -c %Y "$cache_file" 2>/dev/null || stat -f %m "$cache_file" 2>/dev/null || echo 0)
      if [[ "$now" =~ ^[0-9]+$ ]] && [[ "$cache_mtime" =~ ^[0-9]+$ ]] && [ $(( 10#$now - 10#$cache_mtime )) -le 15 ]; then
        IFS= read -r -d '' pmset_out < "$cache_file" || true
      fi
    fi
    if [ -z "$pmset_out" ]; then
      pmset_out=$(pmset -g batt 2>/dev/null || echo "")
      if [ -n "$pmset_out" ]; then
        _write_cache_atomic "$cache_file" "$pmset_out"
      fi
    fi
    if [ -z "$pmset_out" ] || echo "$pmset_out" | grep -q -i "No battery"; then
      AC_CONNECTED=1
      HAS_SYS_BATTERY=0
    elif echo "$pmset_out" | grep -q "AC Power"; then
      AC_CONNECTED=1
      HAS_SYS_BATTERY=1
      SYS_BAT_CAP=$(echo "$pmset_out" | grep -o "[0-9]\{1,3\}%" | tr -d "%" | head -n 1 || echo "")
    elif echo "$pmset_out" | grep -q "Battery Power"; then
      AC_CONNECTED=0
      HAS_SYS_BATTERY=1
      SYS_BAT_CAP=$(echo "$pmset_out" | grep -o "[0-9]\{1,3\}%" | tr -d "%" | head -n 1 || echo "")
    else
      AC_CONNECTED=1
    fi
  fi
fi

# ─── Segment powerline formatter ──────────────────────────────────────────────
make_segment_to() {
  local _ms_out="$1"
  local _ms_bg="$2"
  local _ms_fg="$3"
  local _ms_text="$4"
  local _ms_next_bg="$5"

  if [ "$USE_CLASSIC_ICONS" = "true" ]; then
    printf -v "$_ms_out" '%s' "${_ms_bg}${_ms_text}${R} "
    return
  fi

  local _ms_fg_sep="${_ms_bg/48;/38;}"

  if [ -n "$_ms_next_bg" ]; then
    printf -v "$_ms_out" '%s' "${_ms_bg}${_ms_fg} ${_ms_text} ${_ms_next_bg}${_ms_fg_sep}${R}"
  else
    printf -v "$_ms_out" '%s' "${_ms_bg}${_ms_fg} ${_ms_text} \033[0m${_ms_fg_sep}${R}"
  fi
}

to_ansi_color_to() {
  local _ac_out="$1"
  case "$2" in
    75)  printf -v "$_ac_out" '%s' "${FG_BRIGHT_BLUE}" ;;
    37)  printf -v "$_ac_out" '%s' "${FG_BRIGHT_CYAN}" ;;
    135) printf -v "$_ac_out" '%s' "${FG_BRIGHT_MAGENTA}" ;;
    76)  printf -v "$_ac_out" '%s' "${FG_BRIGHT_GREEN}" ;;
    197) printf -v "$_ac_out" '%s' "${FG_BRIGHT_RED}" ;;
    214) printf -v "$_ac_out" '%s' "${FG_BRIGHT_YELLOW}" ;;
    244) printf -v "$_ac_out" '%s' "${FG_GRAY}" ;;
    *)   printf -v "$_ac_out" '%s' "" ;;
  esac
}

# ─── Rounded Pill badge formatter ─────────────────────────────────────────────
make_badge_to() {
  local _mb_out="$1"
  local _mb_icon="$2"
  local _mb_val="$3"
  local _mb_icon_color="$4"
  local _mb_bg_color="236"

  if [ "$USE_CLASSIC_ICONS" = "true" ]; then
    local _mb_ansi_c=""
    to_ansi_color_to _mb_ansi_c "$_mb_icon_color"
    if [ "$_mb_icon" = "$_mb_val" ]; then
      printf -v "$_mb_out" '%s' "${_mb_ansi_c}${_mb_val}${R}"
    else
      printf -v "$_mb_out" '%s' "${_mb_ansi_c}${_mb_icon} ${NUM_COLOR}${_mb_val}${R}"
    fi
    return
  fi

  printf -v "$_mb_out" '%s' "\033[38;5;${_mb_bg_color}m\033[48;5;${_mb_bg_color}m\033[38;5;${_mb_icon_color}m${_mb_icon} \033[38;5;255m\033[1m${_mb_val}\033[0m\033[38;5;${_mb_bg_color}m\033[0m"
}

# ─── Quota formatting ────────────────────────────────────────────────────────
format_reset_time_to() {
  local _fr_out="$1"
  local _fr_sec="$2"
  if [ -z "$_fr_sec" ] || [ "$_fr_sec" -le 0 ]; then
    printf -v "$_fr_out" '%s' ""
    return
  fi

  local _fr_days=$((_fr_sec / 86400))
  local _fr_rem=$((_fr_sec % 86400))
  local _fr_hours=$((_fr_rem / 3600))
  _fr_rem=$((_fr_rem % 3600))
  local _fr_mins=$((_fr_rem / 60))

  if [ "$_fr_days" -gt 0 ]; then
    if [ "$_fr_hours" -gt 0 ]; then
      printf -v "$_fr_out" '%sd %sh' "$_fr_days" "$_fr_hours"
    else
      printf -v "$_fr_out" '%sd' "$_fr_days"
    fi
  elif [ "$_fr_hours" -gt 0 ]; then
    if [ "$_fr_mins" -gt 0 ]; then
      printf -v "$_fr_out" '%sh %sm' "$_fr_hours" "$_fr_mins"
    else
      printf -v "$_fr_out" '%sh' "$_fr_hours"
    fi
  elif [ "$_fr_mins" -gt 0 ]; then
    printf -v "$_fr_out" '%sm' "$_fr_mins"
  else
    printf -v "$_fr_out" '%s' "<1m"
  fi
}

make_quota_bar_to() {
  local _qb_out="$1"
  local _qb_val="$2"
  local _qb_label="$3"
  local _qb_bar_color="$4"
  local _qb_reset_sec="$5"

  local _qb_reset_label=" ${ICON_RESET} "
  local _qb_sep=""
  if [ "$USE_CLASSIC_ICONS" = "true" ]; then
    _qb_sep="${FG_GRAY} · ${R}"
  else
    _qb_sep=" "
  fi

  local _qb_i
  if [ -z "$_qb_val" ] || [[ "$_qb_val" == -* ]]; then
    local _qb_bar=""
    for ((_qb_i = 0; _qb_i < QUOTA_BAR_LEN; _qb_i++)); do
      if [ "$USE_CLASSIC_ICONS" = "true" ]; then
        _qb_bar="${_qb_bar}·"
      else
        _qb_bar="${_qb_bar}░"
      fi
    done
    printf -v "$_qb_out" '%s' "${_qb_sep}${FG_BRIGHT_WHITE}${B}${_qb_label}${R} ${FG_GRAY}${_qb_bar} N/A${R}"
    return
  fi

  local _qb_val_int=${_qb_val%.*}
  _qb_val_int=${_qb_val_int:-0}

  local _qb_text_color="76"
  if [ "$_qb_val_int" -lt 20 ]; then
    _qb_text_color="197"
  elif [ "$_qb_val_int" -lt 50 ]; then
    _qb_text_color="214"
  fi

  local _qb_filled=$((_qb_val_int * QUOTA_BAR_LEN / 100))
  local _qb_remainder=$(( (_qb_val_int * QUOTA_BAR_LEN) % 100 ))

  local _qb_bar=""
  for ((_qb_i = 0; _qb_i < QUOTA_BAR_LEN; _qb_i++)); do
    if [ "$_qb_i" -lt "$_qb_filled" ]; then
      if [ "$USE_CLASSIC_ICONS" = "true" ]; then
        _qb_bar="${_qb_bar}█"
      else
        _qb_bar="${_qb_bar}\033[38;5;${_qb_bar_color}m█${R}"
      fi
    elif [ "$_qb_i" -eq "$_qb_filled" ]; then
      if [ "$USE_CLASSIC_ICONS" = "true" ]; then
        if [ "$_qb_remainder" -ge 75 ]; then _qb_bar="${_qb_bar}▓"
        elif [ "$_qb_remainder" -ge 50 ]; then _qb_bar="${_qb_bar}▒"
        elif [ "$_qb_remainder" -ge 25 ]; then _qb_bar="${_qb_bar}░"
        else                                  _qb_bar="${_qb_bar}·"
        fi
      else
        if [ "$_qb_remainder" -ge 75 ]; then
          _qb_bar="${_qb_bar}\033[38;5;${_qb_bar_color}m▓${R}${FG_GRAY}"
        elif [ "$_qb_remainder" -ge 50 ]; then
          _qb_bar="${_qb_bar}\033[38;5;${_qb_bar_color}m▒${R}${FG_GRAY}"
        elif [ "$_qb_remainder" -ge 25 ]; then
          _qb_bar="${_qb_bar}\033[38;5;${_qb_bar_color}m░${R}${FG_GRAY}"
        else
          _qb_bar="${_qb_bar}${FG_GRAY}░${R}"
        fi
      fi
    else
      if [ "$USE_CLASSIC_ICONS" = "true" ]; then
        _qb_bar="${_qb_bar}·"
      else
        _qb_bar="${_qb_bar}${FG_GRAY}░${R}"
      fi
    fi
  done

  local _qb_reset_str=""
  if [ -n "$_qb_reset_sec" ] && [ "$_qb_reset_sec" -gt 0 ]; then
    local _qb_rt=""
    format_reset_time_to _qb_rt "$_qb_reset_sec"
    _qb_reset_str="${_qb_reset_label}${_qb_rt}"
  fi

  if [ "$USE_CLASSIC_ICONS" = "true" ]; then
    local _qb_text_ansi=""
    local _qb_bar_ansi=""
    to_ansi_color_to _qb_text_ansi "$_qb_text_color"
    to_ansi_color_to _qb_bar_ansi "$_qb_bar_color"
    printf -v "$_qb_out" '%s' "${_qb_sep}${FG_BRIGHT_WHITE}${B}${_qb_label}${R} ${_qb_bar_ansi}${_qb_bar}${R} ${_qb_text_ansi}${_qb_val}%${R}${_qb_reset_str}"
  else
    local _qb_label_bg="236"
    local _qb_bar_bg="235"
    printf -v "$_qb_out" '%s' "${_qb_sep}\033[38;5;${_qb_label_bg}m\033[48;5;${_qb_label_bg}m\033[38;5;${_qb_text_color}m${_qb_label}\033[48;5;${_qb_bar_bg}m \033[0m${_qb_bar}\033[48;5;${_qb_label_bg}m \033[38;5;${_qb_text_color}m\033[1m${_qb_val}%\033[0m\033[38;5;${_qb_label_bg}m\033[0m${_qb_reset_str}"
  fi
}

# Determine active quota based on actual availability
if [ "$SHOW_QUOTA" = "true" ]; then
  IS_3P=false
  case "$MODEL_ID" in
    *[Cc][Ll][Aa][Uu][Dd][Ee]*|*[Gg][Pp][Tt]*|*[Aa][Nn][Tt][Hh][Rr][Oo][Pp][Ii][Cc]*|*[Oo][Pp][Ee][Nn][Aa][Ii]*|*[Oo]1*|*[Oo]3*|*3[Pp]*)
      IS_3P=true
      ;;
  esac

  Q_POOL=""
  if [ "$IS_3P" = true ]; then
    if { [ -n "$TP_5H" ] && [ "$TP_5H" != "-1" ]; } || { [ -n "$TP_WK" ] && [ "$TP_WK" != "-1" ]; }; then
      Q_POOL="3p"
      Q_5H="$TP_5H"
      Q_WK="$TP_WK"
      Q_5H_R="$TP_5H_RESET"
      Q_WK_R="$TP_WK_RESET"
    elif { [ -n "$GEMINI_5H" ] && [ "$GEMINI_5H" != "-1" ]; } || { [ -n "$GEMINI_WK" ] && [ "$GEMINI_WK" != "-1" ]; }; then
      Q_POOL="gemini"
      Q_5H="$GEMINI_5H"
      Q_WK="$GEMINI_WK"
      Q_5H_R="$GEMINI_5H_RESET"
      Q_WK_R="$GEMINI_WK_RESET"
    else
      Q_5H="-1"
      Q_WK="-1"
      Q_5H_R="-1"
      Q_WK_R="-1"
    fi
  else
    if { [ -n "$GEMINI_5H" ] && [ "$GEMINI_5H" != "-1" ]; } || { [ -n "$GEMINI_WK" ] && [ "$GEMINI_WK" != "-1" ]; }; then
      Q_POOL="gemini"
      Q_5H="$GEMINI_5H"
      Q_WK="$GEMINI_WK"
      Q_5H_R="$GEMINI_5H_RESET"
      Q_WK_R="$GEMINI_WK_RESET"
    elif { [ -n "$TP_5H" ] && [ "$TP_5H" != "-1" ]; } || { [ -n "$TP_WK" ] && [ "$TP_WK" != "-1" ]; }; then
      Q_POOL="3p"
      Q_5H="$TP_5H"
      Q_WK="$TP_WK"
      Q_5H_R="$TP_5H_RESET"
      Q_WK_R="$TP_WK_RESET"
    else
      Q_5H="-1"
      Q_WK="-1"
      Q_5H_R="-1"
      Q_WK_R="-1"
    fi
  fi

  if [ "${Q_5H_R:- -1}" -gt 0 ] 2>/dev/null; then
    _tick_countdown_to Q_5H_R "$Q_5H_R" "${CACHE_DIR}/agy_quota_${Q_POOL:-default}_5h_reset_${CACHE_UID}"
  fi
  if [ "${Q_WK_R:- -1}" -gt 0 ] 2>/dev/null; then
    _tick_countdown_to Q_WK_R "$Q_WK_R" "${CACHE_DIR}/agy_quota_${Q_POOL:-default}_wk_reset_${CACHE_UID}"
  fi
fi

# ─── Context Bar Formatting ──────────────────────────────────────────────────
FILLED=$((PCT_INT * BAR_LEN / 100))
REMAINDER=$(( (PCT_INT * BAR_LEN) % 100 ))

if   [ "$PCT_INT" -ge 90 ]; then FILL_COLOR="$FG_BRIGHT_RED"
elif [ "$PCT_INT" -ge 60 ]; then FILL_COLOR="$FG_BRIGHT_YELLOW"
else                              FILL_COLOR="$FG_YELLOW"
fi

if [ "$USE_CLASSIC_ICONS" = "true" ]; then
  BAR=""
  for ((i = 0; i < BAR_LEN; i++)); do
    if   [ "$i" -lt "$FILLED" ]; then
      BAR="${BAR}█"
    elif [ "$i" -eq "$FILLED" ]; then
      if   [ "$REMAINDER" -ge 75 ]; then BAR="${BAR}▓"
      elif [ "$REMAINDER" -ge 50 ]; then BAR="${BAR}▒"
      elif [ "$REMAINDER" -ge 25 ]; then BAR="${BAR}░"
      else                               BAR="${BAR}·"
      fi
    else BAR="${BAR}·"
    fi
  done
  if [ "$CTX_LIMIT" -gt 0 ] 2>/dev/null; then
    CTX_BAR="${FG_GRAY}ctx ${FILL_COLOR}${BAR} ${NUM_COLOR}${PCT_FMT}%${R} ${FG_GRAY}(${CTX_USED_FMT}/${CTX_LIMIT_FMT})${R}"
  elif [ "$CTX_USED" -gt 0 ] 2>/dev/null; then
    CTX_BAR="${FG_GRAY}ctx ${FILL_COLOR}${BAR} ${NUM_COLOR}${PCT_FMT}%${R} ${FG_GRAY}(${CTX_USED_FMT})${R}"
  else
    CTX_BAR="${FG_GRAY}ctx ${FILL_COLOR}${BAR} ${NUM_COLOR}${PCT_FMT}%${R}"
  fi
else
  # Color palette based on context size
  if [ "$PCT_INT" -ge 90 ]; then bar_c="197"; else bar_c="214"; fi
  BAR=""
  for ((i = 0; i < BAR_LEN; i++)); do
    if   [ "$i" -lt "$FILLED" ]; then
      BAR="${BAR}\033[38;5;${bar_c}m█\033[0m"
    elif [ "$i" -eq "$FILLED" ]; then
      if   [ "$REMAINDER" -ge 75 ]; then
        BAR="${BAR}\033[38;5;${bar_c}m▓\033[0m"
      elif [ "$REMAINDER" -ge 50 ]; then
        BAR="${BAR}\033[38;5;${bar_c}m▒\033[0m"
      else
        BAR="${BAR}\033[38;5;${bar_c}m░\033[0m"
      fi
    else
      BAR="${BAR}\033[38;5;236m░\033[0m"
    fi
  done

  # Pill badge for Context Bar
  label_bg="236"
  bar_bg="235"
  if [ "$CTX_LIMIT" -gt 0 ] 2>/dev/null; then
    CTX_BAR="\033[38;5;${label_bg}m\033[48;5;${label_bg}m\033[38;5;220m${ICON_CONTEXT_BAR} ctx\033[48;5;${bar_bg}m ${BAR}\033[48;5;${label_bg}m \033[38;5;220m\033[1m${PCT_FMT}%\033[22m \033[38;5;250m(${CTX_USED_FMT}/${CTX_LIMIT_FMT})\033[0m\033[38;5;${label_bg}m\033[0m"
  elif [ "$CTX_USED" -gt 0 ] 2>/dev/null; then
    CTX_BAR="\033[38;5;${label_bg}m\033[48;5;${label_bg}m\033[38;5;220m${ICON_CONTEXT_BAR} ctx\033[48;5;${bar_bg}m ${BAR}\033[48;5;${label_bg}m \033[38;5;220m\033[1m${PCT_FMT}%\033[22m \033[38;5;250m(${CTX_USED_FMT})\033[0m\033[38;5;${label_bg}m\033[0m"
  else
    CTX_BAR="\033[38;5;${label_bg}m\033[48;5;${label_bg}m\033[38;5;220m${ICON_CONTEXT_BAR} ctx\033[48;5;${bar_bg}m ${BAR}\033[48;5;${label_bg}m \033[38;5;220m\033[1m${PCT_FMT}%\033[0m\033[38;5;${label_bg}m\033[0m"
  fi
fi

# ─── Statistics & Telemetry Badges ──────────────────────────────────────────
ART_FMT=""
[ "$SHOW_ARTIFACTS" = "true" ] && make_badge_to ART_FMT "${ICON_ARTIFACTS}" "${ARTIFACTS}" "75"
if [ "$SHOW_SUBAGENTS" = "true" ] && [ "${SUBAGENTS:-0}" -gt 0 ] 2>/dev/null; then
  make_badge_to SUB_FMT "${ICON_SUBAGENTS}" "${SUBAGENTS}" "37"
else
  SUB_FMT=""
fi
BG_FMT=""
[ "$SHOW_TASKS" = "true" ] && make_badge_to BG_FMT "${ICON_TASKS}" "${BG_TASKS}" "135"

# Session Cost Badge
COST_FMT=""
if [ "$SHOW_COST" = "true" ] && [ "$COST_TOTAL" != "-1" ]; then
  cost_total_str=""
  format_usd_to cost_total_str "$COST_TOTAL"
  if [ -n "$cost_total_str" ]; then
    if [ "$COST_ESTIMATED" = "true" ]; then
      cost_label="~${cost_total_str}"
    else
      cost_label="${cost_total_str}"
    fi
    cost_sub_str=""
    format_usd_to cost_sub_str "$COST_SUBAGENT"
    if [ -n "$cost_sub_str" ]; then
      cost_label="${cost_label} | sub: ${cost_sub_str}"
    fi
    cost_dollars=0
    if [[ "$cost_total_str" == \$* ]]; then
      cost_num="${cost_total_str#\$}"
      cost_dollars="${cost_num%.*}"
    fi
    cost_color="76"
    if [ "${cost_dollars:-0}" -ge 5 ] 2>/dev/null; then
      cost_color="197"
    elif [ "${cost_dollars:-0}" -ge 1 ] 2>/dev/null; then
      cost_color="214"
    fi
    make_badge_to COST_FMT "${ICON_COST}" "${cost_label}" "$cost_color"
  fi
fi

# System Resources (RAM & Load average)
SYS_FMT=""
if [ -n "$MEM_PCT" ] && [ -n "$LOAD_1M" ]; then
  sys_color="76"
  load_int=${LOAD_1M%.*}
  load_int=${load_int:-0}
  if [ "$MEM_PCT" -ge 80 ] 2>/dev/null || [ "$load_int" -ge 8 ] 2>/dev/null; then
    sys_color="197"
  elif [ "$MEM_PCT" -ge 65 ] 2>/dev/null; then
    sys_color="214"
  fi
  make_badge_to SYS_FMT "${ICON_SYS}" "RAM:${MEM_PCT}% | ld:${LOAD_1M}" "$sys_color"
fi

# Sandbox Badge
SB_FMT=""
if [ "$SHOW_SANDBOX" = "true" ]; then
  if [ "$SANDBOX" = "true" ]; then
    if [ "$SANDBOX_NET" = "true" ]; then
      make_badge_to SB_FMT "${ICON_SANDBOX_NET}" "net-on" "76"
    else
      make_badge_to SB_FMT "${ICON_SANDBOX_NONET}" "net-off" "214"
    fi
  else
    make_badge_to SB_FMT "${ICON_SANDBOX_OFF}" "host" "244"
  fi
fi

# Power Badge
POWER_FMT=""
if [ "$SHOW_POWER" = "true" ]; then
  if [ "$AC_CONNECTED" = "1" ]; then
    make_badge_to POWER_FMT "${ICON_AC}" "AC" "76"
  elif [ "$HAS_SYS_BATTERY" = "1" ]; then
    label="BAT"
    if [ -n "$SYS_BAT_CAP" ]; then
      label="${SYS_BAT_CAP}%"
    fi
    make_badge_to POWER_FMT "${ICON_BAT}" "$label" "214"
  fi
fi

MODEL_DISP="${MODEL_NAME:-$MODEL_ID}"

# ─── Dynamic LINE1 Assembly (Powerline segments) ────────────────────────────
truncate_str_to() {
  local _ts_out="$1"
  local _ts_str="$2"
  local _ts_max="$3"
  if [ "${#_ts_str}" -gt "$_ts_max" ] && [ "$_ts_max" -gt 3 ]; then
    printf -v "$_ts_out" '%s...' "${_ts_str:0:$((_ts_max - 3))}"
  else
    printf -v "$_ts_out" '%s' "$_ts_str"
  fi
}

calc_line1_len_to() {
  local _cl_out="$1"
  local _cl_classic="$2"
  shift 2
  if [ "$#" -eq 0 ]; then
    printf -v "$_cl_out" '%s' "0"
    return
  fi
  local _cl_total=0
  local _cl_s _cl_l
  if [ "$_cl_classic" = "true" ]; then
    for _cl_s in "$@"; do
      visible_len_to _cl_l "$_cl_s"
      _cl_total=$(( _cl_total + _cl_l + 1 ))
    done
  else
    _cl_total=2
    for _cl_s in "$@"; do
      visible_len_to _cl_l "$_cl_s"
      _cl_total=$(( _cl_total + _cl_l + 3 ))
    done
  fi
  printf -v "$_cl_out" '%s' "$_cl_total"
}

ACTIVE_SEGS=()
ACTIVE_BGS=()
ACTIVE_FGS=()

# 1. State
if [ "$SHOW_STATE" = "true" ]; then
  case "$STATE" in
    idle)
      STATE_SEG="${ICON_READY} READY"
      STATE_BG="$BG_READY"
      STATE_FG="$FG_READY_TEXT"
      ;;
    thinking)
      STATE_SEG="${ICON_THINKING} THINKING"
      STATE_BG="$BG_THINKING"
      STATE_FG="$FG_THINKING_TEXT"
      ;;
    working)
      STATE_SEG="${ICON_WORKING} WORKING"
      STATE_BG="$BG_WORKING"
      STATE_FG="$FG_WORKING_TEXT"
      ;;
    tool_use)
      STATE_SEG="${ICON_TOOL} TOOL"
      STATE_BG="$BG_TOOL"
      STATE_FG="$FG_TOOL_TEXT"
      ;;
    *)
      if [ "${BASH_VERSINFO[0]:-0}" -ge 4 ]; then
        state_upper="${STATE^^}"
      else
        state_upper=$(printf '%s' "$STATE" | tr '[:lower:]' '[:upper:]')
      fi
      STATE_SEG="${ICON_STATE_UNKNOWN} ${state_upper}"
      STATE_BG="$BG_UNKNOWN"
      STATE_FG="$FG_UNKNOWN_TEXT"
      ;;
  esac
  ACTIVE_SEGS+=("$STATE_SEG")
  ACTIVE_BGS+=("$STATE_BG")
  ACTIVE_FGS+=("$STATE_FG")
fi

# 2. Vim Editor Mode (Issue #62)
if [ "$SHOW_VIM" = "true" ] && [ -n "$VIM_MODE" ]; then
  if [ "$USE_CLASSIC_ICONS" = "true" ]; then
    VIM_SEG="[${VIM_MODE}]"
    VIM_BG="$BG_VIM"
    VIM_FG=""
  else
    VIM_SEG="${VIM_MODE}"
    VIM_BG="$BG_VIM"
    VIM_FG="$FG_VIM"
  fi
  ACTIVE_SEGS+=("$VIM_SEG")
  ACTIVE_BGS+=("$VIM_BG")
  ACTIVE_FGS+=("$VIM_FG")
fi

# Determine responsive length limits based on COLS
if [ "$COLS" -lt 70 ]; then
  max_m=12; max_b=12; max_d=10
elif [ "$COLS" -lt 85 ]; then
  max_m=16; max_b=14; max_d=12
elif [ "$COLS" -lt 100 ]; then
  max_m=20; max_b=18; max_d=14
elif [ "$COLS" -lt 130 ]; then
  max_m=26; max_b=22; max_d=16
elif [ "$COLS" -lt 180 ]; then
  max_m=34; max_b=28; max_d=20
elif [ "$COLS" -lt 235 ]; then
  max_m=46; max_b=36; max_d=24
else
  max_m=70; max_b=50; max_d=30
fi

# 3. VCS Branch
if [ "$SHOW_BRANCH" = "true" ] && [ -n "$VCS_BRANCH" ]; then
  truncate_str_to b_disp "$VCS_BRANCH" "$max_b"
  [ "$VCS_DIRTY" = "true" ] && b_disp="${b_disp}*"
  ACTIVE_SEGS+=("${ICON_VCS} ${b_disp}")
  if [ "$VCS_DIRTY" = "true" ]; then
    ACTIVE_BGS+=("$BG_GIT_DIRTY")
    ACTIVE_FGS+=("$FG_GIT_DIRTY_TEXT")
  else
    ACTIVE_BGS+=("$BG_GIT_CLEAN")
    ACTIVE_FGS+=("$FG_GIT_CLEAN_TEXT")
  fi
fi

# 4. Model
if [ "$SHOW_MODEL" = "true" ] && [ -n "$MODEL_DISP" ]; then
  truncate_str_to m_disp "$MODEL_DISP" "$max_m"
  if [ "$USE_CLASSIC_ICONS" = "true" ]; then
    ACTIVE_SEGS+=("${m_disp}")
  else
    ACTIVE_SEGS+=("${ICON_MODEL} ${m_disp}")
  fi
  ACTIVE_BGS+=("$BG_MODEL")
  ACTIVE_FGS+=("$FG_MODEL_TEXT")
fi

# Clamp essential segments if they exceed COLS
l1_len=0
while [ "${#ACTIVE_SEGS[@]}" -gt 0 ]; do
  calc_line1_len_to l1_len "$USE_CLASSIC_ICONS" "${ACTIVE_SEGS[@]}"
  [ "$l1_len" -le "$COLS" ] && break
  if [ "$max_m" -gt 8 ] && [ -n "$MODEL_DISP" ] && [ "$SHOW_MODEL" = "true" ]; then
    max_m=$(( max_m - 3 ))
    truncate_str_to m_disp "$MODEL_DISP" "$max_m"
    if [ "$USE_CLASSIC_ICONS" = "true" ]; then m_seg="${m_disp}"; else m_seg="${ICON_MODEL} ${m_disp}"; fi
    for ((idx=0; idx<${#ACTIVE_SEGS[@]}; idx++)); do
      if [[ "${ACTIVE_SEGS[idx]}" =~ ${m_disp:0:4} ]]; then
        ACTIVE_SEGS[idx]="$m_seg"
        break
      fi
    done
  elif [ "$max_b" -gt 8 ] && [ -n "$VCS_BRANCH" ] && [ "$SHOW_BRANCH" = "true" ]; then
    max_b=$(( max_b - 3 ))
    truncate_str_to b_disp "$VCS_BRANCH" "$max_b"
    [ "$VCS_DIRTY" = "true" ] && b_disp="${b_disp}*"
    vcs_seg="${ICON_VCS} ${b_disp}"
    for ((idx=0; idx<${#ACTIVE_SEGS[@]}; idx++)); do
      if [[ "${ACTIVE_SEGS[idx]}" =~ ${ICON_VCS} ]]; then
        ACTIVE_SEGS[idx]="$vcs_seg"
        break
      fi
    done
  else
    break
  fi
done

# 5. Directory
if [ "$SHOW_DIR" = "true" ] && [ -n "$CWD_SHORT" ]; then
  truncate_str_to d_disp "$CWD_SHORT" "$max_d"
  d_seg="${ICON_DIR} ${d_disp}"
  calc_line1_len_to l1_len "$USE_CLASSIC_ICONS" ${ACTIVE_SEGS[@]+"${ACTIVE_SEGS[@]}"} "$d_seg"
  if [ "$l1_len" -le "$COLS" ]; then
    ACTIVE_SEGS+=("$d_seg")
    ACTIVE_BGS+=("$BG_DIR")
    ACTIVE_FGS+=("$FG_DIR_TEXT")
  fi
fi

# 6. Conversation
if [ "$SHOW_CONV" = "true" ] && [ -n "$CONV_ID" ] && [ "$COLS" -ge 80 ]; then
  conv_seg="${ICON_CONV} ${CONV_ID:0:8}"
  calc_line1_len_to l1_len "$USE_CLASSIC_ICONS" ${ACTIVE_SEGS[@]+"${ACTIVE_SEGS[@]}"} "$conv_seg"
  if [ "$l1_len" -le "$COLS" ]; then
    ACTIVE_SEGS+=("$conv_seg")
    ACTIVE_BGS+=("$BG_META")
    ACTIVE_FGS+=("$FG_META_TEXT")
  fi
fi

# 7. User Plan & Account
if [ "$SHOW_ACCOUNT" = "true" ] && { [ -n "$PLAN_TIER" ] || [ -n "$USER_EMAIL" ]; } && [ "$COLS" -ge 130 ]; then
  u_label="${PLAN_TIER}"
  if [ -n "$USER_EMAIL" ]; then
    if [ -n "$u_label" ]; then
      u_label="${u_label} (${USER_EMAIL})"
    else
      u_label="${USER_EMAIL}"
    fi
  fi
  truncate_str_to u_label "$u_label" 25
  if [ "$USE_CLASSIC_ICONS" = "true" ]; then
    u_seg="${u_label}"
  else
    u_seg="👤 ${u_label}"
  fi
  calc_line1_len_to l1_len "$USE_CLASSIC_ICONS" ${ACTIVE_SEGS[@]+"${ACTIVE_SEGS[@]}"} "$u_seg"
  if [ "$l1_len" -le "$COLS" ]; then
    ACTIVE_SEGS+=("$u_seg")
    ACTIVE_BGS+=("$BG_META")
    ACTIVE_FGS+=("$FG_META_TEXT")
  fi
fi

# 8. Host IP
if [ "$SHOW_HOST" = "true" ] && [ -n "$HOST_INFO" ] && [ "$COLS" -ge 110 ]; then
  truncate_str_to host_label "$HOST_INFO" 20
  if [ "$USE_CLASSIC_ICONS" = "true" ]; then
    host_seg="${host_label}"
  else
    host_seg="󰒋 ${host_label}"
  fi
  calc_line1_len_to l1_len "$USE_CLASSIC_ICONS" ${ACTIVE_SEGS[@]+"${ACTIVE_SEGS[@]}"} "$host_seg"
  if [ "$l1_len" -le "$COLS" ]; then
    ACTIVE_SEGS+=("$host_seg")
    ACTIVE_BGS+=("$BG_META")
    ACTIVE_FGS+=("$FG_META_TEXT")
  fi
fi

# 9. Version
if [ "$SHOW_VERSION" = "true" ] && [ -n "$CLI_VERSION" ] && [ "$COLS" -ge 120 ]; then
  truncate_str_to ver_label "v${CLI_VERSION}" 10
  calc_line1_len_to l1_len "$USE_CLASSIC_ICONS" ${ACTIVE_SEGS[@]+"${ACTIVE_SEGS[@]}"} "$ver_label"
  if [ "$l1_len" -le "$COLS" ]; then
    ACTIVE_SEGS+=("$ver_label")
    ACTIVE_BGS+=("$BG_META")
    ACTIVE_FGS+=("$FG_META_TEXT")
  fi
fi

# Safeguard: pop from end if still exceeds
while [ "${#ACTIVE_SEGS[@]}" -gt 1 ]; do
  calc_line1_len_to l1_len "$USE_CLASSIC_ICONS" "${ACTIVE_SEGS[@]}"
  [ "$l1_len" -le "$COLS" ] && break
  last_idx=$(( ${#ACTIVE_SEGS[@]} - 1 ))
  unset "ACTIVE_SEGS[last_idx]"
  unset "ACTIVE_BGS[last_idx]"
  unset "ACTIVE_FGS[last_idx]"
  ACTIVE_SEGS=("${ACTIVE_SEGS[@]}")
  ACTIVE_BGS=("${ACTIVE_BGS[@]}")
  ACTIVE_FGS=("${ACTIVE_FGS[@]}")
done

# Assemble LINE1 with powerline transitions
LINE1=""
num_segs=${#ACTIVE_SEGS[@]}
for ((i = 0; i < num_segs; i++)); do
  next_bg=""
  if [ "$((i + 1))" -lt "$num_segs" ]; then
    next_bg="${ACTIVE_BGS[i+1]}"
  fi
  make_segment_to seg_str "${ACTIVE_BGS[i]}" "${ACTIVE_FGS[i]}" "${ACTIVE_SEGS[i]}" "$next_bg"
  LINE1="${LINE1}${seg_str}"
done

# ─── Smart Dynamic Line-Packing Engine ───────────────────────────────────────
# Collect all active telemetry badges into an ordered array
BADGE_LIST=()

# 1. Context Usage Bar
if [ "$SHOW_CONTEXT_USAGE" = "true" ]; then
  [ -n "$CTX_BAR" ] && BADGE_LIST+=("$CTX_BAR")
fi

# 2. Token Details Badge
if [ "$SHOW_TOKENS_USAGE" = "true" ] && [ "$CTX_USED" -gt 0 ] 2>/dev/null; then
  turn_str=""
  if [ "$TURN_INPUT_TOKENS" -gt 0 ] || [ "$TURN_OUTPUT_TOKENS" -gt 0 ]; then
    turn_str=" | turn: +${TURN_INPUT_FMT}/${TURN_OUTPUT_FMT}"
  fi
  if [ "$USE_CLASSIC_ICONS" = "true" ]; then
    BADGE_LIST+=("(total: ${INPUT_TOK_FMT}/${OUTPUT_TOK_FMT}${turn_str})")
  else
    make_badge_to tok_badge "${ICON_TOK_SUM}" "total: ${INPUT_TOK_FMT}/${OUTPUT_TOK_FMT}${turn_str}" "220"
    BADGE_LIST+=("$tok_badge")
  fi
fi

# 3. Session Cost
if [ "$SHOW_COST" = "true" ]; then
  [ -n "$COST_FMT" ] && BADGE_LIST+=("$COST_FMT")
fi

# 4. System Resources (RAM & Load)
if [ "$SHOW_SYS" = "true" ]; then
  [ -n "$SYS_FMT" ] && BADGE_LIST+=("$SYS_FMT")
fi

# 5. Artifacts Counter
if [ "$SHOW_ARTIFACTS" = "true" ]; then
  [ -n "$ART_FMT" ] && BADGE_LIST+=("$ART_FMT")
fi

# 6. Subagents Counter
if [ "$SHOW_SUBAGENTS" = "true" ]; then
  [ -n "$SUB_FMT" ] && BADGE_LIST+=("$SUB_FMT")
fi

# 7. Background Tasks Counter
if [ "$SHOW_TASKS" = "true" ]; then
  [ -n "$BG_FMT" ] && BADGE_LIST+=("$BG_FMT")
fi

# 8. Sandbox Status
if [ "$SHOW_SANDBOX" = "true" ]; then
  [ -n "$SB_FMT" ] && BADGE_LIST+=("$SB_FMT")
fi

# 9. Quotas
if [ "$SHOW_QUOTA" = "true" ]; then
  if { [ -n "$Q_5H" ] && [ "$Q_5H" != "-1" ]; }; then
    make_quota_bar_to qb_5h "$Q_5H" "5H" "37" "$Q_5H_R"
    BADGE_LIST+=("$qb_5h")
  fi
  if { [ -n "$Q_WK" ] && [ "$Q_WK" != "-1" ]; }; then
    make_quota_bar_to qb_wk "$Q_WK" "7D" "135" "$Q_WK_R"
    BADGE_LIST+=("$qb_wk")
  fi
fi

# 10. Power Status
if [ "$SHOW_POWER" = "true" ]; then
  [ -n "$POWER_FMT" ] && BADGE_LIST+=("$POWER_FMT")
fi

# Greedy Line-Packing Routine
PACKED_LINES=()
curr_line=""
# Classic mode lacks box-drawing borders (╭─, ├─, ╰─), so it uses full terminal width
if [ "$USE_CLASSIC_ICONS" = "true" ]; then
  max_vis=$(( COLS - 1 ))
else
  max_vis=$(( COLS - 4 ))
fi
if [ "$max_vis" -lt 40 ]; then max_vis=40; fi

if [ "${#BADGE_LIST[@]}" -gt 0 ]; then
  for badge in "${BADGE_LIST[@]}"; do
    [ -z "$badge" ] && continue
    visible_len_to b_vis "$badge"

    if [ -z "$curr_line" ]; then
      curr_line="$badge"
      curr_vis=$b_vis
    elif [ $(( curr_vis + 2 + b_vis )) -le "$max_vis" ]; then
      curr_line="${curr_line}  ${badge}"
      curr_vis=$(( curr_vis + 2 + b_vis ))
    else
      PACKED_LINES+=("$curr_line")
      curr_line="$badge"
      curr_vis=$b_vis
    fi
  done
fi
[ -n "$curr_line" ] && PACKED_LINES+=("$curr_line")

# Output rendering with dynamic box borders
total_packed=${#PACKED_LINES[@]}

if [ "$USE_CLASSIC_ICONS" = "true" ]; then
  if [ -n "$LINE1" ]; then
    echo -e "${LINE1}"
  fi
  if [ "$total_packed" -gt 0 ]; then
    for pline in "${PACKED_LINES[@]}"; do
      echo -e "${pline}"
    done
  fi
else
  if [ -n "$LINE1" ]; then
    echo -e "${FG_GRAY}╭─${R}${LINE1}"
    for ((i = 0; i < total_packed; i++)); do
      if [ "$((i + 1))" -eq "$total_packed" ]; then
        echo -e "${FG_GRAY}╰─${R}${PACKED_LINES[i]}"
      else
        echo -e "${FG_GRAY}├─${R}${PACKED_LINES[i]}"
      fi
    done
  else
    for ((i = 0; i < total_packed; i++)); do
      if [ "$i" -eq 0 ]; then
        echo -e "${FG_GRAY}╭─${R}${PACKED_LINES[i]}"
      elif [ "$((i + 1))" -eq "$total_packed" ]; then
        echo -e "${FG_GRAY}╰─${R}${PACKED_LINES[i]}"
      else
        echo -e "${FG_GRAY}├─${R}${PACKED_LINES[i]}"
      fi
    done
  fi
fi
