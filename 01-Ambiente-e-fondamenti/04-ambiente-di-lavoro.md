# Guida 04 – Ambiente di lavoro: MariaDB/MySQL, Docker, Codespaces, client

Le prime tre guide erano teoria: ora serve un posto dove provare. Imparare SQL solo leggendo è come imparare a nuotare dal manuale; l'unico modo per capire davvero è scrivere comandi, vedere gli errori e correggerli. Per farlo serve un **server DBMS** funzionante e un **client** con cui inviare i comandi, esattamente l'architettura client/server descritta nella [guida 02](02-il-dbms.md).

Il problema pratico è che gli studenti hanno computer diversi (Windows, macOS, Linux, a volte solo un tablet o un portatile della scuola senza permessi di amministratore) e versioni diverse del software: un comando che funziona a casa può dare un errore in laboratorio. Per questo presentiamo tre strade equivalenti: l'**installazione nativa**, i **container Docker** (stesso ambiente ovunque) e **GitHub Codespaces** (tutto nel browser). Per scegliere, la regola è: se hai i permessi e vuoi massima semplicità, nativa; se vuoi un ambiente riproducibile e "usa e getta", Docker; se non puoi installare nulla, Codespaces.

Alla fine della guida avrai il database `negozio` caricato e i comandi di base del client (`SHOW`, `USE`, `DESCRIBE`) in mano: nel resto del corso il modello relazionale della [guida 03](03-modelli-dei-dati.md) diventerà SQL concreto, a partire dal [capitolo 2](../02-Progettazione-del-database/README.md). La sessione passo-passo è anche negli [esempi](esempi/01-prima_sessione_client.md).

## 1. MariaDB o MySQL?

MariaDB è nato nel 2009 come **fork** di MySQL ed è quasi del tutto compatibile: stessi comandi, stessa porta 3306, stesso client `mysql`. In questo corso la sintassi funziona su entrambi; dove differiscono lo segnaleremo.

| | MariaDB | MySQL |
|---|---|---|
| Licenza | GPL, comunitario | GPL + versione commerciale Oracle |
| Client | `mariadb` (alias `mysql`) | `mysql` |
| Server | `mariadbd` | `mysqld` |
| Uso tipico | Default su Debian/Ubuntu/XAMPP | Default su macOS/Windows installer Oracle |

Scegli **una** delle tre strade seguenti.

### Come verificare la versione

Qualunque sia la strada, appena connesso conferma con che server stai parlando:

```sql
SELECT VERSION();
```

```text
+----------------------------------+
| VERSION()                        |
+----------------------------------+
| 11.4.2-MariaDB-ubu2404           |
+----------------------------------+
1 row in set (0.00 sec)
```

(Il numero dipende dalla tua installazione; su MySQL comparirà ad esempio `8.0.36`.) Il corso richiede MariaDB 10.5+ o MySQL 8.0+: le versioni precedenti di MySQL (5.7) **ignorano** i vincoli `CHECK` dello schema di esempio.

> **Differenze tra DBMS**
> MySQL 5.7 accetta ma non applica `CHECK`; MariaDB li applica dalla 10.2.1 e MySQL dalla 8.0.16. Controlla `SELECT VERSION();` prima di fidarti dei vincoli.

> **Best practice**
> Fissa la **versione** dell'immagine Docker (`mariadb:11`, non `mariadb:latest`): così tutta la classe ottiene lo stesso comportamento e gli esempi del corso restano riproducibili anche tra un anno.

## 2. Strada A – Installazione nativa

**Debian/Ubuntu**

```bash
sudo apt update
sudo apt install mariadb-server mariadb-client   # server e client
sudo systemctl enable --now mariadb              # avvio e avvio automatico
sudo mysql_secure_installation                   # password root, rimozione utenti anonimi
sudo mysql                                       # primo accesso come root
```

**macOS (Homebrew)**: `brew install mariadb && brew services start mariadb`.

**Windows**: scarica l'installer da mariadb.org (o MySQL Installer) oppure XAMPP, che include anche phpMyAdmin.

> **Tip & Trick**
> Su Ubuntu l'utente `root` di MariaDB si autentica con il socket di sistema: `sudo mysql` entra senza password, mentre `mysql -u root -p` può dare errore. Meglio creare un utente dedicato (vedi sotto).

## 3. Strada B – Docker (consigliata: ambiente identico per tutti)

**Docker** esegue programmi in *container* isolati. Con un solo comando si ottiene un server MariaDB pulito, eliminabile senza lasciare tracce.

```bash
docker run --name mariadb-corso \
  -e MARIADB_ROOT_PASSWORD=corso123 \
  -p 3306:3306 \
  -v mariadb_dati:/var/lib/mysql \
  -d mariadb:11
```

