#!/usr/bin/env bash
# tests/test_bash_renderer.sh - Comprehensive test suite for statusline.sh

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
STATUSLINE="${REPO_ROOT}/statusline.sh"
FIXTURES="${SCRIPT_DIR}/fixtures"
# Keep live Git branch data out of fixtures so it cannot change layout assertions.
TEST_WORKDIR="$(mktemp -d)"
TEST_CACHE_DIR="$(mktemp -d)"
export STATUSLINE_CACHE_DIR="$TEST_CACHE_DIR"
cd "$TEST_WORKDIR" || exit 1

PASSED=0
FAILED=0

assert_contains() {
  local output="$1"
  local expected="$2"
  local desc="$3"
  if grep -qF -- "$expected" <<< "$output"; then
    echo "  [PASS] ${desc}"
    PASSED=$((PASSED + 1))
  else
    echo "  [FAIL] ${desc}"
    echo "         Expected to contain: '$expected'"
    echo "         Actual output: '$output'"
    FAILED=$((FAILED + 1))
  fi
}

assert_not_contains() {
  local output="$1"
  local unexpected="$2"
  local desc="$3"
  if ! grep -qF -- "$unexpected" <<< "$output"; then
    echo "  [PASS] ${desc}"
    PASSED=$((PASSED + 1))
  else
    echo "  [FAIL] ${desc} (unexpectedly contained: '$unexpected')"
    FAILED=$((FAILED + 1))
  fi
}

assert_exit_code() {
  local code="$1"
  local expected="$2"
  local desc="$3"
  if [ "$code" -eq "$expected" ]; then
    echo "  [PASS] ${desc} (exit ${code})"
    PASSED=$((PASSED + 1))
  else
    echo "  [FAIL] ${desc} (expected ${expected}, got ${code})"
    FAILED=$((FAILED + 1))
  fi
}

strip_ansi() {
  sed -E 's/\[[0-9;]*[a-zA-Z]//g' | tr -d ''
}

echo "============================================================"
echo " Running Bash Statusline Renderer Tests (statusline.sh)"
echo "============================================================"

# Test 1: Empty Stdin Resiliency
echo "--- Testing Stdin Resiliency ---"
out=$(printf "" | bash "$STATUSLINE" 2>&1)
res=$?
assert_exit_code "$res" 0 "Empty stdin does not crash"

# A CLI may start the statusline before its payload is ready. Keep the reader
# bounded, but allow normal process scheduling and pipe startup to complete.
delayed_out=$({ sleep 0.4; cat "${FIXTURES}/context_window_calc.json"; } | bash "$STATUSLINE" --classic 2>&1 || true)
delayed_plain=$(echo "$delayed_out" | strip_ansi)
assert_contains "$delayed_plain" "14.2%" "Payload arriving after 400ms is still rendered"

# Test 2: CLI Flags
echo "--- Testing CLI Flags ---"
ver_out=$(bash "$STATUSLINE" --version 2>&1)
assert_contains "$ver_out" "0.3.6" "Version flag reports 0.3.6"
assert_not_contains "$ver_out" "0.3.5" "Version flag does not contain stale 0.3.5"
assert_not_contains "$ver_out" "0.3.4" "Version flag does not contain stale 0.3.4"
assert_not_contains "$ver_out" "0.3.3" "Version flag does not contain stale 0.3.3"
assert_not_contains "$ver_out" "0.3.2" "Version flag does not contain stale 0.3.2"
assert_not_contains "$ver_out" "0.3.1" "Version flag does not contain stale 0.3.1"
assert_not_contains "$ver_out" "0.3.0" "Version flag does not contain stale 0.3.0"
assert_not_contains "$ver_out" "0.2.6" "Version flag does not contain stale 0.2.6"
assert_not_contains "$ver_out" "0.2.5" "Version flag does not contain stale 0.2.5"
assert_not_contains "$ver_out" "0.2.4" "Version flag does not contain stale 0.2.4"
assert_not_contains "$ver_out" "0.2.2" "Version flag does not contain stale 0.2.2"
legend_out=$(bash "$STATUSLINE" --legend 2>&1)
assert_contains "$legend_out" "0.3.6" "Legend flag reports 0.3.6"
assert_contains "$legend_out" "State: UNKNOWN" "Legend includes unknown state"
assert_contains "$legend_out" "Host Diagnostics" "Legend includes Host Diagnostics"
assert_contains "$legend_out" "CLI Version" "Legend includes CLI Version"
assert_contains "$legend_out" "Vim" "Legend mentions Vim mode"
assert_contains "$legend_out" "Session Cost" "Legend mentions Session Cost"

# Test 3: Context Window Metric Extraction & Calculation
echo "--- Testing Context Window Token Metrics ---"
ctx_calc_out=$(cat "${FIXTURES}/context_window_calc.json" | bash "$STATUSLINE" --classic 2>&1 || true)
ctx_calc_plain=$(echo "$ctx_calc_out" | strip_ansi)
assert_contains "$ctx_calc_plain" "14.2%" "Context used percentage ~14.2%"
assert_contains "$ctx_calc_plain" "1.0M" "Context limit ~1.0M (1048576)"
assert_contains "$ctx_calc_plain" "149.3K" "CTX_USED displays 149.3K (88244 + 61074)"

