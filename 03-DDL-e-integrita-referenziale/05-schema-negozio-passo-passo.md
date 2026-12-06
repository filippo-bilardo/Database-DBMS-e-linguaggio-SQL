# 05 – Costruire lo schema "Negozio online" passo-passo

Dopo quattro guide di strumenti, serve un cantiere vero. Una cosa è sapere che esistono `CREATE TABLE`, tipi e chiavi esterne; un'altra è metterli insieme in un progetto dove ogni scelta ha una ragione. Questa guida è l'equivalente di un laboratorio: partiamo dai requisiti del negozio, scegliamo l'ordine di costruzione, spieghiamo il *perché* di ogni colonna e vincolo, e chiudiamo con una verifica quantitativa (i conteggi per tabella) che prova che il database è stato caricato correttamente.

Il problema da risolvere è tipico: **riprodurre in modo affidabile** lo stesso database su qualsiasi macchina (la tua, quella del compagno, un server), anche a distanza di mesi. La risposta sono gli *script SQL*: file di testo versionabili che contengono l'intero schema e i dati iniziali. Uno script ben scritto è **idempotente** (rieseguibile: ricrea sempre lo stesso stato) e **ordinato** (rispetta le dipendenze fra tabelle). Questo approccio si chiama in gergo *infrastructure as code* e, per i database, *migrazioni*.

Lo schema che costruiamo è quello usato per tutto il corso: nei capitoli successivi lo interrogheremo (05-07) e ne amplieremo la gestione (04, 08). Le guide 01-04 ci hanno fornito i mattoni: comandi (01), tipi (02), vincoli (03), chiavi esterne (04). Qui li ritroviamo uno a uno, con il motivo della scelta accanto.

## Le scelte di progetto in sintesi

| Tabella | Chiave | Vincoli notevoli | Perché |
|---|---|---|---|
| `categorie` | `id_categoria` (surrogata) | `nome` `UNIQUE` | niente categorie doppie |
| `clienti` | `id_cliente` | `email` `UNIQUE`, `citta` `NULL` | l'email identifica la persona, la città è facoltativa |
| `prodotti` | `id_prodotto` | `CHECK` su prezzo e giacenza; FK `SET NULL` | un prodotto sopravvive alla sua categoria |
| `ordini` | `id_ordine` | `ENUM` per lo stato; FK `RESTRICT` | non si cancella un cliente con ordini |
| `dettaglio_ordini` | `(id_ordine, id_prodotto)` composta | `quantita > 0`; FK `CASCADE` | le righe non esistono senza l'ordine |
| `recensioni` | `id_recensione` | `voto BETWEEN 1 AND 5` | voto valido per definizione |

> **Best practice**
> Scrivi gli script **idempotenti**: `DROP DATABASE IF EXISTS` in testa e `INSERT` con id espliciti. Così chi li esegue due volte ottiene lo stesso database e non un errore di duplicati (`ERROR 1062`).

Lo script completo è nei file [`database-esempio/negozio_schema.sql`](../database-esempio/negozio_schema.sql) e [`database-esempio/negozio_dati.sql`](../database-esempio/negozio_dati.sql); qui lo costruiamo un pezzo alla volta, spiegando le scelte, e lo riportiamo per intero nei paragrafi 3 (struttura) e 4 (dati).

## 1. Requisiti e ordine di costruzione

Il negozio vende **prodotti** raggruppati (facoltativamente) in **categorie**; i **clienti** effettuano **ordini**; ogni ordine contiene più prodotti (**dettaglio_ordini**); i clienti scrivono **recensioni** sui prodotti.

```mermaid
erDiagram
    categorie ||--o{ prodotti : "classifica"
    clienti ||--o{ ordini : "effettua"
    clienti ||--o{ recensioni : "scrive"
    prodotti ||--o{ recensioni : "riceve"
    ordini ||--|{ dettaglio_ordini : "contiene"
    prodotti ||--o{ dettaglio_ordini : "compare in"
    categorie { int id_categoria PK }
    clienti { int id_cliente PK }
    prodotti {
        int id_prodotto PK
        int id_categoria FK
    }
    ordini {
        int id_ordine PK
        int id_cliente FK
    }
    dettaglio_ordini {
        int id_ordine PK "anche FK"
        int id_prodotto PK "anche FK"
    }
    recensioni {
        int id_recensione PK
        int id_prodotto FK
        int id_cliente FK
    }
```

