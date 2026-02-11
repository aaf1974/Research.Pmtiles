# Check GeoJSON structure
$content = Get-Content russia.geojson -Raw | ConvertFrom-Json

Write-Host "Total features: $($content.features.Count)"
Write-Host ""

# Show first 5 countries
Write-Host "First 5 countries:"
for ($i = 0; $i -lt 5; $i++) {
    $props = $content.features[$i].properties
    Write-Host "[$i] ADMIN: $($props.ADMIN), ADMIN_A3: $($props.ADMIN_A3), NAME: $($props.NAME)"
}

Write-Host ""
Write-Host "Searching for Russia..."

# Search for Russia
$russia = $null
foreach ($feature in $content.features) {
    $props = $feature.properties
    if ($props.ADMIN -like "*Russia*" -or 
        $props.NAME -like "*Russia*" -or 
        $props.ADMIN_A3 -eq "RUS" -or
        $props.ISO_A3 -eq "RUS") {
        $russia = $feature
        Write-Host "Found!"
        Write-Host "  ADMIN: $($props.ADMIN)"
        Write-Host "  NAME: $($props.NAME)"
        Write-Host "  ADMIN_A3: $($props.ADMIN_A3)"
        Write-Host "  ISO_A3: $($props.ISO_A3)"
        break
    }
}

if ($null -eq $russia) {
    Write-Host "Russia not found!"
}
