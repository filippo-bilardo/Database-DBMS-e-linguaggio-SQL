# Soluzioni – Capitolo 4: Modifica dei dati

Scenario **Biblioteca** (script in [esercizi/01-livello_base.md](../../04-Modifica-dei-dati/esercizi/01-livello_base.md)). Ogni esercizio parte dal database appena caricato. Gli output delle `SELECT` sono calcolati sui dati dello script.

---

## Livello base

### Soluzione 1.1

```sql
INSERT INTO soci (nome, cognome, email, data_iscrizione) -- id_socio e attivo omessi
VALUES ('Sofia', 'Greco', 'sofia.greco@mail.it', '2024-09-01');

SELECT id_socio, nome, cognome, attivo
FROM soci
WHERE email = 'sofia.greco@mail.it'; -- email UNIQUE: al più una riga
```

```text
Query OK, 1 row affected (0.00 sec)

+----------+-------+---------+--------+
| id_socio | nome  | cognome | attivo |
+----------+-------+---------+--------+
|        6 | Sofia | Greco   |      1 |
+----------+-------+---------+--------+
1 row in set (0.00 sec)
```

`id_socio` è `AUTO_INCREMENT` (dopo i 5 soci esistenti vale 6); `attivo` ha `DEFAULT 1`, applicato alle colonne omesse.

### Soluzione 1.2

```sql
INSERT INTO autori (nome, cognome, nazionalita) VALUES ('Primo', 'Levi', 'Italia');
SELECT LAST_INSERT_ID(); -- id generato dall'ultimo INSERT di questa connessione

INSERT INTO libri (titolo, id_autore, anno_pubblicazione, copie_disponibili, isbn)
VALUES ('Se questo è un uomo', 5, 1947, 2, '9788800000073'), -- 5 = valore letto sopra
       ('La tregua', 5, 1963, 1, '9788800000080'),
       ('Il sistema periodico', 5, 1975, 1, '9788800000097');

SELECT id_libro, titolo, anno_pubblicazione
FROM libri
WHERE id_autore = 5
ORDER BY id_libro;
```

```text
+------------------+
| LAST_INSERT_ID() |
+------------------+
|                5 |
+------------------+
1 row in set (0.00 sec)

Query OK, 3 rows affected (0.00 sec)
Records: 3  Duplicates: 0  Warnings: 0

+----------+----------------------+--------------------+
| id_libro | titolo               | anno_pubblicazione |
+----------+----------------------+--------------------+
|        7 | Se questo è un uomo  |               1947 |
|        8 | La tregua            |               1963 |
|        9 | Il sistema periodico |               1975 |
+----------+----------------------+--------------------+
3 rows in set (0.00 sec)
```

Alternativa senza leggere l'id: `(SELECT id_autore FROM autori WHERE cognome = 'Levi')` al posto del `5` (utile solo se il cognome è univoco).

### Soluzione 1.3

```sql
UPDATE libri SET copie_disponibili = 5 WHERE id_libro = 6; -- chiave primaria: una riga
UPDATE autori SET nazionalita = 'Italia' WHERE nazionalita IS NULL; -- IS NULL, non "= NULL"

SELECT id_autore, cognome, nazionalita FROM autori ORDER BY id_autore;
```

```text
+-----------+----------+-------------+
| id_autore | cognome  | nazionalita |
+-----------+----------+-------------+
|         1 | Eco      | Italia      |
|         2 | Calvino  | Italia      |
|         3 | Orwell   | Regno Unito |
|         4 | Ferrante | Italia      |
+-----------+----------+-------------+
4 rows in set (0.00 sec)
```

`NULL` significa "valore sconosciuto": il confronto `nazionalita = NULL` non è mai vero (risulta *sconosciuto*), quindi nessuna riga soddisfa la `WHERE` (`0 rows affected`). Serve l'operatore `IS NULL`.

---

## Livello intermedio

### Soluzione 2.1

```sql
CREATE TABLE prestiti_archivio LIKE prestiti; -- stessa struttura, chiavi comprese (non copia le FK)

START TRANSACTION; -- le due operazioni devono riuscire insieme

INSERT INTO prestiti_archivio -- stesse colonne, stesso ordine
SELECT * FROM prestiti
WHERE data_restituzione IS NOT NULL; -- solo i prestiti conclusi

DELETE FROM prestiti
WHERE data_restituzione IS NOT NULL; -- stessa condizione dell'INSERT

COMMIT;

SELECT * FROM prestiti_archivio ORDER BY id_prestito;
SELECT id_prestito, id_libro, id_socio FROM prestiti ORDER BY id_prestito;
```

