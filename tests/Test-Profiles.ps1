param([string]$ScratchRoot=([IO.Path]::GetTempPath()))
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
. (Join-Path (Split-Path $PSScriptRoot) 'STOPtelemetry.ps1')
$stateReader=${function:Read-STState}
$stateWriter=${function:Write-STState}
function Assert($Condition,[string]$Message){if(-not $Condition){throw "FAIL: $Message"}}
function Must-Throw([scriptblock]$Action,[string]$Message){$caught=$false;try{& $Action | Out-Null}catch{$caught=$true};Assert $caught $Message}

$normal=@(Get-STCatalog)
foreach($name in @('AllowLinguisticDataCollection','DisableDefaultBrowserAgent','UrlKeyedAnonymizedDataCollectionEnabled','DontReportInfectionInformation','POWERSHELL_TELEMETRY_OPTOUT','LetAppsGetDiagnosticInfo')){
    $expected=if($name -eq 'POWERSHELL_TELEMETRY_OPTOUT'){2}else{1}
    Assert (@($normal | Where-Object Name -eq $name).Count -eq $expected) "Normal must include $name in each required scope."
}
Assert (@($normal | Where-Object {$_.Name -eq 'POWERSHELL_TELEMETRY_OPTOUT' -and $_.Path -eq 'HKCU\Environment'}).Count -eq 1) 'Current-user opt-out must prevent a user environment value from overriding machine settings.'
Assert (@($normal | Where-Object Group -eq 'Advanced').Count -eq 0) 'Default Apply must not include optional actions.'
$features=@(Get-STAdvancedFeatures)
Assert ($features.Count -eq 2) 'Advanced must expose only Office diagnostics and Developer telemetry.'
$all=@(Get-STCatalog -IncludeAdvanced -RestoreLegacy)
Assert (@($all.Id | Select-Object -Unique).Count -eq $all.Count) 'Full catalog IDs must be unique.'
foreach($feature in $features){Assert (@($all | Where-Object Feature -eq $feature.Id).Count -gt 0) "Missing advanced group $($feature.Id)."}
$chosen=@(Get-STCatalog -AdvancedOptions 'Office,Developer')
Assert (@($chosen | Where-Object {$_.Group -eq 'Advanced' -and $_.Feature -notin @('Office','Developer')}).Count -eq 0) 'Selection must never enable another advanced feature.'
Assert (@($chosen | Where-Object Feature -eq 'Office').Count -gt 0) 'Requested Office group must be included.'
Must-Throw {Get-STCatalog -AdvancedOptions 'Office,typo'} 'Unknown CLI feature must fail before any mutation.'
& {
    $script:copilotPresent=$true
    function Invoke-STAppxQuery {
        param([switch]$RemoveCopilot)
        if($RemoveCopilot){$script:copilotPresent=$false}
        elseif($script:copilotPresent){[pscustomobject]@{Name='Microsoft.Copilot';Version='1.0'}}
    }
    $operation=@($all | Where-Object Kind -eq 'CopilotApp')[0]
    Assert ((& $stateReader $operation).Installed) 'Copilot adapter must detect an installed package.'
    & $stateWriter $operation ([pscustomobject]@{Exists=$true;Installed=$false})
    Assert (-not (& $stateReader $operation).Installed) 'Copilot adapter must verify package removal.'
    Must-Throw {& $stateWriter $operation ([pscustomobject]@{Exists=$true;Installed=$true})} 'Adapter must not pretend it can reinstall missing app files.'
}

$script:keys=New-Object Collections.Queue
foreach($key in @('X','Enter','Backspace','Escape')){$script:keys.Enqueue($key)}
function Read-STChoiceKey {return $script:keys.Dequeue()}
Assert (Confirm-STAdvancedFeature $features[0]) 'Enter must select a feature, ignoring unrelated keys.'
Assert (-not (Confirm-STAdvancedFeature $features[1])) 'Backspace must skip a feature.'
Assert ($null -eq (Confirm-STAdvancedFeature $features[0])) 'Escape must cancel rather than mean no.'

