# 04 – Report completi sul Negozio

## Dalla sintassi al report

Conoscere `GROUP BY`, `HAVING` e le aggregate non basta per produrre un report affidabile: i problemi veri nascono quando si combinano con i `JOIN`. Un report sbagliato è peggiore di nessun report, perché i numeri sembrano plausibili e vengono usati per decidere. Le insidie ricorrenti sono tre: **perdere righe** (clienti senza ordini, prodotti senza categoria), **moltiplicare righe** (join con tabelle figlie che fanno crescere le somme) e **contare male i `NULL`** (medie e conteggi che nascondono i casi a zero).

L'obiettivo di questa guida è mostrare un metodo, non solo query pronte. Per ogni report ci si pone tre domande: (1) *qual è l'unità del risultato?* (una riga per cliente, per categoria, per mese): è la colonna del `GROUP BY`; (2) *qual è la misura?* (fatturato, pezzi, voto medio): è l'aggregata; (3) *quali righe devono entrare?* (ordini annullati esclusi, prodotti mai venduti inclusi): determina `WHERE`, tipo di `JOIN` e posizione dei filtri. Pensa a un direttore commerciale che ti chiede «come vanno le vendite?»: la prima cosa da fare è tradurre la domanda in queste tre risposte.

Questa guida riprende il database della [guida 01](01-il-database-negozio-base-dei-report.md), le funzioni della [02](02-funzioni-di-aggregazione.md) e i raggruppamenti della [03](03-group-by-having-rollup.md); la [05](05-funzioni-finestra.md) mostrerà come ottenere classifiche e percentuali senza sottoquery complesse.

Mettiamo insieme `JOIN`, `GROUP BY`, `HAVING` e aggregate per costruire i report tipici di un negozio. Definizione condivisa: il **fatturato** è la somma di `quantita * prezzo_unitario` delle righe degli ordini **non annullati**. Il database è descritto nella [guida 01](01-il-database-negozio-base-dei-report.md).

## 4.1 Fatturato per cliente (anche chi non ha ordinato)

Un `INNER JOIN` farebbe sparire i clienti senza ordini; vogliamo invece vederli con fatturato 0, quindi usiamo `LEFT JOIN`.

```sql
SELECT c.id_cliente, c.nome, c.cognome,
       COUNT(DISTINCT o.id_ordine) AS n_ordini,   -- DISTINCT: ogni ordine ha più righe
       COALESCE(SUM(d.quantita * d.prezzo_unitario), 0) AS fatturato
FROM clienti c
LEFT JOIN ordini o ON o.id_cliente = c.id_cliente AND o.stato <> 'annullato'
LEFT JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine
GROUP BY c.id_cliente, c.nome, c.cognome
ORDER BY fatturato DESC, c.id_cliente;
```

```text
+------------+--------+---------+----------+-----------+
| id_cliente | nome   | cognome | n_ordini | fatturato |
+------------+--------+---------+----------+-----------+
|          6 | Paolo  | Ferrari |        2 |   1045.70 |
|          1 | Anna   | Rossi   |        3 |    966.00 |
|          3 | Luca   | Verdi   |        2 |    230.50 |
|          4 | Sara   | Neri    |        2 |    192.70 |
|         10 | Franco | Greco   |        1 |    119.70 |
|          2 | Marco  | Bianchi |        1 |     75.70 |
|          7 | Elena  | Gallo   |        1 |     69.70 |
|          5 | Giulia | Russo   |        1 |     58.90 |
|          8 | Davide | Conti   |        1 |     39.50 |
|          9 | Chiara | Marino  |        0 |         0 |
|         11 | Anna   | Bruno   |        0 |         0 |
|         12 | Marco  | Rossi   |        0 |         0 |
+------------+--------+---------+----------+-----------+
12 rows in set (0.00 sec)
```

Due dettagli importanti:

- il filtro `o.stato <> 'annullato'` è nella clausola `ON`, **non** nel `WHERE`: nel `WHERE` eliminerebbe anche i clienti senza ordini (le loro righe hanno `o.stato` `NULL`), trasformando di fatto il `LEFT JOIN` in `INNER JOIN`;
- `COALESCE(SUM(...), 0)` converte in 0 il `NULL` prodotto da `SUM` sui clienti senza righe.

