# Esempio 02 – Collegare `prodotti` a `fornitori` con ALTER TABLE e chiave esterna

**Livello:** intermedio

*Prerequisito: tabella `fornitori` dell'[Esempio 01](01-tabella-fornitori.md) e dati del Negozio caricati.*

## Traccia

Ogni prodotto può avere un fornitore. Modifica la tabella `prodotti` aggiungendo la colonna `id_fornitore` (facoltativa) con una chiave esterna verso `fornitori`: se un fornitore viene eliminato, i suoi prodotti devono restare nel catalogo con fornitore `NULL`. Assegna i fornitori (1 = prodotti di Informatica, 2 = Libri, 3 = Sport), conta i prodotti per fornitore ed elimina il fornitore 1 per verificare l'azione referenziale.

## Soluzione

```sql
ALTER TABLE prodotti
  ADD COLUMN id_fornitore INT NULL;                   -- nuova colonna: i prodotti esistenti avranno NULL

ALTER TABLE prodotti
  ADD CONSTRAINT fk_prodotti_fornitori                -- nome esplicito del vincolo
  FOREIGN KEY (id_fornitore)                          -- colonna figlia
  REFERENCES fornitori (id_fornitore)                 -- colonna padre (chiave primaria)
  ON DELETE SET NULL                                  -- se il fornitore sparisce: NULL
  ON UPDATE CASCADE;                                  -- se cambia il suo id: si aggiorna

UPDATE prodotti SET id_fornitore = 1 WHERE id_categoria = 1;  -- Informatica
UPDATE prodotti SET id_fornitore = 2 WHERE id_categoria = 2;  -- Libri
UPDATE prodotti SET id_fornitore = 3 WHERE id_categoria = 4;  -- Sport

SELECT id_fornitore, COUNT(*) AS n_prodotti           -- conteggio per fornitore
FROM prodotti
GROUP BY id_fornitore
ORDER BY id_fornitore;
```

**Output atteso** (i prodotti di Casa e il Poster non hanno fornitore: gruppo `NULL`, che `ORDER BY` pone per primo)

```text
+--------------+------------+
| id_fornitore | n_prodotti |
+--------------+------------+
|         NULL |          3 |
|            1 |          6 |
|            2 |          3 |
|            3 |          3 |
+--------------+------------+
4 rows in set (0.00 sec)
```

Verifichiamo l'azione `SET NULL`:

```sql
DELETE FROM fornitori WHERE id_fornitore = 1;         -- elimina TecnoForniture Srl

SELECT COUNT(*) AS senza_fornitore                    -- prodotti ora senza fornitore
FROM prodotti
WHERE id_fornitore IS NULL;
```

```text
Query OK, 1 row affected (0.01 sec)

+-----------------+
| senza_fornitore |
+-----------------+
|               9 |
+-----------------+
1 row in set (0.00 sec)
```

I 6 prodotti informatici (Notebook, Mouse, Tastiera, Monitor, Cavo USB-C, Cuffie) sono rimasti nel catalogo e si sommano ai 3 che già non avevano fornitore: 3 + 6 = 9.

## Commento

- Si aggiunge prima la colonna e poi il vincolo: due `ALTER` separati rendono più chiaro cosa fallisce in caso di errore (un tipo diverso da `INT`, ad esempio `BIGINT`, darebbe in MariaDB `` ERROR 1005 (HY000): Can't create table `negozio`.`prodotti` (errno: 150 "Foreign key constraint is incorrectly formed") ``, in MySQL 8 `ERROR 3780`).
- Il vincolo ha un **nome** scelto da noi: potremo rimuoverlo con `ALTER TABLE prodotti DROP FOREIGN KEY fk_prodotti_fornitori;`.
- Con l'azione di default (`RESTRICT`) il `DELETE` avrebbe dato `ERROR 1451 (23000): Cannot delete or update a parent row`.
- Per tornare allo schema originale: `ALTER TABLE prodotti DROP FOREIGN KEY fk_prodotti_fornitori, DROP COLUMN id_fornitore;`.
