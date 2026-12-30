# Disable progress bar to speed up web requests or execution if any
$ProgressPreference = 'SilentlyContinue'

# Set Output Encoding to UTF-8 to support nerd font icons on Windows
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# Default telemetry display states & theme
$USE_CLASSIC_ICONS = $false
$SHOW_STATE = $true
$SHOW_VIM = $true
$SHOW_BRANCH = $true
$SHOW_MODEL = $true
$SHOW_DIR = $true
$SHOW_CONV = $true
$SHOW_ACCOUNT = $true
$SHOW_HOST = $true
$SHOW_VERSION = $true

$SHOW_CONTEXT_USAGE = $true
$SHOW_TOKENS_USAGE = $true
$SHOW_COST = $true
$SHOW_SYS = $true
$SHOW_ARTIFACTS = $true
$SHOW_SUBAGENTS = $true
$SHOW_TASKS = $true
$SHOW_SANDBOX = $true
$SHOW_QUOTA = $true
$SHOW_POWER = $true

# Check for CLI flags before reading stdin
foreach ($arg in $args) {
    $a = if ($arg) { $arg.ToString().ToLower() } else { "" }
    if ($a -in @("--version", "-version", "-v", "version")) {
        Write-Host "Antigravity CLI Statusline v0.3.6" -ForegroundColor Green
        exit 0
    }
    if ($a -in @("--legend", "-legend", "-l", "legend")) {
        Write-Host "🚀 Antigravity CLI Statusline Legend (v0.3.6)" -ForegroundColor Green
        Write-Host "This statusline adapts dynamically to your terminal width and theme settings.`n"
        
        Write-Host "LAYOUTS & AUTO-PACKING:" -ForegroundColor White
        Write-Host "  - Smart Dynamic Line-Packing Engine: Telemetry badges automatically pack into cleanly framed boxed rows (╭─, ├─, ╰─) without line wrapping."
        Write-Host "  - Responsive Bar Widths: >= 235 cols use 20-segment context / 15-segment quota bars; narrower terminals use 10 / 8 segments.`n"
        
        Write-Host "COMPONENTS & ICONS:" -ForegroundColor White
        Write-Host "  Field                Nerd Font   Classic     Description" -ForegroundColor White
        Write-Host "  --------------------------------------------------------------------------------"
        
        Write-Host "  State: READY         " -NoNewline; Write-Host "           " -ForegroundColor Green -NoNewline; Write-Host "●           " -ForegroundColor Green -NoNewline; Write-Host "Agent is idle, ready for user requests."
        Write-Host "  State: THINKING      " -NoNewline; Write-Host "󰟷           " -ForegroundColor Yellow -NoNewline; Write-Host "◆           " -ForegroundColor Yellow -NoNewline; Write-Host "Agent is processing/thinking."
        Write-Host "  State: WORKING       " -NoNewline; Write-Host "           " -ForegroundColor Cyan -NoNewline; Write-Host "⚙           " -ForegroundColor Cyan -NoNewline; Write-Host "Agent is executing background operations."
        Write-Host "  State: TOOL          " -NoNewline; Write-Host "           " -ForegroundColor Magenta -NoNewline; Write-Host "🔧          " -ForegroundColor Magenta -NoNewline; Write-Host "Agent is running a tool."
        Write-Host "  State: UNKNOWN       " -NoNewline; Write-Host "           " -ForegroundColor White -NoNewline; Write-Host "⏳          " -ForegroundColor White -NoNewline; Write-Host "Agent state is unknown or custom."
        Write-Host "  Vim Mode             " -NoNewline; Write-Host "(None)      " -ForegroundColor Blue -NoNewline; Write-Host "[MODE]      " -ForegroundColor Blue -NoNewline; Write-Host "Active Vim mode ([MODE] in both styled and classic)."
        Write-Host "  VCS Branch           " -NoNewline; Write-Host "           " -ForegroundColor Blue -NoNewline; Write-Host "╱           " -ForegroundColor Gray -NoNewline; Write-Host "Current Git branch name (Red + * if dirty)."
        Write-Host "  Model                " -NoNewline; Write-Host "           " -ForegroundColor Magenta -NoNewline; Write-Host "(None)      " -ForegroundColor DarkGray -NoNewline; Write-Host "Current active LLM model name/ID."
        Write-Host "  User Account         " -NoNewline; Write-Host "󰇮           " -ForegroundColor Gray -NoNewline; Write-Host "(None)      " -ForegroundColor DarkGray -NoNewline; Write-Host "Subscription plan tier & email (>= 130 cols)."
        Write-Host "  Host Diagnostics     " -NoNewline; Write-Host "󰒋           " -ForegroundColor Blue -NoNewline; Write-Host "(None)      " -ForegroundColor DarkGray -NoNewline; Write-Host "Hostname & Tailscale IPv4 (>= 110 cols)."
        Write-Host "  CLI Version          " -NoNewline; Write-Host "vX.Y.Z      " -ForegroundColor Gray -NoNewline; Write-Host "vX.Y.Z      " -ForegroundColor Gray -NoNewline; Write-Host "Antigravity CLI version badge (>= 120 cols)."
        Write-Host "  Sandbox Network      " -NoNewline; Write-Host "󰒙           " -ForegroundColor Green -NoNewline; Write-Host "ON (net)    " -ForegroundColor Green -NoNewline; Write-Host "Sandbox enabled with internet access."
        Write-Host "  Sandbox Restricted   " -NoNewline; Write-Host "󰴴           " -ForegroundColor Green -NoNewline; Write-Host "ON (no-net) " -ForegroundColor Green -NoNewline; Write-Host "Sandbox enabled with network disabled."
        Write-Host "  Sandbox Off          " -NoNewline; Write-Host "󰦜 OFF       " -ForegroundColor Red -NoNewline; Write-Host "sandbox off " -ForegroundColor Gray -NoNewline; Write-Host "Sandbox is disabled (runs on host)."
        Write-Host "  Context Bar          " -NoNewline; Write-Host "󱍏           " -ForegroundColor Yellow -NoNewline; Write-Host "ctx         " -ForegroundColor Gray -NoNewline; Write-Host "Context window usage bar (10 or 20 segments)."
        Write-Host "  Artifacts            " -NoNewline; Write-Host "           " -ForegroundColor Blue -NoNewline; Write-Host "artifacts   " -ForegroundColor Gray -NoNewline; Write-Host "Number of active output artifacts."
        Write-Host "  Subagents            " -NoNewline; Write-Host "󱙺           " -ForegroundColor Cyan -NoNewline; Write-Host "subagents   " -ForegroundColor Gray -NoNewline; Write-Host "Number of spawned active subagents."
        Write-Host "  Background Tasks     " -NoNewline; Write-Host "           " -ForegroundColor Magenta -NoNewline; Write-Host "tasks       " -ForegroundColor Gray -NoNewline; Write-Host "Number of background tasks running."
        Write-Host "  Current Directory    " -NoNewline; Write-Host "           " -ForegroundColor Cyan -NoNewline; Write-Host "╱           " -ForegroundColor Gray -NoNewline; Write-Host "Current working directory path (shortened)."
        Write-Host "  Conversation ID      " -NoNewline; Write-Host "󰍪           " -ForegroundColor Gray -NoNewline; Write-Host "╱           " -ForegroundColor Gray -NoNewline; Write-Host "Short prefix of the current session ID (>= 80 cols)."
        Write-Host "  Tokens Sum           " -NoNewline; Write-Host "           " -ForegroundColor Yellow -NoNewline; Write-Host "(None)      " -ForegroundColor DarkGray -NoNewline; Write-Host "Total input/output tokens & turn delta (>= 100 cols)."
        Write-Host "  Session Cost         " -NoNewline; Write-Host "           " -ForegroundColor Green -NoNewline; Write-Host "cost        " -ForegroundColor Gray -NoNewline; Write-Host "Estimated session spend in USD (& subagent cost)."
        Write-Host "  Quota Reset Time     " -NoNewline; Write-Host "⌛️          " -ForegroundColor Gray -NoNewline; Write-Host "⌛          " -ForegroundColor Gray -NoNewline; Write-Host "Remaining time until LLM quota resets."
        Write-Host "  Power Mains (AC)     " -NoNewline; Write-Host "󰚥           " -ForegroundColor Green -NoNewline; Write-Host "AC          " -ForegroundColor Green -NoNewline; Write-Host "Host is connected to external AC power."
        Write-Host "  Power Battery (UPS)  " -NoNewline; Write-Host "🔋           " -ForegroundColor Yellow -NoNewline; Write-Host "BAT         " -ForegroundColor Yellow -NoNewline; Write-Host "Host is running on battery (shows charge %)."
        
        Write-Host "`nTIPS:" -ForegroundColor White
        Write-Host "  Use -Classic / --classic / -c for text icons, and suppression switches (-NoCost, -NoHost, etc.) to hide components."
        exit 0
    }
    if ($a -in @("--classic", "-classic", "-c", "classic", "--no-nerdfont", "-no-nerdfont", "-nonerdfont", "--compatibility", "-compatibility")) {
        $USE_CLASSIC_ICONS = $true
    }
    if ($a -in @("--no-state", "-nostate")) {
        $SHOW_STATE = $false
    }
    if ($a -in @("--no-vim", "--no-vim-mode", "-novim", "-novimmode")) {
        $SHOW_VIM = $false
    }
    if ($a -in @("--no-branch", "--no-git", "-nobranch", "-nogit")) {
        $SHOW_BRANCH = $false
    }
    if ($a -in @("--no-model", "-nomodel")) {
        $SHOW_MODEL = $false
    }
    if ($a -in @("--no-dir", "--no-cwd", "-nodir", "-nocwd")) {
        $SHOW_DIR = $false
    }
    if ($a -in @("--no-conv", "--no-conversation", "-noconv", "-noconversation")) {
        $SHOW_CONV = $false
    }
    if ($a -in @("--no-account", "--no-user", "--no-plan", "-noaccount", "-nouser", "-noplan")) {
        $SHOW_ACCOUNT = $false
    }
    if ($a -in @("--no-host", "-nohost")) {
        $SHOW_HOST = $false
    }
    if ($a -in @("--no-version", "-noversion")) {
        $SHOW_VERSION = $false
    }
    if ($a -in @("--no-context-usage", "--no-context", "-nocontextusage", "-nocontext")) {
        $SHOW_CONTEXT_USAGE = $false
    }
    if ($a -in @("--no-tokens-usage", "--no-tokens", "-notokensusage", "-notokens")) {
        $SHOW_TOKENS_USAGE = $false
    }
    if ($a -in @("--no-cost", "-nocost")) {
        $SHOW_COST = $false
    }
    if ($a -in @("--no-sys", "--no-system", "--no-resources", "-nosys", "-nosystem", "-noresources")) {
        $SHOW_SYS = $false
    }
    if ($a -in @("--no-artifacts", "-noartifacts")) {
        $SHOW_ARTIFACTS = $false
    }
    if ($a -in @("--no-subagents", "-nosubagents")) {
        $SHOW_SUBAGENTS = $false
    }
    if ($a -in @("--no-tasks", "-notasks")) {
        $SHOW_TASKS = $false
    }
    if ($a -in @("--no-sandbox", "-nosandbox")) {
        $SHOW_SANDBOX = $false
    }
    if ($a -in @("--no-quota", "-noquota")) {
        $SHOW_QUOTA = $false
    }
    if ($a -in @("--no-power", "-nopower")) {
        $SHOW_POWER = $false
    }
}

