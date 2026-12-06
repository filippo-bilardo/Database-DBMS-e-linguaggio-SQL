# Esempio 02 – Avvio di MariaDB con Docker e caricamento dello schema

**Livello:** Intermedio

## Traccia

Senza installare nulla sul computer, avvia un server MariaDB in un container, carica lo script `negozio_schema.sql` e verifica con una query che i dati siano presenti.

## Soluzione

**Passo 1.** Avvia il container.

```bash
docker run --name mariadb-corso \
  -e MARIADB_ROOT_PASSWORD=corso123 \
  -p 3306:3306 \
  -v mariadb_dati:/var/lib/mysql \
  -d mariadb:11
```

```text
Unable to find image 'mariadb:11' locally
11: Pulling from library/mariadb
...
Status: Downloaded newer image for mariadb:11
3f2a9c1b7d4e...   <-- l'ID del container (diverso sul tuo computer)
```

**Passo 2.** Verifica che sia attivo.

```bash
docker ps
```

```text
CONTAINER ID   IMAGE        COMMAND                  STATUS         PORTS                    NAMES
3f2a9c1b7d4e   mariadb:11   "docker-entrypoint.s…"   Up 10 seconds  0.0.0.0:3306->3306/tcp   mariadb-corso
```

**Passo 3.** Collegati dal computer (attendi qualche secondo l'avvio del server) caricando lo script. Si usa `-h 127.0.0.1` per forzare la connessione TCP alla porta mappata.

```bash
cd database-esempio
mysql -h 127.0.0.1 -P 3306 -u root -pcorso123 < negozio_schema.sql
```

Nessun output significa successo. (La password scritta dopo `-p` va bene solo per questo ambiente di prova.)

Se non hai il client sul computer, usa quello nel container copiando i file:

```bash
docker cp negozio_dati.sql mariadb-corso:/negozio_dati.sql
docker cp negozio_schema.sql mariadb-corso:/negozio_schema.sql
docker exec -it mariadb-corso mariadb -u root -pcorso123 -e "source /negozio_schema.sql"
```

**Passo 4.** Verifica con una query.

```bash
mysql -h 127.0.0.1 -u root -pcorso123 negozio -e "SELECT COUNT(*) AS num_clienti FROM clienti;"
```

```text
+-------------+
| num_clienti |
+-------------+
|          12 |
+-------------+
```

(Con `-e` il client in modalità non interattiva stampa la tabella ma non la riga `1 row in set`.)

**Passo 5.** Ferma e riavvia: i dati restano grazie al volume `mariadb_dati`.

```bash
docker stop mariadb-corso
docker start mariadb-corso
```

## Perché funziona

Il container ha un proprio file system; senza volume i dati sparirebbero con `docker rm`. Il volume li conserva fuori dal container. L'opzione `-p 3306:3306` fa arrivare al server le connessioni dirette alla porta 3306 del computer.
