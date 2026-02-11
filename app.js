// PMTiles URL - используем IP адрес для доступа из локальной сети
// russia.pmtiles доступен через проксирование на том же порту
// const DEFAULT_PMTILES_URL = 'http://192.168.253.48:3000/russia.pmtiles';
const DEFAULT_PMTILES_URL = 'http://192.168.253.48:3000/20260202.pmtiles';
let PMTILES_URL = DEFAULT_PMTILES_URL;

// Координаты для центрирования карты (Москва для лучшей детализации)
const DEFAULT_CENTER = [37.6173, 55.7558]; // Москва
const DEFAULT_ZOOM = 7; // Zoom для видимости названий городов

// Переменная для хранения URL локального файла
let localFileURL = null;

// Базовый стиль для Protomaps
const PROTOMAPS_THEME = 'light'; // или 'dark', 'white', 'grayscale'

// Хранилище для инициализированных карт
let maps = {
    maplibre: null,
    'protomaps-leaflet': null,
    openlayers: null,
    'react-mapgl': null
};

// Инициализация при загрузке страницы
document.addEventListener('DOMContentLoaded', () => {
    initMenuHandlers();
    initFileUploadHandlers();
    initMapLibre();
});

// Обработчики для загрузки файлов
function initFileUploadHandlers() {
    const fileInput = document.getElementById('pmtiles-file');
    const resetBtn = document.getElementById('reset-btn');
    
    // Обработчик загрузки файла
    fileInput.addEventListener('change', async (e) => {
        const file = e.target.files[0];
        if (file && file.name.endsWith('.pmtiles')) {
            console.log('Загружен файл:', file.name, 'Размер:', (file.size / 1024 / 1024).toFixed(2), 'MB');
            
            try {
                // Для больших файлов используем FetchSource с File API
                // Создаем специальный источник для PMTiles
                const fileSource = {
                    getKey: () => file.name,
                    getMetadata: async () => {
                        // Читаем первые 16KB для метаданных
                        const headerData = await file.slice(0, 16384).arrayBuffer();
                        return headerData;
                    },
                    getBytes: async (offset, length) => {
                        const slice = file.slice(offset, offset + length);
                        return slice.arrayBuffer();
                    }
                };
                
                // Создаем PMTiles instance для локального файла
                const p = new pmtiles.PMTiles(fileSource);
                
                // Регистрируем в протоколе
                const protocol = new pmtiles.Protocol();
                protocol.add(p);
                
                // Используем ключ файла как URL
                PMTILES_URL = file.name;
                
                // Перезагружаем все карты
                reloadAllMaps();
                
                alert(`Файл "${file.name}" загружен! Размер: ${(file.size / 1024 / 1024).toFixed(2)} MB`);
            } catch (error) {
                console.error('Ошибка загрузки файла:', error);
                alert(`Ошибка загрузки файла: ${error.message}`);
            }
        } else {
            alert('Пожалуйста, выберите файл с расширением .pmtiles');
        }
    });
    
    // Обработчик сброса к демо файлу
    resetBtn.addEventListener('click', () => {
        PMTILES_URL = DEFAULT_PMTILES_URL;
        fileInput.value = '';
        
        // Перезагружаем все карты
        reloadAllMaps();
        
        alert('Сброшено к демо файлу.');
    });
}

// Функция для перезагрузки всех карт
function reloadAllMaps() {
    // Удаляем существующие карты
    if (maps.maplibre) {
        maps.maplibre.remove();
        maps.maplibre = null;
    }
    if (maps['protomaps-leaflet']) {
        maps['protomaps-leaflet'].remove();
        maps['protomaps-leaflet'] = null;
    }
    if (maps.openlayers) {
        maps.openlayers.setTarget(null);
        maps.openlayers = null;
    }
    if (maps['react-mapgl']) {
        maps['react-mapgl'].remove();
        maps['react-mapgl'] = null;
    }
    
    // Определяем какая карта сейчас активна
    const activeDemo = document.querySelector('.demo-section.active');
    if (activeDemo) {
        const demoType = activeDemo.id.replace('-demo', '');
        
        // Инициализируем активную карту заново
        switch(demoType) {
            case 'maplibre':
                initMapLibre();
                break;
            case 'protomaps-leaflet':
                initProtomapsLeaflet();
                break;
            case 'openlayers':
                initOpenLayers();
                break;
            case 'react-mapgl':
                initReactMapGL();
                break;
        }
    }
}

