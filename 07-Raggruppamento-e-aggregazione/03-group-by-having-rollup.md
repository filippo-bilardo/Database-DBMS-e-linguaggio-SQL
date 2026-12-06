# 03 – GROUP BY, HAVING, GROUP_CONCAT e ROLLUP

## Dal totale ai sottogruppi

Nella [guida 02](02-funzioni-di-aggregazione.md) ogni aggregata riassumeva l'intera tabella in una sola riga: «quanti clienti abbiamo?». Ma in pratica la domanda reale è quasi sempre *«quanti clienti per città?»*, *«quanto fatturato per mese?»*, *«quanti ordini per stato?»*. Rispondere con tante query diverse (una per ogni città) sarebbe impraticabile e fragile: se domani compare una nuova città, le query andrebbero riscritte. `GROUP BY` risolve il problema in modo dichiarativo: si indica **per quale colonna** suddividere e il DBMS crea i gruppi da solo.

Un'analogia: immagina di avere uno scatolone di scontrini. Con `COUNT(*)` li conti tutti; con `GROUP BY` prima li smisti in mucchietti (uno per cliente, per esempio) e poi conti ogni mucchietto. Il risultato ha **una riga per mucchietto**. Da qui discendono tutte le regole di questa guida: la `SELECT` può mostrare solo ciò che è uguale in tutto il mucchietto (la colonna di raggruppamento) o ciò che lo riassume (un'aggregata); il filtro sui mucchietti (`HAVING`) è diverso dal filtro sugli scontrini (`WHERE`).

In questa guida vedremo anche due strumenti per presentare i gruppi: `GROUP_CONCAT`, che elenca i valori di un gruppo in un'unica cella, e `ROLLUP`, che aggiunge i subtotali. Le due guide successive li usano: la [04](04-report-completi-sul-negozio.md) per costruire report con `JOIN`, la [05](05-funzioni-finestra.md) per mostrare un'alternativa al raggruppamento che non fa collassare le righe.

Le aggregate della guida 02 riassumevano **tutta** la tabella. Spesso però servono riassunti *per gruppo*: quanti clienti per città, quanti prodotti per categoria. La clausola `GROUP BY` divide le righe in gruppi con lo stesso valore e applica le aggregate **a ciascun gruppo**.

## 3.1 GROUP BY su una colonna

```sql
SELECT citta, COUNT(*) AS n_clienti
FROM clienti
GROUP BY citta   -- un gruppo per ogni valore di citta
ORDER BY n_clienti DESC, citta;
```

```text
+--------+-----------+
| citta  | n_clienti |
+--------+-----------+
| Torino |         4 |
| NULL   |         2 |
| Milano |         2 |
| Napoli |         2 |
| Roma   |         2 |
+--------+-----------+
5 rows in set (0.00 sec)
```

Osserva che i due clienti con `citta` `NULL` formano **un unico gruppo**: per `GROUP BY` (come per `DISTINCT`) i `NULL` sono considerati uguali tra loro, a differenza di quanto accade nel confronto `=`.

Il processo è sempre lo stesso: le righe vengono suddivise in gruppi, poi la `SELECT` produce **una riga per gruppo**.

```mermaid
flowchart TB
    T["clienti (12 righe)"] --> G1["Torino: 4 righe"]
    T --> G2["Milano: 2 righe"]
    T --> G3["Roma: 2 righe"]
    T --> G4["Napoli: 2 righe"]
    T --> G5["NULL: 2 righe"]
    G1 --> R["COUNT(*) per ogni gruppo → 5 righe di risultato"]
    G2 --> R
    G3 --> R
    G4 --> R
    G5 --> R
```

## 3.2 GROUP BY su più colonne

Con più colonne il gruppo è definito dalla **combinazione** dei valori. Ordini per cliente e stato:

```sql
SELECT id_cliente, stato, COUNT(*) AS n_ordini
FROM ordini
GROUP BY id_cliente, stato -- un gruppo per ogni coppia (cliente, stato)
ORDER BY id_cliente, stato;
```

