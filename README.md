# STOPtelemetry

Телеметрия, службы и AI-функции Windows, Brave, Chrome, Edge и Firefox. Windows 10/11, PowerShell 5.1 или 7, 64 бит.

## Запуск

Открой PowerShell **от имени администратора**:

```powershell
irm 'https://raw.githubusercontent.com/glassprincess/STOPtelemetry/v1.2.1/Get-STOPtelemetry.ps1' | iex
```

Загрузчик проверяет SHA-256 и открывает меню. Перед меню проигрывается двухсекундная ASCII-анимация глаза. Пробел или Esc пропускают её.

## Меню

```text
[1] Check status      Проверить текущее состояние
[2] Preview changes   Показать изменения без применения
[3] Create backup     Сохранить отдельный бэкап
[4] Apply changes     Применить настройки
[5] Restore backup    Выбрать бэкап и восстановить
[0] Exit              Выйти
```

Ничего не применяется до выбора Apply. Во время операций отображается прогресс. `-NoAnimation` отключает анимации.

## Без меню

После скачивания [релиза](https://github.com/glassprincess/STOPtelemetry/releases/latest):

```powershell
.\STOPtelemetry.ps1 -Mode Audit
.\STOPtelemetry.ps1 -Mode Apply -WhatIf
.\STOPtelemetry.ps1 -Mode Backup
.\STOPtelemetry.ps1 -Mode Apply
.\STOPtelemetry.ps1 -Mode Restore
```

| Параметр | Назначение |
| --- | --- |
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

Бэкап содержит только службы, задания и параметры из каталога STOPtelemetry. Это не образ Windows. Для другого файла: `.\STOPtelemetry.ps1 -Mode Restore -StatePath 'D:\backup.json'`. Восстановление проверяет компьютер и аккаунт; сторонние изменения помечаются `Conflict` и сохраняются.

Уже применённые настройки получают статус `AlreadySet`. Отсутствующие службы и задания пропускаются; отказ доступа считается ошибкой. Код завершения: `0` — успешно, `1` — ошибка или конфликт.

## Что меняется

108 пунктов: 20 служб, 12 заданий, 76 параметров реестра. [Полный каталог](STOPtelemetry.ps1), [источники и ограничения политик](SOURCES.md).

- Отключаются также диагностика неполадок, смарт-карты, геолокация, старый сенсорный ввод и Xbox Live. Эти функции могут перестать работать. SysMain отключается; ускорение не гарантируется.
- TextInputManagementService, XboxGipSvc, GamingServices, Virtual Disk, обновления и защита сохраняются.
- Отключение Recall может удалить историю снимков. Блокировка AI-моделей может удалить их скачанные копии. Бэкап настроек эти данные не возвращает.
- Перезапусти браузеры. Поддержка политик зависит от версии; проверь `brave://policy`, `chrome://policy`, `edge://policy`, `about:policies`. AI-сайты и новый самостоятельный Copilot app этим каталогом не блокируются.

Пользовательские параметры применяются к аккаунту, под которым запущен PowerShell. Тесты в CI проверяют PowerShell 5.1/7 без изменения Windows; реальные Apply/Restore на чистой VM ещё не проверены.

MIT · [LICENSE](LICENSE)
