# pgAdmin 4 for Debian trixie arm64 (unofficial)

The official pgAdmin apt repository provides `pgadmin4-server` for amd64 only.
This repository provides it for arm64, for example for a Raspberry Pi running
64-bit Debian 13 (trixie).

| Package | Content |
|---|---|
| `pgadmin4-server` | pgAdmin itself, including the web interface |
| `pgadmin4-gunicorn` | user and systemd service that run it, without Apache |

Like the official package, `pgadmin4-server` only installs the program files.
It creates neither a user nor a service. `pgadmin4-gunicorn` adds what is
missing:

- creates the system user `pgadmin`
- installs and enables the systemd service `pgadmin4`, which runs pgAdmin
  under gunicorn on `127.0.0.1:5050`
- provides `pgadmin4-setup`, which creates the pgAdmin login
- restarts the service whenever `pgadmin4-server` is upgraded

## Install

Add the repository:

```sh
URL=https://github.com/gfrhd/pgadmin-server-arm64/releases/download/trixie &&
sudo curl -fsSL "$URL/pgadmin-arm64.gpg" -o /etc/apt/keyrings/pgadmin-arm64.gpg &&
printf 'Types: deb\nURIs: %s/\nSuites: ./\nArchitectures: arm64\nSigned-By: /etc/apt/keyrings/pgadmin-arm64.gpg\n' "$URL" |
  sudo tee /etc/apt/sources.list.d/pgadmin-arm64.sources &&
sudo apt update
```

Install the packages:

```sh
sudo apt install pgadmin4-gunicorn
```

Create the login and start the service:

```sh
sudo pgadmin4-setup
```

`pgadmin4-setup` asks for the e-mail address and password of the pgAdmin login.
pgAdmin then runs on `http://127.0.0.1:5050`, reachable from this machine only.
To open it to your network, put [nginx](#nginx) in front of it.

New versions arrive through `sudo apt update && sudo apt upgrade`.

## nginx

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

## Apache

If you prefer Apache, install the official `pgadmin4-web` package instead of
`pgadmin4-gunicorn`. It is architecture independent and works with the
`pgadmin4-server` from this repository. Add the official repository as well
and follow the [official documentation](https://www.pgadmin.org/download/pgadmin-4-apt/).

## How it is built

pgAdmin is platform independent except for some Python modules. A daily GitHub
workflow checks for a new official version. It takes the official amd64
package, verified by apt, and replaces the native modules with the same
versions for arm64. The result is tested, signed and published in the
[`trixie` release](https://github.com/gfrhd/pgadmin-server-arm64/releases/tag/trixie).

pgAdmin itself is not modified. The only other differences are the
`Architecture` field, an added `Installed-Size` field and the removed SBOM
file, which describes the amd64 modules.

This is not a package of the pgAdmin project. Please report problems that
only occur here in this repository.
