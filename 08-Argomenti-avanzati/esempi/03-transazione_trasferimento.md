# Esempio 03 – Transazione con COMMIT e ROLLBACK

**Livello:** Avanzato

## Traccia

Registra una vendita (riga d'ordine + scarico del magazzino) in modo atomico; poi annulla un'operazione sbagliata con `ROLLBACK`.

## Soluzione

**Passo 1.** Apriamo la transazione.

```sql
START TRANSACTION; -- inizio transazione: da qui le modifiche non sono definitive
```

**Output atteso:**

```text
Query OK, 0 rows affected (0.00 sec)
```

**Passo 2.** Le due modifiche devono riuscire entrambe o nessuna.

```sql
INSERT INTO dettaglio_ordini (id_ordine, id_prodotto, quantita, prezzo_unitario)
VALUES (9, 2, 1, 19.90); -- aggiunge un mouse all'ordine 9
UPDATE prodotti SET giacenza = giacenza - 1 WHERE id_prodotto = 2; -- scarica il magazzino
```

**Output atteso:**

```text
Query OK, 1 row affected (0.00 sec)

Query OK, 1 row affected (0.00 sec)
Rows matched: 1  Changed: 1  Warnings: 0
```

**Passo 3.** Confermiamo.

```sql
COMMIT; -- rende definitive le modifiche
```

**Output atteso:**

```text
Query OK, 0 rows affected (0.00 sec)
```

**Passo 4.** Un errore di battitura è annullabile finché non si fa `COMMIT`.

```sql
START TRANSACTION;
DELETE FROM prodotti WHERE id_categoria = 1; -- errore: cancellazione troppo estesa!
ROLLBACK; -- annulla tutto: il database torna allo stato del COMMIT
```

**Output atteso:**

```text
Query OK, 0 rows affected (0.00 sec)

ERROR 1451 (23000): Cannot delete or update a parent row: a foreign key constraint fails

Query OK, 0 rows affected (0.00 sec)
```

## Perché funziona

La transazione garantisce **A**tomicità e **C**onsistenza (ACID). Con `ROLLBACK` nessuna delle modifiche successive a `START TRANSACTION` resta visibile.
