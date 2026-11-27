#Requires -Version 5.1
<#
.SYNOPSIS
Disables selected Windows services, diagnostic collection and supported AI features.
.DESCRIPTION
Apply saves original values before changes. Audit and WhatIf do not write.
Restore uses the same account and machine and refuses conflicting changes.
User preferences apply to the account running PowerShell, including after UAC.
#>
[CmdletBinding(SupportsShouldProcess=$true, ConfirmImpact='Medium')]
param(
    [ValidateSet('Apply','Audit','Restore')][string]$Mode = 'Apply',
    [switch]$DisableMDM,
    [string]$StatePath = (Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'STOPtelemetry\state.json')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-STCatalog {
    param([switch]$DisableMDM)
    foreach ($name in @(
        'DiagTrack','WerSvc','SysMain','dmwappushservice',
        'WdiServiceHost','WdiSystemHost','DPS','RemoteRegistry','Fax',
        'SCPolicySvc','ScDeviceEnum','SCardSvr','TabletInputService',
        'MapsBroker','lfsvc','RetailDemo','wisvc',
        'XblAuthManager','XblGameSave','XboxNetApiSvc'
    )) {
        [pscustomobject]@{ Id="service.$name"; Kind='Service'; Name=$name; Path=''; Value=$null; Remove=$false }
    }
    if ($DisableMDM) {
        foreach ($name in @('DmEnrollmentSvc')) {
            [pscustomobject]@{ Id="service.$name"; Kind='Service'; Name=$name; Path=''; Value=$null; Remove=$false }
        }
    }
    $tasks = @(
        'Application Experience\Microsoft Compatibility Appraiser',
        'Application Experience\Microsoft Compatibility Appraiser Exp',
        'Application Experience\ProgramDataUpdater',
        'Application Experience\StartupAppTask',
        'Customer Experience Improvement Program\Consolidator',
        'Customer Experience Improvement Program\UsbCeip',
        'Customer Experience Improvement Program\KernelCeipTask',
        'DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector',
        'Autochk\Proxy',
        'Feedback\Siuf\DmClient',
        'Feedback\Siuf\DmClientOnScenarioDownload',
        'Windows Error Reporting\QueueReporting'
    )
    foreach ($task in $tasks) {
        $full = '\Microsoft\Windows\' + $task
        [pscustomobject]@{ Id="task.$task"; Kind='Task'; Name=($full.Split('\')[-1]); Path=$full; Value=$null; Remove=$false }
    }
    $reg = @(
        @('HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection','AllowTelemetry',0),
        @('HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection','AllowTelemetry',0),
        @('HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection','DoNotShowFeedbackNotifications',1),
        @('HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection','LimitDiagnosticLogCollection',1),
        @('HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection','LimitDumpCollection',1),
        @('HKLM\SOFTWARE\Policies\Microsoft\SQMClient\Windows','CEIPEnable',0),
        @('HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting','Disabled',1),
        @('HKLM\SOFTWARE\Policies\Microsoft\Windows\AppCompat','AITEnable',0),
        @('HKLM\SOFTWARE\Policies\Microsoft\Windows\AppCompat','DisableInventory',1),
        @('HKLM\SOFTWARE\Policies\Microsoft\Windows\System','PublishUserActivities',0),
        @('HKLM\SOFTWARE\Policies\Microsoft\Windows\System','UploadUserActivities',0),
        @('HKLM\SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo','DisabledByGroupPolicy',1),
        @('HKCU\SOFTWARE\Policies\Microsoft\Windows\CloudContent','DisableTailoredExperiencesWithDiagnosticData',1),
        @('HKLM\SOFTWARE\Policies\Microsoft\Edge','PersonalizationReportingEnabled',0),
        @('HKLM\SOFTWARE\Policies\Microsoft\Edge','DiagnosticData',0),
        @('HKCU\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo','Enabled',0),
        @('HKCU\Software\Microsoft\Windows\CurrentVersion\Privacy','TailoredExperiencesWithDiagnosticDataEnabled',0),
        @('HKCU\Software\Microsoft\Siuf\Rules','NumberOfSIUFInPeriod',0),
        @('HKLM\SOFTWARE\Policies\BraveSoftware\Brave','BraveAIChatEnabled',0),
        @('HKLM\SOFTWARE\Policies\BraveSoftware\Brave','BraveP3AEnabled',0),
        @('HKLM\SOFTWARE\Policies\BraveSoftware\Brave','BraveStatsPingEnabled',0),
        @('HKLM\SOFTWARE\Policies\Google\Chrome','MetricsReportingEnabled',0),
        @('HKLM\SOFTWARE\Policies\Google\Chrome','GenAILocalFoundationalModelSettings',1),
        @('HKLM\SOFTWARE\Policies\Google\Chrome','GeminiSettings',1),
        @('HKLM\SOFTWARE\Policies\Google\Chrome','GeminiActOnWebSettings',1),
        @('HKLM\SOFTWARE\Policies\Google\Chrome','AIModeSettings',1),
        @('HKLM\SOFTWARE\Policies\Google\Chrome','ThirdPartyAiChatSettings',1),
        @('HKLM\SOFTWARE\Policies\Google\Chrome','ChromeSuggestionsSettings',1),
        @('HKLM\SOFTWARE\Policies\Google\Chrome','HelpMeWriteSettings',2),
        @('HKLM\SOFTWARE\Policies\Google\Chrome','CreateThemesSettings',2),
        @('HKLM\SOFTWARE\Policies\Google\Chrome','TabOrganizerSettings',2),
        @('HKLM\SOFTWARE\Policies\Google\Chrome','HistorySearchSettings',2),
        @('HKLM\SOFTWARE\Policies\Google\Chrome','DevToolsGenAiSettings',2),
        @('HKLM\SOFTWARE\Policies\Google\Chrome','TabCompareSettings',2),
        @('HKLM\SOFTWARE\Policies\Google\Chrome','AutofillPredictionSettings',2),
        @('HKLM\SOFTWARE\Policies\Google\Chrome','TryOnYouSettings',2),
        @('HKLM\SOFTWARE\Policies\Mozilla\Firefox','DisableTelemetry',1),
        @('HKLM\SOFTWARE\Policies\Mozilla\Firefox','DisableFirefoxStudies',1),
        @('HKLM\SOFTWARE\Policies\Mozilla\Firefox\GenerativeAI','Enabled',0),
        @('HKLM\SOFTWARE\Policies\Mozilla\Firefox\GenerativeAI','Chatbot',0),
        @('HKLM\SOFTWARE\Policies\Mozilla\Firefox\GenerativeAI','SmartWindow',0),
        @('HKLM\SOFTWARE\Policies\Mozilla\Firefox\GenerativeAI','LinkPreviews',0),
        @('HKLM\SOFTWARE\Policies\Mozilla\Firefox\GenerativeAI','TabGroups',0),
        @('HKLM\SOFTWARE\Policies\Mozilla\Firefox\GenerativeAI','Locked',1),
        @('HKLM\SOFTWARE\Policies\Microsoft\Edge','HubsSidebarEnabled',0),
        @('HKLM\SOFTWARE\Policies\Microsoft\Edge','Microsoft365CopilotChatIconEnabled',0),
        @('HKLM\SOFTWARE\Policies\Microsoft\Edge','CopilotPageContext',0),
        @('HKLM\SOFTWARE\Policies\Microsoft\Edge','EdgeEntraCopilotPageContext',0),
        @('HKLM\SOFTWARE\Policies\Microsoft\Edge','CopilotNewTabPageEnabled',0),
        @('HKLM\SOFTWARE\Policies\Microsoft\Edge','AllowBrowsingWithCopilot',0),
        @('HKLM\SOFTWARE\Policies\Microsoft\Edge','AIGenThemesEnabled',0),
        @('HKLM\SOFTWARE\Policies\Microsoft\Edge','GenAILocalFoundationalModelSettings',1),
        @('HKCU\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot','TurnOffWindowsCopilot',1),
        @('HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsAI','DisableAIDataAnalysis',1),
        @('HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsAI','DisableClickToDo',1),
        @('HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint','DisableCocreator',1),
        @('HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint','DisableGenerativeFill',1),
        @('HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint','DisableImageCreator',1),
        @('HKLM\SOFTWARE\Policies\WindowsNotepad','DisableAIFeatures',1)
    )
    foreach ($item in $reg) {
        [pscustomobject]@{ Id="registry.$($item[0])\$($item[1])"; Kind='Registry'; Path=$item[0]; Name=$item[1]; Value=$item[2]; Remove=$false }
    }
    foreach ($feature in @('Default','Translations','PDFAltText','SmartTabGroups','LinkPreviewKeyPoints','SidebarChatbot','SmartWindow','SpeechRecognition')) {
        $path = 'HKLM\SOFTWARE\Policies\Mozilla\Firefox\AIControls\' + $feature
        [pscustomobject]@{ Id="registry.$path\Value"; Kind='Registry'; Path=$path; Name='Value'; Type='String'; Value='blocked'; Remove=$false }
        [pscustomobject]@{ Id="registry.$path\Locked"; Kind='Registry'; Path=$path; Name='Locked'; Value=1; Remove=$false }
    }
    [pscustomobject]@{ Id='registry.HKCU\Software\Microsoft\Siuf\Rules\PeriodInNanoSeconds'; Kind='Registry'; Path='HKCU\Software\Microsoft\Siuf\Rules'; Name='PeriodInNanoSeconds'; Value=$null; Remove=$true }
}

function Open-STRegistryRoot {
    param([string]$Path)
    $hive = switch ($Path.Split('\')[0]) {
        'HKLM' { [Microsoft.Win32.RegistryHive]::LocalMachine }
        'HKCU' { [Microsoft.Win32.RegistryHive]::CurrentUser }
        default { throw 'Unsupported registry hive.' }
    }
    [Microsoft.Win32.RegistryKey]::OpenBaseKey($hive, [Microsoft.Win32.RegistryView]::Registry64)
}

function Read-STRegistry {
    param([string]$Path, [string]$Name)
    $root = Open-STRegistryRoot $Path
    $key = $null
    try {
        $key = $root.OpenSubKey($Path.Substring(5), $false)
        if ($null -eq $key -or $Name -notin $key.GetValueNames()) {
            return [pscustomobject]@{ Exists=$false }
        }
        [pscustomobject]@{
            Exists=$true
            Type=$key.GetValueKind($Name).ToString()
            Value=$key.GetValue($Name, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
        }
    } finally {
        if ($null -ne $key) { $key.Dispose() }
        $root.Dispose()
    }
}

function Write-STRegistry {
    param([string]$Path, [string]$Name, $State)
    $root = Open-STRegistryRoot $Path
    $key = $null
    try {
        if (-not $State.Exists) {
            $key = $root.OpenSubKey($Path.Substring(5), $true)
            if ($null -ne $key) { $key.DeleteValue($Name, $false) }
            return
        }
        $key = $root.CreateSubKey($Path.Substring(5))
        $type = [Microsoft.Win32.RegistryValueKind]([Enum]::Parse([Microsoft.Win32.RegistryValueKind], $State.Type))
        $value = switch ($State.Type) {
            'DWord' { [int]$State.Value }
            'QWord' { [long]$State.Value }
            'Binary' { ,([byte[]]$State.Value) }
            'None' { ,([byte[]]$State.Value) }
            'MultiString' { ,([string[]]$State.Value) }
            default { [string]$State.Value }
        }
        $key.SetValue($Name, $value, $type)
    } finally {
        if ($null -ne $key) { $key.Dispose() }
        $root.Dispose()
    }
}

function Get-STTask {
    param([string]$Path)
    $scheduler = New-Object -ComObject 'Schedule.Service'
    $scheduler.Connect()
    $cut = $Path.LastIndexOf('\')
    try {
        $folder = $scheduler.GetFolder($Path.Substring(0, $cut))
        $folder.GetTask($Path.Substring($cut + 1))
    } catch {
        # COM wrappers preserve the underlying HRESULT in the inner exception.
        $cause = $_.Exception
        while ($null -ne $cause.InnerException) { $cause = $cause.InnerException }
        if ($cause.HResult -in @(-2147024894, -2147024893, -2147216625)) { return $null }
        throw
    }
}

function Read-STState {
    param($Operation)
    switch ($Operation.Kind) {
        'Registry' { Read-STRegistry $Operation.Path $Operation.Name }
        'Task' {
            $task = Get-STTask $Operation.Path
            if ($null -eq $task) { return [pscustomobject]@{ Exists=$false } }
            [pscustomobject]@{ Exists=$true; Enabled=[bool]$task.Enabled }
        }
        'Service' {
            $service = Get-CimInstance -ClassName Win32_Service -Filter "Name='$($Operation.Name)'" -ErrorAction Stop
            if ($null -eq $service) { return [pscustomobject]@{ Exists=$false } }
            if ($service.State -notin @('Running','Stopped')) { throw "Service is in transient/unsupported state: $($service.State). Retry later." }
            $path = 'HKLM\SYSTEM\CurrentControlSet\Services\' + $Operation.Name
            $start = Read-STRegistry $path 'Start'
            $delayed = Read-STRegistry $path 'DelayedAutoStart'
            if (-not $start.Exists -or $start.Value -notin @(2,3,4)) { throw 'Unsupported service startup configuration.' }
            [pscustomobject]@{
                Exists=$true; Start=[int]$start.Value; Running=($service.State -eq 'Running')
                DelayedExists=[bool]$delayed.Exists; Delayed=$(if ($delayed.Exists) { [int]$delayed.Value } else { 0 })
            }
        }
        default { throw 'Unknown operation kind.' }
    }
}

function Write-STState {
    param($Operation, $State)
    switch ($Operation.Kind) {
        'Registry' { Write-STRegistry $Operation.Path $Operation.Name $State }
        'Task' {
            $task = Get-STTask $Operation.Path
            if ($null -eq $task) { throw 'Task disappeared before the change.' }
            $task.Enabled = [bool]$State.Enabled
        }
        'Service' {
            $startup = switch ([int]$State.Start) { 2 { 'Automatic' }; 3 { 'Manual' }; 4 { 'Disabled' }; default { throw 'Unsupported startup type.' } }
            Set-Service -Name $Operation.Name -StartupType $startup -ErrorAction Stop
            $delayed = if ($State.DelayedExists) {
                [pscustomobject]@{ Exists=$true; Type='DWord'; Value=[int]$State.Delayed }
            } else { [pscustomobject]@{ Exists=$false } }
            Write-STRegistry ('HKLM\SYSTEM\CurrentControlSet\Services\' + $Operation.Name) 'DelayedAutoStart' $delayed
            $svc = Get-Service -Name $Operation.Name -ErrorAction Stop
            if ($State.Running) {
                if ($svc.Status -ne 'Running') { $svc.Start() }
                $wanted = [System.ServiceProcess.ServiceControllerStatus]::Running
            } else {
                if ($svc.Status -ne 'Stopped') { Stop-Service -Name $Operation.Name -NoWait -ErrorAction Stop }
                $wanted = [System.ServiceProcess.ServiceControllerStatus]::Stopped
            }
            $svc.WaitForStatus($wanted, [timespan]::FromSeconds(20))
        }
    }
}

function Get-STDesiredState {
    param($Operation, $Current)
    switch ($Operation.Kind) {
        'Registry' {
            if ($Operation.Remove) { return [pscustomobject]@{ Exists=$false } }
            $type = if ($null -ne $Operation.PSObject.Properties['Type']) { $Operation.Type } else { 'DWord' }
            [pscustomobject]@{ Exists=$true; Type=$type; Value=$Operation.Value }
        }
        'Task' { [pscustomobject]@{ Exists=$true; Enabled=$false } }
        'Service' {
            [pscustomobject]@{ Exists=$true; Start=4; Running=$false; DelayedExists=$Current.DelayedExists; Delayed=$Current.Delayed }
        }
    }
}

function Test-STStateEqual {
    param($Operation, $Left, $Right)
    if ([bool]$Left.Exists -ne [bool]$Right.Exists) { return $false }
    if (-not $Left.Exists) { return $true }
    switch ($Operation.Kind) {
        'Registry' { return $Left.Type -eq $Right.Type -and (ConvertTo-Json -InputObject $Left.Value -Compress) -ceq (ConvertTo-Json -InputObject $Right.Value -Compress) }
        'Task' { return [bool]$Left.Enabled -eq [bool]$Right.Enabled }
        'Service' {
            return $Left.Start -eq $Right.Start -and $Left.Running -eq $Right.Running -and $Left.DelayedExists -eq $Right.DelayedExists -and (-not $Left.DelayedExists -or $Left.Delayed -eq $Right.Delayed)
        }
    }
    return $false
}

function Save-STBackup {
    param($Backup, [string]$Path)
    $full = [IO.Path]::GetFullPath($Path)
    $dir = [IO.Path]::GetDirectoryName($full)
    [IO.Directory]::CreateDirectory($dir) | Out-Null
    $temp = Join-Path $dir ([IO.Path]::GetRandomFileName())
    try {
        [IO.File]::WriteAllText($temp, ($Backup | ConvertTo-Json -Depth 15), (New-Object Text.UTF8Encoding($false)))
        if ([IO.File]::Exists($full)) { [IO.File]::Replace($temp, $full, [NullString]::Value) }
        else { [IO.File]::Move($temp, $full) }
    } finally {
        if ([IO.File]::Exists($temp)) { [IO.File]::Delete($temp) }
    }
}

function Test-STSavedState {
    param($Operation, $State)
    if ($null -eq $State -or $State.Exists -isnot [bool]) { throw 'Invalid saved state.' }
    if (-not $State.Exists) {
        if ($Operation.Kind -ne 'Registry') { throw 'Invalid baseline for a service/task.' }
        return
    }
    switch ($Operation.Kind) {
        'Service' {
            if ($State.Start -notin @(2,3,4) -or $State.Running -isnot [bool] -or $State.DelayedExists -isnot [bool] -or $State.Delayed -notin @(0,1)) { throw 'Invalid saved service configuration.' }
        }
        'Task' { if ($State.Enabled -isnot [bool]) { throw 'Invalid saved task configuration.' } }
        'Registry' {
            if ($State.Type -notin @('DWord','QWord','String','ExpandString','MultiString','Binary','None')) { throw 'Invalid saved registry type.' }
            if ($null -eq $State.PSObject.Properties['Value']) { throw 'Missing saved registry value.' }
            if ($State.Type -eq 'DWord') { $null = [int]$State.Value }
            if ($State.Type -eq 'QWord') { $null = [long]$State.Value }
        }
    }
}

function Read-STBackup {
    param([string]$Path, [string]$UserSid, [string]$MachineId)
    if (-not [IO.File]::Exists([IO.Path]::GetFullPath($Path))) { return $null }
    if ((Get-Item -LiteralPath $Path).Length -gt 2097152) { throw 'Backup exceeds 2 MiB.' }
    $backup = [IO.File]::ReadAllText([IO.Path]::GetFullPath($Path)) | ConvertFrom-Json
    if ($backup.Schema -ne 1 -or $backup.UserSid -cne $UserSid -or $backup.MachineId -cne $MachineId) { throw 'Backup belongs to another account, machine, or schema.' }
    $allowed = @{}
    foreach ($op in @(Get-STCatalog -DisableMDM)) { $allowed[$op.Id] = $op }
    $seen = @{}
    foreach ($entry in @($backup.Entries)) {
        if (-not $allowed.ContainsKey($entry.Id) -or $seen.ContainsKey($entry.Id)) { throw 'Unknown or duplicate backup operation.' }
        $seen[$entry.Id] = $true
        Test-STSavedState $allowed[$entry.Id] $entry.Before
        if ($null -ne $entry.After) { Test-STSavedState $allowed[$entry.Id] $entry.After }
    }
    return $backup
}

function Invoke-STOperations {
    param([object[]]$Operations, [ValidateSet('Apply','Audit','Restore')][string]$Mode,
        [string]$StatePath, [string]$UserSid, [string]$MachineId, [switch]$Preview)
    $backup = if ($Mode -ne 'Audit') { Read-STBackup $StatePath $UserSid $MachineId } else { $null }
    if ($Mode -eq 'Restore' -and $null -eq $backup) { throw 'No backup exists. Nothing can be restored.' }
    if ($null -eq $backup) {
        $backup = [pscustomobject]@{ Schema=1; Version='1.1.0'; UserSid=$UserSid; MachineId=$MachineId; Entries=@() }
    }
    $entries = @{}
    foreach ($entry in @($backup.Entries)) { $entries[$entry.Id] = $entry }
    foreach ($op in $Operations) {
        $status = 'Error'
        $detail = ''
        try {
            if ($Mode -eq 'Restore' -and -not $entries.ContainsKey($op.Id)) { continue }
            $current = Read-STState $op
            if ($op.Kind -ne 'Registry' -and -not $current.Exists) { $status='Absent' }
            else {
                $desired = Get-STDesiredState $op $current
                if ($Mode -eq 'Restore') {
                    $entry = $entries[$op.Id]
                    $desired = $entry.Before
                    $after = $entry.After
                    $intended = Get-STDesiredState $op $entry.Before
                    $known = (Test-STStateEqual $op $current $desired) -or (Test-STStateEqual $op $current $intended)
                    if ($null -ne $after) { $known = $known -or (Test-STStateEqual $op $current $after) }
                    elseif ($op.Kind -eq 'Service') {
                        # A crash can occur between disabling startup and completing a stop.
                        $intermediate = Get-STDesiredState $op $entry.Before
                        $intermediate.Running = $entry.Before.Running
                        $known = $known -or (Test-STStateEqual $op $current $intermediate)
                    }
                    if (-not $known) {
                        $status='Conflict'; $detail='Changed since STOPtelemetry ran; preserved.'
                    }
                }
                if ($status -ne 'Conflict') {
                    if (Test-STStateEqual $op $current $desired) { $status='AlreadySet' }
                    elseif ($Mode -eq 'Audit') { $status='Needed' }
                    elseif ($Preview) { $status='Preview' }
                    else {
                        if ($Mode -eq 'Apply') {
                            if (-not $entries.ContainsKey($op.Id)) {
                                $entry = [pscustomobject]@{ Id=$op.Id; Before=$current; After=$null }
                                $entries[$op.Id] = $entry
                                $backup.Entries = @($backup.Entries) + @($entry)
                            }
                            $entry = $entries[$op.Id]
                            Save-STBackup $backup $StatePath
                        }
                        try {
                            Write-STState $op $desired
                            $actual = Read-STState $op
                            if (-not (Test-STStateEqual $op $actual $desired)) { throw 'Verification after write failed.' }
                            $status = if ($Mode -eq 'Restore') { 'Restored' } else { 'Changed' }
                        } finally {
                            if ($Mode -eq 'Apply') {
                                # Retain observable partial results so a failed stop can still be reverted.
                                try { $entry.After = Read-STState $op }
                                catch { $entry.After = $null }
                                Save-STBackup $backup $StatePath
                            }
                        }
                    }
                }
            }
        } catch { $status='Error'; $detail=$_.Exception.Message }
        [pscustomobject]@{ Id=$op.Id; Status=$status; Detail=$detail }
    }
}

function Invoke-STOPtelemetry {
    [CmdletBinding(SupportsShouldProcess=$true, ConfirmImpact='Medium')]
    param([string]$Mode, [switch]$DisableMDM, [string]$StatePath)
    if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT -or [Environment]::OSVersion.Version.Build -lt 10240) { throw 'Windows 10/11 is required.' }
    if (-not [Environment]::Is64BitProcess) { throw 'Run a 64-bit PowerShell process.' }
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $sid = $identity.User.Value
    if ($Mode -ne 'Audit' -and -not ([Security.Principal.WindowsPrincipal]$identity).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'Open 64-bit PowerShell as Administrator. User settings affect that account.'
    }
    $machine = Read-STRegistry 'HKLM\SOFTWARE\Microsoft\Cryptography' 'MachineGuid'
    $machineId = [string]$machine.Value
    $preview = [bool]$WhatIfPreference
    Write-Host "STOPtelemetry 1.1.0 | $Mode | account: $($identity.Name)"
    Write-Host 'SysMain is included by project choice; performance improvement is not guaranteed.'
    Write-Host 'Policy values do not prove zero network traffic; Windows edition and management policy can limit their effect.'
    if ($Mode -eq 'Apply') {
        Write-Warning 'Expanded profile disables MDM push, troubleshooting, smart cards, location/offline maps, legacy touch input and Xbox Live services. These functions can stop working.'
        Write-Warning 'Disabling Recall snapshots can delete existing Recall history. Settings backup cannot restore that history.'
        Write-Host 'Modern TextInputManagementService, XboxGipSvc, GamingServices and Virtual Disk are preserved.'
    }
    if ($DisableMDM) { Write-Warning 'MDM enrollment is also disabled. Intune/work or school management can stop working.' }
    if (-not $preview -and $Mode -ne 'Audit' -and -not $PSCmdlet.ShouldProcess('Expanded Windows service and AI policy catalog', $Mode)) { return 0 }
    $mutex = $null
    $locked = $false
    try {
        if ($Mode -ne 'Audit' -and -not $preview) {
            $mutex = New-Object Threading.Mutex($false, 'Global\STOPtelemetry-v1')
            try { $locked = $mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $locked=$true }
            if (-not $locked) { throw 'Another STOPtelemetry process is changing settings.' }
        }
        $ops = @(Get-STCatalog -DisableMDM:($DisableMDM -or $Mode -eq 'Restore'))
        $result = @(Invoke-STOperations -Operations $ops -Mode $Mode -StatePath $StatePath -UserSid $sid -MachineId $machineId -Preview:$preview)
        $result | Format-Table -AutoSize -Wrap | Out-Host
        $failed = @($result | Where-Object { $_.Status -in @('Error','Conflict') }).Count
        if ($Mode -ne 'Audit' -and -not $preview) {
            $dir = Split-Path -Parent ([IO.Path]::GetFullPath($StatePath))
            [IO.Directory]::CreateDirectory($dir) | Out-Null
            $log = Join-Path $dir ('results-' + [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss-fffffff') + '.json')
            [IO.File]::WriteAllText($log, (ConvertTo-Json -InputObject $result -Depth 5), (New-Object Text.UTF8Encoding($false)))
            Write-Host "Backup: $StatePath"
            Write-Host "Results: $log"
            if ($Mode -eq 'Apply') { Write-Host 'Restart Windows when convenient; no restart is performed automatically.' }
        }
        if ($failed -gt 0) { return 1 }
        return 0
    } finally {
        if ($locked) { $mutex.ReleaseMutex() }
        if ($null -ne $mutex) { $mutex.Dispose() }
        $identity.Dispose()
    }
}

if ($MyInvocation.InvocationName -ne '.') {
    $runOptions = @{ Mode=$Mode; DisableMDM=$DisableMDM; StatePath=$StatePath; WhatIf=[bool]$WhatIfPreference }
    if ($PSBoundParameters.ContainsKey('Confirm')) { $runOptions.Confirm = $PSBoundParameters['Confirm'] }
    try { exit (Invoke-STOPtelemetry @runOptions) }
    catch { Write-Error $_ -ErrorAction Continue; exit 1 }
}
