# Diagnostika problem s podklucheniem k portu 3000
# Ispolzuyte etot skript pri oshibke ERR_CONNECTION_REFUSED

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  Diagnostika podklucheniya k portu 3000" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

$allOk = $true

# 1. Proverka Docker konteinera
Write-Host "[1] Proverka Docker konteinera..." -ForegroundColor Yellow
Write-Host ""

$caddyContainer = docker ps --filter "name=pmtiles-caddy" --format "{{.Names}}" 2>$null

if ($caddyContainer -eq "pmtiles-caddy") {
    Write-Host "    OK: Konteiner pmtiles-caddy zapuschen" -ForegroundColor Green
    $containerStatus = docker ps --filter "name=pmtiles-caddy" --format "{{.Status}}"
    Write-Host "    Status: $containerStatus" -ForegroundColor Gray
} else {
    Write-Host "    ERROR: Konteiner pmtiles-caddy NE zapuschen!" -ForegroundColor Red
    Write-Host ""
    Write-Host "    RESHENIE: Zapustite Docker konteiner:" -ForegroundColor Yellow
    Write-Host "    cd f:\tele2\ProtomapDemo" -ForegroundColor Gray
    Write-Host "    docker compose up -d" -ForegroundColor Gray
    Write-Host ""
    $allOk = $false
}

Write-Host ""

# 2. Proverka prosluchivaniya porta
Write-Host "[2] Proverka chto port 3000 proslushivaetsya..." -ForegroundColor Yellow
Write-Host ""

$listening = Get-NetTCPConnection -LocalPort 3000 -State Listen -ErrorAction SilentlyContinue

if ($listening) {
    Write-Host "    OK: Port 3000 proslushivaetsya" -ForegroundColor Green
    
    foreach ($conn in $listening) {
        $localAddr = $conn.LocalAddress
        $localPort = $conn.LocalPort
        
        Write-Host "    Adres: ${localAddr}:${localPort}" -ForegroundColor Gray
        
        # KRITICHNO: Proveryaem chto slushaet na 0.0.0.0 (vse interfeisy)
        if ($localAddr -eq "0.0.0.0" -or $localAddr -eq "::") {
            Write-Host "    OK: Port dostupen na VSEKH interfeisakh (0.0.0.0)" -ForegroundColor Green
        } else {
            Write-Host "    ERROR: Port slushaet tolko na $localAddr" -ForegroundColor Red
            Write-Host "    Dlya dostupa iz seti nuzhen 0.0.0.0!" -ForegroundColor Red
            Write-Host ""
            Write-Host "    RESHENIE: Proveryte docker-compose.yml:" -ForegroundColor Yellow
            Write-Host "    ports: '3000:3000' (ne '127.0.0.1:3000:3000')" -ForegroundColor Gray
            Write-Host ""
            $allOk = $false
        }
        
        # Pokazat process
        try {
            $process = Get-Process -Id $conn.OwningProcess -ErrorAction SilentlyContinue
            if ($process) {
                Write-Host "    Process: $($process.ProcessName) (PID: $($conn.OwningProcess))" -ForegroundColor Gray
            }
        } catch {
            Write-Host "    Process: PID $($conn.OwningProcess)" -ForegroundColor Gray
        }
    }
} else {
    Write-Host "    ERROR: Port 3000 NE proslushivaetsya!" -ForegroundColor Red
    Write-Host ""
    Write-Host "    RESHENIE: Zapustite Caddy:" -ForegroundColor Yellow
    Write-Host "    docker compose up -d" -ForegroundColor Gray
    Write-Host ""
    $allOk = $false
}

Write-Host ""

# 3. Proverka Firewall
Write-Host "[3] Proverka pravila Windows Firewall..." -ForegroundColor Yellow
Write-Host ""

$ruleName = "PMTiles Demo - Port 3000"

try {
    $firewallRule = Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue
    
    if ($firewallRule) {
        $enabled = $firewallRule.Enabled
        $action = $firewallRule.Action
        
        if ($enabled -eq "True" -and $action -eq "Allow") {
            Write-Host "    OK: Pravilo Firewall naideno i aktivno" -ForegroundColor Green
            Write-Host "    Deystvie: $action, Vklucheno: $enabled" -ForegroundColor Gray
        } else {
            Write-Host "    ERROR: Pravilo naideno, no ne aktivno!" -ForegroundColor Red
            Write-Host "    Deystvie: $action, Vklucheno: $enabled" -ForegroundColor Gray
            Write-Host ""
            Write-Host "    RESHENIE: Peresozdayte pravilo:" -ForegroundColor Yellow
            Write-Host "    .\open-firewall-port.ps1" -ForegroundColor Gray
            Write-Host ""
            $allOk = $false
        }
    } else {
        Write-Host "    ERROR: Pravilo Firewall NE naideno!" -ForegroundColor Red
        Write-Host ""
        Write-Host "    RESHENIE: Sozdayte pravilo Firewall:" -ForegroundColor Yellow
        Write-Host "    .\open-firewall-port.ps1" -ForegroundColor Gray
        Write-Host ""
        $allOk = $false
    }
} catch {
    Write-Host "    WARNING: Nedostatochno prav dlya proverki Firewall" -ForegroundColor Yellow
    Write-Host "    Zapustite ot administratora dlya polnoy diagnostiki" -ForegroundColor Yellow
}

Write-Host ""

