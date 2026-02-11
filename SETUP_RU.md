# Инструкция по запуску PMTiles Demo с Caddy в Docker

## ✅ Рабочее решение

**Используем Caddy веб-сервер в Docker** - это самый простой и надежный способ!

## Проблема с pmtiles serve

Утилита `pmtiles serve` не может корректно раздавать файлы через HTTP. После многочисленных тестов выяснилось, что сервер запускается, но возвращает 404 на все пути к файлам.

## Решение: Caddy в Docker

Caddy - современный веб-сервер с:
- ✅ Автоматической поддержкой CORS
- ✅ Встроенной поддержкой HTTP Range requests
- ✅ Простой конфигурацией
- ✅ Отличной производительностью

## Быстрый старт

### 1. Запустить Caddy в Docker

```bash
# Из директории f:/tele2/ProtomapDemo
docker compose up -d
```

### 2. Открыть в браузере

```
http://localhost:3000
```

**Готово!** Карта должна отобразиться с векторными тайлами из russia.pmtiles.

### 3. Остановить сервер

```bash
docker compose down
```

## Как это работает

```
Браузер (localhost:3000)
    ↓ загружает HTML/JS/CSS
    ↓ делает Range requests к /russia.pmtiles
Caddy в Docker
    ↓ раздает файлы из:
    ├─ /srv/demo (f:/tele2/ProtomapDemo) - HTML/JS/CSS
    └─ /srv/pmtiles (D:/DevTools/go-pmtiles_1.29.1_Windows_x86_64) - russia.pmtiles
```

**PMTiles.js сам извлекает тайлы** из файла через HTTP Range requests - tile server НЕ НУЖЕН!

## Структура проекта

```
f:/tele2/ProtomapDemo/
├── docker-compose.yml     # Docker Compose конфигурация
├── Caddyfile             # Caddy конфигурация
├── index.html            # Демо-приложение
├── app.js                # Логика карт (PMTiles.js интеграция)
├── styles.css            # Стили
└── SETUP_RU.md          # Эта инструкция

D:/DevTools/go-pmtiles_1.29.1_Windows_x86_64/
└── russia.pmtiles        # PMTiles файл (6.8 GB)
```

## Конфигурация

### docker-compose.yml

```yaml
version: '3.8'

services:
  caddy:
    image: caddy:latest
    container_name: pmtiles-caddy
    ports:
      - "3000:3000"
    volumes:
      - ./Caddyfile:/etc/caddy/Caddyfile:ro
      - ./:/srv/demo:ro
      - D:/DevTools/go-pmtiles_1.29.1_Windows_x86_64:/srv/pmtiles:ro
    restart: unless-stopped
    networks:
      - pmtiles-net

networks:
  pmtiles-net:
    driver: bridge
```

### Caddyfile

```
:3000 {
    # Главный корень для демо-приложения
    root * /srv/demo
    
    # Обработка запросов к PMTiles файлу
    handle /russia.pmtiles {
        root * /srv/pmtiles
        file_server
    }
    
    # Обработка всех остальных файлов демо
    handle {
        file_server browse
    }
    
    # CORS заголовки для всех ответов
    header {
        Access-Control-Allow-Origin *
        Access-Control-Allow-Methods "GET, HEAD, OPTIONS"
        Access-Control-Allow-Headers "Range, Content-Type, Accept"
        Access-Control-Expose-Headers "Content-Length, Content-Range, Accept-Ranges"
    }
    
    # Обработка OPTIONS preflight requests
    @options {
        method OPTIONS
    }
    handle @options {
        respond 204
    }
    
    # Логирование
    log {
        output stdout
        format console
    }
}
```

### app.js - конфигурация

```javascript
const DEFAULT_PMTILES_URL = 'http://localhost:3000/russia.pmtiles';
const DEFAULT_CENTER = [105.0, 61.45]; // Центр России
const DEFAULT_ZOOM = 3; // Обзор всей территории
```

## Информация о файле russia.pmtiles

```
Размер: 6.8 GB (6,847,714,643 байт)
Формат: PMTiles v3
Тип тайлов: MVT (Mapbox Vector Tiles)
Границы: долгота 19.6-190.4°, широта 41.1-81.8°
Zoom уровни: 0-13
Количество тайлов: 11,738,959
Сжатие: gzip
Источник: OpenStreetMap + Natural Earth
Дата сборки: 2026-01-16
```

## PMTiles.js - где используется?

### 1. Подключение (index.html):
```html
<script src="https://unpkg.com/pmtiles@3.0.4/dist/pmtiles.js"></script>
```

### 2. Использование в app.js:

#### MapLibre GL:
```javascript
let protocol = new pmtiles.Protocol();
maplibregl.addProtocol("pmtiles", protocol.tile);

// В источнике:
url: `pmtiles://http://localhost:3000/russia.pmtiles`
```

#### Protomaps Leaflet:
```javascript
const layer = window.protomapsL.leafletLayer({
    url: 'http://localhost:3000/russia.pmtiles',
    theme: 'light'
});
```

#### OpenLayers (прямой доступ):
```javascript
const p = new pmtiles.PMTiles('http://localhost:3000/russia.pmtiles');
const data = await p.getZxy(z, x, y); // Загружает конкретный тайл
```

## Поддерживаемые библиотеки

Демо включает работу с:
1. **MapLibre GL JS** - современная векторная картография с GPU ✅ **РАБОТАЕТ**
2. **Protomaps Leaflet** - интеграция PMTiles с Leaflet
3. **OpenLayers** - мощная библиотека для работы с картами
4. **React Map GL** - React обертка для MapLibre

## Полезные команды

### Управление Docker контейнером

```bash
# Запустить
docker compose up -d

