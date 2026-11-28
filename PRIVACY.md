# Что отключает STOPtelemetry и зачем

В этом файле объяснены службы, задания, политики и дополнительные функции из каталога скрипта. Точные пути и значения находятся в [STOPtelemetry.ps1](STOPtelemetry.ps1), первичные источники — в [SOURCES.md](SOURCES.md).

Отключать сбор данных имеет смысл, когда данные не нужны для выбранной функции, а отправлять сведения об использовании компьютера не хочется. Для облачных функций выбор другой: отказаться от самой функции, чтобы не передавать данные, необходимые для её работы.

Не все отключаемые службы собирают телеметрию. SysMain, факс и смарт-карты включены в профиль как отключаемые функции. Их нельзя обоснованно назвать нарушением личной жизни только потому, что они работают в фоне. На компьютере, где эти функции нужны, их отключение мешает работе.

## Как выбирать профиль

`Normal` применяет базовый каталог. `[ADVANCED]` сначала задаёт семь отдельных вопросов и затем применяет базовый каталог вместе с выбранными дополнениями. Enter означает «да», Backspace — «нет», Esc отменяет весь запуск до начала изменений. Пропущенный Advanced-пункт сохраняет текущее состояние; повторный запуск Normal не отменяет ранее выбранные Advanced-настройки.

Уже заданные значения пропускаются. Отсутствующие службы и задания не создаются. Для политик с известной несовместимостью скрипт показывает `Unsupported` и пропускает запись. Для браузеров проверяются стандартные и зарегистрированные пути установки. Портативная или необычно установленная программа может не определиться.

## Службы базового профиля

### Сбор диагностики и отчёты

| Служба | Назначение и причина отключения | Последствия |
| --- | --- | --- |
| `DiagTrack` | Компонент Connected User Experiences and Telemetry обрабатывает диагностические события Windows. Отключение уменьшает работу этого канала сбора. | Часть диагностики Windows становится недоступна; другие программы и облачные службы сохраняют собственные каналы передачи. |
| `WerSvc` | Windows Error Reporting обрабатывает отчёты о сбоях. Отчёты и дампы могут раскрывать состояние программы в момент ошибки. | Автоматическая отправка отчётов и поиск решений по ним ограничиваются. Отчётность, встроенная в сторонние приложения, остаётся отдельной. |

