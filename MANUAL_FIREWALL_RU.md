# Как открыть порт 3000 в Windows Firewall вручную

## Способ 1: PowerShell (Рекомендуется) ⚡

### Шаг 1: Открыть PowerShell от администратора

1. Нажмите **Win + X**
2. Выберите **"Windows PowerShell (Администратор)"** или **"Терминал (Администратор)"**
3. Нажмите **"Да"** в окне UAC

### Шаг 2: Выполнить команду

Скопируйте и вставьте эту команду:

```powershell
New-NetFirewallRule -DisplayName "PMTiles Demo - Port 3000" -Direction Inbound -LocalPort 3000 -Protocol TCP -Action Allow -Profile Domain,Private,Public
```

### Шаг 3: Проверить результат

Вы должны увидеть информацию о созданном правиле:

```
Name                  : {GUID}
DisplayName           : PMTiles Demo - Port 3000
Description           :
DisplayGroup          :
Group                 :
Enabled               : True
Profile               : Domain, Private, Public
...
```

### Шаг 4: Узнать свой IP адрес

```powershell
ipconfig
```

Ищите строку **"IPv4 Address"** (например: 192.168.1.100)

---

## Способ 2: Командная строка (CMD)

### Шаг 1: Открыть CMD от администратора

1. Нажмите **Win + R**
2. Введите: `cmd`
3. Нажмите **Ctrl + Shift + Enter** (запуск от администратора)
4. Нажмите **"Да"** в окне UAC

### Шаг 2: Выполнить команду

```cmd
netsh advfirewall firewall add rule name="PMTiles Demo - Port 3000" dir=in action=allow protocol=TCP localport=3000
```

### Шаг 3: Проверить результат

Вы должны увидеть:
```
Ok.
```

---

## Способ 3: Графический интерфейс (GUI) 🖱️

### Шаг 1: Открыть Брандмауэр Windows

**Вариант А: Через поиск**
1. Нажмите **Win + S**
2. Введите: `брандмауэр` или `firewall`
3. Выберите **"Брандмауэр Защитника Windows в режиме повышенной безопасности"**

**Вариант Б: Через Run**
1. Нажмите **Win + R**
2. Введите: `wf.msc`
3. Нажмите **Enter**

### Шаг 2: Создать правило для входящих подключений

1. В левой панели выберите **"Правила для входящих подключений"**
2. В правой панели нажмите **"Создать правило..."**

### Шаг 3: Тип правила

1. Выберите **"Для порта"**
2. Нажмите **"Далее"**

### Шаг 4: Протокол и порты

1. Выберите **"Протокол TCP"**
2. Выберите **"Определенные локальные порты"**
3. Введите: **3000**
4. Нажмите **"Далее"**

### Шаг 5: Действие

1. Выберите **"Разрешить подключение"**
2. Нажмите **"Далее"**

### Шаг 6: Профиль

1. Отметьте **все три галочки**:
   - ☑ Доменный
   - ☑ Частный
   - ☑ Публичный
2. Нажмите **"Далее"**

### Шаг 7: Имя

1. **Имя:** `PMTiles Demo - Port 3000`
2. **Описание (необязательно):** `Разрешает доступ к PMTiles Demo на порту 3000`
3. Нажмите **"Готово"**

### Шаг 8: Узнать IP адрес

1. Нажмите **Win + R**
2. Введите: `cmd`
3. Введите: `ipconfig`
4. Найдите **"IPv4 Address"**

---

## Проверка что порт открыт ✅

### Проверка #1: Через PowerShell

```powershell
Get-NetFirewallRule -DisplayName "PMTiles Demo - Port 3000"
```

Должно показать информацию о правиле с **Enabled: True**

### Проверка #2: Через netstat

```cmd
netstat -an | findstr :3000
```

Если Caddy запущен, вы увидите:
```
TCP    0.0.0.0:3000           0.0.0.0:0              LISTENING
```

### Проверка #3: Через GUI

