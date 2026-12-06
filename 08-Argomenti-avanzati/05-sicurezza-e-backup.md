# 05 – Sicurezza, SQL injection e backup

Un database contiene dati preziosi (e, nel Negozio, personali: nomi, email). La sicurezza si costruisce su tre livelli: **chi** può accedere (autenticazione), **cosa** può fare (autorizzazione) e **come si recupera** dopo un incidente (backup).

## Introduzione: proteggere i dati e poterli recuperare

Un database ben progettato e veloce non serve a nulla se chiunque può leggerlo, modificarlo o cancellarlo, oppure se un guasto del disco lo distrugge senza possibilità di recupero. La sicurezza dei dati riguarda due obiettivi distinti: impedire che *persone non autorizzate* facciano cose che non devono (riservatezza e integrità) e garantire che *eventi imprevisti* (errori umani, guasti, ransomware, un `DELETE` senza `WHERE`) non causino una perdita definitiva (disponibilità). Le transazioni della [guida 02](02-transazioni.md) proteggono dai guasti *durante* un'operazione; il backup protegge dai disastri *dopo* che l'operazione è stata confermata.

Nella pratica i problemi più frequenti non derivano da attacchi sofisticati, ma da errori banali: l'applicazione web si collega con l'utente `root`, la password è scritta nel codice pubblicato su GitHub, una query costruita concatenando stringhe permette di leggere l'intera tabella dei clienti. L'analogia è quella di un edificio: non si dà a tutti la chiave universale, si consegna a ciascuno la chiave delle stanze di cui ha bisogno (**minimo privilegio**), si controlla ciò che viene portato dentro (**validazione e prepared statement**) e si tiene una copia dei documenti importanti in un'altra sede (**backup**).

La guida richiama le [viste](01-viste.md), che permettono di concedere l'accesso a *una parte* dei dati, e le [routine](04-programmabilita-routine-trigger-eventi.md), a cui si può concedere `EXECUTE` senza dare accesso alle tabelle. Nessuna misura da sola basta: la sicurezza si costruisce a strati (*defense in depth*).

```mermaid
flowchart TB
    A["Rete: firewall, TLS, porta 3306 non pubblica"] --> B["Autenticazione: utenti nominali, password robuste"]
    B --> C["Autorizzazione: GRANT minimi, viste, ruoli"]
    C --> D["Applicazione: prepared statement, validazione input"]
    D --> E["Dati: hash delle password, cifratura, backup testati"]
```

## 1. Utenti e autenticazione

```sql
CREATE USER 'app_negozio'@'localhost' IDENTIFIED BY 'Pwd!Lunga-e-Casuale-42';
```

```text
Query OK, 0 rows affected (0.01 sec)
```

L'identità è la coppia **utente@host**: `'app_negozio'@'localhost'` e `'app_negozio'@'%'` (da qualunque host) sono utenti diversi. Altri comandi: `ALTER USER ... IDENTIFIED BY '...'` (cambio password), `DROP USER 'app_negozio'@'localhost';`, `SELECT user, host FROM mysql.user;`.

### Autenticazione, TLS e password dell'applicazione

Con `CREATE USER ... IDENTIFIED BY` il server non memorizza la password in chiaro ma un **hash**. Lo stesso principio vale per le password dei *clienti* del Negozio: l'applicazione non deve mai salvarle in una colonna `password` in chiaro, e nemmeno con `MD5` o `SHA1` semplici (troppo veloci da attaccare). Si usano algoritmi progettati per le password (`bcrypt`, `argon2`) con un *salt* casuale, calcolati dall'applicazione; nel database finisce solo l'hash (ad esempio una colonna `password_hash VARCHAR(255)`).

Per evitare che password e dati viaggino in chiaro sulla rete, la connessione va cifrata con TLS; si può imporre per un utente con `CREATE USER ... REQUIRE SSL`.

| Minaccia | Contromisura principale |
|---|---|
| Utente applicativo compromesso | minimo privilegio: nessun `DROP`, `ALTER`, `GRANT` |
| Furto del file di backup | cifratura dei backup e dei volumi |
| Intercettazione del traffico | TLS, rete privata |
| SQL injection | prepared statement |
| Password dei clienti rubate | hash con salt (bcrypt/argon2) |
| Errore umano (`DELETE` senza `WHERE`) | transazioni, ambiente di test, backup |

