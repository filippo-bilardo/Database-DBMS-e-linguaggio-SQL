# Soluzioni – Capitolo 05: Query di selezione

Soluzioni degli esercizi in [`05-Query-di-selezione/esercizi/`](../../05-Query-di-selezione/esercizi/), sul database **Biblioteca** (script in [esercizi/01](../../05-Query-di-selezione/esercizi/01-base_select_where.md)). Gli output sono calcolati sui dati dello script. Esistono spesso più soluzioni corrette: confronta la tua con queste.

---

## Livello base

### 1.1 – Elenco ordinato

```sql
SELECT titolo, anno_pubblicazione   -- colonne richieste
FROM libri
ORDER BY anno_pubblicazione DESC,   -- dal più recente
         titolo;                    -- pari anno: alfabetico
```

```text
+---------------------------+--------------------+
| titolo                    | anno_pubblicazione |
+---------------------------+--------------------+
| L'amica geniale           |               2011 |
| Dizionario di informatica |               2005 |
| Il pendolo di Foucault    |               1988 |
| Norwegian Wood            |               1987 |
| Il nome della rosa        |               1980 |
| Le città invisibili       |               1972 |
| Il barone rampante        |               1957 |
| Fondazione                |               1951 |
| Io, robot                 |               1950 |
| 1984                      |               1949 |
| La fattoria degli animali |               1945 |
| Orgoglio e pregiudizio    |               1813 |
+---------------------------+--------------------+
12 rows in set (0.00 sec)
```

### 1.2 – Libri voluminosi

```sql
SELECT titolo, pagine
FROM libri
WHERE pagine > 400        -- stretto: 400 escluso
ORDER BY pagine DESC;
```

```text
+---------------------------+--------+
| titolo                    | pagine |
+---------------------------+--------+
| Dizionario di informatica |    820 |
| Il pendolo di Foucault    |    640 |
| Il nome della rosa        |    503 |
| Orgoglio e pregiudizio    |    432 |
+---------------------------+--------+
4 rows in set (0.00 sec)
```

### 1.3 – Soci di due città

```sql
SELECT CONCAT(nome, ' ', cognome) AS socio,   -- MySQL; in PostgreSQL/SQLite: nome || ' ' || cognome
       citta
FROM soci
WHERE citta IN ('Bologna', 'Firenze')
ORDER BY cognome, nome;
```

```text
+-----------------+---------+
| socio           | citta   |
+-----------------+---------+
| Silvia Costa    | Bologna |
| Francesca Leone | Firenze |
| Giorgio Mancini | Bologna |
| Laura Mancini   | Firenze |
| Marta Riva      | Bologna |
+-----------------+---------+
5 rows in set (0.00 sec)
```

### 1.4 – Generi presenti

```sql
SELECT DISTINCT genere
FROM libri
WHERE genere IS NOT NULL   -- esclude il valore mancante
ORDER BY genere;
```

```text
+--------------+
| genere       |
+--------------+
| classico     |
| distopia     |
| fantascienza |
| giallo       |
| romanzo      |
+--------------+
5 rows in set (0.00 sec)
```

---

## Livello intermedio

### 2.1 – Dati mancanti nel catalogo

```sql
SELECT id_libro, titolo, id_autore, genere
FROM libri
WHERE genere IS NULL OR id_autore IS NULL   -- IS NULL, mai = NULL
ORDER BY id_libro;
```

```text
+----------+---------------------------+-----------+--------+
| id_libro | titolo                    | id_autore | genere |
+----------+---------------------------+-----------+--------+
|       11 | Dizionario di informatica | NULL      | NULL   |
+----------+---------------------------+-----------+--------+
1 row in set (0.00 sec)
```

`genere = NULL` è sempre `UNKNOWN` (logica a tre valori): la query restituirebbe `Empty set` senza alcun errore.

### 2.2 – Romanzi e fantascienza dell'epoca

```sql
SELECT titolo, anno_pubblicazione, genere
FROM libri
WHERE anno_pubblicazione BETWEEN 1950 AND 1990      -- estremi inclusi
  AND genere IN ('romanzo', 'fantascienza')
ORDER BY anno_pubblicazione;
```

```text
+------------------------+--------------------+--------------+
| titolo                 | anno_pubblicazione | genere       |
+------------------------+--------------------+--------------+
| Io, robot              |               1950 | fantascienza |
| Fondazione             |               1951 | fantascienza |
| Il barone rampante     |               1957 | romanzo      |
| Le città invisibili    |               1972 | romanzo      |
| Norwegian Wood         |               1987 | romanzo      |
| Il pendolo di Foucault |               1988 | romanzo      |
+------------------------+--------------------+--------------+
6 rows in set (0.00 sec)
```

### 2.3 – Prestiti ancora in corso

