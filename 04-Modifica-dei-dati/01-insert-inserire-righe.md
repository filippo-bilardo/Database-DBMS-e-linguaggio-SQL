# Guida 01 – INSERT: inserire nuove righe

## Perché esiste l'INSERT

Un database nasce vuoto: le istruzioni `CREATE TABLE` costruiscono soltanto gli "scaffali" vuoti di un magazzino. Qualcuno deve poi portare la merce. `INSERT` è il comando che porta i dati *dentro* le tabelle, una riga alla volta o a blocchi, ed è l'unico modo (insieme al caricamento di file) con cui un'applicazione, un sito di e-commerce o un utente registrano un nuovo cliente, un nuovo ordine, una nuova recensione.

Il problema non è però solo "scrivere dei valori": ogni riga inserita deve rispettare le regole che abbiamo dichiarato nel capitolo 3 (tipi, `NOT NULL`, `UNIQUE`, chiavi esterne, `CHECK`). Pensa alla segreteria di una scuola che accetta una nuova iscrizione: controlla che il modulo sia completo, che lo studente non sia già iscritto, che la classe esista. Il DBMS fa lo stesso, in automatico, a ogni `INSERT`, e rifiuta l'intera istruzione se un solo controllo fallisce.

Questa guida è la prima del capitolo: qui impariamo a **creare** righe; nella [guida 02](02-update-modificare-righe.md) le **modificheremo**, nella [03](03-delete-truncate-drop.md) le **elimineremo**, e nelle [04](04-vincoli-errori-e-upsert.md) e [05](05-transazioni-per-annullare-errori.md) vedremo cosa succede quando qualcosa va storto.

Fino ad ora abbiamo creato le tabelle (capitolo 3). Un database vuoto però non serve a nulla: in questa guida impariamo a **popolarlo**. Il linguaggio SQL che modifica i dati si chiama **DML** (*Data Manipulation Language*) e comprende `INSERT`, `UPDATE` e `DELETE`. Le istruzioni DDL (`CREATE`, `DROP`...) modificano invece la *struttura*.

Useremo lo scenario **Negozio online** (`database-esempio/negozio_schema.sql`). Ogni esempio parte dal database appena caricato, salvo diversa indicazione.

## 1. Inserire una riga

La forma fondamentale è:

```sql
INSERT INTO clienti (nome, cognome, email, citta, data_iscrizione) -- tabella e colonne che riempiamo
VALUES ('Laura', 'Fontana', 'laura.fontana@mail.it', 'Bologna', '2024-08-01'); -- un valore per colonna, nello stesso ordine
```

```text
Query OK, 1 row affected (0.00 sec)
```

Regole da ricordare:

- stringhe e date vanno fra apici singoli; i numeri no; `NULL` è una parola chiave, senza apici;
- i valori si associano alle colonne **per posizione**;
- le colonne omesse ricevono il valore `DEFAULT` della colonna (se esiste), oppure `NULL` se la colonna lo ammette; `id_cliente` è `AUTO_INCREMENT` e viene generato dal DBMS.

È possibile omettere l'elenco delle colonne (`INSERT INTO clienti VALUES (...)`), ma allora bisogna fornire **tutte** le colonne nell'ordine di definizione. Se la tabella cambia, la query si rompe.

> **Best practice**
> Scrivi sempre l'elenco esplicito delle colonne. Il codice resta valido se in futuro viene aggiunta una colonna e si legge senza consultare lo schema.

### Cosa controlla il DBMS prima di scrivere la riga

```mermaid
flowchart TD
    A[INSERT] --> B{Numero di valori<br/>= numero di colonne?}
    B -- no --> E1[ERROR 1136]
    B -- sì --> C{Tipi compatibili?<br/>lunghezze rispettate?}
    C -- no --> E2[ERROR 1366 / 1292 / 1406]
    C -- sì --> D{NOT NULL, UNIQUE,<br/>CHECK rispettati?}
    D -- no --> E3[ERROR 1048 / 1062 / 4025]
    D -- sì --> F{Chiavi esterne<br/>valide?}
    F -- no --> E4[ERROR 1452]
    F -- sì --> G[Riga scritta: 1 row affected]
```