```text
+------------+----------------+----------+
| id_cliente | stato          | n_ordini |
+------------+----------------+----------+
|          1 | consegnato     |        2 |
|          1 | in_lavorazione |        1 |
|          2 | annullato      |        1 |
|          2 | consegnato     |        1 |
|          3 | consegnato     |        1 |
|          3 | spedito        |        1 |
|          4 | consegnato     |        1 |
|          4 | in_lavorazione |        1 |
|          5 | consegnato     |        1 |
|          6 | consegnato     |        1 |
|          6 | spedito        |        1 |
|          7 | consegnato     |        1 |
|          8 | in_lavorazione |        1 |
|         10 | spedito        |        1 |
+------------+----------------+----------+
14 rows in set (0.00 sec)
```

Più colonne in `GROUP BY` significa gruppi più piccoli e quindi più righe nel risultato. L'ordine delle colonne non cambia i gruppi (cambia solo l'eventuale ordinamento implicito, che non va mai dato per scontato: usa `ORDER BY`).

## 3.3 Il vincolo sulle colonne della SELECT

Con `GROUP BY` la `SELECT` può contenere solo: (a) colonne presenti nel `GROUP BY`, (b) funzioni di aggregazione, (c) costanti ed espressioni di questi elementi. Il motivo è logico: se il gruppo «Torino» contiene quattro clienti, quale `cognome` dovrebbe comparire nella riga?

## 3.4 ONLY_FULL_GROUP_BY e l'errore 1055

Il `sql_mode` `ONLY_FULL_GROUP_BY` fa rispettare la regola. È attivo di default in MySQL 5.7+; **MariaDB non lo attiva di default** (e per questo query scorrette vengono silenziosamente accettate, restituendo un valore *arbitrario* tra quelli del gruppo: pericoloso).

```sql
SELECT citta, cognome, COUNT(*) FROM clienti GROUP BY citta;
```

```text
-- MySQL 8:
ERROR 1055 (42000): Expression #2 of SELECT list is not in GROUP BY clause and
contains nonaggregated column 'negozio.clienti.cognome' which is not functionally
dependent on columns in GROUP BY clause; this is incompatible with sql_mode=only_full_group_by

-- MariaDB con ONLY_FULL_GROUP_BY attivo:
ERROR 1055 (42000): 'negozio.clienti.cognome' isn't in GROUP BY
```

Correzioni possibili, in funzione di ciò che serve:

| Obiettivo | Soluzione |
|---|---|
| Una riga per cliente | raggruppare per chiave: `GROUP BY id_cliente, cognome` |
| Una riga per città con tutti i cognomi | `GROUP_CONCAT(cognome)` (sezione 3.7) |
| Un cognome rappresentativo | una aggregata esplicita, es. `MIN(cognome)` |
| Davvero non importa quale | `ANY_VALUE(cognome)` (MySQL/MariaDB 10.x recenti) |

> **Differenze tra DBMS** – PostgreSQL e SQLite hanno comportamenti diversi: PostgreSQL applica sempre la regola (errore `column "clienti.cognome" must appear in the GROUP BY clause or be used in an aggregate function`), ma accetta colonne non raggruppate se si raggruppa per la **chiave primaria** (dipendenza funzionale). SQLite accetta tutto e prende i valori da una riga qualsiasi, senza errore. MySQL 5.7.5+ riconosce anch'esso la dipendenza funzionale dalla chiave primaria.

> **Errori comuni** – Disattivare `ONLY_FULL_GROUP_BY` con `SET sql_mode = ''` per «far funzionare» la query. Il risultato è un valore casuale tra quelli del gruppo. **Correzione:** aggiungi la colonna al `GROUP BY` o usa un'aggregata.

## 3.5 WHERE e HAVING: due filtri in momenti diversi

`WHERE` filtra le **righe** prima del raggruppamento; `HAVING` filtra i **gruppi** dopo il calcolo delle aggregate.

| | `WHERE` | `HAVING` |
|---|---|---|
| Quando agisce | prima di `GROUP BY` | dopo `GROUP BY` |
| Cosa filtra | singole righe | gruppi |
| Può usare aggregate? | No | Sì |
| Può usare alias della SELECT? | No (standard) | In MySQL/MariaDB sì |
| Efficienza | usa gli indici, riduce il lavoro | lavora sul risultato già raggruppato |

