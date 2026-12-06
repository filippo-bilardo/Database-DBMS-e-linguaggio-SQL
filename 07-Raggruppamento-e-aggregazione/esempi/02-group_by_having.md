# Esempio 02 – GROUP BY e HAVING

**Livello:** Intermedio

## Traccia

Per ogni cliente calcola numero di ordini non annullati; mostra solo chi ne ha almeno 2. Poi il numero di prodotti per categoria.

## Soluzione

**Passo 1.** `WHERE` agisce prima, `HAVING` dopo il raggruppamento.

```sql
SELECT id_cliente, COUNT(*) AS n_ordini -- ordini per cliente
FROM ordini
WHERE stato <> 'annullato' -- WHERE filtra le RIGHE prima del raggruppamento
GROUP BY id_cliente -- un gruppo per cliente
HAVING COUNT(*) >= 2 -- HAVING filtra i GRUPPI dopo l'aggregazione
ORDER BY n_ordini DESC, id_cliente;
```

**Output atteso:**

```text
+------------+----------+
| id_cliente | n_ordini |
+------------+----------+
|          1 |        3 |
|          3 |        2 |
|          4 |        2 |
|          6 |        2 |
+------------+----------+
4 rows in set (0.00 sec)
```

**Passo 2.** Con `LEFT JOIN` la categoria *Giochi* appare con 0 prodotti.

```sql
SELECT c.nome AS categoria, COUNT(p.id_prodotto) AS n_prodotti
FROM categorie c
LEFT JOIN prodotti p ON p.id_categoria = c.id_categoria -- LEFT JOIN per includere la categoria vuota
GROUP BY c.id_categoria, c.nome
ORDER BY c.id_categoria;
```

**Output atteso:**

```text
+-------------+------------+
| categoria   | n_prodotti |
+-------------+------------+
| Informatica |          6 |
| Libri       |          3 |
| Casa        |          2 |
| Sport       |          3 |
| Giochi      |          0 |
+-------------+------------+
5 rows in set (0.00 sec)
```

## Perché funziona

`COUNT(p.id_prodotto)` conta solo le righe presenti; `COUNT(*)` darebbe 1 per la categoria vuota.
