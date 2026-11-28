param([string]$ScratchRoot = ([IO.Path]::GetTempPath()))
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
. (Join-Path (Split-Path $PSScriptRoot) 'STOPtelemetry.ps1')
function Assert($Condition, [string]$Message) { if (-not $Condition) { throw "FAIL: $Message" } }
function Must-Throw([scriptblock]$Action, [string]$Message) {
    $caught=$false
    try { & $Action | Out-Null } catch { $caught=$true }
    Assert $caught $Message
}
$base=[IO.Path]::GetFullPath($ScratchRoot).TrimEnd('\')
$sandbox=Join-Path $base ('STOPtelemetry-ui-tests-'+[guid]::NewGuid().ToString('N'))
[IO.Directory]::CreateDirectory($sandbox) | Out-Null
try {
    $catalog=@(Get-STCatalog)
    $service=@($catalog | Where-Object {$_.Id -eq 'service.SysMain'})[0]
    $registry=@($catalog | Where-Object {$_.Name -eq 'BraveAIChatEnabled'})[0]
    $absent=@($catalog | Where-Object {$_.Id -eq 'service.Fax'})[0]
    $script:states=@{}
    $script:states[$service.Id]=[pscustomobject]@{Exists=$true;Start=3;Running=$true;DelayedExists=$false;Delayed=0}
    $script:states[$registry.Id]=[pscustomobject]@{Exists=$false}
    $script:states[$absent.Id]=[pscustomobject]@{Exists=$false}
    $script:failRead=$false
    $script:writeCount=0
    function Read-STState($Operation) {
        if($script:failRead){throw 'Simulated read failure'}
        $script:states[$Operation.Id]
    }
    function Write-STState($Operation,$State) { $script:writeCount++; $script:states[$Operation.Id]=$State }
    $snapshotPath=Join-Path $sandbox 'backup-test.json'
    $snapshotArgs=@{Operations=@($service,$registry,$absent);StatePath=$snapshotPath;UserSid='S-test';MachineId='machine-test'}
    New-STSnapshot @snapshotArgs | Out-Null
    Assert ($script:writeCount -eq 0) 'Creating a snapshot must never write OS settings.'
    $saved=Read-STBackup -Path $snapshotPath -UserSid 'S-test' -MachineId 'machine-test'
    Assert ($saved.Entries.Count -eq 2 -and $saved.Entries[0].Before.Start -eq 3) 'Snapshot must capture existing service state and absent registry values, skipping absent services.'
    $savedHash=(Get-FileHash $snapshotPath).Hash
    Must-Throw {New-STSnapshot @snapshotArgs} 'Snapshot must refuse to replace an existing file.'
    Assert ((Get-FileHash $snapshotPath).Hash -eq $savedHash) 'Existing backup must remain unchanged.'
    $script:states[$service.Id]=[pscustomobject]@{Exists=$true;Start=4;Running=$false;DelayedExists=$false;Delayed=0}
    $script:states[$registry.Id]=[pscustomobject]@{Exists=$true;Type='DWord';Value=0}
    $result=@(Invoke-STOperations @snapshotArgs -Mode Restore)
    Assert (@($result | Where-Object {$_.Status -eq 'Restored'}).Count -eq 2) 'A manual snapshot must restore through the existing state engine.'
    Assert ($script:states[$service.Id].Start -eq 3 -and $script:states[$service.Id].Running -and -not $script:states[$registry.Id].Exists) 'Manual restore must return original values.'
    $incomplete=Join-Path $sandbox 'backup-incomplete.json'
    $badArgs=$snapshotArgs.Clone(); $badArgs.StatePath=$incomplete
    $script:failRead=$true
    Must-Throw {New-STSnapshot @badArgs} 'Read failure must fail snapshot creation.'
    Assert (-not (Test-Path $incomplete)) 'An incomplete snapshot must not be written.'
    $script:failRead=$false

    $frames=@(Get-STIntroFrames)
    $duration=($frames | Measure-Object -Property DurationMs -Sum).Sum
    Assert ($duration -ge 1800 -and $duration -le 2400) 'Eye animation must last about two seconds.'
    Assert ($frames.Count -ge 60) 'Eye must use at least 60 frames for smooth motion.'
    foreach($frame in $frames) {
        $lines=$frame.Text.Split("`n")
        Assert ($lines.Count -eq 23) 'Eye frame height must stay fixed.'
        foreach($line in $lines){Assert ($line.Length -eq 73 -and $line -notmatch '[^ -~]') 'Eye frames must be fixed-width printable ASCII.'}
    }
    Assert ($frames[0].Text -eq $frames[-1].Text) 'Eye must start and end closed.'
    Assert (@($frames.Text | Select-Object -Unique).Count -ge 40) 'Eye must move smoothly through distinct positions.'
    Assert (-not (Test-STCanAnimate -NoAnimation)) 'NoAnimation must disable motion.'
    if([Console]::IsOutputRedirected){Assert (-not (Test-STCanAnimate)) 'Redirected output must not animate.'}
    $bannerSource=[IO.File]::ReadAllText((Join-Path (Split-Path $PSScriptRoot) 'assets/banner.txt')).Replace("`r`n","`n").TrimEnd("`r","`n")
    Assert ((Get-STBanner -Columns 120).Replace("`r`n","`n").TrimEnd("`r","`n") -ceq $bannerSource) 'Wide terminal must render the supplied banner exactly.'
    Assert ((Get-STBanner -Columns 50) -ceq 'STOPTelemetry') 'Narrow terminal must use a readable compact title.'
    $menuText=(& {Show-STMenu -StatePath (Join-Path $sandbox 'state.json') -DisableMDM $false -NoAnimation} 6>&1 | ForEach-Object {$_.ToString()}) -join "`n"
    Assert ($menuText -match '\[1\]\s+Start STOPtelemetry script' -and $menuText -match '\[2\]\s+Check status' -and $menuText -match '\[4\]\s+Restore backup') 'Menu must show the new action labels and numbers.'
    Assert ($menuText -notmatch 'Preview changes|[0-9]+\.[0-9]+\.[0-9]+') 'Menu must not contain preview or a version label.'

    $script:menuInputs=New-Object Collections.Queue
    foreach($key in @('invalid','5','1','1','2','3','4','0')){$script:menuInputs.Enqueue($key)}
    $script:menuCalls=New-Object Collections.ArrayList
    function Test-STInteractive {return $true}
    function Show-STIntro {param([switch]$NoAnimation)}
    function Show-STMenu {param($StatePath,$DisableMDM)}
    function Wait-STMenuReturn {}
    function Read-STMenuInput {param($Prompt) return $script:menuInputs.Dequeue()}
    function Select-STRestorePath {param($StatePath) return $snapshotPath}
    function Invoke-STOPtelemetry {
        [CmdletBinding(SupportsShouldProcess=$true)]
        param($Mode,[switch]$DisableMDM,$StatePath,[switch]$NoAnimation,$AdvancedOptions)
        [void]$script:menuCalls.Add([pscustomobject]@{Mode=$Mode;Preview=[bool]$WhatIfPreference;StatePath=$StatePath;AdvancedOptions=$AdvancedOptions})
        return 0
    }
    $code=Start-STMenu -StatePath (Join-Path $sandbox 'state.json') -NoAnimation
    Assert ($code -eq 0 -and $script:menuCalls.Count -eq 4) 'Invalid input and removed option 5 must not dispatch an action.'
    Assert ($script:menuCalls[0].Mode -eq 'Apply' -and -not $script:menuCalls[0].Preview) 'Option 1 must start Apply.'
    Assert ($script:menuCalls[1].Mode -eq 'Audit') 'Option 2 must check status.'
    Assert ($script:menuCalls[2].Mode -eq 'Backup' -and $script:menuCalls[2].StatePath -ne (Join-Path $sandbox 'state.json')) 'Manual backup must use a distinct snapshot path.'
    Assert ($script:menuCalls[3].Mode -eq 'Restore' -and $script:menuCalls[3].StatePath -eq $snapshotPath) 'Option 4 must restore the selected snapshot.'
    function Select-STRestorePath {param($StatePath) return $null}
    $script:menuInputs.Enqueue('4');$script:menuInputs.Enqueue('0')
    $prior=$script:menuCalls.Count
    $null=Start-STMenu -StatePath (Join-Path $sandbox 'state.json') -NoAnimation
    Assert ($script:menuCalls.Count -eq $prior) 'Canceling backup selection must not restore anything.'
    $script:choiceKeys=New-Object Collections.Queue
    foreach($key in @('Enter','Backspace','Backspace','Backspace','Backspace','Enter','Backspace')){$script:choiceKeys.Enqueue($key)}
    function Read-STChoiceKey {return $script:choiceKeys.Dequeue()}
    foreach($key in @('1','2','0')){$script:menuInputs.Enqueue($key)}
    $null=Start-STMenu -StatePath (Join-Path $sandbox 'state.json') -NoAnimation
    Assert ($script:menuCalls[-1].AdvancedOptions -eq 'Search,Office') 'Advanced Apply must receive exactly the approved selections.'
    $prior=$script:menuCalls.Count
    $script:choiceKeys.Enqueue('Enter');$script:choiceKeys.Enqueue('Escape')
    foreach($key in @('1','2','0')){$script:menuInputs.Enqueue($key)}
    $null=Start-STMenu -StatePath (Join-Path $sandbox 'state.json') -NoAnimation
    Assert ($script:menuCalls.Count -eq $prior) 'Cancel after an accepted feature must not apply any pending changes.'
    Write-Host 'PASS: manual backup, overwrite protection, menu dispatch, cancel, eye frames and motion guards.'
} finally {
    if([IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($sandbox)) -ne $base){throw 'Unsafe test cleanup path'}
    [IO.Directory]::Delete($sandbox,$true)
}