Esempio: città con almeno 2 clienti, contando solo i clienti iscritti nel 2023 dopo il 1° aprile.

```sql
SELECT citta, COUNT(*) AS n_clienti
FROM clienti
WHERE citta IS NOT NULL                  -- filtro sulle righe (prima)
  AND data_iscrizione >= '2023-04-01'
GROUP BY citta
HAVING COUNT(*) >= 2                     -- filtro sui gruppi (dopo)
ORDER BY n_clienti DESC, citta;
```

```text
+--------+-----------+
| citta  | n_clienti |
+--------+-----------+
| Napoli |         2 |
| Torino |         2 |
+--------+-----------+
2 rows in set (0.00 sec)
```

> **Best practice** – Le condizioni che non coinvolgono aggregate vanno in `WHERE`, non in `HAVING`. Entrambe darebbero lo stesso risultato, ma con `WHERE` il DBMS scarta le righe prima di raggruppare ed è più veloce.

> **Errori comuni**
> ```sql
> SELECT citta, COUNT(*) FROM clienti WHERE COUNT(*) > 1 GROUP BY citta;
> ```
> ```text
> ERROR 1111 (HY000): Invalid use of group function
> ```
> **Correzione:** sposta la condizione nell'`HAVING`: `... GROUP BY citta HAVING COUNT(*) > 1`.

## 3.6 Ordine logico di esecuzione

La clausola `SELECT` è scritta per prima ma eseguita quasi per ultima: ecco perché `WHERE` non conosce gli alias e le aggregate.

1. `FROM` / `JOIN` 2. `WHERE` 3. `GROUP BY` 4. `HAVING` 5. `SELECT` 6. `DISTINCT` 7. `ORDER BY` 8. `LIMIT`

## 3.7 GROUP_CONCAT: concatenare i valori di un gruppo

`GROUP_CONCAT` unisce in un'unica stringa i valori del gruppo. In MariaDB/MySQL:

```sql
SELECT c.nome AS categoria,
       GROUP_CONCAT(p.nome ORDER BY p.nome SEPARATOR ', ') AS prodotti
FROM categorie c
JOIN prodotti p ON p.id_categoria = c.id_categoria
GROUP BY c.id_categoria, c.nome
ORDER BY c.nome;
```

```text
+-------------+-----------------------------------------------------------------------------------------------------------+
| categoria   | prodotti                                                                                                  |
+-------------+-----------------------------------------------------------------------------------------------------------+
| Casa        | Lampada da scrivania, Sedia ergonomica                                                                    |
| Informatica | Cavo USB-C, Cuffie bluetooth, Monitor 24 pollici, Mouse wireless, Notebook 15 pollici, Tastiera meccanica |
| Libri       | Introduzione a SQL, Manuale di Python, Romanzo giallo                                                     |
| Sport       | Pallone da calcio, Racchetta da tennis, Zaino da trekking                                                 |
+-------------+-----------------------------------------------------------------------------------------------------------+
4 rows in set (0.00 sec)
```

Il risultato mostra i prodotti con categoria (il *Poster vintage*, con categoria `NULL`, è escluso dal `JOIN`).

| DBMS | Funzione | Separatore | Ordinamento interno |
|---|---|---|---|
| MariaDB / MySQL | `GROUP_CONCAT(col ORDER BY col SEPARATOR ', ')` | `SEPARATOR` (default `,`) | `ORDER BY` dentro la funzione |
| PostgreSQL | `STRING_AGG(col, ', ' ORDER BY col)` | secondo argomento (obbligatorio) | `ORDER BY` dentro la funzione |
| SQLite | `group_concat(col, ', ')` | secondo argomento | nessuno: l'ordine dipende dalla query (si ordina in una sottoquery) |

Il risultato di `GROUP_CONCAT` in MySQL/MariaDB è troncato a `group_concat_max_len` byte (default 1024 in MySQL, 1 MiB in MariaDB 10.2.4+). Per liste lunghe: `SET SESSION group_concat_max_len = 100000;`.

