# ==============================================================================
# APARS — Zero-Dependency Python API Server & Database
# Built with standard library: http.server + sqlite3 + json
# Runs directly on any machine with: python server.py
# ==============================================================================

import http.server
import socketserver
import json
import sqlite3
import urllib.parse

PORT = 8000
DB_FILE = "academic_system.db"

# 1. Initialize SQLite Database
def setup_database():
    conn = sqlite3.connect(DB_FILE)
    c = conn.cursor()

    c.execute("""
    CREATE TABLE IF NOT EXISTS students (
        id TEXT PRIMARY KEY,
        name TEXT,
        email TEXT UNIQUE,
        password TEXT,
        role TEXT,
        major TEXT,
        year TEXT
    )""")

    c.execute("""
    CREATE TABLE IF NOT EXISTS transcripts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        student_id TEXT,
        semester TEXT,
        course_code TEXT,
        credits INTEGER,
        grade_points REAL
    )""")

    c.execute("""
    CREATE TABLE IF NOT EXISTS attendance (
        student_id TEXT PRIMARY KEY,
        attended INTEGER,
        total INTEGER
    )""")

    # Seed Default User
    c.execute("""
    INSERT OR REPLACE INTO students (id, name, email, password, role, major, year)
    VALUES ('CS-2022-8842', 'Sarah Rahmani', 's.rahmani@univ.edu', 'Graduation2026!#', 'Student', 'Computer Science & AI', 'Senior')
    """)

    c.execute("""
    INSERT OR REPLACE INTO attendance (student_id, attended, total)
    VALUES ('CS-2022-8842', 138, 150)
    """)

    conn.commit()
    conn.close()

setup_database()

# 2. HTTP Request Handler
class AparApiHandler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        # CORS headers so Flutter/web can communicate freely
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
        self.send_header('Access-Control-Allow-Headers', 'Content-Type, Authorization')
        super().end_headers()

    def do_OPTIONS(self):
        self.send_response(200)
        self.end_headers()

    def send_json(self, data, status=200):
        self.send_response(status)
        self.send_header('Content-Type', 'application/json; charset=utf-8')
        self.end_headers()
        self.wfile.write(json.dumps(data, ensure_ascii=False).encode('utf-8'))

    def do_POST(self):
        url = urllib.parse.urlparse(self.path)

        if url.path == '/api/auth/login':
            content_length = int(self.headers.get('Content-Length', 0))
            body = self.rfile.read(content_length).decode('utf-8')
            payload = json.loads(body) if body else {}

            email = payload.get('email', '')
            password = payload.get('password', '')

            conn = sqlite3.connect(DB_FILE)
            c = conn.cursor()
            c.execute("SELECT id, name, role, major, year FROM students WHERE email = ? AND password = ?", (email, password))
            row = c.fetchone()
            conn.close()

            if row:
                self.send_json({
                    "status": "success",
                    "student_id": row[0],
                    "name": row[1],
                    "role": row[2],
                    "major": row[3],
                    "year": row[4],
                    "token": "apars_secure_jwt_token_2026"
                })
            else:
                self.send_json({"status": "error", "message": "Invalid email or password"}, 401)

    def do_GET(self):
        url = urllib.parse.urlparse(self.path)

        if url.path.startswith('/api/dashboard'):
            self.send_json({
                "student_id": "CS-2022-8842",
                "name": "Sarah Rahmani",
                "current_gpa": 3.45,
                "gpa_scale": 4.0,
                "trend": "+0.12",
                "completed_credits": 96,
                "total_credits": 132,
                "attendance_rate": 92.0,
                "attended_lectures": 138,
                "total_lectures": 150,
                "standing": "Dean's Honor List",
                "ai_insight": {
                    "boost_message": "Improving your Applied Math score by +4% raises your honors to Magna Cum Laude.",
                    "confidence": "96%"
                }
            })

        elif url.path.startswith('/api/recommendations'):
            self.send_json([
                {
                    "course_code": "CS-482",
                    "title": "Advanced Machine Learning & Neural Networks",
                    "match_pct": 94,
                    "difficulty": "Intermediate",
                    "predicted_gpa_impact": "+0.08 GPA",
                    "roadmap": "AI/ML Engineer"
                },
                {
                    "course_code": "CS-465",
                    "title": "Cloud Distributed Systems & Microservices",
                    "match_pct": 91,
                    "difficulty": "Advanced",
                    "predicted_gpa_impact": "+0.06 GPA",
                    "roadmap": "Cloud DevOps"
                },
                {
                    "course_code": "MAT-310",
                    "title": "Applied Numerical Optimization & Algorithms",
                    "match_pct": 88,
                    "difficulty": "Foundational",
                    "predicted_gpa_impact": "+0.11 GPA",
                    "roadmap": "Solves Math Warning Area"
                }
            ])
        else:
            self.send_json({"message": "APARS Independent API Server Online", "version": "2.4.0"})

if __name__ == '__main__':
    print(f"[*] Starting APARS Independent Backend on http://localhost:{PORT}")
    with socketserver.TCPServer(("", PORT), AparApiHandler) as httpd:
        httpd.serve_forever()
