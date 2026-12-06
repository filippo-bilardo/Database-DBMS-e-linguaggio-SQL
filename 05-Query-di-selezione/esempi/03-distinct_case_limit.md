# Esempio 03 – DISTINCT, CASE e LIMIT

**Livello:** Avanzato

## Traccia

Mostra le città distinte dei clienti, poi classifica i prodotti in fasce di prezzo e infine estrai i 3 più cari.

## Soluzione

**Passo 1.** Le città distinte (NULL è considerato un valore a sé).

```sql
SELECT DISTINCT citta -- elimina i duplicati
FROM clienti
ORDER BY citta; -- NULL compare per primo in MariaDB/MySQL
```

**Output atteso:**

```text
+--------+
| citta  |
+--------+
| NULL   |
| Milano |
| Napoli |
| Roma   |
| Torino |
+--------+
5 rows in set (0.00 sec)
```

**Passo 2.** `CASE` calcola una colonna derivata.

```sql
SELECT nome, prezzo,
  CASE -- espressione condizionale
    WHEN prezzo < 20 THEN 'economico' -- prima condizione vera vince
    WHEN prezzo < 100 THEN 'medio'
    ELSE 'costoso' -- tutti gli altri casi
  END AS fascia
FROM prodotti
WHERE id_prodotto <= 6 -- limitiamo l'output
ORDER BY id_prodotto;
```

**Output atteso:**

```text
+---------------------+--------+-----------+
| nome                | prezzo | fascia    |
+---------------------+--------+-----------+
| Notebook 15 pollici |    799 | costoso   |
| Mouse wireless      |  19.90 | economico |
| Tastiera meccanica  |  59.90 | medio     |
| Monitor 24 pollici  |    149 | costoso   |
| Introduzione a SQL  |  29.90 | medio     |
| Romanzo giallo      |  12.50 | economico |
+---------------------+--------+-----------+
6 rows in set (0.00 sec)
```

**Passo 3.** I 3 prodotti più cari con `LIMIT`.

```sql
SELECT nome, prezzo
FROM prodotti
ORDER BY prezzo DESC, nome -- decrescente; a parità di prezzo ordine alfabetico
LIMIT 3; -- solo le prime 3 righe
```

**Output atteso:**

```text
+---------------------+--------+
| nome                | prezzo |
+---------------------+--------+
| Notebook 15 pollici |    799 |
| Monitor 24 pollici  |    149 |
| Sedia ergonomica    |    129 |
+---------------------+--------+
3 rows in set (0.00 sec)
```

## Perché funziona

In PostgreSQL e SQLite `LIMIT` è identico; in SQL Server si usa `TOP`, in Oracle `FETCH FIRST n ROWS ONLY`.
