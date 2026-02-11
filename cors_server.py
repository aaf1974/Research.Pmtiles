#!/usr/bin/env python3
"""
CORS HTTP сервер для PMTiles Demo
Раздает статические файлы демо и PMTiles файлы с поддержкой CORS и Range requests
"""
import http.server
import socketserver
from functools import partial

class CORSRequestHandler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        # Добавляем CORS заголовки
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Access-Control-Allow-Methods', 'GET, HEAD, OPTIONS')
        self.send_header('Access-Control-Allow-Headers', 'Range, Content-Type')
        self.send_header('Access-Control-Expose-Headers', 'Content-Length, Content-Range, Accept-Ranges')
        super().end_headers()
    
    def do_OPTIONS(self):
        # Обработка preflight запросов
        self.send_response(200)
        self.end_headers()
    
    def log_message(self, format, *args):
        # Логирование запросов
        print(f"{self.address_string()} - [{self.log_date_time_string()}] {format % args}")

if __name__ == '__main__':
    PORT = 3000
    HOST = '127.0.0.1'
    
    # Создаем сервер с CORS поддержкой
    Handler = CORSRequestHandler
    
    with socketserver.TCPServer((HOST, PORT), Handler) as httpd:
        print(f"=== PMTiles Demo CORS Server ===")
        print(f"Serving on http://{HOST}:{PORT}")
        print(f"CORS enabled for all origins")
        print(f"\nДемо: http://{HOST}:{PORT}/")
        print(f"Для работы с файлом russia.pmtiles:")
        print(f"  - Скопируйте russia.pmtiles в эту директорию")
        print(f"  - Или создайте символическую ссылку")
        print(f"\nНажмите Ctrl+C для остановки")
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            print("\n\nСервер остановлен")
