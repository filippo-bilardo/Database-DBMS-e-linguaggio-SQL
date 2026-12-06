# Guida 02 – Il DBMS: architettura, funzioni, livelli di astrazione, ACID

Nella [guida 01](01-dati-informazioni-archivi.md) abbiamo visto che un database promette dati integrati, condivisi e coerenti. Ma una collezione di dati, da sola, non fa nulla: serve un **software** che mantenga queste promesse, impedisca a un programma sbagliato di rovinare i dati, gestisca cento utenti contemporanei e recuperi tutto dopo un'interruzione di corrente. Questo software è il DBMS.

Un'analogia: il database è la biblioteca (gli scaffali e i libri), il DBMS è il **bibliotecario**. Nessuno prende i libri direttamente: si chiede al bibliotecario, che conosce l'organizzazione, controlla i permessi, registra i prestiti ed evita che due persone portino via la stessa copia. Se gli scaffali vengono riorganizzati, i lettori continuano a chiedere nello stesso modo.

In questa guida scomponiamo il DBMS in tre modi complementari: come **architettura** (quali componenti e quale percorso compie una richiesta), come **insieme di funzioni** (che cosa sa fare) e come **livelli di astrazione** (che cosa nasconde a chi lo usa). Chiudiamo con le transazioni e le proprietà ACID, che garantiscono la correttezza anche in caso di errori. Nella [guida 03](03-modelli-dei-dati.md) vedremo *come* il DBMS organizza i dati (il modello), e nella [guida 04](04-ambiente-di-lavoro.md) ne installeremo uno.

## 1. Che cos'è un DBMS

Il **DBMS** (*Database Management System*, sistema di gestione di basi di dati) è il software che sta tra le applicazioni e i dati fisici. Esempi: MariaDB, MySQL, PostgreSQL, SQLite, Oracle, SQL Server. Nessuna applicazione tocca direttamente i file del database: chiede tutto al DBMS.

Da qui in poi useremo questi termini:

- **database**: i dati organizzati (es. `negozio`);
- **schema**: la descrizione della struttura (tabelle, colonne, vincoli);
- **istanza**: i dati presenti in un certo momento;
- **query**: una richiesta al DBMS espressa in SQL.

## 2. Architettura client/server

MariaDB e MySQL usano un'architettura **client/server**: un processo **server** (`mariadbd` / `mysqld`) gestisce i dati e ascolta sulla porta TCP **3306**; i **client** (riga di comando, phpMyAdmin, DBeaver, applicazioni) si collegano e inviano comandi.

```mermaid
flowchart LR
  C1[Client mysql] -->|SQL, porta 3306| S
  C2[phpMyAdmin] --> S
  C3[App web / DBeaver] --> S
  subgraph S[Server DBMS]
    P[Parser e ottimizzatore] --> E[Motore di esecuzione]
    E --> ST[Storage engine InnoDB]
  end
  ST --> D[(File dei dati su disco)]
```

Dentro il server, una query attraversa vari componenti:

| Componente | Compito |
|---|---|
| Gestore connessioni | Autentica l'utente, apre una sessione |
| Parser | Controlla sintassi e riferimenti a tabelle/colonne |
| Ottimizzatore | Sceglie il modo più efficiente per eseguire la query (es. usare un indice) |
| Motore di esecuzione | Esegue il piano scelto |
| **Storage engine** | Legge e scrive i dati su disco; in MariaDB/MySQL il predefinito è **InnoDB** (transazioni, chiavi esterne) |
| Gestore transazioni e log | Garantisce coerenza e ripristino |

> **Differenze tra DBMS**
> PostgreSQL ha un solo motore di storage integrato; **SQLite** non è client/server: è una libreria che legge direttamente un file `.db`, senza processo server e senza utenti.

### Il percorso di una query

Quando scrivi `SELECT nome FROM prodotti WHERE prezzo < 20;` accade questo:

```mermaid
sequenceDiagram
  participant C as Client mysql
  participant S as Server
  participant O as Ottimizzatore
  participant E as InnoDB
  C->>S: connessione + autenticazione
  C->>S: testo della query SQL
  S->>S: parser: sintassi e nomi corretti?
  S->>O: piano di esecuzione (indice o scansione?)
  O->>E: leggi le righe necessarie
  E-->>S: righe dal disco / dalla cache
  S-->>C: tabella risultato
```

Il linguaggio SQL è **dichiarativo**: tu descrivi *che cosa* vuoi, l'ottimizzatore decide *come* ottenerlo. È una differenza essenziale rispetto all'approccio a file, in cui il programmatore scrive il ciclo che scorre il file. Vedremo come ispezionare il piano con `EXPLAIN` nel capitolo 8.

Puoi vedere quale motore usa una tabella con `SHOW CREATE TABLE`:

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

