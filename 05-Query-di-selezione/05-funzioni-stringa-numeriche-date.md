# 05 – Funzioni scalari: stringhe, numeri e date

I dati memorizzati raramente hanno la forma in cui servono: il nome e il cognome sono in colonne separate ma nella fattura serve «Cognome Nome»; i prezzi sono netti ma al cliente va mostrato l'importo con IVA, arrotondato a due decimali; le date sono in formato `AAAA-MM-GG` ma l'utente italiano vuole `GG/MM/AAAA`. Le **funzioni scalari** risolvono il problema della *trasformazione* dei dati al momento della lettura, senza modificare quelli memorizzati.

Un'analogia: sono gli attrezzi di una cassetta, ognuno con un compito (la sega taglia, la pialla leviga). La funzione riceve un valore, lo trasforma e lo restituisce: `UPPER('Libri')` → `'LIBRI'`. Poiché restituiscono un valore per ogni riga, le funzioni si usano dove si userebbe un'espressione e si possono **annidare**: `UPPER(SUBSTRING(nome, 1, 3))` prende le prime tre lettere e le mette in maiuscolo.

Questa guida si appoggia alle espressioni della guida 01 e ai `NULL` della 03 (quasi tutte le funzioni restituiscono `NULL` se un argomento è `NULL`). È anche il punto dove le differenze fra DBMS sono maggiori: lo standard SQL definisce solo poche funzioni, e ogni DBMS ne ha di proprie (soprattutto per le date). Per questo ogni sezione riporta il riferimento MySQL/MariaDB e un confronto con PostgreSQL e SQLite.

Una **funzione scalare** riceve uno o più valori e restituisce **un valore per ogni riga**, quindi si usa dove serve un'espressione: nella `SELECT`, nel `WHERE`, nell'`ORDER BY`. (Le funzioni di *aggregazione* come `COUNT` o `SUM`, che riassumono più righe in una, sono nel capitolo 07.) Le funzioni cambiano molto da un DBMS all'altro: qui il riferimento è MySQL/MariaDB, con le differenze principali per PostgreSQL e SQLite.

## 1. Funzioni stringa

| Funzione (MySQL) | Che cosa fa | Esempio → risultato |
|------------------|-------------|----------------------|
| `CONCAT(a, b, …)` | concatena | `CONCAT('SQL', ' ', 'facile')` → `SQL facile` |
| `UPPER(s)` / `LOWER(s)` | maiuscolo / minuscolo | `UPPER('Libri')` → `LIBRI` |
| `LENGTH(s)` | lunghezza in **byte** | `LENGTH('Libri')` → `5` |
| `CHAR_LENGTH(s)` | lunghezza in **caratteri** | `CHAR_LENGTH('città')` → `5` (`LENGTH` darebbe 6) |
| `SUBSTRING(s, inizio, n)` | sottostringa (inizio da 1) | `SUBSTRING('Informatica', 1, 8)` → `Informat` |
| `REPLACE(s, da, a)` | sostituisce | `REPLACE('Casa dolce', ' ', '_')` → `Casa_dolce` |
| `TRIM(s)` | toglie spazi iniziali/finali | `TRIM('  ciao  ')` → `ciao` |
| `LEFT(s, n)` / `RIGHT(s, n)` | primi / ultimi *n* caratteri | `LEFT('Torino', 3)` → `Tor` |

```sql
SELECT nome,
       UPPER(cognome)  AS cognome_maiusc,   -- trasformazione del testo
       LENGTH(email)   AS lunghezza_email   -- numero di caratteri/byte
FROM clienti
WHERE id_cliente <= 3
ORDER BY id_cliente;
```

```text
+-------+----------------+-----------------+
| nome  | cognome_maiusc | lunghezza_email |
+-------+----------------+-----------------+
| Anna  | ROSSI          |              18 |
| Marco | BIANCHI        |              21 |
| Luca  | VERDI          |              18 |
+-------+----------------+-----------------+
3 rows in set (0.00 sec)
```

```sql
SELECT nome, SUBSTRING(nome, 1, 8) AS inizio, REPLACE(nome, 'a', '*') AS senza_a
FROM categorie
WHERE id_categoria <= 2;
```

```text
+-------------+----------+-------------+
| nome        | inizio   | senza_a     |
+-------------+----------+-------------+
| Informatica | Informat | Inform*tic* |
| Libri       | Libri    | Libri       |
+-------------+----------+-------------+
2 rows in set (0.00 sec)
```