Il diagramma mostra solo chiavi primarie (PK) ed esterne (FK); le altre colonne sono nello script del paragrafo 3. Poiché le FK richiedono che il padre esista, l'ordine è: `categorie` e `clienti` (indipendenti) → `prodotti` e `ordini` → `dettaglio_ordini` e `recensioni`.

## 2. Passo per passo

**Passo 1 – database.** `DROP ... IF EXISTS` rende lo script rieseguibile; `utf8mb4` per il testo.

```sql
DROP DATABASE IF EXISTS negozio;
CREATE DATABASE negozio CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE negozio;
```

**Passo 2 – `categorie`.** Solo chiave surrogata e nome; `UNIQUE` evita due categorie con lo stesso nome.

**Passo 3 – `clienti`.** `email` è `UNIQUE` (identifica la persona), `citta` è l'unica colonna `NULL`. Nomi e cognomi **non** sono unici.

**Passo 4 – `prodotti`.** `prezzo DECIMAL(8,2)` con `CHECK >= 0`; `giacenza` con `DEFAULT 0` e `CHECK >= 0`; `id_categoria` ammette `NULL` e ha FK con `ON UPDATE CASCADE ON DELETE SET NULL`.

**Passo 5 – `ordini`.** `stato` è un `ENUM` con default `in_lavorazione`; FK verso `clienti` con azione di default (`RESTRICT`).

**Passo 6 – `dettaglio_ordini`.** Chiave primaria **composta** `(id_ordine, id_prodotto)`; `ON DELETE CASCADE` verso `ordini`; `quantita > 0`. Il `prezzo_unitario` è copiato qui di proposito: conserva il prezzo *al momento della vendita*, anche se il listino cambia (denormalizzazione voluta e tipica).

**Passo 7 – `recensioni`.** `voto TINYINT` con `CHECK BETWEEN 1 AND 5`; `commento` facoltativo (`NULL`).

**Passo 8 – popolamento**, nello stesso ordine dei padri prima dei figli, con id espliciti per rendere i dati riproducibili.

## 3. Script completo di creazione (`negozio_schema.sql`)

```sql
DROP DATABASE IF EXISTS negozio;
CREATE DATABASE negozio CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE negozio;

CREATE TABLE categorie (
  id_categoria INT AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(50) NOT NULL UNIQUE
) ENGINE=InnoDB;

CREATE TABLE clienti (
  id_cliente INT AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(50) NOT NULL,
  cognome VARCHAR(50) NOT NULL,
  email VARCHAR(100) NOT NULL UNIQUE,
  citta VARCHAR(50) NULL,
  data_iscrizione DATE NOT NULL
) ENGINE=InnoDB;

CREATE TABLE prodotti (
  id_prodotto INT AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(100) NOT NULL,
  id_categoria INT NULL,
  prezzo DECIMAL(8,2) NOT NULL CHECK (prezzo >= 0),
  giacenza INT NOT NULL DEFAULT 0 CHECK (giacenza >= 0),
  FOREIGN KEY (id_categoria) REFERENCES categorie(id_categoria)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE ordini (
  id_ordine INT AUTO_INCREMENT PRIMARY KEY,
  id_cliente INT NOT NULL,
  data_ordine DATE NOT NULL,
  stato ENUM('in_lavorazione','spedito','consegnato','annullato') NOT NULL DEFAULT 'in_lavorazione',
  FOREIGN KEY (id_cliente) REFERENCES clienti(id_cliente)
) ENGINE=InnoDB;

CREATE TABLE dettaglio_ordini (
  id_ordine INT NOT NULL,
  id_prodotto INT NOT NULL,
  quantita INT NOT NULL CHECK (quantita > 0),
  prezzo_unitario DECIMAL(8,2) NOT NULL,
  PRIMARY KEY (id_ordine, id_prodotto),
  FOREIGN KEY (id_ordine) REFERENCES ordini(id_ordine) ON DELETE CASCADE,
  FOREIGN KEY (id_prodotto) REFERENCES prodotti(id_prodotto)
) ENGINE=InnoDB;

CREATE TABLE recensioni (
  id_recensione INT AUTO_INCREMENT PRIMARY KEY,
  id_prodotto INT NOT NULL,
  id_cliente INT NOT NULL,
  voto TINYINT NOT NULL CHECK (voto BETWEEN 1 AND 5),
  commento VARCHAR(255) NULL,
  FOREIGN KEY (id_prodotto) REFERENCES prodotti(id_prodotto),
  FOREIGN KEY (id_cliente) REFERENCES clienti(id_cliente)
) ENGINE=InnoDB;

SOURCE negozio_dati.sql;
```

