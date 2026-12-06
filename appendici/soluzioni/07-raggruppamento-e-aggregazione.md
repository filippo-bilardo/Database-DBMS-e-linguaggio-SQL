# Soluzioni – Capitolo 07: Raggruppamento e aggregazione

Le soluzioni usano lo scenario **Biblioteca** definito in [esercizi/01-esercizi_base.md](../../07-Raggruppamento-e-aggregazione/esercizi/01-esercizi_base.md). Dove la sintassi MariaDB/MySQL (`DATE_FORMAT`, `DATEDIFF`, `GROUP_CONCAT … SEPARATOR`, `WITH ROLLUP`) non è eseguibile in SQLite, l'output è stato calcolato con la query equivalente e mostrato come output atteso.

## Esercizio 1 – Riepilogo del catalogo (base)

```sql
SELECT COUNT(*) AS n_libri,
       SUM(copie) AS copie_totali,
       MIN(anno) AS piu_antico,
       MAX(anno) AS piu_recente,
       ROUND(AVG(anno), 2) AS anno_medio
FROM libri;
```

```text
+---------+--------------+------------+-------------+------------+
| n_libri | copie_totali | piu_antico | piu_recente | anno_medio |
+---------+--------------+------------+-------------+------------+
|      10 |           25 |       1813 |        1988 |    1937.90 |
+---------+--------------+------------+-------------+------------+
1 row in set (0.00 sec)
```

```sql
SELECT COUNT(*) AS n_libri,
       COUNT(id_autore) AS con_autore,          -- ignora il NULL di 'Breve storia del tempo'
       COUNT(DISTINCT id_autore) AS autori_distinti -- un autore con più libri conta una volta
FROM libri;
```

```text
+---------+------------+-----------------+
| n_libri | con_autore | autori_distinti |
+---------+------------+-----------------+
|      10 |          9 |               4 |
+---------+------------+-----------------+
1 row in set (0.00 sec)
```

**Spiegazione.** `COUNT(id_autore)` salta il libro senza autore; `COUNT(DISTINCT id_autore)` conta una sola volta gli autori con più libri.

## Esercizio 2 – Libri per genere (base)

```sql
SELECT genere, COUNT(*) AS n_libri, SUM(copie) AS copie
FROM libri
GROUP BY genere
ORDER BY n_libri DESC, genere;
```

```text
+--------------+---------+-------+
| genere       | n_libri | copie |
+--------------+---------+-------+
| Romanzo      |       5 |    13 |
| Fantascienza |       3 |     6 |
| Giallo       |       1 |     4 |
| Saggio       |       1 |     2 |
+--------------+---------+-------+
4 rows in set (0.00 sec)
```

**Spiegazione.** Un gruppo per ogni valore di `genere`; l'ordinamento sugli alias è consentito.

## Esercizio 3 – Soci per città (base)

```sql
SELECT COALESCE(citta, 'Non indicata') AS citta, COUNT(*) AS n_soci
FROM soci
GROUP BY citta                       -- i NULL formano un solo gruppo
ORDER BY n_soci DESC, citta;
```

```text
+--------------+--------+
| citta        | n_soci |
+--------------+--------+
| Milano       |      2 |
| Torino       |      2 |
| Non indicata |      1 |
| Roma         |      1 |
+--------------+--------+
4 rows in set (0.00 sec)
```

**Spiegazione.** `COALESCE` trasforma il `NULL` in un'etichetta leggibile; con `ONLY_FULL_GROUP_BY` si raggruppa per `citta` (la colonna originale).

## Esercizio 4 – Generi con molti libri (intermedio)

```sql
SELECT genere, COUNT(*) AS n_libri, ROUND(AVG(anno), 2) AS anno_medio
FROM libri
WHERE anno > 1900              -- filtra le righe prima del raggruppamento
GROUP BY genere
HAVING COUNT(*) >= 3           -- filtra i gruppi
ORDER BY genere;
```

```text
+--------------+---------+------------+
| genere       | n_libri | anno_medio |
+--------------+---------+------------+
| Fantascienza |       3 |    1955.33 |
| Romanzo      |       3 |    1972.33 |
+--------------+---------+------------+
2 rows in set (0.00 sec)
```

**Spiegazione.** `anno > 1900` riguarda le singole righe (`WHERE`); `COUNT(*) >= 3` riguarda il gruppo (`HAVING`).

## Esercizio 5 – Prestiti per socio, con i non restituiti (intermedio)