> **Errori comuni** – Contare gli ordini con `COUNT(*)` dopo il join con `dettaglio_ordini`: ogni ordine compare tante volte quante sono le sue righe.
> **Correzione:** `COUNT(DISTINCT o.id_ordine)`. Con i dati del Negozio:

```sql
SELECT COUNT(*) AS righe_join, COUNT(DISTINCT o.id_ordine) AS ordini_veri
FROM ordini o JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine;
```

```text
+------------+-------------+
| righe_join | ordini_veri |
+------------+-------------+
|         27 |          15 |
+------------+-------------+
1 row in set (0.00 sec)
```

## 4.2 Fatturato per categoria

I prodotti senza categoria (`NULL`) vanno mantenuti con un `LEFT JOIN` verso `categorie` e un'etichetta con `COALESCE`.

```sql
SELECT COALESCE(c.nome, 'Senza categoria') AS categoria,
       SUM(d.quantita) AS pezzi_venduti,
       SUM(d.quantita * d.prezzo_unitario) AS fatturato
FROM dettaglio_ordini d
JOIN ordini o ON o.id_ordine = d.id_ordine
JOIN prodotti p ON p.id_prodotto = d.id_prodotto
LEFT JOIN categorie c ON c.id_categoria = p.id_categoria
WHERE o.stato <> 'annullato'
GROUP BY c.id_categoria, c.nome
ORDER BY fatturato DESC;
```

```text
+-------------+---------------+-----------+
| categoria   | pezzi_venduti | fatturato |
+-------------+---------------+-----------+
| Informatica |            19 |   2010.30 |
| Casa        |             5 |    332.70 |
| Libri       |            10 |    237.60 |
| Sport       |             4 |    217.80 |
+-------------+---------------+-----------+
4 rows in set (0.00 sec)
```

Il *Poster vintage* non è mai stato venduto, perciò «Senza categoria» non appare. `GROUP BY c.id_categoria, c.nome` evita di raggruppare per sola `nome` (che potrebbe non essere univoco in altri schemi) e rispetta `ONLY_FULL_GROUP_BY`.

## 4.3 Fatturato per mese

Si raggruppa per l'espressione che estrae anno e mese dalla data. In MariaDB/MySQL si usa `DATE_FORMAT`:

```sql
SELECT DATE_FORMAT(o.data_ordine, '%Y-%m') AS mese,
       COUNT(DISTINCT o.id_ordine) AS n_ordini,
       SUM(d.quantita * d.prezzo_unitario) AS fatturato
FROM ordini o
JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine
WHERE o.stato <> 'annullato'
GROUP BY DATE_FORMAT(o.data_ordine, '%Y-%m')
ORDER BY mese;
```

```text
+---------+----------+-----------+
| mese    | n_ordini | fatturato |
+---------+----------+-----------+
| 2024-01 |        1 |    838.80 |
| 2024-02 |        2 |    143.10 |
| 2024-03 |        2 |    257.80 |
| 2024-04 |        2 |    967.70 |
| 2024-05 |        3 |    169.00 |
| 2024-06 |        3 |    285.10 |
| 2024-07 |        1 |    136.90 |
+---------+----------+-----------+
7 rows in set (0.00 sec)
```

> **Differenze tra DBMS** – Estrarre il mese: `DATE_FORMAT(d, '%Y-%m')` (MariaDB/MySQL), `TO_CHAR(d, 'YYYY-MM')` o `DATE_TRUNC('month', d)` (PostgreSQL), `strftime('%Y-%m', d)` (SQLite). L'output mostrato è identico perché calcolato con l'equivalente SQLite.

Un mese senza ordini non comparirebbe affatto (nei dati ogni mese da gennaio a luglio 2024 ha almeno un ordine valido): per mostrare anche i mesi vuoti serve una tabella di calendario con cui fare un `LEFT JOIN`.

## 4.4 Prodotti mai venduti

È il caso classico dell'anti-join: prodotti per cui **non esiste** alcuna riga d'ordine. Due soluzioni equivalenti:

```sql
SELECT p.id_prodotto, p.nome, p.giacenza
FROM prodotti p
LEFT JOIN dettaglio_ordini d ON d.id_prodotto = p.id_prodotto
WHERE d.id_prodotto IS NULL      -- nessuna riga d'ordine abbinata
ORDER BY p.id_prodotto;
```

