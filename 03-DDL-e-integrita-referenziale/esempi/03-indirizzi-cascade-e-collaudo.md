# Esempio 03 – Indirizzi di spedizione: CASCADE, RESTRICT e collaudo dei vincoli

**Livello:** avanzato

## Traccia

Progetta la tabella `indirizzi` (più indirizzi di spedizione per cliente) con:

- chiave primaria autogenerata;
- chiave esterna verso `clienti` con `ON DELETE CASCADE` (se il cliente viene cancellato, spariscono i suoi indirizzi);
- CAP di esattamente 5 cifre (`CHECK`), e un vincolo `UNIQUE` composto che impedisca lo stesso indirizzo due volte per lo stesso cliente.

Poi collauda: inserimenti validi, violazione di ogni vincolo e cancellazione a cascata del cliente 9 (Chiara Marino, che non ha ordini né recensioni).

## Soluzione

```sql
CREATE TABLE indirizzi (
  id_indirizzo INT AUTO_INCREMENT PRIMARY KEY,                -- chiave surrogata
  id_cliente INT NOT NULL,                                    -- proprietario dell'indirizzo
  via VARCHAR(100) NOT NULL,
  citta VARCHAR(50) NOT NULL,
  cap CHAR(5) NOT NULL,                                       -- lunghezza fissa
  CONSTRAINT chk_cap CHECK (cap REGEXP '^[0-9]{5}$'),         -- solo 5 cifre
  CONSTRAINT uq_indirizzo UNIQUE (id_cliente, via, citta),    -- stesso cliente, stesso indirizzo: no
  CONSTRAINT fk_indirizzi_clienti FOREIGN KEY (id_cliente)
    REFERENCES clienti (id_cliente)
    ON DELETE CASCADE                                         -- eliminato il cliente, via i suoi indirizzi
) ENGINE=InnoDB;

INSERT INTO indirizzi (id_cliente, via, citta, cap) VALUES
  (9,  'Via Po 10',     'Roma',   '00100'),
  (9,  'Via Dante 3',   'Roma',   '00100'),
  (11, 'Via Toledo 5',  'Napoli', '80100');

SELECT * FROM indirizzi ORDER BY id_indirizzo;
```

```text
Query OK, 0 rows affected (0.03 sec)

Query OK, 3 rows affected (0.01 sec)
Records: 3  Duplicates: 0  Warnings: 0

+--------------+------------+--------------+--------+-------+
| id_indirizzo | id_cliente | via          | citta  | cap   |
+--------------+------------+--------------+--------+-------+
|            1 |          9 | Via Po 10    | Roma   | 00100 |
|            2 |          9 | Via Dante 3  | Roma   | 00100 |
|            3 |         11 | Via Toledo 5 | Napoli | 80100 |
+--------------+------------+--------------+--------+-------+
3 rows in set (0.00 sec)
```

### Collaudo dei vincoli

```sql
INSERT INTO indirizzi (id_cliente, via, citta, cap)
VALUES (999, 'Via Roma 1', 'Roma', '00100');       -- cliente inesistente
INSERT INTO indirizzi (id_cliente, via, citta, cap)
VALUES (9, 'Via Po 10', 'Roma', '00100');          -- duplicato per lo stesso cliente
INSERT INTO indirizzi (id_cliente, via, citta, cap)
VALUES (11, 'Via Toledo 9', 'Napoli', '8010A');    -- CAP non numerico
```

```text
ERROR 1452 (23000): Cannot add or update a child row: a foreign key constraint fails (`negozio`.`indirizzi`, CONSTRAINT `fk_indirizzi_clienti` FOREIGN KEY (`id_cliente`) REFERENCES `clienti` (`id_cliente`) ON DELETE CASCADE)
ERROR 1062 (23000): Duplicate entry '9-Via Po 10-Roma' for key 'uq_indirizzo'
ERROR 3819 (HY000): Check constraint 'chk_cap' is violated.
```

(MariaDB per l'ultimo mostra `` ERROR 4025 (23000): CONSTRAINT `chk_cap` failed for `negozio`.`indirizzi` ``.)

### Cascata e RESTRICT a confronto

```sql
DELETE FROM clienti WHERE id_cliente = 9;          -- nessun ordine: l'operazione è ammessa

SELECT id_cliente, COUNT(*) AS n_indirizzi         -- indirizzi rimasti
FROM indirizzi
GROUP BY id_cliente;

DELETE FROM clienti WHERE id_cliente = 1;          -- Anna Rossi ha ordini
```

```text
Query OK, 1 row affected (0.01 sec)

+------------+-------------+
| id_cliente | n_indirizzi |
+------------+-------------+
|         11 |           1 |
+------------+-------------+
1 row in set (0.00 sec)

ERROR 1451 (23000): Cannot delete or update a parent row: a foreign key constraint fails (`negozio`.`ordini`, CONSTRAINT `ordini_ibfk_1` FOREIGN KEY (`id_cliente`) REFERENCES `clienti` (`id_cliente`))
```

## Commento

- Il cliente 9 è stato eliminato e, a cascata, i suoi **due** indirizzi. Restano gli indirizzi del cliente 11.
- Per il cliente 1 una **seconda** FK (`ordini → clienti`, senza azione, quindi `RESTRICT`) blocca la cancellazione: è sufficiente *una* FK restrittiva per impedire l'operazione, anche se un'altra FK avrebbe fatto cascata.
- `UNIQUE (id_cliente, via, citta)` è un vincolo su una **combinazione** di colonne: la stessa via è ammessa per clienti diversi.
- `REGEXP` nel `CHECK` funziona in MariaDB e MySQL 8; in PostgreSQL si userebbe `cap ~ '^[0-9]{5}$'`, in SQLite `cap GLOB '[0-9][0-9][0-9][0-9][0-9]'`.
- Per ripristinare il Negozio originale: `DROP TABLE indirizzi;` e rieseguire lo script `negozio_schema.sql` (ripristina anche il cliente 9).
