# 01 – Creare e gestire database e tabelle

Finora abbiamo ragionato su entità, attributi e relazioni: disegni su carta, per quanto rigorosi. Un DBMS, però, non capisce un diagramma E/R: capisce istruzioni SQL. Il **DDL** esiste per tradurre il progetto in strutture concrete che il sistema può memorizzare, controllare e difendere. È come passare dal progetto dell'architetto alla costruzione dell'edificio: prima si scavano le fondamenta (il *database*), poi si costruiscono le stanze (le *tabelle*), infine si montano porte e serrature (i *vincoli*, guide 03 e 04).

Il problema che il DDL risolve è duplice. Da un lato, **dichiarare** in modo esplicito e centralizzato com'è fatto il dato, così che chiunque (persone o programmi) lo trovi sempre uguale. Dall'altro, permettere allo schema di **evolvere**: un negozio che nasce con i soli clienti oggi vorrà domani i fornitori, e `ALTER TABLE` consente di farlo senza ricominciare da zero. Dobbiamo però ricordare che un'istruzione DDL è potente e spesso *irreversibile*: in MariaDB/MySQL ogni DDL esegue un *commit implicito* e non può essere annullata con `ROLLBACK`.

Questa guida si collega al capitolo 02 (le tabelle che qui creiamo sono la traduzione del modello relazionale) e prepara le successive: la guida 02 spiega i tipi da scrivere dentro `CREATE TABLE`, la 03 e la 04 i vincoli, la 05 mette tutto insieme costruendo lo schema Negozio completo.

## Schema e istanza: due cose diverse

Il **DDL** (*Data Definition Language*) è la parte di SQL che definisce la **struttura** dei dati: database, tabelle, vincoli, indici. I comandi principali sono tre: `CREATE` (crea), `ALTER` (modifica), `DROP` (elimina). Il **DML** (*Data Manipulation Language*: `INSERT`, `UPDATE`, `DELETE`) lavora invece sul *contenuto* delle tabelle ed è oggetto del capitolo 04.

Conviene poi fissare due termini. Lo **schema** è la descrizione della struttura (nomi di tabelle, colonne, tipi, vincoli): cambia raramente ed è ciò che il DDL manipola. L'**istanza** (o *stato*) è l'insieme dei dati presenti in un certo momento: cambia di continuo ed è ciò che il DML manipola. Lo schema è lo stampo della torta, l'istanza è la torta di oggi.

| | DDL | DML |
|---|---|---|
| Agisce su | schema (struttura) | istanza (dati) |
| Comandi | `CREATE`, `ALTER`, `DROP`, `TRUNCATE`, `RENAME` | `INSERT`, `UPDATE`, `DELETE` (`SELECT` per le interrogazioni) |
| Transazionale in MariaDB/MySQL | **No**: commit implicito | Sì (con InnoDB) |
| Frequenza d'uso | rara, pianificata | continua |

## 1. Il database: CREATE, USE, DROP

Un *database* (o *schema*, in MariaDB/MySQL i due termini sono sinonimi) è il contenitore di tabelle.

```sql
CREATE DATABASE negozio
  CHARACTER SET utf8mb4          -- insieme di caratteri: copre anche accenti ed emoji
  COLLATE utf8mb4_unicode_ci;    -- regole di confronto/ordinamento (ci = case insensitive)
```

```text
Query OK, 1 row affected (0.00 sec)
```

```sql
SHOW DATABASES;      -- elenca i database visibili
USE negozio;         -- seleziona il database di lavoro
SELECT DATABASE();   -- quale database è selezionato?
```

```text
Database changed
+------------+
| DATABASE() |
+------------+
| negozio    |
+------------+
1 row in set (0.00 sec)
```

Per eliminare: `DROP DATABASE negozio;`. È **irreversibile** e cancella tutte le tabelle contenute.

Le varianti `IF NOT EXISTS` / `IF EXISTS` rendono gli script **rieseguibili** senza errori:

