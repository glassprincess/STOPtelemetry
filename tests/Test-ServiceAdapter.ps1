$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
Add-Type -AssemblyName System.ServiceProcess
. (Join-Path (Split-Path $PSScriptRoot) 'STOPtelemetry.ps1')
function Assert($Condition,[string]$Message){if(-not $Condition){throw "FAIL: $Message"}}
$script:registryWrites=0
$script:stopCalls=0
$script:denyRegistry=$true
$script:delayed=[pscustomobject]@{Exists=$true;Type='DWord';Value=0}
$script:controller=[pscustomobject]@{Status='Running';Starts=0}
$script:controller | Add-Member ScriptMethod Start {$this.Status='Running';$this.Starts++}
$script:controller | Add-Member ScriptMethod WaitForStatus {
    param($Status,$Timeout)
    Assert ($Timeout.TotalSeconds -eq 20 -and $this.Status.ToString() -eq $Status.ToString()) 'Service adapter must wait for the requested state with a timeout.'
}
function Set-Service {
    [CmdletBinding()]param($Name,$StartupType)
    Assert ($Name -eq 'DPS' -and $StartupType -in @('Disabled','Automatic')) 'Unexpected service target/startup type.'
}
function Get-Service {[CmdletBinding()]param($Name) return $script:controller}
function Stop-Service {
    [CmdletBinding()]param($Name,[switch]$NoWait)
    Assert ($Name -eq 'DPS' -and $NoWait) 'Service stop must use the requested service and bounded waiting.'
    $script:stopCalls++;$script:controller.Status='Stopped'
}
function Read-STRegistry {
    param($Path,$Name)
    Assert ($Path -eq 'HKLM\SYSTEM\CurrentControlSet\Services\DPS' -and $Name -eq 'DelayedAutoStart') 'Unexpected service registry read.'
    return $script:delayed
}
function Write-STRegistry {
    param($Path,$Name,$State)
    $script:registryWrites++
    if($script:denyRegistry){throw [UnauthorizedAccessException]::new('Access denied to DPS registry key')}
    $script:delayed=$State
}
$op=[pscustomobject]@{Kind='Service';Name='DPS'}
$target=[pscustomobject]@{Exists=$true;Start=4;Running=$false;DelayedExists=$true;Delayed=0}
try {Write-STState $op $target} catch {throw "FAIL: unchanged protected DelayedAutoStart must not prevent stopping DPS: $($_.Exception.Message)"}
Assert ($script:registryWrites -eq 0 -and $script:stopCalls -eq 1 -and $script:controller.Status -eq 'Stopped') 'Unchanged service metadata must not be written.'
$target.Start=2;$target.Running=$true
Write-STState $op $target
Assert ($script:registryWrites -eq 0 -and $script:controller.Starts -eq 1) 'Restore must start a service without rewriting matching metadata.'
$script:delayed=[pscustomobject]@{Exists=$false}
$target.Start=4;$target.Running=$false;$target.DelayedExists=$false
Write-STState $op $target
Assert ($script:registryWrites -eq 0) 'Absent delayed-start value must remain absent without a registry write.'
$script:delayed=[pscustomobject]@{Exists=$true;Type='DWord';Value=1}
$target.DelayedExists=$true
$script:denyRegistry=$false
Write-STState $op $target
Assert ($script:registryWrites -eq 1 -and $script:delayed.Value -eq 0) 'A changed delayed-start setting must still be restored.'
$script:delayed=[pscustomobject]@{Exists=$true;Type='DWord';Value=1}
$script:denyRegistry=$true
$failed=$false
try{Write-STState $op $target}catch{$failed=$true}
Assert $failed 'Required registry changes must not silently ignore access errors.'
Write-Host 'PASS: service adapter skips matching protected metadata and preserves real write failures.'