ctx_exp_out=$(cat "${FIXTURES}/context_window_explicit.json" | bash "$STATUSLINE" --classic 2>&1 || true)
ctx_exp_plain=$(echo "$ctx_exp_out" | strip_ansi)
assert_contains "$ctx_exp_plain" "149.3K" "Context explicit total_tokens displays 149.3K"

# Multi-turn session context token harmony: cumulative session output must not distort active context
multi_turn_payload='{"agent_state":"idle","terminal_width":120,"context_window":{"total_input_tokens":240123,"total_output_tokens":272777,"context_window_size":1048576,"used_percentage":22.9}}'
multi_turn_plain=$(printf '%s' "$multi_turn_payload" | bash "$STATUSLINE" --classic 2>&1 | strip_ansi || true)
assert_contains "$multi_turn_plain" "22.9%" "Multi-turn context percentage ~22.9%"
assert_contains "$multi_turn_plain" "240.1K/1.0M" "Multi-turn context used displays 240.1K/1.0M without cumulative output distortion"

# Test 3b: Session Cost Telemetry Extraction & Formatting
echo "--- Testing Session Cost Telemetry ---"
cost_exact_payload='{"agent_state":"idle","terminal_width":150,"cost":{"total_usd":0.4213,"subagent_usd":0.125,"estimated":false}}'
cost_exact_plain=$(printf '%s' "$cost_exact_payload" | bash "$STATUSLINE" --classic 2>&1 | strip_ansi || true)
assert_contains "$cost_exact_plain" "cost \$0.42 | sub: \$0.13" "Exact session and subagent cost formatted in classic mode"
assert_not_contains "$cost_exact_plain" "~\$0.42" "Non-estimated cost does not include ~ prefix"

cost_est_payload='{"agent_state":"idle","terminal_width":150,"cost":{"total_usd":1.5,"subagent_usd":0,"estimated":true}}'
cost_est_plain=$(printf '%s' "$cost_est_payload" | bash "$STATUSLINE" 2>&1 | strip_ansi || true)
assert_contains "$cost_est_plain" "~\$1.50" "Estimated cost includes ~ prefix and 2 decimal places"
assert_not_contains "$cost_est_plain" "sub:" "Zero subagent cost omits subagent breakdown"

cost_subcent_payload='{"agent_state":"idle","terminal_width":150,"cost":{"total_usd":0.0042,"estimated":false}}'
cost_subcent_plain=$(printf '%s' "$cost_subcent_payload" | bash "$STATUSLINE" --classic 2>&1 | strip_ansi || true)
assert_contains "$cost_subcent_plain" "cost \$0.0042" "Sub-cent cost displays 4 decimal places"

cost_round_once_payload='{"agent_state":"idle","terminal_width":150,"cost":{"total_usd":0.0149999,"subagent_usd":0.0042499,"estimated":false}}'
cost_round_once_plain=$(printf '%s' "$cost_round_once_payload" | bash "$STATUSLINE" --classic 2>&1 | strip_ansi || true)
assert_contains "$cost_round_once_plain" "cost \$0.01 | sub: \$0.0042" "Single-step rounding avoids double-rounding on 0.0149999 and 0.0042499"

cost_micro_edge_payload='{"agent_state":"idle","terminal_width":150,"cost":{"total_usd":0.0000999,"estimated":false}}'
cost_micro_edge_plain=$(printf '%s' "$cost_micro_edge_payload" | bash "$STATUSLINE" --classic 2>&1 | strip_ansi || true)
assert_contains "$cost_micro_edge_plain" "cost <\$0.0001" "Single-step threshold keeps 0.0000999 below \$0.0001"

cost_tiny_payload='{"agent_state":"idle","terminal_width":150,"cost":{"total_usd":3e-5,"estimated":true}}'
cost_tiny_plain=$(printf '%s' "$cost_tiny_payload" | bash "$STATUSLINE" --classic 2>&1 | strip_ansi || true)
assert_contains "$cost_tiny_plain" "cost ~<\$0.0001" "Scientific-notation micro-cost displays ~<\$0.0001"

cost_fallback_payload='{"agent_state":"idle","terminal_width":150,"cost":{"total_cost_usd":0.75}}'
cost_fallback_plain=$(printf '%s' "$cost_fallback_payload" | bash "$STATUSLINE" --classic 2>&1 | strip_ansi || true)
assert_contains "$cost_fallback_plain" "cost \$0.75" "Fallback total_cost_usd field is supported"

cost_zero_payload='{"agent_state":"idle","terminal_width":150,"cost":{"total_usd":0,"subagent_usd":0,"estimated":false}}'
cost_zero_plain=$(printf '%s' "$cost_zero_payload" | bash "$STATUSLINE" --classic 2>&1 | strip_ansi || true)
assert_not_contains "$cost_zero_plain" 'cost ' "Zero total_usd omits cost badge"