`SOURCE` è un comando del client `mysql` (non SQL) che esegue il contenuto di un altro file: per usarlo il file `negozio_dati.sql` deve essere nella cartella corrente. In alternativa: `mysql -u root -p < negozio_schema.sql` (da `database-esempio/`).

## 4. Script completo di popolamento (`negozio_dati.sql`)

```sql
INSERT INTO categorie (id_categoria, nome) VALUES
(1,'Informatica'),(2,'Libri'),(3,'Casa'),(4,'Sport'),(5,'Giochi');

INSERT INTO clienti (id_cliente, nome, cognome, email, citta, data_iscrizione) VALUES
(1,'Anna','Rossi','anna.rossi@mail.it','Torino','2023-01-15'),
(2,'Marco','Bianchi','marco.bianchi@mail.it','Milano','2023-02-20'),
(3,'Luca','Verdi','luca.verdi@mail.it','Torino','2023-03-05'),
(4,'Sara','Neri','sara.neri@mail.it','Roma','2023-03-18'),
(5,'Giulia','Russo','giulia.russo@mail.it',NULL,'2023-04-02'),
(6,'Paolo','Ferrari','paolo.ferrari@mail.it','Milano','2023-05-11'),
(7,'Elena','Gallo','elena.gallo@mail.it','Napoli','2023-06-21'),
(8,'Davide','Conti','davide.conti@mail.it','Torino','2023-07-07'),
(9,'Chiara','Marino','chiara.marino@mail.it',NULL,'2023-08-30'),
(10,'Franco','Greco','franco.greco@mail.it','Roma','2023-09-14'),
(11,'Anna','Bruno','anna.bruno@mail.it','Napoli','2023-10-01'),
(12,'Marco','Rossi','marco.rossi@mail.it','Torino','2023-11-23');

INSERT INTO prodotti (id_prodotto, nome, id_categoria, prezzo, giacenza) VALUES
(1,'Notebook 15 pollici',1,799.00,10),
(2,'Mouse wireless',1,19.90,50),
(3,'Tastiera meccanica',1,59.90,25),
(4,'Monitor 24 pollici',1,149.00,0),
(5,'Introduzione a SQL',2,29.90,40),
(6,'Romanzo giallo',2,12.50,60),
(7,'Manuale di Python',2,34.00,15),
(8,'Lampada da scrivania',3,24.90,30),
(9,'Sedia ergonomica',3,129.00,8),
(10,'Pallone da calcio',4,19.90,45),
(11,'Racchetta da tennis',4,89.00,12),
(12,'Zaino da trekking',4,64.50,0),
(13,'Cavo USB-C',1,7.90,200),
(14,'Cuffie bluetooth',1,49.90,35),
(15,'Poster vintage',NULL,9.90,100);

INSERT INTO ordini (id_ordine, id_cliente, data_ordine, stato) VALUES
(1,1,'2024-01-10','consegnato'),
(2,1,'2024-02-14','consegnato'),
(3,2,'2024-02-20','consegnato'),
(4,3,'2024-03-03','spedito'),
(5,4,'2024-03-15','consegnato'),
(6,2,'2024-03-28','annullato'),
(7,5,'2024-04-05','consegnato'),
(8,6,'2024-04-18','spedito'),
(9,1,'2024-05-02','in_lavorazione'),
(10,7,'2024-05-09','consegnato'),
(11,8,'2024-05-21','in_lavorazione'),
(12,3,'2024-06-01','consegnato'),
(13,10,'2024-06-12','spedito'),
(14,4,'2024-06-20','in_lavorazione'),
(15,6,'2024-07-01','consegnato');

INSERT INTO dettaglio_ordini (id_ordine, id_prodotto, quantita, prezzo_unitario) VALUES
(1,1,1,799.00),(1,2,2,19.90),
(2,5,1,29.90),(2,6,3,12.50),
(3,3,1,59.90),(3,13,2,7.90),
(4,9,1,129.00),
(5,10,2,19.90),(5,11,1,89.00),
(6,14,1,49.90),
(7,7,1,34.00),(7,8,1,24.90),
(8,1,1,799.00),(8,3,1,59.90),(8,14,1,49.90),
(9,5,2,29.90),
(10,8,2,24.90),(10,2,1,19.90),
(11,13,5,7.90),
(12,11,1,89.00),(12,6,1,12.50),
(13,2,1,19.90),(13,14,2,49.90),
(14,5,1,29.90),(14,7,1,34.00),
(15,9,1,129.00),(15,13,1,7.90);

INSERT INTO recensioni (id_recensione, id_prodotto, id_cliente, voto, commento) VALUES
(1,1,1,5,'Veloce e leggero'),
(2,1,6,4,NULL),
(3,2,1,3,'Funziona ma scatta'),
(4,5,1,5,'Chiaro e completo'),
(5,5,4,4,NULL),
(6,9,3,5,'Molto comoda'),
(7,14,6,2,'Batteria scarsa'),
(8,14,10,4,NULL),
(9,11,3,3,NULL),
(10,6,3,5,'Appassionante');
```