I valori vanno scritti secondo il tipo della colonna:

| Tipo di colonna | Come si scrive il valore | Esempio |
|---|---|---|
| `INT`, `DECIMAL` | numero senza apici, punto come separatore decimale | `19.90` (non `19,90`) |
| `VARCHAR`, `CHAR` | testo fra apici singoli; l'apice interno si raddoppia | `'L''Aquila'` |
| `DATE` | stringa nel formato `'AAAA-MM-GG'` | `'2024-08-01'` |
| `ENUM` | una delle stringhe elencate nella definizione | `'spedito'` |
| qualsiasi colonna nullable | `NULL` (senza apici) | `NULL` |

> **Errori comuni**
> Scrivere la data nel formato "all'italiana" o un testo al posto di un numero.
> ```sql
> INSERT INTO clienti (nome, cognome, email, data_iscrizione)
> VALUES ('Dario', 'Villa', 'dario.villa@mail.it', '01/08/2024');
> INSERT INTO prodotti (nome, prezzo, giacenza) VALUES ('Penna', 1.20, 'molte');
> ```
> ```text
> ERROR 1292 (22007): Incorrect date value: '01/08/2024' for column `negozio`.`clienti`.`data_iscrizione` at row 1
> ERROR 1366 (HY000): Incorrect integer value: 'molte' for column `negozio`.`prodotti`.`giacenza` at row 1
> ```
> **Correzione:** le date si scrivono `'2024-08-01'` (formato ISO); i numeri senza apici e con il punto decimale. Una stringa troppo lunga per `VARCHAR(n)` produce invece `ERROR 1406 (22001): Data too long for column 'nome' at row 1`.

> **Best practice**
> Non inserire a mano i valori delle colonne `AUTO_INCREMENT`: lascia generare l'id al DBMS. Assegnarli manualmente (come fanno gli script di popolamento iniziale) è lecito solo per dati di riferimento con id "stabili", e dopo un inserimento manuale il contatore interno si riallinea al massimo presente.

### Valori di default

Nella tabella `ordini` la colonna `stato` ha `DEFAULT 'in_lavorazione'`. Omettendola otteniamo il valore predefinito; con la parola chiave `DEFAULT` possiamo anche richiederlo esplicitamente.

```sql
INSERT INTO ordini (id_cliente, data_ordine) -- stato omesso: userà il DEFAULT
VALUES (13, '2024-08-02');
```

```sql
SELECT id_ordine, id_cliente, data_ordine, stato
FROM ordini
WHERE id_cliente = 13;
```

```text
+-----------+------------+-------------+----------------+
| id_ordine | id_cliente | data_ordine | stato          |
+-----------+------------+-------------+----------------+
|        16 |         13 | 2024-08-02  | in_lavorazione |
+-----------+------------+-------------+----------------+
1 row in set (0.00 sec)
```

> **Tip & Trick**
> MariaDB/MySQL accettano anche la sintassi `INSERT ... SET`, che accoppia nome e valore e rende evidente l'associazione colonna-valore (non è standard, quindi non portabile):
> ```sql
> INSERT INTO categorie SET nome = 'Giardino';
> ```
> Per caricare un file di istruzioni dal client: `SOURCE percorso/script.sql;` oppure da shell `mysql -u utente -p negozio < script.sql`.

## 2. Inserire più righe in un'unica istruzione

Si separano le tuple con una virgola:

```sql
INSERT INTO categorie (nome) -- id_categoria è AUTO_INCREMENT
VALUES ('Cucina'), ('Musica'); -- due righe con una sola istruzione
```

```text
Query OK, 2 rows affected (0.00 sec)
Records: 2  Duplicates: 0  Warnings: 0
```

```sql
SELECT id_categoria, nome FROM categorie ORDER BY id_categoria;
```

