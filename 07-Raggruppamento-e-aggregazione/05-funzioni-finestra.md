# 05 – Funzioni finestra: un'introduzione

## Il limite di GROUP BY

Nelle guide precedenti ogni aggregazione ha un costo: quando si raggruppa, i dettagli scompaiono. Se calcoli il fatturato per cliente non puoi più affiancare ad ogni *ordine* la quota sul totale del cliente; se calcoli la media per categoria non vedi più i singoli prodotti. Per aggirare il problema si ricorreva a sottoquery correlate o a un `JOIN` tra la tabella e il proprio riassunto: soluzioni corrette ma verbose e spesso lente, perché leggono i dati più volte.

Le **funzioni finestra** (*window functions*, standard SQL:2003) risolvono il problema con un'idea elegante: per ogni riga si definisce una **finestra**, cioè l'insieme di righe «vicine» (la stessa categoria, le righe precedenti nell'ordine, l'intera tabella) su cui calcolare un valore, che viene poi scritto *accanto* alla riga senza eliminarla. Pensa a una classifica sportiva: ogni squadra resta visibile con la sua posizione, i suoi punti e la distanza dalla prima; nessuno vuole una tabella in cui le squadre sono state fuse in una riga.

Sono lo strumento standard per **classifiche** (chi sono i primi 3 per categoria?), **progressivi** (totale cumulato da inizio anno), **confronti** (differenza rispetto al periodo precedente) e **quote percentuali**. Questa guida chiude la parte di teoria: usa le aggregate della [guida 02](02-funzioni-di-aggregazione.md), il concetto di gruppo della [03](03-group-by-having-rollup.md) (qui `PARTITION BY`) e i report della [04](04-report-completi-sul-negozio.md).

Con `GROUP BY` le righe di un gruppo **collassano** in una sola. A volte però si vuole *mantenere ogni riga* e affiancarle un valore calcolato su un insieme di righe: la posizione in classifica, il totale progressivo, la media della categoria. Lo fanno le **funzioni finestra** (*window functions*), disponibili in MariaDB 10.2+, MySQL 8.0+, PostgreSQL e SQLite 3.25+.

## 5.1 La sintassi `OVER`

```text
funzione( ... ) OVER ( [PARTITION BY colonne] [ORDER BY colonne] )
```

- **`PARTITION BY`**: divide le righe in *partizioni* (come `GROUP BY`, ma senza collassarle). Se manca, la finestra è l'intera tabella.
- **`ORDER BY`**: stabilisce l'ordine delle righe dentro la partizione, necessario per classifiche e totali progressivi.

| | `GROUP BY` | Funzione finestra |
|---|---|---|
| Righe nel risultato | una per gruppo | una per riga di partenza |
| Colonne non aggregate | solo quelle del `GROUP BY` | tutte |
| Uso tipico | totali e statistiche | classifiche, progressivi, confronti riga/gruppo |

Confronto diretto sulle categorie 2 e 3. Con `GROUP BY` otteniamo una riga per categoria:

```sql
SELECT id_categoria, COUNT(*) AS n_prodotti FROM prodotti WHERE id_categoria IN (2, 3) GROUP BY id_categoria ORDER BY id_categoria;
```

```text
+--------------+------------+
| id_categoria | n_prodotti |
+--------------+------------+
|            2 |          3 |
|            3 |          2 |
+--------------+------------+
2 rows in set (0.00 sec)
```

Con la finestra, ogni prodotto resta visibile e porta con sé il conteggio della propria categoria:

```sql
SELECT id_prodotto, nome, id_categoria, COUNT(*) OVER (PARTITION BY id_categoria) AS n_nella_categoria
FROM prodotti WHERE id_categoria IN (2, 3) ORDER BY id_prodotto;
```

```text
+-------------+----------------------+--------------+-------------------+
| id_prodotto | nome                 | id_categoria | n_nella_categoria |
+-------------+----------------------+--------------+-------------------+
|           5 | Introduzione a SQL   |            2 |                 3 |
|           6 | Romanzo giallo       |            2 |                 3 |
|           7 | Manuale di Python    |            2 |                 3 |
|           8 | Lampada da scrivania |            3 |                 2 |
|           9 | Sedia ergonomica     |            3 |                 2 |
+-------------+----------------------+--------------+-------------------+
5 rows in set (0.00 sec)
```

