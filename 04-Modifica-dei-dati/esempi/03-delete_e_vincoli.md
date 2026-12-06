# Esempio 03 – Cancellare righe rispettando i vincoli

**Livello:** Avanzato

## Traccia

Elimina gli ordini annullati. Poi spiega perché la cancellazione di un cliente con ordini verrebbe rifiutata da MariaDB/MySQL.

## Soluzione

**Passo 1.** Prima di cancellare, verifichiamo con una `SELECT` quali righe saranno coinvolte.

```sql
SELECT id_ordine, id_cliente, stato -- anteprima delle righe che stiamo per cancellare
FROM ordini
WHERE stato = 'annullato';
```

**Output atteso:**

```text
+-----------+------------+-----------+
| id_ordine | id_cliente | stato     |
+-----------+------------+-----------+
|         6 |          2 | annullato |
+-----------+------------+-----------+
1 row in set (0.00 sec)
```

**Passo 2.** Eliminiamo prima il dettaglio e poi l'ordine. Con `ON DELETE CASCADE` basterebbe il secondo `DELETE`; qui lo schema lo prevede, ma il doppio passaggio funziona sempre.

```sql
DELETE FROM dettaglio_ordini -- prima le righe figlie (se non ci fosse ON DELETE CASCADE)
WHERE id_ordine IN (SELECT id_ordine FROM ordini WHERE stato = 'annullato'); -- ordini da eliminare
DELETE FROM ordini -- poi le righe padre
WHERE stato = 'annullato';
```

**Output atteso:**

```text
Query OK, 2 rows affected (0.00 sec)
```

**Passo 3.** Verifica finale: non esiste più alcun ordine annullato.

```sql
SELECT stato, COUNT(*) AS n_ordini -- conteggio per stato
FROM ordini
GROUP BY stato
ORDER BY stato;
```

**Output atteso:**

```text
+----------------+----------+
| stato          | n_ordini |
+----------------+----------+
| consegnato     |        8 |
| in_lavorazione |        3 |
| spedito        |        3 |
+----------------+----------+
3 rows in set (0.00 sec)
```

**Passo 4.** Tentativo di cancellare un cliente referenziato (il vincolo `FOREIGN KEY` non ha `ON DELETE`, quindi è `RESTRICT`).

```sql
DELETE FROM clienti WHERE id_cliente = 1; -- Anna Rossi ha ordini collegati
```

**Output atteso:**

```text
ERROR 1451 (23000): Cannot delete or update a parent row: a foreign key constraint fails
(`negozio`.`ordini`, CONSTRAINT `ordini_ibfk_1` FOREIGN KEY (`id_cliente`) REFERENCES `clienti` (`id_cliente`))
```

## Perché funziona

L'integrità referenziale impedisce di lasciare ordini «orfani». Le alternative sono cancellare prima i figli, usare `ON DELETE CASCADE` oppure una cancellazione logica (colonna `attivo`).
