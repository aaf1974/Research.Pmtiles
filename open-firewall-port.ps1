# Скрипт для открытия порта 3000 в Windows Firewall
# Требует прав администратора!

# Проверка прав администратора
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
    Write-Host "============================================" -ForegroundColor Red
    Write-Host "ОШИБКА: Требуются права администратора!" -ForegroundColor Red
    Write-Host "============================================" -ForegroundColor Red
    Write-Host ""
    Write-Host "Запустите PowerShell от имени администратора:" -ForegroundColor Yellow
    Write-Host "1. Правой кнопкой на PowerShell" -ForegroundColor Yellow
    Write-Host "2. 'Запуск от имени администратора'" -ForegroundColor Yellow
    Write-Host ""
    pause
    exit 1
}

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  Открытие порта 3000 для PMTiles Demo" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# Имя правила
$ruleName = "PMTiles Demo - Port 3000"

# Проверка существующего правила
Write-Host "Проверка существующих правил..." -ForegroundColor Yellow
$existingRule = Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue

if ($existingRule) {
    Write-Host "Правило '$ruleName' уже существует!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Хотите пересоздать правило? (Y/N): " -NoNewline -ForegroundColor Yellow
    $answer = Read-Host
    
    if ($answer -eq 'Y' -or $answer -eq 'y') {
        Write-Host "Удаление старого правила..." -ForegroundColor Yellow
        Remove-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue
        Write-Host "Старое правило удалено." -ForegroundColor Green
    } else {
        Write-Host "Используется существующее правило." -ForegroundColor Green
        Write-Host ""
        Write-Host "Порт 3000 уже открыт!" -ForegroundColor Green
        Write-Host ""
        
        # Показать IP адреса
        Write-Host "============================================" -ForegroundColor Cyan
        Write-Host "  Ваши IP адреса для доступа:" -ForegroundColor Cyan
        Write-Host "============================================" -ForegroundColor Cyan
        
        $ipAddresses = Get-NetIPAddress -AddressFamily IPv4 | Where-Object {
            $_.IPAddress -ne '127.0.0.1' -and 
            $_.PrefixOrigin -ne 'WellKnown'
        }
        
        foreach ($ip in $ipAddresses) {
            Write-Host ""
            Write-Host "  http://$($ip.IPAddress):3000" -ForegroundColor Green
        }
        
        Write-Host ""
        Write-Host "============================================" -ForegroundColor Cyan
        pause
        exit 0
    }
}

# Создание нового правила
Write-Host ""
Write-Host "Создание правила Firewall..." -ForegroundColor Yellow

try {
    New-NetFirewallRule `
        -DisplayName $ruleName `
        -Description "Разрешает входящие подключения на порт 3000 для PMTiles Demo приложения" `
        -Direction Inbound `
        -LocalPort 3000 `
        -Protocol TCP `
        -Action Allow `
        -Profile Domain,Private,Public `
        -Enabled True `
        -ErrorAction Stop | Out-Null
    
    Write-Host "✓ Правило успешно создано!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Порт 3000 теперь открыт для входящих подключений." -ForegroundColor Green
} catch {
    Write-Host "✗ Ошибка при создании правила:" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    Write-Host ""
    pause
    exit 1
}

# Получение IP адресов
Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  Ваши IP адреса для доступа:" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan

$ipAddresses = Get-NetIPAddress -AddressFamily IPv4 | Where-Object {
    $_.IPAddress -ne '127.0.0.1' -and 
    $_.PrefixOrigin -ne 'WellKnown'
}

if ($ipAddresses.Count -eq 0) {
    Write-Host ""
    Write-Host "  Не удалось определить IP адрес." -ForegroundColor Red
    Write-Host "  Выполните команду 'ipconfig' вручную." -ForegroundColor Yellow
} else {
    Write-Host ""
    Write-Host "Другие пользователи в локальной сети могут открыть:" -ForegroundColor White
    Write-Host ""
    
    foreach ($ip in $ipAddresses) {
        $adapter = Get-NetAdapter | Where-Object { $_.ifIndex -eq $ip.InterfaceIndex }
        Write-Host "  [$($adapter.Name)]" -ForegroundColor Gray
        Write-Host "  http://$($ip.IPAddress):3000" -ForegroundColor Green
        Write-Host ""
    }
}

Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Проверка правила:" -ForegroundColor Yellow
Write-Host "  Get-NetFirewallRule -DisplayName '$ruleName'" -ForegroundColor Gray
Write-Host ""
Write-Host "Удаление правила:" -ForegroundColor Yellow
Write-Host "  Remove-NetFirewallRule -DisplayName '$ruleName'" -ForegroundColor Gray
Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Готово! Нажмите любую клавишу для выхода..." -ForegroundColor Green
pause