## 5.2 ROW_NUMBER, RANK e DENSE_RANK

Le tre funzioni numerano le righe secondo l'`ORDER BY`, ma trattano i **pari merito** in modo diverso:

| Funzione | Pari merito | Esempio di sequenza |
|---|---|---|
| `ROW_NUMBER()` | numeri distinti, arbitrari tra i pari | 1, 2, 3, 4 |
| `RANK()` | stessa posizione, poi salta | 1, 2, 2, 4 |
| `DENSE_RANK()` | stessa posizione, senza salti | 1, 2, 2, 3 |

Nel catalogo il prezzo 19.90 è condiviso da due prodotti (consideriamo quelli tra 12 e 35 euro): dopo il pari merito `RANK` salta la posizione 5, `DENSE_RANK` no.

```sql
SELECT nome, prezzo,
       ROW_NUMBER() OVER (ORDER BY prezzo DESC, nome) AS row_num,
       RANK()       OVER (ORDER BY prezzo DESC)       AS rnk,
       DENSE_RANK() OVER (ORDER BY prezzo DESC)       AS dense_rnk
FROM prodotti
WHERE prezzo BETWEEN 12 AND 35
ORDER BY prezzo DESC, nome;
```

```text
+----------------------+--------+---------+-----+-----------+
| nome                 | prezzo | row_num | rnk | dense_rnk |
+----------------------+--------+---------+-----+-----------+
| Manuale di Python    |     34 |       1 |   1 |         1 |
| Introduzione a SQL   |  29.90 |       2 |   2 |         2 |
| Lampada da scrivania |  24.90 |       3 |   3 |         3 |
| Mouse wireless       |  19.90 |       4 |   4 |         4 |
| Pallone da calcio    |  19.90 |       5 |   4 |         4 |
| Romanzo giallo       |  12.50 |       6 |   6 |         5 |
+----------------------+--------+---------+-----+-----------+
6 rows in set (0.00 sec)
```

Classifica dei clienti per fatturato (si possono usare aggregate *dentro* `OVER`, perché le finestre sono calcolate dopo `GROUP BY`):

```sql
SELECT c.cognome, c.nome,
       ROUND(SUM(d.quantita * d.prezzo_unitario), 2) AS fatturato,
       RANK()       OVER (ORDER BY SUM(d.quantita * d.prezzo_unitario) DESC) AS posizione,
       DENSE_RANK() OVER (ORDER BY SUM(d.quantita * d.prezzo_unitario) DESC) AS densa
FROM clienti c
JOIN ordini o ON o.id_cliente = c.id_cliente AND o.stato <> 'annullato'
JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine
GROUP BY c.id_cliente, c.cognome, c.nome
ORDER BY posizione, c.cognome;
```

```text
+---------+--------+-----------+-----------+-------+
| cognome | nome   | fatturato | posizione | densa |
+---------+--------+-----------+-----------+-------+
| Ferrari | Paolo  |   1045.70 |         1 |     1 |
| Rossi   | Anna   |    966.00 |         2 |     2 |
| Verdi   | Luca   |    230.50 |         3 |     3 |
| Neri    | Sara   |    192.70 |         4 |     4 |
| Greco   | Franco |    119.70 |         5 |     5 |
| Bianchi | Marco  |     75.70 |         6 |     6 |
| Gallo   | Elena  |     69.70 |         7 |     7 |
| Russo   | Giulia |     58.90 |         8 |     8 |
| Conti   | Davide |     39.50 |         9 |     9 |
+---------+--------+-----------+-----------+-------+
9 rows in set (0.00 sec)
```