cost_malformed_payload='{"agent_state":"working","terminal_width":150,"cost":"malformed"}'
cost_malformed_plain=$(printf '%s' "$cost_malformed_payload" | bash "$STATUSLINE" --classic 2>&1 | strip_ansi || true)
assert_contains "$cost_malformed_plain" 'WORKING' "Malformed non-object cost preserves remaining payload fields"
assert_not_contains "$cost_malformed_plain" 'cost ' "Malformed cost omits cost badge"


# Test 4: Model-aware Quota Resolution
echo "--- Testing Model-Aware Quota Selection ---"
claude_out=$(cat "${FIXTURES}/quota_both_claude_model.json" | bash "$STATUSLINE" --classic 2>&1 || true)
claude_plain=$(echo "$claude_out" | strip_ansi)
assert_contains "$claude_plain" "40%" "Claude model prefers 3P quota (40% vs 85%)"

gpt_out=$(cat "${FIXTURES}/quota_both_gpt_model.json" | bash "$STATUSLINE" --classic 2>&1 || true)
gpt_plain=$(echo "$gpt_out" | strip_ansi)
assert_contains "$gpt_plain" "40%" "GPT model prefers 3P quota (40% vs 85%)"

gemini_out=$(cat "${FIXTURES}/quota_both_gemini_model.json" | bash "$STATUSLINE" --classic 2>&1 || true)
gemini_plain=$(echo "$gemini_out" | strip_ansi)
assert_contains "$gemini_plain" "85%" "Gemini model prefers Gemini quota (85% vs 40%)"

# Test 5: Issue #62 Vim Mode Rendering
echo "--- Testing Vim Mode Integration (#62) ---"
for mode_pair in "vim_normal.json:NORMAL" "vim_insert.json:INSERT" "vim_visual.json:VISUAL" "vim_visual_line.json:VISUAL LINE" "vim_unknown.json:CUSTOM_MODE"; do
  fix="${mode_pair%%:*}"
  expected_mode="${mode_pair##*:}"
  v_out=$(cat "${FIXTURES}/${fix}" | bash "$STATUSLINE" --classic 2>&1 || true)
  v_plain=$(echo "$v_out" | strip_ansi)
  assert_contains "$v_plain" "$expected_mode" "Vim mode $expected_mode rendered"
done

# Absent vim object -> no vim indicator
min_out=$(cat "${FIXTURES}/minimal_payload.json" | bash "$STATUSLINE" --classic 2>&1 || true)
min_plain=$(echo "$min_out" | strip_ansi)
assert_not_contains "$min_plain" "NORMAL" "Absent vim object does not display NORMAL"
assert_not_contains "$min_plain" "INSERT" "Absent vim object does not display INSERT"