# 4. Poluchenie IP adresov
Write-Host "[4] Vashi IP adresa..." -ForegroundColor Yellow
Write-Host ""

$ipAddresses = Get-NetIPAddress -AddressFamily IPv4 | Where-Object {
    $_.IPAddress -ne '127.0.0.1' -and 
    $_.PrefixOrigin -ne 'WellKnown'
}

if ($ipAddresses.Count -eq 0) {
    Write-Host "    ERROR: IP adresa ne naydeny" -ForegroundColor Red
} else {
    Write-Host "    Ispolzuyte ODIN iz etikh adresov:" -ForegroundColor White
    Write-Host ""
    
    foreach ($ip in $ipAddresses) {
        $adapter = Get-NetAdapter | Where-Object { $_.ifIndex -eq $ip.InterfaceIndex }
        $status = $adapter.Status
        $isUp = ($status -eq "Up")
        
        if ($isUp) {
            Write-Host "    OK [$($adapter.Name)] - $status" -ForegroundColor Green
            Write-Host "      http://$($ip.IPAddress):3000" -ForegroundColor Cyan
        } else {
            Write-Host "    -- [$($adapter.Name)] - $status" -ForegroundColor Gray
            Write-Host "      http://$($ip.IPAddress):3000" -ForegroundColor Gray
        }
        Write-Host ""
    }
    
    Write-Host "    VAZHNO: Ispolzuyte adres ot AKTIVNOGO adaptera" -ForegroundColor Yellow
    Write-Host "    NE ispolzuyte 127.0.0.1 ili localhost" -ForegroundColor Yellow
}

Write-Host ""

# 5. Test lokalnogo podklucheniya
Write-Host "[5] Test lokalnogo podklucheniya..." -ForegroundColor Yellow
Write-Host ""

if ($listening) {
    try {
        $response = Invoke-WebRequest -Uri "http://localhost:3000" -Method Head -TimeoutSec 5 -ErrorAction Stop
        Write-Host "    OK: Lokalnoe podkluchenie rabotaet (HTTP $($response.StatusCode))" -ForegroundColor Green
    } catch {
        Write-Host "    ERROR: Lokalnoe podkluchenie ne rabotaet!" -ForegroundColor Red
        Write-Host "    Oshibka: $($_.Exception.Message)" -ForegroundColor Red
        $allOk = $false
    }
} else {
    Write-Host "    SKIP: Propuscheno (port ne proslushivaetsya)" -ForegroundColor Gray
}

Write-Host ""

# 6. Itogovyy status
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  ITOGOVAYA DIAGNOSTIKA:" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

if ($allOk) {
    Write-Host "  OK: Docker zapuschen" -ForegroundColor Green
    Write-Host "  OK: Port proslushivaetsya na 0.0.0.0:3000" -ForegroundColor Green
    Write-Host "  OK: Firewall pravilo aktivno" -ForegroundColor Green
    Write-Host "  OK: Podkluchenie rabotaet lokalno" -ForegroundColor Green
    Write-Host ""
    Write-Host "  SUCCESS: VSYO NASTROENO PRAVILNO!" -ForegroundColor Green
    Write-Host ""
    Write-Host "  Esli drugoy kompyuter vsyo ravno ne mozhet podkluchitsya:" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  1. Ubeditesnchto oba kompyutera v ODNOY seti" -ForegroundColor White
    Write-Host "     - Odin router/Wi-Fi" -ForegroundColor Gray
    Write-Host "     - Odna podsett (192.168.x.x)" -ForegroundColor Gray
    Write-Host ""
    Write-Host "  2. Ispolzuyte PRAVILNYY IP adres (sm. vyshe)" -ForegroundColor White
    Write-Host "     - Ot AKTIVNOGO setevogo adaptera" -ForegroundColor Gray
    Write-Host "     - NE 127.0.0.1, NE localhost" -ForegroundColor Gray
    Write-Host ""
    Write-Host "  3. Proveryte na DRUGOM kompyutere:" -ForegroundColor White
    Write-Host "     ping VASH_IP" -ForegroundColor Gray
    Write-Host "     telnet VASH_IP 3000" -ForegroundColor Gray
    Write-Host ""
} else {
    Write-Host "  WARNING: NAYDENY PROBLEMY (sm. vyshe)" -ForegroundColor Red
    Write-Host ""
    Write-Host "  Ispravte naydennye problemy i zapustite snova:" -ForegroundColor Yellow
    Write-Host "  .\diagnose-connection.ps1" -ForegroundColor Gray
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# 7. Dopolnitelnye komandy dlya proverki na DRUGOM kompyutere
Write-Host "Komandy dlya proverki S DRUGOGO kompyutera:" -ForegroundColor Yellow
Write-Host ""
Write-Host "  # Proverit dostupnost khosta:" -ForegroundColor Gray
Write-Host "  ping VASH_IP" -ForegroundColor Gray
Write-Host ""
Write-Host "  # Proverit dostupnost porta:" -ForegroundColor Gray
Write-Host "  telnet VASH_IP 3000" -ForegroundColor Gray
Write-Host "  # ili" -ForegroundColor Gray
Write-Host "  Test-NetConnection -ComputerName VASH_IP -Port 3000" -ForegroundColor Gray
Write-Host ""
Write-Host "  # Poprobovat cherez curl:" -ForegroundColor Gray
Write-Host "  curl http://VASH_IP:3000" -ForegroundColor Gray
Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""
pause
