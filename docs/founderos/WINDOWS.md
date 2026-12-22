# FounderOS на Windows

Установите и запустите [Docker Desktop](https://docs.docker.com/desktop/setup/install/windows-install/) с движком WSL 2 в режиме Linux containers. Нужен Docker Compose версии 2.24.4 или новее. Используйте локальную папку Windows, например `C:\Projects\FounderOS`.

В PowerShell из папки FounderOS выполните команду:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\start-windows.ps1
```

Первый запуск скачивает зависимости и собирает образы. Когда скрипт сообщит о готовности, откройте `http://127.0.0.1:8801` и зарегистрируйте первый аккаунт владельца. Адрес доступен только на этом компьютере. Последующие пользователи регистрируются по приглашению.

Скрипт один раз создаёт `.env.windows` с паролями PostgreSQL и ключами приложения. Храните этот файл вместе с данными установки. Он исключён из Git и контекста сборки Docker. Для внешних интеграций используйте раздел Connections и параметры из [SETUP.md](../../SETUP.md).

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\start-windows.ps1 -Action Status
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\start-windows.ps1 -Action Logs
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\start-windows.ps1 -Action Stop
```

Остановка сохраняет PostgreSQL, данные OptimalEngine и загруженные файлы в томах Docker. Для повторного запуска используйте первую команду.

Локальный терминал Electron и отдельное приложение `workspace/` в этом режиме недоступны. Подключение ИИ-моделей, CRM и других внешних сервисов требует учётных данных соответствующих провайдеров.