| Opzione | Significato |
|---|---|
| `--name mariadb-corso` | Nome del container |
| `-e MARIADB_ROOT_PASSWORD=...` | Password dell'utente root (obbligatoria) |
| `-p 3306:3306` | Espone la porta del container sulla porta 3306 del computer |
| `-v mariadb_dati:/var/lib/mysql` | Volume persistente: i dati sopravvivono alla cancellazione del container |
| `-d` | Esecuzione in background |
| `mariadb:11` | Immagine e versione |

Comandi di gestione:

```bash
docker ps                          # container attivi
docker logs mariadb-corso          # log del server
docker exec -it mariadb-corso mariadb -u root -p   # apre il client nel container
docker stop mariadb-corso          # ferma
docker start mariadb-corso         # riavvia (i dati restano nel volume)
docker rm -f mariadb-corso         # elimina il container (non il volume)
```

> **Errori comuni**
> *Errore*: `Bind for 0.0.0.0:3306 failed: port is already allocated`. Un altro MySQL usa già la porta 3306.
> *Correzione*: usa `-p 3307:3306` e collegati con `-P 3307` (oppure `--port=3307`).

> **Best practice**
> Non scrivere password reali nei comandi o nel repository. Per il corso va bene una password semplice solo perché il server è locale e usa dati di prova.

## 4. Strada C – GitHub Codespaces

Non vuoi installare nulla? Un **Codespace** è un ambiente di sviluppo nel browser, ospitato da GitHub.

1. Metti il repository del corso su GitHub.
2. Pulsante **Code → Codespaces → Create codespace on main**.
3. Nel terminale integrato:

```bash
sudo apt update && sudo apt install -y mariadb-server mariadb-client
sudo service mariadb start
sudo mysql
```

Per rendere l'ambiente riproducibile si può aggiungere `.devcontainer/devcontainer.json` con una feature o un `docker-compose`; in alternativa nel Codespace si può eseguire direttamente il comando `docker run` della sezione 3.

Con **Docker Compose** l'intero ambiente (server + phpMyAdmin) si descrive in un file `compose.yaml` e si avvia con `docker compose up -d`:

```yaml
services:
  db:
    image: mariadb:11
    environment:
      MARIADB_ROOT_PASSWORD: corso123
      MARIADB_DATABASE: negozio_prova
    ports: ["3306:3306"]
    volumes: ["mariadb_dati:/var/lib/mysql"]
  pma:
    image: phpmyadmin:latest
    environment:
      PMA_HOST: db
    ports: ["8080:80"]
volumes:
  mariadb_dati:
```

Il vantaggio rispetto ai comandi `docker run` è che l'ambiente è **un file** versionabile su GitHub; `docker compose down` lo spegne.

> **Tip & Trick**
> Codespaces ha una quota gratuita mensile di ore: ricordati di **fermare** il codespace quando hai finito.

## 5. Creare un utente per il corso

Non lavorare sempre come `root`. Dal client, come amministratore:

```sql
CREATE USER 'studente'@'%' IDENTIFIED BY 'corso123';   -- nuovo utente
GRANT ALL PRIVILEGES ON negozio.* TO 'studente'@'%';    -- permessi solo sul database negozio
FLUSH PRIVILEGES;                                       -- ricarica i privilegi
```

(Il database `negozio` viene creato dallo script; il `GRANT` su un database non ancora esistente è comunque accettato.) La sicurezza sarà approfondita nel [capitolo 8](../08-Argomenti-avanzati/README.md).

## 6. Il client a riga di comando `mysql`

Sintassi di connessione:

```bash
mysql -u studente -p                     # chiede la password
mysql -u studente -p -h 127.0.0.1 -P 3306 negozio   # host, porta, database iniziale
```

Non scrivere la password dopo `-p` nella riga di comando: resterebbe nella cronologia della shell.

Il prompt `MariaDB [(none)]>` (o `mysql>`) indica che il client attende comandi. Regole:

- ogni istruzione SQL termina con **`;`** (o `\G` per un output verticale);
- si può andare a capo: il comando è inviato solo al `;`;
- i **comandi del client** (non SQL) non richiedono `;`.

| Comando | Effetto |
|---|---|
| `SHOW DATABASES;` | Elenca i database |
| `USE negozio;` | Seleziona il database corrente |
| `SHOW TABLES;` | Elenca le tabelle del database corrente |
| `DESCRIBE clienti;` (o `DESC`) | Mostra la struttura di una tabella |
| `SELECT DATABASE();` | Mostra il database corrente |
| `source file.sql` (o `\.`) | Esegue uno script SQL |
| `SELECT ... \G` | Output in verticale, utile con molte colonne |
| `\c` | Annulla il comando che si sta scrivendo |
| `\q`, `exit` | Esce |

Esecuzione di uno script direttamente dalla shell:

```bash
mysql -u studente -p < database-esempio/negozio_schema.sql
```

> **Attenzione**: lo script `negozio_schema.sql` contiene `SOURCE negozio_dati.sql;`, un percorso **relativo**. Avvia il client dalla cartella `database-esempio/` (`cd database-esempio`), altrimenti compare `ERROR: Failed to open file 'negozio_dati.sql', error: 2`.

