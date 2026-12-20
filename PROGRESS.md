# Chronicle 0.1.0 · Genesis

1. Создан репозиторий. Основное приложение на Python и PySide6, представление на Qt Quick. Доступ к Git из последовательного фонового исполнителя. В окружении сборки нет модуля PySide6 и доступа к PyPI, поэтому предусмотрен также минимальный загрузчик на системном Qt с тем же протоколом сообщений.

2. Добавлен бэкенд для локальных репозиториев. Имена файлов передаются в Git исходными байтами. История, рабочая копия, индекс, сравнение с первым родителем и операции с ветками используют отдельные вызовы Git без оболочки.

3. Реализована горизонтальная раскладка DAG. Первая родительская цепочка HEAD занимает основную дорожку. Другие цепочки используют свободные интервалы. Связи индексируются блоками по 64 коммита.

4. Созданы оригинальные SVG, экран приветствия, навигация и рабочая область с разделителями. История рисуется на одном Canvas, diff и файлы используют ListView.
5. Связаны запросы и ответы фонового исполнителя с QML. Добавлены подтверждения перед переключением веток, созданием коммитов и при частичном индексировании.
6. Настроены переходы страниц, реакция кнопок и графа, индикатор раздела, появление уведомлений.
7. Настройки темы, анимаций, масштаба, размера окна и недавних путей сохраняются средствами QtCore.Settings.

8. Запущена сборка с системным Qt. Временный репозиторий с ветками, merge и тегами используется для захвата реальных окон через Qt Quick offscreen. Подключение к системному Wayland отклонено средой.
9. Первый осмотр показал сброс прокрутки при изменении геометрии окна и обрезанную вторую дорожку в компактном режиме. Исправлены отложенное позиционирование, привязки размеров иконок и высота дорожек.

10. Подготовлены README, CHANGELOG, лицензия MIT, инструкции, четыре проверенных снимка и однофайловая сборка Linux x86_64 со встроенными исходниками Python и ресурсами Qt. Сборка требует совместимых системных Qt, Python и Git.

## Проверка Genesis

- 16 тестов Python прошли. В тестах Git задействованы только временные рабочие копии. Отдельно проверена раскладка 20 000 узлов.
- Сценарий Qt Test отработал на системном Qt 6.12.1 в программном режиме offscreen. Проверены открытие, выбор узла мышью, diff, индексирование, создание коммита, новая ветка, переключение, масштабирование и загрузка истории с 4 000 до 4 100 реальных коммитов.
- Проверены 960×640, 1280×800 и 1920×1200, обе темы и масштаб 125%. По снимкам доработаны размеры, позиционирование HEAD, разводка кривых, подписи и отдельные цвета повторно используемых дорожек.
- Оболочка запуска и сборка проверены вне каталога исходников в отдельной папке внутри проекта. Проверена запись недавнего пути в изолированные настройки.
- Недоступны проверка через PySide6 и реальный сеанс Wayland. В окружении нет модуля PySide6, DNS для PyPI недоступен, а подключение к сокету Wayland запрещено. Эти проверки остаются перед публичным выпуском. Публикация не выполнялась.

## Foundation 0.2.0

Аудит. Исходные 16 тестов прошли. Обе оболочки вызывают один Session последовательно вне GUI. История ограничена окном, но обновление пересчитывает граф. Есть проверки HEAD и индекса, нет проверки состояния операций, запрета хуков, сетевых команд и частичного staging. Список недавних ограничен восемью путями.

План. Сначала защитить запуск Git, добавить синхронизацию, ветки и stash. Затем проверить частичный индекс, реализовать Workspace и связать команды с QML. После этого расширить навигацию, измерить производительность, провести проверку интерфейса и собрать выпуск. Сложные редакторы выпускать только после проверки сохранности данных.

### Git Engine

Добавлены clone в пустой каталог, remote add, fetch с отменой, pull с fast-forward, push с явной веткой, upstream, переименование и безопасное удаление веток, merge, stash и лёгкие теги. Запрещены хуки и опасные локальные команды конфигурации. Сетевые тесты используют только локальный bare и замену транспорта SSH для отказа и таймаута. 22 теста прошли. Исправлена передача внутренних pathspec при stash с неотслеживаемыми файлами.