(`AUTO_INCREMENT=6` perché l'ultima categoria ha id 5.) In MySQL 8 il tipo appare come `int` senza `(11)`.

> **Tip & Trick**
> `SHOW CREATE TABLE nome\G` è il modo più veloce per vedere *tutto* di una tabella (colonne, chiavi, motore, charset) e per copiarne la definizione in un altro database.

> **Tip & Trick**
> `STATUS;` (o `\s`) nel client mostra versione del server, utente connesso, database corrente e tipo di connessione: utile per capire a quale server (locale, Docker, remoto) sei collegato.

## 3. Le funzioni di un DBMS

1. **Definizione dei dati** (DDL): creare tabelle e vincoli, `CREATE TABLE`.
2. **Manipolazione** (DML): inserire, modificare, cancellare, interrogare.
3. **Controllo dell'integrità**: rifiutare dati non validi.
4. **Gestione della concorrenza**: più utenti contemporanei senza interferenze.
5. **Sicurezza**: utenti, privilegi (`GRANT`).
6. **Backup e ripristino**.
7. **Ottimizzazione** delle interrogazioni.

Esempio di controllo dell'integrità sul database `negozio`: la colonna `prezzo` ha `CHECK (prezzo >= 0)`. Un inserimento con prezzo negativo viene rifiutato dal DBMS, qualunque sia l'applicazione che lo chiede:

```sql
INSERT INTO prodotti (nome, prezzo) VALUES ('Prova', -5);
```

```text
ERROR 4025 (23000): CONSTRAINT `prodotti.prezzo` failed for `negozio`.`prodotti`
```

(Il testo esatto cambia con il DBMS: in MySQL 8 l'errore è `ERROR 3819 (HY000): Check constraint 'prodotti_chk_1' is violated.`)

Altri due vincoli che il DBMS fa rispettare sempre, qualunque programma stia scrivendo:

> **Errori comuni**
> *Errore*: inserire un cliente con un'email già presente (la colonna è `UNIQUE`).
> ```sql
> INSERT INTO clienti (nome, cognome, email, data_iscrizione)
> VALUES ('Anna', 'Rossi', 'anna.rossi@mail.it', '2024-01-01');
> ```
> ```text
> ERROR 1062 (23000): Duplicate entry 'anna.rossi@mail.it' for key 'email'
> ```
> *Correzione*: verificare se il cliente esiste già (`SELECT ... WHERE email = ...`) e aggiornarlo invece di duplicarlo, oppure usare un'email diversa. Il messaggio è il DBMS che difende l'unicità: non va "aggirato".

> **Errori comuni**
> *Errore*: cancellare un cliente che ha ordini.
> ```sql
> DELETE FROM clienti WHERE id_cliente = 1;
> ```
> ```text
> ERROR 1451 (23000): Cannot delete or update a parent row: a foreign key constraint fails (`negozio`.`ordini`, CONSTRAINT `ordini_ibfk_1` FOREIGN KEY (`id_cliente`) REFERENCES `clienti` (`id_cliente`))
> ```
> *Correzione*: il DBMS impedisce di lasciare ordini "orfani". Si cancellano prima (o si archiviano) gli ordini del cliente, oppure si dichiara `ON DELETE CASCADE` se è il comportamento voluto (capitolo 3).

## 4. I livelli di astrazione (architettura ANSI/SPARC)

Il DBMS nasconde i dettagli in tre livelli, ottenendo l'**indipendenza dei dati**.

| Livello | Descrive | Esempio |
|---|---|---|
| **Esterno** (viste) | Ciò che vede ogni utente/applicazione | Il magazzino vede solo `prodotti` e `giacenza`, non i dati dei clienti |
| **Logico** (concettuale) | Struttura complessiva: tabelle, colonne, vincoli | `CREATE TABLE clienti (...)` |
| **Fisico** (interno) | Come i dati stanno su disco: file, indici, pagine | File `.ibd` di InnoDB, indice sull'email |

```mermaid
flowchart TB
  V1[Vista: magazzino] --> L
  V2[Vista: marketing] --> L
  L[Schema logico: tabelle e vincoli] --> F[Schema fisico: file e indici]
```

Due conseguenze importanti:

- **Indipendenza fisica**: posso aggiungere un indice o spostare i file senza cambiare una riga delle query.
- **Indipendenza logica**: posso aggiungere una colonna senza rompere le applicazioni che usano una vista invariata.

Esempio di livello esterno: una **vista** per il magazzino che nasconde il prezzo di acquisto e i dati dei clienti (le viste saranno approfondite nel capitolo 8):

```sql
CREATE VIEW v_magazzino AS
SELECT id_prodotto, nome, giacenza FROM prodotti;  -- solo ciò che serve al magazzino
```

> **Best practice**
> Le applicazioni dovrebbero accedere ai dati tramite viste o interfacce stabili e dare all'utente solo i privilegi necessari (minimo privilegio): così le modifiche allo schema non si propagano ovunque e un errore non può danneggiare dati che non gli competono.

## 5. Transazioni e proprietà ACID (cenni)

Una **transazione** è un gruppo di operazioni trattate come un'unità indivisibile. Esempio: registrare un ordine significa inserire una riga in `ordini`, righe in `dettaglio_ordini` e ridurre la `giacenza`. Se si interrompe a metà, il database sarebbe incoerente.

Le proprietà **ACID**:

| Lettera | Proprietà | Significato | Esempio |
|---|---|---|---|
| **A** | Atomicità | Tutto o niente | Se la scrittura del dettaglio fallisce, anche l'ordine viene annullato |
| **C** | Consistenza | Si passa da uno stato valido a un altro valido | Dopo l'ordine nessuna giacenza è negativa |
| **I** | Isolamento | Transazioni concorrenti non si vedono a metà | Due clienti non comprano l'ultimo pezzo insieme |
| **D** | Durabilità | Un `COMMIT` resta anche dopo un crash | L'ordine confermato non sparisce al riavvio |

Sintassi preliminare (approfondita nel capitolo 8):

```sql
START TRANSACTION;   -- inizia la transazione
-- ...operazioni...
COMMIT;              -- conferma
-- oppure ROLLBACK;  -- annulla tutto
```

### Una transazione in azione

Proviamo a "vendere" un Mouse wireless (giacenza iniziale 50) e poi a ripensarci:

```sql
START TRANSACTION;                                          -- apre la transazione
UPDATE prodotti SET giacenza = giacenza - 1 WHERE id_prodotto = 2;  -- scala 1 pezzo
SELECT giacenza FROM prodotti WHERE id_prodotto = 2;        -- dentro la transazione vedo 49
ROLLBACK;                                                   -- annulla: torna tutto com'era
SELECT giacenza FROM prodotti WHERE id_prodotto = 2;        -- di nuovo 50
```

```text
Query OK, 0 rows affected (0.00 sec)

Query OK, 1 row affected (0.00 sec)
Rows matched: 1  Changed: 1  Warnings: 0

+----------+
| giacenza |
+----------+
|       49 |
+----------+
1 row in set (0.00 sec)

Query OK, 0 rows affected (0.00 sec)

+----------+
| giacenza |
+----------+
|       50 |
+----------+
1 row in set (0.00 sec)
```

Se al posto di `ROLLBACK` si scrive `COMMIT`, la modifica diventa definitiva e visibile agli altri utenti.

> **Tip & Trick**
> Per default il client lavora in **autocommit**: ogni istruzione è già una transazione confermata. `SELECT @@autocommit;` restituisce `1`. Con `START TRANSACTION` sospendi l'autocommit fino a `COMMIT`/`ROLLBACK`: usalo per provare modifiche delicate, poi decidi.

> **Errori comuni**
> *Errore*: credere di poter annullare con `ROLLBACK` dopo aver eseguito un `UPDATE` in autocommit, senza `START TRANSACTION`. Il `ROLLBACK` non produce errore ma **non annulla nulla** (la modifica era già confermata). Su una tabella MyISAM, che non è transazionale, nemmeno `START TRANSACTION` aiuta: serve InnoDB. Verifica con `SHOW CREATE TABLE`.

### Livelli di isolamento (cenni)

L'**isolamento** ha diversi gradi: più è alto, più sicuro ma più lento. Il predefinito di InnoDB è `REPEATABLE READ`.

| Livello | Evita |
|---|---|
| `READ UNCOMMITTED` | Quasi niente (si leggono modifiche non confermate) |
| `READ COMMITTED` | Letture "sporche" |
| `REPEATABLE READ` (default MariaDB/MySQL) | Letture sporche e non ripetibili |
| `SERIALIZABLE` | Tutte le anomalie, ma con minore concorrenza |

> **Differenze tra DBMS**
> Il livello predefinito in PostgreSQL è `READ COMMITTED`; in SQLite le transazioni sono serializzate sull'intero file (un solo scrittore alla volta).

> **Best practice**
> Usa sempre un motore transazionale (InnoDB). Il vecchio MyISAM non supporta transazioni né chiavi esterne: nei nuovi progetti va evitato.

## 6. Utenti del sistema

| Ruolo | Attività |
|---|---|
| **DBA** (amministratore) | Installa, configura, backup, sicurezza |
| **Progettista** | Disegna lo schema |
| **Sviluppatore** | Scrive applicazioni e query |
| **Utente finale** | Usa le applicazioni |

---
⬅️ [Guida 01](01-dati-informazioni-archivi.md) | ➡️ [Guida 03 – Modelli dei dati](03-modelli-dei-dati.md)