```sql
SELECT s.nome,
       COUNT(p.id_prestito) AS n_prestiti,
       COUNT(p.id_prestito) - COUNT(p.data_restituzione) AS non_restituiti -- i NULL non sono contati
FROM soci s LEFT JOIN prestiti p ON p.id_socio = s.id_socio
GROUP BY s.id_socio, s.nome
ORDER BY n_prestiti DESC, s.nome;
```

```text
+---------------+------------+----------------+
| nome          | n_prestiti | non_restituiti |
+---------------+------------+----------------+
| Giorgio Neri  |          3 |              1 |
| Luigi Sala    |          3 |              2 |
| Marta Fabbri  |          3 |              0 |
| Paola Riva    |          3 |              1 |
| Irene Costa   |          2 |              0 |
| Tommaso Villa |          0 |              0 |
+---------------+------------+----------------+
6 rows in set (0.00 sec)
```

**Spiegazione.** `COUNT(p.id_prestito)` vale 0 per i soci senza prestiti (mentre `COUNT(*)` darebbe 1). Poiché `COUNT(colonna)` ignora i `NULL`, la differenza con `COUNT(p.data_restituzione)` conta i prestiti aperti.

## Esercizio 6 – Titoli per autore (intermedio)

```sql
-- MariaDB/MySQL
SELECT a.nome,
       GROUP_CONCAT(l.titolo ORDER BY l.titolo SEPARATOR '; ') AS titoli
FROM autori a JOIN libri l ON l.id_autore = a.id_autore
GROUP BY a.id_autore, a.nome
ORDER BY a.nome;
```

```text
+---------------+-------------------------------------------------------+
| nome          | titoli                                                |
+---------------+-------------------------------------------------------+
| Isaac Asimov  | Fondazione; Io, robot                                 |
| Italo Calvino | Cosmicomiche; Il barone rampante; Le città invisibili |
| Jane Austen   | Emma; Orgoglio e pregiudizio                          |
| Umberto Eco   | Il nome della rosa; Il pendolo di Foucault            |
+---------------+-------------------------------------------------------+
4 rows in set (0.00 sec)
```