1. Откройте Брандмауэр (**Win + R** → `wf.msc`)
2. **"Правила для входящих подключений"**
3. Найдите **"PMTiles Demo - Port 3000"**
4. Убедитесь что:
   - ✅ Включено: **Да**
   - ✅ Действие: **Разрешить**
   - ✅ Порт: **3000**

---

## Доступ из локальной сети 🌐

После открытия порта:

### Шаг 1: Запустить Caddy

```bash
cd f:\tele2\ProtomapDemo
docker compose up -d
```

### Шаг 2: Узнать свой IP

```cmd
ipconfig
```

Например: **192.168.1.100**

### Шаг 3: Сообщить другим пользователям

Они должны открыть в браузере:
```
http://192.168.1.100:3000
```

---

## Закрыть порт (если нужно) 🔒

### PowerShell:
```powershell
Remove-NetFirewallRule -DisplayName "PMTiles Demo - Port 3000"
```

### CMD:
```cmd
netsh advfirewall firewall delete rule name="PMTiles Demo - Port 3000"
```

### GUI:
1. Откройте Брандмауэр (**Win + R** → `wf.msc`)
2. Найдите правило **"PMTiles Demo - Port 3000"**
3. Правой кнопкой → **"Удалить"**

---

## Troubleshooting 🔧

### Проблема: "Нет доступа из другого компьютера"

**Проверьте:**

1. **Caddy запущен?**
   ```bash
   docker ps | findstr caddy
   ```

2. **Порт прослушивается?**
   ```cmd
   netstat -an | findstr :3000
   ```
   Должно быть: `0.0.0.0:3000` (не `127.0.0.1:3000`)

3. **Правило Firewall включено?**
   ```powershell
   Get-NetFirewallRule -DisplayName "PMTiles Demo - Port 3000" | Select-Object Enabled
   ```
   Должно быть: `True`

4. **Оба компьютера в одной сети?**
   - Один роутер/Wi-Fi
   - Одна подсеть (например, 192.168.1.x)

5. **Правильный IP используется?**
   - НЕ используйте `127.0.0.1` или `localhost`
   - Используйте реальный IP из `ipconfig`

### Проблема: "Access Denied" при создании правила

**Решение:**
- Запустите PowerShell/CMD **от администратора**
- Правой кнопкой → "Запуск от имени администратора"

### Проблема: Правило создано, но не работает

**Проверьте профили:**
```powershell
Get-NetFirewallRule -DisplayName "PMTiles Demo - Port 3000" | Get-NetFirewallProfile
```

Должно быть: **Domain, Private, Public** (все три)

**Пересоздайте с правильными профилями:**
```powershell
Remove-NetFirewallRule -DisplayName "PMTiles Demo - Port 3000"
New-NetFirewallRule -DisplayName "PMTiles Demo - Port 3000" -Direction Inbound -LocalPort 3000 -Protocol TCP -Action Allow -Profile Domain,Private,Public
```

---

## Быстрая справка 📝

| Действие | Команда |
|----------|---------|
| **Создать правило** | `New-NetFirewallRule -DisplayName "PMTiles Demo - Port 3000" -Direction Inbound -LocalPort 3000 -Protocol TCP -Action Allow` |
| **Проверить правило** | `Get-NetFirewallRule -DisplayName "PMTiles Demo - Port 3000"` |
| **Удалить правило** | `Remove-NetFirewallRule -DisplayName "PMTiles Demo - Port 3000"` |
| **Узнать IP** | `ipconfig` |
| **Проверить порт** | `netstat -an \| findstr :3000` |
| **Открыть Firewall GUI** | `wf.msc` |

---

## Автоматические скрипты 🤖

Вместо ручного создания используйте готовые скрипты:

**Открыть порт:**
```powershell
.\open-firewall-port.ps1
```

**Проверить статус:**
```powershell
.\check-firewall-port.ps1
```

---

**Готово!** Порт 3000 теперь открыт для доступа из локальной сети! 🎉