Le sessioni complete con output atteso sono negli [esempi](esempi/01-prima_sessione_client.md).

### Charset e collation

Lo script del Negozio crea il database con `CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci`. Il **charset** stabilisce quali caratteri si possono memorizzare (`utf8mb4` copre accenti, alfabeti non latini ed emoji), la **collation** come si confrontano e ordinano (`_ci` = *case insensitive*: `'torino'` = `'Torino'`). Si controlla con:

```sql
SHOW VARIABLES LIKE 'character_set_database';
```

```text
+------------------------+---------+
| Variable_name          | Value   |
+------------------------+---------+
| character_set_database | utf8mb4 |
+------------------------+---------+
1 row in set (0.00 sec)
```

(Valore atteso dopo aver caricato lo script e con `negozio` come database corrente.)

> **Best practice**
> Usa sempre `utf8mb4`, non `utf8` (che in MySQL è un sottoinsieme a 3 byte e non salva ad esempio gli emoji). Dichiaralo nello script di creazione, così non dipende dalla configurazione del server.

> **Errori comuni**
> *Errore*: caricare lo script due volte senza il `DROP DATABASE IF EXISTS` iniziale, oppure creare un database già esistente.
> ```sql
> CREATE DATABASE negozio;
> ```
> ```text
> ERROR 1007 (HY000): Can't create database 'negozio'; database exists
> ```
> *Correzione*: `CREATE DATABASE IF NOT EXISTS negozio;` per conservare i dati, oppure `DROP DATABASE IF EXISTS negozio;` per ripartire da zero (attenzione: cancella tutto).

> **Errori comuni**
> *Errore*: selezionare un database con un nome sbagliato.
> ```sql
> USE negozi;
> ```
> ```text
> ERROR 1049 (42000): Unknown database 'negozi'
> ```
> *Correzione*: `SHOW DATABASES;` per leggere il nome esatto (su Linux i nomi dei database sono **sensibili alle maiuscole**) e ripetere `USE negozio;`.

> **Tip & Trick**
> Frecce ↑/↓ richiamano i comandi precedenti; `Ctrl+R` cerca nella cronologia. Con `tee sessione.txt` (client MariaDB/MySQL) si registra la sessione in un file; `notee` termina.

> **Errori comuni**
> - `ERROR 1045 (28000): Access denied for user 'studente'@'localhost' (using password: YES)` → utente o password errati.
> - `ERROR 2002 (HY000): Can't connect to local MySQL server through socket` → il server non è avviato (`systemctl start mariadb` / `docker start`).
> - `ERROR 1046 (3D000): No database selected` → hai dimenticato `USE negozio;`.
> - `ERROR 1064 (42000): You have an error in your SQL syntax` → manca un `;` o c'è un errore di battitura vicino al punto indicato.

## 7. Client grafici

| Strumento | Tipo | Punti di forza | Quando usarlo |
|---|---|---|---|
| **mysql** (CLI) | Terminale | Leggero, scriptabile, sempre disponibile | Server remoti, script, apprendimento |
| **phpMyAdmin** | Web (PHP) | Gestione via browser, import/export | Hosting condiviso, XAMPP |
| **DBeaver** | Desktop (Java) | Multi-DBMS, diagrammi E/R, editor SQL | Sviluppo quotidiano, confronto DBMS |
| MySQL Workbench / HeidiSQL | Desktop | Modellazione e amministrazione | Alternativa a DBeaver |

**phpMyAdmin con Docker**:

```bash
docker run --name pma -d -p 8080:80 \
  --link mariadb-corso:db \
  phpmyadmin:latest
```

Apri `http://localhost:8080` e accedi con utente e password del server. (`--link` è un'opzione storica ma semplice; con più container conviene una rete Docker.)

**DBeaver**: *Database → Nuova connessione → MariaDB/MySQL*, host `localhost`, porta `3306`, utente e password. Alla prima connessione propone di scaricare il driver JDBC: accetta.

> **Best practice**
> Impara prima il client a riga di comando: i comandi SQL sono identici in tutti gli strumenti, ma l'interfaccia grafica può nascondere cosa viene realmente eseguito.

> **Tip & Trick**
> In DBeaver e phpMyAdmin la scheda "SQL" mostra la query effettivamente inviata quando fai clic su un'azione grafica (es. creare una tabella): copiala e studiala, è un modo efficace per imparare la sintassi.

> **Differenze tra DBMS**
> PostgreSQL: client `psql`, elenco database `\l`, tabelle `\dt`, struttura `\d clienti`, selezione database `\c negozio`. SQLite: `sqlite3 negozio.db`, `.tables`, `.schema clienti`, `.read script.sql`. In MariaDB/MySQL gli equivalenti sono `SHOW DATABASES`, `SHOW TABLES`, `DESCRIBE`, `USE`.

---
⬅️ [Guida 03](03-modelli-dei-dati.md) | ➡️ [Guida 05 – Quiz di autovalutazione](05-quiz-di-autovalutazione.md)
