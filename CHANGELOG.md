# Changelog

## 1.1.0 — 2026-11-27

- dmwappushservice включена в отключения по умолчанию; -DisableMDM дополнительно отключает только DmEnrollmentSvc.
- Расширен список служб: диагностика Wdi/DPS, RemoteRegistry, Fax, смарт-карты, старый TabletInputService, карты/геолокация, RetailDemo, Insider и Xbox Live. XboxGipSvc, GamingServices и TextInputManagementService сохраняются.
- Добавлены подтверждённые политики AI/метрик Brave, Chrome, Edge, Firefox и AI Windows/Paint/Notepad; Firefox AIControls поддерживает строковые значения blocked.
- Явно указаны потери функций и возможное удаление истории Recall/локальных AI-моделей. Универсальная блокировка всего AI и анонимность не заявляются.
- Тестируется Apply/repeat/Restore всего расширенного каталога; схема резервной копии 1 совместима с 1.0.

## 1.0.0 — 2026-11-27

- Отключение DiagTrack, WerSvc, SysMain и 12 явных заданий диагностики/CEIP/обратной связи.
- 19 параметров приватности Windows и Edge с сохранением исходных типов и значений.
- MDM отключается только с -DisableMDM.
- Audit, WhatIf, проверка результата, атомарный baseline, Restore с проверкой конфликтов и журнал JSON.
- Загрузчик фиксированной версии с SHA-256, тесты для Windows PowerShell 5.1 и PowerShell 7.
