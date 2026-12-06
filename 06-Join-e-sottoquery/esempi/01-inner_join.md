# Esempio 01 – INNER JOIN tra ordini e clienti

**Livello:** Base

## Traccia

Elenca per ogni ordine il numero, la data e il nome completo del cliente.

## Soluzione

**Passo 1.** La `JOIN` collega ogni ordine al suo cliente.

```sql
SELECT o.id_ordine, o.data_ordine, c.nome, c.cognome -- colonne qualificate con l'alias di tabella
FROM ordini AS o -- tabella di sinistra
INNER JOIN clienti AS c ON c.id_cliente = o.id_cliente -- condizione di collegamento chiave esterna = chiave primaria
WHERE o.id_ordine <= 6 -- primi sei ordini per brevità
ORDER BY o.id_ordine;
```

**Output atteso:**

```text
+-----------+-------------+-------+---------+
| id_ordine | data_ordine | nome  | cognome |
+-----------+-------------+-------+---------+
|         1 | 2024-01-10  | Anna  | Rossi   |
|         2 | 2024-02-14  | Anna  | Rossi   |
|         3 | 2024-02-20  | Marco | Bianchi |
|         4 | 2024-03-03  | Luca  | Verdi   |
|         5 | 2024-03-15  | Sara  | Neri    |
|         6 | 2024-03-28  | Marco | Bianchi |
+-----------+-------------+-------+---------+
6 rows in set (0.00 sec)
```

## Perché funziona

`INNER JOIN` restituisce solo le coppie che soddisfano la condizione `ON`.