> **Errori comuni** – Usare la funzione finestra nel `WHERE` per filtrare le prime posizioni.
> ```sql
> SELECT nome FROM prodotti WHERE ROW_NUMBER() OVER (ORDER BY prezzo) <= 3;
> ```
> ```text
> ERROR 3593 (HY000): You cannot use the window function 'row_number' in this context.
> ```
> (MariaDB: `ERROR 4015 (HY000): Window function is not allowed in WHERE clause`.) **Correzione:** calcola la funzione in una sottoquery o `WITH` e filtra fuori.

## 5.3 PARTITION BY: classifiche per gruppo

```sql
SELECT c.nome AS categoria, p.nome AS prodotto, p.prezzo,
       ROW_NUMBER() OVER (PARTITION BY p.id_categoria ORDER BY p.prezzo DESC, p.nome) AS pos_in_categoria
FROM prodotti p JOIN categorie c ON c.id_categoria = p.id_categoria
ORDER BY c.nome, pos_in_categoria;
```

```text
+-------------+----------------------+--------+------------------+
| categoria   | prodotto             | prezzo | pos_in_categoria |
+-------------+----------------------+--------+------------------+
| Casa        | Sedia ergonomica     |    129 |                1 |
| Casa        | Lampada da scrivania |  24.90 |                2 |
| Informatica | Notebook 15 pollici  |    799 |                1 |
| Informatica | Monitor 24 pollici   |    149 |                2 |
| Informatica | Tastiera meccanica   |  59.90 |                3 |
| Informatica | Cuffie bluetooth     |  49.90 |                4 |
| Informatica | Mouse wireless       |  19.90 |                5 |
| Informatica | Cavo USB-C           |   7.90 |                6 |
| Libri       | Manuale di Python    |     34 |                1 |
| Libri       | Introduzione a SQL   |  29.90 |                2 |
| Libri       | Romanzo giallo       |  12.50 |                3 |
| Sport       | Racchetta da tennis  |     89 |                1 |
| Sport       | Zaino da trekking    |  64.50 |                2 |
| Sport       | Pallone da calcio    |  19.90 |                3 |
+-------------+----------------------+--------+------------------+
14 rows in set (0.00 sec)
```

Il prodotto più caro di ogni categoria è la riga con `pos_in_categoria = 1`, estratta da una sottoquery:

```sql
SELECT categoria, prodotto, prezzo FROM (
  SELECT c.nome AS categoria, p.nome AS prodotto, p.prezzo,
         ROW_NUMBER() OVER (PARTITION BY p.id_categoria ORDER BY p.prezzo DESC, p.nome) AS rn
  FROM prodotti p JOIN categorie c ON c.id_categoria = p.id_categoria
) t
WHERE rn = 1
ORDER BY categoria;
```

```text
+-------------+---------------------+--------+
| categoria   | prodotto            | prezzo |
+-------------+---------------------+--------+
| Casa        | Sedia ergonomica    |    129 |
| Informatica | Notebook 15 pollici |    799 |
| Libri       | Manuale di Python   |     34 |
| Sport       | Racchetta da tennis |     89 |
+-------------+---------------------+--------+
4 rows in set (0.00 sec)
```

> **Best practice** – Per il «top N per gruppo» usa `ROW_NUMBER()` in una sottoquery (o CTE) e filtra. È più chiaro e di solito più veloce di sottoquery correlate con `MAX`.

## 5.4 SUM OVER: totali progressivi

Aggiungendo `ORDER BY` a una aggregata `OVER`, il calcolo diventa **cumulativo**: ogni riga somma le righe dall'inizio fino a sé. Importo di ogni ordine non annullato, con accanto il fatturato cumulato fino a quella data:

```sql
SELECT id_ordine, data_ordine, importo,
       SUM(importo) OVER (ORDER BY data_ordine, id_ordine) AS cumulato
FROM (
  SELECT o.id_ordine, o.data_ordine, SUM(d.quantita * d.prezzo_unitario) AS importo
  FROM ordini o JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine
  WHERE o.stato <> 'annullato'
  GROUP BY o.id_ordine, o.data_ordine
) t
ORDER BY data_ordine, id_ordine;
```