```text
+-------------+--------------------+----------+
| id_prodotto | nome               | giacenza |
+-------------+--------------------+----------+
|           4 | Monitor 24 pollici |        0 |
|          12 | Zaino da trekking  |        0 |
|          15 | Poster vintage     |      100 |
+-------------+--------------------+----------+
3 rows in set (0.00 sec)
```

```sql
SELECT p.id_prodotto, p.nome
FROM prodotti p
WHERE NOT EXISTS (SELECT 1 FROM dettaglio_ordini d WHERE d.id_prodotto = p.id_prodotto)
ORDER BY p.id_prodotto;
```

```text
+-------------+--------------------+
| id_prodotto | nome               |
+-------------+--------------------+
|           4 | Monitor 24 pollici |
|          12 | Zaino da trekking  |
|          15 | Poster vintage     |
+-------------+--------------------+
3 rows in set (0.00 sec)
```

| | `LEFT JOIN ... IS NULL` | `NOT EXISTS` |
|---|---|---|
| Leggibilità | richiede di conoscere il trucco | esprime direttamente «non esiste» |
| Prestazioni | simili con gli indici (in MariaDB/MySQL il piano è lo stesso) | simili |
| Colonne della seconda tabella | disponibili (ma `NULL`) | non disponibili |

Evita `NOT IN (SELECT id_prodotto FROM dettaglio_ordini)` se la colonna può contenere `NULL`: un solo `NULL` nella sottoquery rende la condizione mai vera e il risultato resta vuoto.

## 4.5 Media dei voti

La media dei voti per prodotto usa `AVG` sulle recensioni. Con `HAVING COUNT(...) > 0` teniamo solo i prodotti recensiti:

```sql
SELECT p.nome,
       COUNT(r.id_recensione) AS n_recensioni,    -- COUNT(colonna di r): 0 se nessuna
       ROUND(AVG(r.voto), 2) AS voto_medio,       -- NULL se nessuna recensione
       MIN(r.voto) AS minimo, MAX(r.voto) AS massimo
FROM prodotti p
LEFT JOIN recensioni r ON r.id_prodotto = p.id_prodotto
GROUP BY p.id_prodotto, p.nome
HAVING COUNT(r.id_recensione) > 0
ORDER BY voto_medio DESC, p.nome;
```

```text
+---------------------+--------------+------------+--------+---------+
| nome                | n_recensioni | voto_medio | minimo | massimo |
+---------------------+--------------+------------+--------+---------+
| Romanzo giallo      |            1 |       5.00 |      5 |       5 |
| Sedia ergonomica    |            1 |       5.00 |      5 |       5 |
| Introduzione a SQL  |            2 |       4.50 |      4 |       5 |
| Notebook 15 pollici |            2 |       4.50 |      4 |       5 |
| Cuffie bluetooth    |            2 |       3.00 |      2 |       4 |
| Mouse wireless      |            1 |       3.00 |      3 |       3 |
| Racchetta da tennis |            1 |       3.00 |      3 |       3 |
+---------------------+--------------+------------+--------+---------+
7 rows in set (0.00 sec)
```

La media va calcolata su `r.voto`, non su altre colonne numeriche (come `r.id_recensione`): la colonna scelta dà il significato. Senza l'`HAVING` i prodotti non recensiti comparirebbero con `n_recensioni` = 0: è corretto grazie a `COUNT(r.id_recensione)`, mentre `COUNT(*)` darebbe 1 per via della riga `NULL` prodotta dal `LEFT JOIN`.

Voto medio per categoria:

```sql
SELECT c.nome AS categoria, ROUND(AVG(r.voto), 2) AS voto_medio, COUNT(*) AS n_recensioni
FROM recensioni r
JOIN prodotti p ON p.id_prodotto = r.id_prodotto
JOIN categorie c ON c.id_categoria = p.id_categoria
GROUP BY c.id_categoria, c.nome
ORDER BY voto_medio DESC;
```

```text
+-------------+------------+--------------+
| categoria   | voto_medio | n_recensioni |
+-------------+------------+--------------+
| Casa        |       5.00 |            1 |
| Libri       |       4.67 |            3 |
| Informatica |       3.60 |            5 |
| Sport       |       3.00 |            1 |
+-------------+------------+--------------+
4 rows in set (0.00 sec)
```

