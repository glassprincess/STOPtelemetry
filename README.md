# STOPtelemetry

Отключение диагностических отчётов, метрик использования и связанных настроек сбора данных Windows, браузеров и инструментов разработки. Windows 10/11, 64-битный PowerShell 5.1 или 7.

Открой 64-битный PowerShell и выполни:

```powershell
irm https://raw.githubusercontent.com/glassprincess/STOPtelemetry/v1.5.1/Get-STOPtelemetry.ps1 | iex
```

![Заставка Predator v2 и меню](assets/intro.gif)

Загрузчик проверяет SHA-256 основного скрипта. Скачанный `STOPtelemetry.ps1` также работает самостоятельно. [Скачать релиз](https://github.com/glassprincess/STOPtelemetry/releases/tag/v1.5.1).

## Профили

**Normal:** 42 операции. Службы `DiagTrack` и `WerSvc`, 11 заданий диагностики/обратной связи, политики Windows Diagnostic Data, CEIP, WER, Advertising ID и персонализации на основе диагностики. Метрики Brave, Chrome, Edge и Firefox, сбор языковых данных, MRT-отчёты и PowerShell telemetry opt-out.

**Advanced:** два отдельных выбора:

- `Office`: диагностическая телеметрия Office (`SendTelemetry`).
- `Developer`: телеметрия VS Code и .NET SDK.

Enter выбирает пункт, Backspace пропускает, Esc отменяет выбор. Пропущенный пункт не меняется. Статус показывает Normal и Advanced отдельно, совместимость и отклонения от сохранённого состояния.

SysMain, MDM, локальная диагностика, факс, смарт-карты, ввод, карты, геолокация, Xbox-службы, AI, Recall, облачный поиск и отключение фонового Edge перенесены в BloatBEGONE Advanced. Это настройки функций, а не универсальные выключатели телеметрии.

Перед меню проигрывается Predator v2: 160 кадров за 3,2 секунды, с компактным вариантом для небольших окон. Любая клавиша пропускает интро; `-NoAnimation` отключает его.

## Меню и команды

```text
1  Start STOPtelemetry script
2  Check status
3  Create backup
4  Restore backup
0  Exit
```

```powershell
.\STOPtelemetry.ps1 -Mode Audit
.\STOPtelemetry.ps1 -Mode Apply -WhatIf
.\STOPtelemetry.ps1 -Mode Apply
.\STOPtelemetry.ps1 -Mode Apply -AdvancedOptions 'Office,Developer'
.\STOPtelemetry.ps1 -Mode Backup
.\STOPtelemetry.ps1 -Mode Restore -StatePath "$env:LOCALAPPDATA\STOPtelemetry\state.json"
```

Меню и изменения запрашивают UAC. Audit и WhatIf не меняют настройки и не запрашивают повышение. Пользовательские настройки относятся к аккаунту процесса, в том числе после UAC. `-NoAnimation` пропускает интро.

## Бэкап

`%LOCALAPPDATA%\STOPtelemetry`: `state.json` хранит исходные значения, `backup-*.json` отдельные снимки, `results-*.json` результаты и ошибки. Исходная запись сохраняется при повторных запусках.

Старые бэкапы принимаются. Перенесённые пункты доступны только для отката и показаны как `[LEGACY]`. Они не попадают в новый Apply, Audit или Backup. Старый `-DisableMDM` разрешён только с Restore; новые MDM-изменения находятся в BloatBEGONE.

Разделение каталогов не включает ранее отключённые службы обратно. Для отмены прежних изменений используй старый снимок через Restore. Неизвестные ID и бэкапы другого аккаунта/компьютера отклоняются. Конфликты показываются отдельно. Старый бэкап удаления Copilot требует ручной переустановки из Store.

## Проверка

```powershell
.\tests\Run-Tests.ps1
```

Совпадение значения реестра не доказывает применение политики или отсутствие трафика. Известные ограничения версии/редакции учитываются; уровень диагностических данных `0` не поддерживается одинаково во всех редакциях. Политики браузеров проверяются в `chrome://policy`, `edge://policy`, `brave://policy` и `about:policies`. Новые переменные окружения применяются к новым процессам после повторного входа.

[Что отключается](PRIVACY.md) · [Источники](SOURCES.md) · [BloatBEGONE](https://github.com/glassprincess/BloatBEGONE) · [MIT](LICENSE)
