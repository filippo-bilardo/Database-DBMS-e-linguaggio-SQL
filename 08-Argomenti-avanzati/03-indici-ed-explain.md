# 03 – Indici ed EXPLAIN

Un **indice** è una struttura dati ausiliaria che permette di trovare le righe di una tabella senza leggerla tutta, come l'indice analitico di un libro: invece di sfogliare 300 pagine cerchi la parola e vai alla pagina giusta.

## Introduzione: il problema della ricerca

Con 15 ordini nessuna query è lenta. Ma un negozio reale accumula milioni di righe, e a quel punto la domanda "mostrami gli ordini del cliente 1" diventa un problema di **algoritmi**: senza ulteriori informazioni, il DBMS non può fare altro che leggere ogni riga della tabella e controllare se `id_cliente = 1` (*scansione completa*, costo proporzionale al numero di righe, O(n)). Se la tabella cresce di dieci volte, la query diventa dieci volte più lenta. Un'applicazione che era veloce in fase di test può diventare inutilizzabile in produzione, senza che una sola riga di codice sia cambiata.

L'analogia è quella di un libro: per trovare la parola "transazione" puoi leggere tutte le pagine, oppure consultare l'indice analitico in fondo, che elenca i termini in ordine alfabetico con il numero di pagina. Il prezzo è che l'indice occupa pagine in più e va aggiornato a ogni nuova edizione. Nei database è lo stesso compromesso: **un indice accelera le letture e rallenta le scritture**. La competenza da acquisire non è "creare indici", ma *decidere quali* creare, misurarne l'effetto con `EXPLAIN` e riconoscere quando sono inutili.

