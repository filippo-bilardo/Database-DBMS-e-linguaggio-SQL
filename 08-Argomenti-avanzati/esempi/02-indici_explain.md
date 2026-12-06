# Esempio 02 – Indici e piano di esecuzione

**Livello:** Intermedio

## Traccia

Verifica come l'indice su `ordini(id_cliente)` cambia il piano di esecuzione.

## Soluzione

**Passo 1.** Senza indice: scansione completa (`type = ALL`).

```sql
EXPLAIN SELECT * FROM ordini WHERE data_ordine = '2024-05-02'; -- nessun indice su data_ordine
```

**Output atteso:**

```text
+------+-------------+--------+------+---------------+------+---------+------+------+-------------+
| id   | select_type | table  | type | possible_keys | key  | key_len | ref  | rows | Extra       |
+------+-------------+--------+------+---------------+------+---------+------+------+-------------+
|    1 | SIMPLE      | ordini | ALL  | NULL          | NULL | NULL    | NULL |   15 | Using where |
+------+-------------+--------+------+---------------+------+---------+------+------+-------------+
1 row in set (0.00 sec)
```

**Passo 2.** Creiamo l'indice.

```sql
CREATE INDEX idx_ordini_data ON ordini (data_ordine); -- crea l'indice B-tree
```

**Output atteso:**

```text
Query OK, 0 rows affected (0.01 sec)
Records: 0  Duplicates: 0  Warnings: 0
```

**Passo 3.** Con l'indice: accesso diretto (`type = ref`, 1 riga esaminata).

```sql
EXPLAIN SELECT * FROM ordini WHERE data_ordine = '2024-05-02'; -- stessa query
```

**Output atteso:**

```text
+------+-------------+--------+------+----------------+----------------+---------+-------+------+-------+
| id   | select_type | table  | type | possible_keys  | key            | key_len | ref   | rows | Extra |
+------+-------------+--------+------+----------------+----------------+---------+-------+------+-------+
|    1 | SIMPLE      | ordini | ref  | idx_ordini_data| idx_ordini_data| 3       | const |    1 |       |
+------+-------------+--------+------+----------------+----------------+---------+-------+------+-------+
1 row in set (0.00 sec)
```

## Perché funziona

Su 15 righe la differenza è irrilevante, ma su milioni di righe passa da una lettura completa a pochi accessi. L'output di `EXPLAIN` varia con versione e statistiche: l'importante è leggere `type`, `key` e `rows`.
