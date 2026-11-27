# Источники и область изменений

Проверено 2026-11-27. Сторонние страницы использованы для отбора кандидатов; текст их объяснений не копировался. Названия политик и назначение служб сверены с первичными источниками.

## Win11Debloat

Основа перечня подходящих параметров и восьми заданий: Raphire/Win11Debloat, коммит `3d8feefbbc672d55af4b84c8681a1996538e04e2`, MIT.

- [Disable_Telemetry.reg](https://github.com/Raphire/Win11Debloat/blob/3d8feefbbc672d55af4b84c8681a1996538e04e2/Regfiles/Disable_Telemetry.reg)
- [Telemetry-ScheduledTasks.ps1](https://github.com/Raphire/Win11Debloat/blob/3d8feefbbc672d55af4b84c8681a1996538e04e2/Scripts/Features/Telemetry-ScheduledTasks.ps1)
- [Лицензия](https://github.com/Raphire/Win11Debloat/blob/3d8feefbbc672d55af4b84c8681a1996538e04e2/LICENSE)

Отключение отправки образцов Defender, защиты и отслеживания запусков из этого файла не переносилось. В 1.1 по дополнительному запросу автора расширен явный перечень функциональных служб; это не приписывается Win11Debloat и не объявляется доказательством, что все эти службы передают телеметрию.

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

## Дополнения 1.1: службы

Основной источник назначения служб — [Microsoft IoT services](https://learn.microsoft.com/en-us/windows/iot/iot-enterprise/optimize/services) и [описания служб Microsoft Server](https://learn.microsoft.com/en-us/windows-server/security/windows-services/security-guidelines-for-disabling-system-services-in-windows-server). Вывод о необходимости отключения — выбор автора, а не универсальная рекомендация Microsoft. DPS/Wdi отвечают за устранение неисправностей; смарт-карты, MDM, карты и Xbox Live — за соответствующие функции.

XboxGipSvc сохраняется для аксессуаров; XblAuthManager/XblGameSave/XboxNetApiSvc отключаются с последствиями для входа, облачных сохранений и сетевой игры. Удаление пакетов Xbox в [Win11Debloat Apps.json](https://github.com/Raphire/Win11Debloat/blob/master/Config/Apps.json) не означает, что службы аксессуаров или запуска игр безопасно отключать на любом ПК. Форумные утверждения без подтверждения не служат основанием назвать службу телеметрией.

Modern TextInputManagementService сохраняется. Microsoft [объяснила переименование TabletInputService](https://blogs.windows.com/windows-insider/2021/10/04/announcing-windows-11-insider-preview-build-22471/) расширением назначения службы. Отключение старой TabletInputService выполняется только при её наличии; это тоже потеря функции, не блокировка доказанного канала передачи данных.

## Дополнения 1.1: AI и браузерная диагностика

| Продукт | Первичные источники и используемые значения |
| --- | --- |
| Brave | [Brave Group Policy](https://support.brave.app/hc/nl/articles/360039248271-Group-Policy): BraveAIChatEnabled, BraveP3AEnabled, BraveStatsPingEnabled — 0; путь HKLM\SOFTWARE\Policies\BraveSoftware\Brave |
| Chrome | [Исходные определения политик Chromium](https://github.com/chromium/chromium/tree/main/components/policy/resources/templates/policy_definitions/GenerativeAI): GeminiSettings, GeminiActOnWebSettings, AIModeSettings, ThirdPartyAiChatSettings, ChromeSuggestionsSettings и GenAILocalFoundationalModelSettings — 1; HelpMeWriteSettings, CreateThemesSettings, TabOrganizerSettings, HistorySearchSettings, DevToolsGenAiSettings, TabCompareSettings, AutofillPredictionSettings, TryOnYouSettings — 2 |
| Chrome, метрики | [MetricsReportingEnabled](https://chromeenterprise.google/policies/#MetricsReportingEnabled) — 0. Область применения и приоритет зависят от управления браузером |
| Chrome, ограничение | [GenAiDefaultSettings.yaml](https://github.com/chromium/chromium/blob/main/components/policy/resources/templates/policy_definitions/GenerativeAI/GenAiDefaultSettings.yaml) содержит cloud_only=true. Не используется как универсальный реестровый выключатель. GenAIInlineImage/PhotoEditing и ChromeOS-политики не добавлялись без подтверждённой поддержки Windows |
| Firefox | [GenerativeAI](https://firefox-admin-docs.mozilla.org/reference/policies/generativeai/), [AIControls](https://firefox-admin-docs.mozilla.org/reference/policies/aicontrols/). Для AIControls используются документированные REG_SZ Value=blocked и DWORD Locked=1 для Default и семи явно перечисленных функций; отдельные overrides не оставляются включёнными |
| Firefox, метрики | [DisableTelemetry](https://firefox-admin-docs.mozilla.org/reference/policies/disabletelemetry/), [DisableFirefoxStudies](https://firefox-admin-docs.mozilla.org/reference/policies/disablefirefoxstudies/) — 1 |
| Edge | [HubsSidebarEnabled](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/hubssidebarenabled), [Microsoft365CopilotChatIconEnabled](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/microsoft365copilotchaticonenabled), [CopilotPageContext](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/copilotpagecontext), [EdgeEntraCopilotPageContext](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/edgeentracopilotpagecontext), [CopilotNewTabPageEnabled](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/copilotnewtabpageenabled), [AllowBrowsingWithCopilot](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/allowbrowsingwithcopilot), [AIGenThemesEnabled](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/aigenthemesenabled) — 0 |
| Edge, локальная модель | [GenAILocalFoundationalModelSettings](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/genailocalfoundationalmodelsettings) — 1. Может удалять скачанную модель; это не отключение обновлений безопасности браузера |
| Windows AI / Paint | [WindowsAI CSP](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-windowsai): DisableAIDataAnalysis, DisableClickToDo и TurnOffWindowsCopilot — 1. Paint DisableCocreator/DisableGenerativeFill/DisableImageCreator — 1 в HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint |
| Notepad | [Manage Notepad](https://learn.microsoft.com/en-us/windows/client-management/manage-notepad): HKLM\SOFTWARE\Policies\WindowsNotepad, DisableAIFeatures=1; Notepad 11.2503.16.0+ |

AIControls поддерживается с Firefox 149.0.2 / ESR 153. Старые GenerativeAI и отдельные устаревшие Chrome/Edge-политики оставлены для соответствующих версий; не выдаются за работающие на любой новой версии. TurnOffWindowsCopilot не относится к новому самостоятельному Copilot app. DisableClickToDo по текущей документации имеет ограничения доступности, включая Insider. Нулевой трафик всех программ, блокировка AI на сайтах и анонимность не заявляются.

DisableAIDataAnalysis может удалить снимки Recall; блокировка локальных моделей также может удалить их скачанные файлы. Restore возвращает настройки и типы значений, но не эти данные. Операции с защитой, ACL, hosts, общими firewall-адресами и файлами браузерных профилей не добавлялись.