// Обработчики меню
function initMenuHandlers() {
    const menuItems = document.querySelectorAll('.menu-item');
    
    menuItems.forEach(item => {
        item.addEventListener('click', () => {
            const demoType = item.getAttribute('data-demo');
            switchDemo(demoType);
        });
    });
}

// Переключение между демо
function switchDemo(demoType) {
    // Обновление активного пункта меню
    document.querySelectorAll('.menu-item').forEach(item => {
        item.classList.remove('active');
        if (item.getAttribute('data-demo') === demoType) {
            item.classList.add('active');
        }
    });
    
    // Обновление активной секции
    document.querySelectorAll('.demo-section').forEach(section => {
        section.classList.remove('active');
    });
    document.getElementById(`${demoType}-demo`).classList.add('active');
    
    // Инициализация карты если еще не инициализирована
    if (!maps[demoType]) {
        switch(demoType) {
            case 'maplibre':
                initMapLibre();
                break;
            case 'protomaps-leaflet':
                initProtomapsLeaflet();
                break;
            case 'openlayers':
                initOpenLayers();
                break;
            case 'react-mapgl':
                initReactMapGL();
                break;
        }
    } else {
        // Обновление размера карты при переключении
        setTimeout(() => {
            if (demoType === 'maplibre' && maps.maplibre) {
                maps.maplibre.resize();
            } else if (demoType === 'protomaps-leaflet' && maps['protomaps-leaflet']) {
                maps['protomaps-leaflet'].invalidateSize();
            } else if (demoType === 'openlayers' && maps.openlayers) {
                maps.openlayers.updateSize();
            } else if (demoType === 'react-mapgl' && maps['react-mapgl']) {
                maps['react-mapgl'].resize();
            }
        }, 100);
    }
}