```text
+-----------+-------------+---------+----------+
| id_ordine | data_ordine | importo | cumulato |
+-----------+-------------+---------+----------+
|         1 | 2024-01-10  |  838.80 |   838.80 |
|         2 | 2024-02-14  |   67.40 |   906.20 |
|         3 | 2024-02-20  |   75.70 |   981.90 |
|         4 | 2024-03-03  |     129 |  1110.90 |
|         5 | 2024-03-15  |  128.80 |  1239.70 |
|         7 | 2024-04-05  |   58.90 |  1298.60 |
|         8 | 2024-04-18  |  908.80 |  2207.40 |
|         9 | 2024-05-02  |   59.80 |  2267.20 |
|        10 | 2024-05-09  |   69.70 |  2336.90 |
|        11 | 2024-05-21  |   39.50 |  2376.40 |
|        12 | 2024-06-01  |  101.50 |  2477.90 |
|        13 | 2024-06-12  |  119.70 |  2597.60 |
|        14 | 2024-06-20  |   63.90 |  2661.50 |
|        15 | 2024-07-01  |  136.90 |  2798.40 |
+-----------+-------------+---------+----------+
14 rows in set (0.00 sec)
```

L'ultima riga contiene il fatturato complessivo. Senza `ORDER BY` dentro `OVER`, `SUM(...) OVER ()` restituirebbe lo stesso totale su tutte le righe, utile per calcolare percentuali (`importo / SUM(importo) OVER ()`).

Anche `AVG` con `PARTITION BY` confronta ogni riga con la media del proprio gruppo:

```sql
SELECT c.nome AS categoria, p.nome AS prodotto, p.prezzo,
       ROUND(AVG(p.prezzo) OVER (PARTITION BY p.id_categoria), 2) AS media_categoria,
       ROUND(p.prezzo - AVG(p.prezzo) OVER (PARTITION BY p.id_categoria), 2) AS scarto
FROM prodotti p JOIN categorie c ON c.id_categoria = p.id_categoria
WHERE c.nome IN ('Libri', 'Sport')
ORDER BY c.nome, p.prezzo DESC;
```

```text
+-----------+---------------------+--------+-----------------+--------+
| categoria | prodotto            | prezzo | media_categoria | scarto |
+-----------+---------------------+--------+-----------------+--------+
| Libri     | Manuale di Python   |     34 |           25.47 |   8.53 |
| Libri     | Introduzione a SQL  |  29.90 |           25.47 |   4.43 |
| Libri     | Romanzo giallo      |  12.50 |           25.47 | -12.97 |
| Sport     | Racchetta da tennis |     89 |           57.80 |  31.20 |
| Sport     | Zaino da trekking   |  64.50 |           57.80 |   6.70 |
| Sport     | Pallone da calcio   |  19.90 |           57.80 | -37.90 |
+-----------+---------------------+--------+-----------------+--------+
6 rows in set (0.00 sec)
```

## 5.5 LAG e LEAD

`LAG(col)` legge il valore della riga precedente, `LEAD(col)` della successiva: utili per calcolare differenze tra periodi consecutivi.

```sql
SELECT id_ordine, data_ordine,
       LAG(data_ordine) OVER (ORDER BY data_ordine, id_ordine) AS ordine_precedente
FROM ordini ORDER BY data_ordine, id_ordine LIMIT 5;
```

```text
+-----------+-------------+-------------------+
| id_ordine | data_ordine | ordine_precedente |
+-----------+-------------+-------------------+
|         1 | 2024-01-10  | NULL              |
|         2 | 2024-02-14  | 2024-01-10        |
|         3 | 2024-02-20  | 2024-02-14        |
|         4 | 2024-03-03  | 2024-02-20        |
|         5 | 2024-03-15  | 2024-03-03        |
+-----------+-------------+-------------------+
5 rows in set (0.00 sec)
```

> **Differenze tra DBMS** – Le funzioni qui presentate hanno la stessa sintassi in MariaDB, MySQL 8, PostgreSQL e SQLite. Le versioni più vecchie di MySQL (5.7) **non** le supportano: lì si emulano con variabili o sottoquery correlate.