> **Tip & Trick** – `GROUP_CONCAT(DISTINCT citta ORDER BY citta SEPARATOR ' / ')` elimina i duplicati *e* ordina. I `NULL` vengono saltati.

## 3.8 ROLLUP: subtotali e totale generale

`WITH ROLLUP` (MariaDB/MySQL) aggiunge al risultato righe di **subtotale** per ogni livello di raggruppamento e un **totale generale**. Le colonne sovrastanti sono `NULL` nelle righe aggiuntive.

```sql
SELECT c.nome AS categoria, p.nome AS prodotto,
       ROUND(SUM(d.quantita * d.prezzo_unitario), 2) AS fatturato
FROM dettaglio_ordini d
JOIN prodotti p  ON p.id_prodotto  = d.id_prodotto
JOIN categorie c ON c.id_categoria = p.id_categoria
WHERE c.nome IN ('Casa', 'Sport')
GROUP BY c.nome, p.nome WITH ROLLUP;
```

```text
+-----------+----------------------+-----------+
| categoria | prodotto             | fatturato |
+-----------+----------------------+-----------+
| Casa      | Lampada da scrivania |     74.70 |
| Casa      | Sedia ergonomica     |    258.00 |
| Casa      | NULL                 |    332.70 |
| Sport     | Pallone da calcio    |     39.80 |
| Sport     | Racchetta da tennis  |    178.00 |
| Sport     | NULL                 |    217.80 |
| NULL      | NULL                 |    550.50 |
+-----------+----------------------+-----------+
7 rows in set (0.00 sec)
```

Le righe con `prodotto` `NULL` sono i subtotali della categoria; quella con entrambe `NULL` è il totale. Per distinguere un `NULL` «vero» da un `NULL` di rollup, MySQL 8.0.1+ offre `GROUPING(colonna)`, che vale 1 nelle righe di rollup (MariaDB non la supporta: lì si usa `COALESCE`, valido solo se la colonna non contiene `NULL` reali):

```sql
SELECT COALESCE(c.nome, 'TOTALE') AS categoria,
       CASE WHEN GROUPING(p.nome) = 1 THEN '(subtotale)' ELSE p.nome END AS prodotto,
       ROUND(SUM(d.quantita * d.prezzo_unitario), 2) AS fatturato
FROM dettaglio_ordini d
JOIN prodotti p  ON p.id_prodotto  = d.id_prodotto
JOIN categorie c ON c.id_categoria = p.id_categoria
WHERE c.nome IN ('Casa', 'Sport')
GROUP BY c.nome, p.nome WITH ROLLUP;
```

```text
+-----------+----------------------+-----------+
| categoria | prodotto             | fatturato |
+-----------+----------------------+-----------+
| Casa      | Lampada da scrivania |     74.70 |
| Casa      | Sedia ergonomica     |    258.00 |
| Casa      | (subtotale)          |    332.70 |
| Sport     | Pallone da calcio    |     39.80 |
| Sport     | Racchetta da tennis  |    178.00 |
| Sport     | (subtotale)          |    217.80 |
| TOTALE    | (subtotale)          |    550.50 |
+-----------+----------------------+-----------+
7 rows in set (0.00 sec)
```

> **Differenze tra DBMS** – PostgreSQL usa `GROUP BY ROLLUP (a, b)` (e anche `CUBE`, `GROUPING SETS`); SQL Server e Oracle analoghi. SQLite **non** supporta `ROLLUP`: si emula con più `SELECT` uniti da `UNION ALL`. Gli output di questa guida sono stati verificati proprio con questa emulazione.

> **Tip & Trick** – Con `ORDER BY` le righe di rollup hanno `NULL` e finiscono quindi all'inizio dell'ordinamento crescente. Se serve un ordine preciso, incapsula il rollup in una sottoquery e ordina fuori.

## 3.9 Raggruppare per espressioni e costruire tabelle pivot

`GROUP BY` non è limitato alle colonne: accetta **espressioni** (`DATE_FORMAT(data, '%Y-%m')`, `YEAR(data)`, `CASE ...`). In questo modo si creano fasce personalizzate. Ripetere l'espressione nella `SELECT` e nel `GROUP BY` è necessario per `ONLY_FULL_GROUP_BY` (MariaDB/MySQL consentono anche di usare l'alias, PostgreSQL pure; lo standard no).