// ============== MapLibre GL JS ==============
function initMapLibre() {
    if (maps.maplibre) return;
    
    try {
        // Добавление протокола PMTiles
        let protocol = new pmtiles.Protocol();
        maplibregl.addProtocol("pmtiles", protocol.tile);
        
        // Создание карты
        maps.maplibre = new maplibregl.Map({
            container: 'maplibre-map',
            style: {
                version: 8,
                glyphs: 'https://demotiles.maplibre.org/font/{fontstack}/{range}.pbf',
                sources: {
                    protomaps: {
                        type: "vector",
                        url: `pmtiles://${PMTILES_URL}`,
                        attribution: '© <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors'
                    }
                },
                layers: [
                    {
                        id: "background",
                        type: "background",
                        paint: { "background-color": "#f5f5f5" }
                    },
                    {
                        id: "earth",
                        type: "fill",
                        source: "protomaps",
                        "source-layer": "earth",
                        paint: { 
                            "fill-color": "#e8e8e8",
                            "fill-opacity": 1
                        }
                    },
                    {
                        id: "water",
                        type: "fill",
                        source: "protomaps",
                        "source-layer": "water",
                        paint: { "fill-color": "#80deea" }
                    },
                    // Границы государств (kind = 'country') - толстые, сплошные, красные
                    {
                        id: "country-boundaries",
                        type: "line",
                        source: "protomaps",
                        "source-layer": "boundaries",
                        filter: ["==", ["get", "kind"], "country"],
                        paint: {
                            "line-color": "#ff0000",
                            "line-width": [
                                "interpolate",
                                ["linear"],
                                ["zoom"],
                                3, 2,
                                8, 3,
                                12, 4
                            ]
                        }
                    },
                    // Границы регионов (kind = 'region' или 'state' или kind_detail = 4) - тонкие, пунктирные, серые
                    {
                        id: "region-boundaries",
                        type: "line",
                        source: "protomaps",
                        "source-layer": "boundaries",
                        filter: ["any",
                            ["==", ["get", "kind"], "region"],
                            ["==", ["get", "kind"], "state"],
                            ["==", ["get", "kind_detail"], 4]
                        ],
                        paint: {
                            "line-color": "#42b371",
                            "line-width": [
                                "interpolate",
                                ["linear"],
                                ["zoom"],
                                3, 0.5,
                                8, 1,
                                12, 1.5
                            ],
                            "line-dasharray": [2, 2]
                        }
                    },
                    // Остальные границы - если есть
                    {
                        id: "other-boundaries",
                        type: "line",
                        source: "protomaps",
                        "source-layer": "boundaries",
                        filter: ["all",
                            ["!=", ["get", "kind"], "country"],
                            ["!=", ["get", "kind"], "region"],
                            ["!=", ["get", "kind"], "state"],
                            ["!=", ["get", "kind_detail"], 4]
                        ],
                        paint: {
                            "line-color": "#1e1bd4",
                            "line-width": 0.5
                        }
                    },
                    {
                        id: "roads",
                        type: "line",
                        source: "protomaps",
                        "source-layer": "roads",
                        paint: {
                            "line-color": "#ffffff",
                            "line-width": 2
                        }
                    },
                    {
                        id: "buildings",
                        type: "fill",
                        source: "protomaps",
                        "source-layer": "buildings",
                        paint: {
                            "fill-color": "#d0d0d0",
                            "fill-opacity": 0.7
                        }
                    },
                    {
                        id: "places",
                        type: "circle",
                        source: "protomaps",
                        "source-layer": "places",
                        paint: {
                            "circle-color": "#ff5252",
                            "circle-radius": 4
                        }
                    },
                    // Названия городов и населенных пунктов
                    {
                        id: "place-labels",
                        type: "symbol",
                        source: "protomaps",
                        "source-layer": "places",
                        layout: {
                            "text-field": ["get", "name"],
                            "text-size": [
                                "interpolate",
                                ["linear"],
                                ["zoom"],
                                3, 10,
                                6, 12,
                                10, 16,
                                13, 20
                            ],
                            "text-anchor": "top",
                            "text-offset": [0, 0.5],
                            "text-max-width": 8
                        },
                        paint: {
                            "text-color": "#000000",
                            "text-halo-color": "#ffffff",
                            "text-halo-width": 2,
                            "text-halo-blur": 1
                        }
                    },
                    // Названия дорог
                    {
                        id: "road-labels",
                        type: "symbol",
                        source: "protomaps",
                        "source-layer": "roads",
                        minzoom: 10,
                        layout: {
                            "text-field": ["get", "name"],
                            "text-size": 10,
                            "symbol-placement": "line",
                            "text-rotation-alignment": "map",
                            "text-pitch-alignment": "viewport"
                        },
                        paint: {
                            "text-color": "#666",
                            "text-halo-color": "#ffffff",
                            "text-halo-width": 2
                        }
                    }
                ]
            },
            center: DEFAULT_CENTER,
            zoom: DEFAULT_ZOOM
        });
        
        // Добавление контролов навигации
        maps.maplibre.addControl(new maplibregl.NavigationControl());
        
        // Добавление диагностики - клик по границам и странам для проверки атрибутов
        maps.maplibre.on('click', 'earth', (e) => {
            console.log('=== АТРИБУТЫ СТРАНЫ (earth) ===');
            console.log(e.features[0].properties);
        });
        
        maps.maplibre.on('click', 'country-boundaries', (e) => {
            console.log('=== АТРИБУТЫ ГРАНИЦЫ (country-boundaries) ===');
            console.log(e.features[0].properties);
        });
        
        maps.maplibre.on('click', 'region-boundaries', (e) => {
            console.log('=== АТРИБУТЫ ГРАНИЦЫ (region-boundaries) ===');
            console.log(e.features[0].properties);
        });
        
        maps.maplibre.on('click', 'other-boundaries', (e) => {
            console.log('=== АТРИБУТЫ ГРАНИЦЫ (other-boundaries) ===');
            console.log(e.features[0].properties);
        });
        
        // Вывести все доступные слои
        maps.maplibre.on('load', () => {
            console.log('=== ДОСТУПНЫЕ SOURCE-LAYERS ===');
            const style = maps.maplibre.getStyle();
            if (style && style.layers) {
                const sourceLayers = new Set();
                style.layers.forEach(layer => {
                    if (layer['source-layer']) {
                        sourceLayers.add(layer['source-layer']);
                    }
                });
                console.log('Source layers:', Array.from(sourceLayers));
            }
        });
        
        console.log('MapLibre GL инициализирован');
    } catch (error) {
        console.error('Ошибка инициализации MapLibre GL:', error);
    }
}

