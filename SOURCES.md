# Источники

## Телеметрия и отчётность

- [Диагностические данные Windows](https://learn.microsoft.com/en-us/windows/privacy/configure-windows-diagnostic-data-in-your-organization): уровни сбора и ограничения редакций.
- [Windows Error Reporting](https://learn.microsoft.com/en-us/windows/win32/wer/windows-error-reporting): отчёты о сбоях.
- [Соединения компонентов Windows](https://learn.microsoft.com/en-us/windows/privacy/manage-connections-from-windows-operating-system-components-to-microsoft-services): диагностика, обратная связь и связанные подключения.
- [AppPrivacy](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-privacy): доступ к диагностическим сведениям и связанные ограничения.
- [TextInput: AllowLinguisticDataCollection](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-textinput#allowlinguisticdatacollection).
- [Политики Chrome](https://chromeenterprise.google/policies/): MetricsReportingEnabled и UrlKeyedAnonymizedDataCollectionEnabled.
- [Политики Edge](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies): DiagnosticData и PersonalizationReportingEnabled.
- [Политики Brave](https://support.brave.com/hc/en-us/articles/360039248271-Group-Policy): P3A и Stats Ping.
- [Политики Firefox](https://mozilla.github.io/policy-templates/): DisableTelemetry, DisableFirefoxStudies и DisableDefaultBrowserAgent.
- [Office: диагностические данные](https://learn.microsoft.com/en-us/microsoft-365-apps/privacy/manage-diagnostic-data).
- [VS Code: телеметрия](https://code.visualstudio.com/docs/configure/telemetry), [.NET SDK: телеметрия](https://learn.microsoft.com/en-us/dotnet/core/tools/telemetry), [PowerShell: телеметрия](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_telemetry).

## Происхождение каталога

[Win11Debloat Disable_Telemetry.reg](https://github.com/Raphire/Win11Debloat/blob/3d8feefbbc672d55af4b84c8681a1996538e04e2/Regfiles/Disable_Telemetry.reg) и [задания](https://github.com/Raphire/Win11Debloat/blob/3d8feefbbc672d55af4b84c8681a1996538e04e2/Scripts/Features/Telemetry-ScheduledTasks.ps1) использовались для отбора исходных настроек. Сохранена MIT-лицензия. WinUtil, privacy.sexy и Win 10 Tweaker использовались как дополнительные перечни кандидатов, а не доказательство назначения каждой службы.

## Граница с BloatBEGONE

[Microsoft: службы](https://learn.microsoft.com/en-us/windows/iot/iot-enterprise/optimize/services), [Microsoft: Recall](https://learn.microsoft.com/en-us/windows/client-management/manage-recall). Нефункциональность или локальная обработка не равны отправке телеметрии. Отключения обычных функций перенесены в BloatBEGONE. Для истории прежних источников сохранён [каталог опубликованной версии 1.4.2](https://github.com/glassprincess/STOPtelemetry/blob/9e49f0db8f15f67b2c3cdb060f90a78bd086f80b/SOURCES.md).
