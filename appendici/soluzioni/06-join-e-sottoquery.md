# Soluzioni – Capitolo 6: Join e sottoquery

Le soluzioni usano il database **Biblioteca** definito negli [esercizi](../../06-Join-e-sottoquery/esercizi/01-base_join_biblioteca.md). Le medie sono mostrate con la precisione dei `DECIMAL` di MariaDB.

## Livello base

### 1.1 – INNER JOIN

```sql
SELECT l.titolo, a.cognome
FROM libri l
INNER JOIN autori a ON a.id_autore = l.id_autore   -- chiave esterna = chiave primaria
ORDER BY l.id_libro;
```

```text
+------------------------+---------+
| titolo                 | cognome |
+------------------------+---------+
| Il barone rampante     | Calvino |
| Le città invisibili    | Calvino |
| Il nome della rosa     | Eco     |
| Orgoglio e pregiudizio | Austen  |
| Io, robot              | Asimov  |
| Fondazione             | Asimov  |
+------------------------+---------+
6 rows in set (0.00 sec)
```

Le righe sono 6 perché "Manuale di bibliografia" ha `id_autore` `NULL`, quindi nessuna corrispondenza: l'`INNER JOIN` la scarta.

### 1.2 – LEFT JOIN

```sql
SELECT l.titolo, a.cognome
FROM libri l
LEFT JOIN autori a ON a.id_autore = l.id_autore    -- libri a sinistra: tutti conservati
ORDER BY l.id_libro;
```

```text
+-------------------------+---------+
| titolo                  | cognome |
+-------------------------+---------+
| Il barone rampante      | Calvino |
| Le città invisibili     | Calvino |
| Il nome della rosa      | Eco     |
| Orgoglio e pregiudizio  | Austen  |
| Io, robot               | Asimov  |
| Fondazione              | Asimov  |
| Manuale di bibliografia | NULL    |
+-------------------------+---------+
7 rows in set (0.00 sec)
```

### 1.3 – Autori senza libri

```sql
SELECT a.cognome
FROM autori a
LEFT JOIN libri l ON l.id_autore = a.id_autore
WHERE l.id_libro IS NULL;                          -- chiave primaria del lato destro
```

```text
+----------+
| cognome  |
+----------+
| Ferrante |
+----------+
1 row in set (0.00 sec)
```

## Livello intermedio

### 2.1 – Prestiti non restituiti

```sql
SELECT s.nome, s.cognome, l.titolo, p.data_prestito
FROM prestiti p
JOIN soci s  ON s.id_socio  = p.id_socio
JOIN libri l ON l.id_libro  = p.id_libro
WHERE p.data_restituzione IS NULL                  -- IS NULL, non "= NULL"
ORDER BY p.data_prestito;
```

```text
+-------+---------+--------------------+---------------+
| nome  | cognome | titolo             | data_prestito |
+-------+---------+--------------------+---------------+
| Marta | Bassi   | Il nome della rosa | 2024-02-01    |
| Sofia | Dante   | Fondazione         | 2024-03-10    |
+-------+---------+--------------------+---------------+
2 rows in set (0.00 sec)
```

### 2.2 – Self join

```sql
SELECT s.cognome AS socio, pr.cognome AS presentato_da
FROM soci s
LEFT JOIN soci pr ON pr.id_socio = s.id_presentatore   -- stessa tabella, secondo alias
ORDER BY s.id_socio;
```

```text
+--------+---------------+
| socio  | presentato_da |
+--------+---------------+
| Bassi  | NULL          |
| Conte  | Bassi         |
| Dante  | Bassi         |
| Fabbri | Conte         |
| Longo  | NULL          |
+--------+---------------+
5 rows in set (0.00 sec)
```

Solo i soci con presentatore: basta sostituire `LEFT JOIN` con `JOIN`.

```text
+--------+--------------+
| socio  | presentatore |
+--------+--------------+
| Conte  | Bassi        |
| Dante  | Bassi        |
| Fabbri | Conte        |
+--------+--------------+
3 rows in set (0.00 sec)
```

### 2.3 – Libri mai prestati

```sql
-- a) NOT EXISTS
SELECT l.titolo FROM libri l
WHERE NOT EXISTS (SELECT 1 FROM prestiti p WHERE p.id_libro = l.id_libro) ORDER BY 1;

-- b) anti-join
SELECT l.titolo FROM libri l
LEFT JOIN prestiti p ON p.id_libro = l.id_libro
WHERE p.id_prestito IS NULL ORDER BY 1;

-- c) NOT IN
SELECT l.titolo FROM libri l
WHERE l.id_libro NOT IN (SELECT id_libro FROM prestiti) ORDER BY 1;
```

Tutte e tre restituiscono:

```text
+-------------------------+
| titolo                  |
+-------------------------+
| Le città invisibili     |
| Manuale di bibliografia |
+-------------------------+
2 rows in set (0.00 sec)
```

`NOT IN` è sicuro perché `prestiti.id_libro` è `NOT NULL`: la lista non può contenere `NULL`.

### 2.4 – Sottoquery scalare