// ============== Protomaps Leaflet ==============
function initProtomapsLeaflet() {
    if (maps['protomaps-leaflet']) return;
    
    try {
        // Создание карты
        maps['protomaps-leaflet'] = L.map('protomaps-leaflet-map').setView([DEFAULT_CENTER[1], DEFAULT_CENTER[0]], DEFAULT_ZOOM);
        
        // Использование protomaps-leaflet плагина согласно документации
        // https://docs.protomaps.com/pmtiles/leaflet
        
        // Проверяем доступные API
        console.log('Checking for protomaps-leaflet...');
        console.log('window.protomapsL:', typeof window.protomapsL);
        console.log('window.protomaps:', typeof window.protomaps);
        
        // Используем API согласно документации protomaps-leaflet
        // API: protomapsL.leafletLayer()
        if (typeof window.protomapsL !== 'undefined') {
            const layer = window.protomapsL.leafletLayer({
                url: PMTILES_URL,
                theme: PROTOMAPS_THEME
            });
            maps['protomaps-leaflet'].addLayer(layer);
            console.log('Protomaps Leaflet с PMTiles инициализирован');
        } else {
            throw new Error('protomaps-leaflet библиотека не загружена. Убедитесь что скрипт загружен.');
        }
    } catch (error) {
        console.error('Ошибка инициализации Protomaps Leaflet:', error);
        console.error('Детали ошибки:', error.message, error.stack);
    }
}

// ============== OpenLayers ==============
function initOpenLayers() {
    if (maps.openlayers) return;
    
    try {
        console.log('Инициализация OpenLayers с PMTiles...');
        
        // Создаем PMTiles instance
        const p = new pmtiles.PMTiles(PMTILES_URL);
        
        // Регистрируем в протоколе
        const protocol = new pmtiles.Protocol();
        protocol.add(p);
        
        // Создаем источник векторных тайлов
        const vectorSource = new ol.source.VectorTile({
            format: new ol.format.MVT(),
            url: 'pmtiles://' + PMTILES_URL + '/{z}/{x}/{y}',
            tileLoadFunction: async function(tile, url) {
                try {
                    // Парсим координаты из URL
                    const match = url.match(/\/(\d+)\/(\d+)\/(\d+)$/);
                    if (!match) {
                        console.error('Неверный формат URL:', url);
                        return;
                    }
                    
                    const z = parseInt(match[1]);
                    const x = parseInt(match[2]);
                    const y = parseInt(match[3]);
                    
                    console.log(`Загрузка тайла: z=${z}, x=${x}, y=${y}`);
                    
                    // Загружаем тайл напрямую из PMTiles
                    const data = await p.getZxy(z, x, y);
                    
                    if (data) {
                        const format = tile.getFormat();
                        const features = format.readFeatures(data.data, {
                            extent: tile.getExtent(),
                            featureProjection: 'EPSG:3857'
                        });
                        tile.setFeatures(features);
                        console.log(`Тайл загружен: ${features.length} features`);
                    } else {
                        console.warn(`Тайл не найден: z=${z}, x=${x}, y=${y}`);
                    }
                } catch (error) {
                    console.error('Ошибка загрузки тайла:', error);
                }
            }
        });

        // Создаем стили для векторного слоя
        const vectorLayer = new ol.layer.VectorTile({
            source: vectorSource,
            style: function(feature) {
                const layerName = feature.get('layer');
                const type = feature.getType();
                
                // Вода
                if (layerName === 'water') {
                    return new ol.style.Style({
                        fill: new ol.style.Fill({
                            color: 'rgba(170, 211, 223, 0.8)'
                        })
                    });
                }
                
                // Дороги
                if (layerName === 'roads' || layerName === 'transportation') {
                    const kind = feature.get('kind') || feature.get('class');
                    let width = 1;
                    if (kind === 'highway' || kind === 'motorway') width = 3;
                    else if (kind === 'major_road' || kind === 'primary') width = 2;
                    
                    return new ol.style.Style({
                        stroke: new ol.style.Stroke({
                            color: '#ffffff',
                            width: width
                        })
                    });
                }
                
                // Здания
                if (layerName === 'buildings') {
                    return new ol.style.Style({
                        fill: new ol.style.Fill({
                            color: 'rgba(180, 180, 180, 0.6)'
                        }),
                        stroke: new ol.style.Stroke({
                            color: '#999',
                            width: 1
                        })
                    });
                }
                
                // Landuse
                if (layerName === 'landuse') {
                    return new ol.style.Style({
                        fill: new ol.style.Fill({
                            color: 'rgba(200, 230, 200, 0.4)'
                        })
                    });
                }
                
                // Места
                if (layerName === 'places') {
                    return new ol.style.Style({
                        image: new ol.style.Circle({
                            radius: 3,
                            fill: new ol.style.Fill({
                                color: '#ff5252'
                            })
                        })
                    });
                }
                
                // Дефолтный стиль для отладки - показываем все
                return new ol.style.Style({
                    fill: new ol.style.Fill({
                        color: 'rgba(200, 200, 200, 0.1)'
                    }),
                    stroke: new ol.style.Stroke({
                        color: '#ccc',
                        width: 1
                    })
                });
            }
        });

        // Создаем карту
        maps.openlayers = new ol.Map({
            target: 'openlayers-map',
            layers: [vectorLayer],
            view: new ol.View({
                center: ol.proj.fromLonLat(DEFAULT_CENTER),
                zoom: DEFAULT_ZOOM
            }),
            background: '#f0f0f0'
        });

        // Добавляем контролы
        maps.openlayers.addControl(new ol.control.FullScreen());
        maps.openlayers.addControl(new ol.control.ScaleLine());

        console.log('OpenLayers с PMTiles инициализирован успешно');
    } catch (error) {
        console.error('Ошибка инициализации OpenLayers:', error);
        console.error('Детали:', error.message, error.stack);
    }
}

