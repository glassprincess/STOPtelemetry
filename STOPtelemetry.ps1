#Requires -Version 5.1
<#
.SYNOPSIS
Disables Windows and application telemetry and diagnostic reporting.
.DESCRIPTION
Apply saves original values before changes. Audit and WhatIf do not write.
Restore uses the same account and machine and refuses conflicting changes.
User preferences apply to the account running PowerShell, including after UAC.
#>
[CmdletBinding(SupportsShouldProcess=$true, ConfirmImpact='Medium')]
param(
    [ValidateSet('Menu','Apply','Audit','Backup','Restore')][string]$Mode = 'Menu',
    [switch]$DisableMDM,
    [switch]$NoAnimation,
    [string]$AdvancedOptions = '',
    [Parameter(DontShow=$true)][switch]$Elevated,
    [string]$StatePath = (Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'STOPtelemetry\state.json')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-STBaseCatalog {
    param([switch]$DisableMDM)
    $json=@'
[
  {"Id": "service.DiagTrack", "Kind": "Service", "Name": "DiagTrack", "Path": "", "Value": null, "Remove": false},
  {"Id": "service.WerSvc", "Kind": "Service", "Name": "WerSvc", "Path": "", "Value": null, "Remove": false},
  {"Id": "task.Application Experience\\Microsoft Compatibility Appraiser", "Kind": "Task", "Name": "Microsoft Compatibility Appraiser", "Path": "\\Microsoft\\Windows\\Application Experience\\Microsoft Compatibility Appraiser", "Value": null, "Remove": false},
  {"Id": "task.Application Experience\\Microsoft Compatibility Appraiser Exp", "Kind": "Task", "Name": "Microsoft Compatibility Appraiser Exp", "Path": "\\Microsoft\\Windows\\Application Experience\\Microsoft Compatibility Appraiser Exp", "Value": null, "Remove": false},
  {"Id": "task.Application Experience\\ProgramDataUpdater", "Kind": "Task", "Name": "ProgramDataUpdater", "Path": "\\Microsoft\\Windows\\Application Experience\\ProgramDataUpdater", "Value": null, "Remove": false},
  {"Id": "task.Customer Experience Improvement Program\\Consolidator", "Kind": "Task", "Name": "Consolidator", "Path": "\\Microsoft\\Windows\\Customer Experience Improvement Program\\Consolidator", "Value": null, "Remove": false},
  {"Id": "task.Customer Experience Improvement Program\\UsbCeip", "Kind": "Task", "Name": "UsbCeip", "Path": "\\Microsoft\\Windows\\Customer Experience Improvement Program\\UsbCeip", "Value": null, "Remove": false},
  {"Id": "task.Customer Experience Improvement Program\\KernelCeipTask", "Kind": "Task", "Name": "KernelCeipTask", "Path": "\\Microsoft\\Windows\\Customer Experience Improvement Program\\KernelCeipTask", "Value": null, "Remove": false},
  {"Id": "task.DiskDiagnostic\\Microsoft-Windows-DiskDiagnosticDataCollector", "Kind": "Task", "Name": "Microsoft-Windows-DiskDiagnosticDataCollector", "Path": "\\Microsoft\\Windows\\DiskDiagnostic\\Microsoft-Windows-DiskDiagnosticDataCollector", "Value": null, "Remove": false},
  {"Id": "task.Autochk\\Proxy", "Kind": "Task", "Name": "Proxy", "Path": "\\Microsoft\\Windows\\Autochk\\Proxy", "Value": null, "Remove": false},
  {"Id": "task.Feedback\\Siuf\\DmClient", "Kind": "Task", "Name": "DmClient", "Path": "\\Microsoft\\Windows\\Feedback\\Siuf\\DmClient", "Value": null, "Remove": false},
  {"Id": "task.Feedback\\Siuf\\DmClientOnScenarioDownload", "Kind": "Task", "Name": "DmClientOnScenarioDownload", "Path": "\\Microsoft\\Windows\\Feedback\\Siuf\\DmClientOnScenarioDownload", "Value": null, "Remove": false},
  {"Id": "task.Windows Error Reporting\\QueueReporting", "Kind": "Task", "Name": "QueueReporting", "Path": "\\Microsoft\\Windows\\Windows Error Reporting\\QueueReporting", "Value": null, "Remove": false},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\DataCollection\\AllowTelemetry", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\DataCollection", "Name": "AllowTelemetry", "Value": 0, "Remove": false},
  {"Id": "registry.HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\DataCollection\\AllowTelemetry", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\DataCollection", "Name": "AllowTelemetry", "Value": 0, "Remove": false},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\DataCollection\\DoNotShowFeedbackNotifications", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\DataCollection", "Name": "DoNotShowFeedbackNotifications", "Value": 1, "Remove": false},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\DataCollection\\LimitDiagnosticLogCollection", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\DataCollection", "Name": "LimitDiagnosticLogCollection", "Value": 1, "Remove": false},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\DataCollection\\LimitDumpCollection", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\DataCollection", "Name": "LimitDumpCollection", "Value": 1, "Remove": false},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\SQMClient\\Windows\\CEIPEnable", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\SQMClient\\Windows", "Name": "CEIPEnable", "Value": 0, "Remove": false},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\Windows Error Reporting\\Disabled", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\Windows Error Reporting", "Name": "Disabled", "Value": 1, "Remove": false},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\AppCompat\\AITEnable", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\AppCompat", "Name": "AITEnable", "Value": 0, "Remove": false},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\AppCompat\\DisableInventory", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\AppCompat", "Name": "DisableInventory", "Value": 1, "Remove": false},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\AdvertisingInfo\\DisabledByGroupPolicy", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\AdvertisingInfo", "Name": "DisabledByGroupPolicy", "Value": 1, "Remove": false},
  {"Id": "registry.HKCU\\SOFTWARE\\Policies\\Microsoft\\Windows\\CloudContent\\DisableTailoredExperiencesWithDiagnosticData", "Kind": "Registry", "Path": "HKCU\\SOFTWARE\\Policies\\Microsoft\\Windows\\CloudContent", "Name": "DisableTailoredExperiencesWithDiagnosticData", "Value": 1, "Remove": false},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge\\PersonalizationReportingEnabled", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge", "Name": "PersonalizationReportingEnabled", "Value": 0, "Remove": false},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge\\DiagnosticData", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge", "Name": "DiagnosticData", "Value": 0, "Remove": false},
  {"Id": "registry.HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\AdvertisingInfo\\Enabled", "Kind": "Registry", "Path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\AdvertisingInfo", "Name": "Enabled", "Value": 0, "Remove": false},
  {"Id": "registry.HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Privacy\\TailoredExperiencesWithDiagnosticDataEnabled", "Kind": "Registry", "Path": "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Privacy", "Name": "TailoredExperiencesWithDiagnosticDataEnabled", "Value": 0, "Remove": false},
  {"Id": "registry.HKCU\\Software\\Microsoft\\Siuf\\Rules\\NumberOfSIUFInPeriod", "Kind": "Registry", "Path": "HKCU\\Software\\Microsoft\\Siuf\\Rules", "Name": "NumberOfSIUFInPeriod", "Value": 0, "Remove": false},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\BraveSoftware\\Brave\\BraveP3AEnabled", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\BraveSoftware\\Brave", "Name": "BraveP3AEnabled", "Value": 0, "Remove": false},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\BraveSoftware\\Brave\\BraveStatsPingEnabled", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\BraveSoftware\\Brave", "Name": "BraveStatsPingEnabled", "Value": 0, "Remove": false},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Google\\Chrome\\MetricsReportingEnabled", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Google\\Chrome", "Name": "MetricsReportingEnabled", "Value": 0, "Remove": false},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\DisableTelemetry", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox", "Name": "DisableTelemetry", "Value": 1, "Remove": false},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\DisableFirefoxStudies", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox", "Name": "DisableFirefoxStudies", "Value": 1, "Remove": false},
  {"Id": "registry.HKLM\\Software\\Microsoft\\Windows\\CurrentVersion\\Policies\\TextInput\\AllowLinguisticDataCollection", "Kind": "Registry", "Path": "HKLM\\Software\\Microsoft\\Windows\\CurrentVersion\\Policies\\TextInput", "Name": "AllowLinguisticDataCollection", "Value": 0, "Remove": false},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\DisableDefaultBrowserAgent", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox", "Name": "DisableDefaultBrowserAgent", "Value": 1, "Remove": false},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Google\\Chrome\\UrlKeyedAnonymizedDataCollectionEnabled", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Google\\Chrome", "Name": "UrlKeyedAnonymizedDataCollectionEnabled", "Value": 0, "Remove": false},
  {"Id": "registry.HKLM\\Software\\Policies\\Microsoft\\MRT\\DontReportInfectionInformation", "Kind": "Registry", "Path": "HKLM\\Software\\Policies\\Microsoft\\MRT", "Name": "DontReportInfectionInformation", "Value": 1, "Remove": false},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\AppPrivacy\\LetAppsGetDiagnosticInfo", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\AppPrivacy", "Name": "LetAppsGetDiagnosticInfo", "Value": 2, "Remove": false},
  {"Id": "registry.HKCU\\Software\\Microsoft\\Siuf\\Rules\\PeriodInNanoSeconds", "Kind": "Registry", "Path": "HKCU\\Software\\Microsoft\\Siuf\\Rules", "Name": "PeriodInNanoSeconds", "Value": null, "Remove": true},
  {"Id": "registry.HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Environment\\POWERSHELL_TELEMETRY_OPTOUT", "Kind": "Registry", "Path": "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Environment", "Name": "POWERSHELL_TELEMETRY_OPTOUT", "Value": "1", "Type": "String", "Remove": false},
  {"Id": "registry.HKCU\\Environment\\POWERSHELL_TELEMETRY_OPTOUT", "Kind": "Registry", "Path": "HKCU\\Environment", "Name": "POWERSHELL_TELEMETRY_OPTOUT", "Value": "1", "Type": "String", "Remove": false}
]
'@
    $operations=ConvertFrom-Json -InputObject $json
    foreach($operation in $operations){$operation}
}