```sql
SELECT titolo, prezzo
FROM libri
WHERE prezzo > (SELECT AVG(prezzo) FROM libri)     -- media: 12.928571
ORDER BY prezzo DESC;
```

```text
+-------------------------+--------+
| titolo                  | prezzo |
+-------------------------+--------+
| Manuale di bibliografia |  20.00 |
| Il nome della rosa      |  15.00 |
| Fondazione              |  13.00 |
+-------------------------+--------+
3 rows in set (0.00 sec)
```

## Livello avanzato

### 3.1 – Sottoquery correlata

```sql
SELECT l.titolo, l.genere, l.prezzo
FROM libri l
WHERE l.prezzo > (SELECT AVG(l2.prezzo)
                  FROM libri l2
                  WHERE l2.genere = l.genere)      -- media del genere della riga corrente
ORDER BY l.id_libro;
```

```text
+--------------------+--------------+--------+
| titolo             | genere       | prezzo |
+--------------------+--------------+--------+
| Il barone rampante | romanzo      |  12.00 |
| Fondazione         | fantascienza |  13.00 |
+--------------------+--------------+--------+
2 rows in set (0.00 sec)
```

(Media romanzo 10,50; fantascienza 12,00. "Il nome della rosa" e il saggio sono gli unici del loro genere: prezzo uguale alla media, non maggiore.)

### 3.2 – NOT IN e NULL

```sql
SELECT nome FROM autori
WHERE id_autore NOT IN (SELECT id_autore FROM libri);
```

```text
Empty set (0.00 sec)
```

Vuoto, anche se Ferrante non ha libri: `libri.id_autore` contiene un `NULL` (il saggio), quindi `NOT IN` vale `UNKNOWN` per ogni autore. Correzioni:

```sql
-- NOT EXISTS
SELECT a.nome, a.cognome FROM autori a
WHERE NOT EXISTS (SELECT 1 FROM libri l WHERE l.id_autore = a.id_autore);

-- NOT IN con filtro dei NULL
SELECT nome, cognome FROM autori
WHERE id_autore NOT IN (SELECT id_autore FROM libri WHERE id_autore IS NOT NULL);
```

```text
+-------+----------+
| nome  | cognome  |
+-------+----------+
| Elena | Ferrante |
+-------+----------+
1 row in set (0.00 sec)
```

### 3.3 – INTERSECT

```sql
SELECT cognome FROM soci
WHERE id_socio IN (
    SELECT p.id_socio FROM prestiti p JOIN libri l ON l.id_libro = p.id_libro
    WHERE l.genere = 'romanzo'
    INTERSECT
    SELECT p.id_socio FROM prestiti p JOIN libri l ON l.id_libro = p.id_libro
    WHERE l.genere = 'fantascienza');
```

Variante con due `EXISTS`:

```sql
SELECT s.cognome FROM soci s
WHERE EXISTS (SELECT 1 FROM prestiti p JOIN libri l ON l.id_libro = p.id_libro
              WHERE p.id_socio = s.id_socio AND l.genere = 'romanzo')
  AND EXISTS (SELECT 1 FROM prestiti p JOIN libri l ON l.id_libro = p.id_libro
              WHERE p.id_socio = s.id_socio AND l.genere = 'fantascienza');
```

```text
+---------+
| cognome |
+---------+
| Dante   |
+---------+
1 row in set (0.00 sec)
```

### 3.4 – CTE

```sql
WITH n AS (                                        -- prestiti per socio (solo chi ne ha almeno uno)
    SELECT id_socio, COUNT(*) AS n_prestiti
    FROM prestiti
    GROUP BY id_socio
)
SELECT s.cognome, n.n_prestiti
FROM n
JOIN soci s ON s.id_socio = n.id_socio
WHERE n.n_prestiti > (SELECT AVG(n_prestiti) FROM n)   -- media: 2.3333
ORDER BY s.cognome;
```

```text
+---------+------------+
| cognome | n_prestiti |
+---------+------------+
| Bassi   |          3 |
+---------+------------+
1 row in set (0.00 sec)
```

### 3.5 – FULL OUTER JOIN emulata

```sql
SELECT l.titolo, a.cognome
FROM libri l LEFT JOIN autori a ON a.id_autore = l.id_autore       -- tutti i libri
UNION                                                              -- elimina le coppie duplicate
SELECT l.titolo, a.cognome
FROM libri l RIGHT JOIN autori a ON a.id_autore = l.id_autore      -- tutti gli autori
ORDER BY cognome, titolo;
```

```text
+-------------------------+----------+
| titolo                  | cognome  |
+-------------------------+----------+
| Manuale di bibliografia | NULL     |
| Fondazione              | Asimov   |
| Io, robot               | Asimov   |
| Orgoglio e pregiudizio  | Austen   |
| Il barone rampante      | Calvino  |
| Le città invisibili     | Calvino  |
| Il nome della rosa      | Eco      |
| NULL                    | Ferrante |
+-------------------------+----------+
8 rows in set (0.00 sec)
```

In PostgreSQL basta `FROM libri l FULL OUTER JOIN autori a ON a.id_autore = l.id_autore`.