### Changes

Разделены три группы файлов, включено определение переименований в индексе и истории. Для полных текстовых модификаций отдельные строки и блоки применяются к индексу после проверки актуальности. Добавлены сравнение в двух колонках, поиск и базовая подсветка кода. Прошли 25 тестов и сценарий Qt Test. По снимку проверены расположение кнопок и групп, уточнено отображение отступов.

### Workspace и операции в интерфейсе

В Workspace доступны поиск, открытие, клонирование, группы и закрепление. Сохранённые пути проверяются только по запросу, без поиска по домашнему каталогу. В Branches добавлены Remotes, Stashes и контекстные действия. Оба загрузчика используют версию 0.2.0-prealpha. Прошли 26 тестов и проверка Qt offscreen, включая два проекта, закрепление и обновление статусов.

### Merge Studio

Проверены три версии файла из индекса, выбор стороны для блоков, ручной ввод, сохранение и завершение merge. Защита от изменений файла после просмотра, от незакрытых маркеров и от неподдерживаемых конфликтов. 28 тестов прошли. Сценарий на Qt Quick открыл настоящий конфликт мышью и выбрал входящий блок.

### Timeline и Contributors

Окно истории ограничено 8 000 узлами с переходом по 4 000. Добавлены мини-карта, поиск по видимому окну, фильтры, сравнение коммитов и переход к родителям. Для Contributors подсчёт по достижимым коммитам идёт по запросу порциями по 2 000. Используются .mailmap и явные Co-authored-by. 31 тест и расширенный сценарий Qt прошли, просмотрены снимки истории, длинного графа и авторов.

### Time Machine

Просмотр дерева по каталогам, чтение blob, сравнение с текущим файлом и экспорт в новый файл или ZIP за пределами текущего рабочего дерева. Тест подтвердил сохранность HEAD, индекса и рабочей копии с разными версиями файла. Прошли 32 теста и сценарий Qt, включая просмотр исторического файла.

### Измерения

Выполнены два прогона на 100, 1 000, 10 000 и 100 000 реальных синтетических коммитов. Первый выявил затраты повторного чтения неизменной истории. После добавления кэша одной раскладки повторное открытие 100 000 ускорилось с 483 до 111 мс. Принудительное обновление обходит кэш. 33 теста прошли. Условия, методика и ограничения измерений приведены в docs/PERFORMANCE.md.

### Укрепление перед сборкой

Обработка неудачного обновления сохраняет прежнее соответствие между списком файлов и индексами интерфейса. Добавлена проверка назначения push и нестандартных refspec, защита несохранённого черновика Merge Studio и ограничение объёма патча в памяти Python. Новые тесты включают Unicode, крупные файлы, отказ от перезаписи и восстановление сессии после сбоя. Прошли 38 тестов и 36 шагов Qt Test без сообщений об ошибках. Проверен запуск нативной оболочки и собранного файла из отдельной папки. Виртуальное окружение не получило PySide6 из доступного индекса пакетов.

### Финальная проверка навигации

Добавлен поиск по телу сообщения с буквальным сопоставлением Git в пределах загруженного окна. Режим Fit пересчитывает масштаб при изменении размера окна. Заблокированы локальные команды форматов архивирования. 39 тестов Python прошли.

### Подготовка Foundation Pre-Alpha

