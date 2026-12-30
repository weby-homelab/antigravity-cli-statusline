# tests/test_powershell_renderer.ps1 - PowerShell test suite for Windows CI
$ErrorActionPreference = "Stop"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot = Split-Path -Parent $ScriptDir
$Ps1Statusline = Join-Path $RepoRoot "statusline.ps1"
$Ps1Install = Join-Path $RepoRoot "install.ps1"
$Ps1Uninstall = Join-Path $RepoRoot "uninstall.ps1"

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host " Running PowerShell AST & Logic Verification Tests" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan

$Passed = 0
$Failed = 0

function Assert-Condition($Condition, $Message) {
    if ($Condition) {
        Write-Host "  [PASS] $Message" -ForegroundColor Green
        $script:Passed++
    } else {
        Write-Host "  [FAIL] $Message" -ForegroundColor Red
        $script:Failed++
    }
}

# Test 1: Validate PowerShell Syntax via AST Parser
Write-Host "--- Test 1: PowerShell AST Syntax Validation ---"
foreach ($script in @($Ps1Statusline, $Ps1Install, $Ps1Uninstall)) {
    $fileName = Split-Path -Leaf $script
    $tokens = $null
    $errors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($script, [ref]$tokens, [ref]$errors) | Out-Null
    if ($errors.Count -gt 0) {
        foreach ($err in $errors) {
            Write-Host "    [SYNTAX ERROR in $fileName]: Line $($err.Extent.StartLineNumber): $($err.Message)" -ForegroundColor Red
        }
    }
    Assert-Condition ($errors.Count -eq 0) "Script parses cleanly without syntax errors: $fileName"
}

# Test 2: BOM Byte Check on statusline.ps1
Write-Host "--- Test 2: BOM Byte Check ---"
$bytes = [System.IO.File]::ReadAllBytes($Ps1Statusline)
$hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
Assert-Condition $hasBom "statusline.ps1 starts with UTF-8 BOM bytes for Windows PowerShell 5.1"