> **Differenze tra DBMS**
> Per portare lo script su altri sistemi vanno adattati: `AUTO_INCREMENT` → `GENERATED ALWAYS AS IDENTITY` (PostgreSQL) o `INTEGER PRIMARY KEY` (SQLite); `ENUM(...)` → `CREATE TYPE ... AS ENUM` (PostgreSQL) o `CHECK (stato IN (...))` (SQLite); `ENGINE=InnoDB` e `CREATE DATABASE`/`USE` vanno rimossi. Il comando per eseguire un file è `SOURCE file.sql` (mysql), `\i file.sql` (psql), `.read file.sql` (sqlite3). Con SQLite ricorda `PRAGMA foreign_keys = ON;`.

> **Best practice**
> Separa **schema** (DDL) e **dati** (DML) in due file: puoi ricreare la struttura senza i dati o caricare dati di test diversi. Tieni gli script sotto controllo di versione (Git).

## 5. Verifica: i conteggi per tabella

Dopo il caricamento controlliamo che le righe siano quelle attese:

```sql
SELECT 'categorie' AS tabella, COUNT(*) AS righe FROM categorie
UNION ALL SELECT 'clienti', COUNT(*) FROM clienti
UNION ALL SELECT 'prodotti', COUNT(*) FROM prodotti
UNION ALL SELECT 'ordini', COUNT(*) FROM ordini
UNION ALL SELECT 'dettaglio_ordini', COUNT(*) FROM dettaglio_ordini
UNION ALL SELECT 'recensioni', COUNT(*) FROM recensioni;
```

```text
+------------------+-------+
| tabella          | righe |
+------------------+-------+
| categorie        |     5 |
| clienti          |    12 |
| prodotti         |    15 |
| ordini           |    15 |
| dettaglio_ordini |    27 |
| recensioni       |    10 |
+------------------+-------+
6 rows in set (0.00 sec)
```

Totale: 84 righe.

I conteggi non sono un dettaglio formale: sono un **test di caricamento**. Se `dettaglio_ordini` ne avesse 26, una riga sarebbe stata persa (ad esempio una riga dimenticata nello script o un `INSERT` interrotto da un errore). Il numero è anche coerente con gli ordini: ogni ordine ha almeno una riga di dettaglio (27 righe per 15 ordini). Un'altra verifica utile confronta righe e totali di alcuni ordini con i valori attesi:

```sql
SELECT id_ordine, COUNT(*) AS righe, SUM(quantita * prezzo_unitario) AS totale
FROM dettaglio_ordini
WHERE id_ordine <= 4
GROUP BY id_ordine
ORDER BY id_ordine;
```

```text
+-----------+-------+--------+
| id_ordine | righe | totale |
+-----------+-------+--------+
|         1 |     2 | 838.80 |
|         2 |     2 |  67.40 |
|         3 |     2 |  75.70 |
|         4 |     1 | 129.00 |
+-----------+-------+--------+
4 rows in set (0.00 sec)
```