# Cache & utility helpers for bounded, low-overhead Windows execution
$script:Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$script:LastParsedStatuslineData = $null

function Get-EpochSeconds {
    $epoch = New-Object System.DateTime(1970, 1, 1, 0, 0, 0, [System.DateTimeKind]::Utc)
    return [int64][Math]::Floor(([System.DateTime]::UtcNow - $epoch).TotalSeconds)
}

function Get-StatuslineCacheDir {
    if (-not [string]::IsNullOrWhiteSpace($env:STATUSLINE_CACHE_DIR)) {
        $dir = $env:STATUSLINE_CACHE_DIR.TrimEnd('\', '/')
        if ($dir) { return $dir }
    }
    return (Join-Path ([System.IO.Path]::GetTempPath()) "agy-statusline-cache")
}

function Test-SafeCacheFile {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    try {
        if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $false }
        $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
        if (($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) { return $false }
        return $true
    } catch {
        return $false
    }
}

function Read-CacheFile {
    param([string]$Path)
    if (-not (Test-SafeCacheFile -Path $Path)) { return $null }
    try {
        return [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8)
    } catch {
        return $null
    }
}

function Write-CacheAtomic {
    param(
        [string]$Path,
        [string]$Content
    )
    if ([string]::IsNullOrWhiteSpace($Path)) { return }
    $tmp = "$Path.tmp.$PID.$([Guid]::NewGuid().ToString('N'))"
    try {
        $parent = Split-Path -Parent $Path
        if ($parent) {
            if (-not (Test-Path -LiteralPath $parent -PathType Container)) {
                [System.IO.Directory]::CreateDirectory($parent) | Out-Null
            }
            $parentItem = Get-Item -LiteralPath $parent -Force -ErrorAction Stop
            if (($parentItem.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                return
            }
        }
        [System.IO.File]::WriteAllText($tmp, $Content, $script:Utf8NoBom)
        Move-Item -LiteralPath $tmp -Destination $Path -Force -ErrorAction Stop
    } catch {
        try {
            if (Test-Path -LiteralPath $tmp) {
                Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
            }
        } catch {}
    }
}

function Find-ExecutableInPath {
    param([string[]]$Names)
    if (-not $env:PATH -or -not $Names) { return $null }
    $dirs = $env:PATH.Split([char[]]@([System.IO.Path]::PathSeparator), [System.StringSplitOptions]::RemoveEmptyEntries)
    foreach ($dir in $dirs) {
        $cleanDir = $dir.Trim().Trim('"')
        if (-not $cleanDir) { continue }
        foreach ($name in $Names) {
            try {
                $candidate = Join-Path $cleanDir $name
                if ([System.IO.File]::Exists($candidate)) {
                    return $candidate
                }
            } catch {}
        }
    }
    return $null
}

function Get-JsonProp {
    param(
        $Obj,
        [string]$Key
    )
    if ($null -eq $Obj -or [string]::IsNullOrEmpty($Key)) { return $null }
    $found = $false
    $val = $null
    if ($Obj -is [System.Collections.Generic.Dictionary[string, object]]) {
        $found = $Obj.TryGetValue($Key, [ref]$val)
    } elseif ($Obj -is [System.Collections.IDictionary]) {
        if ($Obj.Contains($Key)) {
            $val = $Obj[$Key]
            $found = $true
        }
    } elseif ($Obj -isnot [string] -and $Obj.PSObject -and $Obj.PSObject.Properties) {
        $prop = $Obj.PSObject.Properties[$Key]
        if ($null -ne $prop) {
            $val = $prop.Value
            $found = $true
        }
    }
    if (-not $found) { return $null }
    if ($val -is [array] -or $val -is [System.Collections.IList]) { return ,$val }
    return $val
}

function ConvertFrom-StatuslineJson {
    param([string]$JsonText)
    if ([string]::IsNullOrWhiteSpace($JsonText) -or $JsonText.Trim() -eq "{}") {
        return @{}
    }
    if ($PSVersionTable.PSVersion.Major -lt 6) {
        if (-not ('System.Web.Script.Serialization.JavaScriptSerializer' -as [type])) {
            Add-Type -AssemblyName System.Web.Extensions -ErrorAction Stop
        }
        $serializer = New-Object System.Web.Script.Serialization.JavaScriptSerializer
        $serializer.MaxJsonLength = 16777216
        return $serializer.DeserializeObject($JsonText)
    }
    return (ConvertFrom-Json $JsonText -ErrorAction Stop)
}

function Parse-GitPorcelainV2 {
    param([string]$Output)
    $branch = ""
    $dirty = $false
    if (-not [string]::IsNullOrEmpty($Output)) {
        foreach ($line in ($Output -split "`r?`n")) {
            if ([string]::IsNullOrEmpty($line)) { continue }
            if ($line.StartsWith("# branch.head ")) {
                $rawBranch = $line.Substring(14)
                $rawBranch = $rawBranch -replace '\x1b\[[0-9;?]*[a-zA-Z]', '' -replace '\x1b\([a-zA-Z]', '' -replace '\x1b', ''
                $rawBranch = ($rawBranch -replace '[\x00-\x1f\x7f]', '').Trim()
                if ($rawBranch -eq "(detached)") {
                    $branch = "HEAD"
                } else {
                    $branch = $rawBranch
                }
            } elseif (-not $line.StartsWith("# ")) {
                $dirty = $true
            }
        }
    }
    return @{ branch = $branch; dirty = $dirty }
}

# Console.In is synchronized and may block before ReadAsync returns a task. A
# StreamReader over the raw stdin stream can wait asynchronously for pipe data.
function Read-StatuslineInput {
    param(
        [System.IO.TextReader]$Reader = $null,
        [int]$TimeoutMilliseconds = 1000
    )

    $parseJson = {
        param([string]$text)
        if ($PSVersionTable.PSVersion.Major -lt 6) {
            if (-not ('System.Web.Script.Serialization.JavaScriptSerializer' -as [type])) {
                Add-Type -AssemblyName System.Web.Extensions -ErrorAction Stop
            }
            $ser = New-Object System.Web.Script.Serialization.JavaScriptSerializer
            $ser.MaxJsonLength = 16777216
            return $ser.DeserializeObject($text)
        }
        return (ConvertFrom-Json $text -ErrorAction Stop)
    }

    try {
        if ($null -eq $Reader) {
            $Reader = [System.IO.StreamReader]::new(
                [Console]::OpenStandardInput(), [System.Text.Encoding]::UTF8, $true
            )
        } else {
            $readerType = $Reader.GetType()
            $readMethod = $readerType.GetMethod("Read", [type[]]@([char[]], [int], [int]))
            $overridesReadToEndOnly = ($readerType.GetMethod("ReadToEnd").DeclaringType -eq $readerType -and `
                ($null -eq $readMethod -or $readMethod.DeclaringType -ne $readerType))

            if ($overridesReadToEndOnly) {
                $readerMethod = $readerType.GetMethod("ReadToEnd")
                $readDelegate = [System.Delegate]::CreateDelegate([System.Func[string]], $Reader, $readerMethod)
                $readTask = [System.Threading.Tasks.Task]::Run([System.Func[string]]$readDelegate)
                if ($readTask.Wait($TimeoutMilliseconds)) {
                    $result = $readTask.Result
                    if (-not [string]::IsNullOrWhiteSpace($result)) {
                        return $result
                    }
                }
                return "{}"
            }
        }

        $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
        $sb = New-Object System.Text.StringBuilder
        $chars = New-Object char[] 4096

        while ($stopwatch.ElapsedMilliseconds -lt $TimeoutMilliseconds) {
            $remainingMs = [int]($TimeoutMilliseconds - $stopwatch.ElapsedMilliseconds)
            if ($remainingMs -le 0) { break }

            $readTask = $Reader.ReadAsync($chars, 0, $chars.Length)
            if (-not $readTask.Wait($remainingMs)) { break }
            $charsRead = $readTask.Result
            if ($charsRead -le 0) { break }

            [void]$sb.Append($chars, 0, $charsRead)
            $accumulated = $sb.ToString().Trim()

            if ($accumulated.StartsWith("{") -and $accumulated.EndsWith("}")) {
                try {
                    $parsed = & $parseJson $accumulated
                    if ($parsed -is [System.Collections.IDictionary] -or ($null -ne $parsed -and $parsed -isnot [string] -and $parsed -isnot [ValueType] -and $parsed -isnot [System.Collections.IList])) {
                        $script:LastParsedStatuslineData = $parsed
                        return $accumulated
                    }
                } catch {
                    # The last brace may close an inner object; keep reading.
                }
            }
        }

        $accumulated = $sb.ToString().Trim()
        if ($accumulated.StartsWith("{") -and $accumulated.EndsWith("}")) {
            try {
                $parsed = & $parseJson $accumulated
                if ($parsed -is [System.Collections.IDictionary] -or ($null -ne $parsed -and $parsed -isnot [string] -and $parsed -isnot [ValueType] -and $parsed -isnot [System.Collections.IList])) {
                    $script:LastParsedStatuslineData = $parsed
                    return $accumulated
                }
            } catch {}
        }
    } catch {
        # A missing, closed, or unreadable stdin should not suppress the whole statusline.
    }

    # Render a minimal idle statusline if the host is warming up or keeps stdin open.
    return "{}"
}

# Read JSON input with a bounded wait. A short delay can happen during CLI startup,
# while an open-but-empty pipe must never block the statusline indefinitely.
$script:LastParsedStatuslineData = $null
if ([Console]::IsInputRedirected) {
    $inputJson = Read-StatuslineInput
} else {
    # Resolve pipeline input only here. A direct automatic-variable reference makes
    # powershell.exe -File consume redirected stdin before the pipe reader sees it.
    try {
        $pipelineInput = Get-Variable -Name input -ValueOnly -ErrorAction Stop
        $inputJson = $pipelineInput | Out-String
    } catch {
        $inputJson = ""
    }
    if ([string]::IsNullOrWhiteSpace($inputJson)) {
        $inputJson = "{}"
    }
}

# Reuse parsed object from Read-StatuslineInput (single-pass JSON parsing); fallback parse once
if ($null -ne $script:LastParsedStatuslineData) {
    $data = $script:LastParsedStatuslineData
} else {
    try {
        $data = ConvertFrom-StatuslineJson $inputJson
    } catch {
        $data = @{}
    }
}

# Helper functions for input hardening & safe type parsing
function Sanitize-String($str) {
    if (-not $str) { return "" }
    $clean = $str.ToString() -replace '\x1b\[[0-9;?]*[a-zA-Z]', '' -replace '\x1b\([a-zA-Z]', '' -replace '\x1b', ''
    $clean = $clean -replace '[\x00-\x1f\x7f]', ''
    return $clean.Trim()
}

function Safe-Int($val, $default = 0) {
    if ($val -eq $null) { return $default }
    if ($val -is [int] -or $val -is [int64] -or $val -is [byte] -or $val -is [int16]) { return [int]$val }
    $res = 0
    if ([int]::TryParse($val.ToString().Trim(), [System.Globalization.NumberStyles]::Integer, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$res)) { return $res }
    return $default
}

function Safe-Int64($val, $default = 0) {
    if ($val -eq $null) { return $default }
    if ($val -is [int64] -or $val -is [int] -or $val -is [byte] -or $val -is [int16]) { return [int64]$val }
    $res = [int64]0
    if ([int64]::TryParse($val.ToString().Trim(), [System.Globalization.NumberStyles]::Integer, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$res)) { return $res }
    return $default
}

function Safe-Double($val, $default = 0.0) {
    if ($val -eq $null) { return $default }
    if ($val -is [double] -or $val -is [float] -or $val -is [decimal] -or $val -is [int] -or $val -is [int64]) { return [double]$val }
    $s = $val.ToString().Trim().Replace(',', '.')
    $res = [double]0.0
    if ([double]::TryParse($s, [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$res)) { return $res }
    return $default
}

function Format-Usd($val) {
    $v = Safe-Double $val -1.0
    if ($v -le 0.0) { return "" }
    if ($v -lt 0.0001) { return '<$0.0001' }
    if ($v -lt 0.00995) {
        $r4 = [Math]::Round([decimal]$v, 4, [System.MidpointRounding]::AwayFromZero)
        return '$' + $r4.ToString("0.0000", [System.Globalization.CultureInfo]::InvariantCulture)
    }
    if ($v -lt 1e15) {
        $r2 = [Math]::Round([decimal]$v, 2, [System.MidpointRounding]::AwayFromZero)
        return '$' + $r2.ToString("0.00", [System.Globalization.CultureInfo]::InvariantCulture)
    }
    return '$' + $v.ToString("0.00", [System.Globalization.CultureInfo]::InvariantCulture)
}

# Extract properties with fallbacks & input hardening
$STATE = if ($data.agent_state) { Sanitize-String $data.agent_state } else { "idle" }
$USED_PCT = if ($data.context_window.used_percentage -ne $null) { Safe-Double $data.context_window.used_percentage 0.0 } else { 0.0 }
$VCS_BRANCH = if ($data.vcs.branch) { Sanitize-String $data.vcs.branch } else { "" }
$VCS_DIRTY = if ($data.vcs.dirty -ne $null) { [bool]$data.vcs.dirty } else { $false }
$VCS_TYPE = if ($data.vcs.type) { Sanitize-String $data.vcs.type } else { "" }
$SANDBOX = if ($data.sandbox.enabled -ne $null) { [bool]$data.sandbox.enabled } else { $false }
$SANDBOX_NET = if ($data.sandbox.allow_network -ne $null) { [bool]$data.sandbox.allow_network } else { $false }
$ARTIFACTS = if ($data.artifact_count -ne $null) { Safe-Int $data.artifact_count 0 } else { 0 }
$rawSubagents = Get-JsonProp $data 'subagents'
$SUBAGENTS = if ($null -ne $rawSubagents -and ($rawSubagents -is [array] -or $rawSubagents -is [System.Collections.IList])) { $rawSubagents.Count } else { 0 }
$BG_TASKS = if ($data.task_count -ne $null) { Safe-Int $data.task_count 0 } else { 0 }
$MODEL_ID = if ($data.model.id) { Sanitize-String $data.model.id } else { "" }
$MODEL_NAME = if ($data.model.display_name) { Sanitize-String $data.model.display_name } else { "" }
$COLS = if ($data.terminal_width -ne $null) { Safe-Int $data.terminal_width 80 } else { 80 }
if ($COLS -le 0) { $COLS = 80 }
$CWD = if ($data.cwd) { Sanitize-String $data.cwd } else { "" }
$CONV_ID = if ($data.conversation_id) { Sanitize-String $data.conversation_id } else { "" }
$CLI_VERSION = if ($data.version) { Sanitize-String $data.version } else { "" }
$PLAN_TIER = if ($data.plan_tier) { Sanitize-String $data.plan_tier } else { "" }
$USER_EMAIL = if ($data.email) { Sanitize-String $data.email } else { "" }
$TURN_INPUT_TOKENS = if ($data.context_window.current_usage.input_tokens -ne $null) { Safe-Int64 $data.context_window.current_usage.input_tokens 0 } else { 0 }
$TURN_OUTPUT_TOKENS = if ($data.context_window.current_usage.output_tokens -ne $null) { Safe-Int64 $data.context_window.current_usage.output_tokens 0 } else { 0 }

# Vim Mode (#62)
$VIM_MODE = if ($data.vim -and $data.vim.mode) { Sanitize-String $data.vim.mode } else { $null }

# Session Cost
$COST_TOTAL = -1.0
$COST_SUBAGENT = 0.0
$COST_ESTIMATED = $false
$rawCost = Get-JsonProp $data 'cost'
if ($null -ne $rawCost -and ($rawCost -is [System.Collections.IDictionary] -or ($rawCost -isnot [string] -and $rawCost.PSObject -and $rawCost.PSObject.Properties))) {
    $rawTotalUsd = Get-JsonProp $rawCost 'total_usd'
    $rawTotalCostUsd = Get-JsonProp $rawCost 'total_cost_usd'
    if ($null -ne $rawTotalUsd) {
        $COST_TOTAL = Safe-Double $rawTotalUsd -1.0
    } elseif ($null -ne $rawTotalCostUsd) {
        $COST_TOTAL = Safe-Double $rawTotalCostUsd -1.0
    }
    $rawSubagentUsd = Get-JsonProp $rawCost 'subagent_usd'
    if ($null -ne $rawSubagentUsd) {
        $COST_SUBAGENT = Safe-Double $rawSubagentUsd 0.0
    }
    $estVal = Get-JsonProp $rawCost 'estimated'
    if ($null -ne $estVal) {
        if ($estVal -eq $true -or ($estVal -is [string] -and $estVal.Trim().ToLower() -eq "true")) {
            $COST_ESTIMATED = $true
        }
    }
}

# Context tokens calculation (Section 5)
$INPUT_TOKENS = if ($data.context_window.total_input_tokens -ne $null) { Safe-Int64 $data.context_window.total_input_tokens 0 } else { 0 }
$OUTPUT_TOKENS = if ($data.context_window.total_output_tokens -ne $null) { Safe-Int64 $data.context_window.total_output_tokens 0 } else { 0 }
$CTX_LIMIT = if ($data.context_window.context_window_size -ne $null) { Safe-Int64 $data.context_window.context_window_size 0 } else { 0 }

$RAW_TOTAL = if ($data.context_window.total_tokens -ne $null) { Safe-Int64 $data.context_window.total_tokens 0 } else { 0 }
if ($data.context_window.used_percentage -ne $null -and $CTX_LIMIT -gt 0 -and $USED_PCT -gt 0) {
    $CTX_USED = [int64][Math]::Round(($USED_PCT * $CTX_LIMIT) / 100.0)
} elseif ($RAW_TOTAL -gt 0) {
    $CTX_USED = $RAW_TOTAL
} elseif ($INPUT_TOKENS -gt 0) {
    $CTX_USED = $INPUT_TOKENS
} else {
    $CTX_USED = $INPUT_TOKENS + $OUTPUT_TOKENS
}

if ($USED_PCT -eq 0 -and $CTX_LIMIT -gt 0 -and $CTX_USED -gt 0) {
    $USED_PCT = [Math]::Round(($CTX_USED / $CTX_LIMIT) * 100, 1)
}
if (($CTX_LIMIT -eq 0 -or $CTX_LIMIT -eq $null) -and $CTX_USED -gt 0 -and $USED_PCT -gt 0) {
    $CTX_LIMIT = [int64][Math]::Floor($CTX_USED * 100 / $USED_PCT)
}
$REM_PCT = if ($data.context_window.remaining_percentage -ne $null) { Safe-Double $data.context_window.remaining_percentage 100.0 } else { 100.0 }

# Quotas
$rawQuota = Get-JsonProp $data 'quota'
$hasQuota = ($null -ne $rawQuota)
$qGemini5h = if ($hasQuota) { Get-JsonProp $rawQuota 'gemini-5h' } else { $null }
$qGeminiWk = if ($hasQuota) { Get-JsonProp $rawQuota 'gemini-weekly' } else { $null }
$qTp5h = if ($hasQuota) { Get-JsonProp $rawQuota '3p-5h' } else { $null }
$qTpWk = if ($hasQuota) { Get-JsonProp $rawQuota '3p-weekly' } else { $null }

$rfGemini5h = if ($null -ne $qGemini5h) { Get-JsonProp $qGemini5h 'remaining_fraction' } else { $null }
$GEMINI_5H = if ($null -ne $rfGemini5h) {
    $rf = Safe-Double $rfGemini5h -1.0
    if ($rf -ge 0.0) { [Math]::Round($rf * 100, 1) } else { -1 }
} else { -1 }

$rfGeminiWk = if ($null -ne $qGeminiWk) { Get-JsonProp $qGeminiWk 'remaining_fraction' } else { $null }
$GEMINI_WK = if ($null -ne $rfGeminiWk) {
    $rf = Safe-Double $rfGeminiWk -1.0
    if ($rf -ge 0.0) { [Math]::Round($rf * 100, 1) } else { -1 }
} else { -1 }

$rfTp5h = if ($null -ne $qTp5h) { Get-JsonProp $qTp5h 'remaining_fraction' } else { $null }
$TP_5H = if ($null -ne $rfTp5h) {
    $rf = Safe-Double $rfTp5h -1.0
    if ($rf -ge 0.0) { [Math]::Round($rf * 100, 1) } else { -1 }
} else { -1 }

$rfTpWk = if ($null -ne $qTpWk) { Get-JsonProp $qTpWk 'remaining_fraction' } else { $null }
$TP_WK = if ($null -ne $rfTpWk) {
    $rf = Safe-Double $rfTpWk -1.0
    if ($rf -ge 0.0) { [Math]::Round($rf * 100, 1) } else { -1 }
} else { -1 }

$rsGemini5h = if ($null -ne $qGemini5h) { Get-JsonProp $qGemini5h 'reset_in_seconds' } else { $null }
$rsGeminiWk = if ($null -ne $qGeminiWk) { Get-JsonProp $qGeminiWk 'reset_in_seconds' } else { $null }
$rsTp5h = if ($null -ne $qTp5h) { Get-JsonProp $qTp5h 'reset_in_seconds' } else { $null }
$rsTpWk = if ($null -ne $qTpWk) { Get-JsonProp $qTpWk 'reset_in_seconds' } else { $null }

$GEMINI_5H_RESET = if ($null -ne $rsGemini5h) { Safe-Int $rsGemini5h -1 } else { -1 }
$GEMINI_WK_RESET = if ($null -ne $rsGeminiWk) { Safe-Int $rsGeminiWk -1 } else { -1 }
$TP_5H_RESET = if ($null -ne $rsTp5h) { Safe-Int $rsTp5h -1 } else { -1 }
$TP_WK_RESET = if ($null -ne $rsTpWk) { Safe-Int $rsTpWk -1 } else { -1 }

# ANSI Helpers
$ESC = [char]27
$R = "$ESC[0m"
$B = "$ESC[1m"
$D = "$ESC[2m"
$I = "$ESC[3m"

$FG_BLACK = "$ESC[30m"
$FG_RED = "$ESC[31m"
$FG_GREEN = "$ESC[32m"
$FG_YELLOW = "$ESC[33m"
$FG_BLUE = "$ESC[34m"
$FG_MAGENTA = "$ESC[35m"
$FG_CYAN = "$ESC[36m"
$FG_WHITE = "$ESC[37m"

$FG_GRAY = "$ESC[90m"
$FG_BRIGHT_RED = "$ESC[91m"
$FG_BRIGHT_GREEN = "$ESC[92m"
$FG_BRIGHT_YELLOW = "$ESC[93m"
$FG_BRIGHT_BLUE = "$ESC[94m"
$FG_BRIGHT_MAGENTA = "$ESC[95m"
$FG_BRIGHT_CYAN = "$ESC[96m"
$FG_BRIGHT_WHITE = "$ESC[97m"

$NUM_COLOR = "${FG_BRIGHT_WHITE}${B}"
$DOT = "${FG_GRAY} | ${R}"

# Timeout Process Helper (reads streams asynchronously to prevent pipe deadlocks)
function Run-WithTimeout {
    param(
        [string]$Command,
        [string[]]$Arguments,
        [int]$TimeoutMs = 1000,
        [ref]$TimedOut = $null
    )
    if ($null -ne $TimedOut) { $TimedOut.Value = $false }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Command
    $psi.Arguments = $Arguments -join " "
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true

    $proc = New-Object System.Diagnostics.Process
    $proc.StartInfo = $psi

    try {
        if ($proc.Start()) {
            $outTask = $proc.StandardOutput.ReadToEndAsync()
            $errTask = $proc.StandardError.ReadToEndAsync()
            if ($proc.WaitForExit($TimeoutMs)) {
                [System.Threading.Tasks.Task]::WaitAll(@($outTask, $errTask), 200) | Out-Null
                if ($proc.ExitCode -eq 0) {
                    return $outTask.Result
                }
                return $null
            } else {
                if ($null -ne $TimedOut) { $TimedOut.Value = $true }
                try { $proc.Kill() } catch {}
            }
        }
    } catch {}
    return $null
}

# VCS detection (Fast path: prefer payload data; fallback to single cached git status --porcelain=v2 probe)
$CACHE_DIR = Get-StatuslineCacheDir
$NOW_EPOCH = Get-EpochSeconds
$GIT_DIR = if ($CWD) { $CWD } else { "." }
if ($SHOW_BRANCH) {
    if ($VCS_BRANCH) {
        if (-not $VCS_TYPE) { $VCS_TYPE = "git" }
    } elseif ([System.IO.Directory]::Exists($GIT_DIR)) {
        $gitCacheHit = $false
        $hasStale = $false
        $staleBranch = ""
        $staleDirty = $false
        $gitCacheFile = $null
        try {
            $fullGitDir = [System.IO.Path]::GetFullPath($GIT_DIR).ToLowerInvariant()
            $sha = [System.Security.Cryptography.SHA256]::Create()
            try {
                $hashBytes = $sha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($fullGitDir))
            } finally {
                $sha.Dispose()
            }
            $dirHash = ([System.BitConverter]::ToString($hashBytes)).Replace("-", "").ToLowerInvariant().Substring(0, 16)
            $gitCacheFile = Join-Path $CACHE_DIR "agy_git_${dirHash}.cache"
            $cachedGit = Read-CacheFile -Path $gitCacheFile
            if ($null -ne $cachedGit -and $cachedGit.Trim() -match '^([0-9]{1,18})\|([01])\|(.*)$') {
                $cachedEpoch = [int64]$Matches[1]
                $staleDirty = ($Matches[2] -eq "1")
                $staleBranch = $Matches[3]
                $hasStale = $true
                $gitAge = $NOW_EPOCH - $cachedEpoch
                if ($gitAge -ge 0 -and $gitAge -le 4) {
                    $VCS_BRANCH = $staleBranch
                    $VCS_DIRTY = $staleDirty
                    $VCS_TYPE = if ($VCS_BRANCH) { "git" } else { "" }
                    $gitCacheHit = $true
                }
            }
        } catch {}

        if (-not $gitCacheHit) {
            $gitDirArg = $GIT_DIR.Replace('\', '/')
            $gitTimedOut = $false
            $gitOut = Run-WithTimeout -Command "git" -Arguments @("--no-optional-locks", "-C", "`"$gitDirArg`"", "status", "--porcelain=v2", "--branch", "-uno") -TimeoutMs 1000 -TimedOut ([ref]$gitTimedOut)
            if ($null -ne $gitOut) {
                $parsedGit = Parse-GitPorcelainV2 -Output $gitOut
                $VCS_BRANCH = $parsedGit.branch
                $VCS_DIRTY = [bool]$parsedGit.dirty
                $VCS_TYPE = if ($VCS_BRANCH) { "git" } else { "" }
                if ($gitCacheFile) {
                    $dirtyFlag = if ($VCS_DIRTY) { "1" } else { "0" }
                    Write-CacheAtomic -Path $gitCacheFile -Content "${NOW_EPOCH}|${dirtyFlag}|${VCS_BRANCH}"
                }
            } elseif ($gitTimedOut -and $hasStale) {
                $VCS_BRANCH = $staleBranch
                $VCS_DIRTY = $staleDirty
                $VCS_TYPE = if ($VCS_BRANCH) { "git" } else { "" }
            } elseif (-not $gitTimedOut) {
                $VCS_BRANCH = ""
                $VCS_DIRTY = $false
                $VCS_TYPE = ""
                if ($gitCacheFile) {
                    Write-CacheAtomic -Path $gitCacheFile -Content "${NOW_EPOCH}|0|"
                }
            }
        }
    }
}

# Format percentages
$PCT_FMT = $USED_PCT.ToString("0.0", [System.Globalization.CultureInfo]::InvariantCulture)
$PCT_INT = [int][Math]::Floor($USED_PCT)

# Formatting helpers
function human_format($num) {
    if ($num -eq $null -or $num -eq 0) { return "0" }
    $d = [double]$num
    if ($d -ge 1000000.0) {
        $val = [Math]::Round($d / 1000000.0, 1)
        return $val.ToString("0.0", [System.Globalization.CultureInfo]::InvariantCulture) + "M"
    }
    if ($d -ge 1000.0) {
        $val = [Math]::Round($d / 1000.0, 1)
        return $val.ToString("0.0", [System.Globalization.CultureInfo]::InvariantCulture) + "K"
    }
    return $num.ToString()
}

$INPUT_TOK_FMT = human_format $INPUT_TOKENS
$OUTPUT_TOK_FMT = human_format $OUTPUT_TOKENS
$CTX_LIMIT_FMT = human_format $CTX_LIMIT
$CTX_USED_FMT = human_format $CTX_USED
$TURN_INPUT_FMT = human_format $TURN_INPUT_TOKENS
$TURN_OUTPUT_FMT = human_format $TURN_OUTPUT_TOKENS

function shorten_path($path) {
    if (-not $path) { return "" }
    $homeDir = if ($env:USERPROFILE) { $env:USERPROFILE } else { $env:HOME }
    if ($homeDir -and $path.StartsWith($homeDir)) {
        $path = "~" + $path.Substring($homeDir.Length)
    }
    $leaf = Split-Path $path -Leaf
    if (-not $leaf) { $leaf = $path }
    if ($leaf.Length -gt 18) {
        $leaf = $leaf.Substring(0, 15) + "..."
    }
    if ($path.Length -gt 25) {
        return "..." + $leaf
    }
    return $path
}
$CWD_SHORT = shorten_path $CWD

if ($USE_CLASSIC_ICONS) {
    $DOT_L1 = "${FG_GRAY} ╱ ${R}"
    $DOT_L2 = "${FG_GRAY} · ${R}"
    $ICON_READY = "●"
    $ICON_THINKING = "◆"
    $ICON_WORKING = "⚙"
    $ICON_TOOL = "🔧"
    $ICON_STATE_UNKNOWN = "⏳"
    $ICON_VCS = "╱"
    $ICON_MODEL = ""
    $ICON_SANDBOX_NET = "ON (net)"
    $ICON_SANDBOX_NONET = "ON (no-net)"
    $ICON_SANDBOX_OFF = "OFF"
    $ICON_CONTEXT_BAR = "ctx"
    $ICON_ARTIFACTS = "artifacts"
    $ICON_SUBAGENTS = "subagents"
    $ICON_TASKS = "tasks"
    $ICON_DIR = "╱"
    $ICON_CONV = "╱"
    $ICON_TOK_SUM = ""
    $ICON_COST = "cost"
    $ICON_RESET = "⌛"
    $ICON_AC = "AC"
    $ICON_BAT = "BAT"
} else {
    $DOT_L1 = "${FG_GRAY} | ${R}"
    $DOT_L2 = "${FG_GRAY} | ${R}"
    $ICON_READY = ""
    $ICON_THINKING = "󰟷"
    $ICON_WORKING = ""
    $ICON_TOOL = ""
    $ICON_STATE_UNKNOWN = ""
    $ICON_VCS = ""
    $ICON_MODEL = ""
    $ICON_SANDBOX_NET = "󰒙"
    $ICON_SANDBOX_NONET = "󰴴"
    $ICON_SANDBOX_OFF = "󰦜"
    $ICON_CONTEXT_BAR = "󱍏"
    $ICON_ARTIFACTS = ""
    $ICON_SUBAGENTS = "󱙺"
    $ICON_TASKS = ""
    $ICON_DIR = ""
    $ICON_CONV = "󰍪"
    $ICON_TOK_SUM = ""
    $ICON_COST = ""
    $ICON_RESET = "⌛️"
    $ICON_AC = "󰚥"
    $ICON_BAT = "🔋"
}

function visible_len($str) {
    if (-not $str) { return 0 }
    $stripped = $str -replace '\x1b\[[0-9;?]*[a-zA-Z]', '' -replace '\x1b\([a-zA-Z]', '' -replace '\x1b', ''
    return $stripped.Length
}

function Format-Line1($segments) {
    if (-not $segments -or $segments.Count -eq 0) { return "" }
    $res = ""
    for ($i = 0; $i -lt $segments.Count; $i++) {
        $item = $segments[$i]
        $txt = if ($item -is [hashtable] -or ($item.PSObject -and $item.PSObject.Properties['text'])) { $item.text } else { $item.ToString() }
        if (-not $txt) { continue }
        if ($res.Length -eq 0) {
            if ($txt.StartsWith("$ESC")) {
                if ($txt -match '\x1b\[1m ') {
                    $res = $txt
                } else {
                    $res = " " + $txt
                }
            } else {
                $res = " " + $txt
            }
        } else {
            $res += "${DOT_L1}${txt}"
        }
    }
    return $res
}

function to_ansi_color($code) {
    switch ($code) {
        "220" { return $FG_YELLOW }
        "75"  { return $FG_BRIGHT_CYAN }
        "37"  { return $FG_CYAN }
        "135" { return $FG_MAGENTA }
        "76"  { return $FG_GREEN }
        "197" { return $FG_RED }
        "214" { return $FG_BRIGHT_YELLOW }
        "244" { return $FG_GRAY }
        default { return "" }
    }
}

function make_badge($icon, $val, $icon_color) {
    $bg_color = "236"
    if ($USE_CLASSIC_ICONS) {
        $ansi_c = to_ansi_color $icon_color
        if ($icon -eq $val) {
            return "${ansi_c}${val}${R}"
        } else {
            return "${ansi_c}${icon} ${NUM_COLOR}${val}${R}"
        }
    } else {
        return "$ESC[38;5;${bg_color}m$ESC[48;5;${bg_color}m$ESC[38;5;${icon_color}m${icon} $ESC[38;5;255m${B}${val}${R}$ESC[38;5;${bg_color}m${R}"
    }
}

# Version (>= 120 cols)
$CLI_VER_FMT = ""
if ($SHOW_VERSION -and $CLI_VERSION -and $COLS -ge 120) {
    $ver = $CLI_VERSION
    if ($ver.Length -gt 16) { $ver = $ver.Substring(0, 13) + "..." }
    $CLI_VER_FMT = "${FG_GRAY}v${ver}${R}"
}

# User Plan & Account (>= 130 cols)
$USER_FMT = ""
if ($SHOW_ACCOUNT -and ($PLAN_TIER -or $USER_EMAIL) -and $COLS -ge 130) {
    $userInfo = ""
    if ($PLAN_TIER -and $USER_EMAIL) {
        $userInfo = "${PLAN_TIER} (${USER_EMAIL})"
    } elseif ($PLAN_TIER) {
        $userInfo = $PLAN_TIER
    } else {
        $userInfo = $USER_EMAIL
    }
    if ($userInfo.Length -gt 25) {
        $userInfo = $userInfo.Substring(0, 22) + "..."
    }
    if ($USE_CLASSIC_ICONS) {
        $USER_FMT = "${FG_GRAY}${userInfo}${R}"
    } else {
        $USER_FMT = "${FG_GRAY}󰇮 ${userInfo}${R}"
    }
}

# Hostname and Tailscale IP (>= 110 cols; Tailscale IP cached 60s without Get-Command module discovery)
$HOST_NAME = ""
$TS_IP = ""
$HOST_FMT = ""
if ($SHOW_HOST -and $COLS -ge 110) {
    try { $HOST_NAME = [System.Net.Dns]::GetHostName() } catch {}
    $tsCacheFile = Join-Path $CACHE_DIR "agy_ts_ip.cache"
    $tsCacheHit = $false
    $cachedTs = Read-CacheFile -Path $tsCacheFile
    if ($null -ne $cachedTs -and $cachedTs.Trim() -match '^([0-9.]*):([0-9]{1,18})$') {
        $tsEpoch = [int64]$Matches[2]
        $tsAge = $NOW_EPOCH - $tsEpoch
        if ($tsAge -ge 0 -and $tsAge -le 60) {
            $TS_IP = $Matches[1]
            $tsCacheHit = $true
        }
    }
    if (-not $tsCacheHit) {
        $tsExe = Find-ExecutableInPath -Names @("tailscale.exe", "tailscale")
        if ($tsExe) {
            $tsOut = Run-WithTimeout -Command $tsExe -Arguments @("ip", "-4") -TimeoutMs 1000
            if ($tsOut) {
                $tsTrim = $tsOut.Trim()
                if ($tsTrim -match '^(\d{1,3}(?:\.\d{1,3}){3})\b') {
                    $TS_IP = $Matches[1]
                }
            }
        }
        Write-CacheAtomic -Path $tsCacheFile -Content "${TS_IP}:${NOW_EPOCH}"
    }
    if ($HOST_NAME) {
        $hostDetails = $HOST_NAME
        if ($TS_IP) {
            $hostDetails = "${HOST_NAME} (${TS_IP})"
        }
        if ($hostDetails.Length -gt 25) {
            $hostDetails = $hostDetails.Substring(0, 22) + "..."
        }
        if ($USE_CLASSIC_ICONS) {
            $HOST_FMT = "${FG_BRIGHT_BLUE}${hostDetails}${R}"
        } else {
            $HOST_FMT = "${FG_BRIGHT_BLUE}󰒋 ${hostDetails}${R}"
        }
    }
}

# Power Status (cached 30s to avoid cold-loading System.Windows.Forms on every refresh)
$POWER_FMT = ""
if ($SHOW_POWER) {
    try {
        $pwrCacheFile = Join-Path $CACHE_DIR "agy_power.cache"
        $pwrCacheHit = $false
        $cachedPwr = Read-CacheFile -Path $pwrCacheFile
        if ($null -ne $cachedPwr -and $cachedPwr.Trim() -match '^([0-9]{1,18})\|(ac|bat|none)\|([0-9]{0,3})$') {
            $pwrEpoch = [int64]$Matches[1]
            $pwrAge = $NOW_EPOCH - $pwrEpoch
            if ($pwrAge -ge 0 -and $pwrAge -le 30) {
                $pwrState = $Matches[2]
                $pwrCap = $Matches[3]
                if ($pwrState -eq "ac") {
                    $POWER_FMT = (make_badge $ICON_AC "AC" "76")
                } elseif ($pwrState -eq "bat") {
                    $lbl = if ($pwrCap -ne "") { "${pwrCap}%" } else { "BAT" }
                    $POWER_FMT = (make_badge $ICON_BAT $lbl "214")
                }
                $pwrCacheHit = $true
            }
        }

        if (-not $pwrCacheHit) {
            $ac_online = $null
            $bat_cap = $null
            $has_battery = $false

            # 1. Primary: .NET SystemInformation PowerStatus (Works in Windows PowerShell 5.1 & Core on Windows)
            try {
                if (-not ([System.Management.Automation.PSTypeName]'System.Windows.Forms.SystemInformation').Type) {
                    Add-Type -AssemblyName System.Windows.Forms -ErrorAction SilentlyContinue
                }
                if (([System.Management.Automation.PSTypeName]'System.Windows.Forms.SystemInformation').Type) {
                    $pStatus = [System.Windows.Forms.SystemInformation]::PowerStatus
                    if ($pStatus) {
                        $lineStatus = $pStatus.PowerLineStatus.ToString()
                        if ($lineStatus -eq "Online") {
                            $ac_online = $true
                        } elseif ($lineStatus -eq "Offline") {
                            $ac_online = $false
                        }
                        $chargeStatus = $pStatus.BatteryChargeStatus
                        if (-not $chargeStatus.HasFlag([System.Windows.Forms.BatteryChargeStatus]::NoSystemBattery)) {
                            $has_battery = $true
                            $pct = [int][Math]::Round($pStatus.BatteryLifePercent * 100)
                            if ($pct -ge 0 -and $pct -le 100) {
                                $bat_cap = $pct
                            }
                        }
                    }
                }
            } catch {}

            # 2. Secondary fallback: root/wmi:BatteryStatus (AC line online check)
            if ($ac_online -eq $null) {
                try {
                    $wmiBat = Get-CimInstance -Namespace root/wmi -ClassName BatteryStatus -ErrorAction SilentlyContinue
                    if ($wmiBat) {
                        $firstBat = if ($wmiBat -is [array]) { $wmiBat[0] } else { $wmiBat }
                        if ($firstBat.PowerOnline -ne $null) {
                            $ac_online = [bool]$firstBat.PowerOnline
                            $has_battery = $true
                        }
                    }
                } catch {}
            }

            # 3. Tertiary fallback: Win32_Battery
            if ($ac_online -eq $null) {
                try {
                    $win32Bat = Get-CimInstance -ClassName Win32_Battery -ErrorAction SilentlyContinue
                    if ($win32Bat) {
                        $has_battery = $true
                        $bObj = if ($win32Bat -is [array]) { $win32Bat[0] } else { $win32Bat }
                        $st = [int]$bObj.BatteryStatus
                        if ($bObj.EstimatedChargeRemaining -ne $null) {
                            $bat_cap = [int]$bObj.EstimatedChargeRemaining
                        }
                        # 3=Fully Charged, 6,7,8,9=Charging -> AC Online
                        if ($st -in 3, 6, 7, 8, 9) {
                            $ac_online = $true
                        } elseif ($st -in 1, 2, 4, 5) {
                            $ac_online = $false
                        }
                    }
                } catch {}
            }

            # Desktop PC without battery
            if ($ac_online -eq $null -and -not $has_battery) {
                $ac_online = $true
            }

            $cacheState = "none"
            $cacheCap = ""
            if ($ac_online -eq $true) {
                $POWER_FMT = (make_badge $ICON_AC "AC" "76")
                $cacheState = "ac"
            } elseif ($has_battery -or $ac_online -eq $false) {
                $lbl = if ($bat_cap -ne $null -and $bat_cap -ge 0) { "${bat_cap}%" } else { "BAT" }
                $POWER_FMT = (make_badge $ICON_BAT $lbl "214")
                $cacheState = "bat"
                if ($bat_cap -ne $null -and $bat_cap -ge 0 -and $bat_cap -le 100) {
                    $cacheCap = "$bat_cap"
                }
            }
            Write-CacheAtomic -Path $pwrCacheFile -Content "${NOW_EPOCH}|${cacheState}|${cacheCap}"
        }
    } catch {}
}

# State Indicator
$S = ""
if ($SHOW_STATE) {
    switch ($STATE) {
        "idle"     { $S = "${FG_BRIGHT_GREEN}${B} ${ICON_READY} READY${R}" }
        "thinking" { $S = "${FG_BRIGHT_YELLOW}${B} ${ICON_THINKING} THINKING${R}" }
        "working"  { $S = "${FG_BRIGHT_CYAN}${B} ${ICON_WORKING} WORKING${R}" }
        "tool_use" { $S = "${FG_BRIGHT_MAGENTA}${B} ${ICON_TOOL} TOOL${R}" }
        default    { $S = "${FG_WHITE}${B} ${ICON_STATE_UNKNOWN} $($STATE.ToUpper())${R}" }
    }
}

# Vim Mode (#62)
$VIM_FMT = ""
if ($SHOW_VIM -and $VIM_MODE) {
    $vim_mode_upper = $VIM_MODE.ToUpper()
    $vim_color = $FG_BRIGHT_CYAN
    switch -Wildcard ($vim_mode_upper) {
        "NORMAL"        { $vim_color = $FG_BRIGHT_BLUE }
        "INSERT"        { $vim_color = $FG_BRIGHT_GREEN }
        "VISUAL*"       { $vim_color = $FG_BRIGHT_MAGENTA }
        default         { $vim_color = $FG_BRIGHT_CYAN }
    }
    if ($USE_CLASSIC_ICONS) {
        $VIM_FMT = "${vim_color}[${VIM_MODE}]${R}"
    } else {
        $VIM_FMT = "${vim_color}${B}[${VIM_MODE}]${R}"
    }
}

# VCS Branch details
$V = ""
if ($SHOW_BRANCH -and $VCS_BRANCH) {
    $max_b = if ($COLS -lt 90) { 16 } elseif ($COLS -lt 120) { 24 } else { 35 }
    $b_name = $VCS_BRANCH
    if ($b_name.Length -gt $max_b) {
        $b_name = $b_name.Substring(0, $max_b - 3) + "..."
    }
    if ($VCS_DIRTY -eq $true) {
        if ($USE_CLASSIC_ICONS) {
            $V = "${FG_BRIGHT_RED}${b_name}${FG_BRIGHT_YELLOW}*${R}"
        } else {
            $V = "${R}${FG_BRIGHT_RED}${ICON_VCS} ${b_name}${FG_BRIGHT_YELLOW}*${R}"
        }
    } else {
        if ($USE_CLASSIC_ICONS) {
            $V = "${FG_BRIGHT_BLUE}${b_name}${R}"
        } else {
            $V = "${R}${FG_BRIGHT_BLUE}${ICON_VCS} ${b_name}${R}"
        }
    }
}

# Model details
$disp = if ($MODEL_NAME) { $MODEL_NAME } else { $MODEL_ID }
$M = ""
if ($SHOW_MODEL -and $disp) {
    $max_m = if ($COLS -lt 90) { 16 } elseif ($COLS -lt 120) { 24 } else { 35 }
    if ($disp.Length -gt $max_m) {
        $disp = $disp.Substring(0, $max_m - 3) + "..."
    }
    if ($USE_CLASSIC_ICONS) {
        $M = "${FG_BRIGHT_MAGENTA}${I}${disp}${R}"
    } else {
        $M = "${FG_BRIGHT_MAGENTA}${I}${ICON_MODEL} ${disp}${R}"
    }
}

# Sandbox Badge
$SB = ""
if ($SANDBOX -eq $true) {
    if ($SANDBOX_NET -eq $true) {
        $SB = "${FG_GREEN}${ICON_SANDBOX_NET} ON (net)${R}"
    } else {
        $SB = "${FG_GREEN}${ICON_SANDBOX_NONET} ON (no-net)${R}"
    }
} else {
    if ($USE_CLASSIC_ICONS) {
        $SB = "${FG_GRAY}sandbox off${R}"
    } else {
        $SB = "${FG_RED}${ICON_SANDBOX_OFF} OFF${R}"
    }
}

# Context bar (wide bar requires >= 235 cols)
$BAR_LEN = if ($COLS -ge 235) { 20 } else { 10 }
$FILLED = [int][Math]::Floor(($PCT_INT * $BAR_LEN) / 100)
$REMAINDER = ($PCT_INT * $BAR_LEN) % 100

$FILL_COLOR = $FG_YELLOW
if ($PCT_INT -ge 90) { $FILL_COLOR = $FG_BRIGHT_RED }
elseif ($PCT_INT -ge 60) { $FILL_COLOR = $FG_BRIGHT_YELLOW }

if ($USE_CLASSIC_ICONS) {
    $BAR = ""
    for ($i = 0; $i -lt $BAR_LEN; $i++) {
        if ($i -lt $FILLED) {
            $BAR += "█"
        } elseif ($i -eq $FILLED) {
            if ($REMAINDER -ge 75) { $BAR += "▓" }
            elseif ($REMAINDER -ge 50) { $BAR += "▒" }
            elseif ($REMAINDER -ge 25) { $BAR += "░" }
            else { $BAR += "·" }
        } else {
            $BAR += "·"
        }
    }
    if ($CTX_LIMIT -gt 0) {
        $CTX_BAR = "${FG_GRAY}ctx ${FILL_COLOR}${BAR} ${NUM_COLOR}${PCT_FMT}%${R} ${FG_GRAY}(${CTX_USED_FMT}/${CTX_LIMIT_FMT})${R}"
    } elseif ($CTX_USED -gt 0) {
        $CTX_BAR = "${FG_GRAY}ctx ${FILL_COLOR}${BAR} ${NUM_COLOR}${PCT_FMT}%${R} ${FG_GRAY}(${CTX_USED_FMT})${R}"
    } else {
        $CTX_BAR = "${FG_GRAY}ctx ${FILL_COLOR}${BAR} ${NUM_COLOR}${PCT_FMT}%${R}"
    }
} else {
    $label_bg = "236"
    $bar_bg = "235"
    if ($PCT_INT -ge 90) { $bar_c = "197" } else { $bar_c = "214" }
    $BAR = ""
    for ($i = 0; $i -lt $BAR_LEN; $i++) {
        if ($i -lt $FILLED) {
            $BAR += "$ESC[38;5;${bar_c}m█$ESC[0m"
        } elseif ($i -eq $FILLED) {
            if ($REMAINDER -ge 75) { $BAR += "$ESC[38;5;${bar_c}m▓$ESC[0m" }
            elseif ($REMAINDER -ge 50) { $BAR += "$ESC[38;5;${bar_c}m▒$ESC[0m" }
            else { $BAR += "$ESC[38;5;${bar_c}m░$ESC[0m" }
        } else {
            $BAR += "$ESC[38;5;236m░$ESC[0m"
        }
    }
    if ($CTX_LIMIT -gt 0) {
        $CTX_BAR = "$ESC[38;5;${label_bg}m$ESC[48;5;${label_bg}m$ESC[38;5;220m${ICON_CONTEXT_BAR} ctx$ESC[48;5;${bar_bg}m ${BAR}$ESC[48;5;${label_bg}m $ESC[38;5;220m$ESC[1m${PCT_FMT}%$ESC[22m $ESC[38;5;250m(${CTX_USED_FMT}/${CTX_LIMIT_FMT})$ESC[0m$ESC[38;5;${label_bg}m$ESC[0m"
    } elseif ($CTX_USED -gt 0) {
        $CTX_BAR = "$ESC[38;5;${label_bg}m$ESC[48;5;${label_bg}m$ESC[38;5;220m${ICON_CONTEXT_BAR} ctx$ESC[48;5;${bar_bg}m ${BAR}$ESC[48;5;${label_bg}m $ESC[38;5;220m$ESC[1m${PCT_FMT}%$ESC[22m $ESC[38;5;250m(${CTX_USED_FMT})$ESC[0m$ESC[38;5;${label_bg}m$ESC[0m"
    } else {
        $CTX_BAR = "$ESC[38;5;${label_bg}m$ESC[48;5;${label_bg}m$ESC[38;5;220m${ICON_CONTEXT_BAR} ctx$ESC[48;5;${bar_bg}m ${BAR}$ESC[48;5;${label_bg}m $ESC[38;5;220m$ESC[1m${PCT_FMT}%$ESC[0m$ESC[38;5;${label_bg}m$ESC[0m"
    }
}

# Stats badges
if ($USE_CLASSIC_ICONS) {
    $ART_FMT = "${FG_GRAY}artifacts ${NUM_COLOR}${ARTIFACTS}${R}"
    $SUB_FMT = "${FG_GRAY}subagents ${NUM_COLOR}${SUBAGENTS}${R}"
    $BG_FMT = "${FG_GRAY}tasks ${NUM_COLOR}${BG_TASKS}${R}"
} else {
    $ART_FMT = (make_badge $ICON_ARTIFACTS $ARTIFACTS "75")
    $SUB_FMT = (make_badge $ICON_SUBAGENTS $SUBAGENTS "37")
    $BG_FMT = (make_badge $ICON_TASKS $BG_TASKS "135")
}

$COST_FMT = ""
if ($SHOW_COST -and $COST_TOTAL -gt 0.0) {
    $costTotalStr = Format-Usd $COST_TOTAL
    if ($costTotalStr) {
        $costLabel = if ($COST_ESTIMATED) { "~$costTotalStr" } else { $costTotalStr }
        $costSubStr = Format-Usd $COST_SUBAGENT
        if ($costSubStr) {
            $costLabel = "$costLabel | sub: $costSubStr"
        }
        $costRounded = if ($COST_TOTAL -lt 1e15) { [double][Math]::Round([decimal]$COST_TOTAL, 2, [System.MidpointRounding]::AwayFromZero) } else { $COST_TOTAL }
        $costColor = "76"
        if ($costRounded -ge 5.0) {
            $costColor = "197"
        } elseif ($costRounded -ge 1.0) {
            $costColor = "214"
        }
        $COST_FMT = (make_badge $ICON_COST $costLabel $costColor)
    }
}

$DIR_FMT = ""
if ($SHOW_DIR -and $CWD_SHORT) {
    if ($USE_CLASSIC_ICONS) {
        $DIR_FMT = "${FG_CYAN}${CWD_SHORT}${R}"
    } else {
        $DIR_FMT = "${FG_CYAN}${ICON_DIR} ${CWD_SHORT}${R}"
    }
}

$CONV_FMT = ""
if ($SHOW_CONV -and $CONV_ID -and $COLS -ge 80) {
    $short_conv = $CONV_ID.Substring(0, [Math]::Min(8, $CONV_ID.Length))
    if ($USE_CLASSIC_ICONS) {
        $CONV_FMT = "${FG_GRAY}${short_conv}${R}"
    } else {
        $CONV_FMT = "${FG_GRAY}${ICON_CONV} ${short_conv}${R}"
    }
}

# Quota bars
function format_reset_time($sec) {
    if ($sec -eq $null -or $sec -le 0) { return "" }
    $days = [int][Math]::Floor($sec / 86400)
    $rem = $sec % 86400
    $hours = [int][Math]::Floor($rem / 3600)
    $rem = $rem % 3600
    $mins = [int][Math]::Floor($rem / 60)

    if ($days -gt 0) {
        if ($hours -gt 0) { return "${days}d ${hours}h" }
        return "${days}d"
    }
    if ($hours -gt 0) {
        if ($mins -gt 0) { return "${hours}h ${mins}m" }
        return "${hours}h"
    }
    if ($mins -gt 0) { return "${mins}m" }
    return "<1m"
}

function make_quota_bar($val, $label, $bar_color, $reset_sec) {
    $reset_label = " ${ICON_RESET} "
    $separator = if ($USE_CLASSIC_ICONS) { "${FG_GRAY} · ${R}" } else { "${FG_GRAY}| ${R}" }

    if ($val -eq $null -or $val -lt 0) {
        $bar = ""
        for ($i = 0; $i -lt 20; $i++) {
            if ($USE_CLASSIC_ICONS) { $bar += "·" } else { $bar += "░" }
        }
        return "${separator}${FG_BRIGHT_WHITE}${B}${label}${R} ${FG_GRAY}${bar} N/A${R}"
    }

    $val_int = [int][Math]::Floor($val)
    $text_color = $FG_BRIGHT_GREEN
    if ($val_int -lt 20) { $text_color = $FG_BRIGHT_RED }
    elseif ($val_int -lt 50) { $text_color = $FG_BRIGHT_YELLOW }

    $bar_len = if ($COLS -ge 235) { 15 } else { 8 }
    $filled = [int][Math]::Floor(($val_int * $bar_len) / 100)
    $remainder = ($val_int * $bar_len) % 100

    $bar = ""
    for ($i = 0; $i -lt $bar_len; $i++) {
        if ($i -lt $filled) {
            if ($USE_CLASSIC_ICONS) {
                $bar += "█"
            } else {
                $bar += "${bar_color}█${R}"
            }
        } elseif ($i -eq $filled) {
            if ($USE_CLASSIC_ICONS) {
                if ($remainder -ge 75) { $bar += "▓" }
                elseif ($remainder -ge 50) { $bar += "▒" }
                elseif ($remainder -ge 25) { $bar += "░" }
                else { $bar += "·" }
            } else {
                if ($remainder -ge 75) { $bar += "${bar_color}▓${R}${FG_GRAY}" }
                elseif ($remainder -ge 50) { $bar += "${bar_color}▒${R}${FG_GRAY}" }
                elseif ($remainder -ge 25) { $bar += "${bar_color}░${R}${FG_GRAY}" }
                else { $bar += "${FG_GRAY}░${R}" }
            }
        } else {
            if ($USE_CLASSIC_ICONS) {
                $bar += "·"
            } else {
                $bar += "${FG_GRAY}░${R}"
            }
        }
    }

    $reset_str = ""
    $t = format_reset_time $reset_sec
    if ($t) { $reset_str = "${reset_label}${t}" }

    $val_fmt = [int][Math]::Round($val)
    if ($USE_CLASSIC_ICONS) {
        return "${separator}${FG_BRIGHT_WHITE}${B}${label}${R} ${bar_color}${bar}${R} ${text_color}${val_fmt}%${R}${reset_str}"
    } else {
        return "${separator}${FG_BRIGHT_WHITE}${B}${label}${R} ${bar} ${text_color}${val_fmt}%${R}${reset_str}"
    }
}

# Determine active quota based on model-aware prioritization
$is3P = $false
$modelToCheck = "$MODEL_ID $MODEL_NAME"
if ($modelToCheck -match '(?i)(claude|gpt|anthropic|openai|\bo1\b|\bo3\b|3p)') {
    $is3P = $true
}

if ($is3P) {
    if (($TP_5H -ne $null -and $TP_5H -ne -1) -or ($TP_WK -ne $null -and $TP_WK -ne -1)) {
        $Q_5H = $TP_5H
        $Q_WK = $TP_WK
        $Q_5H_R = $TP_5H_RESET
        $Q_WK_R = $TP_WK_RESET
    } elseif (($GEMINI_5H -ne $null -and $GEMINI_5H -ne -1) -or ($GEMINI_WK -ne $null -and $GEMINI_WK -ne -1)) {
        $Q_5H = $GEMINI_5H
        $Q_WK = $GEMINI_WK
        $Q_5H_R = $GEMINI_5H_RESET
        $Q_WK_R = $GEMINI_WK_RESET
    } else {
        $Q_5H = -1
        $Q_WK = -1
        $Q_5H_R = -1
        $Q_WK_R = -1
    }
} else {
    if (($GEMINI_5H -ne $null -and $GEMINI_5H -ne -1) -or ($GEMINI_WK -ne $null -and $GEMINI_WK -ne -1)) {
        $Q_5H = $GEMINI_5H
        $Q_WK = $GEMINI_WK
        $Q_5H_R = $GEMINI_5H_RESET
        $Q_WK_R = $GEMINI_WK_RESET
    } elseif (($TP_5H -ne $null -and $TP_5H -ne -1) -or ($TP_WK -ne $null -and $TP_WK -ne -1)) {
        $Q_5H = $TP_5H
        $Q_WK = $TP_WK
        $Q_5H_R = $TP_5H_RESET
        $Q_WK_R = $TP_WK_RESET
    } else {
        $Q_5H = -1
        $Q_WK = -1
        $Q_5H_R = -1
        $Q_WK_R = -1
    }
}

# Right-align helper
function print_right_aligned($left, $right, $total_cols) {
    $left_vis = visible_len $left
    $right_vis = visible_len $right
    $pad = $total_cols - $left_vis - $right_vis
    if ($pad -lt 1) { $pad = 1 }
    $spaces = " " * $pad
    return "${left}${spaces}${right}"
}

# Assemble active Line 1 segments dynamically
$ACTIVE_L1 = @()
if ($S) { $ACTIVE_L1 += @{ name = "state"; text = $S } }
if ($VIM_FMT) { $ACTIVE_L1 += @{ name = "vim"; text = $VIM_FMT } }
if ($V) { $ACTIVE_L1 += @{ name = "branch"; text = $V } }
if ($M) { $ACTIVE_L1 += @{ name = "model"; text = $M } }
if ($DIR_FMT) { $ACTIVE_L1 += @{ name = "dir"; text = $DIR_FMT } }
if ($CONV_FMT) { $ACTIVE_L1 += @{ name = "conv"; text = $CONV_FMT } }
if ($HOST_FMT) { $ACTIVE_L1 += @{ name = "host"; text = $HOST_FMT } }
if ($USER_FMT) { $ACTIVE_L1 += @{ name = "account"; text = $USER_FMT } }
if ($CLI_VER_FMT) { $ACTIVE_L1 += @{ name = "version"; text = $CLI_VER_FMT } }

# Responsive layout protection: ensure LINE1 never wraps on widths 60-255
$max_l1 = if ($USE_CLASSIC_ICONS) { $COLS - 1 } else { $COLS - 3 }
$drop_priority = @("account", "version", "host", "conv", "dir", "model", "branch", "vim")
foreach ($drop_name in $drop_priority) {
    if ((visible_len (Format-Line1 $ACTIVE_L1)) -le $max_l1 -or $ACTIVE_L1.Count -le 1) {
        break
    }
    $ACTIVE_L1 = @($ACTIVE_L1 | Where-Object { $_.name -ne $drop_name })
}
$LINE1 = Format-Line1 $ACTIVE_L1

$BADGE_LIST = @()
if ($SHOW_CONTEXT_USAGE -and $CTX_BAR) { $BADGE_LIST += $CTX_BAR }
if ($SHOW_TOKENS_USAGE -and $CTX_USED -gt 0) {
    $turn_str = ""
    if (($TURN_INPUT_TOKENS -gt 0 -or $TURN_OUTPUT_TOKENS -gt 0) -and $COLS -ge 100) {
        $turn_str = " | turn: +${TURN_INPUT_FMT}/${TURN_OUTPUT_FMT}"
    }
    if ($USE_CLASSIC_ICONS) {
        $BADGE_LIST += "(total: ${INPUT_TOK_FMT}/${OUTPUT_TOK_FMT}${turn_str})"
    } else {
        $BADGE_LIST += (make_badge $ICON_TOK_SUM "total: ${INPUT_TOK_FMT}/${OUTPUT_TOK_FMT}${turn_str}" "220")
    }
}
if ($SHOW_COST -and $COST_FMT) { $BADGE_LIST += $COST_FMT }
if ($SHOW_ARTIFACTS -and $ART_FMT) { $BADGE_LIST += $ART_FMT }
if ($SHOW_SUBAGENTS -and $SUB_FMT) { $BADGE_LIST += $SUB_FMT }
if ($SHOW_TASKS -and $BG_FMT) { $BADGE_LIST += $BG_FMT }
if ($SHOW_SANDBOX -and $SB) { $BADGE_LIST += $SB }
if ($SHOW_QUOTA) {
    if ($Q_5H -ne $null -and $Q_5H -ne -1) { $BADGE_LIST += (make_quota_bar $Q_5H "5H" $FG_BRIGHT_CYAN $Q_5H_R) }
    if ($Q_WK -ne $null -and $Q_WK -ne -1) { $BADGE_LIST += (make_quota_bar $Q_WK "7D" $FG_BRIGHT_MAGENTA $Q_WK_R) }
}
if ($SHOW_POWER -and $POWER_FMT) { $BADGE_LIST += $POWER_FMT }

$PACKED_LINES = @()
$curr_line = ""
$curr_vis = 0
$max_vis = if ($USE_CLASSIC_ICONS) { $COLS - 1 } else { $COLS - 4 }
if ($max_vis -lt 30) { $max_vis = 30 }

foreach ($badge in $BADGE_LIST) {
    if (-not $badge) { continue }
    $b_vis = visible_len $badge
    if (-not $curr_line) {
        $curr_line = $badge
        $curr_vis = $b_vis
    } elseif (($curr_vis + 2 + $b_vis) -le $max_vis) {
        $curr_line += "  $badge"
        $curr_vis += 2 + $b_vis
    } else {
        $PACKED_LINES += $curr_line
        $curr_line = $badge
        $curr_vis = $b_vis
    }
}
if ($curr_line) { $PACKED_LINES += $curr_line }

if ($USE_CLASSIC_ICONS) {
    if ($LINE1) {
        $LINE1
    }
    if ($PACKED_LINES.Count -gt 0) {
        foreach ($pline in $PACKED_LINES) { $pline }
    }
} else {
    $total_packed = $PACKED_LINES.Count
    if ($LINE1) {
        "${FG_GRAY}╭─${R}${LINE1}"
        for ($i = 0; $i -lt $total_packed; $i++) {
            if (($i + 1) -eq $total_packed) {
                "${FG_GRAY}╰─${R}$($PACKED_LINES[$i])"
            } else {
                "${FG_GRAY}├─${R}$($PACKED_LINES[$i])"
            }
        }
    } else {
        if ($total_packed -gt 0) {
            for ($i = 0; $i -lt $total_packed; $i++) {
                if ($i -eq 0) {
                    "${FG_GRAY}╭─${R}$($PACKED_LINES[$i])"
                } elseif (($i + 1) -eq $total_packed) {
                    "${FG_GRAY}╰─${R}$($PACKED_LINES[$i])"
                } else {
                    "${FG_GRAY}├─${R}$($PACKED_LINES[$i])"
                }
            }
        }
    }
}

exit 0
