# 05 – Operatori insiemistici e CTE

## Introduzione

Finora abbiamo sempre combinato le tabelle "in orizzontale": le join affiancano colonne provenienti da tabelle diverse, le sottoquery usano il risultato di una query come dato di un'altra. Esiste però una terza esigenza, molto comune: avere **due elenchi di righe dello stesso tipo** e volerli sommare, intersecare o sottrarre, come si fa con gli insiemi in matematica. Esempio: l'elenco dei clienti che hanno ordinato e quello dei clienti che hanno scritto recensioni; vogliamo sapere chi compare in entrambi, o solo nel primo. Gli operatori `UNION`, `INTERSECT` ed `EXCEPT` sono la traduzione diretta dell'unione, dell'intersezione e della differenza insiemistica.

La seconda parte della guida è dedicata alle **CTE** (*Common Table Expression*, "espressione di tabella comune"). Quando una query cresce, le tabelle derivate della [guida 03](03-sottoquery.md) si annidano una dentro l'altra e la lettura diventa faticosa: bisogna partire dal livello più interno e risalire. La CTE inverte l'ordine: prima *dai un nome* ai passi intermedi, poi scrivi la query finale che li usa, come in una ricetta con gli ingredienti preparati in anticipo. È lo strumento principale per la manutenibilità di query complesse e ha anche una variante ricorsiva.

Questa guida chiude la parte "combinazione di tabelle" del capitolo: nella [guida 04](04-in-exists-join-e-not-in.md) abbiamo scelto fra più formulazioni, qui impariamo a *organizzare* quelle complesse. Nel capitolo 7 le CTE torneranno utili insieme a `GROUP BY` e alle funzioni di aggregazione.

## Operatori insiemistici: cenni

Le join affiancano le **colonne** di tabelle diverse; gli operatori insiemistici **impilano le righe** di due `SELECT`. Le due query devono avere lo **stesso numero di colonne** con tipi compatibili; i nomi delle colonne sono quelli della prima query, e `ORDER BY` (una sola volta, alla fine) si riferisce al risultato complessivo.

| Operatore | Risultato | Duplicati | MySQL/MariaDB |
|---|---|---|---|
| `UNION` | righe di A o di B | eliminati | sì |
| `UNION ALL` | tutte le righe di A e di B | **mantenuti** | sì |
| `INTERSECT` | righe presenti sia in A sia in B | eliminati | MariaDB ≥ 10.3, MySQL ≥ 8.0.31 |
| `EXCEPT` | righe di A che non sono in B | eliminati | MariaDB ≥ 10.3, MySQL ≥ 8.0.31 |

Città dei clienti 1–4 e dei clienti 3–6:

```sql
SELECT citta FROM clienti WHERE id_cliente <= 4
UNION                                                  -- elimina i duplicati
SELECT citta FROM clienti WHERE id_cliente BETWEEN 3 AND 6
ORDER BY citta;
```

```text
+--------+
| citta  |
+--------+
| NULL   |
| Milano |
| Roma   |
| Torino |
+--------+
4 rows in set (0.00 sec)
```

Con `UNION ALL` le stesse query restituiscono tutte le 8 righe (4 + 4), con i duplicati:

```text
+--------+
| citta  |
+--------+
| NULL   |
| Milano |
| Milano |
| Roma   |
| Roma   |
| Torino |
| Torino |
| Torino |
+--------+
8 rows in set (0.00 sec)
```

Un uso tipico è mettere insieme dati di **origini diverse** con la stessa struttura, aggiungendo una colonna letterale che indica la provenienza. Città di due clienti e nomi di due categorie in un unico elenco:

```sql
SELECT 'cliente' AS tipo, citta AS valore FROM clienti WHERE id_cliente IN (4, 10)
UNION
SELECT 'categoria', nome FROM categorie WHERE id_categoria IN (4, 5)
ORDER BY tipo, valore;
```

