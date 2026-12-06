# Esempio 01 – Funzioni di aggregazione

**Livello:** Base

## Traccia

Calcola quanti sono i prodotti, il prezzo minimo, massimo e medio, e il valore del magazzino.

## Soluzione

**Passo 1.** Un'unica riga riassume l'intera tabella.

```sql
SELECT COUNT(*) AS n_prodotti, -- conta tutte le righe
       MIN(prezzo) AS minimo, -- valore minimo
       MAX(prezzo) AS massimo, -- valore massimo
       ROUND(AVG(prezzo), 2) AS medio, -- media arrotondata
       ROUND(SUM(prezzo * giacenza), 2) AS valore_magazzino -- somma di prodotto per scorta
FROM prodotti;
```

**Output atteso:**

```text
+------------+--------+---------+-------+------------------+
| n_prodotti | minimo | massimo | medio | valore_magazzino |
+------------+--------+---------+-------+------------------+
|         15 |   7.90 |     799 | 99.95 |         20997.50 |
+------------+--------+---------+-------+------------------+
1 row in set (0.00 sec)
```

**Passo 2.** `COUNT(*)` conta le righe, `COUNT(col)` solo i valori non `NULL`.

```sql
SELECT COUNT(*) AS righe, COUNT(citta) AS con_citta -- COUNT(colonna) ignora i NULL
FROM clienti;
```

**Output atteso:**

```text
+-------+-----------+
| righe | con_citta |
+-------+-----------+
|    12 |        10 |
+-------+-----------+
1 row in set (0.00 sec)
```

## Perché funziona

Le funzioni di aggregazione ignorano i `NULL` (tranne `COUNT(*)`).