```sql
CREATE DATABASE IF NOT EXISTS negozio;   -- nessun errore se esiste già (solo un warning)
DROP DATABASE IF EXISTS negozio;         -- nessun errore se non esiste
```

### Charset e collation: perché `utf8mb4`

Il *charset* stabilisce quali caratteri si possono memorizzare e quanti byte occupano; la *collation* come si confrontano e ordinano.

| Charset | Byte per carattere | Note |
|---|---|---|
| `latin1` | 1 | Solo lingue dell'Europa occidentale; storico default di MySQL 5.x |
| `utf8` (alias `utf8mb3`) | fino a 3 | **Incompleto**: non memorizza emoji e molti ideogrammi |
| `utf8mb4` | fino a 4 | UTF-8 vero e completo: lo standard da usare |

Con `utf8mb4_unicode_ci` il confronto `'rossi' = 'ROSSI'` è vero e `'e' = 'è'` pure (confronto insensibile a maiuscole e accenti). Con una collation `_bin` il confronto è invece esatto.

> **Best practice**
> Dichiara sempre `utf8mb4` a livello di database; le tabelle lo ereditano. Anche il client deve usarlo (`SET NAMES utf8mb4;`), altrimenti gli accenti si "rompono" (`Ã¨` al posto di `è`).

> **Differenze tra DBMS**
> **PostgreSQL**: `CREATE DATABASE negozio ENCODING 'UTF8';` e `\c negozio` al posto di `USE`; un database contiene più *schema*, quindi i due termini non sono sinonimi. **SQLite**: un database è un singolo file, si apre con `sqlite3 negozio.db`; non esistono `CREATE DATABASE` né `USE`; il testo è UTF-8 per default.

> **Errori comuni**
> **Errore:** creare un database che esiste già, oppure creare una tabella senza aver selezionato alcun database.
> **Messaggi:** `CREATE DATABASE negozio;` → `ERROR 1007 (HY000): Can't create database 'negozio'; database exists`; `CREATE TABLE t (id INT);` senza `USE` → `ERROR 1046 (3D000): No database selected`.
> **Correzione:** `CREATE DATABASE IF NOT EXISTS negozio;` e `USE negozio;` (oppure nome qualificato `negozio.t`) prima di creare le tabelle.

## 2. La tabella: CREATE TABLE

Sintassi generale:

```sql
CREATE TABLE nome_tabella (
  nome_colonna tipo [vincoli di colonna],
  ...
  [vincoli di tabella]
) ENGINE=InnoDB;
```

Esempio minimo con la tabella `categorie` del Negozio online:

```sql
CREATE TABLE categorie (
  id_categoria INT AUTO_INCREMENT PRIMARY KEY,  -- chiave primaria numerica generata dal DBMS
  nome VARCHAR(50) NOT NULL UNIQUE              -- obbligatorio e non duplicabile
) ENGINE=InnoDB;                                -- motore transazionale con chiavi esterne
```

```text
Query OK, 0 rows affected (0.02 sec)
```

**Motore (ENGINE).** In MariaDB/MySQL il motore decide *come* i dati sono memorizzati. **InnoDB** è il default moderno e supporta **transazioni** e **chiavi esterne** (guida 04). MyISAM, più vecchio, *accetta* la sintassi `FOREIGN KEY` ma la ignora silenziosamente.

> **Best practice – naming**
> Nomi in `snake_case`, minuscoli, senza spazi né accenti; chiavi primarie `id_<entità>`, chiavi esterne con lo **stesso nome** della chiave referenziata (`id_cliente`); stessa regola (singolare o plurale) per tutte le tabelle. Su Linux i nomi di tabella sono *case sensitive*: scrivere sempre minuscolo evita sorprese.

### Una tabella, tre modi di crearla

Oltre alla forma estesa, esistono scorciatoie utili per copiare tabelle esistenti:

| Forma | Copia struttura | Copia indici/PK | Copia dati | Copia FK |
|---|---|---|---|---|
| `CREATE TABLE copia (...)` esplicita | come scritta | come scritto | no | come scritte |
| `CREATE TABLE copia LIKE originale;` | sì | **sì** | no | no |
| `CREATE TABLE copia AS SELECT * FROM originale;` | sì (tipi dedotti) | **no** | sì | no |