**Spiegazione.** PostgreSQL: `STRING_AGG(l.titolo, '; ' ORDER BY l.titolo)`. SQLite: `group_concat(titolo, '; ')` senza `ORDER BY` interno (l'output qui sopra è stato ordinato con una sottoquery).

## Esercizio 7 – Prestiti per mese (intermedio)

```sql
SELECT DATE_FORMAT(data_prestito, '%Y-%m') AS mese,
       COUNT(*) AS n_prestiti,
       COUNT(DISTINCT id_socio) AS soci_diversi
FROM prestiti
GROUP BY DATE_FORMAT(data_prestito, '%Y-%m')
ORDER BY mese;
```

```text
+---------+------------+--------------+
| mese    | n_prestiti | soci_diversi |
+---------+------------+--------------+
| 2024-01 |          2 |            1 |
| 2024-02 |          3 |            2 |
| 2024-03 |          3 |            3 |
| 2024-04 |          3 |            2 |
| 2024-05 |          3 |            3 |
+---------+------------+--------------+
5 rows in set (0.00 sec)
```

**Spiegazione.** Nell'output è stato usato `strftime('%Y-%m', ...)` di SQLite, equivalente a `DATE_FORMAT`.

## Esercizio 8 – Libri e autori mai coinvolti (avanzato)

```sql
SELECT l.id_libro, l.titolo
FROM libri l
LEFT JOIN prestiti p ON p.id_libro = l.id_libro
WHERE p.id_prestito IS NULL
ORDER BY l.id_libro;
```

```text
+----------+------------------------+
| id_libro | titolo                 |
+----------+------------------------+
|        2 | Le città invisibili    |
|        4 | Il pendolo di Foucault |
|        9 | Breve storia del tempo |
+----------+------------------------+
3 rows in set (0.00 sec)
```

```sql
SELECT a.id_autore, a.nome
FROM autori a
WHERE NOT EXISTS (SELECT 1 FROM libri l WHERE l.id_autore = a.id_autore);
```

```text
+-----------+----------------+
| id_autore | nome           |
+-----------+----------------+
|         5 | Elena Ferrante |
+-----------+----------------+
1 row in set (0.00 sec)
```

```sql
SELECT l.titolo,
       COUNT(p.id_prestito) AS n_prestiti,
       ROUND(AVG(DATEDIFF(p.data_restituzione, p.data_prestito)), 2) AS giorni_medi
FROM libri l LEFT JOIN prestiti p ON p.id_libro = l.id_libro
GROUP BY l.id_libro, l.titolo
ORDER BY n_prestiti DESC, l.titolo;
```

```text
+------------------------+------------+-------------+
| titolo                 | n_prestiti | giorni_medi |
+------------------------+------------+-------------+
| Il nome della rosa     |          5 | 19.25       |
| Il barone rampante     |          2 | 22.00       |
| Io, robot              |          2 | 18.50       |
| Orgoglio e pregiudizio |          2 | 19.50       |
| Cosmicomiche           |          1 | 14.00       |
| Emma                   |          1 | NULL        |
| Fondazione             |          1 | NULL        |
| Breve storia del tempo |          0 | NULL        |
| Il pendolo di Foucault |          0 | NULL        |
| Le città invisibili    |          0 | NULL        |
+------------------------+------------+-------------+
10 rows in set (0.00 sec)
```

**Spiegazione.** `AVG` ignora i `NULL` generati da `DATEDIFF` sui prestiti non restituiti. In SQLite `DATEDIFF(a,b)` si ottiene con `julianday(a) - julianday(b)`; in PostgreSQL con la sottrazione tra date.

## Esercizio 9 – Classifica dei soci con RANK (avanzato)

```sql
SELECT s.nome, COUNT(*) AS n_prestiti,
       RANK()       OVER (ORDER BY COUNT(*) DESC) AS pos,
       DENSE_RANK() OVER (ORDER BY COUNT(*) DESC) AS pos_densa
FROM soci s JOIN prestiti p ON p.id_socio = s.id_socio
GROUP BY s.id_socio, s.nome
ORDER BY pos, s.nome;
```

```text
+--------------+------------+-----+-----------+
| nome         | n_prestiti | pos | pos_densa |
+--------------+------------+-----+-----------+
| Giorgio Neri |          3 |   1 |         1 |
| Luigi Sala   |          3 |   1 |         1 |
| Marta Fabbri |          3 |   1 |         1 |
| Paola Riva   |          3 |   1 |         1 |
| Irene Costa  |          2 |   5 |         2 |
+--------------+------------+-----+-----------+
5 rows in set (0.00 sec)
```

```sql
SELECT nome, n_prestiti, pos_densa FROM (
  SELECT s.nome, COUNT(*) AS n_prestiti,
         DENSE_RANK() OVER (ORDER BY COUNT(*) DESC) AS pos_densa
  FROM soci s JOIN prestiti p ON p.id_socio = s.id_socio
  GROUP BY s.id_socio, s.nome
) t
WHERE pos_densa <= 2               -- la funzione finestra non si può usare nel WHERE
ORDER BY pos_densa, nome;
```

```text
+--------------+------------+-----------+
| nome         | n_prestiti | pos_densa |
+--------------+------------+-----------+
| Giorgio Neri |          3 |         1 |
| Luigi Sala   |          3 |         1 |
| Marta Fabbri |          3 |         1 |
| Paola Riva   |          3 |         1 |
| Irene Costa  |          2 |         2 |
+--------------+------------+-----------+
5 rows in set (0.00 sec)
```

**Spiegazione.** La funzione finestra è calcolata dopo `GROUP BY`; per filtrarla serve una sottoquery.

## Esercizio 10 – Prestiti cumulati e subtotali (avanzato)

```sql
SELECT mese, n_prestiti, SUM(n_prestiti) OVER (ORDER BY mese) AS cumulato
FROM (
  SELECT DATE_FORMAT(data_prestito, '%Y-%m') AS mese, COUNT(*) AS n_prestiti
  FROM prestiti GROUP BY DATE_FORMAT(data_prestito, '%Y-%m')
) t
ORDER BY mese;
```

```text
+---------+------------+----------+
| mese    | n_prestiti | cumulato |
+---------+------------+----------+
| 2024-01 |          2 |        2 |
| 2024-02 |          3 |        5 |
| 2024-03 |          3 |        8 |
| 2024-04 |          3 |       11 |
| 2024-05 |          3 |       14 |
+---------+------------+----------+
5 rows in set (0.00 sec)
```

```sql
SELECT l.genere, l.titolo, COUNT(*) AS n_prestiti
FROM prestiti p JOIN libri l ON l.id_libro = p.id_libro
GROUP BY l.genere, l.titolo WITH ROLLUP;
```

```text
+--------------+------------------------+------------+
| genere       | titolo                 | n_prestiti |
+--------------+------------------------+------------+
| Fantascienza | Cosmicomiche           |          1 |
| Fantascienza | Fondazione             |          1 |
| Fantascienza | Io, robot              |          2 |
| Fantascienza | NULL                   |          4 |
| Giallo       | Il nome della rosa     |          5 |
| Giallo       | NULL                   |          5 |
| Romanzo      | Emma                   |          1 |
| Romanzo      | Il barone rampante     |          2 |
| Romanzo      | Orgoglio e pregiudizio |          2 |
| Romanzo      | NULL                   |          5 |
| NULL         | NULL                   |         14 |
+--------------+------------------------+------------+
11 rows in set (0.00 sec)
```

```sql
SELECT nome, titolo, data_prestito FROM (
  SELECT s.nome, l.titolo, p.data_prestito,
         ROW_NUMBER() OVER (PARTITION BY s.id_socio ORDER BY p.data_prestito DESC) AS rn
  FROM soci s
  JOIN prestiti p ON p.id_socio = s.id_socio
  JOIN libri l ON l.id_libro = p.id_libro
) t
WHERE rn = 1
ORDER BY nome;
```

```text
+--------------+--------------------+---------------+
| nome         | titolo             | data_prestito |
+--------------+--------------------+---------------+
| Giorgio Neri | Fondazione         | 2024-04-09    |
| Irene Costa  | Il nome della rosa | 2024-05-30    |
| Luigi Sala   | Emma               | 2024-05-14    |
| Marta Fabbri | Cosmicomiche       | 2024-05-06    |
| Paola Riva   | Il nome della rosa | 2024-04-15    |
+--------------+--------------------+---------------+
5 rows in set (0.00 sec)
```

**Spiegazione.** Il rollup è emulato con `UNION ALL` perché SQLite non lo supporta; in MariaDB l'output è quello mostrato (righe di subtotale con `NULL`). Il socio senza prestiti non compare nelle query con `JOIN`.

## Esercizio 11 – Diagnosi dell'errore 1055 (avanzato)

```sql
SELECT a.id_autore, a.nome, a.nazione,
       COUNT(*) AS n_libri,
       GROUP_CONCAT(l.titolo ORDER BY l.anno SEPARATOR ' | ') AS titoli
FROM autori a JOIN libri l ON l.id_autore = a.id_autore
GROUP BY a.id_autore, a.nome, a.nazione
ORDER BY n_libri DESC, a.nome;
```

```text
+-----------+---------------+-------------+---------+---------------------------------------------------------+
| id_autore | nome          | nazione     | n_libri | titoli                                                  |
+-----------+---------------+-------------+---------+---------------------------------------------------------+
|         1 | Italo Calvino | Italia      |       3 | Il barone rampante | Cosmicomiche | Le città invisibili |
|         3 | Isaac Asimov  | USA         |       2 | Io, robot | Fondazione                                  |
|         4 | Jane Austen   | Regno Unito |       2 | Orgoglio e pregiudizio | Emma                           |
|         2 | Umberto Eco   | Italia      |       2 | Il nome della rosa | Il pendolo di Foucault             |
+-----------+---------------+-------------+---------+---------------------------------------------------------+
4 rows in set (0.00 sec)
```

```sql
SELECT a.nome, a.nazione, l.titolo,
       COUNT(*) OVER (PARTITION BY a.id_autore) AS libri_dell_autore
FROM autori a JOIN libri l ON l.id_autore = a.id_autore
ORDER BY a.nome, l.titolo;
```

```text
+---------------+-------------+------------------------+-------------------+
| nome          | nazione     | titolo                 | libri_dell_autore |
+---------------+-------------+------------------------+-------------------+
| Isaac Asimov  | USA         | Fondazione             |                 2 |
| Isaac Asimov  | USA         | Io, robot              |                 2 |
| Italo Calvino | Italia      | Cosmicomiche           |                 3 |
| Italo Calvino | Italia      | Il barone rampante     |                 3 |
| Italo Calvino | Italia      | Le città invisibili    |                 3 |
| Jane Austen   | Regno Unito | Emma                   |                 2 |
| Jane Austen   | Regno Unito | Orgoglio e pregiudizio |                 2 |
| Umberto Eco   | Italia      | Il nome della rosa     |                 2 |
| Umberto Eco   | Italia      | Il pendolo di Foucault |                 2 |
+---------------+-------------+------------------------+-------------------+
9 rows in set (0.00 sec)
```

**Spiegazione.** `nazione` e `titolo` non sono nel `GROUP BY` e non sono aggregate: il loro valore per il gruppo è indeterminato. Correzione 1: raggruppare per tutte le colonne non aggregate (o per la chiave primaria). Correzione 2: usare la funzione finestra, che non collassa le righe.