```text
+-----------+--------+
| tipo      | valore |
+-----------+--------+
| categoria | Giochi |
| categoria | Sport  |
| cliente   | Roma   |
+-----------+--------+
3 rows in set (0.00 sec)
```

I clienti 4 e 10 abitano entrambi a Roma: `UNION` ha eliminato il duplicato (con `UNION ALL` le righe sarebbero 4). Il nome della colonna è quello della prima `SELECT`.

> **Errori comuni – `ORDER BY` prima dell'ultima `SELECT`**
> ```sql
> SELECT citta FROM clienti ORDER BY citta
> UNION
> SELECT nome FROM categorie;
> ```
> `ERROR 1221 (HY000): Incorrect usage of UNION and ORDER BY`
> **Correzione:** l'`ORDER BY` (e il `LIMIT`) si scrive una volta sola in fondo, oppure si racchiude ogni `SELECT` fra parentesi: `(SELECT ... ORDER BY ... LIMIT 3) UNION (SELECT ...)`.

Nota: per `UNION` due `NULL` sono considerati uguali (diversamente da `=`), per questo ne resta uno solo. `UNION` deve ordinare/confrontare le righe per scartare i duplicati: se sai che non ce ne sono (o non ti importa) usa `UNION ALL`, che è più veloce.

`INTERSECT` ed `EXCEPT` rispondono a domande tipiche. Clienti che hanno **sia** ordinato **sia** scritto recensioni, e clienti che **non** hanno mai ordinato:

```sql
SELECT id_cliente FROM ordini
INTERSECT
SELECT id_cliente FROM recensioni
ORDER BY id_cliente;
```

```text
+------------+
| id_cliente |
+------------+
|          1 |
|          3 |
|          4 |
|          6 |
|         10 |
+------------+
5 rows in set (0.00 sec)
```

```sql
SELECT id_cliente FROM clienti
EXCEPT
SELECT id_cliente FROM ordini
ORDER BY id_cliente;
```

```text
+------------+
| id_cliente |
+------------+
|          9 |
|         11 |
|         12 |
+------------+
3 rows in set (0.00 sec)
```

Gli operatori si possono concatenare e vengono valutati da sinistra a destra (con `INTERSECT` che ha precedenza su `UNION`/`EXCEPT` in PostgreSQL e MariaDB: usa le parentesi per essere esplicito). Prodotti **mai ordinati e mai recensiti**:

```sql
SELECT id_prodotto FROM prodotti
EXCEPT
SELECT id_prodotto FROM dettaglio_ordini    -- toglie quelli ordinati
EXCEPT
SELECT id_prodotto FROM recensioni          -- toglie quelli recensiti
ORDER BY id_prodotto;
```

```text
+-------------+
| id_prodotto |
+-------------+
|           4 |
|          12 |
|          15 |
+-------------+
3 rows in set (0.00 sec)
```

| Esigenza | Operatore insiemistico | Alternativa con join/sottoquery |
|---|---|---|
| A oppure B | `UNION` | `OR` nel `WHERE`, se è la stessa tabella |
| sia A sia B | `INTERSECT` | `IN` / `EXISTS` / join |
| in A ma non in B | `EXCEPT` | `NOT EXISTS` / `LEFT JOIN ... IS NULL` |

> **Best practice**
> Elenca sempre esplicitamente le colonne (mai `SELECT *`) nelle query con operatori insiemistici: l'abbinamento avviene **per posizione**, non per nome, e un cambio nello schema di una tabella romperebbe silenziosamente l'allineamento.

> **Tip & Trick**
> Per sapere quanti duplicati ha eliminato una `UNION`, confronta il numero di righe con quello della versione `UNION ALL`: la differenza è il numero di righe scartate. Utile anche per verificare l'unicità di una chiave fra due sorgenti.

> **Differenze tra DBMS**
> PostgreSQL e SQLite supportano `INTERSECT` ed `EXCEPT` da sempre (Oracle usa `MINUS`). Nelle versioni di MySQL precedenti all'8.0.31 vanno sostituiti con `IN`/`EXISTS` o con una join.