```sql
CREATE TABLE clienti_bak LIKE clienti;                   -- stessa struttura, indici compresi, vuota
INSERT INTO clienti_bak SELECT * FROM clienti;           -- copia i dati
SELECT COUNT(*) AS righe FROM clienti_bak;
```

```text
+-------+
| righe |
+-------+
|    12 |
+-------+
1 row in set (0.00 sec)
```

Le 12 righe sono quelle dei clienti del Negozio. Si noti che una tabella può essere qualificata con il database (`negozio.clienti_bak`), utile per lavorare su un database senza selezionarlo.

> **Tip & Trick**
> `CREATE TEMPORARY TABLE tmp AS SELECT ...;` crea una tabella che esiste **solo per la sessione corrente** e sparisce alla disconnessione: ideale per calcoli intermedi o prove, senza sporcare lo schema.

> **Errori comuni**
> **Errore:** rieseguire un `CREATE TABLE` già eseguito.
> **Messaggio:** `ERROR 1050 (42S01): Table 'categorie' already exists`.
> **Correzione:** `CREATE TABLE IF NOT EXISTS ...` se si vuole ignorare l'esistenza, oppure `DROP TABLE IF EXISTS categorie;` prima se si vuole ricrearla (attenzione: perde i dati).

## 3. Ispezionare la struttura: SHOW e DESCRIBE

```sql
SHOW TABLES;
```

```text
+-------------------+
| Tables_in_negozio |
+-------------------+
| categorie         |
| clienti           |
| dettaglio_ordini  |
| ordini            |
| prodotti          |
| recensioni        |
+-------------------+
6 rows in set (0.00 sec)
```

```sql
DESCRIBE prodotti;     -- sinonimi: DESC prodotti; SHOW COLUMNS FROM prodotti;
```

```text
+--------------+--------------+------+-----+---------+----------------+
| Field        | Type         | Null | Key | Default | Extra          |
+--------------+--------------+------+-----+---------+----------------+
| id_prodotto  | int(11)      | NO   | PRI | NULL    | auto_increment |
| nome         | varchar(100) | NO   |     | NULL    |                |
| id_categoria | int(11)      | YES  | MUL | NULL    |                |
| prezzo       | decimal(8,2) | NO   |     | NULL    |                |
| giacenza     | int(11)      | NO   |     | 0       |                |
+--------------+--------------+------+-----+---------+----------------+
5 rows in set (0.00 sec)
```

`Key`: `PRI` = chiave primaria, `UNI` = unique, `MUL` = indice non unico (qui creato dalla chiave esterna). (MySQL 8 mostra `int` invece di `int(11)`.)

`SHOW CREATE TABLE` restituisce lo statement completo che ricrea la tabella, comprese le opzioni implicite:

```sql
SHOW CREATE TABLE categorie\G
```

```text
*************************** 1. row ***************************
       Table: categorie
Create Table: CREATE TABLE `categorie` (
  `id_categoria` int(11) NOT NULL AUTO_INCREMENT,
  `nome` varchar(50) NOT NULL,
  PRIMARY KEY (`id_categoria`),
  UNIQUE KEY `nome` (`nome`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
1 row in set (0.00 sec)
```

Nota `AUTO_INCREMENT=6`: dopo il popolamento con id da 1 a 5, il prossimo id generato sarà 6.

> **Tip & Trick**
> `\G` al posto di `;` stampa il risultato in verticale, ideale per `SHOW CREATE TABLE`. È anche il modo più rapido per scoprire il **nome automatico** di un vincolo (`ordini_ibfk_1`) da usare in un `ALTER TABLE ... DROP`.

## 4. ALTER TABLE: modificare una tabella esistente

