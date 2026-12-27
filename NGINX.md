# pgAdmin hinter nginx, ohne Apache

Das Zusatzpaket `pgadmin4-gunicorn` aus diesem Repository ersetzt
`pgadmin4-web`. Es legt den Benutzer `pgadmin` und den Dienst `pgadmin4` an
und startet ihn nach jedem Update von `pgadmin4-server` neu.
`pgadmin4-server` selbst bleibt unverändert.

## 1. Installieren

    sudo apt install pgadmin4-gunicorn
    sudo pgadmin4-setup

`pgadmin4-setup` fragt nach E-Mail und Passwort für die Anmeldung an pgAdmin.
Danach läuft pgAdmin, nur lokal erreichbar, auf Port 5050.

## 2. nginx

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
        proxy_set_header   Host $host;
        proxy_set_header   X-Forwarded-For $remote_addr;
        proxy_set_header   X-Forwarded-Proto $scheme;
    }
}
```

    sudo ln -s ../sites-available/pgadmin.conf /etc/nginx/sites-enabled/
    sudo nginx -t && sudo systemctl reload nginx

Über HTTP geht das Passwort unverschlüsselt durchs Netz. Außerhalb eines
vertrauenswürdigen Netzes TLS einrichten.
