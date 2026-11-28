param([string]$ScratchRoot = ([IO.Path]::GetTempPath()))
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$main = Join-Path (Split-Path $PSScriptRoot) 'STOPtelemetry.ps1'
if (-not (Test-Path -LiteralPath $main)) { throw 'FAIL: STOPtelemetry implementation is missing.' }
foreach ($file in Get-ChildItem (Split-Path $PSScriptRoot) -Recurse -Filter '*.ps1') {
    $parseTokens = $null
    $parseErrors = $null
    $null = [Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$parseTokens, [ref]$parseErrors)
    if ($parseErrors.Count -gt 0) { throw "FAIL: syntax errors in $($file.FullName): $parseErrors" }
}
. $main
function Assert($Condition, [string]$Message) { if (-not $Condition) { throw "FAIL: $Message" } }
function Assert-Throws([scriptblock]$Action, [string]$Message) {
    $caught = $false
    try { & $Action | Out-Null } catch { $caught = $true }
    Assert $caught $Message
}
$scratchBase = [IO.Path]::GetFullPath($ScratchRoot).TrimEnd('\')
$sandbox = Join-Path $scratchBase ('STOPtelemetry-tests-' + [guid]::NewGuid().ToString('N'))
[IO.Directory]::CreateDirectory($sandbox) | Out-Null
try {
    $ops = @(Get-STCatalog)
    Assert (@($ops | Where-Object { $_.Kind -eq 'Service' -and $_.Name -eq 'SysMain' }).Count -eq 1) 'SysMain should be in the default profile.'
    $requiredServices = @('dmwappushservice','DPS','WdiServiceHost','WdiSystemHost','RemoteRegistry','Fax','SCardSvr','ScDeviceEnum','SCPolicySvc','TabletInputService','MapsBroker','lfsvc','RetailDemo','wisvc','XblAuthManager','XblGameSave','XboxNetApiSvc')
    foreach ($serviceName in $requiredServices) {
        Assert (@($ops | Where-Object { $_.Kind -eq 'Service' -and $_.Name -eq $serviceName }).Count -eq 1) "Default catalog must disable $serviceName exactly once."
    }
    Assert (@($ops | Where-Object { $_.Kind -eq 'Service' -and $_.Name -in @('vds','WinDefend','DmEnrollmentSvc','TextInputManagementService','XboxGipSvc','GamingServices','GamingServicesNet') }).Count -eq 0) 'Preserve storage, protection, modern input and controller services.'
    Assert (@(Get-STCatalog -DisableMDM | Where-Object { $_.Name -eq 'DmEnrollmentSvc' }).Count -eq 1) 'Explicit MDM option should additionally disable enrollment.'
    $tailoredPolicy = @($ops | Where-Object { $_.Name -eq 'DisableTailoredExperiencesWithDiagnosticData' })
    Assert ($tailoredPolicy[0].Path -eq 'HKCU\SOFTWARE\Policies\Microsoft\Windows\CloudContent') 'Tailored-experience policy must target the user hive.'
    $script:fixture = @{}
    $script:writes = 0
    $script:deny = $false
    $script:partial = $false
    $script:pendingFailure = $false
    $script:failNextRead = $false
    function Read-STState($Operation) {
        if ($script:failNextRead) { $script:failNextRead=$false; throw 'Service is Stop Pending' }
        if ($script:deny) { throw [UnauthorizedAccessException]::new('Access denied') }
        if ($script:fixture.ContainsKey($Operation.Id)) { return $script:fixture[$Operation.Id] }
        return [pscustomobject]@{ Exists = $false }
    }
    function Write-STState($Operation, $State) {
        $script:writes++
        Assert (Test-Path -LiteralPath $script:backupPath) 'Baseline must be on disk before a mutation.'
        if ($script:pendingFailure) {
            $script:fixture[$Operation.Id] = [pscustomobject]@{Exists=$true;Start=4;Running=$true;DelayedExists=$true;Delayed=1}
            $script:failNextRead=$true
            throw 'Service stop timed out'
        }
        $script:fixture[$Operation.Id] = $State
        if ($script:partial) { throw 'Simulated partial operation failure' }
    }
    $op = @($ops | Where-Object { $_.Id -eq 'service.SysMain' })
    $before = [pscustomobject]@{ Exists=$true; Start=2; Running=$true; DelayedExists=$true; Delayed=1 }
    $script:fixture[$op[0].Id] = $before
    $script:backupPath = Join-Path $sandbox 'state.json'
    $argsCommon = @{ Operations=$op; StatePath=$script:backupPath; UserSid='S-test'; MachineId='machine-test' }
    $r = @(Invoke-STOperations @argsCommon -Mode Audit)
    Assert ($r[0].Status -eq 'Needed' -and $script:writes -eq 0 -and -not (Test-Path $script:backupPath)) 'Audit must inspect without writing.'
    $r = @(Invoke-STOperations @argsCommon -Mode Apply -Preview)
    Assert ($r[0].Status -eq 'Preview' -and $script:writes -eq 0 -and -not (Test-Path $script:backupPath)) 'WhatIf must not create backup or change state.'
    $r = @(Invoke-STOperations @argsCommon -Mode Apply)
    Assert ($r[0].Status -eq 'Changed' -and $script:fixture[$op[0].Id].Start -eq 4 -and -not $script:fixture[$op[0].Id].Running) "Apply must stop SysMain and disable startup: $($r | ConvertTo-Json -Compress)"
    $r = @(Invoke-STOperations @argsCommon -Mode Apply)
    Assert ($r[0].Status -eq 'AlreadySet' -and $script:writes -eq 1) 'Second Apply must be a no-op.'
    $saved = Get-Content -Raw $script:backupPath | ConvertFrom-Json
    Assert ($saved.Entries[0].Before.Start -eq 2 -and $saved.Entries[0].Before.Delayed -eq 1) 'Second run must preserve the original startup mode.'
    $r = @(Invoke-STOperations @argsCommon -Mode Restore)
    Assert ($r[0].Status -eq 'Restored' -and $script:fixture[$op[0].Id].Start -eq 2 -and $script:fixture[$op[0].Id].Running) 'Restore must restore the original service state.'
    $script:fixture[$op[0].Id] = [pscustomobject]@{ Exists=$true; Start=4; Running=$true; DelayedExists=$true; Delayed=1 }
    $r = @(Invoke-STOperations @argsCommon -Mode Apply)
    Assert ($r[0].Status -eq 'Changed' -and -not $script:fixture[$op[0].Id].Running) 'Disabled but running service must still be stopped.'
    $script:fixture[$op[0].Id] = [pscustomobject]@{ Exists=$true; Start=3; Running=$false; DelayedExists=$true; Delayed=1 }
    $r = @(Invoke-STOperations @argsCommon -Mode Restore)
    Assert ($r[0].Status -eq 'Conflict' -and $script:fixture[$op[0].Id].Start -eq 3) 'Restore must preserve external changes.'
    $script:fixture.Clear()
    $r = @(Invoke-STOperations @argsCommon -Mode Apply)
    Assert ($r[0].Status -eq 'Absent') 'Absent services must not be created.'
    $script:deny = $true
    $r = @(Invoke-STOperations @argsCommon -Mode Apply)
    Assert ($r[0].Status -eq 'Error') 'Access denied must not be classified as absent.'
    $script:deny = $false
    $script:fixture[$op[0].Id] = $before
    $script:partial = $true
    $r = @(Invoke-STOperations @argsCommon -Mode Apply)
    Assert ($r[0].Status -eq 'Error') 'Partial mutation failure must be reported.'
    $script:partial = $false
    $r = @(Invoke-STOperations @argsCommon -Mode Restore)
    Assert ($r[0].Status -eq 'Restored') 'Partial failure must retain a usable baseline.'
    $foreignArgs = $argsCommon.Clone()
    $foreignArgs.MachineId = 'other'
    Assert-Throws { Invoke-STOperations @foreignArgs -Mode Restore } 'Wrong machine must reject backup.'
    $saved.MachineId = 'machine-test'
    $saved.Entries[0].Id = 'service.WinDefend'
    $saved | ConvertTo-Json -Depth 15 | Set-Content $script:backupPath -Encoding UTF8
    Assert-Throws { Invoke-STOperations @argsCommon -Mode Restore } 'Unknown backup targets must be rejected.'
    $script:backupPath = Join-Path $sandbox 'pending-state.json'
    $pendingArgs = $argsCommon.Clone()
    $pendingArgs.StatePath = $script:backupPath
    $script:fixture[$op[0].Id] = $before
    $script:pendingFailure = $true
    $r = @(Invoke-STOperations @pendingArgs -Mode Apply)
    Assert ($r[0].Status -eq 'Error') 'Pending service timeout must report an error.'
    $script:pendingFailure = $false
    $r = @(Invoke-STOperations @pendingArgs -Mode Restore)
    Assert ($r[0].Status -eq 'Restored') 'Interrupted service stop must permit recovery of the saved baseline.'
    $pendingSaved = Get-Content -Raw $script:backupPath | ConvertFrom-Json
    $pendingSaved.Entries[0].After = [pscustomobject]@{Exists=$true;Start=4;Running=$true;DelayedExists=$true;Delayed=1}
    $pendingSaved | ConvertTo-Json -Depth 15 | Set-Content $script:backupPath -Encoding UTF8
    $script:fixture[$op[0].Id] = [pscustomobject]@{Exists=$true;Start=4;Running=$false;DelayedExists=$true;Delayed=1}
    $r = @(Invoke-STOperations @pendingArgs -Mode Restore)
    Assert ($r[0].Status -eq 'Restored') 'A stop that finishes after the last snapshot must remain restorable.'
    $pendingSaved.Entries[0].After = $null
    $pendingSaved | ConvertTo-Json -Depth 15 | Set-Content $script:backupPath -Encoding UTF8
    $script:fixture[$op[0].Id] = [pscustomobject]@{Exists=$true;Start=4;Running=$false;DelayedExists=$true;Delayed=0}
    $r = @(Invoke-STOperations @pendingArgs -Mode Restore)
    Assert ($r[0].Status -eq 'Conflict') 'Interrupted operation must not overwrite external delayed-start edits.'
    $regOp = @($ops | Where-Object { $_.Kind -eq 'Registry' -and $_.Name -eq 'Enabled' })
    $taskOp = @($ops | Where-Object { $_.Kind -eq 'Task' -and $_.Name -eq 'Consolidator' })
    $deleteOp = @($ops | Where-Object { $_.Name -eq 'PeriodInNanoSeconds' })
    $script:backupPath = Join-Path $sandbox 'typed-state.json'
    $typedArgs = @{ Operations=@($regOp[0],$taskOp[0],$deleteOp[0]); StatePath=$script:backupPath; UserSid='S-test'; MachineId='machine-test' }
    $script:fixture.Clear()
    $script:fixture[$regOp[0].Id] = [pscustomobject]@{ Exists=$true; Type='QWord'; Value=0 }
    $script:fixture[$taskOp[0].Id] = [pscustomobject]@{ Exists=$true; Enabled=$true }
    $script:fixture[$deleteOp[0].Id] = [pscustomobject]@{ Exists=$true; Type='QWord'; Value=[long]12345678900 }
    $r = @(Invoke-STOperations @typedArgs -Mode Apply)
    Assert (@($r | Where-Object { $_.Status -eq 'Changed' }).Count -eq 3) 'Apply must handle registry types, task state and value deletion.'
    Assert ($script:fixture[$regOp[0].Id].Type -eq 'DWord') 'Same numeric value with wrong type must be corrected.'
    Assert (-not $script:fixture[$taskOp[0].Id].Enabled -and -not $script:fixture[$deleteOp[0].Id].Exists) 'Task should be disabled and feedback period removed.'
    $writesBeforeRepeat = $script:writes
    $r = @(Invoke-STOperations @typedArgs -Mode Apply)
    Assert ($script:writes -eq $writesBeforeRepeat) 'Repeated task and registry Apply must not write.'
    $r = @(Invoke-STOperations @typedArgs -Mode Restore -Preview)
    Assert ($script:writes -eq $writesBeforeRepeat -and @($r | Where-Object { $_.Status -eq 'Preview' }).Count -eq 3) 'Restore WhatIf must not change settings.'
    $r = @(Invoke-STOperations @typedArgs -Mode Restore)
    Assert ($script:fixture[$regOp[0].Id].Type -eq 'QWord' -and $script:fixture[$taskOp[0].Id].Enabled -and $script:fixture[$deleteOp[0].Id].Value -eq 12345678900) 'Restore must preserve original types and QWord values.'
    $script:fixture.Remove($regOp[0].Id)
    $script:backupPath = Join-Path $sandbox 'absent-value.json'
    $typedArgs.StatePath = $script:backupPath
    $typedArgs.Operations = $regOp
    $r = @(Invoke-STOperations @typedArgs -Mode Apply)
    $r = @(Invoke-STOperations @typedArgs -Mode Restore)
    Assert (-not $script:fixture[$regOp[0].Id].Exists) 'Restore must remove a value absent before Apply.'
    $foreignArgs = $typedArgs.Clone()
    $foreignArgs.UserSid = 'other-user'
    Assert-Throws { Invoke-STOperations @foreignArgs -Mode Restore } 'Wrong account must reject backup.'
    $b = Get-Content -Raw $script:backupPath | ConvertFrom-Json
    $b.Entries = @($b.Entries[0],$b.Entries[0])
    $b | ConvertTo-Json -Depth 15 | Set-Content $script:backupPath -Encoding UTF8
    Assert-Throws { Invoke-STOperations @typedArgs -Mode Apply } 'Duplicate backup IDs must be rejected before writing.'
    $aiCases = @(
        @('HKLM\SOFTWARE\Policies\BraveSoftware\Brave','BraveAIChatEnabled',0),
        @('HKLM\SOFTWARE\Policies\Google\Chrome','GeminiSettings',1),
        @('HKLM\SOFTWARE\Policies\Google\Chrome','GenAILocalFoundationalModelSettings',1),
        @('HKLM\SOFTWARE\Policies\Google\Chrome','HelpMeWriteSettings',2),
        @('HKLM\SOFTWARE\Policies\Mozilla\Firefox\GenerativeAI','Enabled',0),
        @('HKLM\SOFTWARE\Policies\Mozilla\Firefox\GenerativeAI','Locked',1),
        @('HKLM\SOFTWARE\Policies\Mozilla\Firefox\AIControls\Default','Value','blocked','String'),
        @('HKLM\SOFTWARE\Policies\Mozilla\Firefox\AIControls\Translations','Value','blocked','String'),
        @('HKLM\SOFTWARE\Policies\Microsoft\Edge','Microsoft365CopilotChatIconEnabled',0),
        @('HKLM\SOFTWARE\Policies\WindowsNotepad','DisableAIFeatures',1),
        @('HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsAI','DisableAIDataAnalysis',1)
    )
    Assert (@($ops | Where-Object { $_.Name -eq 'GenAiDefaultSettings' }).Count -eq 0) 'Cloud-only default AI policy must not be presented as a working local switch.'
    $script:fixture.Clear()
    $script:backupPath = Join-Path $sandbox 'all-catalog.json'
    foreach ($catalogOp in $ops) {
        $initial = switch ($catalogOp.Kind) {
            'Service' { [pscustomobject]@{Exists=$true;Start=3;Running=$true;DelayedExists=$false;Delayed=0} }
            'Task' { [pscustomobject]@{Exists=$true;Enabled=$true} }
            'Registry' { [pscustomobject]@{Exists=$false} }
        }
        $script:fixture[$catalogOp.Id] = $initial
    }
    $allArgs = @{Operations=$ops;StatePath=$script:backupPath;UserSid='S-test';MachineId='machine-test'}
    $r = @(Invoke-STOperations @allArgs -Mode Apply)
    Assert (@($r | Where-Object {$_.Status -in @('Error','Conflict')}).Count -eq 0) 'All expanded catalog operations must apply without engine errors.'
    foreach ($aiCase in $aiCases) {
        $caseId = "registry.$($aiCase[0])\$($aiCase[1])"
        Assert ($script:fixture.ContainsKey($caseId)) "Missing AI policy: $caseId"
        $caseType = if ($aiCase.Count -eq 4) { $aiCase[3] } else { 'DWord' }
        Assert ($script:fixture[$caseId].Exists -and $script:fixture[$caseId].Type -eq $caseType -and $script:fixture[$caseId].Value -eq $aiCase[2]) "Incorrect effective local AI value for $caseId"
    }
    $beforeRepeatAll = $script:writes
    $r = @(Invoke-STOperations @allArgs -Mode Apply)
    Assert ($script:writes -eq $beforeRepeatAll -and @($r | Where-Object {$_.Status -ne 'AlreadySet'}).Count -eq 0) 'Every expanded operation must be a no-op on repeat Apply.'
    $allSaved = Get-Content -Raw $script:backupPath | ConvertFrom-Json
    $allSaved.Version = '1.0.0'
    $allSaved | ConvertTo-Json -Depth 15 | Set-Content $script:backupPath -Encoding UTF8
    $r = @(Invoke-STOperations @allArgs -Mode Restore)
    Assert (@($r | Where-Object {$_.Status -in @('Error','Conflict')}).Count -eq 0) 'Restore must accept the version-1 backup schema and expanded catalog.'
    foreach ($catalogOp in $ops) {
        $restored = $script:fixture[$catalogOp.Id]
        switch ($catalogOp.Kind) {
            'Service' { Assert ($restored.Start -eq 3 -and $restored.Running) "Service baseline lost: $($catalogOp.Id)" }
            'Task' { Assert $restored.Enabled "Task baseline lost: $($catalogOp.Id)" }
            'Registry' { Assert (-not $restored.Exists) "Previously absent policy not removed: $($catalogOp.Id)" }
        }
    }
    Write-Host 'PASS: state engine, services, registry types, tasks, idempotency, preview, restore, conflicts and access failures.'
    $loader = Join-Path (Split-Path $PSScriptRoot) 'Get-STOPtelemetry.ps1'
    Assert (Test-Path -LiteralPath $loader) 'Release loader is missing.'
    . $loader
    Assert ($script:STExpectedHash -eq (Get-FileHash -LiteralPath $main -Algorithm SHA256).Hash) 'Generated loader must match the current main script.'
    $child = Join-Path $sandbox 'child payload.ps1'
    [IO.File]::WriteAllText($child, 'param($Mode,[switch]$DisableMDM,[switch]$WhatIf,[switch]$NoAnimation,$StatePath,$AdvancedOptions) @{Mode=$Mode;DisableMDM=[bool]$DisableMDM;Preview=[bool]$WhatIf;NoAnimation=[bool]$NoAnimation;AdvancedOptions=$AdvancedOptions} | ConvertTo-Json | Set-Content -LiteralPath $StatePath; exit 7')
    $childResult = Join-Path $sandbox 'child result.json'
    $childCode = Start-STPayload -Path $child -Options @{Mode='Audit';DisableMDM=$true;Preview=$true;StatePath=$childResult;AdvancedOptions='Office,Developer'}
    $childOutput = Get-Content -Raw -LiteralPath $childResult | ConvertFrom-Json
    Assert ($childCode -eq 7 -and $childOutput.Mode -eq 'Audit' -and $childOutput.DisableMDM -and $childOutput.Preview) 'Real child process must preserve arguments with spaces, switches and nonzero exit status.'
    Assert ($childOutput.AdvancedOptions -ceq 'Office,Developer') 'Real child process must receive the exact comma-separated Advanced selection.'
    $childCode = Start-STPayload -Path $child -Options @{Mode='Menu';DisableMDM=$false;Preview=$false;NoAnimation=$true;StatePath=$childResult}
    $childOutput = Get-Content -Raw -LiteralPath $childResult | ConvertFrom-Json
    Assert ($childCode -eq 7 -and $childOutput.Mode -eq 'Menu' -and $childOutput.NoAnimation) 'Interactive launch must forward NoAnimation, paths and exit status.'
    $payload = Join-Path $sandbox 'payload.ps1'
    [IO.File]::WriteAllText($payload, 'param($Mode) Write-Host $Mode')
    $digest = (Get-FileHash -LiteralPath $payload -Algorithm SHA256).Hash
    Assert (Test-STPayloadHash -Path $payload -ExpectedHash $digest) 'Matching payload hash should be accepted.'
    Assert (-not (Test-STPayloadHash -Path $payload -ExpectedHash ('0' * 64))) 'Wrong hash should be rejected.'
    $script:downloadSource = $payload
    $script:payloadRuns = 0
    $script:payloadOptions = $null
    function Receive-STPayload($Uri, $Path) {
        Assert ($Uri -eq 'https://raw.githubusercontent.com/glassprincess/STOPtelemetry/v1.4.2/STOPtelemetry.ps1') 'Loader must request the fixed release tag.'
        [IO.File]::Copy($script:downloadSource, $Path)
    }
    function Start-STPayload($Path, $Options) {
        $script:payloadRuns++
        $script:payloadOptions = $Options
        return 0
    }
    Assert-Throws { Invoke-STLoader -ExpectedHash ('0' * 64) -Options @{Mode='Apply'} -TempRoot $sandbox } 'Digest mismatch must prevent execution.'
    Assert ($script:payloadRuns -eq 0) 'Mismatched payload must never run.'
    $code = Invoke-STLoader -ExpectedHash $digest -Options @{Mode='Audit';DisableMDM=$true;Preview=$true;StatePath='test-state.json'} -TempRoot $sandbox
    Assert ($code -eq 0 -and $script:payloadRuns -eq 1 -and $script:payloadOptions.Mode -eq 'Audit' -and $script:payloadOptions.Preview -and $script:payloadOptions.DisableMDM -and $script:payloadOptions.StatePath -eq 'test-state.json') 'Loader must forward options and exit status.'
    Assert (@(Get-ChildItem $sandbox -Directory -Filter 'STOPtelemetry-download-*').Count -eq 0) 'Loader must remove temporary downloads after success and failure.'
    Write-Host 'PASS: release loader hash rejection, pinned URL, option forwarding and cleanup.'
    & (Join-Path $PSScriptRoot 'Test-Menu.ps1') -ScratchRoot $ScratchRoot
    & (Join-Path $PSScriptRoot 'Test-ServiceAdapter.ps1')
    & (Join-Path $PSScriptRoot 'Test-Profiles.ps1') -ScratchRoot $ScratchRoot
    & (Join-Path $PSScriptRoot 'Test-Elevation.ps1') -ScratchRoot $ScratchRoot
} finally {
    if ([IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($sandbox)) -ne $scratchBase) { throw 'Unsafe test cleanup path.' }
    [IO.Directory]::Delete($sandbox, $true)
}
