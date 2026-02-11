# Извлечение России из countries.geojson
$content = Get-Content russia.geojson -Raw | ConvertFrom-Json

# Найти Россию
$russia = $content.features | Where-Object { 
    $_.properties.NAME -match 'Russia' -or
    $_.properties.ADMIN -match 'Russia' -or 
    $_.properties.ADMIN_A3 -eq 'RUS' -or
    $_.properties.ISO_A3 -eq 'RUS'
} | Select-Object -First 1

# Создать новый GeoJSON только с Россией
$russiaGeoJson = @{
    type = "FeatureCollection"
    features = @($russia)
} | ConvertTo-Json -Depth 100

# Сохранить в файл
$russiaGeoJson | Out-File -FilePath "russia-only.geojson" -Encoding UTF8

Write-Host "Russia extracted successfully to russia-only.geojson"
Write-Host "Properties: $($russia.properties.ADMIN)"