La guida si collega alle precedenti in due modi: gli indici rendono più veloci anche le query sulle [viste](01-viste.md) (quando l'algoritmo è `MERGE`), e riducono il numero di righe bloccate dalle [transazioni](02-transazioni.md). Quanto imparato qui servirà nella [guida 04](04-programmabilita-routine-trigger-eventi.md), dove i trigger eseguono query a ogni scrittura: un trigger con una query senza indice può rallentare tutto il sistema.

## 1. Come funziona un indice B-tree

L'indice di default di InnoDB è un **B-tree** (albero bilanciato): i valori della colonna sono tenuti **ordinati** in nodi, e ogni ricerca scende dalla radice alle foglie in pochi passi (di solito 3–4 anche con milioni di righe: costo logaritmico invece che lineare).

```mermaid
flowchart TD
    R["radice: 2024-04-01 | 2024-06-01"] --> A["foglia: 2024-01-10 ... 2024-03-28"]
    R --> B["foglia: 2024-04-05 ... 2024-05-21"]
    R --> C["foglia: 2024-06-01 ... 2024-07-01"]
    B --> P["puntatori alle righe (chiave primaria)"]
```

Conseguenze dell'ordinamento:

- servono per `=`, `<`, `>`, `BETWEEN`, `IN`, `ORDER BY` e `LIKE 'abc%'` (prefisso);
- **non** servono per `LIKE '%abc'` (suffisso) né per condizioni su un'espressione della colonna.

In InnoDB la tabella stessa è un B-tree ordinato per **chiave primaria** (*indice clustered*). Gli altri indici (*secondari*) contengono il valore indicizzato più la chiave primaria. Gli indici sono creati automaticamente per `PRIMARY KEY`, per `UNIQUE` (`clienti.email`, `categorie.nome`) e per le chiavi esterne (`ordini.id_cliente`).

### Tipi di indice a confronto

| Tipo | Struttura | Adatto a | Non adatto a | Dove |
|---|---|---|---|---|
| **B-tree** | albero ordinato | `=`, intervalli, `ORDER BY`, prefisso `LIKE` | ricerche per parola dentro un testo | InnoDB, MyISAM (default) |
| **Hash** | tabella hash | solo uguaglianza esatta, velocissima | intervalli, ordinamento | tabelle `MEMORY`; indice hash *adattivo* interno di InnoDB |
| **FULLTEXT** | indice invertito parola → documenti | ricerca di parole in testi lunghi (`MATCH ... AGAINST`) | confronti esatti su codici | InnoDB, MyISAM |
| **SPATIAL** (R-tree) | alberi di rettangoli | dati geografici | dati normali | tipi `POINT`, `POLYGON` |

Nel resto della guida si parla sempre di B-tree, il caso largamente più comune.

> **Differenze tra DBMS**
> PostgreSQL offre molti più tipi: B-tree (default), Hash, GIN (array, JSON, testo), GiST, BRIN (tabelle enormi ordinate per natura) e **indici parziali** (`CREATE INDEX ... WHERE stato = 'in_lavorazione'`), assenti in MySQL. SQLite usa B-tree e supporta indici parziali e su espressioni.

## 2. Creare e vedere gli indici

```sql
CREATE INDEX idx_ordini_data ON ordini (data_ordine);   -- indice semplice
CREATE UNIQUE INDEX idx_prodotti_nome ON prodotti (nome); -- impone anche l'unicità
SHOW INDEX FROM ordini;                                  -- elenca gli indici
DROP INDEX idx_ordini_data ON ordini;                    -- elimina
```

`SHOW INDEX FROM ordini` (colonne principali) mostra, oltre a `PRIMARY` su `id_ordine`, l'indice sulla chiave esterna:

```text
+--------+------------+------------+--------------+-------------+-------------+
| Table  | Non_unique | Key_name   | Seq_in_index | Column_name | Cardinality |
+--------+------------+------------+--------------+-------------+-------------+
| ordini |          0 | PRIMARY    |            1 | id_ordine   |          15 |
| ordini |          1 | id_cliente |            1 | id_cliente  |           9 |
+--------+------------+------------+--------------+-------------+-------------+
2 rows in set (0.00 sec)
```

La **cardinalità** è il numero di valori distinti: 9 clienti diversi hanno fatto ordini su 15 ordini totali. (Nel client reale compaiono altre colonne e il valore è una stima.)

## 3. Selettività: quando un indice conviene

La **selettività** è il rapporto tra valori distinti e righe: più è alta, più l'indice restringe la ricerca.

| Colonna | Valori distinti / righe | Selettività | Indice utile? |
|---|---|---|---|
| `clienti.email` | 12 / 12 | massima (unica) | sì |
| `clienti.cognome` | 11 / 12 | alta | sì |
| `clienti.citta` | 4 / 12 (2 NULL) | bassa | poco |
| `ordini.stato` | 4 / 15 | bassa | di solito no |

Per controllare la selettività si contano i valori distinti. Sulla tabella `ordini` (15 righe):

```sql
SELECT COUNT(*)                    AS righe,
       COUNT(DISTINCT id_cliente)  AS clienti_distinti,
       COUNT(DISTINCT stato)       AS stati_distinti,
       COUNT(DISTINCT data_ordine) AS date_distinte
FROM ordini;
```

```text
+-------+------------------+----------------+---------------+
| righe | clienti_distinti | stati_distinti | date_distinte |
+-------+------------------+----------------+---------------+
|    15 |                9 |              4 |            15 |
+-------+------------------+----------------+---------------+
1 row in set (0.00 sec)
```

`data_ordine` ha selettività 15/15 = 100% (ogni ordine ha una data diversa nei nostri dati), `id_cliente` 9/15 = 60%, `stato` 4/15 ≈ 27%. Un altro caso: in `prodotti` la colonna `id_categoria` ha solo 4 valori distinti su 15 righe (il `NULL` non conta come valore): bassa selettività, anche se la chiave esterna ha comunque un indice obbligatorio per mantenere i vincoli.

> **Tip & Trick**
> Una regola pratica: un indice è promettente se una condizione tipica restituisce **meno del 5–10%** della tabella. Per colonne con pochi valori ma molto sbilanciati (es. `stato`: 99% `consegnato`, 1% `in_lavorazione`) l'indice è utile quando si cercano i valori *rari*.

Con colonne a bassa selettività l'ottimizzatore spesso preferisce la scansione completa: se una condizione restituisce più o meno il 20–30% della tabella, leggere tutto in sequenza costa meno di molti salti casuali.

## 4. Leggere EXPLAIN

`EXPLAIN` davanti a una `SELECT` mostra il **piano di esecuzione** senza eseguirla. Colonne importanti:

| Colonna | Significato |
|---|---|
| `type` | modo di accesso, dal migliore al peggiore: `system`/`const` → `eq_ref` → `ref` → `range` → `index` → `ALL` |
| `possible_keys` | indici candidati |
| `key` | indice scelto (`NULL` = nessuno) |
| `key_len` | byte dell'indice usati (indica quante colonne di un composto) |
| `ref` | con cosa si confronta l'indice (`const`, una colonna) |
| `rows` | **stima** delle righe da esaminare |
| `Extra` | dettagli: `Using where`, `Using index` (indice *covering*), `Using index condition`, `Using filesort`, `Using temporary` |

> **Differenze tra DBMS**
> I valori esatti di `rows` e perfino la scelta dell'indice dipendono da versione, statistiche e dimensione della tabella: su 15 righe un ottimizzatore reale può preferire `ALL` anche con un indice disponibile. Gli output seguenti sono quelli *attesi per un piano di accesso tipico* e servono per imparare a leggere le colonne. PostgreSQL usa `EXPLAIN` con un formato ad albero (`Seq Scan`, `Index Scan`); SQLite usa `EXPLAIN QUERY PLAN`.

### Caso 1 – chiave primaria: `const`

```sql
EXPLAIN SELECT * FROM clienti WHERE id_cliente = 5;
```

```text
+----+-------------+---------+-------+---------------+---------+---------+-------+------+-------+
| id | select_type | table   | type  | possible_keys | key     | key_len | ref   | rows | Extra |
+----+-------------+---------+-------+---------------+---------+---------+-------+------+-------+
|  1 | SIMPLE      | clienti | const | PRIMARY       | PRIMARY | 4       | const |    1 | NULL  |
+----+-------------+---------+-------+---------------+---------+---------+-------+------+-------+
1 row in set (0.00 sec)
```

`const`: la riga è identificata da una chiave unica, 1 riga. `key_len = 4` perché `INT` occupa 4 byte. Con `WHERE email = 'anna.rossi@mail.it'` si ha lo stesso `const`, `key = email` e `key_len = 402` (`VARCHAR(100)` in `utf8mb4` = 100 × 4 byte + 2 di lunghezza).

### Caso 2 – indice su chiave esterna: `ref`

```sql
EXPLAIN SELECT * FROM ordini WHERE id_cliente = 1;
```

```text
+----+-------------+--------+------+---------------+------------+---------+-------+------+-------+
| id | select_type | table  | type | possible_keys | key        | key_len | ref   | rows | Extra |
+----+-------------+--------+------+---------------+------------+---------+-------+------+-------+
|  1 | SIMPLE      | ordini | ref  | id_cliente    | id_cliente | 4       | const |    3 | NULL  |
+----+-------------+--------+------+---------------+------------+---------+-------+------+-------+
1 row in set (0.00 sec)
```

L'indice non è unico: possono esistere più righe (Anna ha ordinato 3 volte: ordini 1, 2, 9), quindi `ref` e non `const`; `rows = 3`.

### Caso 3 – nessun indice: `ALL`

```sql
EXPLAIN SELECT * FROM ordini WHERE stato = 'consegnato';
```

```text
+----+-------------+--------+------+---------------+------+---------+------+------+-------------+
| id | select_type | table  | type | possible_keys | key  | key_len | ref  | rows | Extra       |
+----+-------------+--------+------+---------------+------+---------+------+------+-------------+
|  1 | SIMPLE      | ordini | ALL  | NULL          | NULL | NULL    | NULL |   15 | Using where |
+----+-------------+--------+------+---------------+------+---------+------+------+-------------+
1 row in set (0.00 sec)
```

`ALL` = *full table scan*: tutte le 15 righe vengono lette e filtrate (`Using where`). Il risultato reale della query: 8 ordini su 15 sono `consegnato` (più della metà: un indice su `stato` qui non converrebbe comunque).

### Caso 4 – intervallo: `range`

Dopo `CREATE INDEX idx_ordini_data ON ordini (data_ordine)`:

```sql
EXPLAIN SELECT * FROM ordini
WHERE data_ordine BETWEEN '2024-05-01' AND '2024-05-31';   -- ordini 9, 10, 11
```

```text
+----+-------------+--------+-------+-----------------+-----------------+---------+------+------+-----------------------+
| id | select_type | table  | type  | possible_keys   | key             | key_len | ref  | rows | Extra                 |
+----+-------------+--------+-------+-----------------+-----------------+---------+------+------+-----------------------+
|  1 | SIMPLE      | ordini | range | idx_ordini_data | idx_ordini_data | 3       | NULL |    3 | Using index condition |
+----+-------------+--------+-------+-----------------+-----------------+---------+------+------+-----------------------+
1 row in set (0.00 sec)
```

`DATE` occupa 3 byte, da cui `key_len = 3`. `range` = visita di un tratto contiguo dell'indice, 3 righe.

### Caso 5 – l'indice annullato da una funzione

```sql
EXPLAIN SELECT * FROM ordini WHERE MONTH(data_ordine) = 5;   -- stesso risultato del caso 4
```

```text
+----+-------------+--------+------+---------------+------+---------+------+------+-------------+
| id | select_type | table  | type | possible_keys | key  | key_len | ref  | rows | Extra       |
+----+-------------+--------+------+---------------+------+---------+------+------+-------------+
|  1 | SIMPLE      | ordini | ALL  | NULL          | NULL | NULL    | NULL |   15 | Using where |
+----+-------------+--------+------+---------------+------+---------+------+------+-------------+
1 row in set (0.00 sec)
```

Applicando `MONTH()` alla colonna, il DBMS dovrebbe calcolare la funzione per **ogni riga** e l'ordinamento dell'indice è inutilizzabile. Si dice che la condizione non è **sargable** (*Search ARGument ABLE*). Riscrivi isolando la colonna (caso 4).

> **Errori comuni**
> Condizioni che disattivano l'indice sulla colonna:
> - `WHERE MONTH(data_ordine) = 5` → usa un intervallo `BETWEEN`/`>= AND <`;
> - `WHERE cognome LIKE '%ossi'` → il prefisso jolly impedisce la ricerca ordinata (`LIKE 'Ros%'` è invece `range`);
> - `WHERE prezzo + 10 > 50` → scrivi `prezzo > 40`;
> - confronto tra tipi diversi (`WHERE id_cliente = '5abc'`, stringa con colonna numerica) → conversione implicita su ogni riga.
> Nessun errore del DBMS: la query è corretta ma lenta. Lo si scopre solo con `EXPLAIN`.

## 5. Indici composti e regola del prefisso più a sinistra

Un indice su più colonne ordina per la prima colonna, a parità per la seconda, e così via (come l'elenco telefonico: cognome, poi nome).

```sql
CREATE INDEX idx_cliente_stato ON ordini (id_cliente, stato);
```

```sql
EXPLAIN SELECT * FROM ordini WHERE id_cliente = 1 AND stato = 'consegnato';
```

```text
+----+-------------+--------+------+------------------------------+-------------------+---------+-------------+------+-------+
| id | select_type | table  | type | possible_keys                | key               | key_len | ref         | rows | Extra |
+----+-------------+--------+------+------------------------------+-------------------+---------+-------------+------+-------+
|  1 | SIMPLE      | ordini | ref  | id_cliente,idx_cliente_stato | idx_cliente_stato | 5       | const,const |    2 | NULL  |
+----+-------------+--------+------+------------------------------+-------------------+---------+-------------+------+-------+
1 row in set (0.00 sec)
```

`key_len = 5` = 4 (`id_cliente` INT) + 1 (`stato` ENUM): sono usate **entrambe** le colonne, e `ref = const,const`. Righe trovate (query reale): gli ordini 1 e 2.

```sql
EXPLAIN SELECT * FROM ordini WHERE stato = 'consegnato';
```

Questa interrogazione non parte dalla colonna iniziale dell'indice: l'indice composto **non è utilizzabile**, e si ottiene lo stesso piano `ALL` del caso 3.

| Condizione | Usa `(id_cliente, stato)`? |
|---|---|
| `id_cliente = 1` | sì (solo prima colonna) |
| `id_cliente = 1 AND stato = '...'` | sì (entrambe) |
| `stato = '...'` | **no** (manca il prefisso) |

> **Best practice**
> Nell'indice composto metti per prime le colonne confrontate con `=`, poi quelle con intervalli. Un indice `(id_cliente, stato)` rende ridondante quello solo su `id_cliente` (si può eliminare), non il viceversa.

### Indici covering (`Using index`)

Se tutte le colonne richieste sono nell'indice, il DBMS non legge nemmeno la tabella. Poiché l'indice secondario contiene la chiave primaria:

```sql
EXPLAIN SELECT id_ordine FROM ordini WHERE id_cliente = 1;
```

```text
+----+-------------+--------+------+---------------+------------+---------+-------+------+-------------+
| id | select_type | table  | type | possible_keys | key        | key_len | ref   | rows | Extra       |
+----+-------------+--------+------+---------------+------------+---------+-------+------+-------------+
|  1 | SIMPLE      | ordini | ref  | id_cliente    | id_cliente | 4       | const |    3 | Using index |
+----+-------------+--------+------+---------------+------------+---------+-------+------+-------------+
1 row in set (0.00 sec)
```

*(Si ipotizza che l'indice `idx_cliente_stato` non sia ancora stato creato.)*

### EXPLAIN con JOIN

```sql
EXPLAIN SELECT o.id_ordine, d.id_prodotto
FROM ordini o
JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine
WHERE o.id_cliente = 1;
```

```text
+----+-------------+-------+------+---------------+------------+---------+---------------------+------+-------------+
| id | select_type | table | type | possible_keys | key        | key_len | ref                 | rows | Extra       |
+----+-------------+-------+------+---------------+------------+---------+---------------------+------+-------------+
|  1 | SIMPLE      | o     | ref  | id_cliente    | id_cliente | 4       | const               |    3 | Using index |
|  1 | SIMPLE      | d     | ref  | PRIMARY       | PRIMARY    | 4       | negozio.o.id_ordine |    2 | Using index |
+----+-------------+-------+------+---------------+------------+---------+---------------------+------+-------------+
2 rows in set (0.00 sec)
```

Si legge dall'alto: prima `o` (3 ordini del cliente 1 tramite l'indice sulla chiave esterna), poi per ciascuno si cerca in `d` con la chiave primaria composta `(id_ordine, id_prodotto)` usando solo il primo componente (`key_len 4`, `ref = negozio.o.id_ordine`). Stima totale ≈ 3 × 2 = 6 righe, contro 15 × 26 = 390 confronti di un prodotto cartesiano. La stima `rows = 2` è la media: 26 righe di dettaglio su 15 ordini ≈ 1,7.

> **Tip & Trick**
> `EXPLAIN ANALYZE` (MySQL ≥ 8.0.18, in MariaDB `ANALYZE SELECT`) **esegue** davvero la query e confronta stima e realtà. `EXPLAIN FORMAT=JSON` fornisce anche i costi. Dopo grosse modifiche ai dati aggiorna le statistiche con `ANALYZE TABLE ordini;`.

## 6. Indici e `ORDER BY`

Poiché il B-tree è ordinato, un indice può fornire le righe **già nell'ordine richiesto**. Senza di esso, il DBMS deve raccogliere le righe e ordinarle in memoria (o su disco): in `Extra` compare `Using filesort` (nome fuorviante: non implica sempre un file su disco). Cerchiamo gli ordini del cliente 1 in ordine di data:

```sql
EXPLAIN SELECT id_ordine, data_ordine
FROM ordini WHERE id_cliente = 1 ORDER BY data_ordine;
```

Con il solo indice `id_cliente` il piano è un `ref` con ordinamento a parte:

```text
+----+-------------+--------+------+---------------+------------+---------+-------+------+----------------+
| id | select_type | table  | type | possible_keys | key        | key_len | ref   | rows | Extra          |
+----+-------------+--------+------+---------------+------------+---------+-------+------+----------------+
|  1 | SIMPLE      | ordini | ref  | id_cliente    | id_cliente | 4       | const |    3 | Using filesort |
+----+-------------+--------+------+---------------+------------+---------+-------+------+----------------+
1 row in set (0.00 sec)
```

Creando un indice composto che include la colonna di ordinamento **dopo** quella di uguaglianza:

```sql
CREATE INDEX idx_cliente_data ON ordini (id_cliente, data_ordine);
```

```text
+----+-------------+--------+------+-----------------------------+------------------+---------+-------+------+-------------+
| id | select_type | table  | type | possible_keys               | key              | key_len | ref   | rows | Extra       |
+----+-------------+--------+------+-----------------------------+------------------+---------+-------+------+-------------+
|  1 | SIMPLE      | ordini | ref  | id_cliente,idx_cliente_data | idx_cliente_data | 4       | const |    3 | Using index |
+----+-------------+--------+------+-----------------------------+------------------+---------+-------+------+-------------+
1 row in set (0.00 sec)
```

L'ordinamento sparisce: per `id_cliente = 1` l'indice contiene già le date in ordine crescente e fornisce anche `id_ordine` (chiave primaria), quindi la query è *covering* (`Using index`). Il risultato è:

```text
+-----------+-------------+
| id_ordine | data_ordine |
+-----------+-------------+
|         1 | 2024-01-10  |
|         2 | 2024-02-14  |
|         9 | 2024-05-02  |
+-----------+-------------+
3 rows in set (0.00 sec)
```

Nota che `key_len` resta 4: per la ricerca per uguaglianza è usata solo `id_cliente`; la seconda colonna serve per l'ordinamento. La regola: **prima le colonne in `WHERE` con `=`, poi quelle di `ORDER BY`**. `ORDER BY data_ordine DESC` è risolvibile dallo stesso indice leggendolo al contrario (da MySQL 8 anche con indici dichiarati `DESC`).

> **Best practice**
> Per le query "ultimi N elementi di un utente" (`WHERE id_cliente = ? ORDER BY data_ordine DESC LIMIT 10`) crea l'indice `(id_cliente, data_ordine)`: il DBMS legge solo le prime 10 voci dell'indice invece di ordinare tutti gli ordini del cliente.

> **Errori comuni**
> 1. Creare un indice con un nome già esistente sulla stessa tabella:
> ```sql
> CREATE INDEX idx_ordini_data ON ordini (data_ordine);
> ```
> ```text
> ERROR 1061 (42000): Duplicate key name 'idx_ordini_data'
> ```
> **Correzione**: scegli un altro nome, oppure controlla con `SHOW INDEX FROM ordini` prima di crearlo.
> 2. Creare un indice `UNIQUE` su una colonna che contiene già duplicati (nel Negozio due prodotti costano 19,90):
> ```sql
> CREATE UNIQUE INDEX idx_prezzo ON prodotti (prezzo);
> ```
> ```text
> ERROR 1062 (23000): Duplicate entry '19.90' for key 'idx_prezzo'
> ```
> (MySQL ≥ 8.0.19 scrive `'prodotti.idx_prezzo'`.) **Correzione**: `UNIQUE` esprime una regola di business; se i duplicati sono legittimi usa un indice normale.

> **Tip & Trick**
> Prima di eliminare un indice che sospetti inutile, in MySQL 8 puoi renderlo **invisibile**: `ALTER TABLE ordini ALTER INDEX idx_cliente_data INVISIBLE;`. L'ottimizzatore lo ignora ma l'indice viene mantenuto, quindi se le prestazioni peggiorano lo riattivi subito con `VISIBLE`, senza ricostruirlo. In MariaDB l'equivalente è `IGNORED`.

## 7. Quando NON usare un indice

Un indice non è gratis:

| Costo | Spiegazione |
|---|---|
| **Scritture più lente** | ogni `INSERT`/`UPDATE`/`DELETE` deve aggiornare anche tutti gli indici |
| **Spazio su disco e in memoria** | ogni indice è una copia ordinata delle colonne |
| **Piani peggiori** | troppi indici confondono l'ottimizzatore |

Non conviene indicizzare:

- tabelle **piccole** (come le nostre: leggere 15 righe è già istantaneo);
- colonne a **bassa selettività** (`stato`, un flag sì/no, `citta` con 4 valori su 12);
- colonne mai usate in `WHERE`, `JOIN`, `ORDER BY`;
- tabelle con scritture molto più frequenti delle letture;
- colonne `TEXT`/molto lunghe (si usa semmai un prefisso: `INDEX (cognome(10))`).

> **Best practice**
> Indicizza partendo dalle query reali: chiavi esterne, colonne di `JOIN`, `WHERE` selettivi e `ORDER BY` frequenti. Verifica ogni indice con `EXPLAIN` prima e dopo, e rimuovi gli indici inutilizzati.

---
⬅️ [02 – Le transazioni](02-transazioni.md) · ➡️ [04 – Routine, trigger ed eventi](04-programmabilita-routine-trigger-eventi.md)