> **Tip & Trick** – Quando la stessa finestra serve più volte, dichiarala con `WINDOW w AS (PARTITION BY ... ORDER BY ...)` dopo `FROM` e usa `OVER w`: meno ripetizioni.

## 5.6 Finestre mobili, percentuali e fasce

**Posizione nel ciclo di esecuzione.** Le funzioni finestra sono calcolate *dopo* `WHERE`, `GROUP BY` e `HAVING`, ma *prima* di `ORDER BY` e `LIMIT` finali. Per questo operano sul risultato già raggruppato (e si possono scrivere aggregate dentro `OVER`) ma non si possono usare in `WHERE` o `HAVING`.

```mermaid
flowchart LR
    A[FROM / JOIN] --> B[WHERE] --> C[GROUP BY] --> D[HAVING] --> E[Funzioni finestra] --> F[SELECT / DISTINCT] --> G[ORDER BY] --> H[LIMIT]
```

**Il frame.** Dentro `OVER (ORDER BY ...)` si può precisare con `ROWS BETWEEN ... AND ...` quali righe, rispetto a quella corrente, entrano nel calcolo. Con `ORDER BY` e senza frame esplicito, l'aggregata è cumulativa dall'inizio fino alla riga corrente. Una **media mobile** sugli ultimi tre ordini (riga corrente e due precedenti):

```sql
SELECT id_ordine, importo,
       ROUND(AVG(importo) OVER (ORDER BY data_ordine, id_ordine
                                ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2) AS media_mobile_3
FROM (
  SELECT o.id_ordine, o.data_ordine, SUM(d.quantita * d.prezzo_unitario) AS importo
  FROM ordini o JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine
  WHERE o.stato <> 'annullato'
  GROUP BY o.id_ordine, o.data_ordine
) t
ORDER BY data_ordine, id_ordine
LIMIT 6;
```

```text
+-----------+---------+----------------+
| id_ordine | importo | media_mobile_3 |
+-----------+---------+----------------+
|         1 |  838.80 |         838.80 |
|         2 |   67.40 |         453.10 |
|         3 |   75.70 |         327.30 |
|         4 |  129.00 |          90.70 |
|         5 |  128.80 |         111.17 |
|         7 |   58.90 |         105.57 |
+-----------+---------+----------------+
6 rows in set (0.00 sec)
```

Nelle prime righe la finestra contiene meno di tre elementi (la riga 1 ha solo se stessa); dalla quarta riga in poi la media è sulle tre righe `2-3-4`, `3-4-5`, e così via. Il grosso ordine 1 "esce" dalla finestra e la media crolla da 327.30 a 90.70: è proprio il comportamento che rende la media mobile utile per smussare i picchi.

**Quote sul totale.** `SUM(...) OVER ()`, senza `PARTITION BY` né `ORDER BY`, ripete su ogni riga il totale generale: serve a calcolare percentuali senza sottoquery (confronta con la sezione 4.8). Gli ordini che pesano di più sul fatturato:

```sql
SELECT id_ordine, importo,
       ROUND(100 * importo / SUM(importo) OVER (), 1) AS perc_sul_totale
FROM (
  SELECT o.id_ordine, SUM(d.quantita * d.prezzo_unitario) AS importo
  FROM ordini o JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine
  WHERE o.stato <> 'annullato'
  GROUP BY o.id_ordine
) t
ORDER BY importo DESC
LIMIT 4;
```

```text
+-----------+---------+-----------------+
| id_ordine | importo | perc_sul_totale |
+-----------+---------+-----------------+
|         8 |  908.80 |            32.5 |
|         1 |  838.80 |            30.0 |
|        15 |  136.90 |             4.9 |
|         4 |  129.00 |             4.6 |
+-----------+---------+-----------------+
4 rows in set (0.00 sec)
```

Due soli ordini su 14 valgono il 62,5% del fatturato: informazione che con un `GROUP BY` avrebbe richiesto una sottoquery in più.

**Fasce con NTILE.** `NTILE(n)` divide le righe ordinate in *n* gruppi di dimensione (quasi) uguale: utile per fasce di prezzo o per quartili (`NTILE(4)`). Con 15 prodotti e 3 fasce ogni fascia ha 5 prodotti:

```sql
SELECT nome, prezzo,
       NTILE(3) OVER (ORDER BY prezzo DESC, nome) AS fascia   -- 1 = più cari
FROM prodotti
ORDER BY prezzo DESC, nome;
```

```text
+----------------------+--------+--------+
| nome                 | prezzo | fascia |
+----------------------+--------+--------+
| Notebook 15 pollici  |    799 |      1 |
| Monitor 24 pollici   |    149 |      1 |
| Sedia ergonomica     |    129 |      1 |
| Racchetta da tennis  |     89 |      1 |
| Zaino da trekking    |  64.50 |      1 |
| Tastiera meccanica   |  59.90 |      2 |
| Cuffie bluetooth     |  49.90 |      2 |
| Manuale di Python    |     34 |      2 |
| Introduzione a SQL   |  29.90 |      2 |
| Lampada da scrivania |  24.90 |      2 |
| Mouse wireless       |  19.90 |      3 |
| Pallone da calcio    |  19.90 |      3 |
| Romanzo giallo       |  12.50 |      3 |
| Poster vintage       |   9.90 |      3 |
| Cavo USB-C           |   7.90 |      3 |
+----------------------+--------+--------+
15 rows in set (0.00 sec)
```

**Scegliere lo strumento.**

| Esigenza | `GROUP BY` | Funzione finestra | Sottoquery correlata |
|---|---|---|---|
| Totale per gruppo, una riga per gruppo | ideale | non adatta | possibile |
| Dettaglio + totale del gruppo sulla stessa riga | richiede join col riassunto | ideale | possibile, più lenta |
| Classifica / numero d'ordine | non adatto | ideale (`RANK`, `ROW_NUMBER`) | macchinosa |
| Totale progressivo, media mobile | non adatto | ideale | molto onerosa |
| Compatibilità con MySQL 5.7 | sì | no | sì |

> **Best practice** – Scrivi sempre un `ORDER BY` **dentro** `OVER` per `ROW_NUMBER`, `RANK`, `LAG` e `LEAD`, e aggiungi un criterio di spareggio univoco (come `id_ordine`): senza, la numerazione tra righe uguali non è deterministica e può cambiare da un'esecuzione all'altra.

> **Tip & Trick** – Per usare una funzione finestra come filtro senza sottoquery, MariaDB/MySQL 8 permettono la `WITH` (CTE): `WITH t AS (SELECT ..., ROW_NUMBER() OVER (...) AS rn FROM ...) SELECT * FROM t WHERE rn <= 3;` è più leggibile di una sottoquery annidata quando la classifica serve in più punti.

> **Errori comuni** – Filtrare nel `WHERE` l'alias di una funzione finestra definita nella stessa `SELECT`.
> ```sql
> SELECT nome, ROW_NUMBER() OVER (ORDER BY prezzo DESC) AS rn FROM prodotti WHERE rn <= 3;
> ```
> ```text
> ERROR 1054 (42S22): Unknown column 'rn' in 'where clause'
> ```
> Il `WHERE` è valutato prima delle funzioni finestra, quindi l'alias non esiste ancora. **Correzione:** racchiudi la query in una sottoquery o CTE e filtra all'esterno: `SELECT * FROM (SELECT nome, ROW_NUMBER() OVER (ORDER BY prezzo DESC) AS rn FROM prodotti) t WHERE rn <= 3;`

> **Differenze tra DBMS** – `NTILE`, `LAG`, `LEAD` e i frame `ROWS BETWEEN` sono disponibili in MariaDB 10.2+, MySQL 8+, PostgreSQL e SQLite 3.25+. Solo PostgreSQL e MySQL 8 supportano anche `RANGE`/`GROUPS` con intervalli e la clausola `FILTER` sulle aggregate finestra; in MariaDB per applicare una condizione si usa `CASE` dentro la funzione.

---
Precedente: [04 – Report completi sul Negozio](04-report-completi-sul-negozio.md) · Successiva: [06 – Quiz di autovalutazione](06-quiz-di-autovalutazione.md)