```sql
SELECT id_prestito, id_libro, data_scadenza,
       COALESCE(data_restituzione, 'in corso') AS restituzione   -- qui sempre 'in corso'
FROM prestiti
WHERE data_restituzione IS NULL
ORDER BY data_scadenza;
```

```text
+-------------+----------+---------------+--------------+
| id_prestito | id_libro | data_scadenza | restituzione |
+-------------+----------+---------------+--------------+
|           5 |        3 | 2024-03-31    | in corso     |
|           7 |        2 | 2024-04-19    | in corso     |
|          10 |        1 | 2024-06-05    | in corso     |
+-------------+----------+---------------+--------------+
3 rows in set (0.00 sec)
```

### 2.4 – Classifica per lunghezza

```sql
-- primi 3
SELECT titolo, pagine FROM libri
ORDER BY pagine DESC, id_libro   -- id_libro rende l'ordine totale
LIMIT 3;
```

```text
+---------------------------+--------+
| titolo                    | pagine |
+---------------------------+--------+
| Dizionario di informatica |    820 |
| Il pendolo di Foucault    |    640 |
| Il nome della rosa        |    503 |
+---------------------------+--------+
3 rows in set (0.00 sec)
```

```sql
-- dal 4º al 6º
SELECT titolo, pagine FROM libri
ORDER BY pagine DESC, id_libro
LIMIT 3 OFFSET 3;
```

```text
+------------------------+--------+
| titolo                 | pagine |
+------------------------+--------+
| Orgoglio e pregiudizio |    432 |
| Norwegian Wood         |    389 |
| L'amica geniale        |    331 |
+------------------------+--------+
3 rows in set (0.00 sec)
```

### 2.5 – LIKE

```sql
SELECT cognome FROM soci WHERE cognome LIKE 'M%' ORDER BY cognome;
```

```text
+---------+
| cognome |
+---------+
| Mancini |
| Mancini |
| Moretti |
+---------+
3 rows in set (0.00 sec)
```

```sql
SELECT titolo FROM libri WHERE titolo LIKE 'Il %' ORDER BY titolo;   -- lo spazio evita titoli come "Illusioni"
```

```text
+------------------------+
| titolo                 |
+------------------------+
| Il barone rampante     |
| Il nome della rosa     |
| Il pendolo di Foucault |
+------------------------+
3 rows in set (0.00 sec)
```

---

## Livello avanzato

### 3.1 – Classificazione per lunghezza

```sql
SELECT titolo, pagine,
       CASE
         WHEN pagine < 200 THEN 'breve'
         WHEN pagine < 400 THEN 'medio'   -- qui pagine >= 200 per i WHEN precedenti
         ELSE 'lungo'
       END AS tipo
FROM libri
ORDER BY pagine, id_libro;
```

```text
+---------------------------+--------+-------+
| titolo                    | pagine | tipo  |
+---------------------------+--------+-------+
| La fattoria degli animali |    141 | breve |
| Le città invisibili       |    176 | breve |
| Io, robot                 |    253 | medio |
| Fondazione                |    255 | medio |
| Il barone rampante        |    304 | medio |
| 1984                      |    328 | medio |
| L'amica geniale           |    331 | medio |
| Norwegian Wood            |    389 | medio |
| Orgoglio e pregiudizio    |    432 | lungo |
| Il nome della rosa        |    503 | lungo |
| Il pendolo di Foucault    |    640 | lungo |
| Dizionario di informatica |    820 | lungo |
+---------------------------+--------+-------+
12 rows in set (0.00 sec)
```

### 3.2 – Restituzioni in ritardo

```sql
-- MySQL / MariaDB
SELECT id_prestito, data_scadenza, data_restituzione,
       DATEDIFF(data_restituzione, data_scadenza) AS giorni_ritardo   -- primo - secondo
FROM prestiti
WHERE data_restituzione > data_scadenza   -- i NULL (non restituiti) sono scartati automaticamente
ORDER BY giorni_ritardo DESC;
```

```text
+-------------+---------------+-------------------+----------------+
| id_prestito | data_scadenza | data_restituzione | giorni_ritardo |
+-------------+---------------+-------------------+----------------+
|           8 | 2024-05-02    | 2024-05-15        |             13 |
|           2 | 2024-02-14    | 2024-02-20        |              6 |
+-------------+---------------+-------------------+----------------+
2 rows in set (0.00 sec)
```

Varianti: PostgreSQL `data_restituzione - data_scadenza AS giorni_ritardo`; SQLite `CAST(julianday(data_restituzione) - julianday(data_scadenza) AS INTEGER)`.

### 3.3 – Stato di ogni prestito