// ============== React-Map-GL ==============
function initReactMapGL() {
    if (maps['react-mapgl']) return;
    
    try {
        console.log('Инициализация React-Map-GL...');
        
        // React-Map-GL требует React и MapLibre
        // Упрощенная демонстрация без полного React приложения
        const container = document.getElementById('react-mapgl-container');
        
        // Используем maplibre-gl напрямую для упрощенной демонстрации
        const protocol = new pmtiles.Protocol();
        maplibregl.addProtocol("pmtiles", protocol.tile);
        
        const map = new maplibregl.Map({
            container: container,
            style: {
                version: 8,
                glyphs: 'https://demotiles.maplibre.org/font/{fontstack}/{range}.pbf',
                sources: {
                    protomaps: {
                        type: "vector",
                        url: `pmtiles://${PMTILES_URL}`,
                        attribution: '© OpenStreetMap'
                    }
                },
                layers: [
                    {
                        id: "background",
                        type: "background",
                        paint: { "background-color": "#f0f0f0" }
                    },
                    {
                        id: "water",
                        type: "fill",
                        source: "protomaps",
                        "source-layer": "water",
                        paint: { "fill-color": "#a8ddf0" }
                    },
                    // Границы
                    {
                        id: "boundaries",
                        type: "line",
                        source: "protomaps",
                        "source-layer": "boundaries",
                        paint: {
                            "line-color": "#ff6b6b",
                            "line-width": 2,
                            "line-dasharray": [3, 2]
                        }
                    },
                    // Дороги
                    {
                        id: "roads",
                        type: "line",
                        source: "protomaps",
                        "source-layer": "roads",
                        paint: {
                            "line-color": "#ffffff",
                            "line-width": 2
                        }
                    },
                    // Города
                    {
                        id: "places",
                        type: "circle",
                        source: "protomaps",
                        "source-layer": "places",
                        paint: {
                            "circle-color": "#ff5252",
                            "circle-radius": 4
                        }
                    },
                    // Названия городов
                    {
                        id: "place-labels",
                        type: "symbol",
                        source: "protomaps",
                        "source-layer": "places",
                        layout: {
                            "text-field": ["get", "name"],
                            "text-size": 14
                        },
                        paint: {
                            "text-color": "#000000",
                            "text-halo-color": "#ffffff",
                            "text-halo-width": 2
                        }
                    }
                ]
            },
            center: DEFAULT_CENTER,
            zoom: DEFAULT_ZOOM
        });
        
        maps['react-mapgl'] = map;
        console.log('React-Map-GL демонстрация инициализирована');
    } catch (error) {
        console.error('Ошибка инициализации React-Map-GL:', error);
    }
}

// Очистка при выгрузке страницы
window.addEventListener('beforeunload', () => {
    if (maps.maplibre) {
        maps.maplibre.remove();
    }
    if (maps['protomaps-leaflet']) {
        maps['protomaps-leaflet'].remove();
    }
    if (maps.openlayers) {
        maps.openlayers.setTarget(null);
    }
    if (maps['react-mapgl']) {
        maps['react-mapgl'].remove();
    }
});