function New-STRegistryOperation {
    param([string]$Path,[string]$Name,$Value,[string]$Type='DWord')
    [pscustomobject]@{Id="registry.$Path\$Name";Kind='Registry';Path=$Path;Name=$Name;Value=$Value;Type=$Type;Remove=$false}
}

function Get-STAdvancedFeatures {
    @(
        [pscustomobject]@{Id='Office';Title='Disable Office diagnostic telemetry';Consequence='Changes diagnostic reporting only. Connected Office features are configured in BloatBEGONE.'},
        [pscustomobject]@{Id='Developer';Title='Disable VS Code and .NET SDK telemetry';Consequence='Restart VS Code and sign out/in for new environment settings. Extensions may have separate telemetry.'}
    )
}

function Get-STAdvancedCatalog {
    param([string]$Feature)
    switch($Feature){
        'Office' {New-STRegistryOperation 'HKCU\Software\Policies\Microsoft\office\common\clienttelemetry' 'SendTelemetry' 3}
        'Developer' {
            New-STRegistryOperation 'HKLM\Software\Policies\Microsoft\VSCode' 'TelemetryLevel' 'off' -Type String
            New-STRegistryOperation 'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Environment' 'DOTNET_CLI_TELEMETRY_OPTOUT' '1' -Type String
            New-STRegistryOperation 'HKCU\Environment' 'DOTNET_CLI_TELEMETRY_OPTOUT' '1' -Type String
        }
    }
}