Ad esempio l'ordine 1 vale 799,00 + 2 × 19,90 = 838,80. Un controllo di non violazione dei `CHECK` sui dati caricati deve restituire un insieme vuoto:

```sql
SELECT id_prodotto, nome, prezzo FROM prodotti WHERE prezzo < 0 OR giacenza < 0;
```

```text
Empty set (0.00 sec)
```

I dati contengono anche alcuni "casi limite" voluti, che serviranno negli esempi dei capitoli successivi; anche questi si possono verificare:

| Caratteristica | Query | Risultato |
|---|---|---|
| Clienti senza città (`NULL`) | `SELECT COUNT(*) FROM clienti WHERE citta IS NULL;` | 2 (Giulia Russo, Chiara Marino) |
| Prodotti senza categoria | `... FROM prodotti WHERE id_categoria IS NULL;` | 1 (Poster vintage) |
| Prodotti con giacenza 0 | `... FROM prodotti WHERE giacenza = 0;` | 2 (Monitor 24 pollici, Zaino da trekking) |
| Recensioni senza commento | `... FROM recensioni WHERE commento IS NULL;` | 4 |

> **Tip & Trick**
> Dopo qualsiasi importazione, crea l'abitudine di eseguire un piccolo "script di collaudo": conteggi per tabella, ricerca di orfani con `LEFT JOIN ... IS NULL` (guida 04) e controlli sui valori limite. Dura pochi secondi e scopre la maggior parte degli errori di caricamento.

> **Errori comuni**
> **Errore:** eseguire `negozio_dati.sql` prima dello schema, o caricare le tabelle figlie prima dei padri: `INSERT INTO ordini ... VALUES (1,1,'2024-01-10','consegnato');` su `clienti` vuota.
> **Messaggio:** `` ERROR 1452 (23000): Cannot add or update a child row: a foreign key constraint fails (`negozio`.`ordini`, CONSTRAINT `ordini_ibfk_1` FOREIGN KEY (`id_cliente`) REFERENCES `clienti` (`id_cliente`)) ``.
> **Correzione:** rispettare l'ordine padri → figli (categorie, clienti, prodotti, ordini, dettaglio_ordini, recensioni), come nello script.

Verifica anche la struttura con `SHOW TABLES;` e `SHOW CREATE TABLE prodotti\G` (output di MariaDB):

```text
Create Table: CREATE TABLE `prodotti` (
  `id_prodotto` int(11) NOT NULL AUTO_INCREMENT,
  `nome` varchar(100) NOT NULL,
  `id_categoria` int(11) DEFAULT NULL,
  `prezzo` decimal(8,2) NOT NULL CHECK (`prezzo` >= 0),
  `giacenza` int(11) NOT NULL DEFAULT 0 CHECK (`giacenza` >= 0),
  PRIMARY KEY (`id_prodotto`),
  KEY `id_categoria` (`id_categoria`),
  CONSTRAINT `prodotti_ibfk_1` FOREIGN KEY (`id_categoria`) REFERENCES `categorie` (`id_categoria`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=16 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
```

(In MySQL 8 i `CHECK` appaiono come `CONSTRAINT `prodotti_chk_1` CHECK (...)` separati.)

> **Tip & Trick**
> Per rigiocare dopo esperimenti distruttivi (come i `DELETE` della guida 04) basta rieseguire lo script: `mysql -u root -p < negozio_schema.sql`. Per fare uno *snapshot* di una tabella prima di modificarla: `CREATE TABLE prodotti_bak AS SELECT * FROM prodotti;` (copia i dati, non i vincoli) oppure `CREATE TABLE prodotti_bak LIKE prodotti;` (copia la struttura con gli indici, senza FK né dati).

> **Errori comuni**
> **Errore:** eseguire lo script da una cartella diversa, con `SOURCE negozio_dati.sql` che non trova il file.
> **Messaggio:** `ERROR: Failed to open file 'negozio_dati.sql', error: 2`.
> **Correzione:** spostarsi nella cartella (`cd database-esempio`) o usare il percorso completo `SOURCE /percorso/negozio_dati.sql;`.

---

⬅️ [04 – Chiavi esterne](04-chiavi-esterne.md) · ➡️ [06 – Quiz di autovalutazione](06-quiz-di-autovalutazione.md)
