https://habr.com/ru/companies/ruvds/articles/786698/
https://docs.protomaps.com/pmtiles/cli#convert

где брать карты:
- Сайт maps.protomaps.com использует данные из OpenStreetMap (OSM). 
https://maps.protomaps.com/builds/


дока по утилите:
https://docs.protomaps.com/pmtiles/cli

оценка загрузки:
./pmtiles.exe extract https://build.protomaps.com/20260116.pmtiles russia.pmtiles --bbox=19.6,41.1,190.4,81.8 --maxzoom=13 --dry-run

загрузка:
./pmtiles.exe extract https://build.protomaps.com/20260116.pmtiles russia.pmtiles --bbox=19.6,41.1,190.4,81.8 --maxzoom=13
curl.exe -L -C - -O https://build.protomaps.com/20260116.pmtiles

запуск сервера (не работат :( ):
./pmtiles.exe serve D:\DevTools\go-pmtiles_1.29.1_Windows_x86_64\russia.pmtiles

вырезать по границам:
./pmtiles.exe extract 20260202.pmtiles 20260202_russia.pmtiles --region=russia-only.geojson


ogr2ogr
- установка с QGIS https://qgis.org/download

- запуск (не правильный):
"D:\Program Files\QGIS 3.44.7\bin\ogr2ogr.exe" -f PMTiles 20260202_russia_ogr.pmtiles 20260202.pmtiles -clipsrc russia-only.geojson

- запуск 
В папке с установленной QGIS всегда есть файл o4w_env.bat (или аналогичный), который автоматически настраивает все пути только для текущей сессии консоли.
Откройте обычную командную строку (cmd).
Выполните инициализацию окружения:
cmd
```
call "D:\Program Files\QGIS 3.44.7\bin\o4w_env.bat"
```

Теперь запускайте команду напрямую (путь к exe уже будет в памяти):
```
ogr2ogr -f PMTiles "D:\DevTools\go-pmtiles_1.29.1_Windows_x86_64\20260202_russia_ogr.pmtiles" "D:\DevTools\go-pmtiles_1.29.1_Windows_x86_64\20260202.pmtiles" -clipsrc "D:\DevTools\go-pmtiles_1.29.1_Windows_x86_64\russia-only.geojson"
```