Gli schemi cambiano nel tempo: nascono nuovi requisiti, si scoprono errori di progetto. `ALTER TABLE` evita di ricreare la tabella (e perdere i dati). Il DBMS, per eseguirlo, può dover **ricostruire la tabella** copiando tutte le righe: su tabelle da milioni di righe l'operazione può durare minuti e bloccare altri accessi. Per questo le modifiche di schema si pianificano e si provano prima su una copia.

| Operazione | Sintassi |
|---|---|
| Aggiungere colonna | `ALTER TABLE clienti ADD COLUMN telefono VARCHAR(20) NULL AFTER citta;` |
| Modificare tipo/vincoli | `ALTER TABLE clienti MODIFY COLUMN telefono VARCHAR(30) NOT NULL DEFAULT '';` |
| Rinominare colonna | `ALTER TABLE clienti RENAME COLUMN telefono TO cellulare;` (MariaDB ≥ 10.5, MySQL 8; prima: `CHANGE COLUMN telefono cellulare VARCHAR(30)`) |
| Eliminare colonna | `ALTER TABLE clienti DROP COLUMN cellulare;` |
| Rinominare tabella | `ALTER TABLE clienti RENAME TO utenti;` oppure `RENAME TABLE clienti TO utenti;` |
| Aggiungere vincolo | `ALTER TABLE prodotti ADD CONSTRAINT chk_prezzo CHECK (prezzo >= 0);` |
| Eliminare vincolo | `ALTER TABLE prodotti DROP CONSTRAINT chk_prezzo;` |

Esempio su `clienti`:

```sql
ALTER TABLE clienti ADD COLUMN telefono VARCHAR(20) NULL AFTER citta;  -- nuova colonna opzionale
ALTER TABLE clienti DROP COLUMN telefono;                              -- annulla la modifica
```

Ciascuna delle due istruzioni risponde:

```text
Query OK, 0 rows affected (0.03 sec)
Records: 0  Duplicates: 0  Warnings: 0
```

Le righe già presenti ricevono `NULL` (o il `DEFAULT`) nella nuova colonna. Aggiungere una colonna `NOT NULL` a una tabella piena senza `DEFAULT` assegna il valore "vuoto" del tipo (`''`, `0`): indica sempre un `DEFAULT`.

> **Errori comuni**
> **Errore:** restringere un tipo con dati già presenti, ad es. `ALTER TABLE clienti MODIFY nome VARCHAR(3);`
> **Messaggio:** `ERROR 1265 (01000): Data truncated for column 'nome' at row 1` (in modalità non rigorosa solo un warning, con dati **troncati**).
> **Correzione:** controllare prima la lunghezza massima (`SELECT MAX(CHAR_LENGTH(nome)) FROM clienti;`) e fare un backup.

Più modifiche possono essere raggruppate in **un solo** `ALTER` (una sola ricostruzione, quindi più efficiente e atomico):

```sql
ALTER TABLE clienti
  ADD COLUMN telefono VARCHAR(20) NULL AFTER citta,      -- aggiunge...
  ADD COLUMN newsletter BOOLEAN NOT NULL DEFAULT FALSE;  -- ...e aggiunge ancora, in un'unica istruzione

ALTER TABLE clienti                                      -- ripristina lo schema originale del Negozio
  DROP COLUMN telefono,
  DROP COLUMN newsletter;
```

> **Best practice**
> Raggruppa le modifiche correlate in un solo `ALTER TABLE` e, prima di cambiare tipo o lunghezza di una colonna, misura i dati reali. Per esempio sul Negozio:
>
> ```sql
> SELECT MAX(LENGTH(nome)) AS max_nome, MAX(LENGTH(email)) AS max_email FROM clienti;
> ```
>
> ```text
> +----------+-----------+
> | max_nome | max_email |
> +----------+-----------+
> |        6 |        21 |
> +----------+-----------+
> 1 row in set (0.00 sec)
> ```
>
> Il nome più lungo ha 6 caratteri: un `VARCHAR(3)` troncherebbe i dati, mentre `VARCHAR(50)` è abbondante.