## 4.6 Filtrare i gruppi: prodotti con fatturato oltre 150 €

```sql
SELECT p.nome, ROUND(SUM(d.quantita * d.prezzo_unitario), 2) AS fatturato
FROM dettaglio_ordini d JOIN prodotti p ON p.id_prodotto = d.id_prodotto
JOIN ordini o ON o.id_ordine = d.id_ordine
WHERE o.stato <> 'annullato'
GROUP BY p.id_prodotto, p.nome
HAVING SUM(d.quantita * d.prezzo_unitario) > 150
ORDER BY fatturato DESC;
```

```text
+---------------------+-----------+
| nome                | fatturato |
+---------------------+-----------+
| Notebook 15 pollici |   1598.00 |
| Sedia ergonomica    |    258.00 |
| Racchetta da tennis |    178.00 |
+---------------------+-----------+
3 rows in set (0.00 sec)
```

## 4.7 Il pericolo del fan-out

Se si uniscono **due tabelle figlie** indipendenti (qui `dettaglio_ordini` e `recensioni` entrambe legate a `prodotti`) le righe si moltiplicano e le somme diventano gonfiate. Il *Cuffie bluetooth* (id 14) ha 2 recensioni e vendite per 4 pezzi complessivi (ordine annullato incluso):

```sql
SELECT p.nome, SUM(d.quantita) AS pezzi
FROM prodotti p
JOIN dettaglio_ordini d ON d.id_prodotto = p.id_prodotto
WHERE p.id_prodotto = 14
GROUP BY p.id_prodotto, p.nome;
```

```text
+------------------+-------+
| nome             | pezzi |
+------------------+-------+
| Cuffie bluetooth |     4 |
+------------------+-------+
1 row in set (0.00 sec)
```

Con il join sulle recensioni:

```sql
-- ERRATO: il join con le recensioni moltiplica le righe di dettaglio
SELECT p.nome, SUM(d.quantita) AS pezzi
FROM prodotti p
JOIN dettaglio_ordini d ON d.id_prodotto = p.id_prodotto
JOIN recensioni r ON r.id_prodotto = p.id_prodotto
WHERE p.id_prodotto = 14
GROUP BY p.id_prodotto, p.nome;
```

```text
+------------------+-------+
| nome             | pezzi |
+------------------+-------+
| Cuffie bluetooth |     8 |
+------------------+-------+
1 row in set (0.00 sec)
```

Il numero di pezzi è raddoppiato (ogni riga di dettaglio compare una volta per recensione). **Correzione:** aggrega ciascuna tabella figlia separatamente (sottoquery o `WITH`) e poi unisci i risultati.

> **Best practice** – Dopo ogni `JOIN` che aggiunge righe a molti, chiediti: «ogni riga della tabella di partenza compare ancora una sola volta?». Se no, aggrega prima di unire.

> **Tip & Trick** – Per controllare un report, confronta il totale con una query semplice sulla sola tabella di base: il fatturato totale degli ordini non annullati deve coincidere con la somma della colonna `fatturato` di ogni report.

## 4.8 Classifiche, percentuali e riconciliazione

**I migliori clienti.** Per limitare l'elenco ai primi *N* si ordina per la misura aggregata e si applica `LIMIT`. Con `JOIN` interno compaiono solo i clienti con ordini validi, adatto a una classifica:

```sql
SELECT c.cognome, c.nome,
       SUM(d.quantita * d.prezzo_unitario) AS fatturato
FROM clienti c
JOIN ordini o ON o.id_cliente = c.id_cliente AND o.stato <> 'annullato'
JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine
GROUP BY c.id_cliente, c.cognome, c.nome
ORDER BY fatturato DESC
LIMIT 3;
```

```text
+---------+-------+-----------+
| cognome | nome  | fatturato |
+---------+-------+-----------+
| Ferrari | Paolo |   1045.70 |
| Rossi   | Anna  |    966.00 |
| Verdi   | Luca  |    230.50 |
+---------+-------+-----------+
3 rows in set (0.00 sec)
```

Se a parità di fatturato serve un ordine stabile, aggiungi un secondo criterio (`, c.id_cliente`): senza, `LIMIT` può restituire righe diverse in esecuzioni diverse. Nota anche che *Anna Rossi* e *Marco Rossi* hanno lo stesso cognome: raggruppare per `cognome` fonderebbe due clienti distinti, per questo si raggruppa per `id_cliente`.