function Get-STLegacyCatalog {
    $json=@'
[
  {"Id": "service.SysMain", "Kind": "Service", "Name": "SysMain", "Path": "", "Value": null, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "service.dmwappushservice", "Kind": "Service", "Name": "dmwappushservice", "Path": "", "Value": null, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "service.WdiServiceHost", "Kind": "Service", "Name": "WdiServiceHost", "Path": "", "Value": null, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "service.WdiSystemHost", "Kind": "Service", "Name": "WdiSystemHost", "Path": "", "Value": null, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "service.DPS", "Kind": "Service", "Name": "DPS", "Path": "", "Value": null, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "service.RemoteRegistry", "Kind": "Service", "Name": "RemoteRegistry", "Path": "", "Value": null, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "service.Fax", "Kind": "Service", "Name": "Fax", "Path": "", "Value": null, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "service.SCPolicySvc", "Kind": "Service", "Name": "SCPolicySvc", "Path": "", "Value": null, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "service.ScDeviceEnum", "Kind": "Service", "Name": "ScDeviceEnum", "Path": "", "Value": null, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "service.SCardSvr", "Kind": "Service", "Name": "SCardSvr", "Path": "", "Value": null, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "service.TabletInputService", "Kind": "Service", "Name": "TabletInputService", "Path": "", "Value": null, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "service.MapsBroker", "Kind": "Service", "Name": "MapsBroker", "Path": "", "Value": null, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "service.lfsvc", "Kind": "Service", "Name": "lfsvc", "Path": "", "Value": null, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "service.RetailDemo", "Kind": "Service", "Name": "RetailDemo", "Path": "", "Value": null, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "service.wisvc", "Kind": "Service", "Name": "wisvc", "Path": "", "Value": null, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "service.XblAuthManager", "Kind": "Service", "Name": "XblAuthManager", "Path": "", "Value": null, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "service.XblGameSave", "Kind": "Service", "Name": "XblGameSave", "Path": "", "Value": null, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "service.XboxNetApiSvc", "Kind": "Service", "Name": "XboxNetApiSvc", "Path": "", "Value": null, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "service.DmEnrollmentSvc", "Kind": "Service", "Name": "DmEnrollmentSvc", "Path": "", "Value": null, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "task.Application Experience\\StartupAppTask", "Kind": "Task", "Name": "StartupAppTask", "Path": "\\Microsoft\\Windows\\Application Experience\\StartupAppTask", "Value": null, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\System\\PublishUserActivities", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\System", "Name": "PublishUserActivities", "Value": 0, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\System\\UploadUserActivities", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\System", "Name": "UploadUserActivities", "Value": 0, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\BraveSoftware\\Brave\\BraveAIChatEnabled", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\BraveSoftware\\Brave", "Name": "BraveAIChatEnabled", "Value": 0, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Google\\Chrome\\GenAILocalFoundationalModelSettings", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Google\\Chrome", "Name": "GenAILocalFoundationalModelSettings", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Google\\Chrome\\GeminiSettings", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Google\\Chrome", "Name": "GeminiSettings", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Google\\Chrome\\GeminiActOnWebSettings", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Google\\Chrome", "Name": "GeminiActOnWebSettings", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Google\\Chrome\\AIModeSettings", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Google\\Chrome", "Name": "AIModeSettings", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Google\\Chrome\\ThirdPartyAiChatSettings", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Google\\Chrome", "Name": "ThirdPartyAiChatSettings", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Google\\Chrome\\ChromeSuggestionsSettings", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Google\\Chrome", "Name": "ChromeSuggestionsSettings", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Google\\Chrome\\HelpMeWriteSettings", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Google\\Chrome", "Name": "HelpMeWriteSettings", "Value": 2, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Google\\Chrome\\CreateThemesSettings", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Google\\Chrome", "Name": "CreateThemesSettings", "Value": 2, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Google\\Chrome\\TabOrganizerSettings", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Google\\Chrome", "Name": "TabOrganizerSettings", "Value": 2, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Google\\Chrome\\HistorySearchSettings", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Google\\Chrome", "Name": "HistorySearchSettings", "Value": 2, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Google\\Chrome\\DevToolsGenAiSettings", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Google\\Chrome", "Name": "DevToolsGenAiSettings", "Value": 2, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Google\\Chrome\\TabCompareSettings", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Google\\Chrome", "Name": "TabCompareSettings", "Value": 2, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Google\\Chrome\\AutofillPredictionSettings", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Google\\Chrome", "Name": "AutofillPredictionSettings", "Value": 2, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Google\\Chrome\\TryOnYouSettings", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Google\\Chrome", "Name": "TryOnYouSettings", "Value": 2, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\GenerativeAI\\Enabled", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\GenerativeAI", "Name": "Enabled", "Value": 0, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\GenerativeAI\\Chatbot", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\GenerativeAI", "Name": "Chatbot", "Value": 0, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\GenerativeAI\\SmartWindow", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\GenerativeAI", "Name": "SmartWindow", "Value": 0, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\GenerativeAI\\LinkPreviews", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\GenerativeAI", "Name": "LinkPreviews", "Value": 0, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\GenerativeAI\\TabGroups", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\GenerativeAI", "Name": "TabGroups", "Value": 0, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\GenerativeAI\\Locked", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\GenerativeAI", "Name": "Locked", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge\\HubsSidebarEnabled", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge", "Name": "HubsSidebarEnabled", "Value": 0, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge\\Microsoft365CopilotChatIconEnabled", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge", "Name": "Microsoft365CopilotChatIconEnabled", "Value": 0, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge\\CopilotPageContext", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge", "Name": "CopilotPageContext", "Value": 0, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge\\EdgeEntraCopilotPageContext", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge", "Name": "EdgeEntraCopilotPageContext", "Value": 0, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge\\CopilotNewTabPageEnabled", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge", "Name": "CopilotNewTabPageEnabled", "Value": 0, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge\\AllowBrowsingWithCopilot", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge", "Name": "AllowBrowsingWithCopilot", "Value": 0, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge\\AIGenThemesEnabled", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge", "Name": "AIGenThemesEnabled", "Value": 0, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge\\GenAILocalFoundationalModelSettings", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge", "Name": "GenAILocalFoundationalModelSettings", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKCU\\SOFTWARE\\Policies\\Microsoft\\Windows\\WindowsCopilot\\TurnOffWindowsCopilot", "Kind": "Registry", "Path": "HKCU\\SOFTWARE\\Policies\\Microsoft\\Windows\\WindowsCopilot", "Name": "TurnOffWindowsCopilot", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\WindowsAI\\DisableAIDataAnalysis", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\WindowsAI", "Name": "DisableAIDataAnalysis", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\WindowsAI\\DisableClickToDo", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\WindowsAI", "Name": "DisableClickToDo", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\Paint\\DisableCocreator", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\Paint", "Name": "DisableCocreator", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\Paint\\DisableGenerativeFill", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\Paint", "Name": "DisableGenerativeFill", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\Paint\\DisableImageCreator", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\Paint", "Name": "DisableImageCreator", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\WindowsNotepad\\DisableAIFeatures", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\WindowsNotepad", "Name": "DisableAIFeatures", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\System\\AllowCrossDeviceClipboard", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\System", "Name": "AllowCrossDeviceClipboard", "Value": 0, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Google\\Chrome\\SpellCheckServiceEnabled", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Google\\Chrome", "Name": "SpellCheckServiceEnabled", "Value": 0, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge\\MicrosoftEditorProofingEnabled", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge", "Name": "MicrosoftEditorProofingEnabled", "Value": 0, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\Default\\Value", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\Default", "Name": "Value", "Type": "String", "Value": "blocked", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\Default\\Locked", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\Default", "Name": "Locked", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\Translations\\Value", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\Translations", "Name": "Value", "Type": "String", "Value": "blocked", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\Translations\\Locked", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\Translations", "Name": "Locked", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\PDFAltText\\Value", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\PDFAltText", "Name": "Value", "Type": "String", "Value": "blocked", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\PDFAltText\\Locked", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\PDFAltText", "Name": "Locked", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\SmartTabGroups\\Value", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\SmartTabGroups", "Name": "Value", "Type": "String", "Value": "blocked", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\SmartTabGroups\\Locked", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\SmartTabGroups", "Name": "Locked", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\LinkPreviewKeyPoints\\Value", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\LinkPreviewKeyPoints", "Name": "Value", "Type": "String", "Value": "blocked", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\LinkPreviewKeyPoints\\Locked", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\LinkPreviewKeyPoints", "Name": "Locked", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\SidebarChatbot\\Value", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\SidebarChatbot", "Name": "Value", "Type": "String", "Value": "blocked", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\SidebarChatbot\\Locked", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\SidebarChatbot", "Name": "Locked", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\SmartWindow\\Value", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\SmartWindow", "Name": "Value", "Type": "String", "Value": "blocked", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\SmartWindow\\Locked", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\SmartWindow", "Name": "Locked", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\SpeechRecognition\\Value", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\SpeechRecognition", "Name": "Value", "Type": "String", "Value": "blocked", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\SpeechRecognition\\Locked", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\AIControls\\SpeechRecognition", "Name": "Locked", "Value": 1, "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\Windows Search\\AllowCloudSearch", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\Windows Search", "Name": "AllowCloudSearch", "Value": 0, "Type": "DWord", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\Windows Search\\DisableWebSearch", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\Windows Search", "Name": "DisableWebSearch", "Value": 1, "Type": "DWord", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\Windows Search\\ConnectedSearchUseWeb", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\Windows Search", "Name": "ConnectedSearchUseWeb", "Value": 0, "Type": "DWord", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKCU\\Software\\Policies\\Microsoft\\Windows\\Explorer\\DisableSearchBoxSuggestions", "Kind": "Registry", "Path": "HKCU\\Software\\Policies\\Microsoft\\Windows\\Explorer", "Name": "DisableSearchBoxSuggestions", "Value": 1, "Type": "DWord", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Google\\Chrome\\SearchSuggestEnabled", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Google\\Chrome", "Name": "SearchSuggestEnabled", "Value": 0, "Type": "DWord", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge\\SearchSuggestEnabled", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge", "Name": "SearchSuggestEnabled", "Value": 0, "Type": "DWord", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\BraveSoftware\\Brave\\SearchSuggestEnabled", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\BraveSoftware\\Brave", "Name": "SearchSuggestEnabled", "Value": 0, "Type": "DWord", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\SearchSuggestEnabled", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox", "Name": "SearchSuggestEnabled", "Value": 0, "Type": "DWord", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\FirefoxSuggest\\WebSuggestions", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\FirefoxSuggest", "Name": "WebSuggestions", "Value": 0, "Type": "DWord", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\FirefoxSuggest\\SponsoredSuggestions", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\FirefoxSuggest", "Name": "SponsoredSuggestions", "Value": 0, "Type": "DWord", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\FirefoxSuggest\\OnlineEnabled", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\FirefoxSuggest", "Name": "OnlineEnabled", "Value": 0, "Type": "DWord", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\FirefoxSuggest\\ImproveSuggest", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\FirefoxSuggest", "Name": "ImproveSuggest", "Value": 0, "Type": "DWord", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\FirefoxSuggest\\Locked", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Mozilla\\Firefox\\FirefoxSuggest", "Name": "Locked", "Value": 1, "Type": "DWord", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge\\BackgroundModeEnabled", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge", "Name": "BackgroundModeEnabled", "Value": 0, "Type": "DWord", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge\\StartupBoostEnabled", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Edge", "Name": "StartupBoostEnabled", "Value": 0, "Type": "DWord", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "appx.Microsoft.Copilot", "Kind": "CopilotApp", "Path": "", "Name": "Microsoft.Copilot", "Value": null, "Remove": true, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\WindowsAI\\AllowRecallEnablement", "Kind": "Registry", "Path": "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\WindowsAI", "Name": "AllowRecallEnablement", "Value": 0, "Type": "DWord", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKCU\\Software\\Policies\\Microsoft\\office\\16.0\\common\\privacy\\UserContentDisabled", "Kind": "Registry", "Path": "HKCU\\Software\\Policies\\Microsoft\\office\\16.0\\common\\privacy", "Name": "UserContentDisabled", "Value": 2, "Type": "DWord", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKCU\\Software\\Policies\\Microsoft\\office\\16.0\\common\\privacy\\DownloadContentDisabled", "Kind": "Registry", "Path": "HKCU\\Software\\Policies\\Microsoft\\office\\16.0\\common\\privacy", "Name": "DownloadContentDisabled", "Value": 2, "Type": "DWord", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKCU\\Software\\Policies\\Microsoft\\office\\16.0\\common\\privacy\\ControllerConnectedServicesEnabled", "Kind": "Registry", "Path": "HKCU\\Software\\Policies\\Microsoft\\office\\16.0\\common\\privacy", "Name": "ControllerConnectedServicesEnabled", "Value": 2, "Type": "DWord", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"},
  {"Id": "registry.HKCU\\Software\\Policies\\Microsoft\\office\\16.0\\common\\privacy\\DisconnectedState", "Kind": "Registry", "Path": "HKCU\\Software\\Policies\\Microsoft\\office\\16.0\\common\\privacy", "Name": "DisconnectedState", "Value": 2, "Type": "DWord", "Remove": false, "Group": "Legacy", "Feature": "MovedToBloatBEGONE"}
]
'@
    $operations=ConvertFrom-Json -InputObject $json
    foreach($operation in $operations){$operation}
}

function Get-STCatalog {
    param([switch]$DisableMDM,[string]$AdvancedOptions='',[switch]$IncludeAdvanced,[switch]$RestoreLegacy)
    if($DisableMDM -and -not $RestoreLegacy){throw 'MDM controls moved to BloatBEGONE Advanced.'}
    $features=@(Get-STAdvancedFeatures)
    $selected=@($AdvancedOptions.Split(',') | ForEach-Object {$_.Trim()} | Where-Object {$_} | Select-Object -Unique)
    foreach($name in $selected){if($name -notin $features.Id){throw "Unknown advanced option: $name"}}
    foreach($op in @(Get-STBaseCatalog -DisableMDM:$DisableMDM)){
        $op | Add-Member -NotePropertyName Group -NotePropertyValue 'Normal' -Force
        $op | Add-Member -NotePropertyName Feature -NotePropertyValue 'Normal' -Force
        $op
    }
    foreach($feature in $features){
        if($IncludeAdvanced -or $feature.Id -in $selected){
            foreach($op in @(Get-STAdvancedCatalog $feature.Id)){
                $op | Add-Member -NotePropertyName Group -NotePropertyValue 'Advanced'
                $op | Add-Member -NotePropertyName Feature -NotePropertyValue $feature.Id
                $op
            }
        }
    }
    if($RestoreLegacy){Get-STLegacyCatalog}
}

