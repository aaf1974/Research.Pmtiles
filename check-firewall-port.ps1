# Скрипт для проверки состояния порта 3000
# НЕ требует прав администратора

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  Проверка порта 3000 и Firewall" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

$port = 3000
$ruleName = "PMTiles Demo - Port 3000"

# 1. Проверка правила Firewall
Write-Host "[1] Проверка правила Windows Firewall..." -ForegroundColor Yellow
Write-Host ""

try {
    $firewallRule = Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue
    
    if ($firewallRule) {
        Write-Host "    ✓ Правило Firewall найдено" -ForegroundColor Green
        Write-Host "    Имя: $($firewallRule.DisplayName)" -ForegroundColor Gray
        Write-Host "    Статус: $($firewallRule.Enabled)" -ForegroundColor Gray
        Write-Host "    Действие: $($firewallRule.Action)" -ForegroundColor Gray
        
        if ($firewallRule.Enabled -eq "True" -and $firewallRule.Action -eq "Allow") {
            Write-Host "    ✓ Правило активно и разрешает подключения" -ForegroundColor Green
        } else {
            Write-Host "    ✗ Правило неактивно или блокирует!" -ForegroundColor Red
        }
    } else {
        Write-Host "    ✗ Правило Firewall НЕ найдено" -ForegroundColor Red
        Write-Host "    Запустите: .\open-firewall-port.ps1" -ForegroundColor Yellow
    }
} catch {
    Write-Host "    ! Недостаточно прав для проверки Firewall" -ForegroundColor Yellow
    Write-Host "    Запустите PowerShell от администратора" -ForegroundColor Yellow
}

Write-Host ""

# 2. Проверка что порт прослушивается
Write-Host "[2] Проверка что порт $port прослушивается..." -ForegroundColor Yellow
Write-Host ""

$listening = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue

if ($listening) {
    Write-Host "    ✓ Порт $port прослушивается (LISTENING)" -ForegroundColor Green
    
    foreach ($conn in $listening) {
        Write-Host "    Адрес: $($conn.LocalAddress):$($conn.LocalPort)" -ForegroundColor Gray
        
        try {
            $process = Get-Process -Id $conn.OwningProcess -ErrorAction SilentlyContinue
            Write-Host "    Процесс: $($process.ProcessName) (PID: $($conn.OwningProcess))" -ForegroundColor Gray
        } catch {
            Write-Host "    Процесс: PID $($conn.OwningProcess)" -ForegroundColor Gray
        }
    }
    
    # Проверяем слушает ли на 0.0.0.0 (все интерфейсы)
    $allInterfaces = $listening | Where-Object { $_.LocalAddress -eq "0.0.0.0" -or $_.LocalAddress -eq "::" }
    if ($allInterfaces) {
        Write-Host "    ✓ Порт доступен на всех интерфейсах (0.0.0.0)" -ForegroundColor Green
    } else {
        Write-Host "    ! Порт слушает только на localhost" -ForegroundColor Yellow
        Write-Host "    Для доступа из сети нужен 0.0.0.0" -ForegroundColor Yellow
    }
} else {
    Write-Host "    ✗ Порт $port НЕ прослушивается" -ForegroundColor Red
    Write-Host "    Запустите Caddy: docker compose up -d" -ForegroundColor Yellow
}

Write-Host ""

# 3. Получение IP адресов
Write-Host "[3] Ваши IP адреса для доступа из локальной сети..." -ForegroundColor Yellow
Write-Host ""

$ipAddresses = Get-NetIPAddress -AddressFamily IPv4 | Where-Object {
    $_.IPAddress -ne '127.0.0.1' -and 
    $_.PrefixOrigin -ne 'WellKnown'
}

if ($ipAddresses.Count -eq 0) {
    Write-Host "    ✗ IP адреса не найдены" -ForegroundColor Red
} else {
    foreach ($ip in $ipAddresses) {
        $adapter = Get-NetAdapter | Where-Object { $_.ifIndex -eq $ip.InterfaceIndex }
        $status = if ($adapter.Status -eq "Up") { "✓" } else { "✗" }
        
        Write-Host "    $status [$($adapter.Name)] - $($adapter.Status)" -ForegroundColor $(if ($adapter.Status -eq "Up") { "Green" } else { "Gray" })
        Write-Host "      http://$($ip.IPAddress):$port" -ForegroundColor $(if ($adapter.Status -eq "Up") { "Cyan" } else { "Gray" })
    }
}

Write-Host ""

# 4. Итоговый статус
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  ИТОГО:" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

$allGood = $true

if (-not $firewallRule) {
    Write-Host "  ✗ Firewall: правило НЕ создано" -ForegroundColor Red
    $allGood = $false
} else {
    Write-Host "  ✓ Firewall: порт открыт" -ForegroundColor Green
}

if (-not $listening) {
    Write-Host "  ✗ Сервер: порт НЕ прослушивается" -ForegroundColor Red
    $allGood = $false
} else {
    Write-Host "  ✓ Сервер: порт прослушивается" -ForegroundColor Green
}

Write-Host ""

if ($allGood) {
    Write-Host "  🎉 ВСЁ ГОТОВО! Порт доступен из локальной сети!" -ForegroundColor Green
} else {
    Write-Host "  ⚠️  Требуются дополнительные действия (см. выше)" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# 5. Дополнительные команды для проверки
Write-Host "Дополнительные команды для проверки:" -ForegroundColor Yellow
Write-Host ""
Write-Host "  # Проверить все правила Firewall для порта 3000:" -ForegroundColor Gray
Write-Host "  Get-NetFirewallPortFilter -LocalPort 3000 | Get-NetFirewallRule" -ForegroundColor Gray
Write-Host ""
Write-Host "  # Проверить все подключения на порту 3000:" -ForegroundColor Gray
Write-Host "  Get-NetTCPConnection -LocalPort 3000" -ForegroundColor Gray
Write-Host ""
Write-Host "  # Проверить через netstat:" -ForegroundColor Gray
Write-Host "  netstat -an | findstr :3000" -ForegroundColor Gray
Write-Host ""
Write-Host "  # Протестировать с другого компьютера:" -ForegroundColor Gray
Write-Host "  curl http://ВАШ_IP:3000" -ForegroundColor Gray
Write-Host "  telnet ВАШ_IP 3000" -ForegroundColor Gray
Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""
pause