```text
+-------------+----------+----------+---------------+-------------------+
| id_prestito | id_libro | id_socio | data_prestito | data_restituzione |
+-------------+----------+----------+---------------+-------------------+
|           1 |        1 |        1 | 2024-03-01    | 2024-03-20        |
|           3 |        3 |        2 | 2024-04-10    | 2024-04-30        |
+-------------+----------+----------+---------------+-------------------+
2 rows in set (0.00 sec)

+-------------+----------+----------+
| id_prestito | id_libro | id_socio |
+-------------+----------+----------+
|           2 |        5 |        1 |
|           4 |        5 |        3 |
|           5 |        2 |        2 |
+-------------+----------+----------+
3 rows in set (0.00 sec)
```

**Ordine e transazione.** Si copia **prima** (passo 2) e si cancella **dopo** (passo 3): se l'ordine fosse inverso, i dati andrebbero persi. La transazione garantisce che un errore a metà (ad esempio un guasto fra `INSERT` e `DELETE`) non lasci la copia senza cancellazione o, peggio, la cancellazione senza copia: in caso di problemi si esegue `ROLLBACK`. Nota: `CREATE TABLE` è DDL e va eseguito *fuori* dalla transazione (causerebbe un commit implicito).

### Soluzione 2.2

```sql
SELECT id_libro, titolo, anno_pubblicazione, copie_disponibili -- anteprima
FROM libri
WHERE anno_pubblicazione < 1960
ORDER BY id_libro;

UPDATE libri
SET copie_disponibili = copie_disponibili * 2 -- l'espressione usa il valore corrente della riga
WHERE anno_pubblicazione < 1960;
```

```text
+----------+---------------------------+--------------------+-------------------+
| id_libro | titolo                    | anno_pubblicazione | copie_disponibili |
+----------+---------------------------+--------------------+-------------------+
|        3 | Il barone rampante        |               1957 |                 2 |
|        5 | 1984                      |               1949 |                 4 |
|        6 | La fattoria degli animali |               1945 |                 0 |
+----------+---------------------------+--------------------+-------------------+
3 rows in set (0.00 sec)

Query OK, 2 rows affected (0.00 sec)
Rows matched: 3  Changed: 2  Warnings: 0
```

Dopo l'aggiornamento: libro 3 → 4 copie, libro 5 → 8, libro 6 → 0. Il libro 6 è "trovato" (*matched*) ma non "cambiato": `0 × 2 = 0`, quindi MariaDB/MySQL lo esclude dal conteggio delle righe affected (2 e non 3). Raddoppiare zero dà zero: per "riempire" servirebbe un'addizione (`copie_disponibili + 2`).

### Soluzione 2.3

```sql
SELECT id_socio, cognome, attivo -- anteprima
FROM soci
WHERE attivo = 0
  AND id_socio NOT IN (SELECT id_socio FROM prestiti) -- id_socio in prestiti è NOT NULL: nessun problema con i NULL
ORDER BY id_socio;

DELETE FROM soci
WHERE attivo = 0
  AND id_socio NOT IN (SELECT id_socio FROM prestiti);

DELETE FROM soci WHERE id_socio = 1; -- punto 3
INSERT INTO prestiti (id_libro, id_socio, data_prestito) VALUES (1, 99, '2024-09-01'); -- punto 4
```

```text
+----------+---------+--------+
| id_socio | cognome | attivo |
+----------+---------+--------+
|        4 | Fabbri  |      0 |
|        5 | Sala    |      0 |
+----------+---------+--------+
2 rows in set (0.00 sec)

Query OK, 2 rows affected (0.00 sec)

ERROR 1451 (23000): Cannot delete or update a parent row: a foreign key constraint fails (`biblioteca`.`prestiti`, CONSTRAINT `prestiti_ibfk_2` FOREIGN KEY (`id_socio`) REFERENCES `soci` (`id_socio`))

ERROR 1452 (23000): Cannot add or update a child row: a foreign key constraint fails (`biblioteca`.`prestiti`, CONSTRAINT `prestiti_ibfk_2` FOREIGN KEY (`id_socio`) REFERENCES `soci` (`id_socio`))
```

Il socio 1 ha prestiti (ruolo di *padre*): la cancellazione è rifiutata (1451). Il socio 99 non esiste: la riga *figlia* non ha un padre (1452). Alla fine restano i soci 1, 2, 3.

---

## Livello avanzato

### Soluzione 3.1

MariaDB/MySQL (conflitto sulla chiave `UNIQUE` di `isbn`):

```sql
INSERT INTO libri (titolo, id_autore, anno_pubblicazione, copie_disponibili, isbn)
VALUES ('Il nome della rosa', 1, 1980, 2, '9788800000011'), -- ISBN già presente: conflitto
       ('Palomar', 2, 1983, 2, '9788800000103') -- ISBN nuovo: inserita
ON DUPLICATE KEY UPDATE copie_disponibili = copie_disponibili + VALUES(copie_disponibili); -- somma le copie
```

```text
Query OK, 3 rows affected (0.00 sec)
Records: 2  Duplicates: 1  Warnings: 0
```