> **Tip & Trick**
> Evita password nei comandi e negli script: crea un file `~/.my.cnf` con permessi `600`
> ```ini
> [client]
> user=backup
> password=la_tua_password
> ```
> oppure, in MySQL, `mysql_config_editor set --login-path=backup --user=backup --password`, e poi usa `mysql --login-path=backup`. Le credenziali restano fuori dalla cronologia della shell e dal repository Git.

> **Differenze tra DBMS**
> In **PostgreSQL** utenti e gruppi sono *ruoli* (`CREATE ROLE ... LOGIN`) e l'accesso dagli host è regolato dal file `pg_hba.conf`, non dalla parte `@host` del nome utente come in MySQL. Il backup logico si fa con `pg_dump`. **SQLite** non ha utenti né `GRANT`: il database è un file e la sicurezza coincide con i permessi del file system dell'applicazione.

## 2. Privilegi: `GRANT` e `REVOKE`

I privilegi si assegnano a livelli: globale (`*.*`), database (`negozio.*`), tabella (`negozio.ordini`), colonna, routine.

| Comando | Effetto |
|---|---|
| `GRANT priv ON livello TO utente` | concede |
| `REVOKE priv ON livello FROM utente` | toglie |
| `SHOW GRANTS FOR utente` | elenca |
| `FLUSH PRIVILEGES` | ricarica le tabelle dei privilegi (serve solo se si modificano a mano le tabelle `mysql.*`) |

Privilegi comuni: `SELECT`, `INSERT`, `UPDATE`, `DELETE`, `CREATE`, `ALTER`, `DROP`, `INDEX`, `EXECUTE`, `ALL PRIVILEGES`, `GRANT OPTION`.

### Principio del minimo privilegio

> Ogni utente deve avere **solo** i permessi indispensabili per il proprio compito, e nulla di più.

Esempio: l'applicazione web del negozio deve leggere il catalogo, creare ordini e leggere i clienti **senza email**. Non deve poter eliminare tabelle.

```sql
GRANT SELECT ON negozio.prodotti          TO 'app_negozio'@'localhost';
GRANT SELECT, INSERT ON negozio.ordini    TO 'app_negozio'@'localhost';
GRANT SELECT, INSERT ON negozio.dettaglio_ordini TO 'app_negozio'@'localhost';
GRANT SELECT ON negozio.v_clienti_pubblici TO 'app_negozio'@'localhost'; -- vista: niente email!
GRANT EXECUTE ON PROCEDURE negozio.registra_vendita TO 'app_negozio'@'localhost';

SHOW GRANTS FOR 'app_negozio'@'localhost';
```

```text
+--------------------------------------------------------------------------------------+
| Grants for app_negozio@localhost                                                     |
+--------------------------------------------------------------------------------------+
| GRANT USAGE ON *.* TO `app_negozio`@`localhost`                                      |
| GRANT SELECT ON `negozio`.`prodotti` TO `app_negozio`@`localhost`                    |
| GRANT SELECT, INSERT ON `negozio`.`ordini` TO `app_negozio`@`localhost`              |
| GRANT SELECT, INSERT ON `negozio`.`dettaglio_ordini` TO `app_negozio`@`localhost`    |
| GRANT SELECT ON `negozio`.`v_clienti_pubblici` TO `app_negozio`@`localhost`          |
| GRANT EXECUTE ON PROCEDURE `negozio`.`registra_vendita` TO `app_negozio`@`localhost` |
+--------------------------------------------------------------------------------------+
6 rows in set (0.00 sec)
```

