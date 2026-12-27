#!/bin/bash
# Installs both packages in a container with real systemd and checks login
# page, nginx, restart on upgrade, and removal.
# usage: systemd-test.sh DIR_WITH_DEBS
set -euo pipefail
dir=$(realpath "$1")
docker build -q -t trixie-systemd - <<'D'
FROM debian:trixie
RUN apt-get update && apt-get install -y --no-install-recommends systemd systemd-sysv curl nginx procps && rm -f /usr/sbin/policy-rc.d
CMD ["/sbin/init"]
D
c=$(docker run -d --privileged --cgroupns=host -v /sys/fs/cgroup:/sys/fs/cgroup:rw -v "$dir:/debs:ro" trixie-systemd)
trap 'docker rm -f "$c" >/dev/null' EXIT
docker exec -i "$c" sh -c 'cat > /root/test.sh' <<'T'
set -euo pipefail
trap 'echo "FAILED in line $LINENO"; systemctl status pgadmin4 --no-pager || true; journalctl -u pgadmin4 --no-pager | tail -40' ERR
up() { curl -fsSL --retry 60 --retry-delay 1 --retry-all-errors "$@" | grep '<title>pgAdmin'; }
pid() { systemctl show -p MainPID --value pgadmin4; }
for _ in $(seq 30); do systemctl list-units >/dev/null 2>&1 && break; sleep 1; done
export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get install -y --no-install-recommends /debs/*.deb
echo "== before setup the service must not run"
test "$(systemctl is-active pgadmin4 || true)" = inactive
test "$(systemctl is-enabled pgadmin4)" = enabled
echo "== setup"
PGADMIN_SETUP_EMAIL=test@example.com PGADMIN_SETUP_PASSWORD=$RANDOM$RANDOM$RANDOM pgadmin4-setup
up http://127.0.0.1:5050/login
test "$(ps -o user= -p "$(pid)")" = pgadmin
echo "== nginx"
sed 's/pgadmin.example.lan/_/; s/listen        80;/listen 80 default_server;/' \
  /usr/share/doc/pgadmin4-gunicorn/nginx.conf > /etc/nginx/sites-available/default
nginx -t; systemctl restart nginx
up http://127.0.0.1/
echo "== upgrade of pgadmin4-server restarts the service"
old=$(pid)
dpkg -i /debs/pgadmin4-server_*.deb
test "$(pid)" != "$old"
up http://127.0.0.1:5050/login
echo "== removal"
apt-get purge -y pgadmin4-gunicorn
test "$(systemctl is-active pgadmin4 || true)" = inactive
test -e /var/lib/pgadmin/pgadmin4.db
echo "== all ok"
T
docker exec "$c" bash /root/test.sh
