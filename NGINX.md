# pgAdmin hinter nginx, ohne Apache

Apache wird nur von `pgadmin4-web` mitgebracht. `pgadmin4-server` enthält
bereits die komplette Weboberfläche und läuft auch unter gunicorn. nginx
reicht die Anfragen weiter.

## 1. Pakete und Benutzer

    sudo apt install pgadmin4-server python3-gunicorn
    sudo adduser --system --group --home /var/lib/pgadmin --no-create-home pgadmin
    sudo install -d -o pgadmin -g pgadmin -m 700 /var/lib/pgadmin
    sudo install -d -o pgadmin -g pgadmin -m 750 /var/log/pgadmin

## 2. Datenbank anlegen

Fragt nach E-Mail und Passwort für die Anmeldung an pgAdmin:

    cd /usr/pgadmin4/web
    sudo -u pgadmin env PYTHONDONTWRITEBYTECODE=1 /usr/pgadmin4/venv/bin/python3 setup.py setup-db

## 3. Dienst

`/etc/systemd/system/pgadmin.service`:

```ini
[Unit]
Description=pgAdmin 4 (gunicorn)
After=network.target

[Service]
User=pgadmin
Group=pgadmin
Environment=PYTHONDONTWRITEBYTECODE=1
WorkingDirectory=/usr/pgadmin4/web
# genau ein Worker: pgAdmin hält Verbindungen im Prozess
ExecStart=/usr/pgadmin4/venv/bin/python3 -m gunicorn --bind 127.0.0.1:5050 --workers 1 --threads 25 --timeout 120 pgAdmin4:app
StateDirectory=pgadmin
StateDirectoryMode=0700
LogsDirectory=pgadmin
LogsDirectoryMode=0750
Restart=on-failure
NoNewPrivileges=yes
ProtectSystem=strict
ProtectHome=yes
PrivateTmp=yes

[Install]
WantedBy=multi-user.target
```

    sudo systemctl daemon-reload
    sudo systemctl enable --now pgadmin

pgAdmin ist jetzt nur lokal auf Port 5050 erreichbar.

## 4. nginx

`/etc/nginx/sites-available/pgadmin.conf`, Name und Netz anpassen:

```nginx
server {
    listen        80;
    server_name   pgadmin.example.lan;

    # nur aus dem eigenen Netz
    allow 192.168.1.0/24;
    allow 127.0.0.1;
    deny  all;

    client_max_body_size 100m;

    location / {
        proxy_pass         http://127.0.0.1:5050;
        proxy_http_version 1.1;
        proxy_set_header   Host $host;
        proxy_set_header   X-Forwarded-For $remote_addr;
        proxy_set_header   X-Forwarded-Proto $scheme;
        proxy_read_timeout 300s;
        proxy_buffering    off;
    }
}
```

    sudo ln -s ../sites-available/pgadmin.conf /etc/nginx/sites-enabled/
    sudo nginx -t && sudo systemctl reload nginx

Über HTTP geht das Passwort unverschlüsselt durchs Netz. Außerhalb eines
vertrauenswürdigen Netzes TLS einrichten.

## Nach einem Update

    sudo systemctl restart pgadmin
