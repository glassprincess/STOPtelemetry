# Источники и область изменений

Проверено 2026-11-27. Сторонние страницы использованы для отбора кандидатов; текст их объяснений не копировался. Названия политик и назначение служб сверены с первичными источниками.

## Win11Debloat

Основа перечня подходящих параметров и восьми заданий: Raphire/Win11Debloat, коммит `3d8feefbbc672d55af4b84c8681a1996538e04e2`, MIT.

- [Disable_Telemetry.reg](https://github.com/Raphire/Win11Debloat/blob/3d8feefbbc672d55af4b84c8681a1996538e04e2/Regfiles/Disable_Telemetry.reg)
- [Telemetry-ScheduledTasks.ps1](https://github.com/Raphire/Win11Debloat/blob/3d8feefbbc672d55af4b84c8681a1996538e04e2/Scripts/Features/Telemetry-ScheduledTasks.ps1)
- [Лицензия](https://github.com/Raphire/Win11Debloat/blob/3d8feefbbc672d55af4b84c8681a1996538e04e2/LICENSE)

Отключение онлайн-речи, персонализации ввода, отслеживания запусков и отправки образцов Defender из этого файла не переносилось: последнее уточнение пользователя требует сохранить обычные функции и защиту.

## Win 10 Tweaker

- [Конфиденциальность](https://win10tweaker.ru/twikinarium/confidentiality)
- [Система](https://win10tweaker.ru/twikinarium/system)
- [Оптимизация](https://win10tweaker.ru/twikinarium/optimization)
- [Службы](https://win10tweaker.ru/twikinarium/services)
- [SysMain](https://win10tweaker.ru/twikinarium/services/sysmain-superfetch)

Проверены предлагаемые операции. Включены подходящие политики телеметрии приложений; SysMain отключается по прямому выбору автора. Изменения Bluetooth advertising, зоны происхождения файлов, антивируса, UAC, журналов, IPv6, синхронизации, сжатия системы и удаления драйверов не перенесены.

## Microsoft / производитель оборудования

| Область каталога | Документация |
| --- | --- |
| DiagTrack, WerSvc, dmwappushservice, DmEnrollmentSvc, SysMain; сохраняемые VDS, локальная диагностика и другие службы | [Службы Windows IoT Enterprise](https://learn.microsoft.com/en-us/windows/iot/iot-enterprise/optimize/services), [описания служб Windows Server](https://learn.microsoft.com/en-us/windows-server/security/windows-services/security-guidelines-for-disabling-system-services-in-windows-server). Рекомендации для Server/IoT не выдаются за обещание безопасного отключения любой клиентской функции |
| SysMain при высокой дисковой нагрузке | [MSI FAQ 00740](https://storage-asset.msi.com/global/picture/faq/10018337%402022-0418-0309-577256%40faq_00740_en.pdf). Это сценарий устранения проблемы, а не доказательство универсального ускорения |
| AllowTelemetry, ограничения диагностики/дампов, CEIP, задания обратной связи и диагностики | [Управление диагностическими данными](https://learn.microsoft.com/en-us/windows/privacy/configure-windows-diagnostic-data-in-your-organization), [System CSP](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-system), [управление соединениями компонентов](https://learn.microsoft.com/en-us/windows/privacy/manage-connections-from-windows-operating-system-components-to-microsoft-services) |
| WER Disabled | [Политики Windows Error Reporting](https://learn.microsoft.com/en-us/windows/win32/wer/wer-settings) |
| AppCompat AITEnable, DisableInventory; сохранение DisableEngine/DisablePCA/DisableUAR | [ADMX_AppCompat](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-admx-appcompat) |
| PublishUserActivities, UploadUserActivities; рекламный ID | [Privacy CSP](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-privacy) |
| DisableTailoredExperiencesWithDiagnosticData (HKCU), DoNotShowFeedbackNotifications | [Experience CSP](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-experience) |
| Edge PersonalizationReportingEnabled | [Политика персонализации](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-browser-policies/personalizationreportingenabled) |
| Edge DiagnosticData | [Политика диагностики](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-browser-policies/diagnosticdata). На Windows поддерживается с Edge 122 |
| Сохранение Bluetooth/AllowAdvertising | [Bluetooth CSP](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-bluetooth#allowadvertising): Bluetooth LE advertising, не реклама в меню Windows |
| Сохранение SaveZoneInformation | [Attachment Manager](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-admx-attachmentmanager): сведения о зоне происхождения вложений для оценки риска |

Каталог содержит 12 точных имён заданий. Восемь взяты из проверенного списка Win11Debloat; дополнительные — legacy CEIP KernelCeipTask, Siuf/DmClient, Siuf/DmClientOnScenarioDownload, WER/QueueReporting. Наличие зависит от версии Windows; отсутствующие задания не создаются. Описания установленных заданий можно проверить самостоятельно в Планировщике перед применением `-WhatIf`.

Отдельные политики не поддерживаются некоторыми сборками/редакциями или могут быть переопределены централизованным управлением. Статус Changed подтверждает локальную запись и проверку значения; отсутствие сетевой передачи требует отдельного измерения трафика.