$context=[pscustomobject]@{Edition='Professional';Build=26100;UBR=5000;Apps=@{Chrome='150.0';Firefox='153.0';Edge='150.0';Brave='1.90';VSCode='1.105';Office='16.0';Notepad='11.2503.16.0';Paint='11.2503.0'}}
$telemetry=@($normal | Where-Object Name -eq 'AllowTelemetry')[0]
Assert ((Get-STSupport $telemetry $context).State -eq 'Unsupported') 'Telemetry=0 must not be advertised as supported on Pro.'
$typing=@($normal | Where-Object Name -eq 'AllowLinguisticDataCollection')[0]
Assert ((Get-STSupport $typing $context).State -eq 'Supported') 'Documented text-input policy should support current Pro.'
$context.Edition='Core'
Assert ((Get-STSupport $typing $context).State -eq 'Unsupported') 'Home must not be silently advertised as supporting Pro policy.'
$context.Edition='Enterprise'
Assert ((Get-STSupport $telemetry $context).State -eq 'Supported') 'Enterprise supports diagnostic data off.'
$context.Edition='ProfessionalEducation'
Assert ((Get-STSupport $telemetry $context).State -eq 'Unsupported') 'Pro Education must not be confused with the Education edition.'
$context.Edition='Enterprise'
$context.Apps.Chrome=$null
$chrome=@($normal | Where-Object Name -eq 'UrlKeyedAnonymizedDataCollectionEnabled')[0]
Assert ((Get-STSupport $chrome $context).State -eq 'NotInstalled') 'Absent browser must not be configured or claimed verified.'
$context.Apps.Chrome='68.0'
Assert ((Get-STSupport $chrome $context).State -eq 'Unsupported') 'Browser version below documented minimum must be detected.'
$vscode=@($all | Where-Object Name -eq 'TelemetryLevel')[0]
$context.Apps.VSCode='1.98'
Assert ((Get-STSupport $vscode $context).State -eq 'Unsupported') 'TelemetryLevel policy requires VS Code 1.99, not just the older policy framework.'
$suggest=@($all | Where-Object {$_.Path -like '*\FirefoxSuggest' -and $_.Name -eq 'WebSuggestions'})[0]
$context.Apps.Firefox='115.3.1'
Assert ((Get-STSupport $suggest $context).State -ne 'Unsupported') 'Firefox ESR 115.3 must not be rejected using the release-channel minimum118.'
$context.Apps.Firefox='153.0'

