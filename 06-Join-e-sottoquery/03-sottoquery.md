# 03 – Sottoquery

## Introduzione

Alcune domande non si risolvono con un solo passo. "Quali prodotti costano più della media?" richiede prima di sapere *qual è* la media, e solo dopo di confrontare ogni prezzo con essa. Nella vita quotidiana lo fai senza accorgertene: prima guardi quanto hai nel portafoglio, poi decidi cosa puoi comprare. In SQL non puoi scrivere due istruzioni separate e portarti il risultato da una all'altra: il linguaggio è dichiarativo e vuole l'intera richiesta in una sola frase. La **sottoquery** è lo strumento che permette di *incastrare* una domanda dentro l'altra.

Nella [guida 01](01-prodotto-cartesiano-e-inner-join.md) e nella [guida 02](02-outer-join-cross-join-e-self-join.md) abbiamo risolto problemi di combinazione "orizzontale" (affiancando colonne di più tabelle). Le sottoquery rispondono a un bisogno diverso: usare il **risultato di una query come dato** di un'altra, che sia un singolo valore (la media), un elenco (gli id dei prodotti ordinati) o un'intera tabella intermedia. In molti casi sono intercambiabili con le join, e confrontare le due strade è parte importante di questo capitolo; la [guida 04](04-in-exists-join-e-not-in.md) lo farà in modo sistematico.

Ci muoveremo dal caso più semplice (la sottoquery che restituisce un valore) a quello più sottile (la sottoquery correlata, che dipende dalla riga che si sta esaminando), fino alle tabelle derivate, che preparano il terreno alle CTE della [guida 05](05-operatori-insiemistici-e-cte.md).

## Definizione rigorosa

Una sottoquery è una espressione `SELECT` racchiusa fra parentesi e usata come parte di un'altra istruzione SQL. Quel che conta è la sua **forma**, cioè righe × colonne restituite, perché determina dove può comparire:

| Forma del risultato | Dove è lecita | Operatori tipici |
|---|---|---|
| 1 riga × 1 colonna (scalare) | ovunque serva un valore | `=`, `<>`, `<`, `>`, espressioni |
| N righe × 1 colonna | a destra di `IN`, `ANY`, `ALL` | `IN`, `NOT IN`, `> ANY`, `< ALL` |
| N righe × M colonne | in `FROM` (con alias) o con `EXISTS` | `FROM (...) AS t`, `EXISTS` |

Ogni sottoquery non correlata viene valutata **una sola volta** e il risultato è riutilizzato; una correlata concettualmente una volta per riga esterna.

Una **sottoquery** (o query annidata) è una `SELECT` racchiusa fra parentesi dentro un'altra query, detta **query esterna**. Serve quando la risposta richiede due passi: prima calcolo un dato, poi lo uso. A seconda di cosa restituisce e di dove sta, si distinguono quattro tipi.

| Tipo | Cosa restituisce | Dove si usa | Esempio d'uso |
|---|---|---|---|
| Scalare | 1 riga, 1 colonna | dove ci sta un valore (`WHERE`, `SELECT`) | prezzo medio |
| Di lista | N righe, 1 colonna | con `IN`, `ANY`, `ALL` | id dei prodotti ordinati |
| Correlata | dipende dalla riga esterna | `WHERE`, `SELECT`, `EXISTS` | media della categoria del prodotto |
| Tabella derivata | N righe, M colonne | in `FROM`, con alias | totali per cliente |

## Sottoquery scalare

Restituisce **un solo valore** e può comparire ovunque servirebbe una costante. Prodotti più cari della media:

```sql
SELECT nome, prezzo
FROM prodotti
WHERE prezzo > (SELECT AVG(prezzo) FROM prodotti)   -- la sottoquery viene eseguita una volta: 99.946667
ORDER BY prezzo DESC;
```

```text
+---------------------+--------+
| nome                | prezzo |
+---------------------+--------+
| Notebook 15 pollici | 799.00 |
| Monitor 24 pollici  | 149.00 |
| Sedia ergonomica    | 129.00 |
+---------------------+--------+
3 rows in set (0.00 sec)
```

Non si può scrivere `WHERE prezzo > AVG(prezzo)`: le funzioni di aggregazione non sono ammesse in `WHERE` (le vedremo nel capitolo 7). La sottoquery risolve il problema.

