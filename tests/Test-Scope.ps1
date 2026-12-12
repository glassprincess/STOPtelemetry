param([string]$ScratchRoot=([IO.Path]::GetTempPath()))
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
. (Join-Path (Split-Path $PSScriptRoot) 'STOPtelemetry.ps1')
function Assert($Condition,[string]$Message){if(-not $Condition){throw "FAIL: $Message"}}
$active=@(Get-STCatalog -IncludeAdvanced)
$legacy=@(Get-STLegacyCatalog)
Assert ($active.Count -eq 46 -and $legacy.Count -eq 98) 'Telemetry and restore-only catalogs must retain their reviewed scope.'
Assert (@($active|Where-Object {$_.Kind -eq 'Service' -and $_.Name -notin @('DiagTrack','WerSvc')}).Count -eq 0) 'Only diagnostic reporting services belong in active telemetry profiles.'
Assert (@($active|Where-Object Id -in $legacy.Id).Count -eq 0) 'Restore-only operations must not leak into Audit/Backup/Apply.'
Assert (@(Get-STAdvancedFeatures|ForEach-Object Id) -join ',' -eq 'Office,Developer') 'Only reporting feature groups remain.'
$path=Join-Path $ScratchRoot ('STOPtelemetry-legacy-'+[guid]::NewGuid().ToString('N')+'.json')
try{
    $script:states=@{};$script:scopeWrites=0
    function Read-STState {param($Operation);$script:states[$Operation.Id]}
    function Write-STState {param($Operation,$State);$script:scopeWrites++;$script:states[$Operation.Id]=$State}
    $entries=@(foreach($op in $legacy){
        $before=switch($op.Kind){
            'Service' {[pscustomobject]@{Exists=$true;Start=3;Running=$true;DelayedExists=$true;Delayed=1}}
            'Task' {[pscustomobject]@{Exists=$true;Enabled=$true}}
            'CopilotApp' {[pscustomobject]@{Exists=$true;Installed=$true}}
            default {[pscustomobject]@{Exists=$false}}
        }
        $after=Get-STDesiredState $op $before
        $script:states[$op.Id]=$after
        [pscustomobject]@{Id=$op.Id;Before=$before;After=$after}
    })
    Save-STBackup ([pscustomobject]@{Schema=1;Version='1.4.2';UserSid='scope-user';MachineId='scope-machine';Entries=$entries}) $path -CreateOnly
    $backup=Read-STBackup $path scope-user scope-machine
    Assert ($backup.Entries.Count -eq 98) 'Every moved legacy target remains readable.'
    $caught=$false
    try{Invoke-STOperations -Operations $legacy -Mode Apply -StatePath $path -UserSid scope-user -MachineId scope-machine|Out-Null}catch{$caught=$true}
    Assert ($caught -and $script:scopeWrites -eq 0) 'Legacy targets cannot be re-applied through the engine.'
    $rows=@(Invoke-STOperations -Operations @(Get-STCatalog -IncludeAdvanced -RestoreLegacy) -Mode Restore -StatePath $path -UserSid scope-user -MachineId scope-machine)
    Assert (@($rows|Where-Object Status -eq Error).Count -eq 0 -and @($rows|Where-Object Status -eq Restored).Count -eq 97) 'Moved settings and services restore through the old backup.'
    Assert (@($rows|Where-Object Status -eq ManualRestore).Count -eq 1) 'Old Copilot backup still requires manual reinstall.'
    $text=(& {Show-STStatus -Results $rows -Context $null} 6>&1|ForEach-Object ToString)-join "`n"
    Assert ($text -match '\[LEGACY\]') 'Legacy restore results must be visible.'
    Write-Host 'PASS: telemetry-only profiles, forbidden legacy Apply, complete old-backup rollback and visible legacy results.'
}finally{if([IO.File]::Exists($path)){[IO.File]::Delete($path)}}
