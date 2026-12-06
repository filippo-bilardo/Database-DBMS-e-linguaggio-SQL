# Esempio 01 – Creare la tabella `fornitori` con i vincoli base

**Livello:** base

## Traccia

Il Negozio online vuole registrare i propri **fornitori**. Ogni fornitore ha un codice numerico generato automaticamente, una ragione sociale obbligatoria, un'email facoltativa ma, se presente, non duplicabile, e una nazione che per default è `'Italia'`. Crea la tabella nel database `negozio`, ispezionala e verifica che i vincoli funzionino.

## Soluzione

```sql
USE negozio;                                          -- lavoriamo nel database del Negozio

CREATE TABLE fornitori (
  id_fornitore INT AUTO_INCREMENT PRIMARY KEY,        -- chiave primaria generata dal DBMS
  ragione_sociale VARCHAR(100) NOT NULL,              -- obbligatoria
  email VARCHAR(100) NULL UNIQUE,                     -- facoltativa; se presente, unica
  nazione VARCHAR(50) NOT NULL DEFAULT 'Italia'       -- se omessa vale 'Italia'
) ENGINE=InnoDB;                                      -- motore transazionale

INSERT INTO fornitori (ragione_sociale, email) VALUES
  ('TecnoForniture Srl', 'info@tecnoforniture.it');    -- nazione = default
INSERT INTO fornitori (ragione_sociale, email, nazione) VALUES
  ('Libri&Co', 'ordini@libriandco.it', 'Francia');     -- nazione esplicita
INSERT INTO fornitori (ragione_sociale) VALUES
  ('Sport Point');                                     -- email NULL, nazione default

SELECT * FROM fornitori ORDER BY id_fornitore;        -- controllo del contenuto
DESCRIBE fornitori;                                   -- controllo della struttura
```

**Output atteso**

```text
Query OK, 0 rows affected (0.02 sec)

Query OK, 1 row affected (0.01 sec)
Query OK, 1 row affected (0.00 sec)
Query OK, 1 row affected (0.00 sec)

+--------------+--------------------+------------------------+---------+
| id_fornitore | ragione_sociale    | email                  | nazione |
+--------------+--------------------+------------------------+---------+
|            1 | TecnoForniture Srl | info@tecnoforniture.it | Italia  |
|            2 | Libri&Co           | ordini@libriandco.it   | Francia |
|            3 | Sport Point        | NULL                   | Italia  |
+--------------+--------------------+------------------------+---------+
3 rows in set (0.00 sec)

+-----------------+--------------+------+-----+---------+----------------+
| Field           | Type         | Null | Key | Default | Extra          |
+-----------------+--------------+------+-----+---------+----------------+
| id_fornitore    | int(11)      | NO   | PRI | NULL    | auto_increment |
| ragione_sociale | varchar(100) | NO   |     | NULL    |                |
| email           | varchar(100) | YES  | UNI | NULL    |                |
| nazione         | varchar(50)  | NO   |     | Italia  |                |
+-----------------+--------------+------+-----+---------+----------------+
4 rows in set (0.00 sec)
```

## Verifica dei vincoli

```sql
INSERT INTO fornitori (ragione_sociale, email)
VALUES ('Doppione', 'info@tecnoforniture.it');         -- email già usata
INSERT INTO fornitori (email) VALUES ('x@y.it');       -- manca la ragione sociale
```

```text
ERROR 1062 (23000): Duplicate entry 'info@tecnoforniture.it' for key 'email'
ERROR 1364 (HY000): Field 'ragione_sociale' doesn't have a default value
```

## Commento

- `Sport Point` ha email `NULL`: `UNIQUE` ammette `NULL`, quindi si possono avere più fornitori senza email.
- `Key = UNI` in `DESCRIBE` indica il vincolo `UNIQUE`; `Default = Italia` mostra il valore predefinito.
- Un `INSERT` fallito non aggiunge righe, ma in InnoDB può comunque far avanzare il contatore `AUTO_INCREMENT` (accade con il duplicato 1062): il prossimo id valido potrebbe essere 5 invece di 4. Gli id non sono garantiti consecutivi.
