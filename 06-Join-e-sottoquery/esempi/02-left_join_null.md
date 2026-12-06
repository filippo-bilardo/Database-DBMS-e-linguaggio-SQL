# Esempio 02 – LEFT JOIN: clienti senza ordini

**Livello:** Intermedio

## Traccia

Trova i clienti che non hanno mai effettuato un ordine.

## Soluzione

**Passo 1.** Anti-join con `LEFT JOIN ... IS NULL`.

```sql
SELECT c.id_cliente, c.nome, c.cognome
FROM clienti AS c
LEFT JOIN ordini AS o ON o.id_cliente = c.id_cliente -- mantiene TUTTI i clienti, anche senza ordini
WHERE o.id_ordine IS NULL -- le righe senza corrispondenza hanno NULL sulle colonne di o
ORDER BY c.id_cliente;
```

**Output atteso:**

```text
+------------+--------+---------+
| id_cliente | nome   | cognome |
+------------+--------+---------+
|          9 | Chiara | Marino  |
|         11 | Anna   | Bruno   |
|         12 | Marco  | Rossi   |
+------------+--------+---------+
3 rows in set (0.00 sec)
```

**Passo 2.** Stesso risultato con `NOT EXISTS`. Evitiamo `NOT IN` quando la sottoquery può restituire `NULL`.

```sql
SELECT id_cliente, nome, cognome
FROM clienti
WHERE NOT EXISTS ( -- alternativa: sottoquery correlata
  SELECT 1 FROM ordini o WHERE o.id_cliente = clienti.id_cliente
)
ORDER BY id_cliente;
```

**Output atteso:**

```text
+------------+--------+---------+
| id_cliente | nome   | cognome |
+------------+--------+---------+
|          9 | Chiara | Marino  |
|         11 | Anna   | Bruno   |
|         12 | Marco  | Rossi   |
+------------+--------+---------+
3 rows in set (0.00 sec)
```

## Perché funziona

`LEFT JOIN … IS NULL` e `NOT EXISTS` sono di norma equivalenti e ben ottimizzati; `NOT IN` dà risultati vuoti se la sottoquery contiene `NULL`.
