#Requires -Version 5.1
[CmdletBinding(SupportsShouldProcess=$true)]
param(
    [ValidateSet('Menu','Apply','Audit','Backup','Restore')][string]$Mode = 'Menu',
    [switch]$DisableMDM,
    [switch]$NoAnimation,
    [string]$AdvancedOptions='',
    [string]$StatePath
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$script:STRepository = 'glassprincess/STOPtelemetry'
$script:STVersion = 'v1.4.1'
$script:STExpectedHash = '5A3D831ED68BDAD6F9D6C53B1E120F5E7EB04CF7EC57911C7CB46DDF579CC801'

function Test-STPayloadHash {
    param([string]$Path, [string]$ExpectedHash)
    if ($ExpectedHash -notmatch '^[a-fA-F0-9]{64}$') { throw 'Invalid pinned SHA-256.' }
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -ieq $ExpectedHash
}

function Receive-STPayload {
    param([string]$Uri, [string]$Path)
    $previousTls = [Net.ServicePointManager]::SecurityProtocol
    try {
        [Net.ServicePointManager]::SecurityProtocol = $previousTls -bor [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $Uri -OutFile $Path -UseBasicParsing -TimeoutSec 60 -ErrorAction Stop
    } finally { [Net.ServicePointManager]::SecurityProtocol = $previousTls }
}

function Start-STPayload {
    param([string]$Path, [hashtable]$Options)
    $exe = if ($PSVersionTable.PSEdition -eq 'Desktop') { Join-Path $PSHOME 'powershell.exe' } else { Join-Path $PSHOME 'pwsh.exe' }
    $runArgs = @('-NoProfile','-ExecutionPolicy','Bypass','-File',$Path,'-Mode',$Options.Mode)
    if ($Options.DisableMDM) { $runArgs += '-DisableMDM' }
    if ($Options.Preview) { $runArgs += '-WhatIf' }
    if ($Options.ContainsKey('NoAnimation') -and $Options.NoAnimation) { $runArgs += '-NoAnimation' }
    if ($Options.ContainsKey('AdvancedOptions') -and $Options.AdvancedOptions) { $runArgs += @('-AdvancedOptions',$Options.AdvancedOptions) }
    if ($Options.StatePath) { $runArgs += @('-StatePath', $Options.StatePath) }
    if ($Options.Mode -eq 'Menu' -and -not $Options.Preview) {
        # Keep the child's terminal handles attached for animation and keyboard input.
        $quoted = foreach($arg in $runArgs) {
            '"' + [regex]::Replace([regex]::Replace($arg, '(\\*)"', '$1$1\"'), '(\\+)$', '$1$1') + '"'
        }
        $process=Start-Process -FilePath $exe -ArgumentList ($quoted -join ' ') -NoNewWindow -Wait -PassThru
        return $process.ExitCode
    }
    & $exe @runArgs | Out-Host
    return $LASTEXITCODE
}

function Invoke-STLoader {
    param([string]$ExpectedHash=$script:STExpectedHash, [hashtable]$Options,
        [string]$TempRoot=([IO.Path]::GetTempPath()))
    if ($script:STRepository -notmatch '^[A-Za-z0-9-]+/[A-Za-z0-9_.-]+$' -or $script:STVersion -notmatch '^v[0-9]+\.[0-9]+\.[0-9]+$') { throw 'Loader release is not configured.' }
    $base = [IO.Path]::GetFullPath($TempRoot).TrimEnd('\')
    $dir = Join-Path $base ('STOPtelemetry-download-' + [guid]::NewGuid().ToString('N'))
    [IO.Directory]::CreateDirectory($dir) | Out-Null
    $path = Join-Path $dir 'STOPtelemetry.ps1'
    try {
        $uri = 'https://raw.githubusercontent.com/' + $script:STRepository + '/' + $script:STVersion + '/STOPtelemetry.ps1'
        Receive-STPayload -Uri $uri -Path $path
        if (-not (Test-STPayloadHash -Path $path -ExpectedHash $ExpectedHash)) { throw 'SHA-256 mismatch. Downloaded code was not executed.' }
        Start-STPayload -Path $path -Options $Options
    } finally {
        if ([IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($dir)) -ne $base) { throw 'Unsafe download cleanup path.' }
        if ([IO.File]::Exists($path)) { [IO.File]::Delete($path) }
        [IO.Directory]::Delete($dir)
    }
}

if ($MyInvocation.InvocationName -ne '.') {
    $global:LASTEXITCODE = Invoke-STLoader -Options @{ Mode=$Mode; DisableMDM=[bool]$DisableMDM; StatePath=$StatePath; Preview=[bool]$WhatIfPreference;NoAnimation=[bool]$NoAnimation;AdvancedOptions=$AdvancedOptions }
    if ($LASTEXITCODE -ne 0) { throw "STOPtelemetry returned exit code $LASTEXITCODE." }
}