# Test 6: Terminal Width Boundaries & Line-Packing Engine
echo "--- Testing Terminal Width Packing (Zero Wrapping) ---"
TEST_WIDTHS=(60 80 89 100 120 130 150 179 180 200 234 235 237 255)
overflow_count=0
for w in "${TEST_WIDTHS[@]}"; do
  for fixture in "full_payload.json" "long_values.json"; do
    for mode in "" "--classic"; do
      out=$(cat "${FIXTURES}/${fixture}" | COLUMNS="$w" bash "$STATUSLINE" $mode 2>&1 || true)
      while IFS= read -r line; do
        [ -z "$line" ] && continue
        plain=$(printf "%s" "$line" | strip_ansi)
        len=${#plain}
        if [ "$len" -gt "$w" ]; then
          echo "  [FAIL] Overflow at width ${w} with ${fixture} (${mode}): visible length ${len} > ${w}"
          echo "         Line: $plain"
          overflow_count=$((overflow_count + 1))
        fi
      done <<< "$out"
    done
  done
done
if [ "$overflow_count" -eq 0 ]; then
  echo "  [PASS] All output lines strictly <= COLUMNS across tested widths (60 to 255)"
  PASSED=$((PASSED + 1))
else
  FAILED=$((FAILED + 1))
fi

# Test 7: Power Supply & Battery Detection (Issue #70)
echo "--- Testing Power Supply & Battery Detection ---"
MOCK_PSY=$(mktemp -d)

# 7a: Laptop on AC charging
mkdir -p "$MOCK_PSY/s1/AC" "$MOCK_PSY/s1/BAT0"
echo "Mains" > "$MOCK_PSY/s1/AC/type"; echo "1" > "$MOCK_PSY/s1/AC/online"
echo "Battery" > "$MOCK_PSY/s1/BAT0/type"; echo "Charging" > "$MOCK_PSY/s1/BAT0/status"; echo "45" > "$MOCK_PSY/s1/BAT0/capacity"
p_out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" bash "$STATUSLINE" 2>&1 || true)
assert_contains "$p_out" "AC" "Laptop on AC charging renders AC badge"
assert_not_contains "$p_out" "BAT" "Laptop on AC charging does not render BAT"

# 7b: Laptop on AC threshold (Not charging)
mkdir -p "$MOCK_PSY/s2/AC" "$MOCK_PSY/s2/BAT0"
echo "Mains" > "$MOCK_PSY/s2/AC/type"; echo "1" > "$MOCK_PSY/s2/AC/online"
echo "Battery" > "$MOCK_PSY/s2/BAT0/type"; echo "Not charging" > "$MOCK_PSY/s2/BAT0/status"; echo "80" > "$MOCK_PSY/s2/BAT0/capacity"
p_out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s2" bash "$STATUSLINE" 2>&1 || true)
assert_contains "$p_out" "AC" "Laptop on AC threshold (Not charging) renders AC badge"

# 7c: Laptop on Battery discharging with capacity
mkdir -p "$MOCK_PSY/s3/AC" "$MOCK_PSY/s3/BAT0"
echo "Mains" > "$MOCK_PSY/s3/AC/type"; echo "0" > "$MOCK_PSY/s3/AC/online"
echo "Battery" > "$MOCK_PSY/s3/BAT0/type"; echo "Discharging" > "$MOCK_PSY/s3/BAT0/status"; echo "65" > "$MOCK_PSY/s3/BAT0/capacity"
p_out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s3" bash "$STATUSLINE" 2>&1 || true)
assert_contains "$p_out" "65%" "Laptop on battery discharging renders 65%"
assert_contains "$p_out" "🔋" "Laptop on battery discharging renders battery icon"

# 7d: Laptop on AC with peripheral mouse (hidpp_battery_0 scope: Device online: 0)
mkdir -p "$MOCK_PSY/s4/AC" "$MOCK_PSY/s4/BAT0" "$MOCK_PSY/s4/hidpp_battery_0"
echo "Mains" > "$MOCK_PSY/s4/AC/type"; echo "1" > "$MOCK_PSY/s4/AC/online"
echo "Battery" > "$MOCK_PSY/s4/BAT0/type"; echo "Charging" > "$MOCK_PSY/s4/BAT0/status"; echo "90" > "$MOCK_PSY/s4/BAT0/capacity"
echo "Battery" > "$MOCK_PSY/s4/hidpp_battery_0/type"; echo "Device" > "$MOCK_PSY/s4/hidpp_battery_0/scope"; echo "0" > "$MOCK_PSY/s4/hidpp_battery_0/online"
p_out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s4" bash "$STATUSLINE" 2>&1 || true)
assert_contains "$p_out" "AC" "Peripheral mouse with online: 0 does not mask AC power"
assert_not_contains "$p_out" "BAT" "Peripheral mouse does not cause BAT badge when AC connected"

# 7e: Desktop workstation with only peripheral devices (scope: Device)
mkdir -p "$MOCK_PSY/s5/hidpp_battery_0" "$MOCK_PSY/s5/ucsi-source-psy"
echo "Battery" > "$MOCK_PSY/s5/hidpp_battery_0/type"; echo "Device" > "$MOCK_PSY/s5/hidpp_battery_0/scope"; echo "0" > "$MOCK_PSY/s5/hidpp_battery_0/online"
echo "USB" > "$MOCK_PSY/s5/ucsi-source-psy/type"; echo "Device" > "$MOCK_PSY/s5/ucsi-source-psy/scope"; echo "0" > "$MOCK_PSY/s5/ucsi-source-psy/online"
p_out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s5" bash "$STATUSLINE" 2>&1 || true)
assert_contains "$p_out" "AC" "Desktop workstation with peripherals renders AC power"
assert_not_contains "$p_out" "BAT" "Desktop workstation does not render BAT"

# 7f: Classic mode AC formatting (single AC, not AC AC)
c_out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" bash "$STATUSLINE" --classic 2>&1 || true)
c_plain=$(echo "$c_out" | strip_ansi)
assert_contains "$c_plain" "AC" "Classic mode renders AC"
assert_not_contains "$c_plain" "AC AC" "Classic mode does not duplicate AC AC"

# Test 8: Telemetry Customization & Suppression Flags
echo "--- Testing Telemetry Customization & Suppression Flags ---"

# Baseline run with full payload at 200 cols (all fields active)
base_out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=200 bash "$STATUSLINE" 2>&1 || true)
base_plain=$(echo "$base_out" | strip_ansi)
base_classic=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=200 bash "$STATUSLINE" --classic 2>&1 || true)
base_classic_plain=$(echo "$base_classic" | strip_ansi)

# Verify baseline contains expected indicators
assert_contains "$base_plain" "WORKING" "Baseline contains state WORKING"
assert_contains "$base_plain" "NORMAL" "Baseline contains vim mode NORMAL"
assert_contains "$base_plain" "qa/test-fixtures" "Baseline contains branch"
assert_contains "$base_plain" "Gemini 2.0 Flash" "Baseline contains model"
assert_contains "$base_plain" "qa-fixtures" "Baseline contains dir"
assert_contains "$base_plain" "62e3d023" "Baseline contains conversation ID"
assert_contains "$base_plain" "rekvizitor" "Baseline contains user account"
assert_contains "$base_plain" "v0.2.4" "Baseline contains version"
assert_contains "$base_plain" "14.2%" "Baseline contains context bar percentage"
assert_contains "$base_plain" "88.2K/61.1K" "Baseline contains token sum"
assert_contains "$base_plain" "\$0.42 | sub: \$0.13" "Baseline contains session and subagent cost"
if [ -f /proc/meminfo ]; then
  assert_contains "$base_plain" "RAM:" "Baseline contains sys RAM"
