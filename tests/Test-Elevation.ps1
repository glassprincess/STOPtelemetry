param([string]$ScratchRoot=([IO.Path]::GetTempPath()))
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
. (Join-Path (Split-Path $PSScriptRoot) 'STOPtelemetry.ps1')
function Assert($Condition,[string]$Message){if(-not $Condition){throw "FAIL: $Message"}}
function Must-Throw([scriptblock]$Action,[string]$Message){$caught=$false;try{& $Action | Out-Null}catch{$caught=$true};Assert $caught $Message}
function Test-STAdministrator {return $false}
Assert (Test-STNeedsElevation -Mode Menu) 'Normal user must automatically elevate before the menu.'
foreach($mode in @('Apply','Backup','Restore')){Assert (Test-STNeedsElevation -Mode $mode) "$mode must automatically elevate."}
Assert (-not (Test-STNeedsElevation -Mode Audit)) 'Read-only Audit must not request UAC.'
Assert (-not (Test-STNeedsElevation -Mode Apply -Preview)) 'WhatIf must not request UAC.'
function Test-STAdministrator {return $true}
Assert (-not (Test-STNeedsElevation -Mode Menu)) 'An existing admin process must not relaunch.'

$base=[IO.Path]::GetFullPath($ScratchRoot).TrimEnd('\')
$sandbox=Join-Path $base ("STOPtelemetry-elevation-'test-"+[guid]::NewGuid().ToString('N'))
[IO.Directory]::CreateDirectory($sandbox) | Out-Null
try{
    $child=Join-Path $sandbox "child ' payload.ps1"
    $result=Join-Path $sandbox "state ' [test].json"
    [IO.File]::WriteAllText($child,'[CmdletBinding(SupportsShouldProcess=$true)]param($Mode,[switch]$DisableMDM,[switch]$NoAnimation,$StatePath,$AdvancedOptions,[switch]$Elevated) $ProgressPreference="SilentlyContinue"; @{Mode=$Mode;DisableMDM=[bool]$DisableMDM;NoAnimation=[bool]$NoAnimation;StatePath=$StatePath;AdvancedOptions=$AdvancedOptions;Preview=[bool]$WhatIfPreference;Confirm=[string]$ConfirmPreference;Elevated=[bool]$Elevated} | ConvertTo-Json | Set-Content -LiteralPath $StatePath -WhatIf:$false; exit 7')
    $options=@{Mode='Apply';DisableMDM=[Management.Automation.SwitchParameter]$true;NoAnimation=[Management.Automation.SwitchParameter]$true;StatePath=$result;AdvancedOptions='Office,Developer';WhatIf=$true;Confirm=[Management.Automation.SwitchParameter]$false;Elevated=$true}
    $command=New-STElevationCommand -Path $child -Options $options
    $exe=if($PSVersionTable.PSEdition -eq 'Desktop'){Join-Path $PSHOME 'powershell.exe'}else{Join-Path $PSHOME 'pwsh.exe'}
    & $exe -NoProfile -ExecutionPolicy Bypass -OutputFormat Text -EncodedCommand $command
    Assert ($LASTEXITCODE -eq 7) 'Encoded relaunch must preserve the actual child exit code.'
    $actual=Get-Content -LiteralPath $result -Raw | ConvertFrom-Json
    Assert ($actual.Mode -eq 'Apply' -and $actual.DisableMDM -and $actual.NoAnimation -and $actual.Elevated) 'Relaunch must preserve mode, switches and loop guard.'
    Assert ($actual.StatePath -ceq $result -and $actual.AdvancedOptions -ceq 'Office,Developer') 'Paths with spaces/apostrophes/brackets and exact Advanced selection must survive relaunch.'
    Assert ($actual.Preview -and $actual.Confirm -eq 'None') 'Explicit Boolean common parameters must survive relaunch.'
    $absentOptions=$options.Clone()
    $absentOptions.DisableMDM=[Management.Automation.SwitchParameter]$false
    $absentOptions.NoAnimation=[Management.Automation.SwitchParameter]$false
    $absentOptions.WhatIf=$false
    $absentCommand=New-STElevationCommand -Path $child -Options $absentOptions
    & $exe -NoProfile -ExecutionPolicy Bypass -OutputFormat Text -EncodedCommand $absentCommand
    $actual=Get-Content -LiteralPath $result -Raw | ConvertFrom-Json
    Assert ($LASTEXITCODE -eq 7 -and -not $actual.DisableMDM -and -not $actual.NoAnimation -and -not $actual.Preview -and $actual.Confirm -eq 'None') 'Absent switches and explicit Confirm false must remain false.'
    $script:launchArgs=$null
    function Start-Process {
        param($FilePath,$ArgumentList,$Verb,[switch]$Wait,[switch]$PassThru,$WorkingDirectory)
        $script:launchArgs=@{FilePath=$FilePath;ArgumentList=$ArgumentList;Verb=$Verb;Wait=[bool]$Wait;PassThru=[bool]$PassThru;WorkingDirectory=$WorkingDirectory}
        [pscustomobject]@{ExitCode=9}
    }
    $launchOptions=$options.Clone();$launchOptions.Remove('Elevated')
    Assert ((Start-STElevated -Path $child -Options $launchOptions) -eq 9) 'UAC wrapper must return the elevated child exit code.'
    Assert ($script:launchArgs.Verb -eq 'RunAs' -and $script:launchArgs.Wait -and $script:launchArgs.PassThru) 'Elevation must use standard RunAs and wait for the child.'
    & $exe -NoProfile -ExecutionPolicy Bypass -OutputFormat Text -EncodedCommand $script:launchArgs.ArgumentList[-1]
    $actual=Get-Content -LiteralPath $result -Raw | ConvertFrom-Json
    Assert ($LASTEXITCODE -eq 7 -and $actual.Elevated) 'Wrapper must add the loop guard to its real child command.'
    function Start-Process {throw (New-Object ComponentModel.Win32Exception(1223))}
    Assert ((Start-STElevated -Path $child -Options $options -WarningAction SilentlyContinue) -eq 1223) 'UAC cancellation must return1223 without running an action.'
    function Start-Process {throw (New-Object ComponentModel.Win32Exception(5))}
    Must-Throw {Start-STElevated -Path $child -Options $options} 'Other launch errors must remain visible.'
    $script:elevatedCalls=0
    function Test-STAdministrator {return $false}
    function Start-STElevated {param($Path,$Options);$script:elevatedCalls++;return 9}
    $entryOptions=$options.Clone();$entryOptions.Remove('Elevated');$entryOptions.WhatIf=$false;$entryOptions.DisableMDM=$false
    Assert ((Start-STEntry -Path $child -Options $entryOptions) -eq 9 -and $script:elevatedCalls -eq 1) 'Entry point must return the UAC child result instead of continuing locally.'
    Must-Throw {Start-STEntry -Path $child -Options $entryOptions -Elevated} 'Failed elevation must stop instead of requesting UAC recursively.'
    Assert ($script:elevatedCalls -eq 1) 'Loop guard must prevent a second UAC prompt.'
    Write-Host 'PASS: UAC decision, real argument roundtrip, exit status, cancel and launch failure.'
}finally{
    if([IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($sandbox)) -ne $base){throw 'Unsafe elevation test cleanup'}
    [IO.Directory]::Delete($sandbox,$true)
}