> **Differenze tra DBMS**
> | Operazione | MySQL/MariaDB | PostgreSQL | SQLite |
> |-----------|---------------|------------|--------|
> | Concatenare | `CONCAT(a,b)` | `a \|\| b` o `CONCAT` | `a \|\| b` |
> | Sottostringa | `SUBSTRING` / `SUBSTR` | `SUBSTRING` / `SUBSTR` | `SUBSTR` / `SUBSTRING` |
> | Lunghezza in caratteri | `CHAR_LENGTH` | `LENGTH` / `CHAR_LENGTH` | `LENGTH` |

> **Tip & Trick**
> `CONCAT` restituisce `NULL` se **un solo** argomento è `NULL` (es. `CONCAT(nome, ' ', citta)` per i clienti senza città). Rimedi: `CONCAT(nome, ' ', COALESCE(citta, ''))` oppure `CONCAT_WS(' - ', nome, citta)`, che salta gli argomenti `NULL`.

Le funzioni si possono annidare: per estrarre l'utente e il dominio dall'indirizzo email occorre trovare la posizione della chiocciola con `LOCATE('@', email)` (MySQL; in PostgreSQL `POSITION('@' IN email)`, in SQLite `INSTR(email, '@')`).

```sql
SELECT LOWER(email)                                      AS email_minuscola,
       SUBSTRING(email, 1, LOCATE('@', email) - 1)       AS utente,    -- prima della @
       SUBSTRING(email, LOCATE('@', email) + 1)          AS dominio    -- dopo la @
FROM clienti
WHERE id_cliente IN (1, 2)
ORDER BY id_cliente;
```

```text
+-----------------------+---------------+---------+
| email_minuscola       | utente        | dominio |
+-----------------------+---------------+---------+
| anna.rossi@mail.it    | anna.rossi    | mail.it |
| marco.bianchi@mail.it | marco.bianchi | mail.it |
+-----------------------+---------------+---------+
2 rows in set (0.00 sec)
```

> **Best practice**
> Normalizza il testo **prima** di salvarlo (spazi eliminati con `TRIM`, email in minuscolo) invece di correggerlo in ogni query di lettura: i dati puliti alla fonte rendono i confronti e gli indici più affidabili.

> **Errori comuni**
> Numero sbagliato di argomenti: `SELECT SUBSTRING(nome) FROM categorie;` dà
> `ERROR 1064 (42000): You have an error in your SQL syntax; ... near ')' at line 1`, mentre `SELECT DATEDIFF(data_ordine) FROM ordini;` dà
> `ERROR 1582 (42000): Incorrect parameter count in the call to native function 'DATEDIFF'`. Controlla la firma della funzione nella documentazione.

## 2. Funzioni numeriche

| Funzione | Che cosa fa |
|----------|-------------|
| `ROUND(x, d)` | arrotonda a *d* decimali (`d` negativo arrotonda alle decine, centinaia…) |
| `CEIL(x)` / `FLOOR(x)` | arrotonda per eccesso / per difetto all'intero |
| `ABS(x)` | valore assoluto |
| `MOD(a, b)` oppure `a % b` | resto della divisione |
| `a DIV b` (MySQL) | divisione intera |
| `POWER(x, y)`, `SQRT(x)` | potenza, radice quadrata |

```sql
SELECT nome,
       prezzo,
       ROUND(prezzo * 1.22, 1) AS ivato_1_decimale,   -- 24.278 -> 24.3
       FLOOR(prezzo)           AS parte_intera
FROM prodotti
WHERE id_prodotto = 2;
```

```text
+----------------+--------+------------------+--------------+
| nome           | prezzo | ivato_1_decimale | parte_intera |
+----------------+--------+------------------+--------------+
| Mouse wireless |  19.90 |             24.3 |           19 |
+----------------+--------+------------------+--------------+
1 row in set (0.00 sec)
```

`ROUND` accetta anche un numero di decimali **negativo**: `ROUND(1234.5678, -2)` dà `1200`, `ROUND(1234.5678, 2)` dà `1234.57`, `ROUND(1234.5678)` dà `1235`. Il troncamento senza arrotondare si ottiene con `TRUNCATE(x, d)` in MySQL.