- Обновлены README, CHANGELOG, англоязычные примечания к выпуску и описание архитектуры. В docs/screenshots сохранены девять проверенных снимков из временных репозиториев. На снимке Workspace пути скрыты.
- На финальном прогоне 39 тестов Python прошли. Нативный сценарий Qt Test выполнил 36 шагов без диагностических сообщений. Проверены размеры 960×640, 1280×800, 1920×1080 и 1920×1200, светлая и тёмная темы, масштаб до 125%. Использовалась программная отрисовка Qt offscreen.
- В заключительном замере открытие и повторное открытие 100 000 коммитов заняло 437 и 75 мс. Раскладка загруженных 4 000 узлов заняла 12,9 мс. Методика и остальные замеры сохранены в docs/PERFORMANCE.md.
- Запуск через run.sh и отдельный ELF проверен из изолированных папок на тестовом проекте. Встроенные модули Python сверены с исходниками. Для ELF нужны совместимые системные библиотеки Qt 6.12, Python и Git.
- Остаются проверка PySide6 с установленными зависимостями, физический Wayland и GPU, а также SSH и HTTPS с реальным сервером. Удалённые операции в тестах выполнялись на локальных bare-репозиториях. Для отказа SSH и отмены использовался тестовый транспорт.
- Работа остаётся в feature/foundation. В main изменения не вносились, публикации нет.

## Nexus 0.3.0 · Connect your workflow.

1. Audit on feature/nexus from clean 8c53f89 (main one commit ahead of origin/main). The old checkout path is a symlink. Foundation matches the handoff, including existing trailer parsing and display-name filters. Git 2.56.1, Python 3.14.10 and Qt 6.12.1 passed 39 tests and 36 native steps. No PySide6 or GPU device in the sandbox. Foundation open/reopen ms for 100, 1k, 10k and 100k linear commits were 49/51, 61/56, 123/92 and 359/56. Codex CLI 0.179.0 and OpenCode expose noninteractive modes. No Claude CLI on PATH. Scope is local, explicitly requested launches, no publication.

2. Added an adapter registry and passive discovery with absolute overrides, global and individual disable controls. Missing and disabled CLI tests passed. See docs/AGENT_HUB.md for the integration boundary.

3. Implemented explicit CLI launch, event parsing, capped output, process group cleanup and concurrent session handling for both hosts. Four agent tests passed using isolated executable fixtures. Live authenticated calls have not been made.

4. Added Agent Hub with local links, explicit launch and stop, a session inspector, a Changes shortcut and a global activity indicator. The native QML scene loaded offscreen. Persistent preferences follow in Settings 2.0.

5. Added shared motion durations, easing and inertia tokens, independent graph/page controls, reduced motion guards, panel and tab feedback, menu fades and semantic palette transitions. Native scene load checked.

6. Added a single finite Welcome clock, SVG rotation, mirrored path subdivision, timed nodes and staged controls. Native Qt tests sampled the angles, both sides' shared front, node order, resize, Escape across phases, replay, reduced and disabled motion. All 36 Foundation steps completed. Removed an extra button fade after inspecting captures.

7. Settings 2.0 migrates legacy keys, retains Workspace entries and adds category resets, opt-in per-origin fetch, appearance, motion, Git, agents, notifications, rendering and diagnostic controls. Tested two-launch migration, per-request Git options and 43 native steps. Fixed the Hub column sizing and choices after screenshot review. The last native run had no diagnostics.

8. Repository intelligence now distinguishes contacts sharing a name and filters by primary or co-author role. Codex credit requires the project trailer. Agent Hub links to repository credits separately from session data. The graph omits contact keys. All 45 Python tests passed, including a misleading name and prose-only mentions.

9. Passed 50 Python tests, native intro pixel and geometry checks, two settings launches, 43 UI steps and a PySide6 6.12.1 scenario with concurrent CLI fixtures. Added cancellable older-window search and regular add/add conflict support. The Wayland OpenGL run used Intel Arc MTL and logged Mesa's experimental Xe warning. See docs/PERFORMANCE.md for comparable timings, idle frames and RSS. PySide6 was isolated under build/pyside-check. Provider authentication and remote hosting remain untested.

10. Updated both hosts and packaging to 0.3.0-prealpha following the checks. Repeated 50 backend tests, PySide6 and the native suite with no Qt diagnostics. Captured 12 Nexus screenshots and a 3.2 s controlled-time intro demonstration. Updated release notes, limits, architecture and handoff. Run scripts/package-release.py from clean HEAD to build and verify dist/Nexus from the committed archive. Preserve Genesis and Foundation. No publication, push or merge.