```sql
SELECT id_prestito,
       CASE
         WHEN data_restituzione IS NULL THEN 'in corso'            -- va testato per primo
         WHEN data_restituzione <= data_scadenza THEN 'in tempo'
         ELSE 'in ritardo'
       END AS esito
FROM prestiti
ORDER BY id_prestito;
```

```text
+-------------+------------+
| id_prestito | esito      |
+-------------+------------+
|           1 | in tempo   |
|           2 | in ritardo |
|           3 | in tempo   |
|           4 | in tempo   |
|           5 | in corso   |
|           6 | in tempo   |
|           7 | in corso   |
|           8 | in ritardo |
|           9 | in tempo   |
|          10 | in corso   |
+-------------+------------+
10 rows in set (0.00 sec)
```

Se si omettesse il ramo `IS NULL`, per i prestiti in corso `data_restituzione <= data_scadenza` sarebbe `UNKNOWN`, il `WHEN` non scatterebbe e la riga finirebbe nell'`ELSE` come `'in ritardo'`: errore silenzioso.

### 3.4 – Soci iscritti nel 2023

```sql
SELECT UPPER(email) AS email,
       COALESCE(citta, 'n/d') AS citta,
       data_iscrizione
FROM soci
WHERE data_iscrizione >= '2023-01-01'
  AND data_iscrizione <  '2024-01-01'    -- intervallo semiaperto, sargable
ORDER BY data_iscrizione;
```

```text
+-------------------------+---------+-----------------+
| email                   | citta   | data_iscrizione |
+-------------------------+---------+-----------------+
| ANDREA.MORETTI@MAIL.IT  | Padova  | 2023-02-02      |
| LAURA.MANCINI@MAIL.IT   | Firenze | 2023-05-18      |
| DAVIDE.BARBIERI@MAIL.IT | n/d     | 2023-10-09      |
+-------------------------+---------+-----------------+
3 rows in set (0.00 sec)
```

Con `YEAR(data_iscrizione) = 2023` il DBMS dovrebbe calcolare la funzione su ogni riga e non potrebbe usare un eventuale indice su `data_iscrizione`; con l'intervallo il confronto è fatto sulla colonna «nuda».

### 3.5 – Trova l'errore

Errore: `ERROR 1054 (42S22): Unknown column 'migliaia' in 'where clause'`. `WHERE` viene eseguito **prima** di `SELECT` (ordine logico `FROM → WHERE → SELECT → … → ORDER BY`), quindi l'alias `migliaia` non esiste ancora; nell'`ORDER BY`, eseguito dopo, è invece visibile.

Correzione 1 – ripetere l'espressione nel `WHERE`:

```sql
SELECT titolo, pagine / 1000 AS migliaia
FROM libri
WHERE pagine / 1000 > 0.3
ORDER BY migliaia DESC;
```

Correzione 2 – filtrare sulla colonna originale (più semplice e sargable):

```sql
SELECT titolo, pagine / 1000 AS migliaia
FROM libri
WHERE pagine > 300
ORDER BY migliaia DESC;
```

Output (identico per entrambe; in MySQL `/` dà 4 decimali):

```text
+---------------------------+----------+
| titolo                    | migliaia |
+---------------------------+----------+
| Dizionario di informatica |   0.8200 |
| Il pendolo di Foucault    |   0.6400 |
| Il nome della rosa        |   0.5030 |
| Orgoglio e pregiudizio    |   0.4320 |
| Norwegian Wood            |   0.3890 |
| L'amica geniale           |   0.3310 |
| 1984                      |   0.3280 |
| Il barone rampante        |   0.3040 |
+---------------------------+----------+
8 rows in set (0.00 sec)
```

(In PostgreSQL e SQLite `pagine / 1000` fra interi darebbe 0: servirebbe `pagine / 1000.0`.)

### 3.6 – Sfida: scadenza prorogata

```sql
SELECT id_prestito,
       DATE_FORMAT(data_scadenza, '%d/%m/%Y') AS scadenza,
       DATE_FORMAT(DATE_ADD(data_scadenza, INTERVAL 15 DAY), '%d/%m/%Y') AS nuova_scadenza
FROM prestiti
WHERE data_restituzione IS NULL
ORDER BY id_prestito;
```

```text
+-------------+------------+----------------+
| id_prestito | scadenza   | nuova_scadenza |
+-------------+------------+----------------+
|           5 | 31/03/2024 | 15/04/2024     |
|           7 | 19/04/2024 | 04/05/2024     |
|          10 | 05/06/2024 | 20/06/2024     |
+-------------+------------+----------------+
3 rows in set (0.00 sec)
```

Varianti: PostgreSQL `TO_CHAR(data_scadenza + 15, 'DD/MM/YYYY')`; SQLite `strftime('%d/%m/%Y', date(data_scadenza, '+15 days'))`.