```text
+--------------+-------------+
| id_categoria | nome        |
+--------------+-------------+
|            1 | Informatica |
|            2 | Libri       |
|            3 | Casa        |
|            4 | Sport       |
|            5 | Giochi      |
|            6 | Cucina      |
|            7 | Musica      |
+--------------+-------------+
7 rows in set (0.00 sec)
```

**Perché è meglio di più `INSERT` separati?** Un solo round-trip verso il server, un solo parsing, e l'istruzione è **atomica**: se una delle righe viola un vincolo, non viene inserita nessuna riga (con InnoDB). Per caricare migliaia di righe, i batch da qualche centinaio di tuple sono molto più veloci di una query per riga.

## 3. INSERT ... SELECT: copiare dati da altre tabelle

Invece di `VALUES` si può fornire il risultato di una `SELECT`. È il modo standard per **copiare, archiviare, trasformare** dati.

```sql
CREATE TABLE prodotti_esauriti ( -- tabella d'appoggio
  id_prodotto INT PRIMARY KEY,
  nome VARCHAR(100),
  prezzo DECIMAL(8,2)
);

INSERT INTO prodotti_esauriti (id_prodotto, nome, prezzo) -- colonne di destinazione
SELECT id_prodotto, nome, prezzo -- stesse colonne, stesso numero e tipo compatibile
FROM prodotti
WHERE giacenza = 0; -- solo i prodotti terminati
```

```text
Query OK, 2 rows affected (0.00 sec)
Records: 2  Duplicates: 0  Warnings: 0
```

```sql
SELECT * FROM prodotti_esauriti ORDER BY id_prodotto;
```

```text
+-------------+--------------------+--------+
| id_prodotto | nome               | prezzo |
+-------------+--------------------+--------+
|           4 | Monitor 24 pollici | 149.00 |
|          12 | Zaino da trekking  |  64.50 |
+-------------+--------------------+--------+
2 rows in set (0.00 sec)
```

Nella `SELECT` si possono usare espressioni e funzioni, trasformando i dati mentre vengono copiati. Esempio: un listino dei libri con prezzo scontato del 10%.

```sql
CREATE TABLE listino_libri (nome VARCHAR(100), prezzo_scontato DECIMAL(8,2));

INSERT INTO listino_libri (nome, prezzo_scontato)
SELECT nome, ROUND(prezzo * 0.90, 2) -- calcolo eseguito durante la copia
FROM prodotti
WHERE id_categoria = 2; -- solo i libri
```

```text
Query OK, 3 rows affected (0.00 sec)
Records: 3  Duplicates: 0  Warnings: 0
```

```sql
SELECT * FROM listino_libri ORDER BY nome;
```

```text
+--------------------+-----------------+
| nome               | prezzo_scontato |
+--------------------+-----------------+
| Introduzione a SQL |           26.91 |
| Manuale di Python  |           30.60 |
| Romanzo giallo     |           11.25 |
+--------------------+-----------------+
3 rows in set (0.00 sec)
```

| Alternativa | Quando usarla |
|---|---|
| `INSERT ... VALUES` | pochi dati noti a priori (form di registrazione) |
| `INSERT ... SELECT` | i dati esistono già nel database (archivio, copia, report) |
| `LOAD DATA INFILE` / `mysqlimport` | file CSV con migliaia/milioni di righe |

La corrispondenza è **per posizione**, non per nome: la prima colonna della `SELECT` va alla prima colonna elencata dopo `INSERT INTO`. I nomi possono quindi essere diversi, ma numero e tipi devono combaciare.

> **Tip & Trick**
> `CREATE TABLE copia AS SELECT * FROM originale;` crea e riempie una tabella in un colpo solo (utile per un backup rapido prima di una modifica rischiosa). Non copia però chiavi, indici e vincoli: per una copia identica si usa `CREATE TABLE copia LIKE originale;` seguito da `INSERT INTO copia SELECT * FROM originale;`.

> **Best practice**
> Con `INSERT ... SELECT` esegui prima la sola `SELECT` per controllare cosa verrà copiato, e verifica il numero di righe nel messaggio `Records: N`. Evita `SELECT *`: se le due tabelle cambiano struttura, l'istruzione si rompe o, peggio, sposta i dati nelle colonne sbagliate.