> **Tip & Trick**
> `ALTER TABLE ... ALGORITHM=INPLACE, LOCK=NONE` (MariaDB/MySQL InnoDB) chiede al DBMS di modificare senza ricostruire né bloccare le scritture; se l'operazione non lo consente, il comando **fallisce subito** invece di bloccare la tabella.

> **Differenze tra DBMS**
> **PostgreSQL**: `ALTER TABLE t ALTER COLUMN c TYPE VARCHAR(30);` (non `MODIFY`) e `ALTER COLUMN c SET NOT NULL`. **SQLite**: `ALTER TABLE` è limitato (`ADD COLUMN`, `RENAME`, e dalla 3.35 `DROP COLUMN`); per altre modifiche si ricrea la tabella e si copiano i dati.

## 5. DROP TABLE, TRUNCATE TABLE e DELETE

Quando una tabella non serve più, o va azzerata, ci sono tre strumenti. La scelta dipende da **cosa si vuole conservare** (struttura? contatore? possibilità di annullare?) e da **quante righe** sono coinvolte. `DELETE` è un comando DML: elimina le righe una a una, rispetta il `WHERE`, può essere annullato e attiva eventuali *trigger* (procedure automatiche, capitolo 08). `TRUNCATE` è DDL: in pratica scarta e ricrea la tabella vuota, quindi è molto più rapido ma non selettivo né annullabile. `DROP` rimuove l'oggetto stesso.

| | `DELETE FROM t` | `TRUNCATE TABLE t` | `DROP TABLE t` |
|---|---|---|---|
| Tipo | DML | DDL | DDL |
| Cosa elimina | Righe (anche con `WHERE`) | **Tutte** le righe | Righe **e struttura** |
| Struttura | Resta | Resta | Sparisce |
| `AUTO_INCREMENT` | Non si azzera | Si azzera | Tabella inesistente |
| Annullabile con `ROLLBACK` | Sì (in transazione) | **No** (commit implicito) | **No** |
| Velocità su tabelle grandi | Lenta (riga per riga) | Molto veloce | Veloce |
| Se referenziata da chiavi esterne | Ammesso se nessuna riga figlia lo impedisce | **Rifiutato** | **Rifiutato** |

```sql
DROP TABLE IF EXISTS clienti_bak;      -- elimina la copia creata nel paragrafo 2 (se esiste)
DROP TABLE IF EXISTS copia1, copia2;   -- più tabelle in un colpo solo
```

Con più tabelle legate da chiavi esterne si eliminano prima le *figlie* e poi i *padri* (guida 04): `DROP TABLE clienti` fallisce finché esiste `ordini`, che lo referenzia.

> **Errori comuni**
> **Errore:** `TRUNCATE TABLE clienti;` quando `ordini` ha una chiave esterna verso `clienti`.
> **Messaggio:** `` ERROR 1701 (42000): Cannot truncate a table referenced in a foreign key constraint (`negozio`.`ordini`, CONSTRAINT `ordini_ibfk_1` FOREIGN KEY (`id_cliente`) REFERENCES `negozio`.`clienti` (`id_cliente`)) ``. Analogo con `DROP TABLE clienti`: `ERROR 3730 (HY000): Cannot drop table 'clienti' referenced by a foreign key constraint 'ordini_ibfk_1' on table 'ordini'.` (MariaDB: `ERROR 1451 (23000): Cannot delete or update a parent row...`).
> **Correzione:** eliminare prima le tabelle *figlie* (ordine inverso di creazione), oppure disattivare temporaneamente il controllo con `SET FOREIGN_KEY_CHECKS=0;` (e riattivarlo con `=1`), consapevoli del rischio di dati incoerenti.

> **Best practice**
> Prima di un `DROP` o `TRUNCATE` in produzione: backup e verifica del database selezionato (`SELECT DATABASE();`). Negli script di apprendimento usa `IF EXISTS` per renderli rieseguibili.

---

⬅️ [README del capitolo](README.md) · ➡️ [02 – Tipi di dato](02-tipi-di-dato.md)
