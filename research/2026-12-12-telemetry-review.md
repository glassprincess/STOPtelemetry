# Расширение STOPtelemetry: проверка каталога

Проверено 12 декабря 2026 года. Основа: приложенный «Расширенный справочник телеметрии и очистки хвостов Windows 10/11», текущие локальные каталоги STOPtelemetry/BloatBEGONE и первичные источники ниже.

Это исследование, а не новый профиль Apply. Рабочие отключения не добавлялись, настройки компьютера не менялись. Ранее сделанное локальное разделение проектов сохранено.

## Что имеет смысл добавлять следующим

Здесь перечислены каналы и настройки, а не обещание дополнительного процента конфиденциальности. Часть значений закрепляет уже действующий запрет или значение по умолчанию. Из количества строк нельзя вычислить процент устранённой телеметрии.

| ID | Кандидат | Проверенное управление | Куда и с какими условиями |
| --- | --- | --- | --- |
| T01 | Имя устройства в диагностике | `HKLM\Software\Policies\Microsoft\Windows\DataCollection\AllowDeviceNameInTelemetry=0` | STOPtelemetry. Windows 10 1809+, Pro/Enterprise/Education. По умолчанию уже запрещено; это закрепление состояния. В приложенном файле неверное имя `DisableDeviceNameInTelemetry`. [System CSP](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-system#allowdevicenameindiagnosticdata). |
| T02 | Дополнительные данные WER | `HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting\DontSendAdditionalData=1` | STOPtelemetry. Дополняет существующий запрет WER, отклоняя второй запрос данных. Это страховочный запрет, не независимый от WER канал. [ErrorReporting CSP](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-errorreporting#donotsendadditionaldata). |
| T03 | Edge: статистика сторонних поисковиков | `HKLM\SOFTWARE\Policies\Microsoft\Edge\Edge3PSerpTelemetryEnabled=0` | STOPtelemetry при Edge 120+. Отдельная SERP-телеметрия; политика применяется и к личным Microsoft-профилям. [Edge](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/edge3pserptelemetryenabled). |
| T04 | Edge: отправка пользовательского feedback | `HKLM\SOFTWARE\Policies\Microsoft\Edge\UserFeedbackAllowed=0` | Отдельный выбор. Запрещает вызов формы отправки feedback, а не весь фоновый сбор. Edge 77+, требуется перезапуск. [Edge](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/userfeedbackallowed). |
| T05 | WinGet: телеметрические ETW-события | `"telemetry":{"disable":true}` в пользовательском `settings.json` | STOPtelemetry. Нужен аккуратный редактор JSONC с бэкапом и сохранением остальных полей. Не отключать App Installer или Store. [WinGet settings](https://learn.microsoft.com/en-us/windows/package-manager/winget/settings#telemetry-settings). |
| T06 | Azure CLI: статистика команд | `AZURE_CORE_COLLECT_TELEMETRY=0`; документированная опция `core.collect_telemetry=false` | Дополнение Developer, только при наличии Azure CLI. Переменную задавать в обоих окружениях, сохранив исходные значения. [Azure CLI](https://learn.microsoft.com/en-us/cli/azure/azure-cli-configuration). |
| T07 | vcpkg: метрики сборок и команд | `VCPKG_DISABLE_METRICS=1` | Дополнение Developer. Важен факт наличия переменной, её конкретное значение несущественно. Это не внедрение телеметрии в собранные библиотеки. [vcpkg](https://learn.microsoft.com/en-us/vcpkg/about/privacy), [переменная](https://learn.microsoft.com/en-us/vcpkg/users/config-environment#vcpkg_disable_metrics). |
| T08 | Visual Studio / Build Tools: VSCEIP | `HKLM\Software\Policies\Microsoft\VisualStudio\SQM\OptIn=0` | Отдельно от VS Code. Отключает optional VSCEIP, но не обещает убрать обязательную диагностику или добровольную отправку Report a Problem. [Visual Studio](https://learn.microsoft.com/en-us/visualstudio/ide/visual-studio-experience-improvement-program). |
| T09 | Ранняя ETW-сессия DiagTrack | `HKLM\SYSTEM\CurrentControlSet\Control\WMI\Autologger\AutoLogger-Diagtrack-Listener\Start=0` | Advanced. Только для существующей сессии, с бэкапом. Проверять отдельно конфигурацию следующего запуска и текущую ETW-сессию. Это не запрет всего ETW. [Microsoft AutoLogger](https://learn.microsoft.com/en-us/windows/win32/etw/configuring-and-starting-an-autologger-session), [исследование BSI](https://www.bsi.bund.de/SharedDocs/Downloads/DE/BSI/Cyber-Sicherheit/SiSyPHus/Workpackage4_Telemetry.pdf?__blob=publicationFile&v=1). |
| T10 | Intel Computing Improvement Program | Официальный opt-out / обнаружение Intel CIP и связанной SUR-службы | Отдельный выбор после обнаружения компонента. Не отключать все службы Intel и драйверы. Удаление программы относится к BloatBEGONE, управление её участием в сборе к STOPtelemetry. [Intel CIP](https://www.intel.com/content/www/us/en/support/topics/idsa-cip.html), [SUR и CIP](https://www.intel.com/content/www/us/en/support/articles/000087941/software/software-applications.html). |
| T11 | Docker Desktop: usage/crash statistics | `analyticsEnabled=false` | Дополнение Developer, если установлен Docker Desktop. Нужен отдельный редактор настроек и проверка корпоративной блокировки. Это не выключает серверную статистику Docker Hub. [Docker](https://docs.docker.com/desktop/enterprise/hardened-desktop/settings-management/settings-reference/#send-usage-statistics). |
| T12 | Acrobat/Reader: usage measurement | `bUsageMeasurement=0` в подходящей ветке FeatureLockDown | Отдельный адаптер Adobe с определением продукта, версии и разрядности. Не путать с `bToggleShareFeedback`, который скрывает значок. [Adobe Windows reference](https://www.adobe.com/devnet-docs/acrobatetk/tools/PrefRef/Windows/UsageMeasurement.html), [FeatureLockDown](https://www.adobe.com/devnet-docs/acrobatetk/tools/PrefRef/Windows/FeatureLockDown.html). |

Первая очередь реализации: T01, T02, T03, T05, T06, T07, T08. T04 полезен для полного запрета feedback, но убирает пользовательскую функцию. T09 требует отдельной проверки текущей ETW-сессии. T10–T12 зависят от установленного ПО и формата его настроек.

Для T01 локально сверено `C:\Windows\PolicyDefinitions\DataCollection.admx`: policy name `AllowDeviceNameInDiagnosticData` использует value name `AllowDeviceNameInTelemetry`. Это различие имён CSP и реестра, а не два независимых переключателя.

## Следующий уровень, только отдельными опциями

| Кандидат | Что подтверждено | Ограничение |
| --- | --- | --- |
| OneSettings | `DisableOneSettingsDownloads=1` останавливает обращения к конфигурационной службе на поддерживаемых Windows 11 | BloatBEGONE Advanced: это отключение доставки конфигураций, а не только отправки метрик. [Microsoft](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-system#disableonesettingsdownloads). |
| Windows experimentation | `System/AllowExperimentation=0` существует как CSP | Не подставлять числовое значение в случайный `EnableExperimentation` из форумов. Нужен подтверждённый способ управления и отката; не писать вручную в внутренний кэш PolicyManager. [Microsoft](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-system#allowexperimentation). |
| Edge experimentation | `ExperimentationAndConfigurationServiceControl=1` оставляет конфигурации без экспериментов; `0` прекращает оба вида обмена | Функциональный выбор BloatBEGONE Advanced. Значение `0` лишает браузер и конфигурационных исправлений совместимости сайтов. [Edge](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/experimentationandconfigurationservicecontrol). |
| Firefox crash submission | `CrashReportsSubmit\Enabled=0` | На дату проверки новая политика доступна только Firefox Enterprise 154+, не обычному Firefox или ESR. Для остальных нужен отдельный проверенный механизм, а не фиктивная запись той же политики. [Mozilla](https://firefox-admin-docs.mozilla.org/reference/policies/crashreportssubmit/). |
| Device Census | Задания `Device` / `Device User` запускают `DeviceCensus.exe` на проверенной системе | Кандидаты Advanced с проверкой определения задачи, сборки и влияния на диагностику совместимости/обновления. Нельзя описывать Device User просто как доказанную «привязку к учётной записи». |
| Flighting usage tasks | На проверенной системе присутствуют отдельные UsageDataFlushing, UsageDataReceiver, UsageDataReporting и BootstrapUsageDataReporting | Сначала разбирать COM-handler и поведение каждого задания. Не отключать соседние ReconcileFeatures, ReconcileConfigs и SafeguardsReconciliation одним широким шаблоном. Название не доказывает состав или получателя данных. |

### Что обнаружено локально

Только чтение, Windows 26H2 build 26300.9711:

- `Device Information\Device` и `Device User`: команды `%windir%\system32\devicecensus.exe`.
- В `Flighting\FeatureConfig` есть больше usage-заданий, чем перечислено в приложенном файле: `BootstrapUsageDataReporting`, `GovernedFeatureUsageProcessing`, `UsageDataReceiver`, `UsageDataReporting` и другие.
- У ряда заданий действие COM, а не отдельный EXE. Блокировка одного имени файла не перекроет их автоматически.

Это подтверждает наличие определений на одной системе, но не доказывает их назначение на всех версиях Windows. Состояния задач не менялись. Для следующего шага стоит собирать в Audit: путь, действие/COM-handler, существование, состояние и поддерживаемую сборку. Затем проверять эффект на сетевых событиях и функциях, а не только отсутствие ошибки Disable.

## Ошибки и ограничения приложенного каталога

### Службы

| Пункт | Решение |
| --- | --- |
| PcaSvc | Program Compatibility Assistant помогает совместимости. Не выключать как чисто телеметрическую службу по одному названию; это функциональная опция BloatBEGONE. |
| wercplsupport | Не считать интерфейс локальных отчётов независимым каналом отправки без проверки. Общие WER-политики уже есть. |
| DoSvc | Не останавливать загрузчик ради телеметрии. `DODownloadMode=100` устарел и может ломать загрузки. Для запрета P2P используется `0`; это настройка загрузок BloatBEGONE, не новый канал аналитики. [Delivery Optimization FAQ](https://learn.microsoft.com/en-us/windows/deployment/do/waas-delivery-optimization-faq). |
| WSAIFabricSvc | Не найдено достаточного официального подтверждения точного имени, версии и универсального безопасного отключения. Не создавать сервисный твик по описанию из файла. |
| NvTelemetryContainer | Проверять реальное наличие, версию и подписанный компонент. Старый сервис не представляет всю современную NVIDIA App. Не трогать NVDisplay.Container и другие драйверные контейнеры по маске. [NVIDIA: данные приложения](https://nvidia.custhelp.com/app/answers/detail/a_id/3189). |
| AMD Crash Defender | Это компонент стабильности и восстановления после зависаний. Утверждение «только сбор отчётов, драйвер останется полностью штатным» необоснованно. Не включать в Normal. [AMD](https://ir.amd.com/news-events/press-releases/detail/997/latest-amd-radeon-software-release-expands-remote-gaming-functionality-and-enables-new-features-and-customization-capabilities). |

### Планировщик

Диагностика памяти, анализ питания и WinSAT не становятся отправщиками данных только из-за слова Diagnostics. Отключение RunFullMemoryDiagnostic лишает соответствующего диагностического сценария. CloudExperienceHost, PushToInstall, Maps, Location, Speech и SettingSync также реализуют функции пользователя. Если их отключать, то с описанием потери функции в BloatBEGONE, а не как доказанную чистую телеметрию.

Family Safety относится к семейному управлению и мониторингу, а не обычной аналитике продукта. Ему нужен отдельный согласованный выбор. Широкого отключения семейных задач в Normal быть не должно.

`WaaSMedic\PerformRemediation` и `SIHClient.exe` относятся к восстановлению обновлений. Не использовать TrustedInstaller, смену владельцев и запреты ACL, чтобы закреплять твики. Это выходит за цель отключения отчётности. Microsoft описывает события WaaSMedic именно как восстановление работы Windows Update. [Диагностические события](https://learn.microsoft.com/en-us/windows/privacy/required-windows-diagnostic-data-events-and-fields-2004).

### Реестр и браузеры

- `DisableDeviceNameInTelemetry` из файла заменить на корректное управление T01.
- `MaxTelemetryAllowed` не выдавать за документированный административный запрет на всех Windows. Для заявленной семантики недостаточно подтверждения; `AllowTelemetry=0` также не имеет одинаковой поддержки во всех редакциях.
- `EnableOneSettingsAuditing=0` выключает запись попыток подключения в локальный EventLog. Это не запрет подключений; для проверки политики полезнее сам аудит. [System CSP](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-system#enableonesettingsauditing).
- `DontShowUI` скрывает интерфейс WER. Это не самостоятельный запрет отправки. [WER settings](https://learn.microsoft.com/en-us/windows/win32/wer/wer-settings).
- `LoggingDisabled` требует проверки точной применимости. Отключение локального журнала не равно остановке передачи данных.
- `DisablePCA` и `DisableUAR` выключают помощника совместимости и запись шагов. Не добавлять в телеметрический Normal.
- Для `DisableTailoredExperiencesWithDiagnosticData` важен пользовательский scope. Не переносить HKLM-вариант из файла как эквивалент проверенного HKCU без документации применимости.
- `Start_TrackProgs`, `Start_TrackDocs`, локальный словарь, история активности, облачный буфер, геолокация и синхронизация настроек описывать как локальную историю/функции. Они относятся к расширенной приватности BloatBEGONE.
- `DisableSearchBoxSuggestions` нельзя безоговорочно называть универсальным блокировщиком Bing в «Пуск». У него есть назначение и ограничения версии/редакции; наши перенесённые проверки их уже отмечают.
- `MetricsReportingEnabled` в Edge не работает после версии 88. У Chrome одноимённая политика остаётся другой политикой другого продукта. [Edge](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/metricsreportingenabled).
- Наша уже существующая Edge-политика `DiagnosticData=0` имеет документированную поддержку Windows начиная с Edge 122; старые версии требуют другого управления. При реализации расширения нужно уточнить version-gating текущего Check status, а не считать любой найденный DWORD доказанным запретом. У `PersonalizationReportingEnabled` также есть ограничения по типу аккаунта. [DiagnosticData](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/diagnosticdata), [PersonalizationReportingEnabled](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/personalizationreportingenabled).
- `FeedbackSurveysEnabled=false` в Chrome не даёт нового покрытия, если уже действует `MetricsReportingEnabled=false`: Chromium прямо описывает эту зависимость. [Исходник политики](https://chromium.googlesource.com/chromium/src/+/main/components/policy/resources/templates/policy_definitions/Miscellaneous/FeedbackSurveysEnabled.yaml).
- Firefox DAU ping отделён от обычного пользовательского переключателя technical data. Но текущая enterprise-политика `DisableTelemetry`, уже имеющаяся у нас, затрагивает и `datareporting.usage.uploadEnabled`. Нужна проверка принятия политики, а не дублирование случайных prefs. Старый каталог Mozilla помечен устаревшим; актуальный справочник теперь находится на firefox-admin-docs.mozilla.org. [Mozilla: DAU](https://support.mozilla.org/en-US/kb/usage-ping-settings), [актуальная политика](https://firefox-admin-docs.mozilla.org/reference/policies/disabletelemetry/).
- Office OSM/Dashboard нельзя выдавать за современную общую телеметрию Microsoft 365. Dashboard больше не поддерживается начиная с 2208 и удалён из последующих Microsoft 365 Apps. Остатки старых компонентов можно обнаруживать отдельно; `Enablefileobfuscation` не является отключением передачи. [Microsoft](https://learn.microsoft.com/en-us/office/compatibility/telemetry-dashboard-removal).
- `OptInOrOutPreference=0` NVIDIA и `CollectUsage=0` AMD не включать без подтверждения текущей схемы и версии драйверного ПО. Имя параметра и ноль сами по себе не доказывают opt-out.

### ETW и локальные файлы

Не отключать одним списком ReadyBoot, Circular Kernel Context Logger, WiFiSession и любые другие сессии. ETW обслуживает также обычную диагностику и производительность. Отдельно обоснован T09; доказательства для DiagTrack нельзя переносить на все имена. Документация Microsoft описывает конфигурацию AutoLogger и ранний запуск, а не гарантирует прекращение всех текущих сессий при записи Start=0. [Microsoft](https://learn.microsoft.com/en-us/windows/win32/etw/configuring-and-starting-an-autologger-session).

Очистка EventTranscript/ETL, WER, CrashDumps, ActivitiesCache, SRUDB, словарей и BrowserMetrics относится к удалению уже накопленных локальных данных. Она не доказывает прекращение будущего сбора. Для такого режима нужны отдельный список существующих файлов, оценка объёма, явный выбор и честная отметка необратимости. Нельзя обещать восстановление удалённых баз из JSON-бэкапа настроек.

`SRUDB.dat` содержит учёт ресурсов и активности приложений; удаление базы не эквивалентно отключению сетевого отправщика. Это также данные для анализа использования ресурсов и инцидентов. [Microsoft Incident Response: SRUM](https://cdn-dynmedia-1.microsoft.com/is/content/microsoftcorp/microsoft/final/en-us/microsoft-brand/documents/IR-Guidebook-Final.pdf).

Не удалять `%LocalAppData%\AMD\CN\*` целиком как «телеметрию»: в перечне нет доказательства, что каждый файл этой ветки только отчёт. Также не обнулять все TraceManager/OneSettings-ветки и MachineId «на всякий случай». Очистка идентификатора не отзывает данные на сервере и не запрещает создание нового.

### Firewall и hosts

Список доменов не подтверждён как полный или исключительно телеметрический для всех сборок. Правила для CompatTelRunner/DeviceCensus/WER можно исследовать отдельно, проверяя, какой процесс действительно отправляет события. Блокировка EXE не покрывает все сервисные и COM-сценарии.

В будущем сетевой режим должен иметь свои именованные правила, точные пути/службы, бэкап, проверку текущего состояния и тест обновлений/Store. Не заменять весь hosts и не блокировать общие svchost/IP-диапазоны. Отчёт о применении правила и доказательство исчезновения конкретного потока данных показывать отдельно.

## Как измерять результат

1. Сохранить исходное состояние и версию Windows/приложений.
2. Сравнить одинаковые сценарии: запуск, вход, простой, работа браузера, установка/обновление, намеренно вызванный тестовый отчёт в изолированной среде.
3. Сопоставлять сетевые подключения с процессом/службой, временем и сценарием. Один только DNS-запрос не раскрывает содержимое TLS.
4. Проверять принятие каждой политики приложением и её ограничения.
5. Проверять повторный запуск, пропуск отсутствующих компонентов и откат.

Так можно говорить об устранении конкретных потоков в проверенном сценарии. Процент «всей телеметрии Windows» без определённого набора потоков и методики не вычисляется.