fi
assert_contains "$base_plain" "net-on" "Baseline contains sandbox status"
assert_contains "$base_plain" "5H" "Baseline contains quota 5H"
assert_contains "$base_plain" "7D" "Baseline contains quota 7D"
assert_contains "$base_plain" "AC" "Baseline contains power AC"
assert_contains "$base_classic_plain" "cost \$0.42 | sub: \$0.13" "Baseline classic contains cost badge"
assert_contains "$base_classic_plain" "artifacts 3" "Baseline classic contains artifacts"
assert_contains "$base_classic_plain" "subagents 2" "Baseline classic contains subagents"
assert_contains "$base_classic_plain" "tasks 2" "Baseline classic contains tasks"

# 8a: Header Segments Individual Suppression
# --no-state
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-state 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "WORKING" "--no-state suppresses agent state"

# --no-vim and alias --no-vim-mode
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-vim 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "NORMAL" "--no-vim suppresses vim mode"
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-vim-mode 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "NORMAL" "--no-vim-mode suppresses vim mode"

# --no-branch and alias --no-git
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-branch 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "qa/test-fixtures" "--no-branch suppresses VCS branch"
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-git 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "qa/test-fixtures" "--no-git suppresses VCS branch"

# --no-model
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-model 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "Gemini 2.0 Flash" "--no-model suppresses active model"

# --no-dir and alias --no-cwd
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-dir 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "qa-fixtures" "--no-dir suppresses working directory"
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-cwd 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "qa-fixtures" "--no-cwd suppresses working directory"

# --no-conv and alias --no-conversation
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-conv 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "62e3d023" "--no-conv suppresses conversation prefix"
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-conversation 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "62e3d023" "--no-conversation suppresses conversation prefix"

# --no-account and aliases --no-user, --no-plan
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-account 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "rekvizitor" "--no-account suppresses user account info"
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-user 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "rekvizitor" "--no-user suppresses user account info"
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-plan 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "rekvizitor" "--no-plan suppresses user account info"

# --no-host
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-host 2>&1 || true)
assert_not_contains "$out" "󰒋" "--no-host suppresses host indicator"

# --no-version
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-version 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "v0.2.4" "--no-version suppresses version badge"

# 8b: Pill Badges Individual Suppression
# --no-context-usage and alias --no-context
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-context-usage 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "14.2%" "--no-context-usage suppresses context bar"
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-context 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "14.2%" "--no-context suppresses context bar"

# --no-tokens-usage and alias --no-tokens
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-tokens-usage 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "88.2K/61.1K" "--no-tokens-usage suppresses token usage badge"
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-tokens 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "88.2K/61.1K" "--no-tokens suppresses token usage badge"

# --no-cost
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-cost 2>&1)
res=$?
assert_exit_code "$res" 0 "--no-cost flag runs safely"
assert_not_contains "$(echo "$out" | strip_ansi)" "\$0.42" "--no-cost suppresses cost badge"
out_classic=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --classic --no-cost 2>&1 || true)
assert_not_contains "$(echo "$out_classic" | strip_ansi)" "cost \$0.42" "--no-cost suppresses classic cost badge"

# --no-sys and aliases --no-system, --no-resources
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-sys 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "RAM:" "--no-sys suppresses CPU/RAM badge"
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-system 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "RAM:" "--no-system suppresses CPU/RAM badge"
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-resources 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "RAM:" "--no-resources suppresses CPU/RAM badge"

# --no-artifacts
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --classic --no-artifacts 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "artifacts" "--no-artifacts suppresses artifacts badge"

# --no-subagents
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --classic --no-subagents 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "subagents" "--no-subagents suppresses subagents badge"

# --no-tasks
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --classic --no-tasks 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "tasks" "--no-tasks suppresses tasks badge"

# --no-sandbox
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-sandbox 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "net-on" "--no-sandbox suppresses sandbox badge"

# --no-quota
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-quota 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "5H" "--no-quota suppresses 5H quota bar"
assert_not_contains "$(echo "$out" | strip_ansi)" "7D" "--no-quota suppresses 7D quota bar"

# --no-power
out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-power 2>&1 || true)
assert_not_contains "$(echo "$out" | strip_ansi)" "AC" "--no-power suppresses AC power badge"

# 8c: Combinations & Presets
# Privacy mode preset: hides git branch, cwd, conversation, user account, host
priv_out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-git --no-cwd --no-conv --no-account --no-host 2>&1 || true)
priv_plain=$(echo "$priv_out" | strip_ansi)
assert_not_contains "$priv_plain" "qa/test-fixtures" "Privacy mode hides git branch"
assert_not_contains "$priv_plain" "qa-fixtures" "Privacy mode hides current directory"
assert_not_contains "$priv_plain" "62e3d023" "Privacy mode hides conversation ID"
assert_not_contains "$priv_plain" "rekvizitor" "Privacy mode hides user account"
assert_contains "$priv_plain" "WORKING" "Privacy mode preserves agent state"
assert_contains "$priv_plain" "Gemini 2.0 Flash" "Privacy mode preserves active model"
assert_contains "$priv_plain" "14.2%" "Privacy mode preserves context metrics"

