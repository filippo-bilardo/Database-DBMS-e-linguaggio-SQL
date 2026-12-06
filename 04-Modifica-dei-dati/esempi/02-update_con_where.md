# Esempio 02 – Aggiornare i prezzi di una categoria

**Livello:** Intermedio

## Traccia

Applica uno sconto del 10% a tutti i prodotti della categoria *Sport* (id 4) e mostra i nuovi prezzi.

## Soluzione

**Passo 1.** Lo `UPDATE` coinvolge i tre prodotti sportivi.

```sql
UPDATE prodotti -- tabella da modificare
SET prezzo = ROUND(prezzo * 0.90, 2) -- nuovo prezzo = vecchio prezzo meno il 10%, con 2 decimali
WHERE id_categoria = 4; -- SENZA WHERE verrebbero modificati TUTTI i prodotti!
```

**Output atteso:**

```text
Query OK, 3 rows affected (0.00 sec)
```

**Passo 2.** Controlliamo il risultato: 19.90→17.91, 89.00→80.10, 64.50→58.05.

```sql
SELECT id_prodotto, nome, prezzo -- colonne da mostrare
FROM prodotti -- tabella
WHERE id_categoria = 4 -- solo categoria Sport
ORDER BY id_prodotto; -- ordine stabile
```

**Output atteso:**

```text
+-------------+---------------------+--------+
| id_prodotto | nome                | prezzo |
+-------------+---------------------+--------+
|          10 | Pallone da calcio   |  17.91 |
|          11 | Racchetta da tennis |  80.10 |
|          12 | Zaino da trekking   |  58.05 |
+-------------+---------------------+--------+
3 rows in set (0.00 sec)
```

## Perché funziona

Prima di un `UPDATE` o `DELETE` conviene eseguire una `SELECT` con la stessa `WHERE` per vedere quali righe verranno coinvolte.
