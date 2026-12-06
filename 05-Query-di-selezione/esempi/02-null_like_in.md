# Esempio 02 – NULL, LIKE e IN

**Livello:** Intermedio

## Traccia

Trova i clienti senza città, poi quelli il cui cognome inizia per «R» e vivono a Torino o Roma.

## Soluzione

**Passo 1.** I valori `NULL` si confrontano con `IS NULL`.

```sql
SELECT id_cliente, nome, cognome -- colonne richieste
FROM clienti
WHERE citta IS NULL; -- per i NULL si usa IS NULL, mai = NULL
```

**Output atteso:**

```text
+------------+--------+---------+
| id_cliente | nome   | cognome |
+------------+--------+---------+
|          5 | Giulia | Russo   |
|          9 | Chiara | Marino  |
+------------+--------+---------+
2 rows in set (0.00 sec)
```

**Passo 2.** `LIKE` con `%` e `IN` per più valori.

```sql
SELECT nome, cognome, citta
FROM clienti
WHERE cognome LIKE 'R%' -- % = qualsiasi sequenza di caratteri
  AND citta IN ('Torino', 'Roma') -- appartenenza a un insieme
ORDER BY cognome, nome;
```

**Output atteso:**

```text
+-------+---------+--------+
| nome  | cognome | citta  |
+-------+---------+--------+
| Anna  | Rossi   | Torino |
| Marco | Rossi   | Torino |
+-------+---------+--------+
2 rows in set (0.00 sec)
```

**Passo 3.** Trabocchetto: i clienti con città `NULL` sono esclusi anche da `<>`.

```sql
SELECT COUNT(*) AS con_citta_diversa_da_torino -- conteggio
FROM clienti
WHERE citta <> 'Torino'; -- le righe con citta NULL NON compaiono: NULL <> 'Torino' è UNKNOWN
```

**Output atteso:**

```text
+-----------------------------+
| con_citta_diversa_da_torino |
+-----------------------------+
|                           6 |
+-----------------------------+
1 row in set (0.00 sec)
```

## Perché funziona

Con la logica a tre valori (TRUE, FALSE, UNKNOWN) `WHERE` conserva solo le righe per cui la condizione è TRUE.
