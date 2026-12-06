# Esempio 01 – Creare e usare una vista

**Livello:** Base

## Traccia

Crea la vista `v_totale_ordini` con il totale di ogni ordine e interrogala.

## Soluzione

**Passo 1.** Definizione della vista (non memorizza dati).

```sql
CREATE VIEW v_totale_ordini AS -- una vista è una SELECT con nome
SELECT o.id_ordine, o.id_cliente, o.stato,
       SUM(d.quantita * d.prezzo_unitario) AS totale -- totale ordine
FROM ordini o
JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine
GROUP BY o.id_ordine, o.id_cliente, o.stato;
```

**Output atteso:**

```text
Query OK, 0 rows affected (0.00 sec)
```

**Passo 2.** Interrogazione della vista.

```sql
SELECT * FROM v_totale_ordini -- la vista si usa come una tabella
WHERE totale > 200 -- ordini sopra 200 euro
ORDER BY totale DESC;
```

**Output atteso:**

```text
+-----------+------------+------------+--------+
| id_ordine | id_cliente | stato      | totale |
+-----------+------------+------------+--------+
|         8 |          6 | spedito    | 908.80 |
|         1 |          1 | consegnato | 838.80 |
+-----------+------------+------------+--------+
2 rows in set (0.00 sec)
```

## Perché funziona

Le viste semplificano query ricorrenti e possono nascondere colonne riservate.
