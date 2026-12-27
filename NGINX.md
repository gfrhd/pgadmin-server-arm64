# pgAdmin behind nginx

Install `pgadmin4-gunicorn` first, see [README.md](README.md).

Create `/etc/nginx/sites-available/pgadmin.conf` and adjust the host name and
network. The example is also installed as
`/usr/share/doc/pgadmin4-gunicorn/nginx.conf`.

```nginx
server {
    listen        80;
    server_name   pgadmin.example.lan;

    # local network only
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

Enable it:

    sudo ln -s ../sites-available/pgadmin.conf /etc/nginx/sites-enabled/
    sudo nginx -t && sudo systemctl reload nginx

With plain HTTP the password crosses the network unencrypted. Set up TLS if
you do not trust the network.