| Funzione | Argomenti | Risultato |
|----------|-----------|-----------|
| `ROUND(1234.5678, 2)` | 2 decimali | `1234.57` |
| `ROUND(1234.5678, -2)` | centinaia | `1200` |
| `CEIL(2.1)` / `FLOOR(2.9)` | per eccesso / difetto | `3` / `2` |
| `TRUNCATE(2.99, 1)` | tronca (MySQL) | `2.9` |

> **Tip & Trick**
> Per il prezzo ivato mostrato a video usa `ROUND(prezzo * 1.22, 2)`; per calcoli contabili *intermedi* evita di arrotondare troppo presto: arrotonda solo il risultato finale, altrimenti gli errori si sommano.

In MySQL `17 / 5` dà `3.4000` (la divisione `/` è sempre decimale), mentre `17 DIV 5` dà `3` e `17 % 5` dà `2`.

> **Differenze tra DBMS**
> In **PostgreSQL** e **SQLite**, `17 / 5` fra due interi dà `3` (divisione intera!): per ottenere `3.4` occorre un cast (`17 / 5.0`, `17::numeric / 5`). `ROUND(x, d)` con `x` di tipo `double` non è accettato in PostgreSQL: serve `numeric`. In MySQL `ROUND(2.5)` dà 3 sui decimali esatti, ma sui `FLOAT/DOUBLE` dipende dalla libreria C (di solito pari più vicino).

> **Best practice**
> Per importi in denaro usa `DECIMAL`, non `FLOAT`: gli arrotondamenti binari producono errori come `0.1 + 0.2 ≠ 0.3`. Per lo stesso motivo non confrontare mai un `FLOAT` con `=`.

## 3. Funzioni per le date

Le colonne `DATE` contengono una data (`'2024-01-10'`), `DATETIME` data e ora. Le funzioni principali in MySQL:

| Funzione | Significato |
|----------|-------------|
| `CURDATE()` / `NOW()` | data odierna / data e ora correnti |
| `YEAR(d)`, `MONTH(d)`, `DAY(d)` | estrae anno, mese, giorno |
| `DATE_FORMAT(d, formato)` | formatta (`%d` giorno, `%m` mese, `%Y` anno a 4 cifre, `%H:%i:%s` ore:min:sec) |
| `DATEDIFF(d1, d2)` | giorni di differenza **d1 − d2** |
| `DATE_ADD(d, INTERVAL n unità)` | somma un intervallo (`DAY`, `MONTH`, `YEAR`…); `DATE_SUB` per sottrarre |

Esempio su tre ordini, con una data di riferimento fissa per avere un risultato ripetibile (in pratica si userebbe `CURDATE()`):

```sql
SELECT id_ordine,
       data_ordine,
       DATE_FORMAT(data_ordine, '%d/%m/%Y')       AS data_it,      -- formato italiano
       YEAR(data_ordine)                          AS anno,
       MONTH(data_ordine)                         AS mese,
       DATEDIFF('2024-07-15', data_ordine)        AS giorni_trascorsi,
       DATE_ADD(data_ordine, INTERVAL 30 DAY)     AS scadenza_30gg
FROM ordini
WHERE id_ordine IN (1, 9, 15)
ORDER BY id_ordine;
```

```text
+-----------+-------------+------------+------+------+------------------+---------------+
| id_ordine | data_ordine | data_it    | anno | mese | giorni_trascorsi | scadenza_30gg |
+-----------+-------------+------------+------+------+------------------+---------------+
|         1 | 2024-01-10  | 10/01/2024 | 2024 |    1 |              187 | 2024-02-09    |
|         9 | 2024-05-02  | 02/05/2024 | 2024 |    5 |               74 | 2024-06-01    |
|        15 | 2024-07-01  | 01/07/2024 | 2024 |    7 |               14 | 2024-07-31    |
+-----------+-------------+------------+------+------+------------------+---------------+
3 rows in set (0.00 sec)
```

> **Differenze tra DBMS**
> | Operazione | MySQL/MariaDB | PostgreSQL | SQLite |
> |-----------|---------------|------------|--------|
> | Oggi | `CURDATE()` | `CURRENT_DATE` | `date('now')` |
> | Anno | `YEAR(d)` | `EXTRACT(YEAR FROM d)` | `strftime('%Y', d)` |
> | Formattare | `DATE_FORMAT(d,'%d/%m/%Y')` | `TO_CHAR(d,'DD/MM/YYYY')` | `strftime('%d/%m/%Y', d)` |
> | Differenza in giorni | `DATEDIFF(d1,d2)` | `d1 - d2` | `julianday(d1)-julianday(d2)` |
> | Aggiungere 30 giorni | `DATE_ADD(d, INTERVAL 30 DAY)` | `d + INTERVAL '30 days'` | `date(d,'+30 days')` |
>
> SQLite non ha un vero tipo data: memorizza testo ISO `'AAAA-MM-GG'`, numeri o interi, e le funzioni lavorano su queste rappresentazioni.

