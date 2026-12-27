# pgAdmin 4 for Debian trixie arm64 (unofficial)

The official pgAdmin apt repository provides `pgadmin4-server` for amd64 only.
This repository provides it for arm64, for example for a Raspberry Pi running
64-bit Debian 13 (trixie).

| Package | Content |
|---|---|
| `pgadmin4-server` | pgAdmin itself, including the web interface |
| `pgadmin4-gunicorn` | runs pgAdmin as a systemd service, for use behind nginx or another reverse proxy |

## Install

    URL=https://github.com/gfrhd/pgadmin-server-arm64/releases/download/trixie
    sudo curl -fsSL "$URL/pgadmin-arm64.gpg" -o /etc/apt/keyrings/pgadmin-arm64.gpg
    printf 'Types: deb\nURIs: %s/\nSuites: ./\nArchitectures: arm64\nSigned-By: /etc/apt/keyrings/pgadmin-arm64.gpg\n' "$URL" |
      sudo tee /etc/apt/sources.list.d/pgadmin-arm64.sources
    sudo apt update
    sudo apt install pgadmin4-gunicorn
    sudo pgadmin4-setup

`pgadmin4-setup` asks for the e-mail address and password of the pgAdmin login.
pgAdmin then runs on `http://127.0.0.1:5050`, reachable from this machine only.
To open it to your network, see [NGINX.md](NGINX.md).

New versions arrive through `sudo apt update && sudo apt upgrade`. The service
is restarted automatically.

## How it is built

pgAdmin is platform independent except for some Python modules. A daily GitHub
workflow checks for a new official version. It takes the official amd64
package, verified by apt, and replaces the native modules with the same
versions for arm64. The result is tested, signed and published in the
[`trixie` release](https://github.com/gfrhd/pgadmin-server-arm64/releases/tag/trixie).

pgAdmin itself is not modified. The only other differences are the
`Architecture` field and the removed SBOM file, which describes the amd64
modules.

This is not a package of the pgAdmin project. Please report problems that
only occur here in this repository.