## 4. AUTO_INCREMENT e LAST_INSERT_ID()

Una colonna `AUTO_INCREMENT` assegna da sola il valore successivo (massimo attuale + 1, per InnoDB il contatore interno). Conseguenze importanti:

- non si deve (di norma) inserire a mano la chiave primaria;
- i numeri non vengono mai riusati: se si cancella la riga 16, la prossima sarà 17 o più;
- un `INSERT` **fallito** può comunque consumare un numero: nella sequenza si formano dei "buchi". È normale e innocuo; la chiave serve a identificare, non a contare.

Come si conosce l'id appena generato, ad esempio per inserire subito le righe figlie? Con `LAST_INSERT_ID()`:

```sql
INSERT INTO ordini (id_cliente, data_ordine) VALUES (13, '2024-08-02'); -- genera id_ordine = 16

SELECT LAST_INSERT_ID(); -- id generato dall'ULTIMO INSERT di QUESTA connessione
```

```text
+------------------+
| LAST_INSERT_ID() |
+------------------+
|               16 |
+------------------+
1 row in set (0.00 sec)
```

```sql
INSERT INTO dettaglio_ordini (id_ordine, id_prodotto, quantita, prezzo_unitario)
VALUES (LAST_INSERT_ID(), 2, 1, 19.90); -- la riga figlia punta all'ordine appena creato
```

Il flusso tipico "padre e figli" è quindi: inserisci il padre, leggi l'id, inserisci i figli usando quell'id. La sequenza è sempre *padre prima, figli dopo*, altrimenti la chiave esterna rifiuta i figli (errore 1452, guida 04).

```mermaid
sequenceDiagram
    participant App as Applicazione
    participant DB as MariaDB
    App->>DB: INSERT INTO ordini (...)
    DB-->>App: OK, id_ordine = 16
    App->>DB: SELECT LAST_INSERT_ID()
    DB-->>App: 16
    App->>DB: INSERT INTO dettaglio_ordini (16, ...)
    DB-->>App: OK
```

> **Tip & Trick**
> Per sapere il prossimo valore che verrà assegnato: `SELECT AUTO_INCREMENT FROM information_schema.TABLES WHERE TABLE_SCHEMA = 'negozio' AND TABLE_NAME = 'ordini';`. Per riallineare il contatore (solo su tabelle vuote o a scopo di test): `ALTER TABLE ordini AUTO_INCREMENT = 100;`.

`LAST_INSERT_ID()` è **per connessione**: due utenti che inseriscono contemporaneamente non si "rubano" l'id a vicenda. Dopo un `INSERT` multi-riga restituisce l'id della **prima** riga inserita, non dell'ultima.

> **Differenze tra DBMS**
>
> | | MariaDB/MySQL | PostgreSQL | SQLite |
> |---|---|---|---|
> | Chiave automatica | `AUTO_INCREMENT` | `SERIAL` o `GENERATED ... AS IDENTITY` | `INTEGER PRIMARY KEY` (opz. `AUTOINCREMENT`) |
> | Ultimo id generato | `LAST_INSERT_ID()` | `INSERT ... RETURNING id` | `last_insert_rowid()` |
> | Inserimento multi-riga | sì | sì | sì (dalla 3.7.11) |
>
> In PostgreSQL la clausola `RETURNING` restituisce direttamente le colonne della riga inserita (esiste anche in MariaDB ≥ 10.5 per `INSERT`).

> **Errori comuni**
> Inserire un numero di valori diverso dal numero di colonne.
> ```sql
> INSERT INTO categorie (nome) VALUES ('Auto', 'Moto');
> ```
> ```text
> ERROR 1136 (21S01): Column count doesn't match value count at row 1
> ```
> **Correzione:** una colonna, un valore; per due categorie servono due tuple: `VALUES ('Auto'), ('Moto')`.

---

⬅️ [README del capitolo](README.md) · ➡️ [Guida 02 – UPDATE](02-update-modificare-righe.md)
