# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.3.6] - 2026-12-30
### Performance & Optimization
- **Eliminate Intermittent 5s Timeouts on Windows PowerShell 5.1 (Issue #101 reported by @srad, PR #102)**:
  - Gated hostname and Tailscale IP lookups on `$COLS -ge 110`, replaced `Get-Command tailscale` (which triggered module auto-discovery across `$env:PSModulePath`) with a direct `PATH` scan for `tailscale.exe` (`Find-ExecutableInPath`), executed `tailscale ip -4` with `Run-WithTimeout`, and cached results for 60s (`agy_ts_ip.cache`).
  - Consolidated the two uncached `git` subprocess spawns into a single `git --no-optional-locks -C "<dir>" status --porcelain=v2 --branch -uno` invocation with per-directory SHA-256 caching (`agy_git_<hash>.cache`, 4s TTL), stale-cache fallback on timeout, and a self-contained `Parse-GitPorcelainV2` helper (normal, dirty, detached HEAD, unborn branch).
  - Switched stdin JSON parsing to a single pass using `System.Web.Script.Serialization.JavaScriptSerializer` on Windows PowerShell 5.1 (`MaxJsonLength = 16777216`), eliminating double `ConvertFrom-Json` overhead while keeping `Read-StatuslineInput` self-contained.
  - Added a 30s cache for Windows power/battery status (`agy_power.cache`) to avoid cold-loading `System.Windows.Forms` and WMI on every refresh.
  - Removed unused duplicate computations (`$TOK_DETAILS_WIDE`, `$TOK_DETAILS_MED`, `$QUOTA_FMT`) and added explicit `exit 0` (including `--version` and `--legend`).

### Fixed & Hardened
- **PowerShell Cache & Dictionary Compatibility (PR #102)**:
  - Added `STATUSLINE_CACHE_DIR` override (default `%TEMP%\agy-statusline-cache`), `ReparsePoint` guards, and atomic temporary-file writes (`Write-CacheAtomic`).
  - Hardened `Get-JsonProp` to use `TryGetValue` on `System.Collections.Generic.Dictionary[string, object]` and preserve single-element arrays via unary comma return (preventing PowerShell pipeline enumeration of `subagents: ["only-one"]`).
  - Hardened `Run-WithTimeout` with `[ref]$TimedOut` and non-zero exit-code handling.
  - Added regression coverage (`Test 13` in `tests/test_powershell_renderer.ps1` and `test_powershell_timeout_and_cache_hardening` in `tests/test_windows.py`).

### CI & Hygiene
- **Real ShellCheck Gate & `.gitignore` (PR #100)**: Made ShellCheck a failing CI gate (`--severity=warning`) and added `.gitignore`.

## [0.3.5] - 2026-12-10
### Performance & Optimization
- **Zero-Fork Bash Rendering & Direct Stdin Streaming (PR #97 by @s4c5)**:
  - Streamed `stdin` directly into `run_with_timeout 1 jq -r` instead of buffering the full payload in a shell variable via `cat`, eliminating multi-second bash scans and `signal: killed` 5s timeouts on large session payloads.
  - Moved ANSI CSI and control-character sanitization into the single `jq` pass (`def san`) and added a pure-Bash `sanitize_var` fallback for Git branch names, preventing embedded `\r`/`\n` from shifting parsed fields.
  - Converted formatting helpers (`_tick_countdown_to`, `human_format_to`, `format_usd_to`, `shorten_path_to`, `visible_len_to`, `make_segment_to`, `to_ansi_color_to`, `make_badge_to`, `format_reset_time_to`, `make_quota_bar_to`, `truncate_str_to`, `calc_line1_len_to`) to write directly into caller variables via `printf -v` while keeping a `format_usd()` compatibility wrapper.
  - Replaced external calls (`date`, `hostname`, `cat`, `basename`, `head`, `grep`, `cut`) with Bash built-ins and `/proc`/`/sys` reads, skipped `HOST_INFO` collection below 110 columns, cached Tailscale IPv4 for 60s, passed `--no-optional-locks` to Git fallbacks, gated badge construction on `SHOW_*` flags, and removed dead code.

### Fixed & Hardened
- **Quota & Tailscale Cache Hardening (PR #97 by @s4c5)**:
  - Added atomic cache writes (`_write_cache_atomic` via `mktemp` + `mv -f`), strict regex validation, base-10 (`10#`) arithmetic, negative-elapsed self-healing, separate per-UID `gemini` / `3p` quota pool cache files, and `STATUSLINE_CACHE_DIR` override.
  - Hardened cache reads (`_tc_file`, `ts_cache`) to verify regular non-symlink files (`-f` and `! -L`) before opening, preventing FIFO hangs on shared hosts.

## [0.3.4] - 2026-11-18
### Added
- **Session Cost Telemetry Badge (`--no-cost` / `-NoCost`, Issue #94, PR #95 by @vizmoe)**:
  - Implemented `format_usd` / `Format-Usd` USD spend formatting (`<$0.0001`, 4 decimal places below `$0.00995`, 2 decimal places at `$0.00995` and above without double-rounding) across both `statusline.sh` and `statusline.ps1`.
  - Reads `cost.total_usd` (with `cost.total_cost_usd` fallback), prefixes `~` when `cost.estimated` is `true`, appends `| sub: ...` when `cost.subagent_usd` is positive, applies threshold coloring (`>= $1.00` yellow, `>= $5.00` red), and wires the `--no-cost` / `-NoCost` suppression flags.

### Fixed & Aligned
- **Documentation & Legend Drift Alignment**:
  - Updated `statusline.sh --version` / `--legend` and `statusline.ps1 -Version` / `-Legend` to report `v0.3.4`, replace legacy fixed layout descriptions in `statusline.ps1` with the Smart Dynamic Line-Packing Engine, and align component icons, sandbox labels, Vim formatting, Account, Host Diagnostics, and CLI Version rows with actual renderer output while preserving the UTF-8 BOM on `statusline.ps1`.
  - Audited and updated `README.md`, `robots.txt`, and `sitemap.xml` (`main` branch links, accurate width/truncation limits, context limit derivation parity, `subagents` pill behavior, Windows path example, and test runner details).

## [0.3.3] - 2026-10-07
### Fixed & Hardened
- **Windows Installer UTF-8 BOM Removal & Pure ASCII (Issue #89, reported by @zavada123, PR #90)**:
  - Stripped UTF-8 Byte Order Mark (`\uFEFF`) from `install.ps1` and `uninstall.ps1` to ensure direct installation via `Invoke-RestMethod | Invoke-Expression` (web one-liner) does not fail with `# : The term '﻿#' is not recognized...`.
  - Converted literal Unicode characters in installer completion messages to pure ASCII expressions (`[char]::ConvertFromUtf32` and `[char]0x2713`), making both scripts 100% ASCII-clean and preventing parsing issues across any Windows codepage.
- **Windows Path Handling & Quoting Resilience (Issue #89, PR #90)**:
  - Automatically trim wrapping quotes in `Resolve-InstallDirectory` (`$Path.Trim("`"'")`) to safely handle quoted custom install paths in `$env:AGY_STATUSLINE_INSTALL_DIR`.
  - Added slash-normalized fallback matching (`.Replace('\', '/')`) in preflight command checks (`$commandMatches`) in both `install.ps1` and `uninstall.ps1` to seamlessly handle path upgrades and uninstalls regardless of forward vs backward slash styles.
- **Test Coverage & Verification (PR #90)**:
  - Added `test_installers_have_no_bom` and `test_installers_ascii_clean` to `tests/test_windows.py`.
  - Added assertions for quote trimming and slash-resilient command matching across Windows test matrix.

## [0.3.2] - 2026-10-04
### Fixed & Harmonized
- **Context Window Token Metrics Harmonization (PR #85)**:
  - Harmonized context window token calculation (`CTX_USED`) with the active context window occupancy percentage: `round(used_percentage * context_window_size / 100)`.
  - Resolves mathematical contradiction where `(CTX_USED/CTX_LIMIT)` was displaying cumulative lifetime session generation tokens (e.g., `512.9K/1.0M` = ~48.9%) right next to `22.9%` active context window usage.
  - Active context window is now 100% mathematically consistent across percentage, visual bar, and token fraction, while cumulative session totals continue to be cleanly displayed in the dedicated `total: IN/OUT` badge.
  - Preserved UTF-8 BOM encoding on `statusline.ps1` for complete backward compatibility with Windows PowerShell 5.1.
- **Dynamic Boxed Layout & Visible Length Escape Fix (PR #84)**:
  - Fixed ANSI escape stripping in Bash `visible_len` where literal `\033` string sequences from printf were not being stripped, resulting in inflated line lengths that exceeded terminal width and split badges across 10 individual framed rows.
  - Re-established compact 2-3 row dynamic boxed layout (`╭─`, `├─`, `╰─`).

## [0.3.1] - 2026-10-04
### Fixed & Hardened
- **Culture-Resilient Number Parsing in PowerShell (Issue #75, reported by @plwm)**:
  - Fixed decimal parsing bug where European/Polish/German/Ukrainian locales with comma decimal separators caused `14.2%` context usage to be incorrectly parsed as `142%` due to `NumberStyles.Any` treating commas as thousand separators under `InvariantCulture`.
  - `Safe-Double` now directly preserves native numeric types (`[double]`, `[float]`, `[decimal]`), normalizes decimal commas to dots (`.Replace(',', '.')`), and parses using `NumberStyles.Float` under invariant culture.
  - Hardened `Safe-Int` and `Safe-Int64` with direct type-checking and whitespace trimming.
  - Added comprehensive multi-culture test suite covering `pl-PL`, `de-DE`, `uk-UA`, `en-US`, and `fr-FR`.

### Performance & Optimization
- **Large Repository Performance & Watchdog Elimination (Issue #81, investigated by @apklein)**:
  - **Fast-path VCS payload handling**: Prioritize `vcs.branch` and `vcs.dirty` provided by the Antigravity CLI payload in both Bash and PowerShell scripts, eliminating redundant and blocking git subprocesses on every statusline refresh.
  - **Optimized git fallback**: When git detection fallback is required, added `-uno` (skipping untracked files traversal) and piped to `head -n 1` so git status terminates immediately upon discovering the first dirty file without traversing massive repository trees.
  - **Zero-fork Bash visible length calculation**: Replaced heavy subprocess pipeline (`echo -e | sed | wc -m`) with a pure Bash regex loop, speeding up ANSI stripping by over 28x (from ~690ms down to ~24ms per 100 calls) and eliminating process thrashing.
  - **Empty string early return in string sanitization**: Added fast-path exit in `sanitize_str` to bypass `sed` and `tr` forks for empty fields.
  - **Cached battery telemetry on macOS**: Added 15-second TTL cache for `pmset -g batt` in `/tmp/agy_pmset_cache_${UID}` to eliminate command execution latency across concurrent sessions.
  - **Portable shebang**: Changed shebang in `statusline.sh` to `#!/usr/bin/env bash` for seamless execution across NixOS, FreeBSD, and non-standard environments.

## [0.3.0] - 2026-10-03
### Added & Improved
- **Statusline Telemetry Customization (PR #80 by @Jancera)**:
  - Exclusion-only suppression flags (`--no-*` in Bash, `--no-*` and `-No*` in PowerShell) to selectively disable individual telemetry components and badges while preserving 100% default-on backward compatibility.
  - Supports suppressing: Agent State (`--no-state`), Vim Mode (`--no-vim`), Git Branch (`--no-branch`), Model (`--no-model`), Working Directory (`--no-dir`), Conversation ID (`--no-conv`), Account & Plan (`--no-account`), Host Diagnostics (`--no-host`), CLI Version (`--no-version`), Context Usage (`--no-context-usage`), Token Totals (`--no-tokens-usage`), Cost (`--no-cost`), System Resources (`--no-sys`), Artifacts (`--no-artifacts`), Subagents (`--no-subagents`), Background Tasks (`--no-tasks`), Sandbox State (`--no-sandbox`), Quota Bars (`--no-quota`), and Power/Battery (`--no-power`).
  - **Adaptive Header Collapse**: Omits Line 1 when all Header Segments are suppressed or empty, dynamically adjusting the box border (`╭─` on the first badge row) without rendering an empty top frame.
  - **Full Suppression Protection**: Suppressing all components yields clean empty output (0 bytes) without leftover border frames.
  - **Installer Argument Forwarding**: Customization flags passed to `install.sh` and `install.ps1` are automatically forwarded into `statusLine.command` in `settings.json`.
  - **Bash 3.2 Safeguard**: Protected empty array expansions under `set -u` on macOS default Bash.

### Fixed & Hardened
- **PowerShell Stdin Stream Resilience (PR #79 by @onenowy)**:
  - Replaced synchronous `ReadToEnd` blocking wait with an asynchronous chunked stream reader (`[System.IO.StreamReader]::new([Console]::OpenStandardInput(), [System.Text.Encoding]::UTF8, $true)`), reading until a complete JSON object is received.
  - Eliminates telemetry dropping and quota masking on Windows when standard input remains open without immediate EOF.
  - Isolated pipeline `$input` evaluation to prevent `powershell.exe -File` from consuming redirected stdin before the stream reader executes.
  - Fallback to empty JSON object `{}` for malformed or incomplete payloads to guarantee resilient fallback statusline rendering.
- **PowerShell Test Suite Encoding & Mock Hardening**:
  - Added UTF-8 BOM to `tests/test_powershell_renderer.ps1` to prevent Windows-1252 character corruption under Windows PowerShell 5.1.
  - Hardened box border regex assertions using character codes `$([char]0x256d)$([char]0x2500)` and `$([char]0x251c)$([char]0x2500)`.
  - Updated `StatuslineTestTextReader` mock to implement both `Read` and `ReadToEnd`.

## [0.2.6] - 2026-09-23
### Fixed & Improved
- **Stdin Startup Resilience (PR #74)**: Increased the bounded read windows in PowerShell and Bash to accommodate delayed startup payloads; PowerShell now renders a minimal idle statusline when stdin is empty or remains open, instead of exiting silently or hanging.
- **Configurable Install Directory (PR #76)**: Added `AGY_STATUSLINE_INSTALL_DIR` support to Bash and PowerShell installers. Relative and home-relative paths are normalized, the active location is kept current in the install-state snapshot, and uninstallers verify the saved location and active settings command before removing files.
- Install/uninstall path safeguards reject stale locations, symbolic-link targets, unrelated files, Git working trees, and filesystem roots.
- Added regression coverage for delayed and blocked PowerShell stdin, custom install paths, custom-to-default reinstalls, and uninstalling from the recorded location.

## [0.2.5] - 2026-09-11
### Fixed & Improved
- **Power & AC Supply Detection Hardening (Issue #70)**:
  - Resolved bug where the power badge remained stuck on `🔋 BAT` even when connected to external AC mains power or on desktop workstations.
  - Excluded peripheral devices (`scope: Device`, `hidpp_*`, mice, keyboards) from overriding host AC status and causing early scanner termination.
  - Inspected `type: Mains` and incoming USB-PD chargers (`online: 1`).
  - Evaluated battery charging status (`Charging`, `Full`, `Not charging` vs `Discharging`).
  - Recognized desktop workstations and servers without laptop batteries as running on AC power (`󰚥 AC`).
  - Integrated robust multi-tier power detection in PowerShell (`SystemInformation.PowerStatus` -> `root/wmi:BatteryStatus` -> `Win32_Battery`).
  - Normalized classic mode rendering in `make_badge` to prevent duplicate `AC AC`.
  - Added comprehensive automated test suite covering all power supply scenarios with `STATUSLINE_POWER_SUPPLY_DIR` mock harness.

## [0.2.4] - 2026-09-11
### Added & Improved
- **Vim Editor Mode Indicator (Issue #62)**: Added dynamic Vim mode badge (`NORMAL`, `INSERT`, `VISUAL`, `VISUAL LINE`, fallback) into LINE1 across styled and classic layouts in `statusline.sh` and `statusline.ps1`. Documented in CLI `--legend` and `-Legend`. Participates in responsive width checks to prevent line wrapping.
- **Model-Aware Quota Parity**: Synchronized quota selection logic in `statusline.ps1` with Bash: third-party models (Claude, GPT, OpenAI) prioritize 3P quotas, while Gemini models prioritize Gemini quotas. Disappears cleanly when no quota is present.
- **Cross-Platform Test Suite & CI**: Added maintainable automated test suite (`tests/`) with 16 public JSON fixtures and GitHub Actions CI workflow matrix for Ubuntu, macOS, and Windows (Windows PowerShell 5.1 and PowerShell 7+).

### Fixed & Hardened
- **Windows Installation & Runtime Hardening (Issue #63)**:
  - Fixed command generation in `install.ps1` to prevent literal quotation marks in `-File` causing `Illegal characters in path` error. Supports paths with and without spaces. Deliberately uses `powershell.exe`.
  - Fixed `PSCustomObject` property addition in Windows PowerShell 5.1 using `Add-Member` to prevent `SetValueInvocationException`.
  - Ensured `statusline.ps1` includes UTF-8 BOM (`\xef\xbb\xbf`) for correct Nerd Font and Unicode rendering under legacy Windows non-UTF8 system locales.
  - Ensured `install.ps1` writes `settings.json` without UTF-8 BOM adhering to RFC 8259.
- **Context Token Accounting Fix (Section 5)**: Corrected context window used-token calculation: uses explicit `.context_window.total_tokens` when valid, or falls back to summing `total_input_tokens + total_output_tokens` (e.g., 88,244 + 61,074 = 149,318 tokens, 14.24%). Synchronized across Bash and PowerShell with consistent rounding (`149.3K`, `1.0M`).
- **Subagent Stale Zero Truth Cache Fix (Section 6)**: Eliminated the stale-zero suppression bug in `/tmp/agy_subagent_truth`. Incoming Antigravity payload is canonical technical truth; newly spawned subagents appear immediately (0 -> 1, 0 -> 3).
- **Portable Git Timeout Resilience (Section 7)**: Removed duplicate `run_with_timeout` definition in `statusline.sh`. Unified into a single robust helper using GNU `timeout` if available, bounded subshell fallback if absent (macOS friendly), and child process reaping without leaving zombies. Fixed asynchronous stream deadlock in PowerShell `Run-WithTimeout`.
- **Non-Destructive Installer & State Snapshot (Section 9)**:
  - Updated `statusLine.type` to official schema `"command"` (was `""`).
  - Implemented dedicated state snapshot (`statusline_installed_state.json`) preserving pre-installation statusLine state across repeated upgrades.
  - Uninstallation cleanly restores original `statusLine` or removes only `statusLine` without rolling back unrelated settings added before or after installation. Preserves unknown `statusLine` keys. Preserves symlinks on Linux, macOS, and Windows.
- **Input Hardening & Version Cleanup (Sections 13, 14)**: Added dynamic string sanitization (stripping newlines, CR, ANSI escapes, control chars). Unified version parsing to `0.2.4`, eliminating stale `v0.2.2`.
- **Responsive Layout Hardening (Issue #59 / Section 12)**: Hardened LINE1 width gating and truncation across both renderers to guarantee zero uncontrolled line wrapping across terminal widths 60 to 255.

## [0.2.3] - 2026-09-03
### Added & Improved
- **Context Window & Token Usage Display**: Added token usage and context window limit metrics `(${CTX_USED_FMT}/${CTX_LIMIT_FMT})` directly into the `ctx` badge across both classic ANSI and 256-color pill layouts in `statusline.sh` and `statusline.ps1`.
- **Accurate Context Metric Extraction**: Fixed context usage calculation to accurately track active context window tokens (`total_input_tokens`) and added fallback calculation for context window size when missing.
- **Enhanced Human Format Rounding**: Improved `human_format` rounding for `K` and `M` token metrics.

### Fixed & Hardened
- **Prevent Premature Line Splitting (Issue #59)**: Corrected line-packing boundary check in classic mode to use full terminal width (`max_vis = COLS - 1`) without box-drawing border padding. Optimized wide-bar threshold to 235 columns, eliminating unnecessary line splits and empty row wrapping on wide displays (e.g., 237 columns).
- **PowerShell Parity & Fixes (PR #58)**: Ported `make_badge` and ANSI color mapper to `statusline.ps1`, restored `$LINE1` concatenation, corrected sandbox reference, and fixed quota bar colors.
- **Blocked Stdin Timeout Protection**: Added `run_with_timeout 0.25 cat` stdin timeout guard and immediate `exec 0</dev/null` in `statusline.sh` (and asynchronous `Task` timeout in `statusline.ps1`). Prevents the statusline script from hanging indefinitely during OAuth refresh, authentication, or conversation warm-up when `antigravity-cli` holds stdin open without sending data, avoiding hard SIGKILL shutdowns and plugin auto-disablement.

## [0.2.2] - 2026-07-22
### Fixed & Hardened
- **Atomic File Replacement**: Updated `install.sh` to copy files to temporary `.tmp` targets before executing an atomic `mv -f` replacement, preventing race-condition syntax errors when background statusline runners poll during installation.
- **Cross-Platform Battery Scanner**: Integrated native macOS `pmset` power/battery scanner fallback alongside Linux `/sys/class/power_supply` and Windows WMI/CIM.

## [0.2.1] - 2026-07-22
### Fixed & Hardened
- **Smart Dynamic Line-Packing Engine**: Replaced rigid fixed-line layouts with an adaptive, greedy line-packing engine. Telemetry badges dynamically flow into cleanly framed boxed rows (`╭─`, `├─`, `╰─`) according to exact visible character lengths, eliminating line wrapping across ALL terminal widths (from 60 to 250+ cols).
- **100% Telemetry Visibility**: Ensured zero fields are hidden or clipped regardless of terminal width while maintaining strict box border alignment.
- **Platform Parity**: Synchronized dynamic line-packing engine across Linux/macOS (`statusline.sh`) and Windows PowerShell (`statusline.ps1`).

## [0.2.0] - 2026-07-22
### Added
- **Maximized Telemetry Dashboard**: Restored and expanded full telemetry fields across all layouts, including User Plan Tier (`PLAN_TIER`), Account Email (`USER_EMAIL`), and turn-by-turn token delta counters (`turn: +IN/OUT`).
- **User Account Segment**: Added dynamic `👤 Plan (Email)` segment to LINE1 Powerline status bar for terminal widths >= 130 chars.
- **Detailed Token Metrics**: Enabled full session token breakdown (`(total: IN/OUT | turn: +IN/OUT)`) across Medium, Medium-Wide, and Wide layouts.
- **Full Platform Parity**: Synchronized all maximized telemetry fields across Linux/macOS (`statusline.sh`) and Windows PowerShell (`statusline.ps1`).

## [0.1.9] - 2026-07-22
### Fixed
- **Global Scope Syntax Error**: Fixed `local: can only be used in a function` crash on battery-powered laptops by removing invalid `local` keyword from global scope in battery scanner block.
- **Defensive Payload Sanitization**: Added regex-based numeric variable validation for all JSON telemetry fields in Bash (`statusline.sh`), ensuring safe execution under `set -e` even with malformed or invalid string inputs.
- **PowerShell Null-Safety**: Implemented defensive null navigation checks in `statusline.ps1` for missing `quota` and `context_window` JSON structures.
- **Symlink Preservation**: Updated `uninstall.ps1` to use `Get-Content | Out-File` pipeline when restoring `settings.json.bak`, preventing symlinks from being replaced by regular file copies on Windows.

## [0.1.8] - 2026-07-22
### Added
- **Layout Size Options**: Added `--compact`, `--medium`, and `--medium-wide` CLI override flags to force specific statusline widths.
- **Subagent Real-Time Caching**: Integrated `/tmp/agy_subagent_truth` caching to immediately drop the UI counter to 0 upon subagent process completion.
- **Real-Time Quota Countdown**: Implemented `_tick_countdown` in-memory helper to dynamically decrement reset timers on every prompt refresh.
- **3P Model Quota Resolver**: Added native Bash `case` pattern matcher to dynamically select Third-Party (Claude/GPT/OpenAI) or Gemini quotas.
### Fixed
- **macOS & Linux Power Supply Detection**: Replaced fragile `ls` subshell calls under `set -o pipefail` with direct glob expansion loops for `/sys/class/power_supply/*/online` and `/capacity`.
- **Locale Decimal Crash**: Added `export LC_NUMERIC=C` to prevent `printf` float syntax crashes in non-English locales.
- **Installer Safety**: Updated `install.sh` to use `jq --arg` for safe JSON escaping and added root/user home mismatch checks.

## [0.1.7] - 2026-07-13
### Fixed
- **Symlink Preservation**: Modified installers and uninstallers (`install.sh`, `uninstall.sh`, and `uninstall.ps1`) to avoid breaking symlinks when updating `settings.json`. Instead of using `mv`/`Move-Item` which replaces whole files, the scripts now use redirection (`cat > file`) and copying (`Copy-Item` / `Remove-Item`) to perform disjoint-key updates directly on the target configurations. This prevents breaking user setups managed by dotfile managers (like chezmoi, stow, or custom symlinked setups).

## [0.1.6] - 2026-07-09
### Added
- **PowerShell Git Timeout**: Added git command timeout wrapper in PowerShell (`statusline.ps1`) to prevent statusline hanging on slow or unresponsive git mounts.
### Changed
- **Load Average Optimization**: Optimized the `loadaverage` calculation routine in Linux/macOS to reduce background system invocation overhead.

## [0.1.5] - 2026-07-07
### Added
- **Responsive 2-Line Layout**: Implemented a dynamic 2-line layout that automatically triggers on smaller or scaled terminal windows to prevent clipping and text wrapping.
- **Documentation**: Added 2-Rows layout screenshots to the README layout showcase.

## [0.1.4] - 2026-07-06
### Added
- **Universal Power & Telemetry**: Added universal power scanning (battery status, power source detection) and Git timeout resilience.
- **Stacked Telemetry Info**: Enhanced all layouts to display stacked telemetry information (CLI version, user plan, host details, turn tokens, and battery status).
- **Legibility Improvements**: Resolved classic terminal color variables for better readability in high-contrast/classic layouts.
- **Statusline CLI Features**: Added statusline commands and options to print legend mapping in the console.
- **SEO & Discoverability**: Added JSON-LD metadata structure, `robots.txt`, and `sitemap.xml` for crawler indexing.

## [0.1.3] - 2026-07-04
### Added
- **One-Command Installation**: Integrated quick one-line installation support using `curl` and `wget` fetchers.
### Security
- **Sudo Prevention**: Modified the installers to refuse execution under `sudo` or as root, avoiding permission errors in user directories.
- **Executable Permissions**: Automated execution permission bits configuration (`chmod +x`) during bootstrapping.

## [0.1.2] - 2026-07-03
### Added
- **Classic Compatibility Mode**: Added support for standard and legacy terminals without Nerd Fonts or complex styling.
- **Quota simulator**: Enhanced simulator to support Gemini 5H/7D model quota rendering.
- **Branding**: Added Ukrainian language support references and homelab footer.

## [0.1.1] - 2026-07-02
### Added
- **Initial Release**: Initial commit of the `antigravity-cli-statusline` status bar extension.
- **Self-Clean Uninstaller**: Set up installer script to automatically copy the uninstaller to the target install directory and clean up intermediate setup caches.
