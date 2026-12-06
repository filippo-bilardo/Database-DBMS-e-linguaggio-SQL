# Esempio 03 – Join a quattro tabelle e sottoquery

**Livello:** Avanzato

## Traccia

Mostra le righe dell'ordine 8 con nome cliente e prodotto, poi i prodotti che costano più della media.

## Soluzione

**Passo 1.** Join a catena su quattro tabelle.

```sql
SELECT o.id_ordine, c.cognome, p.nome AS prodotto, d.quantita, d.prezzo_unitario
FROM ordini o
JOIN clienti c ON c.id_cliente = o.id_cliente -- ordine → cliente
JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine -- ordine → righe
JOIN prodotti p ON p.id_prodotto = d.id_prodotto -- riga → prodotto
WHERE o.id_ordine = 8
ORDER BY p.nome;
```

**Output atteso:**

```text
+-----------+---------+---------------------+----------+-----------------+
| id_ordine | cognome | prodotto            | quantita | prezzo_unitario |
+-----------+---------+---------------------+----------+-----------------+
|         8 | Ferrari | Cuffie bluetooth    |        1 |           49.90 |
|         8 | Ferrari | Notebook 15 pollici |        1 |             799 |
|         8 | Ferrari | Tastiera meccanica  |        1 |           59.90 |
+-----------+---------+---------------------+----------+-----------------+
3 rows in set (0.00 sec)
```

**Passo 2.** Sottoquery scalare per confrontare ogni prezzo con la media (circa 99,95).

```sql
SELECT nome, prezzo
FROM prodotti
WHERE prezzo > (SELECT AVG(prezzo) FROM prodotti) -- sottoquery scalare: restituisce un solo valore
ORDER BY prezzo DESC;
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

**Passo 3.** Clienti che hanno acquistato le cuffie bluetooth (prodotto 14).

```sql
SELECT c.nome, c.cognome
FROM clienti c
WHERE c.id_cliente IN ( -- sottoquery a lista
  SELECT o.id_cliente
  FROM ordini o
  JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine
  WHERE d.id_prodotto = 14 -- hanno comprato le cuffie
)
ORDER BY c.cognome;
```

**Output atteso:**

```text
+--------+---------+
| nome   | cognome |
+--------+---------+
| Marco  | Bianchi |
| Paolo  | Ferrari |
| Franco | Greco   |
+--------+---------+
3 rows in set (0.00 sec)
```

## Perché funziona

Le join sono in genere più leggibili quando servono colonne di più tabelle; le sottoquery quando serve solo un filtro.