*(L'elenco è indicativo: il formato esatto, l'ordine e l'eventuale hash della password dipendono dalla versione di MySQL/MariaDB. `USAGE` significa "nessun privilegio", solo il diritto di connettersi.)*

Connessi come `app_negozio`:

```sql
DELETE FROM ordini WHERE id_ordine = 6;
SELECT email FROM clienti;
```

```text
ERROR 1142 (42000): DELETE command denied to user 'app_negozio'@'localhost' for table 'ordini'
ERROR 1142 (42000): SELECT command denied to user 'app_negozio'@'localhost' for table 'clienti'
```

Per ritirare un permesso:

```sql
REVOKE INSERT ON negozio.ordini FROM 'app_negozio'@'localhost';
```

### Ruoli

Se molti utenti hanno gli stessi permessi, si definisce un **ruolo** (MySQL 8, MariaDB ≥ 10.0.5):

```sql
CREATE ROLE ruolo_lettura;                                -- gruppo di privilegi
GRANT SELECT ON negozio.* TO ruolo_lettura;
GRANT ruolo_lettura TO 'anna_analista'@'localhost';       -- assegnato a un utente
```

> **Best practice**
> - Mai usare `root` nelle applicazioni; un utente per applicazione, con il minimo privilegio.
> - Non usare `GRANT ALL ON *.*` né `GRANT OPTION` se non strettamente necessari.
> - Password lunghe, uniche, fuori dal codice (variabili d'ambiente, secret manager).
> - Limita l'host (`'localhost'` o l'IP del server applicativo, non `'%'`) e non esporre la porta 3306 a Internet.

> **Errori comuni**
> `ERROR 1045 (28000): Access denied for user 'app_negozio'@'localhost' (using password: YES)` → password o host sbagliati.
> `ERROR 1044 (42000): Access denied for user 'app_negozio'@'localhost' to database 'negozio'` → manca ogni privilegio su quel database.
> `ERROR 1396 (HY000): Operation CREATE USER failed for 'app_negozio'@'localhost'` → l'utente esiste già (usa `CREATE USER IF NOT EXISTS`).

## 3. SQL injection

La **SQL injection** si verifica quando l'input dell'utente viene incollato nel testo della query: chi lo fornisce può cambiarne la struttura.

Codice **vulnerabile** (Python, concatenazione di stringhe):

```python
email = input("Email: ")
sql = "SELECT id_cliente, nome FROM clienti WHERE email = '" + email + "'"
cursor.execute(sql)
```

Con input normale `anna.rossi@mail.it` la query è corretta. Con l'input `' OR '1'='1`:

```sql
SELECT id_cliente, nome FROM clienti WHERE email = '' OR '1'='1'
```

La condizione `'1'='1'` è sempre vera: la query restituisce **tutti i 12 clienti** invece di uno. Con altri input un attaccante può leggere altre tabelle (`UNION SELECT`) o, se il driver accetta più istruzioni, cancellarle (`'; DROP TABLE clienti; --`).

### Difesa: prepared statement (query parametriche)

Il testo della query e i **valori** viaggiano separati: il DBMS compila prima la struttura, poi tratta i parametri sempre come dati, mai come codice SQL.

```python
cursor.execute(
    "SELECT id_cliente, nome FROM clienti WHERE email = %s",   # %s = segnaposto
    (email,))                                                  # valore passato a parte
```

Lo stesso meccanismo in SQL puro, con la sintassi lato server:

```sql
PREPARE stmt FROM 'SELECT id_cliente, nome FROM clienti WHERE citta = ?';  -- ? = segnaposto
SET @c = 'Torino';
EXECUTE stmt USING @c;           -- il valore è legato al segnaposto
DEALLOCATE PREPARE stmt;
```

```text
+------------+--------+
| id_cliente | nome   |
+------------+--------+
|          1 | Anna   |
|          3 | Luca   |
|          8 | Davide |
|         12 | Marco  |
+------------+--------+
4 rows in set (0.00 sec)
```

Se `@c` valesse `' OR '1'='1`, la query cercherebbe una città con *quel nome letterale* e restituirebbe 0 righe: l'iniezione è neutralizzata.

| Difesa | Note |
|---|---|
| **Prepared statement / query parametriche** | la difesa principale, offerta da ogni driver (PDO, JDBC, mysql-connector…) |
| Validazione dell'input (tipo, lunghezza, whitelist) | complementare, non sufficiente da sola |
| Minimo privilegio | limita il danno se qualcosa sfugge |
| Non mostrare errori SQL all'utente | non rivelare struttura del database |
| Mai password in chiaro nel DB | si memorizza un hash (bcrypt/argon2), non la password |

> **Errori comuni**
> "Ripulisco l'input con `replace("'", "''")`": fragile, dipende da charset e contesto. I nomi di tabelle/colonne non si possono passare come parametri: se servono, scegli da una **whitelist** nel codice.

## 4. Backup e ripristino con `mysqldump`

Un backup non testato non è un backup. `mysqldump` genera un file di testo con le istruzioni SQL per ricreare database e dati (dump **logico**).

```bash
# backup completo del database negozio (coerente, senza bloccare le tabelle InnoDB)
mysqldump -u root -p --single-transaction --routines --triggers --events negozio > negozio_backup.sql

# solo la struttura, oppure solo una tabella
mysqldump -u root -p --no-data negozio > negozio_struttura.sql
mysqldump -u root -p negozio clienti ordini > clienti_ordini.sql

# ripristino
mysql -u root -p negozio < negozio_backup.sql
```

Il file contiene, per ogni tabella, `DROP TABLE IF EXISTS`, `CREATE TABLE` e gli `INSERT`; ad esempio per `categorie`:

```text
INSERT INTO `categorie` VALUES (1,'Informatica'),(2,'Libri'),(3,'Casa'),(4,'Sport'),(5,'Giochi');
```

| Opzione | Scopo |
|---|---|
| `--single-transaction` | snapshot coerente di tabelle InnoDB senza lock prolungati |
| `--routines --triggers --events` | include procedure/funzioni, trigger (default sì), eventi |
| `--databases db1 db2` / `--all-databases` | più database; aggiunge `CREATE DATABASE` |
| `--no-data` | solo schema |

> **Tip & Trick**
> Comprimi al volo: `mysqldump ... negozio | gzip > negozio_$(date +%F).sql.gz`. Per ripristinare: `gunzip < file.sql.gz | mysql -u root -p negozio`. Non scrivere la password sulla riga di comando (`-pPassword` finisce nella cronologia della shell): lascia che `-p` la chieda, oppure usa un file `~/.my.cnf` con permessi `600`.

> **Best practice**
> Regola **3-2-1**: 3 copie, su 2 supporti diversi, 1 fuori sede. Automatizza il backup (cron), **prova periodicamente il ripristino** e conserva i file cifrati. Per database molto grandi si usano backup fisici (Percona XtraBackup, `mariabackup`) e il *binary log* per il ripristino a un istante preciso (*point-in-time recovery*).

### Backup logico e fisico a confronto

| | Logico (`mysqldump`) | Fisico (`mariabackup`, XtraBackup, copia dei file) |
|---|---|---|
| Contenuto | istruzioni SQL (`CREATE`, `INSERT`) | copia dei file di dati |
| Portabilità | alta: si ripristina anche su altre versioni | bassa: stessa versione/architettura |
| Velocità su DB grandi | lenta (ricostruisce tutto) | rapida |
| Leggibile/modificabile | sì, è testo | no |
| Adatto a | database piccoli e medi, migrazioni | grandi basi dati, ripristino rapido |

Un backup completo giornaliero, unito ai **binary log** (che registrano ogni modifica), permette il *point-in-time recovery*: ripristinare lo stato di "ieri alle 18:30", poco prima di un errore, riapplicando i log fino a quel momento.

```mermaid
flowchart LR
    DB[(negozio)] -->|mysqldump ogni notte| F[negozio_AAAA-MM-GG.sql.gz]
    F -->|copia cifrata| R[Archivio remoto]
    F -.->|test di ripristino periodico| T[(negozio_test)]
```

> **Best practice**
> Il backup si considera valido solo dopo un **ripristino riuscito** su un server di prova: pianifica il test (almeno trimestrale) e annota quanto tempo richiede, perché è il tempo di fermo reale in caso di disastro. Cifra i backup prima di spostarli fuori sede: contengono tutti i dati personali dei clienti.

> **Errori comuni**
> 1. Ripristinare in un database che non esiste:
> ```bash
> mysql -u root -p negozio_test < negozio_backup.sql
> ```
> ```text
> ERROR 1049 (42000): Unknown database 'negozio_test'
> ```
> **Correzione**: crea prima il database (`mysql -u root -p -e "CREATE DATABASE negozio_test"`) oppure usa `mysqldump --databases negozio`, che include il `CREATE DATABASE` nel file.
> 2. Eseguire `mysqldump` con un utente senza i privilegi minimi (`SELECT`, `SHOW VIEW`, `TRIGGER`, `LOCK TABLES`, `EVENT`...):
> ```text
> mysqldump: Got error: 1044: "Access denied for user 'app_negozio'@'localhost' to database 'negozio'" when selecting the database
> ```
> **Correzione**: usa un utente dedicato al backup con esattamente quei privilegi (principio del minimo privilegio applicato anche al backup).

---
⬅️ [04 – Routine, trigger ed eventi](04-programmabilita-routine-trigger-eventi.md) · ➡️ [06 – NoSQL e JSON](06-nosql-e-json.md)