function Invoke-STAppxQuery {
    param([switch]$RemoveCopilot)
    $command=if($RemoveCopilot){
        '$ErrorActionPreference="Stop"; Get-AppxPackage -Name Microsoft.Copilot | ForEach-Object {Remove-AppxPackage -Package $_.PackageFullName -ErrorAction Stop}'
    }else{
        '$ErrorActionPreference="Stop"; @(Get-AppxPackage -Name Microsoft.Copilot | Select-Object Name,Version) | ConvertTo-Json -Compress'
    }
    $exe=Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $encoded=[Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($command))
    $output=& $exe -NoProfile -NonInteractive -EncodedCommand $encoded 2>&1
    if($LASTEXITCODE -ne 0){throw "Copilot package query/removal failed: $output"}
    if(-not $RemoveCopilot -and $output){$output -join "`n" | ConvertFrom-Json}
}

function Get-STApplicationVersion {
    param([string[]]$Paths)
    foreach($path in $Paths){
        if($path -and [IO.File]::Exists($path)){
            $version=[Diagnostics.FileVersionInfo]::GetVersionInfo($path).ProductVersion
            if($version -match '(\d+\.\d+(?:\.\d+){0,2})'){return $Matches[1]}
            return ''
        }
    }
    return $null
}

function Get-STHostContext {
    $windows='HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $edition=Read-STRegistry $windows 'EditionID'
    $build=Read-STRegistry $windows 'CurrentBuildNumber'
    $ubr=Read-STRegistry $windows 'UBR'
    $pf=[Environment]::GetFolderPath('ProgramFiles')
    $pf86=[Environment]::GetFolderPath('ProgramFilesX86')
    $local=[Environment]::GetFolderPath('LocalApplicationData')
    $apps=@{}
    foreach($app in @(
        @('Chrome','Google\Chrome\Application\chrome.exe'),
        @('Edge','Microsoft\Edge\Application\msedge.exe'),
        @('Brave','BraveSoftware\Brave-Browser\Application\brave.exe'),
        @('Firefox','Mozilla Firefox\firefox.exe'),
        @('VSCode','Microsoft VS Code\Code.exe')
    )){
        $paths=@((Join-Path $pf $app[1]),(Join-Path $pf86 $app[1]),(Join-Path $local $app[1]),(Join-Path $local ('Programs\'+$app[1])))
        $exe=[IO.Path]::GetFileName($app[1])
        foreach($hive in @('HKCU','HKLM')){
            $registered=Read-STRegistry "$hive\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\$exe" ''
            if($registered.Exists){$paths+=([string]$registered.Value).Trim('"')}
        }
        $apps[$app[0]]=Get-STApplicationVersion $paths
    }
    $office=Read-STRegistry 'HKLM\SOFTWARE\Microsoft\Office\ClickToRun\Configuration' 'VersionToReport'
    $officeRoot=Read-STRegistry 'HKLM\SOFTWARE\Microsoft\Office\16.0\Common\InstallRoot' 'Path'
    $office32=Read-STRegistry 'HKLM\SOFTWARE\Wow6432Node\Microsoft\Office\16.0\Common\InstallRoot' 'Path'
    $apps.Office=if($office.Exists){[string]$office.Value}elseif($officeRoot.Exists -or $office32.Exists){'16.0'}else{$null}
    $exceptions=Read-STRegistry 'HKLM\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy' 'LetAppsGetDiagnosticInfo_ForceAllowTheseApps'
    $userControl=Read-STRegistry 'HKLM\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy' 'LetAppsGetDiagnosticInfo_UserInControlOfTheseApps'
    [pscustomobject]@{Edition=[string]$edition.Value;Build=[int]$build.Value;UBR=$(if($ubr.Exists){[int]$ubr.Value}else{0});Apps=$apps;DiagnosticExceptions=($exceptions.Exists -or $userControl.Exists)}
}

function Get-STSupport {
    param($Operation,$Context)
    $state='Unknown';$note='Support has not been validated for this policy/version.'
    if($null -eq $Context){return [pscustomobject]@{State=$state;Note=$note}}
    $name=$Operation.Name;$path=$Operation.Path
    if($Operation.Kind -in @('Service','Task','CopilotApp')){
        return [pscustomobject]@{State='Supported';Note='Availability is checked on this machine.'}
    }
    if($path -like '*\Session Manager\Environment' -or $path -eq 'HKCU\Environment'){
        return [pscustomobject]@{State='Supported';Note='Environment opt-out; applies to new processes after sign-out/sign-in.'}
    }
    $product=switch -Wildcard ($path){
        '*\Google\Chrome*' {'Chrome';break}
        '*\Microsoft\Edge*' {'Edge';break}
        '*\BraveSoftware\Brave*' {'Brave';break}
        '*\Mozilla\Firefox*' {'Firefox';break}
        '*\Microsoft\VSCode*' {'VSCode';break}
        '*\Microsoft\office\*' {'Office';break}
        default {''}
    }
    if($product){
        if(-not $Context.Apps.ContainsKey($product)){$state='Unknown';$note="$product installation/version was not detected reliably."}
        elseif($null -eq $Context.Apps[$product]){$state='NotInstalled';$note="$product was not found in standard or registered installation paths."}
        else{
            $version=[string]$Context.Apps[$product]
            $minimum=switch($name){
                'DisableDefaultBrowserAgent' {'75.0'}
                'UrlKeyedAnonymizedDataCollectionEnabled' {'69.0'}
                'SpellCheckServiceEnabled' {'22.0'}
                'MicrosoftEditorProofingEnabled' {'105.0'}
                'BackgroundModeEnabled' {'77.0'}
                'StartupBoostEnabled' {'88.0'}
                'TelemetryLevel' {'1.99'}
                'SearchSuggestEnabled' {if($product -eq 'Edge'){'77.0'}elseif($product -eq 'Firefox'){'68.0'}else{''}}
                default {if($path -like '*\AIControls\*'){'149.0.2'}elseif($path -like '*\FirefoxSuggest'){'118.0'}else{''}}
            }
            if($path -like '*\FirefoxSuggest' -and $name -eq 'OnlineEnabled'){$minimum='146.0'}
            if($minimum -and $version){
                if([version]$version -lt [version]$minimum){$state='Unsupported';$note="$product $version is older than $minimum."}
                else{$state='Supported';$note="$product $version meets the documented minimum; local value only."}
            }elseif($product -eq 'Office'){$state='Unknown';$note='Office 16 detected; product/license and Cloud Policy precedence must be checked in Office.'}
            else{$state='Unknown';$note="$product $version detected; confirm acceptance in its policy page."}
            if($product -eq 'Edge' -and $name -in @('SearchSuggestEnabled','MicrosoftEditorProofingEnabled')){
                $note+=' Not applied to profiles signed in with a personal Microsoft account.'
                if($state -eq 'Supported'){$state='Conditional'}
            }
            if($product -eq 'Firefox' -and $path -like '*\FirefoxSuggest' -and $version){
                if($name -ne 'OnlineEnabled' -and ([version]$version).Major -eq 115 -and [version]$version -ge [version]'115.3'){
                    $state='Unknown';$note='FirefoxSuggest supports ESR 115.3+ or release 118+. Confirm the channel, region and policy page.'
                }elseif($name -eq 'ImproveSuggest' -and [version]$version -ge [version]'146.0'){
                    $state='Unsupported';$note='Legacy ImproveSuggest was replaced by OnlineEnabled in Firefox 146.'
                }elseif($state -eq 'Supported'){$state='Conditional';$note+=' Firefox Suggest also depends on region/locale.'}
            }
        }
        return [pscustomobject]@{State=$state;Note=$note}
    }
    $minimumBuild=10240;$requiredEdition='';$known=$true
    switch($name){
        'AllowTelemetry' {$requiredEdition='Enterprise'}
        'AllowLinguisticDataCollection' {$minimumBuild=14393;$requiredEdition='Pro'}
        'AllowCrossDeviceClipboard' {$minimumBuild=17763;$requiredEdition='Pro'}
        'LetAppsGetDiagnosticInfo' {$minimumBuild=15063;$requiredEdition='Pro'}
        'AllowCloudSearch' {$minimumBuild=16299;$requiredEdition='Pro'}
        'DisableWebSearch' {$requiredEdition='Enterprise'}
        'ConnectedSearchUseWeb' {$minimumBuild=17134;$requiredEdition='Enterprise'}
        'AllowRecallEnablement' {$minimumBuild=26100;$requiredEdition='Pro'}
        'DontReportInfectionInformation' {}
        'DisableSearchBoxSuggestions' {$minimumBuild=19041;$requiredEdition='Pro'}
        default {$known=$false}
    }
    if($known){
        $enterprise=$Context.Edition -match '^(Enterprise|Education|Server|IoTEnterprise)'
        $pro=$enterprise -or $Context.Edition -match '^Professional'
        if($Context.Build -lt $minimumBuild -or ($name -eq 'AllowRecallEnablement' -and $Context.Build -eq 26100 -and $Context.UBR -lt 3915)){
            $state='Unsupported';$note='Windows build is older than the documented minimum.'
        }elseif(($requiredEdition -eq 'Enterprise' -and -not $enterprise) -or ($requiredEdition -eq 'Pro' -and -not $pro)){
            $state='Unsupported';$note="Not documented for Windows $($Context.Edition). Registry value does not prove enforcement."
        }else{$state='Supported';$note='Windows edition/build meets the documented requirements; local value only.'}
        if($name -eq 'DisableSearchBoxSuggestions' -and $state -eq 'Supported'){$note='Disables File Explorer query history. Does not prove Bing web search is blocked.'}
        if($name -eq 'LetAppsGetDiagnosticInfo' -and $state -eq 'Supported' -and $null -ne $Context.PSObject.Properties['DiagnosticExceptions'] -and $Context.DiagnosticExceptions){
            $state='Conditional';$note='Per-app diagnostic-access exceptions exist and are preserved. Default deny does not override them.'
        }
    }
    [pscustomobject]@{State=$state;Note=$note}
}

function Show-STStatus {
    param([object[]]$Results,$Context)
    if($Context){Write-Host "Windows $($Context.Edition) | build $($Context.Build).$($Context.UBR)"}
    Write-Host 'Registry matches are local values, not proof of zero traffic or effective browser policy.' -ForegroundColor DarkGray
    $groups=@('Normal','Advanced')
    if(@($Results|Where-Object Group -eq Legacy).Count){$groups+=@('Legacy')}
    foreach($group in $groups){
        Write-Host "`n[$($group.ToUpperInvariant())]" -ForegroundColor White
        $rows=@($Results | Where-Object Group -eq $group)
        if($rows.Count){
            $rows | Format-Table Feature,Setting,Status,Support,Drift -Wrap | Out-Host
            foreach($row in @($rows | Where-Object {$_.Status -in @('Error','Conflict','ManualRestore','Unsupported') -or $_.Support -eq 'Conditional'})){
                Write-Host "  $($row.Id): $($row.Detail)" -ForegroundColor DarkGray
            }
        }
        else{Write-Host 'No entries.'}
    }
    Write-Host 'Browser acceptance: chrome://policy | edge://policy | brave://policy | about:policies'
    Write-Host 'Advanced entries are optional; Needed does not mean the Normal profile failed.'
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
        'CopilotApp' {[pscustomobject]@{Exists=$true;Installed=(@(Invoke-STAppxQuery).Count -gt 0)}}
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
        'CopilotApp' {
            if($State.Installed){throw 'Reinstall Microsoft Copilot from Microsoft Store. This settings backup contains no app files.'}
            Invoke-STAppxQuery -RemoveCopilot
        }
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
            $servicePath='HKLM\SYSTEM\CurrentControlSet\Services\' + $Operation.Name
            $currentDelayed=Read-STRegistry $servicePath 'DelayedAutoStart'
            if(-not (Test-STStateEqual ([pscustomobject]@{Kind='Registry'}) $currentDelayed $delayed)){
                Write-STRegistry $servicePath 'DelayedAutoStart' $delayed
            }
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
        'CopilotApp' {[pscustomobject]@{Exists=$true;Installed=$false}}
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
        'CopilotApp' {return $Left.Installed -eq $Right.Installed}
        'Service' {
            return $Left.Start -eq $Right.Start -and $Left.Running -eq $Right.Running -and $Left.DelayedExists -eq $Right.DelayedExists -and (-not $Left.DelayedExists -or $Left.Delayed -eq $Right.Delayed)
        }
    }
    return $false
}

function Save-STBackup {
    param($Backup, [string]$Path, [switch]$CreateOnly)
    $full = [IO.Path]::GetFullPath($Path)
    $dir = [IO.Path]::GetDirectoryName($full)
    [IO.Directory]::CreateDirectory($dir) | Out-Null
    $temp = Join-Path $dir ([IO.Path]::GetRandomFileName())
    try {
        [IO.File]::WriteAllText($temp, ($Backup | ConvertTo-Json -Depth 15), (New-Object Text.UTF8Encoding($false)))
        if ($CreateOnly) { [IO.File]::Move($temp, $full) }
        elseif ([IO.File]::Exists($full)) { [IO.File]::Replace($temp, $full, [NullString]::Value) }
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
        'CopilotApp' {if($State.Installed -isnot [bool]){throw 'Invalid saved Copilot state.'}}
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
    foreach ($op in @(Get-STCatalog -IncludeAdvanced -RestoreLegacy)) { $allowed[$op.Id] = $op }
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
        [string]$StatePath, [string]$UserSid, [string]$MachineId, [switch]$Preview, [switch]$ShowProgress,$Context=$null)
    if($Mode -eq 'Apply'){
        $legacyIds=@(Get-STLegacyCatalog|ForEach-Object Id)
        foreach($op in $Operations){if($op.Id -in $legacyIds){throw 'This operation moved to BloatBEGONE and is restore-only here.'}}
    }
    $baselineUnreadable=$false
    if($Mode -eq 'Audit'){
        $backup=$null
        if($null -ne $Context){
            try{$backup=Read-STBackup $StatePath $UserSid $MachineId}
            catch{$baselineUnreadable=$true;Write-Warning "Baseline unavailable; live status is still checked: $($_.Exception.Message)"}
        }
    }else{$backup=Read-STBackup $StatePath $UserSid $MachineId}
    if ($Mode -eq 'Restore' -and $null -eq $backup) { throw 'No backup exists. Nothing can be restored.' }
    if ($null -eq $backup) {
        $backup = [pscustomobject]@{ Schema=1; Version='1.5.1'; UserSid=$UserSid; MachineId=$MachineId; Entries=@() }
    }
    $entries = @{}
    foreach ($entry in @($backup.Entries)) { $entries[$entry.Id] = $entry }
    $step=0
    foreach ($op in $Operations) {
        if($ShowProgress){Write-Progress -Id 1 -Activity "STOPtelemetry / $Mode" -Status $op.Id -PercentComplete ([int](100*$step/$Operations.Count))}
        $step++
        $status = 'Error'
        $detail = ''
        $drift=if($baselineUnreadable){'BaselineUnavailable'}else{'NoBaseline'}
        $support=Get-STSupport $op $Context
        $group=if($null -ne $op.PSObject.Properties['Group']){$op.Group}else{'Normal'}
        $feature=if($null -ne $op.PSObject.Properties['Feature']){$op.Feature}else{'Normal'}
        $verification=if($op.Kind -eq 'Registry'){'LocalValueOnly'}else{'LiveState'}
        try {
            if ($Mode -eq 'Restore' -and -not $entries.ContainsKey($op.Id)) { continue }
            $current = Read-STState $op
            if($entries.ContainsKey($op.Id)){
                $prior=$entries[$op.Id]
                if($null -ne $prior.After){
                    $drift=if(Test-STStateEqual $op $current $prior.After){'MatchesLastApply'}elseif(Test-STStateEqual $op $current $prior.Before){'AtOriginalState'}else{'ChangedSinceApply'}
                }else{$drift=if(Test-STStateEqual $op $current $prior.Before){'MatchesSnapshot'}else{'ChangedSinceSnapshot'}}
            }
            if($Mode -ne 'Restore' -and $null -ne $Context -and $support.State -in @('Unsupported','NotInstalled')){
                $status=$support.State
            }
            elseif ($op.Kind -ne 'Registry' -and -not $current.Exists) { $status='Absent' }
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
                    elseif ($Mode -eq 'Restore' -and $op.Kind -eq 'CopilotApp' -and $desired.Installed) {
                        $status='ManualRestore';$detail='Reinstall Microsoft Copilot from Microsoft Store. App files are not in this settings backup.'
                    }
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
        if($support.Note){$detail=($detail+' '+$support.Note).Trim()}
        $setting=if($op.Kind -eq 'Registry'){($op.Path.Split('\')[-1])+'/'+$op.Name}else{$op.Name}
        [pscustomobject]@{ Id=$op.Id; Setting=$setting; Group=$group; Feature=$feature; Status=$status; Support=$support.State; Verification=$verification; Drift=$drift; Detail=$detail }
    }
    if($ShowProgress){Write-Progress -Id 1 -Activity "STOPtelemetry / $Mode" -Completed}
}

function New-STSnapshot {
    param([object[]]$Operations,[string]$StatePath,[string]$UserSid,[string]$MachineId)
    if([IO.File]::Exists([IO.Path]::GetFullPath($StatePath))){throw 'Backup already exists. Choose another filename.'}
    $entries=@(foreach($op in $Operations){
        $current=Read-STState $op
        if($op.Kind -ne 'Registry' -and -not $current.Exists){continue}
        Test-STSavedState $op $current
        [pscustomobject]@{Id=$op.Id;Before=$current;After=$null}
    })
    $snapshot=[pscustomobject]@{Schema=1;Version='1.5.1';UserSid=$UserSid;MachineId=$MachineId;Entries=$entries}
    Save-STBackup -Backup $snapshot -Path $StatePath -CreateOnly
    return [IO.Path]::GetFullPath($StatePath)
}

function New-STSnapshotPath {
    param([string]$StatePath)
    $dir=[IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($StatePath))
    Join-Path $dir ('backup-'+[DateTime]::Now.ToString('yyyyMMdd-HHmmss')+'-'+[guid]::NewGuid().ToString('N').Substring(0,6)+'.json')
}

function Test-STInteractive {
    return -not [Console]::IsInputRedirected -and -not [Console]::IsOutputRedirected -and [Environment]::GetEnvironmentVariable('TERM') -ne 'dumb'
}

function Test-STAdministrator {
    $identity=[Security.Principal.WindowsIdentity]::GetCurrent()
    try{return ([Security.Principal.WindowsPrincipal]$identity).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)}
    finally{$identity.Dispose()}
}

function Test-STNeedsElevation {
    param([string]$Mode,[switch]$Preview)
    if($Mode -eq 'Audit' -or $Preview){return $false}
    return -not (Test-STAdministrator)
}

function New-STElevationCommand {
    param([string]$Path,[hashtable]$Options)
    $forward=@{}
    foreach($key in $Options.Keys){
        $forward[$key]=if($Options[$key] -is [Management.Automation.SwitchParameter]){[bool]$Options[$key]}else{$Options[$key]}
    }
    $payload=@{Path=[IO.Path]::GetFullPath($Path);Options=$forward} | ConvertTo-Json -Depth 5 -Compress
    $data=[Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($payload))
    $command=@'
$ErrorActionPreference='Stop'
try {
    $savedProgress=$ProgressPreference
    $ProgressPreference='SilentlyContinue'
    $payload=[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('__PAYLOAD__')) | ConvertFrom-Json
    $ProgressPreference=$savedProgress
    $options=@{}
    foreach($property in $payload.Options.PSObject.Properties){$options[$property.Name]=$property.Value}
    & $payload.Path @options
    exit $LASTEXITCODE
} catch { Write-Error $_ -ErrorAction Continue; exit 1 }
'@
    [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($command.Replace('__PAYLOAD__',$data)))
}

function Start-STElevated {
    [CmdletBinding()]
    param([string]$Path,[hashtable]$Options)
    if(-not [IO.File]::Exists([IO.Path]::GetFullPath($Path))){throw 'Cannot elevate: script file is missing.'}
    $exe=if($PSVersionTable.PSEdition -eq 'Desktop'){Join-Path $PSHOME 'powershell.exe'}else{Join-Path $PSHOME 'pwsh.exe'}
    $forward=$Options.Clone()
    $forward.Elevated=$true
    if($forward.ContainsKey('StatePath') -and $forward.StatePath){
        $forward.StatePath=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($forward.StatePath)
    }
    $command=New-STElevationCommand -Path $Path -Options $forward
    $workingDirectory=if((Get-Location).Provider.Name -eq 'FileSystem'){(Get-Location).ProviderPath}else{[Environment]::CurrentDirectory}
    try{
        $process=Start-Process -FilePath $exe -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-OutputFormat','Text','-EncodedCommand',$command) -Verb RunAs -WorkingDirectory $workingDirectory -Wait -PassThru
        return $process.ExitCode
    }catch{
        $cause=$_.Exception
        while($null -ne $cause.InnerException){$cause=$cause.InnerException}
        if($cause -is [ComponentModel.Win32Exception] -and $cause.NativeErrorCode -eq 1223){
            Write-Warning 'Administrator request canceled. No settings were changed.'
            return 1223
        }
        throw
    }
}

function Start-STEntry {
    param([string]$Path,[hashtable]$Options,[switch]$Elevated)
    if($Options.DisableMDM -and $Options.Mode -ne 'Restore'){throw 'MDM controls moved to BloatBEGONE Advanced. This flag is only accepted for legacy Restore.'}
    if(Test-STNeedsElevation -Mode $Options.Mode -Preview:$Options.WhatIf){
        if($Elevated){throw 'Elevation did not grant administrator rights. No settings were changed.'}
        return (Start-STElevated -Path $Path -Options $Options)
    }
    if($Options.Mode -eq 'Menu'){
        return (Start-STMenu -StatePath $Options.StatePath -DisableMDM:$Options.DisableMDM -NoAnimation:$Options.NoAnimation)
    }
    return (Invoke-STOPtelemetry @Options)
}

function Test-STCanAnimate {
    param([switch]$NoAnimation)
    if($NoAnimation -or -not (Test-STInteractive)){return $false}
    try{return [Console]::WindowWidth -ge 77 -and [Console]::WindowHeight -ge 25}catch{return $false}
}

function Get-STEyeEase {
    param([double]$Value)
    $t=[math]::Max(0.0,[math]::Min(1.0,$Value))
    $t*$t*$t*($t*(6*$t-15)+10)
}

function Get-STEyeFrame {
    param([double]$Open=1,[double]$PupilX=0,[double]$PupilY=0,[double]$Focus=0,[ValidateSet(73,121)][int]$Columns=121)
    $height=if($Columns -eq 121){37}else{23}
    $stepX=120.0/($Columns-1)
    $stepY=36.0/($height-1)
    $texture=' .,:;iloxdkO0KXNWMB@'
    $lines=for($y=0;$y -lt $height;$y++){
        $gy=$y*$stepY
        $row=New-Object char[] $Columns
        for($x=0;$x -lt $Columns;$x++){
            $row[$x]=' '
            $gx=$x*$stepX
            $nx=($gx-60)/56.0
            if([math]::Abs($nx) -ge 1){continue}
            $shape=[math]::Pow(1-$nx*$nx,0.83)
            $center=18-3.1*$nx
            if($Open -lt 0.012){
                if([math]::Abs($gy-($center+1.4*$nx*$nx)) -lt (0.42*$stepY)){$row[$x]=if([math]::Abs($nx) -lt 0.83){':'}else{'.'}}
                continue
            }
            $upper=$center-(8.4+0.07*$PupilX)*$shape*$Open
            $lower=$center+7.0*$shape*$Open
            $ue=[math]::Abs($gy-$upper);$le=[math]::Abs($gy-$lower)
            if($ue -lt (0.62*$stepY)){$row[$x]=if($ue -lt (0.22*$stepY)){'x'}else{'c'};continue}
            if($le -lt (0.44*$stepY)){$row[$x]=if($le -lt (0.17*$stepY)){';'}else{'.'};continue}
            if($gy -lt $upper){
                $fold=$upper-(1.4+1.45*$shape)*$Open
                $brow=$upper-(3.5+0.7*$shape)*$Open
                if($Open -gt 0.2 -and [math]::Abs($gy-$fold) -lt 0.26 -and [math]::Abs($nx) -lt 0.93){$row[$x]=':'}
                elseif($Open -gt 0.5 -and [math]::Abs($gy-$brow) -lt 0.2 -and [math]::Abs($nx) -lt 0.78){$row[$x]='.'}
                elseif($Open -gt 0.4 -and ($x+3*$y)%19 -eq 0 -and $upper-$gy -lt 1.6 -and [math]::Abs($nx) -gt 0.6){$row[$x]=';'}
                continue
            }
            if($gy -gt $lower){
                if($Open -gt 0.35 -and [math]::Abs($gy-($lower+1.9*$shape)) -lt (0.24*$stepY)){$row[$x]='.'}
                continue
            }
            $ix=($gx-60-$PupilX)/22.5
            $iy=($gy-18-$PupilY)/10.7
            $radius=[math]::Sqrt($ix*$ix+$iy*$iy)
            if($radius -lt 1.025){
                $angle=[math]::Atan2($iy,$ix)
                $slit=0.15-0.037*$Focus
                $insidePupil=($ix*$ix/($slit*$slit)+$iy*$iy/0.61 -lt 1)
                if(-not $insidePupil){
                    # Lower-frequency fibers stay coherent as the iris moves across the character grid.
                    $fiber=0.5+0.5*[math]::Sin(31*$angle+7.5*$radius+1.8*[math]::Sin(11*$angle))
                    $fine=0.5+0.5*[math]::Sin(53*$angle+4*$radius)
                    $ring=0.5+0.5*[math]::Sin(24*$radius+0.9*[math]::Sin(7*$angle))
                    $shade=6+[int](7*$fiber)+[int](2*$fine)+[int](2*$ring)
                    if($radius -gt 0.92){$shade=3+[int](6*$fiber)}
                    $slitEdge=[math]::Abs($ix)-$slit*[math]::Sqrt([math]::Max(0.0,1-$iy*$iy/0.61))
                    if($slitEdge -gt 0 -and $slitEdge -lt 0.06 -and [math]::Abs($iy) -lt 0.76){$shade+=2}
                    if($gy-$upper -lt 1.9){$shade=[math]::Max(3,$shade-3)}
                    $row[$x]=$texture[[math]::Min($texture.Length-1,$shade)]
                }
                $highlight=(($ix+0.29)*($ix+0.29)/0.014+($iy+0.34)*($iy+0.34)/0.009 -lt 1)
                $glint=(($ix-0.34)*($ix-0.34)/0.004+($iy-0.18)*($iy-0.18)/0.002 -lt 1)
                if($highlight){$row[$x]='W'}
                elseif($glint){$row[$x]='o'}
                elseif($radius -gt 0.66 -and $radius -lt 0.73 -and $iy -lt -0.36 -and $ix -lt -0.08 -and $ix -gt -0.52){$row[$x]='x'}
            }else{
                $edge=[math]::Min($gy-$upper,$lower-$gy)
                if($edge -lt 0.95){$row[$x]=':'}
                elseif([math]::Abs([math]::Sin(0.13*$gx+0.7*$gy)) -lt 0.04 -and [math]::Abs($nx) -gt 0.5){$row[$x]='.'}
                elseif(($x+5*$y)%19 -eq 0){$row[$x]='.'}
                if([math]::Abs($nx) -gt 0.9 -and $edge -lt 1.8){$row[$x]=';'}
            }
        }
        -join $row
    }
    $lines -join "`n"
}

function Get-STIntroLayout {
    param([int]$Columns,[int]$Rows)
    if($Columns -ge 125 -and $Rows -ge 40){return [pscustomobject]@{Width=121;Height=37}}
    if($Columns -ge 77 -and $Rows -ge 25){return [pscustomobject]@{Width=73;Height=23}}
    return $null
}

function Get-STIntroFrames {
    param([ValidateSet(73,121)][int]$Columns=121)
    $points=@(
        @(0.0,0.0,0.0),@(0.08,0.0,0.0),@(0.28,10.5,-1.0),@(0.36,10.5,-1.0),
        @(0.52,0.0,-2.7),@(0.68,-10.0,-0.5),@(0.75,-10.0,-0.5),@(0.94,0.0,0.0),@(1.0,0.0,0.0)
    )
    for($i=0;$i -lt 160;$i++){
        if($i -lt 32){$open=Get-STEyeEase ($i/31.0);$phase=0}
        elseif($i -lt 128){$open=1;$phase=($i-32)/95.0}
        else{$open=1-(Get-STEyeEase (($i-128)/31.0));$phase=1}
        $px=0.0;$py=0.0
        for($j=1;$j -lt $points.Count;$j++){
            if($phase -le $points[$j][0]){
                $a=$points[$j-1];$b=$points[$j]
                $t=Get-STEyeEase (($phase-$a[0])/($b[0]-$a[0]))
                $px=$a[1]+($b[1]-$a[1])*$t
                $py=$a[2]+($b[2]-$a[2])*$t
                break
            }
        }
        $focus=Get-STEyeEase (($phase-0.78)/0.18)
        $open*=1-0.13*$focus
        [pscustomobject]@{Text=(Get-STEyeFrame -Open $open -PupilX $px -PupilY $py -Focus $focus -Columns $Columns);DurationMs=20}
    }
}

function Show-STIntro {
    param([switch]$NoAnimation)
    if(-not (Test-STCanAnimate -NoAnimation:$NoAnimation)){return}
    $visible=$null;$color=$null
    try{
        $layout=Get-STIntroLayout -Columns ([Console]::WindowWidth) -Rows ([Console]::WindowHeight)
        if($null -eq $layout){return}
        $frames=@(Get-STIntroFrames -Columns $layout.Width)
        $visible=[Console]::CursorVisible;$color=[Console]::ForegroundColor
        [Console]::Clear();[Console]::CursorVisible=$false;[Console]::ForegroundColor=[ConsoleColor]::Gray
        $left=[math]::Max(0,[int](([Console]::WindowWidth-$layout.Width)/2))
        $top=[math]::Max(0,[int](([Console]::WindowHeight-$layout.Height)/2))
        $clock=[Diagnostics.Stopwatch]::StartNew();$deadline=0
        foreach($frame in $frames){
            if([Console]::KeyAvailable){$null=[Console]::ReadKey($true);break}
            $lines=$frame.Text.Split("`n")
            for($y=0;$y -lt $lines.Count;$y++){[Console]::SetCursorPosition($left,$top+$y);[Console]::Write($lines[$y])}
            $deadline+=$frame.DurationMs;$remaining=$deadline-$clock.ElapsedMilliseconds
            if($remaining -gt 0){[Threading.Thread]::Sleep([int]$remaining)}
        }
    }catch{
        # A terminal resize or closed output handle must not block the menu.
    }finally{
        if($null -ne $color){try{[Console]::ForegroundColor=$color}catch{}}
        if($null -ne $visible){try{[Console]::CursorVisible=$visible}catch{}}
    }
}

function Read-STMenuInput {param([string]$Prompt) Read-Host $Prompt}
function Wait-STMenuReturn {$null=Read-STMenuInput 'ENTER to return'}

function Get-STBanner {
    param([int]$Columns=120)
    $banner=@'
  ██████ ▄▄▄█████▓ ▒█████   ██▓███  ▄▄▄█████▓▓█████  ██▓    ▓█████  ███▄ ▄███▓▓█████▄▄▄█████▓ ██▀███ ▓██   ██▓
▒██    ▒ ▓  ██▒ ▓▒▒██▒  ██▒▓██░  ██▒▓  ██▒ ▓▒▓█   ▀ ▓██▒    ▓█   ▀ ▓██▒▀█▀ ██▒▓█   ▀▓  ██▒ ▓▒▓██ ▒ ██▒▒██  ██▒
░ ▓██▄   ▒ ▓██░ ▒░▒██░  ██▒▓██░ ██▓▒▒ ▓██░ ▒░▒███   ▒██░    ▒███   ▓██    ▓██░▒███  ▒ ▓██░ ▒░▓██ ░▄█ ▒ ▒██ ██░
  ▒   ██▒░ ▓██▓ ░ ▒██   ██░▒██▄█▓▒ ▒░ ▓██▓ ░ ▒▓█  ▄ ▒██░    ▒▓█  ▄ ▒██    ▒██ ▒▓█  ▄░ ▓██▓ ░ ▒██▀▀█▄   ░ ▐██▓░
▒██████▒▒  ▒██▒ ░ ░ ████▓▒░▒██▒ ░  ░  ▒██▒ ░ ░▒████▒░██████▒░▒████▒▒██▒   ░██▒░▒████▒ ▒██▒ ░ ░██▓ ▒██▒ ░ ██▒▓░
▒ ▒▓▒ ▒ ░  ▒ ░░   ░ ▒░▒░▒░ ▒▓▒░ ░  ░  ▒ ░░   ░░ ▒░ ░░ ▒░▓  ░░░ ▒░ ░░ ▒░   ░  ░░░ ▒░ ░ ▒ ░░   ░ ▒▓ ░▒▓░  ██▒▒▒
░ ░▒  ░ ░    ░      ░ ▒ ▒░ ░▒ ░         ░     ░ ░  ░░ ░ ▒  ░ ░ ░  ░░  ░      ░ ░ ░  ░   ░      ░▒ ░ ▒░▓██ ░▒░
░  ░  ░    ░      ░ ░ ░ ▒  ░░         ░         ░     ░ ░      ░   ░      ░      ░    ░        ░░   ░ ▒ ▒ ░░
      ░               ░ ░                       ░  ░    ░  ░   ░  ░       ░      ░  ░           ░     ░ ░
                                                                                                      ░ ░
'@
    $width=($banner.Split("`n") | ForEach-Object {$_.TrimEnd("`r").Length} | Measure-Object -Maximum).Maximum
    if($Columns -lt $width){return 'STOPTelemetry'}
    return $banner
}

function Show-STMenu {
    param([string]$StatePath,[bool]$DisableMDM,[switch]$NoAnimation)
    try{[Console]::Clear()}catch{}
    Write-Host ''
    $columns=120
    try{if([Console]::WindowWidth -gt 0){$columns=[Console]::WindowWidth}}catch{}
    foreach($line in (Get-STBanner -Columns $columns).Split("`n")){
        Write-Host $line.TrimEnd("`r") -ForegroundColor White
        if(Test-STCanAnimate -NoAnimation:$NoAnimation){[Threading.Thread]::Sleep(10)}
    }
    Write-Host ('  '+('-'*52)) -ForegroundColor DarkGray
    Write-Host '  [1]  Start STOPtelemetry script'
    Write-Host '  [2]  Check status'
    Write-Host '  [3]  Create backup'
    Write-Host '  [4]  Restore backup'
    Write-Host '  [0]  Exit'
    Write-Host ('  '+('-'*52)) -ForegroundColor DarkGray
    $baseline=if(Test-Path -LiteralPath $StatePath){'saved'}else{'not created'}
    Write-Host "  Baseline: $baseline"
    Write-Host "  $StatePath" -ForegroundColor DarkGray
    if($DisableMDM){Write-Host '  MDM flag: legacy Restore only; new changes are in BloatBEGONE'}
    Write-Host ''
}

function Select-STRestorePath {
    param([string]$StatePath)
    $full=[IO.Path]::GetFullPath($StatePath)
    $dir=[IO.Path]::GetDirectoryName($full)
    $files=@()
    if(Test-Path -LiteralPath $dir){
        $files=@(Get-ChildItem -LiteralPath $dir -File | Where-Object {$_.FullName -eq $full -or $_.Name -like 'backup-*.json'} | Sort-Object LastWriteTime -Descending)
    }
    if($files.Count -eq 0){Write-Host 'No backups found.';return $null}
    for($i=0;$i -lt $files.Count;$i++){Write-Host "  [$($i+1)] $($files[$i].Name)"}
    Write-Host '  [0] Cancel'
    $choice=Read-STMenuInput 'Backup'
    $number=0
    if(-not [int]::TryParse($choice,[ref]$number) -or $number -lt 1 -or $number -gt $files.Count){return $null}
    return $files[$number-1].FullName
}

function Start-STMenu {
    param([string]$StatePath,[switch]$DisableMDM,[switch]$NoAnimation)
    if(-not (Test-STInteractive)){throw 'Interactive terminal required. Use -Mode Audit, Apply, Backup or Restore.'}
    Show-STIntro -NoAnimation:$NoAnimation
    :menuLoop while($true){
        Show-STMenu -StatePath $StatePath -DisableMDM ([bool]$DisableMDM) -NoAnimation:$NoAnimation
        $choice=Read-STMenuInput 'Select'
        if($choice -eq '0'){return 0}
        if($choice -notin @('1','2','3','4')){continue}
        try{
            $action=@{DisableMDM=$DisableMDM;StatePath=$StatePath;NoAnimation=$NoAnimation}
            switch($choice){
                '1' {
                    $selection=Select-STRunOptions
                    if($null -eq $selection){continue menuLoop}
                    $action.Mode='Apply';$action.AdvancedOptions=$selection.AdvancedOptions
                }
                '2' {$action.Mode='Audit'}
                '3' {$action.Mode='Backup';$action.StatePath=New-STSnapshotPath $StatePath}
                '4' {
                    $selected=Select-STRestorePath $StatePath
                    if(-not $selected){continue menuLoop}
                    $action.Mode='Restore';$action.StatePath=$selected
                }
            }
            $code=Invoke-STOPtelemetry @action
            if($code -ne 0){Write-Host 'Finished with errors. See the report.'}else{Write-Host 'Done.'}
        }catch{Write-Host $_.Exception.Message -ForegroundColor Red}
        Wait-STMenuReturn
    }
}

function Read-STChoiceKey {
    [Console]::ReadKey($true).Key.ToString()
}

function Confirm-STAdvancedFeature {
    param($Feature)
    Write-Host "`n[ADVANCED] $($Feature.Title)" -ForegroundColor White
    Write-Host $Feature.Consequence -ForegroundColor DarkGray
    Write-Host 'Enter = Yes | Backspace = No | Esc = Cancel run'
    while($true){
        switch(Read-STChoiceKey){
            'Enter' {Write-Host '  Yes';return $true}
            'Backspace' {Write-Host '  No';return $false}
            'Escape' {Write-Host '  Canceled';return $null}
        }
    }
}

function Select-STRunOptions {
    Write-Host "`n[1] Normal  [2] [ADVANCED]  [0] Cancel"
    while($true){
        $mode=Read-STMenuInput 'Mode'
        if($mode -eq '0'){return $null}
        if($mode -in @('','1')){return [pscustomobject]@{AdvancedOptions=''}}
        if($mode -eq '2'){break}
    }
    $selected=@()
    foreach($feature in @(Get-STAdvancedFeatures)){
        $answer=Confirm-STAdvancedFeature $feature
        if($null -eq $answer){return $null}
        if($answer){$selected+=$feature.Id}
    }
    [pscustomobject]@{AdvancedOptions=($selected -join ',')}
}

function Invoke-STOPtelemetry {
    [CmdletBinding(SupportsShouldProcess=$true, ConfirmImpact='Medium')]
    param([string]$Mode, [switch]$DisableMDM, [string]$StatePath,[switch]$NoAnimation,[string]$AdvancedOptions='')
    $ops = @(Get-STCatalog -DisableMDM:$DisableMDM -AdvancedOptions $AdvancedOptions -IncludeAdvanced:($Mode -in @('Audit','Backup','Restore')) -RestoreLegacy:($Mode -eq 'Restore'))
    if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT -or [Environment]::OSVersion.Version.Build -lt 10240) { throw 'Windows 10/11 is required.' }
    if (-not [Environment]::Is64BitProcess) { throw 'Run a 64-bit PowerShell process.' }
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $sid = $identity.User.Value
    if ($Mode -ne 'Audit' -and -not $WhatIfPreference -and -not ([Security.Principal.WindowsPrincipal]$identity).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'Open 64-bit PowerShell as Administrator. User settings affect that account.'
    }
    $machine = Read-STRegistry 'HKLM\SOFTWARE\Microsoft\Cryptography' 'MachineGuid'
    $machineId = [string]$machine.Value
    $preview = [bool]$WhatIfPreference
    Write-Host "STOPTelemetry | $Mode | $($identity.Name)"
    if ($Mode -eq 'Apply') {
        Write-Host 'Applies diagnostic reporting, metrics and data-collection controls.'
    }
    if (-not $preview -and $Mode -ne 'Audit' -and -not $PSCmdlet.ShouldProcess('Windows telemetry and diagnostic reporting catalog', $Mode)) { return 0 }
    $mutex = $null
    $locked = $false
    try {
        if ($Mode -ne 'Audit' -and -not $preview) {
            $mutex = New-Object Threading.Mutex($false, 'Global\STOPtelemetry-v1')
            try { $locked = $mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $locked=$true }
            if (-not $locked) { throw 'Another STOPtelemetry process is changing settings.' }
        }
        $context=Get-STHostContext
        if($Mode -eq 'Backup'){
            if($preview){Write-Host "Preview: create backup $StatePath";return 0}
            $saved=New-STSnapshot -Operations $ops -StatePath $StatePath -UserSid $sid -MachineId $machineId
            Write-Host "Backup saved: $saved"
            return 0
        }
        $result = @(Invoke-STOperations -Operations $ops -Mode $Mode -StatePath $StatePath -UserSid $sid -MachineId $machineId -Preview:$preview -ShowProgress:(Test-STCanAnimate -NoAnimation:$NoAnimation) -Context $context)
        Show-STStatus -Results $result -Context $context
        $failed = @($result | Where-Object { $_.Status -in @('Error','Conflict','ManualRestore') }).Count
        if ($Mode -ne 'Audit' -and -not $preview) {
            $dir = Split-Path -Parent ([IO.Path]::GetFullPath($StatePath))
            [IO.Directory]::CreateDirectory($dir) | Out-Null
            $log = Join-Path $dir ('results-' + [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss-fffffff') + '.json')
            [IO.File]::WriteAllText($log, (ConvertTo-Json -InputObject $result -Depth 5), (New-Object Text.UTF8Encoding($false)))
            Write-Host "Backup: $StatePath"
            Write-Host "Results: $log"
            if ($Mode -eq 'Apply') { Write-Host 'Restart apps and sign out/in for environment opt-outs. Restart Windows for component changes; no restart is performed automatically.' }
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
    if($Mode -eq 'Menu' -and $WhatIfPreference){$Mode='Apply'}
    if($Mode -eq 'Backup' -and -not $PSBoundParameters.ContainsKey('StatePath')){$StatePath=New-STSnapshotPath $StatePath}
    $runOptions = @{ Mode=$Mode; DisableMDM=$DisableMDM; StatePath=$StatePath; WhatIf=[bool]$WhatIfPreference;NoAnimation=$NoAnimation;AdvancedOptions=$AdvancedOptions }
    if ($PSBoundParameters.ContainsKey('Confirm')) { $runOptions.Confirm = $PSBoundParameters['Confirm'] }
    try {
        exit (Start-STEntry -Path $PSCommandPath -Options $runOptions -Elevated:$Elevated)
    }
    catch { Write-Error $_ -ErrorAction Continue; exit 1 }
}
