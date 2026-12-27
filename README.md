# pgAdmin 4 für Debian trixie arm64 (inoffiziell)

Das offizielle apt-Repository enthält `pgadmin4-server` nur für amd64.
Der Workflow nimmt dieses Paket (von apt signaturgeprüft), ersetzt die
nativen Python-Module durch dieselben Versionen für arm64, startet pgAdmin
zum Test und veröffentlicht das Ergebnis als signiertes apt-Repository im
Release `trixie`.

Am Programm wird nichts angepasst. Abweichungen vom Original: die nativen
Module, das Feld `Architecture` und die entfernte SBOM-Datei, die die
amd64-Module beschreibt. `pgadmin4-web` kommt unverändert aus dem offiziellen
Repository. Kein offizielles Paket des pgAdmin-Projekts: Fehler, die nur
hier auftreten, bitte in diesem Repository melden.

## Pakete

| Paket | Woher | Inhalt |
|---|---|---|
| `pgadmin4-server` | dieses Repository | pgAdmin selbst, für arm64 umgebaut |
| `pgadmin4-gunicorn` | dieses Repository | Dienst ohne Apache, z. B. hinter nginx |
| `pgadmin4-web` | offizielles Repository | Einbindung in Apache |

`pgadmin4-desktop` und das Metapaket `pgadmin4` gibt es für arm64 nicht.
Das offizielle Repository wird nur für `pgadmin4-web` gebraucht.

## Installieren

    URL=https://github.com/gfrhd/pgadmin-server-arm64/releases/download/trixie
    sudo curl -fsSL "$URL/pgadmin-arm64.gpg" -o /etc/apt/keyrings/pgadmin-arm64.gpg
    printf 'Types: deb\nURIs: %s/\nSuites: ./\nArchitectures: arm64\nSigned-By: /etc/apt/keyrings/pgadmin-arm64.gpg\n' "$URL" |
      sudo tee /etc/apt/sources.list.d/pgadmin-arm64.sources
    sudo apt update

Danach eine der beiden Varianten:

- **Mit Apache**, dafür zusätzlich das
  [offizielle Repository](https://www.pgadmin.org/download/pgadmin-4-apt/) einrichten:

      sudo apt install pgadmin4-web
      sudo /usr/pgadmin4/bin/setup-web.sh

- **Mit nginx, ohne Apache:**

      sudo apt install pgadmin4-gunicorn
      sudo pgadmin4-setup

  Beispiel für nginx: [NGINX.md](NGINX.md).

Neue Versionen kommen über `sudo apt update && sudo apt upgrade`.

## Eigene Kopie betreiben

1. Dieses Verzeichnis in ein **öffentliches** GitHub-Repository pushen.
2. Signaturschlüssel erzeugen und die Ausgabe als Actions-Secret
   `GPG_PRIVATE_KEY` speichern (Settings > Secrets and variables > Actions):

       gpg --batch --passphrase '' --quick-gen-key 'pgadmin-arm64 apt' ed25519 sign never
       gpg --armor --export-secret-keys 'pgadmin-arm64 apt'

3. Actions > "pgAdmin arm64" > Run workflow. Danach prüft er täglich auf
   neue Versionen. GitHub schaltet Zeitpläne nach 60 Tagen ohne
   Repository-Aktivität ab, dann unter Actions wieder einschalten.