# Остановить
docker compose down

# Посмотреть логи
docker logs pmtiles-caddy

# Посмотреть статус
docker ps

# Перезапустить после изменения Caddyfile
docker compose restart
```

### Проверка доступности файла

```bash
# Проверить что файл доступен
curl -I http://localhost:3000/russia.pmtiles

# Должно вернуть HTTP 206 (Partial Content) с Range support
```

## Troubleshooting

### Карты не отображаются

1. **Проверьте что Caddy запущен:**
   ```bash
   docker ps | grep caddy
   ```

2. **Проверьте логи:**
   ```bash
   docker logs pmtiles-caddy
   ```

3. **Проверьте что файл доступен:**
   ```bash
   curl -I http://localhost:3000/russia.pmtiles
   ```
   Должен вернуть HTTP 206 с заголовком `Accept-Ranges: bytes`

### Порт 3000 занят

Измените порт в `docker-compose.yml`:
```yaml
ports:
  - "3001:3000"  # Внешний порт 3001
```

И в `app.js`:
```javascript
const DEFAULT_PMTILES_URL = 'http://localhost:3001/russia.pmtiles';
```

### CORS ошибки

Caddy автоматически добавляет CORS заголовки. Если видите ошибки CORS:
1. Проверьте что используете `http://localhost:3000` а не `file://`
2. Проверьте логи Caddy на наличие ошибок
3. Убедитесь что Caddyfile правильно смонтирован в контейнер

### Медленная загрузка

Это нормально для файла 6.8 GB:
- PMTiles загружает только видимые тайлы, а не весь файл
- Первая загрузка читает метаданные (~127 байт header + индекс)
- Каждый тайл загружается отдельным Range request
- Используйте SSD для лучшей производительности

## Почему не pmtiles serve?

После тестирования всех вариантов команд:
- `pmtiles.exe serve .`
- `pmtiles.exe serve russia.pmtiles`
- `pmtiles.exe serve D:\...\russia.pmtiles`
- С флагами `--cors`, `--public-url`

Все варианты возвращают HTTP 404. Возможные причины:
1. Баг в версии 1.29.1
2. Проблемы с Windows путями
3. Требуется особая конфигурация

**Caddy решает все эти проблемы!**

## Преимущества Caddy + Docker

- ✅ **Один порт** (3000) для всего
- ✅ **Автоматический CORS**
- ✅ **Надежные Range requests**
- ✅ **Легкий запуск/остановка**
- ✅ **Изолированная среда**
- ✅ **Отличная производительность**
- ✅ **Подробное логирование**

## Дополнительно

### Загрузка локального файла

Демо поддерживает загрузку PMTiles файлов через File API (для файлов < 1GB):
1. Нажмите "Choose File"
2. Выберите .pmtiles файл
3. Карта автоматически перезагрузится

### Другие демо-файлы

Можете заменить russia.pmtiles на другие PMTiles файлы:
1. Скопируйте файл в `D:/DevTools/go-pmtiles_1.29.1_Windows_x86_64/`
2. Обновите `app.js`: измените `DEFAULT_PMTILES_URL`
3. Перезапустите браузер

---

**Готово!** Наслаждайтесь работой с PMTiles и векторными картами! 🗺️

---

## Доступ из локальной сети 🌐

### Открытие порта в Windows Firewall

Чтобы другие пользователи в вашей локальной сети могли получить доступ к карте:

#### 1. Запустите PowerShell скрипт

**Правой кнопкой на PowerShell → "Запуск от имени администратора"**

Затем выполните:
```powershell
cd f:\tele2\ProtomapDemo
.\open-firewall-port.ps1
```

Скрипт автоматически:
- ✅ Создаст правило в Windows Firewall для порта 3000
- ✅ Определит ваш IP адрес в локальной сети
- ✅ Покажет URL для доступа

#### 1.1. Проверка статуса порта

**Для проверки открыт ли порт (НЕ требует прав администратора):**

```powershell
cd f:\tele2\ProtomapDemo
.\check-firewall-port.ps1
```

Скрипт проверки покажет:
- ✅ Статус правила Firewall
- ✅ Прослушивается ли порт 3000
- ✅ Доступен ли порт на всех интерфейсах (0.0.0.0)
- ✅ Ваши IP адреса для доступа
- ✅ Итоговый статус готовности

#### 2. Альтернатива: Вручную через PowerShell

```powershell
# От администратора
New-NetFirewallRule -DisplayName "PMTiles Demo - Port 3000" -Direction Inbound -LocalPort 3000 -Protocol TCP -Action Allow
```

#### 3. Узнать свой IP адрес

```bash
ipconfig
```

Ищите строку **IPv4 Address** (обычно `192.168.x.x` или `10.x.x.x`)

#### 4. Другие пользователи открывают

Если ваш IP: `192.168.1.100`, то другие открывают:
```
http://192.168.1.100:3000
```

### Проверка доступности

**На вашей машине:**
```bash
netstat -an | findstr :3000
```

Должно показать:
```
TCP    0.0.0.0:3000           0.0.0.0:0              LISTENING
```

**С другого компьютера:**
```bash
curl http://192.168.1.100:3000
# или
telnet 192.168.1.100 3000
```

### Закрыть порт

```powershell
# От администратора
Remove-NetFirewallRule -DisplayName "PMTiles Demo - Port 3000"
```

### Важно

- Оба компьютера должны быть в **одной локальной сети** (один роутер/Wi-Fi)
- НЕ используйте `127.0.0.1` или `localhost` - только реальный IP из локальной сети
- Caddy уже настроен на прослушивание всех интерфейсов (`:3000` в Caddyfile)
