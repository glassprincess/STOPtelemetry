# STOPtelemetry

Телеметрия, службы и AI-функции Windows, Brave, Chrome, Edge и Firefox. Windows 10/11, PowerShell 5.1 или 7, 64 бит.

[Что отключаем и зачем](PRIVACY.md) — назначение служб и политик, какие данные они затрагивают, причины отключения и последствия для обычных функций.

![Заставка и меню STOPtelemetry](assets/intro.gif)

## Запуск

Открой PowerShell и выполни:

```powershell
irm 'https://raw.githubusercontent.com/glassprincess/STOPtelemetry/v1.4.2/Get-STOPtelemetry.ps1' | iex
```

Меню и операции изменения сами запрашивают права администратора через UAC. При отмене изменений нет; Audit и `-WhatIf` работают без повышения. Если в UAC войти под другим администратором, пользовательские настройки относятся к его аккаунту.

Загрузчик проверяет SHA-256 и открывает меню с ASCII-заголовком. Перед меню проигрывается анимация глаза из 72 кадров. Пробел или Esc пропускают её.

## Меню

```text
[1] Start STOPtelemetry script   Запустить скрипт
[2] Check status                Проверить текущее состояние
[3] Create backup               Сохранить отдельный бэкап
[4] Restore backup              Выбрать бэкап и восстановить
[0] Exit                        Выйти
```

Настройки применяются только после выбора `1`. Во время операций отображается прогресс. `-NoAnimation` отключает анимации. На узком терминале вместо большого заголовка выводится `STOPTelemetry`.

После `1` выбери `Normal` или `[ADVANCED]`. Normal применяет базовый профиль. Advanced задаёт семь вопросов: **Enter — да, Backspace — нет, Esc — отменить весь запуск**. До окончания вопросов настройки не меняются.

Дополнения Advanced: поиск Windows, подсказки браузеров, фоновые процессы Edge, удаление приложения Copilot, удаление компонента Recall, конфиденциальность Office, телеметрия VS Code/.NET. Пропущенные пункты сохраняют текущее состояние; Normal не отменяет ранее выбранные дополнения.

Check status всегда показывает отдельные блоки `[NORMAL]` и `[ADVANCED]`, поддержку известных политик и отличия от бэкапа. `Unsupported` пропускается при применении; `Unknown` не подтверждает поддержку. `AlreadySet` для реестра означает совпадение локального значения, а не отсутствие сетевой передачи. [Все статусы](PRIVACY.md#как-понимать-check-status).

## Без меню

После скачивания [релиза](https://github.com/glassprincess/STOPtelemetry/releases/latest):

```powershell
.\STOPtelemetry.ps1 -Mode Audit
.\STOPtelemetry.ps1 -Mode Apply -WhatIf
.\STOPtelemetry.ps1 -Mode Backup
.\STOPtelemetry.ps1 -Mode Apply
.\STOPtelemetry.ps1 -Mode Apply -AdvancedOptions 'Search,Office,Developer'
.\STOPtelemetry.ps1 -Mode Restore
```

| Параметр | Назначение |
| --- | --- |
| `-AdvancedOptions 'Search,Office'` | Добавить выбранные функции к Apply. ID: Search, SearchSuggestions, EdgeBackground, Copilot, Recall, Office, Developer |
| `-NoAnimation` | Пропустить анимации |
| `-DisableMDM` | Дополнительно отключить DmEnrollmentSvc; dmwappushservice уже входит в основной профиль |
| `-StatePath 'D:\backup.json'` | Указать файл для применения, создания бэкапа или восстановления |
| `-WhatIf` | Предпросмотр без записи настроек и бэкапа |

В перенаправленном выводе используй явный `-Mode`: интерактивное меню там не запускается. Если локальный файл блокирует ExecutionPolicy: `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\STOPtelemetry.ps1`.

## Бэкапы и повторный запуск

Файлы хранятся в `%LOCALAPPDATA%\STOPtelemetry`:

- `state.json` — исходное состояние перед первым изменением. Следующие запуски его не затирают.
- `backup-*.json` — ручные снимки текущих настроек. Существующий файл не перезаписывается.
- `results-*.json` — отчёты применения и восстановления.

Бэкап содержит настройки каталога и факт установки Copilot, но не файлы приложений. Ручной снимок и Restore охватывают также Advanced. Это не образ Windows. Для другого файла: `.\STOPtelemetry.ps1 -Mode Restore -StatePath 'D:\backup.json'`. Восстановление проверяет компьютер и аккаунт; сторонние изменения помечаются `Conflict` и сохраняются.

Уже применённые настройки получают статус `AlreadySet`. Отсутствующие службы и задания пропускаются; отказ доступа считается ошибкой. Код завершения: `0` — успешно, `1` — ошибка, конфликт или `ManualRestore` (нужна ручная переустановка Copilot из Microsoft Store).

## Что меняется

Normal: 118 пунктов — 20 служб, 12 заданий, 86 параметров реестра. Advanced добавляет до 25 пунктов. [Подробное объяснение](PRIVACY.md), [полный каталог](STOPtelemetry.ps1), [источники](SOURCES.md).

- Отключаются также диагностика неполадок, смарт-карты, геолокация, старый сенсорный ввод и Xbox Live. Эти функции могут перестать работать. SysMain отключается; ускорение не гарантируется.
- TextInputManagementService, XboxGipSvc, GamingServices, Virtual Disk, обновления и защита сохраняются.
- Отключение Recall может удалить историю снимков. Блокировка AI-моделей может удалить их скачанные копии. Бэкап настроек эти данные не возвращает.
- Advanced/Copilot удаляет приложение только для текущего аккаунта. Бэкап не содержит его пакет или локальные данные; восстановление требует Microsoft Store. Другие аккаунты и повторная установка сохраняются.
- Перезапусти браузеры. Для переменных PowerShell/.NET выйди из аккаунта и войди снова. Принятие политик проверь в `brave://policy`, `chrome://policy`, `edge://policy`, `about:policies`. Портативные/нестандартные установки могут не определяться. AI-сайты не блокируются.

MIT · [LICENSE](LICENSE)