> **Errori comuni – sottoquery scalare che restituisce più righe**
> `WHERE prezzo = (SELECT prezzo FROM prodotti WHERE id_categoria = 4)`
> `ERROR 1242 (21000): Subquery returns more than 1 row`
> **Correzione:** usa `IN`/`ANY` se vuoi un confronto con più valori, oppure un'aggregazione (`MAX`, `MIN`) o `LIMIT 1` se ti serve un solo valore.

Una scalare può stare anche nell'elenco delle colonne:

```sql
SELECT c.cognome,
       (SELECT COUNT(*) FROM ordini o WHERE o.id_cliente = c.id_cliente) AS n_ordini  -- correlata: usa c
FROM clienti c
ORDER BY c.id_cliente;
```

```text
+---------+----------+
| cognome | n_ordini |
+---------+----------+
| Rossi   |        3 |
| Bianchi |        2 |
| Verdi   |        2 |
| Neri    |        2 |
| Russo   |        1 |
| Ferrari |        2 |
| Gallo   |        1 |
| Conti   |        1 |
| Marino  |        0 |
| Greco   |        1 |
| Bruno   |        0 |
| Rossi   |        0 |
+---------+----------+
12 rows in set (0.00 sec)
```

Più sottoquery scalari possono convivere nello stesso elenco di colonne. Esempio: numero di recensioni e voto medio di alcuni prodotti (per il Monitor non ci sono recensioni: il conteggio è 0 e la media è `NULL`).

```sql
SELECT p.nome, p.prezzo,
       (SELECT COUNT(*)   FROM recensioni r WHERE r.id_prodotto = p.id_prodotto) AS n_rec,
       (SELECT AVG(voto)  FROM recensioni r WHERE r.id_prodotto = p.id_prodotto) AS voto_medio
FROM prodotti p
WHERE p.id_prodotto IN (1, 4, 5, 14)
ORDER BY p.id_prodotto;
```

```text
+---------------------+--------+-------+------------+
| nome                | prezzo | n_rec | voto_medio |
+---------------------+--------+-------+------------+
| Notebook 15 pollici | 799.00 |     2 |     4.5000 |
| Monitor 24 pollici  | 149.00 |     0 |       NULL |
| Introduzione a SQL  |  29.90 |     2 |     4.5000 |
| Cuffie bluetooth    |  49.90 |     2 |     3.0000 |
+---------------------+--------+-------+------------+
4 rows in set (0.00 sec)
```

Una sottoquery scalare che non trova righe restituisce `NULL` (non un errore): per sostituirlo con un valore di comodo usa `COALESCE((SELECT ...), 0)`.

> **Best practice**
> Le sottoquery scalari correlate nell'elenco delle colonne sono comode ma vengono rieseguite per ogni riga: se devi mostrare molte colonne calcolate sulla stessa tabella collegata, una `LEFT JOIN` con raggruppamento (capitolo 7) è di norma più efficiente.

## Sottoquery di lista

Restituisce **una colonna di più righe**, da usare con `IN`. Prodotti che sono stati ordinati almeno una volta:

```sql
SELECT nome
FROM prodotti
WHERE id_prodotto IN (SELECT id_prodotto FROM dettaglio_ordini)   -- lista degli id ordinati
ORDER BY nome;
```

```text
+----------------------+
| nome                 |
+----------------------+
| Cavo USB-C           |
| Cuffie bluetooth     |
| Introduzione a SQL   |
| Lampada da scrivania |
| Manuale di Python    |
| Mouse wireless       |
| Notebook 15 pollici  |
| Pallone da calcio    |
| Racchetta da tennis  |
| Romanzo giallo       |
| Sedia ergonomica     |
| Tastiera meccanica   |
+----------------------+
12 rows in set (0.00 sec)
```