# Test 3: Path with Spaces Quoting
Write-Host "--- Test 3: Path Quoting Generation ---"
$mockTarget = "C:\Program Files\Antigravity CLI\statusline.ps1"
$escaped = $mockTarget.Replace('\', '/')
$commandString = "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$escaped`""
Assert-Condition ($commandString -match '^powershell\.exe -NoProfile -ExecutionPolicy Bypass -File "C:/Program Files/Antigravity CLI/statusline.ps1"') "Command string quotes path with spaces safely"

# Test 4: PSCustomObject Manipulation Safety
Write-Host "--- Test 4: PSCustomObject Property Handling in PS 5.1 ---"
$jsonText = '{"unrelated": 1}'
$obj = ConvertFrom-Json $jsonText
if ($obj.PSObject.Properties['statusLine']) {
    $obj.statusLine = @{ type = "command"; command = "test"; enabled = $true }
} else {
    $obj | Add-Member -NotePropertyName 'statusLine' -NotePropertyValue @{ type = "command"; command = "test"; enabled = $true } -Force
}
Assert-Condition ($obj.unrelated -eq 1 -and $obj.statusLine.type -eq "command") "PSCustomObject safely adds statusLine without throwing"

# Test 5: Delayed and Blocked Stdin Handling
Write-Host "--- Test 5: Bounded Stdin Read with Delayed Payload ---"
$statuslineAst = [System.Management.Automation.Language.Parser]::ParseFile($Ps1Statusline, [ref]$tokens, [ref]$errors)
$readFunctionAst = $statuslineAst.Find({
    param($node)
    $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
        $node.Name -eq "Read-StatuslineInput"
}, $true)
Assert-Condition ($null -ne $readFunctionAst) "statusline.ps1 provides a bounded Read-StatuslineInput helper"

if ($null -ne $readFunctionAst) {
    . ([scriptblock]::Create($readFunctionAst.Extent.Text))

    Add-Type -TypeDefinition @"
using System.Threading;
public sealed class StatuslineTestTextReader : System.IO.TextReader {
    private readonly string content;
    private readonly int delayMilliseconds;
    private int position = 0;
    public StatuslineTestTextReader(string content, int delayMilliseconds) {
        this.content = content;
        this.delayMilliseconds = delayMilliseconds;
    }
    public override int Read(char[] buffer, int index, int count) {
        if (delayMilliseconds > 0 && position == 0) {
            Thread.Sleep(delayMilliseconds);
        }
        if (content == null || position >= content.Length) {
            return 0;
        }
        int available = content.Length - position;
        int toRead = count < available ? count : available;
        content.CopyTo(position, buffer, index, toRead);
        position += toRead;
        return toRead;
    }
    public override string ReadToEnd() {
        if (delayMilliseconds > 0 && position == 0) {
            Thread.Sleep(delayMilliseconds);
        }
        if (content == null || position >= content.Length) {
            return "";
        }
        string result = content.Substring(position);
        position = content.Length;
        return result;
    }
}
"@

    $delayedPayload = '{"agent_state":"thinking","terminal_width":80}'
    $delayedReader = New-Object -TypeName StatuslineTestTextReader -ArgumentList $delayedPayload, 400
    $delayedResult = Read-StatuslineInput -Reader $delayedReader -TimeoutMilliseconds 1500
    Assert-Condition ($delayedResult -eq $delayedPayload) "stdin payload arriving after 400 ms is read instead of discarded (got '$delayedResult')"

    $blockedReader = New-Object -TypeName StatuslineTestTextReader -ArgumentList "", 1500
    $timer = [System.Diagnostics.Stopwatch]::StartNew()
    $blockedResult = Read-StatuslineInput -Reader $blockedReader -TimeoutMilliseconds 250
    $timer.Stop()
    Assert-Condition ($blockedResult -eq "{}" -and $timer.ElapsedMilliseconds -lt 1000) "blocked stdin returns a renderable fallback within a bounded deadline"
}

# Test 6: Configurable Installation Path Normalization
Write-Host "--- Test 6: Configurable Installation Path Normalization ---"
$installAst = [System.Management.Automation.Language.Parser]::ParseFile($Ps1Install, [ref]$tokens, [ref]$errors)
$resolveFunctionAst = $installAst.Find({
    param($node)
    $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
        $node.Name -eq "Resolve-InstallDirectory"
}, $true)
Assert-Condition ($null -ne $resolveFunctionAst) "install.ps1 provides an install path normalization helper"

if ($null -ne $resolveFunctionAst) {
    . ([scriptblock]::Create($resolveFunctionAst.Extent.Text))
    $fakeHome = Join-Path ([System.IO.Path]::GetTempPath()) "Antigravity Test Home"
    $relativePath = Resolve-InstallDirectory -Path "relative statusline dir" -HomePath $fakeHome
    $expectedRelativePath = [System.IO.Path]::GetFullPath("relative statusline dir")
    Assert-Condition ($relativePath -eq $expectedRelativePath) "relative install paths resolve to absolute paths"

    $homeRelativePath = Resolve-InstallDirectory -Path "~/custom statusline" -HomePath $fakeHome
    $expectedHomeRelativePath = [System.IO.Path]::GetFullPath((Join-Path $fakeHome "custom statusline"))
    Assert-Condition ($homeRelativePath -eq $expectedHomeRelativePath) "~/ install paths expand under the selected home directory"
}

# Test 7: Snapshot Location Updates Preserve the Original Configuration
Write-Host "--- Test 7: Install Snapshot Location Update ---"
$snapshotFunctionAst = $installAst.Find({
    param($node)
    $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
        $node.Name -eq "Update-StatuslineInstallSnapshot"
}, $true)
Assert-Condition ($null -ne $snapshotFunctionAst) "install.ps1 provides a snapshot location update helper"

if ($null -ne $snapshotFunctionAst) {
    . ([scriptblock]::Create($snapshotFunctionAst.Extent.Text))
    $tempSnapshot = Join-Path ([System.IO.Path]::GetTempPath()) ("statusline-state-" + [Guid]::NewGuid().ToString() + ".json")
    $initialSnapshot = '{"statusLine_existed":true,"original_statusLine":{"command":"before"}}'
    [System.IO.File]::WriteAllText($tempSnapshot, $initialSnapshot, (New-Object System.Text.UTF8Encoding($false)))
    try {
        $encoding = New-Object System.Text.UTF8Encoding($false)
        Update-StatuslineInstallSnapshot -Path $tempSnapshot -InstallDirectory "C:\statusline custom" -Encoding $encoding
        $updatedSnapshot = Get-Content -Raw -Path $tempSnapshot -Encoding UTF8 | ConvertFrom-Json
        $preservedOriginal = $updatedSnapshot.original_statusLine.command -eq "before"
        $storedPath = ($updatedSnapshot.install_dir -eq "C:\statusline custom") -and
            ($updatedSnapshot.AGY_STATUSLINE_INSTALL_DIR -eq "C:\statusline custom")
        Assert-Condition ($preservedOriginal -and $storedPath) "snapshot path updates retain the original statusLine state"
    } finally {
        if (Test-Path $tempSnapshot) { Remove-Item -Path $tempSnapshot -Force }
    }
}

# Helper to execute statusline.ps1 in an isolated PowerShell child process
function Invoke-StatuslineProcess($payload, [string[]]$arguments, [hashtable]$EnvironmentOverrides = $null) {
    $pInfo = New-Object System.Diagnostics.ProcessStartInfo
    $pInfo.FileName = (Get-Process -Id $PID).Path
    $statuslineArg = if ($Ps1Statusline.Contains(' ')) { "`"$Ps1Statusline`"" } else { $Ps1Statusline }
    $argList = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $statuslineArg)
    if ($arguments) { $argList += $arguments }
    $pInfo.Arguments = $argList -join " "
    $pInfo.RedirectStandardInput = $true
    $pInfo.RedirectStandardOutput = $true
    $pInfo.RedirectStandardError = $true
    $pInfo.UseShellExecute = $false
    $pInfo.CreateNoWindow = $true
    if ($EnvironmentOverrides) {
        foreach ($key in $EnvironmentOverrides.Keys) {
            $pInfo.EnvironmentVariables[$key] = [string]$EnvironmentOverrides[$key]
        }
    }
    $proc = [System.Diagnostics.Process]::Start($pInfo)
    $proc.StandardInput.Write($payload)
    $proc.StandardInput.Close()
    $stdoutTask = $proc.StandardOutput.ReadToEndAsync()
    $stderrTask = $proc.StandardError.ReadToEndAsync()
    if (-not $proc.WaitForExit(15000)) {
        try { $proc.Kill() } catch {}
        throw "statusline.ps1 execution timed out"
    }
    $stdout = $stdoutTask.Result
    $stderr = $stderrTask.Result
    if ($proc.ExitCode -ne 0) {
        throw "statusline.ps1 exited with code $($proc.ExitCode): $stderr"
    }
    return $stdout
}

$currentGitBranch = (git rev-parse --abbrev-ref HEAD 2>$null)
if (-not $currentGitBranch) { $currentGitBranch = "main" } else { $currentGitBranch = $currentGitBranch.Trim() }

$testPayload = "{`"agent_state`":`"working`",`"terminal_width`":150,`"vcs`":{`"branch`":`"$currentGitBranch`",`"dirty`":false},`"model`":{`"id`":`"gemini-2.0-flash`",`"display_name`":`"Gemini 2.0 Flash`"},`"context_window`":{`"used_percentage`":14.2,`"total_input_tokens`":88244,`"total_output_tokens`":61074,`"context_window_size`":1048576},`"cost`":{`"total_usd`":0.4213,`"subagent_usd`":0.125,`"estimated`":false},`"vim`":{`"mode`":`"NORMAL`"},`"conversation_id`":`"c40d17f851f8`",`"plan_tier`":`"Pro`",`"email`":`"test@example.com`"}"

# Test 8: Telemetry Suppression Flags & POSIX/PowerShell Switch Parity
Write-Host "--- Test 8: Telemetry Suppression Flags & Switch Parity ---"
$baseOut = Invoke-StatuslineProcess -Payload $testPayload -Arguments @()
Assert-Condition ($baseOut -match "WORKING") "Baseline output contains agent state"
Assert-Condition ($baseOut -match "NORMAL") "Baseline output contains vim mode"
Assert-Condition ($baseOut -match [regex]::Escape($currentGitBranch)) "Baseline output contains VCS branch"
Assert-Condition ($baseOut -match "Gemini 2\.0 Flash") "Baseline output contains active model"
Assert-Condition ($baseOut -match "ctx") "Baseline output contains context bar"
Assert-Condition ($baseOut -match '\$0\.42 \| sub: \$0\.13') "Baseline output contains session and subagent cost"

# Agent state suppression parity
$noStatePosix = Invoke-StatuslineProcess -Payload $testPayload -Arguments @("--no-state")
$noStatePs = Invoke-StatuslineProcess -Payload $testPayload -Arguments @("-NoState")
Assert-Condition ($noStatePosix -notmatch "WORKING") "--no-state suppresses agent state"
Assert-Condition ($noStatePs -notmatch "WORKING") "-NoState suppresses agent state"

# Vim mode suppression parity
$noVimPosix = Invoke-StatuslineProcess -Payload $testPayload -Arguments @("--no-vim")
$noVimPs = Invoke-StatuslineProcess -Payload $testPayload -Arguments @("-NoVim")
Assert-Condition ($noVimPosix -notmatch "NORMAL") "--no-vim suppresses vim mode"
Assert-Condition ($noVimPs -notmatch "NORMAL") "-NoVim suppresses vim mode"

# VCS Branch suppression parity
$noBranchPosix = Invoke-StatuslineProcess -Payload $testPayload -Arguments @("--no-branch")
$noBranchPs = Invoke-StatuslineProcess -Payload $testPayload -Arguments @("-NoBranch")
Assert-Condition ($noBranchPosix -notmatch [regex]::Escape($currentGitBranch)) "--no-branch suppresses git branch"
Assert-Condition ($noBranchPs -notmatch [regex]::Escape($currentGitBranch)) "-NoBranch suppresses git branch"

# Model suppression parity
$noModelPosix = Invoke-StatuslineProcess -Payload $testPayload -Arguments @("--no-model")
$noModelPs = Invoke-StatuslineProcess -Payload $testPayload -Arguments @("-NoModel")
Assert-Condition ($noModelPosix -notmatch "Gemini 2\.0 Flash") "--no-model suppresses active model"
Assert-Condition ($noModelPs -notmatch "Gemini 2\.0 Flash") "-NoModel suppresses active model"

# Working directory suppression parity
$noDirPosix = Invoke-StatuslineProcess -Payload $testPayload -Arguments @("--no-dir")
$noDirPs = Invoke-StatuslineProcess -Payload $testPayload -Arguments @("-NoDir")
Assert-Condition ($noDirPosix -match "WORKING") "--no-dir runs cleanly"
Assert-Condition ($noDirPs -match "WORKING") "-NoDir runs cleanly"

# Context bar suppression parity
$noCtxPosix = Invoke-StatuslineProcess -Payload $testPayload -Arguments @("--no-context")
$noCtxPs = Invoke-StatuslineProcess -Payload $testPayload -Arguments @("-NoContext")
Assert-Condition ($noCtxPosix -notmatch "ctx") "--no-context suppresses context bar"
Assert-Condition ($noCtxPs -notmatch "ctx") "-NoContext suppresses context bar"

# Token summary suppression parity
$noTokPosix = Invoke-StatuslineProcess -Payload $testPayload -Arguments @("--no-tokens")
$noTokPs = Invoke-StatuslineProcess -Payload $testPayload -Arguments @("-NoTokens")
Assert-Condition ($noTokPosix -notmatch "total:") "--no-tokens suppresses token summary"
Assert-Condition ($noTokPs -notmatch "total:") "-NoTokens suppresses token summary"

# Cost badge suppression & formatting parity
$noCostPosix = Invoke-StatuslineProcess -Payload $testPayload -Arguments @("--no-cost")
$noCostPs = Invoke-StatuslineProcess -Payload $testPayload -Arguments @("-NoCost")
Assert-Condition ($noCostPosix -notmatch '\$0\.42') "--no-cost suppresses session cost badge"
Assert-Condition ($noCostPs -notmatch '\$0\.42') "-NoCost suppresses session cost badge"

$estCostPayload = '{"agent_state":"idle","terminal_width":150,"cost":{"total_usd":1.5,"subagent_usd":0,"estimated":true}}'
$estCostOut = Invoke-StatuslineProcess -Payload $estCostPayload -Arguments @("--classic")
Assert-Condition ($estCostOut -match 'cost[\s\S]*~\$1\.50') "Estimated cost renders ~$1.50 in classic mode"
Assert-Condition ($estCostOut -notmatch 'sub:') "Zero subagent cost omits subagent breakdown"

$malformedCostPayload = '{"agent_state":"working","terminal_width":150,"cost":"malformed"}'
$malformedCostOut = Invoke-StatuslineProcess -Payload $malformedCostPayload -Arguments @("--classic")
Assert-Condition ($malformedCostOut -match "WORKING" -and $malformedCostOut -notmatch 'cost ') "Malformed cost preserves state and omits cost badge"

# Test 9: Header Collapse Logic
Write-Host "--- Test 9: Header Collapse Logic ---"
$allL1 = @("--no-state", "--no-vim", "--no-branch", "--no-model", "--no-dir", "--no-conv", "--no-account", "--no-host", "--no-version")
$hcOut = Invoke-StatuslineProcess -Payload $testPayload -Arguments $allL1
$hcLines = @($hcOut -split "`r?`n" | Where-Object { $_ -match '\S' })
Assert-Condition ($hcOut -notmatch "WORKING") "Header Collapse omits agent state"
Assert-Condition ($hcOut -notmatch "NORMAL") "Header Collapse omits vim mode"
$cornerBox = "$([char]0x256d)$([char]0x2500)"
$dividerBox = "$([char]0x251c)$([char]0x2500)"
Assert-Condition ($hcLines.Count -gt 0 -and $hcLines[0] -match [regex]::Escape($cornerBox)) "Header Collapse first row starts with corner box"
Assert-Condition ($hcLines.Count -gt 0 -and $hcLines[0] -notmatch [regex]::Escape($dividerBox)) "Header Collapse first row does not start with divider box"
Assert-Condition ($hcLines.Count -gt 0 -and $hcLines[0] -match "ctx") "Header Collapse first row contains context badge"

# 9b: Single row collapsed badge
$singleBadgeArgs = $allL1 + @("--no-tokens", "--no-cost", "--no-sys", "--no-artifacts", "--no-subagents", "--no-tasks", "--no-sandbox", "--no-quota", "--no-power")
$singleOut = Invoke-StatuslineProcess -Payload $testPayload -Arguments $singleBadgeArgs
$singleLines = @($singleOut -split "`r?`n" | Where-Object { $_ -match '\S' })
Assert-Condition ($singleLines.Count -eq 1) "Single-row collapsed badge renders exactly 1 row (got $($singleLines.Count))"
Assert-Condition ($singleLines.Count -eq 1 -and $singleLines[0] -match [regex]::Escape($cornerBox)) "Single-row collapsed badge starts with corner box"

# 9c: Classic Header Collapse
$classicHcOut = Invoke-StatuslineProcess -Payload $testPayload -Arguments (@("--classic") + $allL1)
$classicHcLines = @($classicHcOut -split "`r?`n" | Where-Object { $_ -match '\S' })
Assert-Condition ($classicHcOut -notmatch "WORKING") "Classic Header Collapse omits Line 1"
Assert-Condition ($classicHcLines.Count -gt 0 -and $classicHcLines[0] -match "ctx") "Classic Header Collapse first line begins with badges"

# Test 10: Full Suppression Logic
Write-Host "--- Test 10: Full Suppression Logic ---"
$allSuppArgs = $allL1 + @("--no-context", "--no-tokens", "--no-cost", "--no-sys", "--no-artifacts", "--no-subagents", "--no-tasks", "--no-sandbox", "--no-quota", "--no-power")
$fullSuppOut = Invoke-StatuslineProcess -Payload $testPayload -Arguments $allSuppArgs
$fullSuppClean = $fullSuppOut.Trim()
Assert-Condition ([string]::IsNullOrEmpty($fullSuppClean)) "Full suppression produces clean empty output (0 bytes)"

$fullSuppClassicOut = Invoke-StatuslineProcess -Payload $testPayload -Arguments (@("--classic") + $allSuppArgs)
$fullSuppClassicClean = if ($fullSuppClassicOut) { $fullSuppClassicOut.Trim() } else { "" }
Assert-Condition ([string]::IsNullOrEmpty($fullSuppClassicClean)) "Full suppression in classic mode produces clean empty output"

# Test 11: Culture-Resilient Safe-Double and Numeric Parsing (#75)
Write-Host "--- Test 11: Culture-Resilient Safe-Double Parsing (#75) ---"
$safeFuncAst = $statuslineAst.Find({
    param($node)
    $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
        $node.Name -in @("Safe-Int", "Safe-Int64", "Safe-Double")
}, $true)
foreach ($fn in $statuslineAst.EndBlock.Statements) {
    if ($fn -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $fn.Name -in @("Safe-Int", "Safe-Int64", "Safe-Double", "Format-Usd")) {
        . ([scriptblock]::Create($fn.Extent.Text))
    }
}

$origCulture = [System.Threading.Thread]::CurrentThread.CurrentCulture
try {
    foreach ($cultureName in @("pl-PL", "de-DE", "uk-UA", "en-US", "fr-FR")) {
        [System.Threading.Thread]::CurrentThread.CurrentCulture = [System.Globalization.CultureInfo]::GetCultureInfo($cultureName)

        $dNative = Safe-Double 14.2 0.0
        $dDot = Safe-Double "14.2" 0.0
        $dComma = Safe-Double "14,2" 0.0
        $dNull = Safe-Double $null 99.0
        $dInv = Safe-Double "invalid" 42.0

        Assert-Condition ($dNative -eq 14.2) "Safe-Double preserves native [double] in $cultureName"
        Assert-Condition ($dDot -eq 14.2) "Safe-Double parses '14.2' as 14.2 in $cultureName"
        Assert-Condition ($dComma -eq 14.2) "Safe-Double parses '14,2' as 14.2 without thousands bug (not 142) in $cultureName"
        Assert-Condition ($dNull -eq 99.0) "Safe-Double fallback on null in $cultureName"
        Assert-Condition ($dInv -eq 42.0) "Safe-Double fallback on invalid string in $cultureName"

        $iNative = Safe-Int 42 0
        $iStr = Safe-Int "42" 0
        $i64Native = Safe-Int64 ([int64]88244) 0
        $i64Str = Safe-Int64 "88244" 0
        Assert-Condition ($iNative -eq 42 -and $iStr -eq 42) "Safe-Int parses integer correctly in $cultureName"
        Assert-Condition ($i64Native -eq 88244 -and $i64Str -eq 88244) "Safe-Int64 parses int64 correctly in $cultureName"

        Assert-Condition ((Format-Usd 0) -eq "" -and (Format-Usd -1) -eq "") "Format-Usd omits non-positive spend in $cultureName"
        Assert-Condition ((Format-Usd 0.00003) -eq '<$0.0001' -and (Format-Usd 0.0000999) -eq '<$0.0001') "Format-Usd formats micro-spend as <`$0.0001 in $cultureName"
        Assert-Condition ((Format-Usd 0.0042) -eq '$0.0042' -and (Format-Usd 0.0042499) -eq '$0.0042') "Format-Usd formats sub-cent spend to 4 decimals without double-rounding in $cultureName"
        Assert-Condition ((Format-Usd 0.0149999) -eq '$0.01' -and (Format-Usd 0.125) -eq '$0.13') "Format-Usd rounds half-up once on cent boundaries in $cultureName"
        Assert-Condition ((Format-Usd 0.4213) -eq '$0.42' -and (Format-Usd "0,4213") -eq '$0.42') "Format-Usd formats standard spend with dot decimal in $cultureName"
        Assert-Condition ((Format-Usd 1.5) -eq '$1.50') "Format-Usd pads standard spend to 2 decimals in $cultureName"
    }
} finally {
    [System.Threading.Thread]::CurrentThread.CurrentCulture = $origCulture
}

# Test 12: Version and Legend Flags
Write-Host "--- Test 12: Version and Legend Output ---"
$verOut = Invoke-StatuslineProcess -Payload "" -Arguments @("-Version")
Assert-Condition ($verOut -match "Antigravity CLI Statusline v0\.3\.6" -and $verOut -notmatch "v0\.3\.5") "Version flag reports 0.3.6 cleanly"
$legOut = Invoke-StatuslineProcess -Payload "" -Arguments @("-Legend")
Assert-Condition ($legOut -match "Smart Dynamic Line-Packing Engine" -and $legOut -match "User Account" -and $legOut -match "Host Diagnostics" -and $legOut -match "CLI Version") "Legend output describes dynamic line packing and full components"

# Test 13: Issue #101 Caching, Porcelain v2 Parser, Single-Pass JSON & Non-Git Directory
Write-Host "--- Test 13: Caching, Porcelain v2 Parser & Single-Pass JSON (#101) ---"
$parseGitAst = $statuslineAst.Find({
    param($node)
    $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
        $node.Name -eq "Parse-GitPorcelainV2"
}, $true)
Assert-Condition ($null -ne $parseGitAst) "statusline.ps1 provides Parse-GitPorcelainV2 helper"

if ($null -ne $parseGitAst) {
    . ([scriptblock]::Create($parseGitAst.Extent.Text))

    $cleanGit = Parse-GitPorcelainV2 -Output "# branch.oid 1234567890abcdef`n# branch.head main`n"
    Assert-Condition ($cleanGit.branch -eq "main" -and -not $cleanGit.dirty) "Parse-GitPorcelainV2 parses clean normal branch"

    $dirtyGit = Parse-GitPorcelainV2 -Output "# branch.oid 1234567890abcdef`n# branch.head feat/test`n1 .M N... 100644 100644 100644 a b file.txt`n"
    Assert-Condition ($dirtyGit.branch -eq "feat/test" -and $dirtyGit.dirty) "Parse-GitPorcelainV2 detects dirty tracked file"

    $detachedGit = Parse-GitPorcelainV2 -Output "# branch.oid 1234567890abcdef`n# branch.head (detached)`n"
    Assert-Condition ($detachedGit.branch -eq "HEAD" -and -not $detachedGit.dirty) "Parse-GitPorcelainV2 maps detached HEAD to HEAD"

    $unbornGit = Parse-GitPorcelainV2 -Output "# branch.oid (initial)`n# branch.head main`n"
    Assert-Condition ($unbornGit.branch -eq "main" -and -not $unbornGit.dirty) "Parse-GitPorcelainV2 parses unborn branch cleanly"
}

$tempCacheDir = Join-Path ([System.IO.Path]::GetTempPath()) ("agy-statusline-test-" + [Guid]::NewGuid().ToString("N"))
$tempNonGitDir = Join-Path ([System.IO.Path]::GetTempPath()) ("agy-statusline-nongit-" + [Guid]::NewGuid().ToString("N"))
[System.IO.Directory]::CreateDirectory($tempCacheDir) | Out-Null
[System.IO.Directory]::CreateDirectory($tempNonGitDir) | Out-Null
try {
    $epochBase = New-Object System.DateTime(1970, 1, 1, 0, 0, 0, [DateTimeKind]::Utc)
    $nowSec = [int64][Math]::Floor(([System.DateTime]::UtcNow - $epochBase).TotalSeconds)
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText((Join-Path $tempCacheDir "agy_ts_ip.cache"), "100.64.0.42:$nowSec", $utf8NoBom)
    [System.IO.File]::WriteAllText((Join-Path $tempCacheDir "agy_power.cache"), "$nowSec|bat|67", $utf8NoBom)

    $envOverrides = @{ STATUSLINE_CACHE_DIR = $tempCacheDir }
    $localHostName = try { [System.Net.Dns]::GetHostName() } catch { "" }
    $expectedHost = if ($localHostName) {
        $h = "${localHostName} (100.64.0.42)"
        if ($h.Length -gt 25) { $h.Substring(0, 22) + "..." } else { $h }
    } else { "" }

    $cachePayload = @{
        agent_state = "idle"
        terminal_width = 150
        cwd = $tempNonGitDir
        subagents = @("a", "b")
        cost = @{ total_usd = 0.4213; subagent_usd = 0.125; estimated = $false }
        quota = @{ "gemini-5h" = @{ remaining_fraction = 0.75; reset_in_seconds = 3600 } }
    } | ConvertTo-Json -Compress -Depth 6

    $wideOut = Invoke-StatuslineProcess -Payload $cachePayload -Arguments @("--classic") -EnvironmentOverrides $envOverrides
    $widePlain = $wideOut -replace '\x1b\[[0-9;?]*[a-zA-Z]', ''
    if ($expectedHost) {
        Assert-Condition ($widePlain -match [regex]::Escape($expectedHost)) "Cached Tailscale IP renders in host badge at width 150"
    }
    Assert-Condition ($widePlain -match "67%") "Cached battery power status renders 67% without WinForms load"
    Assert-Condition ($widePlain -match "subagents\s+2") "Single-pass JSON parser preserves subagents array count"
    Assert-Condition ($widePlain -match '\$0\.42 \| sub: \$0\.13') "Single-pass JSON parser preserves cost object fields"
    Assert-Condition ($widePlain -match "5H" -and $widePlain -match "75%" -and $widePlain -match "1h") "Single-pass JSON parser preserves hyphenated quota keys"
    Assert-Condition ($widePlain -match "READY") "Non-git directory exits cleanly and renders READY"

    $oneSubPayload = @{
        agent_state = "idle"
        terminal_width = 150
        cwd = $tempNonGitDir
        subagents = @("only-one")
    } | ConvertTo-Json -Compress -Depth 4
    $oneSubOut = Invoke-StatuslineProcess -Payload $oneSubPayload -Arguments @("--classic") -EnvironmentOverrides $envOverrides
    $oneSubPlain = $oneSubOut -replace '\x1b\[[0-9;?]*[a-zA-Z]', ''
    Assert-Condition ($oneSubPlain -match "subagents\s+1") "Get-JsonProp preserves single-element subagents array count"

    $narrowPayload = @{
        agent_state = "idle"
        terminal_width = 100
        cwd = $tempNonGitDir
    } | ConvertTo-Json -Compress -Depth 4
    $narrowOut = Invoke-StatuslineProcess -Payload $narrowPayload -Arguments @("--classic") -EnvironmentOverrides $envOverrides
    if ($expectedHost) {
        Assert-Condition ($narrowOut -notmatch [regex]::Escape($expectedHost) -and $narrowOut -notmatch '100\.64\.') "Host and Tailscale badge omitted below 110 columns"
    }
} finally {
    if (Test-Path -LiteralPath $tempCacheDir) { Remove-Item -LiteralPath $tempCacheDir -Recurse -Force -ErrorAction SilentlyContinue }
    if (Test-Path -LiteralPath $tempNonGitDir) { Remove-Item -LiteralPath $tempNonGitDir -Recurse -Force -ErrorAction SilentlyContinue }
}

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host " PowerShell Tests: $Passed passed, $Failed failed" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan

if ($Failed -gt 0) { exit 1 } else { exit 0 }
