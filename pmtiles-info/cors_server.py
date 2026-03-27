#!/usr/bin/env python3
"""
Простой HTTP сервер с поддержкой CORS и Range requests для PMTiles файлов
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
    PORT = 8000
    HOST = '127.0.0.1'
    
    # Создаем сервер с CORS поддержкой
    Handler = CORSRequestHandler
    
    with socketserver.TCPServer((HOST, PORT), Handler) as httpd:
        print(f"Serving HTTP on {HOST}:{PORT}")
        print(f"CORS enabled for all origins")
        print(f"PMTiles файлы доступны по: http://{HOST}:{PORT}/russia.pmtiles")
        print("Нажмите Ctrl+C для остановки сервера")
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            print("\nСервер остановлен")