# Minimalist preset: hides heavy telemetry badges and Line 1 metadata
min_out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --no-dir --no-conv --no-account --no-host --no-version --no-tokens --no-sys --no-artifacts --no-subagents --no-tasks --no-sandbox --no-quota --no-power 2>&1 || true)
min_plain=$(echo "$min_out" | strip_ansi)
assert_contains "$min_plain" "WORKING" "Minimalist preset preserves state"
assert_contains "$min_plain" "Gemini 2.0 Flash" "Minimalist preset preserves model"
assert_contains "$min_plain" "14.2%" "Minimalist preset preserves context bar"
assert_not_contains "$min_plain" "RAM:" "Minimalist preset suppresses sys metrics"
assert_not_contains "$min_plain" "5H" "Minimalist preset suppresses quota"
assert_not_contains "$min_plain" "AC" "Minimalist preset suppresses power"

# Test 9: Header Collapse & Full Suppression
echo "--- Testing Header Collapse & Full Suppression ---"

# 9a: Header Collapse: Passing all Line 1 suppression flags omits Line 1 and renders first badge row with '╭─'
all_l1_flags="--no-state --no-vim --no-branch --no-model --no-dir --no-conv --no-account --no-host --no-version"
hc_out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" $all_l1_flags 2>&1 || true)
hc_first_line=$(echo "$hc_out" | head -n 1)

assert_not_contains "$hc_out" "WORKING" "Header Collapse omits state"
assert_not_contains "$hc_out" "NORMAL" "Header Collapse omits vim mode"
assert_not_contains "$hc_out" "qa/test-fixtures" "Header Collapse omits branch"
assert_not_contains "$hc_out" "Gemini 2.0 Flash" "Header Collapse omits model"
assert_contains "$hc_first_line" "╭─" "Header Collapse starts first badge row with ╭─"
assert_not_contains "$hc_first_line" "├─" "Header Collapse first row does not start with divider ├─"
assert_contains "$hc_first_line" "ctx" "Header Collapse first row contains context badge"

# 9b: Header Collapse with single badge row
hc_single_out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" $all_l1_flags --no-tokens --no-cost --no-sys --no-artifacts --no-subagents --no-tasks --no-sandbox --no-quota --no-power 2>&1 || true)
hc_single_lines=$(echo "$hc_single_out" | grep -c .)
assert_contains "$hc_single_out" "╭─" "Single-row collapsed badge starts with ╭─"
if [ "$hc_single_lines" -eq 1 ]; then
  echo "  [PASS] Single-row collapsed badge renders exactly 1 row"
  PASSED=$((PASSED + 1))
else
  echo "  [FAIL] Single-row collapsed badge expected 1 row, got $hc_single_lines"
  FAILED=$((FAILED + 1))
fi

# 9c: Header Collapse in Classic Mode
hc_classic_out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --classic $all_l1_flags 2>&1 || true)
assert_not_contains "$hc_classic_out" "WORKING" "Classic Header Collapse omits Line 1"
hc_classic_first=$(echo "$hc_classic_out" | head -n 1)
assert_contains "$hc_classic_first" "ctx" "Classic Header Collapse first line begins with badges"

# 9d: Full Suppression: Line 1 + Line 2 suppression produces clean empty output
all_flags="--no-state --no-vim --no-branch --no-model --no-dir --no-conv --no-account --no-host --no-version --no-context --no-tokens --no-cost --no-sys --no-artifacts --no-subagents --no-tasks --no-sandbox --no-quota --no-power"
full_supp_out=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" $all_flags 2>&1 || true)
full_supp_plain=$(echo "$full_supp_out" | tr -d '[:space:]')
if [ -z "$full_supp_plain" ]; then
  echo "  [PASS] Full suppression produces clean empty output (0 bytes)"
  PASSED=$((PASSED + 1))
else
  echo "  [FAIL] Full suppression expected empty output, got: '$full_supp_out'"
  FAILED=$((FAILED + 1))
fi