Microsoft описывает категории диагностических данных: использование программ, производительность, установку ПО, конфигурацию, а для optional-уровня — также отдельные категории истории просмотра и ввода. Набор зависит от настроек и события; это не утверждение, что каждый отчёт содержит всё перечисленное. [Диагностические данные Windows](https://learn.microsoft.com/en-us/windows/privacy/optional-diagnostic-data), [Windows Error Reporting](https://learn.microsoft.com/en-us/windows/win32/wer/windows-error-reporting).

### Диагностика, управление и функции Windows

| Служба | Что делает | Зачем отключается и что теряется |
| --- | --- | --- |
| `DPS` | Организует обнаружение и устранение неполадок. | Отказ от автоматической диагностики; это не доказанный отдельный канал слежки. Средства устранения неполадок могут перестать работать. |
| `WdiServiceHost` | Выполняет часть диагностики в контексте LocalService. | Отключается вместе с диагностикой; возможна потеря её сценариев. |
| `WdiSystemHost` | Выполняет часть диагностики в контексте LocalSystem. | То же ограничение для системных диагностических сценариев. |
| `SysMain` | Оптимизирует запуск и использование приложений. | Отключает предварительную работу с данными приложений. Выигрыш зависит от нагрузки; запуск программ может замедлиться. Доказанного универсального privacy-эффекта нет. |
| `RemoteRegistry` | Даёт удалённый доступ к реестру при соответствующих правах. | Убирает ненужный способ администрирования; штатные удалённые инструменты могут потерять доступ. |
| `Fax` | Обслуживает факсимильную связь. | Отключается, если факс не используется. Это потеря функции, а не подтверждённая блокировка телеметрии. |
| `TabletInputService` | Старый сенсорный и рукописный ввод. | Старые способы ввода могут перестать работать. Современная `TextInputManagementService` сохраняется. |
| `MapsBroker` | Обслуживает загруженные карты. | Офлайн-карты могут стать недоступны. |
| `lfsvc` | Предоставляет геолокацию приложениям. | Уменьшает использование системного определения местоположения; ломает зависящие от него функции. IP-геолокация сайтов остаётся возможна. |
| `RetailDemo` | Обслуживает магазинный демонстрационный режим. | Для обычного домашнего ПК демонстрационный режим обычно не нужен. |
| `wisvc` | Обслуживает Windows Insider. | Ограничивает участие в предварительных сборках. Обычные обновления скрипт не отключает. |

Назначение служб сверено с [Microsoft IoT](https://learn.microsoft.com/en-us/windows/iot/iot-enterprise/optimize/services) и [Microsoft Server](https://learn.microsoft.com/en-us/windows-server/security/windows-services/security-guidelines-for-disabling-system-services-in-windows-server). Рекомендации для специализированного устройства или сервера не означают, что отключение безопасно для любого домашнего ПК.

### Смарт-карты, MDM и Xbox

| Служба | Что делает | Зачем отключается и что теряется |
| --- | --- | --- |
| `SCardSvr` | Обслуживает считыватели и работу со смарт-картами. | Убирает неиспользуемую функцию; вход и операции со смарт-картами могут перестать работать. |
| `ScDeviceEnum` | Перечисляет устройства смарт-карт. | Ограничивает обнаружение и использование этих устройств. |
| `SCPolicySvc` | Применяет действия при извлечении смарт-карты. | Настроенная блокировка или выход по извлечению карты могут не выполняться. |
| `dmwappushservice` | Маршрутизирует push-сообщения управления устройством. | Отключает этот механизм MDM; может нарушить управление рабочим или учебным ПК. |
| `DmEnrollmentSvc` | Обслуживает регистрацию в управлении устройствами. | Отключается только с `-DisableMDM`. Новая регистрация может перестать работать; существующее подключение этим не удаляется. |
| `XblAuthManager` | Обслуживает аутентификацию Xbox Live. | Может перестать работать вход в Xbox Live. |
| `XblGameSave` | Обслуживает сохранения Xbox Live. | Возможна потеря синхронизации облачных сохранений. |
| `XboxNetApiSvc` | Поддерживает сетевые функции Xbox Live. | Возможны проблемы сетевой игры и связанных функций. |

У смарт-карт нет подтверждённого privacy-основания для обязательного отключения. MDM нужен для управления устройством, Xbox Live — для онлайн-сервисов; отказ от этих функций осмыслен только при отказе от их использования. Службы аксессуаров `XboxGipSvc` и запуска игр `GamingServices` сохраняются. [Описания Microsoft](https://learn.microsoft.com/en-us/windows-server/security/windows-services/security-guidelines-for-disabling-system-services-in-windows-server).

## Задания планировщика

Все пути ниже начинаются с `\Microsoft\Windows\`. Скрипт выключает только существующие задания с точными именами.

| Задания | Назначение и причина отключения |
| --- | --- |
| `Application Experience\Microsoft Compatibility Appraiser`, `Microsoft Compatibility Appraiser Exp`, `ProgramDataUpdater`, `StartupAppTask` | Оценка совместимости и сведения о приложениях/их запуске. Отключение ограничивает соответствующий сбор и обработку; может уменьшить доступность оценок совместимости. |
| `Customer Experience Improvement Program\Consolidator`, `UsbCeip`, `KernelCeipTask` | Сценарии программы улучшения качества. Отказ от участия в сборе диагностических сведений. |
| `DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector` | Сбор диагностических сведений о дисках. Это не отключение дискового драйвера или Virtual Disk. |
| `Autochk\Proxy` | Задание из каталога диагностического сбора. Отключение задания не удаляет `autochk.exe` и не является отключением всех проверок диска. |
| `Feedback\Siuf\DmClient`, `DmClientOnScenarioDownload` | Сценарии обратной связи Windows. Убираются соответствующие фоновые задания и запросы обратной связи. |
| `Windows Error Reporting\QueueReporting` | Обработка очереди отчётов WER. Дополняет отключение службы и политики отчётности. |

Перечень и происхождение заданий: [SOURCES.md](SOURCES.md#win11debloat). Имена и наличие меняются между сборками; неизвестные задания по маске не отключаются.

## Политики Normal

### Диагностика, история действий и реклама

| Настройки | Что ограничивают и зачем |
| --- | --- |
| `AllowTelemetry=0` в двух ветках DataCollection | Запрашивает минимальный уровень диагностики. Уровень «выключено» официально поддерживают Enterprise/Education/Server; на Pro/Home запись нуля не подтверждает отключение. Скрипт показывает несовместимость и пропускает такую запись. |
| `LimitDiagnosticLogCollection=1`, `LimitDumpCollection=1` | Ограничивают дополнительный сбор логов и дампов. Чем меньше подробностей о сбое передаётся, тем меньше контекста работы попадает в диагностику. |
| `CEIPEnable=0` | Отключает участие в программе улучшения качества Windows. |
| WER `Disabled=1` | Запрещает отчётность WER политикой, дополняя отключённые службу и задание. |
| AppCompat `AITEnable=0`, `DisableInventory=1` | Ограничивают Application Impact Telemetry и инвентаризацию приложений. Движок совместимости целиком не отключается. |
| `PublishUserActivities=0`, `UploadUserActivities=0` | Ограничивают публикацию и загрузку истории действий. Не удаляют все локальные журналы и истории приложений. |
| `DisabledByGroupPolicy=1`, AdvertisingInfo `Enabled=0` | Отключают рекламный идентификатор Windows. Cookies, аккаунты и fingerprinting сайтов этим не блокируются. |
| `DisableTailoredExperiencesWithDiagnosticData=1`, `TailoredExperiencesWithDiagnosticDataEnabled=0` | Запрещают персонализацию предложений на основе диагностических данных. |
| `DoNotShowFeedbackNotifications=1`, `NumberOfSIUFInPeriod=0`, удаление `PeriodInNanoSeconds` | Ограничивают запросы обратной связи; сами по себе не отключают всю диагностику. |

Источники и границы поддержки: [управление диагностикой](https://learn.microsoft.com/en-us/windows/privacy/configure-windows-diagnostic-data-in-your-organization), [System CSP](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-system), [AppCompat CSP](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-admx-appcompat), [Privacy CSP](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-privacy), [Experience CSP](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-experience).

### Дополнительные ограничения сбора данных

| Настройка | Что делает | Последствия и границы |
| --- | --- | --- |
| `AllowLinguisticDataCollection=0` | Запрещает отправку рукописного и клавиатурного ввода для улучшения распознавания. | Не выключает современную службу ввода. Это ограничение конкретного механизма, не защита от произвольного стороннего приложения. |
| `AllowCrossDeviceClipboard=0` | Запрещает синхронизацию буфера обмена между устройствами. | Обычное локальное копирование сохраняется. |
| `LetAppsGetDiagnosticInfo=2` | Задаёт запрет доступа Windows-приложений к диагностике других приложений, включая имя пользователя. | Существующие индивидуальные исключения имеют значение: скрипт их сохраняет и показывает `Conditional`. |
| `DontReportInfectionInformation=1` | Отключает диагностическую отчётность MSRT. | Defender, сигнатуры и обновления сохраняются. |
| `POWERSHELL_TELEMETRY_OPTOUT=1` | Отключает собственную телеметрию PowerShell 7 в новых процессах, наследующих переменную. | Требует обновления окружения: выйди из аккаунта и войди снова. Уже отправленные события не удаляются. |

Источники: [TextInput](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-textinput#allowlinguisticdatacollection), [Clipboard](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-privacy#allowcrossdeviceclipboard), [доступ к диагностике приложений](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-privacy#letappsgetdiagnosticinfo), [MSRT](https://learn.microsoft.com/en-us/windows/privacy/manage-connections-from-windows-operating-system-components-to-microsoft-services), [PowerShell](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_telemetry#disable-telemetry).

### Браузеры

| Браузер и настройки | Что ограничивается |
| --- | --- |
| Brave: `BraveP3AEnabled=0`, `BraveStatsPingEnabled=0` | Аналитика P3A и статистические обращения Brave. Причина отключения — отказ от сбора статистики использования; это не отключение всех соединений браузера. |
| Chrome: `MetricsReportingEnabled=0`, `UrlKeyedAnonymizedDataCollectionEnabled=0` | Метрики и отдельный механизм передачи посещённых URL Google. |
| Chrome: `SpellCheckServiceEnabled=0` | Облачная проверка орфографии; локальный словарь остаётся доступен. |
| Firefox: `DisableTelemetry=1`, `DisableFirefoxStudies=1`, `DisableDefaultBrowserAgent=1` | Телеметрия, исследования и отдельный Windows-агент, отправляющий сведения о браузере по умолчанию. |
| Edge: `PersonalizationReportingEnabled=0`, `DiagnosticData=0` | Персонализация и диагностика Edge в пределах поддержки этих политик. |
| Edge: `MicrosoftEditorProofingEnabled=0` | Облачная проверка текста Microsoft Editor заменяется локальной. Политика не применяется к профилю с личным Microsoft-аккаунтом; такой случай отмечается как условная поддержка. |

Облачная проверка текста и передача URL могут затрагивать содержимое работы и интересы пользователя. Отказ от этих механизмов уменьшает передачу данных для соответствующих функций; поиск, авторизация и посещение сайтов продолжают создавать сетевые обращения. Источники: [Brave](https://support.brave.app/hc/nl/articles/360039248271-Group-Policy), [политики Chromium](https://github.com/chromium/chromium/tree/main/components/policy/resources/templates/policy_definitions), [Firefox Default Browser Agent](https://firefox-admin-docs.mozilla.org/reference/policies/disabledefaultbrowseragent/), [Microsoft Editor](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/MicrosoftEditorProofingEnabled). Версионные ограничения остальных политик перечислены в [SOURCES.md](SOURCES.md).

### AI-функции

| Область | Настройки и смысл |
| --- | --- |
| Brave | `BraveAIChatEnabled=0`: отключение встроенного Leo/AI-чата. |
| Chrome | `GeminiSettings`, `GeminiActOnWebSettings`, `AIModeSettings`, `ThirdPartyAiChatSettings`, `ChromeSuggestionsSettings`, `GenAILocalFoundationalModelSettings` — `1`; `HelpMeWriteSettings`, `CreateThemesSettings`, `TabOrganizerSettings`, `HistorySearchSettings`, `DevToolsGenAiSettings`, `TabCompareSettings`, `AutofillPredictionSettings`, `TryOnYouSettings` — `2`. Значение отключения зависит от конкретной политики. |
| Firefox | Старый `GenerativeAI` выключается и блокируется. `AIControls`: `Default`, `Translations`, `PDFAltText`, `SmartTabGroups`, `LinkPreviewKeyPoints`, `SidebarChatbot`, `SmartWindow`, `SpeechRecognition` получают `Value=blocked`, `Locked=1`. |
| Edge | Отключаются поддерживаемые Copilot/sidebar-функции, использование контекста страницы, AI-темы и локальная модель. Точные восемь ключей находятся в каталоге. |
| Windows | `TurnOffWindowsCopilot=1` относится к старому Copilot; `DisableAIDataAnalysis=1` запрещает снимки Recall; `DisableClickToDo=1` относится к Click to Do с ограничениями поддержки. |
| Paint | `DisableCocreator=1`, `DisableGenerativeFill=1`, `DisableImageCreator=1`. |
| Notepad | `DisableAIFeatures=1`: отключение поддерживаемых AI-функций Блокнота. |

Причина отключения облачных AI-функций — отказ от передачи контекста для их обработки. Локальная модель сама по себе не доказывает отправку данных; её отключение означает отказ от функции и её фоновых компонентов. Блокировка модели может удалить её скачанные файлы. Отключение Recall может удалить снимки. Эти данные бэкап настроек не восстанавливает.

Поддержка зависит от версии приложения и Windows. Сайты с AI, сторонние программы и самостоятельное приложение Copilot не блокируются политиками других продуктов. [WindowsAI](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-windowsai), [Firefox AIControls](https://firefox-admin-docs.mozilla.org/reference/policies/aicontrols/), [Notepad](https://learn.microsoft.com/en-us/windows/client-management/manage-notepad), [версии и значения Chrome/Edge](SOURCES.md#дополнения-11-ai-и-браузерная-диагностика).

## Семь вопросов Advanced

| ID для CLI | Что применяется | Зачем и какие последствия |
| --- | --- | --- |
| `Search` | `AllowCloudSearch=0`, `DisableWebSearch=1`, `ConnectedSearchUseWeb=0`, `DisableSearchBoxSuggestions=1`. | Ограничить облачный/веб-поиск и сохранение поисковых запросов Проводника. Локальный поиск сохраняется. Основные веб-политики официально ограничены Enterprise/Education; на Home/Pro полного эффекта не обещается. |
| `SearchSuggestions` | `SearchSuggestEnabled=0` для Chrome, Brave, Edge, Firefox; Firefox Suggest `WebSuggestions`, `SponsoredSuggestions`, `OnlineEnabled`, legacy `ImproveSuggest` — `0`, `Locked=1`. | Не отправлять ввод ради подсказок. Подсказки поисковика пропадут; история и закладки остаются. Firefox Suggest зависит от версии/региона; Edge имеет ограничения для личных аккаунтов. |
| `EdgeBackground` | `BackgroundModeEnabled=0`, `StartupBoostEnabled=0`. | Ограничить работу Edge после закрытия окна и при входе в Windows. Фоновые приложения могут перестать работать, первый запуск — замедлиться. |
| `Copilot` | Удаляется только пакет `Microsoft.Copilot` текущего аккаунта через Windows PowerShell/Appx. | Отказ от самостоятельного AI-приложения. Локальные данные могут быть потеряны. Бэкап записывает факт установки, но не хранит пакет: Restore выдаст `ManualRestore` и предложит Microsoft Store. Не затрагиваются другие аккаунты и provisioning; повторная установка возможна. |
| `Recall` | `AllowRecallEnablement=0`. | На поддерживаемой системе удаляет компонент Recall и его снимки. Нужен перезапуск. Возврат политики не возвращает удалённые снимки. |
| `Office` | `SendTelemetry=3`; `UserContentDisabled`, `DownloadContentDisabled`, `ControllerConnectedServicesEnabled`, `DisconnectedState` — `2`. | Отказ от диагностики и подключённых возможностей Office. Пропадут отдельные функции анализа документов, перевода, онлайн-контента и надстроек. Лицензирование и необходимые служебные данные этим не исчезают. |
| `Developer` | VS Code `TelemetryLevel=off`; `DOTNET_CLI_TELEMETRY_OPTOUT=1`. | Отказ от диагностики/метрик разработки. Требуется перезапуск приложений и обновление окружения. Независимые механизмы расширений VS Code могут остаться. |

Источники: [Search](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-search), [SearchBoxSuggestions](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-admx-windowsexplorer#disablesearchboxsuggestions), [Firefox SearchSuggest](https://firefox-admin-docs.mozilla.org/reference/policies/searchsuggestenabled/), [Firefox Suggest](https://firefox-admin-docs.mozilla.org/reference/policies/firefoxsuggest/), [Edge background](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/BackgroundModeEnabled), [Startup Boost](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/StartupBoostEnabled), [самостоятельный Copilot](https://learn.microsoft.com/en-us/windows/client-management/manage-windows-copilot), [Recall](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-windowsai#allowrecallenablement), [Office](https://learn.microsoft.com/en-us/microsoft-365-apps/privacy/manage-privacy-controls), [VS Code](https://code.visualstudio.com/docs/enterprise/telemetry), [.NET](https://learn.microsoft.com/en-us/dotnet/core/tools/telemetry).

## Как понимать Check status

`[NORMAL]` и `[ADVANCED]` показываются отдельно. `Needed` в Advanced не означает ошибку базового профиля: дополнительную функцию могли сознательно оставить включённой.

| Поле или статус | Значение |
| --- | --- |
| `AlreadySet` | Локальное состояние совпадает с целевым значением. Это не проверка отсутствия сетевого трафика. |
| `Needed` | Целевое локальное значение ещё не задано. |
| `Unsupported` | Известна несовместимость с редакцией, сборкой или версией; Apply пропускает запись. |
| `NotInstalled` | Приложение не найдено по стандартным/зарегистрированным путям; Apply пропускает его политики. Это ограничение обнаружения, а не полный аудит всех файлов диска. |
| `Unknown` | Достоверной проверки поддержки нет. Apply может записать настройку, но статус не называет её действующей. |
| `Conditional` | Есть ограничения, например личный аккаунт Edge или индивидуальные разрешения приложений. |
| `MatchesLastApply` | Совпадает с наблюдавшимся состоянием после применения. |
| `AtOriginalState` | Настройка вернулась к исходному состоянию из baseline. Причину возврата скрипт не определяет. |
| `ChangedSinceApply` | Состояние отличается и от результата применения, и от исходного. Restore сохраняет неизвестные сторонние изменения как `Conflict`. |
| `MatchesSnapshot` / `ChangedSinceSnapshot` | Сравнение с ручным снимком, который сам ничего не применял. |
| `NoBaseline` / `BaselineUnavailable` | Нет сохранённой записи или бэкап не удалось прочитать. Текущее состояние всё равно проверяется. |
| `ManualRestore` | Нужен возврат приложения через Microsoft Store; настройки не выдаются за архив приложения. Код завершения — `1`. |

В JSON-отчёте поле `Verification=LocalValueOnly` означает проверку реестра. `LiveState` означает чтение состояния службы, задания или наличия пакета. Принятие браузерной политики проверяется в `chrome://policy`, `edge://policy`, `brave://policy`, `about:policies`. Корпоративные политики, аккаунт и версия могут менять результат.

## Границы защиты

STOPtelemetry не отключает Defender, Windows Update, SmartScreen, проверку сертификатов или журналы безопасности. Сокращение диагностики не заменяет защиту от вредоносных программ. Стороннее приложение с доступом к данным может отправлять их независимо от политик Windows; [разрешения Windows не охватывают все возможности desktop-приложений](https://support.microsoft.com/en-gb/windows/privacy/windows-desktop-apps-and-privacy).

Отсутствие известных соединений в коротком замере не доказывает отсутствие передачи вообще. Скрипт не обещает анонимность, нулевой трафик или защиту от всех способов идентификации. Уже загруженные в облако данные, cookies, аккаунты и файлы OneDrive требуют отдельного управления.

## Шаблон описания новой настройки

При расширении каталога для каждого пункта нужны: точное имя и путь; назначение функции; конкретные данные/соединения, которые ограничиваются; поддерживаемые версии и редакции; последствия отключения; способ проверки; что сохраняет и что не возвращает бэкап; ссылка на документацию производителя. Неподтверждённый сбор данных не должен становиться причиной категоричного «надо отключить».
