#!/usr/bin/env python3
"""Seeder tiket uji lewat REST API (tanpa UI), lalu simpan judulnya untuk flow.

Kenapa lewat API: membuat tiket lewat UI bergantung pada FAB dan fokus field yang
belum stabil. Untuk flow daftar/agent, yang dibutuhkan hanyalah data awal yang
judulnya diketahui — itu bisa dibuat deterministik lewat API.

Kredensial dibaca dari environment / .env (gitignored):
  MAESTRO_USER_EMAIL / MAESTRO_USER_PASSWORD   (fallback: TIXDESK_ENDUSER_*)
  API_BASE / TIXDESK_API_BASE                  (default: backend development)

Pemakaian:
  python3 scripts/seed.py --count 3
  python3 scripts/seed.py --count 5 --push-assets
"""

import argparse
import json
import os
import sys
import time
import urllib.request
import uuid

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SEED_OUT = os.path.join(ROOT, '.seed')


def env(*names, default=None):
    for name in names:
        value = os.environ.get(name)
        if value:
            return value
    return default


API = (env('API_BASE', 'TIXDESK_API_BASE',
           default='https://tixdeskbackend-development.up.railway.app/api') or '').rstrip('/')
EMAIL = env('MAESTRO_USER_EMAIL', 'TIXDESK_ENDUSER_EMAIL')
PASSWORD = env('MAESTRO_USER_PASSWORD', 'TIXDESK_ENDUSER_PASSWORD')


def request_json(path, payload=None, token=None):
    url = f'{API}{path}'
    data = json.dumps(payload).encode() if payload is not None else None
    req = urllib.request.Request(url, data=data, method='POST' if data else 'GET')
    req.add_header('Accept', 'application/json')
    if data:
        req.add_header('Content-Type', 'application/json')
    if token:
        req.add_header('Authorization', f'Bearer {token}')
    with urllib.request.urlopen(req, timeout=30) as res:
        body = res.read().decode()
        return json.loads(body) if body else None


def post_multipart(path, fields, token):
    boundary = f'----maestro{uuid.uuid4().hex}'
    parts = []
    for key, value in fields.items():
        parts.append(f'--{boundary}\r\nContent-Disposition: form-data; name="{key}"\r\n\r\n{value}\r\n')
    body = ''.join(parts) + f'--{boundary}--\r\n'
    req = urllib.request.Request(f'{API}{path}', data=body.encode(), method='POST')
    req.add_header('Content-Type', f'multipart/form-data; boundary={boundary}')
    req.add_header('Authorization', f'Bearer {token}')
    with urllib.request.urlopen(req, timeout=30) as res:
        return json.loads(res.read().decode() or '{}')


def main():
    parser = argparse.ArgumentParser(description='Seed tiket uji TixDesk lewat API')
    parser.add_argument('--count', type=int, default=3)
    parser.add_argument('--prefix', default=None, help='default MOB-SEED-<epoch>')
    args = parser.parse_args()

    if not EMAIL or not PASSWORD:
        sys.exit('MAESTRO_USER_EMAIL / MAESTRO_USER_PASSWORD belum diset (isi .env).')

    login = request_json('/auth/login', {'email': EMAIL, 'password': PASSWORD}) or {}
    token = login.get('token') or login.get('accessToken')
    if not token:
        sys.exit(f'Login gagal: {json.dumps(login)[:200]}')

    prefix = args.prefix or f'MOB-SEED-{int(time.time())}'
    titles, ids = [], []

    for index in range(1, args.count + 1):
        title = f'{prefix}-{index}'
        created = post_multipart('/tickets', {
            'Title': title,
            'Description': f'Tiket seed otomatis untuk pengujian daftar ({title}).',
            'Category': 'Hardware',
            'Priority': 'Low' if index <= 2 else 'Medium',
        }, token)
        ticket_id = created.get('id') if isinstance(created, dict) else None
        titles.append(title)
        ids.append(ticket_id)
        print(f'[seed] {title} -> {ticket_id}')
        time.sleep(0.3)

    os.makedirs(SEED_OUT, exist_ok=True)
    with open(os.path.join(SEED_OUT, 'latest.json'), 'w', encoding='utf-8') as handle:
        json.dump({'prefix': prefix, 'titles': titles, 'ids': ids}, handle, indent=2)

    print(f'[seed] selesai. Judul pertama: {titles[0]}')


if __name__ == '__main__':
    main()