**Quota percentuale.** Per sapere quanto pesa ogni categoria sul totale si divide la somma del gruppo per il totale complessivo, calcolato con una sottoquery scalare:

```sql
SELECT c.nome AS categoria,
       ROUND(SUM(d.quantita * d.prezzo_unitario), 2) AS fatturato,
       ROUND(100 * SUM(d.quantita * d.prezzo_unitario) /
             (SELECT SUM(d2.quantita * d2.prezzo_unitario)
              FROM dettaglio_ordini d2
              JOIN ordini o2 ON o2.id_ordine = d2.id_ordine
              WHERE o2.stato <> 'annullato'), 1) AS percentuale   -- totale generale
FROM dettaglio_ordini d
JOIN ordini o ON o.id_ordine = d.id_ordine
JOIN prodotti p ON p.id_prodotto = d.id_prodotto
JOIN categorie c ON c.id_categoria = p.id_categoria
WHERE o.stato <> 'annullato'
GROUP BY c.id_categoria, c.nome
ORDER BY fatturato DESC;
```

```text
+-------------+-----------+-------------+
| categoria   | fatturato | percentuale |
+-------------+-----------+-------------+
| Informatica |   2010.30 |        71.8 |
| Casa        |    332.70 |        11.9 |
| Libri       |    237.60 |         8.5 |
| Sport       |    217.80 |         7.8 |
+-------------+-----------+-------------+
4 rows in set (0.00 sec)
```

Le percentuali sommano a 100 perché nessuna vendita riguarda prodotti senza categoria. La sottoquery deve applicare **le stesse regole di filtro** del report (qui l'esclusione degli annullati): se le due condizioni divergono le percentuali non tornano a 100. Nella guida 05 vedremo la forma più compatta `SUM(...) OVER ()`.

**Riconciliazione.** Il fatturato totale calcolato sulla sola tabella di base deve coincidere con la somma dei report:

```sql
SELECT ROUND(SUM(d.quantita * d.prezzo_unitario), 2) AS fatturato_netto
FROM dettaglio_ordini d
JOIN ordini o ON o.id_ordine = d.id_ordine
WHERE o.stato <> 'annullato';
```

```text
+-----------------+
| fatturato_netto |
+-----------------+
|         2798.40 |
+-----------------+
1 row in set (0.00 sec)
```

Il valore 2798.40 coincide con la somma delle categorie (2010.30 + 332.70 + 237.60 + 217.80) e con il totale cumulato dei mesi della guida 05 e con la somma per cliente: i report sono coerenti.

> **Best practice** – Ogni report deve avere una **query di riconciliazione**: un totale semplice, calcolato per altra via, con cui confrontare la somma delle righe. È il test più economico contro i join che duplicano righe e i filtri dimenticati.

> **Tip & Trick** – Per esportare un report in un file dal client usa `SELECT ... INTO OUTFILE '/percorso/report.csv' FIELDS TERMINATED BY ';'` (richiede il privilegio `FILE`), oppure da shell: `mysql -u root -p negozio -e "SELECT ..." > report.tsv`.

> **Errori comuni** – Selezionare una colonna del cliente senza raggrupparla, dopo aver aggiunto un join.
> ```sql
> SELECT c.cognome, c.email, SUM(d.quantita * d.prezzo_unitario)
> FROM clienti c JOIN ordini o ON o.id_cliente = c.id_cliente
> JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine
> GROUP BY c.cognome;
> ```
> ```text
> ERROR 1055 (42000): Expression #2 of SELECT list is not in GROUP BY clause and contains nonaggregated column 'negozio.c.email' which is not functionally dependent on columns in GROUP BY clause; this is incompatible with sql_mode=only_full_group_by
> ```
> **Correzione:** `GROUP BY c.id_cliente, c.cognome, c.email`. Raggruppare per `id_cliente` evita inoltre di fondere clienti omonimi (*Anna Rossi* e *Marco Rossi* condividono il cognome).

---
Precedente: [03 – GROUP BY, HAVING e ROLLUP](03-group-by-having-rollup.md) · Successiva: [05 – Funzioni finestra](05-funzioni-finestra.md)
