#!/usr/bin/env python3
"""
Simple test application for large Docker image DLC testing
"""
import time
import os
from http.server import HTTPServer, BaseHTTPRequestHandler

class TestHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.send_header('Content-type', 'text/html')
        self.end_headers()
        
        # Get image size info
        total_size = 0
        for root, dirs, files in os.walk('/app'):
            for file in files:
                filepath = os.path.join(root, file)
                if os.path.exists(filepath):
                    total_size += os.path.getsize(filepath)
        
        size_gb = total_size / (1024**3)
        
        response = f"""
        <html>
        <head><title>Large Image Test App</title></head>
        <body>
            <h1>Large Docker Image Test Application</h1>
            <p>This is a test application running in a ~10GB Docker image.</p>
            <p>Estimated image size: {size_gb:.2f} GB</p>
            <p>Current time: {time.strftime('%Y-%m-%d %H:%M:%S')}</p>
            <p>Container hostname: {os.environ.get('HOSTNAME', 'unknown')}</p>
        </body>
        </html>
        """
        self.wfile.write(response.encode())

def main():
    server = HTTPServer(('0.0.0.0', 8080), TestHandler)
    print("Starting test server on port 8080...")
    print("This application is running in a large Docker image for DLC testing")
    server.serve_forever()

if __name__ == '__main__':
    main()