Altri esempi con le date sul Negozio, tutti con `data_ordine`: gli ordini degli **ultimi 30 giorni** rispetto al 15 luglio 2024 sono i numeri 14 (2024-06-20) e 15 (2024-07-01); si scrive senza funzioni sulla colonna:

```sql
SELECT id_ordine, data_ordine
FROM ordini
WHERE data_ordine >= DATE_SUB('2024-07-15', INTERVAL 30 DAY)   -- si calcola una sola volta, la colonna resta «nuda»
ORDER BY data_ordine;
```

```text
+-----------+-------------+
| id_ordine | data_ordine |
+-----------+-------------+
|        14 | 2024-06-20  |
|        15 | 2024-07-01  |
+-----------+-------------+
2 rows in set (0.00 sec)
```

I **formati** di `DATE_FORMAT` più usati: `%d` giorno (01-31), `%m` mese (01-12), `%Y` anno a 4 cifre, `%y` a 2 cifre, `%H:%i:%s` ore, minuti, secondi, `%W` nome del giorno, `%M` nome del mese (nella lingua definita da `lc_time_names`, per default inglese). Il comando `SET lc_time_names = 'it_IT';` ottiene nomi in italiano.

> **Best practice**
> Memorizza le date in colonne `DATE`/`DATETIME`, mai in `VARCHAR`: solo così funzionano `DATEDIFF`, `BETWEEN` e gli indici in modo corretto, e il DBMS rifiuta date impossibili come `2024-02-31`. Formatta la data solo **in uscita**.

> **Tip & Trick**
> Per leggere date in formato italiano e salvarle correttamente usa `STR_TO_DATE('15/07/2024', '%d/%m/%Y')`, che restituisce `2024-07-15`; è l'operazione inversa di `DATE_FORMAT`.

### Funzioni sulle colonne nel WHERE: attenzione alle prestazioni

Per i clienti iscritti nel primo trimestre 2023 si può scrivere:

```sql
SELECT id_cliente, data_iscrizione
FROM clienti
WHERE YEAR(data_iscrizione) = 2023 AND MONTH(data_iscrizione) <= 3   -- corretta ma lenta
ORDER BY id_cliente;
```

oppure, meglio, con un intervallo semiaperto:

```sql
SELECT id_cliente, data_iscrizione
FROM clienti
WHERE data_iscrizione >= '2023-01-01' AND data_iscrizione < '2023-04-01'
ORDER BY id_cliente;
```

```text
+------------+-----------------+
| id_cliente | data_iscrizione |
+------------+-----------------+
|          1 | 2023-01-15      |
|          2 | 2023-02-20      |
|          3 | 2023-03-05      |
|          4 | 2023-03-18      |
+------------+-----------------+
4 rows in set (0.00 sec)
```

Le due query danno lo stesso risultato, ma applicare una funzione alla colonna (`YEAR(data_iscrizione)`) impedisce di usare un indice su quella colonna: il DBMS deve calcolare la funzione per **ogni riga**. Si dice che la condizione non è *sargable*.

> **Best practice**
> Nel `WHERE` lascia la colonna «nuda» a sinistra del confronto e sposta i calcoli dall'altro lato: `prezzo > 100 / 1.22` e non `prezzo * 1.22 > 100`; intervalli di date e non `YEAR()`.

> **Errori comuni**
> Sbagliare il nome di una funzione, o usarne una non esistente nel proprio DBMS: `SELECT DATEDIF('2024-07-15', data_ordine) FROM ordini;` dà in MySQL `ERROR 1305 (42000): FUNCTION negozio.DATEDIF does not exist`; in PostgreSQL `ERROR: function datedif(unknown, date) does not exist`. Correzione: controlla il nome (`DATEDIFF`) e la documentazione del tuo DBMS.

---

⬅️ [04 – ORDER BY, LIMIT e OFFSET](04-order-by-limit-offset.md) · ➡️ [06 – Ordine logico di esecuzione](06-ordine-logico-di-esecuzione.md)