Una tecnica molto utile combina `GROUP BY` e aggregazione condizionale: la **tabella pivot**, che trasforma i valori di una colonna in colonne del risultato. Ordini di ogni cliente suddivisi per stato (primi 5 clienti):

```sql
SELECT id_cliente,
       SUM(stato = 'consegnato')     AS consegnati,      -- in MariaDB/MySQL il confronto vale 1 o 0
       SUM(stato = 'spedito')        AS spediti,
       SUM(stato = 'in_lavorazione') AS in_lavorazione,
       SUM(stato = 'annullato')      AS annullati
FROM ordini
GROUP BY id_cliente
ORDER BY id_cliente
LIMIT 5;
```

```text
+------------+------------+---------+----------------+-----------+
| id_cliente | consegnati | spediti | in_lavorazione | annullati |
+------------+------------+---------+----------------+-----------+
|          1 |          2 |       0 |              1 |         0 |
|          2 |          1 |       0 |              0 |         1 |
|          3 |          1 |       1 |              0 |         0 |
|          4 |          1 |       0 |              1 |         0 |
|          5 |          1 |       0 |              0 |         0 |
+------------+------------+---------+----------------+-----------+
5 rows in set (0.00 sec)
```

Con `GROUP BY id_cliente, stato` (sezione 3.2) si otterrebbero le stesse informazioni in forma "lunga" (una riga per coppia); il pivot le dispone in forma "larga" (una riga per cliente), più comoda da leggere o da esportare. Per la portabilità usa `SUM(CASE WHEN stato = 'spedito' THEN 1 ELSE 0 END)`.

Anche `HAVING` accetta, in MariaDB/MySQL, gli alias della `SELECT`:

```sql
SELECT stato, COUNT(*) AS n
FROM ordini
GROUP BY stato
HAVING n >= 3          -- alias consentito in MariaDB/MySQL e SQLite, non in PostgreSQL
ORDER BY stato;
```

```text
+----------------+---+
| stato          | n |
+----------------+---+
| consegnato     | 8 |
| in_lavorazione | 3 |
| spedito        | 3 |
+----------------+---+
3 rows in set (0.00 sec)
```

> **Best practice** – Per la portabilità scrivi nell'`HAVING` l'espressione completa (`HAVING COUNT(*) >= 3`) invece dell'alias: funziona su tutti i DBMS e rende la condizione leggibile senza guardare la `SELECT`.

> **Tip & Trick** – Per capire un `GROUP BY` complesso, esegui prima la stessa query **senza** raggruppare e senza aggregate (`SELECT stato, id_cliente FROM ordini ORDER BY stato`): vedi le righe di partenza e puoi contare a mano i gruppi. Poi aggiungi `GROUP BY` e `COUNT(*)` e confronta.

> **Errori comuni** – Usare un alias di colonna nel `WHERE`.
> ```sql
> SELECT YEAR(data_ordine) AS anno, COUNT(*) FROM ordini WHERE anno = 2024 GROUP BY anno;
> ```
> ```text
> ERROR 1054 (42S22): Unknown column 'anno' in 'where clause'
> ```
> Il `WHERE` è eseguito prima della `SELECT`, quindi non conosce gli alias (sezione 3.6). **Correzione:** ripeti l'espressione `WHERE YEAR(data_ordine) = 2024`, oppure meglio, un intervallo sulla colonna: `WHERE data_ordine >= '2024-01-01' AND data_ordine < '2025-01-01'`, che può usare un indice.

> **Differenze tra DBMS** – Il pivot condizionale con `SUM(condizione)` funziona in MariaDB/MySQL e SQLite perché i confronti restituiscono 1/0. PostgreSQL ha un tipo booleano vero: serve `COUNT(*) FILTER (WHERE stato = 'spedito')` (o il `CASE`). SQL Server e Oracle offrono inoltre un operatore `PIVOT` dedicato.

---
Precedente: [02 – Funzioni di aggregazione](02-funzioni-di-aggregazione.md) · Successiva: [04 – Report completi sul Negozio](04-report-completi-sul-negozio.md)
