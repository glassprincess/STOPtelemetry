# Источники и область изменений

Проверено 2026-11-28. Сторонние страницы использованы для отбора кандидатов; текст их объяснений не копировался. Названия политик и назначение служб сверены с первичными источниками.

## Win11Debloat

Основа перечня подходящих параметров и восьми заданий: Raphire/Win11Debloat, коммит `3d8feefbbc672d55af4b84c8681a1996538e04e2`, MIT.

- [Disable_Telemetry.reg](https://github.com/Raphire/Win11Debloat/blob/3d8feefbbc672d55af4b84c8681a1996538e04e2/Regfiles/Disable_Telemetry.reg)
- [Telemetry-ScheduledTasks.ps1](https://github.com/Raphire/Win11Debloat/blob/3d8feefbbc672d55af4b84c8681a1996538e04e2/Scripts/Features/Telemetry-ScheduledTasks.ps1)
- [Лицензия](https://github.com/Raphire/Win11Debloat/blob/3d8feefbbc672d55af4b84c8681a1996538e04e2/LICENSE)

Отключение отправки образцов Defender, защиты и отслеживания запусков из этого файла не переносилось. Версия 1.1 также отключает функциональные службы; их назначение перечислено ниже.

## Win 10 Tweaker

- [Конфиденциальность](https://win10tweaker.ru/twikinarium/confidentiality)
- [Система](https://win10tweaker.ru/twikinarium/system)
- [Оптимизация](https://win10tweaker.ru/twikinarium/optimization)
- [Службы](https://win10tweaker.ru/twikinarium/services)
- [SysMain](https://win10tweaker.ru/twikinarium/services/sysmain-superfetch)

Проверены предлагаемые операции. Включены подходящие политики телеметрии приложений; SysMain включён в каталог отключений. Изменения Bluetooth advertising, зоны происхождения файлов, антивируса, UAC, журналов, IPv6, синхронизации, сжатия системы и удаления драйверов не перенесены.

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

Основной источник назначения служб — [Microsoft IoT services](https://learn.microsoft.com/en-us/windows/iot/iot-enterprise/optimize/services) и [описания служб Microsoft Server](https://learn.microsoft.com/en-us/windows-server/security/windows-services/security-guidelines-for-disabling-system-services-in-windows-server). Рекомендации для IoT/Server не означают, что отключение безопасно для любого домашнего ПК. DPS/Wdi отвечают за устранение неисправностей; смарт-карты, MDM, карты и Xbox Live — за соответствующие функции.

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


## Дополнения 1.4: Normal и Advanced

[PRIVACY.md](PRIVACY.md) объясняет назначение каждого отключения и последствия. Назначение службы не доказывает отправку данных: функциональные службы не объявляются телеметрическими без подтверждения.

| Пункт | Значения и первичный источник |
| --- | --- |
| Данные ввода | [TextInput](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-textinput#allowlinguisticdatacollection), HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\TextInput, AllowLinguisticDataCollection=0 |
| Буфер обмена | [Privacy](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-privacy#allowcrossdeviceclipboard), HKLM\SOFTWARE\Policies\Microsoft\Windows\System, AllowCrossDeviceClipboard=0 |
| Доступ к диагностике приложений | [LetAppsGetDiagnosticInfo](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-privacy#letappsgetdiagnosticinfo)=2; индивидуальные исключения сохраняются и отмечаются Conditional |
| Firefox agent | [DisableDefaultBrowserAgent](https://firefox-admin-docs.mozilla.org/reference/policies/disabledefaultbrowseragent/)=1 |
| Chrome URL metrics | [Chromium YAML](https://github.com/chromium/chromium/blob/main/components/policy/resources/templates/policy_definitions/Miscellaneous/UrlKeyedAnonymizedDataCollectionEnabled.yaml), UrlKeyedAnonymizedDataCollectionEnabled=0, Chrome 69+ |
| Облачная орфография | [Chromium SpellCheckServiceEnabled](https://github.com/chromium/chromium/blob/main/components/policy/resources/templates/policy_definitions/Miscellaneous/SpellCheckServiceEnabled.yaml)=0; [Edge MicrosoftEditorProofingEnabled](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/MicrosoftEditorProofingEnabled)=0, Edge 105+, ограничение личных MSA-профилей |
| MSRT | [Управление соединениями](https://learn.microsoft.com/en-us/windows/privacy/manage-connections-from-windows-operating-system-components-to-microsoft-services): HKLM\Software\Policies\Microsoft\MRT, DontReportInfectionInformation=1 |
| PowerShell | [about_Telemetry](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_telemetry#disable-telemetry), POWERSHELL_TELEMETRY_OPTOUT=1 в машинном окружении и окружении текущего пользователя; нужна новая сессия входа |
| Advanced/Search | [Search CSP](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-search): AllowCloudSearch=0, DisableWebSearch=1, ConnectedSearchUseWeb=0. Веб-политики ограничены редакциями; [DisableSearchBoxSuggestions](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-admx-windowsexplorer#disablesearchboxsuggestions)=1 документирован для локальной истории Проводника |
| Advanced/SearchSuggestions | [Firefox SearchSuggestEnabled](https://firefox-admin-docs.mozilla.org/reference/policies/searchsuggestenabled/)=0, [FirefoxSuggest](https://firefox-admin-docs.mozilla.org/reference/policies/firefoxsuggest/) отключён/Locked=1; OnlineEnabled с Firefox 146, ImproveSuggest оставлен для старых версий. [Edge SearchSuggestEnabled](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/SearchSuggestEnabled)=0 с ограничением MSA-профиля. Для Chrome/Brave тот же Chromium policy key; принятие проверяется в policy page |
| Advanced/EdgeBackground | [BackgroundModeEnabled](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/BackgroundModeEnabled)=0, [StartupBoostEnabled](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/StartupBoostEnabled)=0 |
| Advanced/Copilot | [Manage Windows Copilot](https://learn.microsoft.com/en-us/windows/client-management/manage-windows-copilot): Get-AppxPackage -Name Microsoft.Copilot и Remove-AppxPackage только для текущего аккаунта. Не используется ограниченная RemoveMicrosoftCopilotApp как универсальная политика. AppLocker не настраивается |
| Advanced/Recall | [AllowRecallEnablement](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-windowsai#allowrecallenablement)=0, Windows 11 24H2 KB5055627+, build 26100.3915; Pro/Enterprise/Education; удаляет компонент и снимки |
| Advanced/Office | [Privacy controls](https://learn.microsoft.com/en-us/microsoft-365-apps/privacy/manage-privacy-controls): HKCU\Software\Policies\Microsoft\office\common\clienttelemetry, SendTelemetry=3; office\16.0\common\privacy, UserContentDisabled/DownloadContentDisabled/ControllerConnectedServicesEnabled/DisconnectedState=2 |
| Advanced/Developer | [VS Code policies](https://code.visualstudio.com/docs/enterprise/policies), HKLM\Software\Policies\Microsoft\VSCode, TelemetryLevel=off (REG_SZ), VS Code 1.99+ ([исходное определение политики](https://github.com/microsoft/vscode/blob/main/src/vs/platform/telemetry/common/telemetryService.ts)); [VS Code telemetry](https://code.visualstudio.com/docs/enterprise/telemetry), [.NET SDK](https://learn.microsoft.com/en-us/dotnet/core/tools/telemetry): DOTNET_CLI_TELEMETRY_OPTOUT=1 |

Известные несовместимости пропускаются при Apply. Проверка минимальной версии не доказывает поддержку всех лицензий, каналов и аккаунтов. Unknown означает отсутствие достоверной проверки поддержки; Conditional указывает известное ограничение. Встроенные браузерные страницы политик и сетевые замеры не подменяются чтением реестра. Наличие обновления после проверки не делает неизвестную политику подтверждённой.

Форумы использовались для поиска кандидатов и ограничений: [инструменты Windows](https://discuss.privacyguides.net/t/best-tool-to-disable-telemetry-on-win11/18516), [настройка Windows](https://discuss.privacyguides.net/t/instructions-on-hardening-windows-what-i-have-learnt-so-far/16102), [ограничения DNS-фильтрации](https://discuss.privacyguides.net/t/nextdns-to-block-tracking/15037). Форумные сообщения не заменяют документацию производителя.