(3 = 1 riga inserita + 2 per la riga esistente aggiornata.) In MySQL ≥ 8.0.20 si preferisce l'alias: `VALUES (...), (...) AS nuovo ON DUPLICATE KEY UPDATE copie_disponibili = libri.copie_disponibili + nuovo.copie_disponibili`.

PostgreSQL (si indica la colonna del conflitto):

```sql
INSERT INTO libri (titolo, id_autore, anno_pubblicazione, copie_disponibili, isbn)
VALUES ('Il nome della rosa', 1, 1980, 2, '9788800000011'),
       ('Palomar', 2, 1983, 2, '9788800000103')
ON CONFLICT (isbn) DO UPDATE
SET copie_disponibili = libri.copie_disponibili + EXCLUDED.copie_disponibili;
```

Verifica:

```sql
SELECT id_libro, titolo, copie_disponibili, isbn
FROM libri
WHERE isbn IN ('9788800000011', '9788800000103')
ORDER BY id_libro;
```

```text
+----------+--------------------+-------------------+---------------+
| id_libro | titolo             | copie_disponibili | isbn          |
+----------+--------------------+-------------------+---------------+
|        1 | Il nome della rosa |                 5 | 9788800000011 |
|        7 | Palomar            |                 2 | 9788800000103 |
+----------+--------------------+-------------------+---------------+
2 rows in set (0.00 sec)
```

**Perché non `REPLACE`:** sostituirebbe la riga del libro 1 cancellandola e reinserendola con le **sole** copie indicate (2, non 3+2 = 5), azzerando al `DEFAULT` le colonne non indicate; inoltre la `DELETE` implicita fallirebbe (errore 1451) finché esistono prestiti che referenziano il libro (qui il libro 1 ha il prestito 1). **`INSERT IGNORE`** salterebbe il primo volume (con un avviso, senza sommare nulla) e inserirebbe solo *Palomar*: le copie del primo andrebbero perse.

### Soluzione 3.2

```sql
-- 1) prestito del libro 4 al socio 3
START TRANSACTION;
INSERT INTO prestiti (id_libro, id_socio, data_prestito) VALUES (4, 3, '2024-06-10');
UPDATE libri SET copie_disponibili = copie_disponibili - 1 WHERE id_libro = 4; -- da 1 a 0: ammesso
COMMIT;

-- 2) tentativo sul libro 6 (0 copie)
START TRANSACTION;
INSERT INTO prestiti (id_libro, id_socio, data_prestito) VALUES (6, 2, '2024-06-11'); -- riesce
UPDATE libri SET copie_disponibili = copie_disponibili - 1 WHERE id_libro = 6; -- fallisce
ROLLBACK; -- annulla anche l'INSERT, già riuscito

SELECT COUNT(*) AS n_prestiti FROM prestiti;
```

```text
ERROR 4025 (23000): CONSTRAINT `libri.copie_disponibili` failed for `biblioteca`.`libri`

+------------+
| n_prestiti |
+------------+
|          6 |
+------------+
1 row in set (0.00 sec)
```

(Il testo esatto dell'errore dipende dalla versione; in MySQL 8 è `ERROR 3819 (HY000): Check constraint 'libri_chk_1' is violated.`) Fallisce l'`UPDATE`, che porterebbe `copie_disponibili` a −1 violando il `CHECK`. Una singola istruzione fallita viene annullata da sola, **ma l'`INSERT` precedente resta in sospeso** nella transazione: va eseguito `ROLLBACK`. Dopo il rollback `prestiti` contiene 6 righe (le 5 originali + il prestito del libro 4). Se invece si chiudesse con `COMMIT`, le righe sarebbero 7: un prestito registrato senza che le copie siano state scalate, cioè dati incoerenti.

### Soluzione 3.3

| | Esito | Codice | Vincolo |
|---|---|---|---|
| a) | **errore** | `1062 (23000)` Duplicate entry '9788800000011' for key 'isbn' | `UNIQUE` su `libri.isbn` |
| b) | **errore** | `1048 (23000)` Column 'nome' cannot be null | `NOT NULL` su `soci.nome` |
| c) | **errore** | `1452 (23000)` Cannot add or update a child row... | chiave esterna `prestiti.id_libro` (il libro 42 non esiste) |
| d) | **errore** | `1451 (23000)` Cannot delete or update a parent row... | chiave esterna `libri.id_autore` (Eco ha due libri) |
| e) | **errore** | `4025` (MariaDB) / `3819` (MySQL) | `CHECK (copie_disponibili >= 0)`: da 0 a −1 |
| f) | **errore** | `1451 (23000)` | `REPLACE` esegue prima `DELETE` dell'autore 3, che ha dei libri (la FK è `RESTRICT`) |

Per la **f)**: se la FK avesse avuto `ON DELETE CASCADE`, `REPLACE` sarebbe riuscito ma avrebbe cancellato anche i libri di Orwell (e, a cascata, ciò che dipende da essi): è la ragione per cui `REPLACE` va evitato su tabelle con chiavi esterne.