> **Errori comuni – numero di colonne diverso**
> `SELECT id_cliente, nome FROM clienti UNION SELECT id_cliente FROM ordini;`
> `ERROR 1222 (21000): The used SELECT statements have a different number of columns`
> **Correzione:** allinea il numero (e il tipo) delle colonne.

## CTE: Common Table Expression

Una **CTE** è una sottoquery con un **nome**, definita prima della query principale con `WITH`. È come una tabella derivata scritta "in anticipo": più leggibile, e utilizzabile più volte. Disponibile in MariaDB ≥ 10.2, MySQL ≥ 8.0, PostgreSQL e SQLite ≥ 3.8.3.

Clienti con una spesa superiore alla **media delle spese** (la tabella derivata servirebbe due volte, qui la CTE `spesa` si definisce una volta sola):

```sql
WITH spesa AS (                                        -- nome della CTE
    SELECT o.id_cliente,
           SUM(d.quantita * d.prezzo_unitario) AS speso
    FROM ordini o
    JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine
    GROUP BY o.id_cliente
)
SELECT c.nome, c.cognome, s.speso
FROM spesa s
JOIN clienti c ON c.id_cliente = s.id_cliente          -- la CTE si usa come una tabella
WHERE s.speso > (SELECT AVG(speso) FROM spesa)         -- media delle spese: 316.477778
ORDER BY s.speso DESC;
```

```text
+-------+---------+---------+
| nome  | cognome | speso   |
+-------+---------+---------+
| Paolo | Ferrari | 1045.70 |
| Anna  | Rossi   |  966.00 |
+-------+---------+---------+
2 rows in set (0.00 sec)
```

Più CTE si separano con la virgola e possono usare le precedenti. I tre ordini di maggior importo:

```sql
WITH tot_ordine AS (
    SELECT id_ordine, SUM(quantita * prezzo_unitario) AS totale
    FROM dettaglio_ordini
    GROUP BY id_ordine
)
SELECT o.id_ordine, c.cognome, t.totale
FROM tot_ordine t
JOIN ordini o  ON o.id_ordine  = t.id_ordine
JOIN clienti c ON c.id_cliente = o.id_cliente
ORDER BY t.totale DESC
LIMIT 3;
```

```text
+-----------+---------+---------+
| id_ordine | cognome | totale  |
+-----------+---------+---------+
|         8 | Ferrari |  908.80 |
|         1 | Rossi   |  838.80 |
|        15 | Ferrari |  136.90 |
+-----------+---------+---------+
3 rows in set (0.00 sec)
```

### CTE a catena: ogni passo costruisce sul precedente

Le CTE si separano con la virgola; ciascuna può usare quelle definite sopra. Spesa dei tre migliori clienti **escludendo gli ordini annullati**:

```sql
WITH validi AS (                                      -- 1. ordini non annullati
    SELECT id_ordine, id_cliente
    FROM ordini
    WHERE stato <> 'annullato'
),
righe AS (                                            -- 2. importo di ogni riga d'ordine valida
    SELECT v.id_cliente, d.quantita * d.prezzo_unitario AS importo
    FROM validi v
    JOIN dettaglio_ordini d ON d.id_ordine = v.id_ordine
)
SELECT c.cognome, SUM(r.importo) AS speso             -- 3. totale per cliente
FROM righe r
JOIN clienti c ON c.id_cliente = r.id_cliente
GROUP BY c.id_cliente, c.cognome
ORDER BY speso DESC
LIMIT 3;
```

```text
+---------+---------+
| cognome | speso   |
+---------+---------+
| Ferrari | 1045.70 |
| Rossi   |  966.00 |
| Verdi   |  230.50 |
+---------+---------+
3 rows in set (0.00 sec)
```

Leggere dall'alto in basso equivale a leggere i passi dell'algoritmo: è il vantaggio principale rispetto alle sottoquery annidate, in cui il passo 1 sarebbe sepolto al centro.