# 9e: Full Suppression in Classic Mode
full_supp_classic=$(cat "${FIXTURES}/full_payload.json" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" COLUMNS=150 bash "$STATUSLINE" --classic $all_flags 2>&1 || true)
full_supp_classic_plain=$(echo "$full_supp_classic" | tr -d '[:space:]')
if [ -z "$full_supp_classic_plain" ]; then
  echo "  [PASS] Full suppression in classic mode produces clean empty output"
  PASSED=$((PASSED + 1))
else
  echo "  [FAIL] Full suppression in classic mode expected empty output, got: '$full_supp_classic'"
  FAILED=$((FAILED + 1))
fi

# Test 10: Quota Countdown Cache Resilience, Atomicity & Pool Isolation
echo "--- Testing Quota Countdown Cache Resilience & Pool Isolation ---"
QUOTA_CACHE_TEST_DIR="$(mktemp -d)"
TEST_UID="${UID:-$(id -u)}"
GEMINI_WK_CACHE="${QUOTA_CACHE_TEST_DIR}/agy_quota_gemini_wk_reset_${TEST_UID}"
GEMINI_5H_CACHE="${QUOTA_CACHE_TEST_DIR}/agy_quota_gemini_5h_reset_${TEST_UID}"
TP_WK_CACHE="${QUOTA_CACHE_TEST_DIR}/agy_quota_3p_wk_reset_${TEST_UID}"
TP_5H_CACHE="${QUOTA_CACHE_TEST_DIR}/agy_quota_3p_5h_reset_${TEST_UID}"

# 10a: Multi-line corrupted cache file (overlapping non-atomic write artifact) self-heals without crashing
printf '5913:1796302618\n8\n' > "$GEMINI_WK_CACHE"
printf 'not-a-number\n' > "$GEMINI_5H_CACHE"
corrupt_out=$(cat "${FIXTURES}/quota_both_gemini_model.json" | STATUSLINE_CACHE_DIR="$QUOTA_CACHE_TEST_DIR" bash "$STATUSLINE" --classic 2>&1)
corrupt_res=$?
assert_exit_code "$corrupt_res" 0 "Corrupted multi-line quota cache does not crash statusline"
corrupt_plain=$(echo "$corrupt_out" | strip_ansi)
assert_not_contains "$corrupt_plain" "syntax error" "Corrupted quota cache emits no bash arithmetic syntax error"
assert_contains "$corrupt_plain" "85%" "Corrupted quota cache still renders Gemini quota"
healed_wk=$(< "$GEMINI_WK_CACHE")
if [[ "$healed_wk" =~ ^86400:[0-9]+$ ]]; then
  echo "  [PASS] Corrupted weekly cache self-healed to valid format ($healed_wk)"
  PASSED=$((PASSED + 1))
else
  echo "  [FAIL] Corrupted weekly cache did not self-heal (got: '$healed_wk')"
  FAILED=$((FAILED + 1))
fi

# 10b: Leading-zero and future-timestamp cache values do not fail arithmetic or inflate countdown
printf '0009:0008\n' > "$GEMINI_5H_CACHE"
printf '5913:9999999999\n' > "$GEMINI_WK_CACHE"
edge_out=$(cat "${FIXTURES}/quota_both_gemini_model.json" | STATUSLINE_CACHE_DIR="$QUOTA_CACHE_TEST_DIR" bash "$STATUSLINE" --classic 2>&1)
edge_res=$?
assert_exit_code "$edge_res" 0 "Leading-zero and future-timestamp cache values handled safely"
assert_not_contains "$(echo "$edge_out" | strip_ansi)" "value too great for base" "Leading-zero cache values avoid octal arithmetic errors"

# 10c: Gemini and 3P quota pools use separate cache files and do not overwrite each other
rm -f "${QUOTA_CACHE_TEST_DIR}"/agy_quota_*
cat "${FIXTURES}/quota_both_gemini_model.json" | STATUSLINE_CACHE_DIR="$QUOTA_CACHE_TEST_DIR" bash "$STATUSLINE" --classic >/dev/null 2>&1
cat "${FIXTURES}/quota_both_claude_model.json" | STATUSLINE_CACHE_DIR="$QUOTA_CACHE_TEST_DIR" bash "$STATUSLINE" --classic >/dev/null 2>&1
if [ -f "$GEMINI_WK_CACHE" ] && [ -f "$TP_WK_CACHE" ]; then
  g_cached=$(< "$GEMINI_WK_CACHE")
  t_cached=$(< "$TP_WK_CACHE")
  if [[ "$g_cached" =~ ^86400:[0-9]+$ ]] && [[ "$t_cached" =~ ^172800:[0-9]+$ ]]; then
    echo "  [PASS] Gemini and 3P quota caches are isolated ($g_cached vs $t_cached)"
    PASSED=$((PASSED + 1))
  else
    echo "  [FAIL] Quota cache contents unexpected (gemini='$g_cached', 3p='$t_cached')"
    FAILED=$((FAILED + 1))
  fi
else
  echo "  [FAIL] Expected separate Gemini and 3P quota cache files in $QUOTA_CACHE_TEST_DIR"
  FAILED=$((FAILED + 1))
fi

# 10d: Concurrent rewrites of the same quota cache remain atomic and error-free
CONC_CACHE_DIR="$(mktemp -d)"
conc_fail=0
conc_pids=()
for i in $(seq 1 16); do
  if [ $((i % 2)) -eq 0 ]; then
    wk_val=5913
  else
    wk_val=512345
  fi
  conc_payload="{\"agent_state\":\"idle\",\"terminal_width\":140,\"model\":{\"id\":\"gemini-2.0-flash\"},\"quota\":{\"gemini-weekly\":{\"remaining_fraction\":0.9,\"reset_in_seconds\":${wk_val}}}}"
  (
    printf '%s' "$conc_payload" | STATUSLINE_CACHE_DIR="$CONC_CACHE_DIR" bash "$STATUSLINE" --classic >/dev/null 2>&1
  ) &
  conc_pids+=($!)
done
for pid in "${conc_pids[@]}"; do
  if ! wait "$pid"; then
    conc_fail=$((conc_fail + 1))
  fi
done
conc_wk_file="${CONC_CACHE_DIR}/agy_quota_gemini_wk_reset_${TEST_UID}"
conc_wk_content=$(< "$conc_wk_file")
conc_tmp_leftover=$(find "$CONC_CACHE_DIR" -name '*.tmp.*' | wc -l)
if [ "$conc_fail" -eq 0 ] && [[ "$conc_wk_content" =~ ^(5913|512345):[0-9]+$ ]] && [ "$conc_tmp_leftover" -eq 0 ]; then
  echo "  [PASS] Concurrent quota cache updates succeeded atomically with no leftover temp files ($conc_wk_content)"
  PASSED=$((PASSED + 1))
else
  echo "  [FAIL] Concurrent quota cache test failed (failures=$conc_fail, content='$conc_wk_content', tmp=$conc_tmp_leftover)"
  FAILED=$((FAILED + 1))
fi
rm -rf "$CONC_CACHE_DIR"
rm -rf "$QUOTA_CACHE_TEST_DIR"

# Test 11: ANSI Escape & Embedded Newline Sanitization Without Field Shifting
echo "--- Testing ANSI & Control-Character Sanitization ---"
san_payload='{"agent_state":"working","terminal_width":160,"model":{"display_name":"\u001b[31mEvil\u001b[0m\tModel\r\n"},"vcs":{"branch":"\u001b[1;32mfeat/clean\u001b[0m","dirty":true},"cwd":"/tmp/\u001b[33msafe-dir\u001b[0m","version":"1.2.3","cost":{"total_usd":1.23,"estimated":true}}'
san_out=$(printf '%s' "$san_payload" | STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" bash "$STATUSLINE" --classic 2>&1)
san_res=$?
san_plain=$(echo "$san_out" | strip_ansi)
assert_exit_code "$san_res" 0 "ANSI and embedded newline payload renders without error"
assert_contains "$san_plain" "EvilModel" "ANSI escapes and control chars are stripped from model name"
assert_contains "$san_plain" "feat/clean*" "ANSI escapes are stripped from branch name"
assert_contains "$san_plain" "/tmp/safe-dir" "Embedded newline in model name does not shift cwd field"
assert_contains "$san_plain" "v1.2.3" "Embedded newline in model name does not shift version field"
assert_contains "$san_plain" "cost ~\$1.23" "Embedded newline in model name does not shift cost field"

# Test 12: Large JSON Payload Performance (guards against O(N^2) bash scans on stdin)
echo "--- Testing Large JSON Payload Performance ---"
if command -v python3 >/dev/null 2>&1; then
  large_payload_file="$(mktemp)"
  python3 -c '
import json, sys
payload = {
    "agent_state": "working",
    "terminal_width": 160,
    "vcs": {"branch": "main", "dirty": True},
    "model": {"id": "gemini-2.0-flash", "display_name": "Gemini 2.0 Flash"},
    "subagents": [{"id": f"sub-{i}", "name": f"worker {i}", "prompt": "x " * 200} for i in range(600)],
}
with open(sys.argv[1], "w", encoding="utf-8") as f:
    json.dump(payload, f)
' "$large_payload_file"
  lp_start_ns=$(python3 -c 'import time; print(time.monotonic_ns())')
  lp_out=$(STATUSLINE_POWER_SUPPLY_DIR="$MOCK_PSY/s1" bash "$STATUSLINE" --classic < "$large_payload_file" 2>&1)
  lp_res=$?
  lp_end_ns=$(python3 -c 'import time; print(time.monotonic_ns())')
  lp_ms=$(((lp_end_ns - lp_start_ns) / 1000000))
  rm -f "$large_payload_file"
  lp_plain=$(echo "$lp_out" | strip_ansi)
  assert_exit_code "$lp_res" 0 "Large ~270KB JSON payload renders cleanly"
  assert_contains "$lp_plain" "subagents 600" "Large JSON payload preserves subagent count (600)"
  if [ "$lp_ms" -lt 2000 ]; then
    echo "  [PASS] Large ~270KB JSON payload completed quickly (${lp_ms}ms < 2000ms)"
    PASSED=$((PASSED + 1))
  else
    echo "  [FAIL] Large ~270KB JSON payload took too long (${lp_ms}ms >= 2000ms)"
    FAILED=$((FAILED + 1))
  fi
fi

rm -rf "$MOCK_PSY"
rm -rf "$TEST_CACHE_DIR"
rm -rf "$TEST_WORKDIR"

echo "============================================================"
echo " Statusline Tests Completed: ${PASSED} passed, ${FAILED} failed"
echo "============================================================"
[ "$FAILED" -eq 0 ] || exit 1