$base=[IO.Path]::GetFullPath($ScratchRoot).TrimEnd('\')
$sandbox=Join-Path $base ('STOPtelemetry-profile-tests-'+[guid]::NewGuid().ToString('N'))
[IO.Directory]::CreateDirectory($sandbox) | Out-Null
try{
    $script:states=@{};$script:writes=0
    function Read-STState($Operation){if($script:states.ContainsKey($Operation.Id)){return $script:states[$Operation.Id]};return [pscustomobject]@{Exists=$false}}
    function Write-STState($Operation,$State){$script:writes++;$script:states[$Operation.Id]=$State}
    $path=Join-Path $sandbox 'state.json'
    $ops=@($chosen | Where-Object {$_.Kind -eq 'Registry'})
    $args=@{Operations=$ops;StatePath=$path;UserSid='S-test';MachineId='M-test'}
    $result=@(Invoke-STOperations @args -Mode Apply)
    Assert (@($result | Where-Object Status -eq 'Error').Count -eq 0) 'Normal plus selected advanced registry settings must apply.'
    $writes=$script:writes
    $null=Invoke-STOperations @args -Mode Apply
    Assert ($script:writes -eq $writes) 'Selected advanced settings must be idempotent.'
    $office=@($ops | Where-Object Name -eq 'SendTelemetry')[0]
    $script:states[$office.Id]=[pscustomobject]@{Exists=$true;Type='DWord';Value=2}
    $result=@(Invoke-STOperations @args -Mode Audit -Context $context)
    $row=@($result | Where-Object Id -eq $office.Id)[0]
    Assert ($row.Group -eq 'Advanced' -and $row.Drift -eq 'ChangedSinceApply') 'Status must group optional settings and detect baseline drift.'
    Assert ($row.Verification -eq 'LocalValueOnly') 'Registry comparison must not claim effective enforcement.'
    Assert ($script:writes -eq $writes) 'Enhanced Audit must not mutate Windows.'
    $damaged=Join-Path $sandbox 'damaged.json'
    [IO.File]::WriteAllText($damaged,'not JSON')
    $brokenArgs=$args.Clone();$brokenArgs.StatePath=$damaged
    $live=@(Invoke-STOperations @brokenArgs -Mode Audit -Context $context -WarningAction SilentlyContinue)
    Assert ($live.Count -eq $ops.Count -and $live[0].Drift -eq 'BaselineUnavailable') 'A damaged backup must not prevent live Audit.'
    $result=@(Invoke-STOperations @args -Mode Restore)
    Assert (@($result | Where-Object Id -eq $office.Id)[0].Status -eq 'Conflict') 'Restore must preserve external edits to advanced policies.'
    Assert (@($result | Where-Object Status -eq 'Restored').Count -gt 0) 'Other selected advanced settings must restore.'
    $newPath=Join-Path $sandbox 'unsupported.json'
    $context.Edition='Professional'
    $result=@(Invoke-STOperations -Operations @($telemetry) -Mode Apply -StatePath $newPath -UserSid 'S-test' -MachineId 'M-test' -Context $context)
    Assert ($result[0].Status -eq 'Unsupported' -and -not (Test-Path $newPath)) 'Unsupported Apply must not write or create a baseline.'
    $restorePath=Join-Path $sandbox 'legacy-telemetry.json'
    $script:states[$telemetry.Id]=[pscustomobject]@{Exists=$true;Type='DWord';Value=1}
    $legacyArgs=@{Operations=@($telemetry);StatePath=$restorePath;UserSid='S-test';MachineId='M-test'}
    $null=Invoke-STOperations @legacyArgs -Mode Apply
    $result=@(Invoke-STOperations @legacyArgs -Mode Restore -Context $context)
    Assert ($result[0].Status -eq 'Restored' -and $script:states[$telemetry.Id].Value -eq 1) 'Support gating must never prevent rollback of previously saved settings.'
    $copilot=@($all | Where-Object Kind -eq 'CopilotApp')[0]
    $script:states[$copilot.Id]=[pscustomobject]@{Exists=$true;Installed=$true}
    $copilotPath=Join-Path $sandbox 'copilot.json'
    $copilotArgs=@{Operations=@($copilot);StatePath=$copilotPath;UserSid='S-test';MachineId='M-test'}
    Save-STBackup ([pscustomobject]@{Schema=1;Version='1.4.2';UserSid='S-test';MachineId='M-test';Entries=@([pscustomobject]@{Id=$copilot.Id;Before=[pscustomobject]@{Exists=$true;Installed=$true};After=[pscustomobject]@{Exists=$true;Installed=$false}})}) $copilotPath -CreateOnly
    $script:states[$copilot.Id]=[pscustomobject]@{Exists=$true;Installed=$false}
    $writes=$script:writes
    $result=@(Invoke-STOperations @copilotArgs -Mode Restore)
    Assert ($result[0].Status -eq 'ManualRestore' -and $script:writes -eq $writes) 'Uninstalled Copilot requires explicit Store reinstall, never a fake automatic restore.'
    $contextText=(& {Show-STStatus -Results $result -Context $context} 6>&1 | ForEach-Object ToString) -join "`n"
    Assert ($contextText -match '\[NORMAL\]' -and $contextText -match '\[ADVANCED\]') 'Check status must show separate Normal and Advanced blocks.'
    Write-Host 'PASS: profile boundaries, raw key choices, support gating, optional rollback and honest status.'
}finally{
    if([IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($sandbox)) -ne $base){throw 'Unsafe profile test cleanup'}
    [IO.Directory]::Delete($sandbox,$true)
}