> **Errori comuni – CTE non supportata dal server**
> ```sql
> WITH t AS (SELECT 1) SELECT * FROM t;   -- su MySQL 5.7 / MariaDB < 10.2
> ```
> `ERROR 1064 (42000): You have an error in your SQL syntax; check the manual that corresponds to your MySQL server version for the right syntax to use near 'WITH t AS (SELECT 1) SELECT * FROM t' at line 1`
> **Correzione:** aggiorna il server (MariaDB ≥ 10.2, MySQL ≥ 8.0) oppure riscrivi la CTE come tabella derivata. Controlla la versione con `SELECT VERSION();`.

### CTE ricorsive (cenno)

`WITH RECURSIVE` permette di ripetere una query fino a esaurimento, per gerarchie o sequenze. Una serie 1..5:

```sql
WITH RECURSIVE n(i) AS (
    SELECT 1                      -- caso base
    UNION ALL
    SELECT i + 1 FROM n WHERE i < 5   -- passo ricorsivo, con condizione di arresto
)
SELECT i FROM n;
```

```text
+---+
| i |
+---+
| 1 |
| 2 |
| 3 |
| 4 |
| 5 |
+---+
5 rows in set (0.00 sec)
```

Le CTE ricorsive servono anche a generare **righe che non esistono** nella tabella. Esempio: ordini per mese da gennaio a giugno 2024 usando una serie 1..6 come "calendario", così che anche i mesi vuoti comparirebbero (qui, con i dati del Negozio, nessuno è vuoto):

```sql
WITH RECURSIVE m(mese) AS (
    SELECT 1
    UNION ALL
    SELECT mese + 1 FROM m WHERE mese < 6
)
SELECT m.mese, COUNT(o.id_ordine) AS ordini
FROM m
LEFT JOIN ordini o ON MONTH(o.data_ordine) = m.mese   -- LEFT JOIN: i mesi senza ordini restano con 0
GROUP BY m.mese
ORDER BY m.mese;
```

```text
+------+--------+
| mese | ordini |
+------+--------+
|    1 |      1 |
|    2 |      2 |
|    3 |      3 |
|    4 |      2 |
|    5 |      3 |
|    6 |      3 |
+------+--------+
6 rows in set (0.00 sec)
```

(`MONTH()` estrae il mese da una data in MySQL/MariaDB; in PostgreSQL si usa `EXTRACT(MONTH FROM ...)`, in SQLite `strftime('%m', ...)`.) La ricorsione ha sempre un **caso base**, un **passo ricorsivo** e una **condizione di arresto**; senza quest'ultima la query non termina e il server la interrompe (`ERROR 3636` in MySQL, per superamento di `cte_max_recursion_depth`).

### Sottoquery, tabella derivata o CTE?

| Esigenza | Scelta |
|---|---|
| un valore o una lista usati una volta | sottoquery |
| un'espressione usata più volte o query a più passi | CTE |
| gerarchie/sequenze | CTE ricorsiva |
| versioni vecchie di MySQL (< 8.0) | tabella derivata |

> **Best practice**
> Dai alla CTE un nome che descrive il contenuto (`spesa`, `tot_ordine`) e costruisci le query complesse per passi: ogni CTE si può testare da sola. Non assumere che la CTE sia "materializzata una volta": l'ottimizzatore può espanderla in linea.

> **Tip & Trick**
> Per ripulire una query illeggibile: sposta ogni tabella derivata in una CTE, dalla più interna alla più esterna, e verifica ogni passo con un `SELECT * FROM nome_cte LIMIT 5`.

> **Errori comuni – CTE usata fuori dalla sua query**
> Una CTE esiste solo per la query che la segue. Un secondo `SELECT * FROM spesa;` dà: `ERROR 1146 (42S02): Table 'negozio.spesa' doesn't exist`. **Correzione:** ripeti il `WITH` oppure crea una `VIEW` (capitolo 8).

---
Precedente: [04](04-in-exists-join-e-not-in.md) · Successiva: [06 – Quiz di autovalutazione](06-quiz-di-autovalutazione.md)