Il costrutto `IN` ignora i duplicati nella lista (il prodotto 2 compare in tre righe d'ordine, ma lo si ottiene una volta sola). Con una sottoquery annidata a più livelli: clienti che hanno un ordine annullato.

```sql
SELECT nome, cognome
FROM clienti
WHERE id_cliente IN (SELECT id_cliente FROM ordini WHERE stato = 'annullato');
```

```text
+-------+---------+
| nome  | cognome |
+-------+---------+
| Marco | Bianchi |
+-------+---------+
1 row in set (0.00 sec)
```

### Sottoquery annidate a più livelli

Una sottoquery può contenere a sua volta sottoquery. Clienti che hanno comprato almeno un libro (categoria "Libri"), risolto in quattro livelli:

```sql
SELECT cognome
FROM clienti
WHERE id_cliente IN (                                   -- 4. i clienti di quegli ordini
    SELECT id_cliente FROM ordini
    WHERE id_ordine IN (                                -- 3. gli ordini che contengono quelle righe
        SELECT id_ordine FROM dettaglio_ordini
        WHERE id_prodotto IN (                          -- 2. le righe d'ordine di quei prodotti
            SELECT id_prodotto FROM prodotti
            WHERE id_categoria = (SELECT id_categoria   -- 1. l'id della categoria "Libri"
                                  FROM categorie WHERE nome = 'Libri')))
ORDER BY cognome;
```

```text
+---------+
| cognome |
+---------+
| Neri    |
| Rossi   |
| Russo   |
| Verdi   |
+---------+
4 rows in set (0.00 sec)
```

Funziona, ma è poco leggibile. La stessa domanda con le join (vedi [guida 01](01-prodotto-cartesiano-e-inner-join.md)) è molto più lineare:

```sql
SELECT DISTINCT c.cognome
FROM clienti c
JOIN ordini o           ON o.id_cliente  = c.id_cliente
JOIN dettaglio_ordini d ON d.id_ordine   = o.id_ordine
JOIN prodotti p         ON p.id_prodotto = d.id_prodotto
JOIN categorie k        ON k.id_categoria = p.id_categoria
WHERE k.nome = 'Libri'
ORDER BY c.cognome;
```

Stesso risultato (4 righe). Il `DISTINCT` è indispensabile perché un cliente che ha ordinato più libri comparirebbe più volte.

> **Errori comuni – sottoquery di lista con più colonne**
> ```sql
> SELECT nome FROM clienti
> WHERE id_cliente IN (SELECT id_cliente, stato FROM ordini);
> ```
> `ERROR 1241 (21000): Operand should contain 1 column(s)`
> **Correzione:** la sottoquery per `IN` deve restituire una sola colonna: `SELECT id_cliente FROM ordini`.

## Sottoquery correlata

Una sottoquery è **correlata** quando fa riferimento a colonne della query esterna: non può essere eseguita da sola, perché va ricalcolata **per ogni riga** esterna. Prodotti più cari della media *della propria categoria*:

```sql
SELECT p.nome, p.prezzo, p.id_categoria
FROM prodotti p
WHERE p.prezzo > (SELECT AVG(p2.prezzo)
                  FROM prodotti p2
                  WHERE p2.id_categoria = p.id_categoria)   -- p è la riga corrente della query esterna
ORDER BY p.id_prodotto;
```

```text
+---------------------+--------+--------------+
| nome                | prezzo | id_categoria |
+---------------------+--------+--------------+
| Notebook 15 pollici | 799.00 |            1 |
| Introduzione a SQL  |  29.90 |            2 |
| Manuale di Python   |  34.00 |            2 |
| Sedia ergonomica    | 129.00 |            3 |
| Racchetta da tennis |  89.00 |            4 |
| Zaino da trekking   |  64.50 |            4 |
+---------------------+--------+--------------+
6 rows in set (0.00 sec)
```

Il "Poster vintage" (categoria `NULL`) non compare: `p2.id_categoria = NULL` non è mai vero, la media è `NULL` e il confronto è sconosciuto. Il ragionamento in schema:

```mermaid
flowchart TD
    A[Prendi una riga p della query esterna] --> B[Esegui la sottoquery usando p.id_categoria]
    B --> C{prezzo > media?}
    C -->|sì| D[riga nel risultato]
    C -->|no| E[scartata]
    D --> A
    E --> A
```

> **Differenze tra DBMS**
> I moderni ottimizzatori (MariaDB, PostgreSQL) spesso riscrivono internamente le sottoquery correlate come join, ma non è garantito: in caso di dubbio controlla il piano con `EXPLAIN`.

**Quando preferirla alle join?** La correlata è l'unico modo naturale per esprimere "confronta con un valore calcolato sul sottoinsieme della riga corrente" (media della *propria* categoria, ultimo ordine *dello stesso* cliente). Una join equivalente richiede una tabella derivata con `GROUP BY` e poi un collegamento: più codice, stesso risultato.

> **Errori comuni – modificare la tabella interrogata nella sottoquery**
> ```sql
> DELETE FROM prodotti
> WHERE prezzo < (SELECT AVG(prezzo) FROM prodotti);
> ```
> `ERROR 1093 (HY000): You can't specify target table 'prodotti' for update in FROM clause`
> **Correzione:** in MySQL non puoi leggere e modificare la stessa tabella nella stessa istruzione: racchiudi la sottoquery in una tabella derivata (`(SELECT AVG(prezzo) AS m FROM prodotti) AS t`) e confrontati con `t.m`, oppure calcola prima il valore e usalo come costante. (Il capitolo 4 spiega `DELETE`.)

> **Tip & Trick**
> Per capire una correlata "a mano" scegli una riga esterna (es. la Sedia ergonomica, categoria 3), sostituisci `p.id_categoria` con 3 nella sottoquery e calcolala da sola: la media della categoria Casa è (24,90 + 129,00) / 2 = 76,95, e 129 > 76,95.

## Tabella derivata (subquery in FROM)

Una sottoquery in `FROM` produce una **tabella temporanea** che la query esterna tratta come una normale tabella. **L'alias è obbligatorio** in MySQL/MariaDB e PostgreSQL. Clienti che hanno speso più di 200 euro (anticipiamo `SUM` e `GROUP BY` del capitolo 7: sommano i totali di riga per cliente):

```sql
SELECT t.id_cliente, t.speso
FROM (SELECT o.id_cliente,
             SUM(d.quantita * d.prezzo_unitario) AS speso    -- totale di ogni cliente
      FROM ordini o
      JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine
      GROUP BY o.id_cliente) AS t                            -- alias obbligatorio
WHERE t.speso > 200
ORDER BY t.speso DESC;
```

```text
+------------+---------+
| id_cliente | speso   |
+------------+---------+
|          6 | 1045.70 |
|          1 |  966.00 |
|          3 |  230.50 |
+------------+---------+
3 rows in set (0.00 sec)
```

Il vantaggio della tabella derivata è che puoi **filtrare sul risultato di un'aggregazione** usando le clausole normali (`WHERE`, `JOIN`, `ORDER BY`) e ricollegarla ad altre tabelle, per esempio per mostrare il nome del cliente invece del solo id:

```sql
SELECT c.nome, c.cognome, t.speso
FROM (SELECT o.id_cliente, SUM(d.quantita * d.prezzo_unitario) AS speso
      FROM ordini o JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine
      GROUP BY o.id_cliente) AS t
JOIN clienti c ON c.id_cliente = t.id_cliente       -- la derivata è unita come una tabella vera
WHERE t.speso > 200
ORDER BY t.speso DESC;
```

```text
+-------+---------+---------+
| nome  | cognome | speso   |
+-------+---------+---------+
| Paolo | Ferrari | 1045.70 |
| Anna  | Rossi   |  966.00 |
| Luca  | Verdi   |  230.50 |
+-------+---------+---------+
3 rows in set (0.00 sec)
```

> **Errori comuni – alias mancante**
> `SELECT * FROM (SELECT id_cliente FROM ordini);`
> `ERROR 1248 (42000): Every derived table must have its own alias`
> **Correzione:** `... ) AS t`.

> **Best practice**
> - Una sottoquery scalare deve restituire **una sola riga**: garantiscilo con un'aggregazione o con una condizione sulla chiave.
> - Colonne e alias: dai nomi espliciti alle colonne calcolate delle tabelle derivate.
> - Se la stessa tabella derivata serve più volte o hai più livelli di annidamento, passa alle CTE ([guida 05](05-operatori-insiemistici-e-cte.md)).

> **Tip & Trick**
> Per il debug esegui la sottoquery da sola (se non è correlata) e verifica cosa restituisce prima di inserirla nella query esterna.

---
Precedente: [02](02-outer-join-cross-join-e-self-join.md) · Successiva: [04 – IN, EXISTS, JOIN, NOT IN e ANY/ALL](04-in-exists-join-e-not-in.md)
