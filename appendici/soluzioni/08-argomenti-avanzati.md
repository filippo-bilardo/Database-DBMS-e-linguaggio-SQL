# Soluzioni – Capitolo 8: Argomenti avanzati

Scenario **Biblioteca** (script in [esercizi/01-livello-base.md](../../08-Argomenti-avanzati/esercizi/01-livello-base.md)). Ogni soluzione parte dallo stato iniziale dei dati, salvo dove indicato. Gli output di `SELECT` sono calcolati sui dati dello script; gli output di `EXPLAIN` e dei comandi amministrativi sono quelli attesi in un tipico MariaDB/MySQL.

---

## Livello base

### Esercizio 1

```sql
CREATE VIEW v_libri_disponibili AS
SELECT l.titolo, a.cognome AS autore, l.copie_disponibili
FROM libri l
JOIN autori a ON a.id_autore = l.id_autore
WHERE l.copie_disponibili > 0;         -- esclude "La fattoria degli animali" (0 copie)

SELECT * FROM v_libri_disponibili ORDER BY titolo;
```

```text
+---------------------------------------+---------+-------------------+
| titolo                                | autore  | copie_disponibili |
+---------------------------------------+---------+-------------------+
| 1984                                  | Orwell  |                 4 |
| Il barone rampante                    | Calvino |                 2 |
| Il nome della rosa                    | Eco     |                 3 |
| Il pendolo di Foucault                | Eco     |                 1 |
| Orgoglio e pregiudizio                | Austen  |                 3 |
| Se una notte d'inverno un viaggiatore | Calvino |                 2 |
+---------------------------------------+---------+-------------------+
6 rows in set (0.00 sec)
```

### Esercizio 2

```sql
CREATE VIEW v_soci_pubblica AS
SELECT id_socio, nome, cognome, citta FROM soci;     -- email e data_iscrizione omesse

SELECT * FROM v_soci_pubblica WHERE citta = 'Torino' ORDER BY id_socio;
```

```text
+----------+---------+---------+--------+
| id_socio | nome    | cognome | citta  |
+----------+---------+---------+--------+
|        1 | Giorgia | Marchi  | Torino |
|        4 | Luca    | Serra   | Torino |
+----------+---------+---------+--------+
2 rows in set (0.00 sec)
```

Una vista non duplica i dati: è sempre allineata alla tabella `soci` (una copia andrebbe sincronizzata a mano e rischia di diventare obsoleta) e permette di concedere i permessi sulla sola vista, nascondendo le colonne riservate.

### Esercizio 3

```sql
START TRANSACTION;
INSERT INTO prestiti (id_libro, id_socio, data_prestito)
VALUES (6, 3, '2024-10-10');                                  -- data_restituzione resta NULL
UPDATE libri SET copie_disponibili = copie_disponibili - 1
WHERE id_libro = 6;                                           -- da 3 a 2
COMMIT;
```

```text
Query OK, 0 rows affected (0.00 sec)

Query OK, 1 row affected (0.00 sec)

Query OK, 1 row affected (0.00 sec)
Rows matched: 1  Changed: 1  Warnings: 0

Query OK, 0 rows affected (0.00 sec)
```

Entrano in gioco **atomicità** (le due modifiche insieme o nessuna), **consistenza** (`copie_disponibili` coerente con i prestiti aperti e `CHECK >= 0`) e **durabilità** dopo il `COMMIT`. In autocommit il `INSERT` sarebbe già definitivo: un errore o un crash prima dell'`UPDATE` lascerebbe un prestito senza lo scarico della copia.

### Esercizio 4

```sql
START TRANSACTION;
UPDATE libri SET copie_disponibili = 0;   -- errore: manca il WHERE (7 righe modificate)
ROLLBACK;                                 -- annulla: tutte le righe tornano ai valori precedenti
```

Con l'autocommit attivo (e senza `START TRANSACTION`) l'`UPDATE` sarebbe stato confermato immediatamente e non annullabile: si sarebbe dovuto ripristinare da un backup. Per questo si fa `START TRANSACTION` prima di operazioni rischiose e si controlla il numero di righe modificate prima del `COMMIT`.

---

## Livello intermedio

### Esercizio 5

```sql
START TRANSACTION;

INSERT INTO prestiti (id_libro, id_socio, data_prestito) VALUES (3, 4, '2024-10-12');
UPDATE libri SET copie_disponibili = copie_disponibili - 1 WHERE id_libro = 3;  -- 3 → 2
SAVEPOINT dopo_primo_prestito;                  -- punto di ritorno

INSERT INTO prestiti (id_libro, id_socio, data_prestito) VALUES (7, 4, '2024-10-12');
UPDATE libri SET copie_disponibili = copie_disponibili - 1 WHERE id_libro = 7;  -- 1 → 0

ROLLBACK TO SAVEPOINT dopo_primo_prestito;      -- annulla solo il secondo prestito
COMMIT;                                         -- conferma il primo

SELECT id_libro, titolo, copie_disponibili FROM libri WHERE id_libro IN (3, 7) ORDER BY id_libro;
```

```text
+----------+------------------------+-------------------+
| id_libro | titolo                 | copie_disponibili |
+----------+------------------------+-------------------+
|        3 | Il nome della rosa     |                 2 |
|        7 | Il pendolo di Foucault |                 1 |
+----------+------------------------+-------------------+
2 rows in set (0.00 sec)
```

### Esercizio 6

InnoDB crea già: `PRIMARY` su tutte le tabelle, `UNIQUE` su `soci.email`, un indice su ogni chiave esterna (`prestiti.id_libro`, `prestiti.id_socio`, `libri.id_autore`).

| Query | Indice | `type` prima → dopo |
|---|---|---|
| 1 `id_socio = 2` | **già presente** (chiave esterna) | `ref` (nessuna modifica necessaria) |
| 2 `id_socio = 2 AND data_restituzione IS NULL` | l'indice su `id_socio` basta per restringere; composto `(id_socio, data_restituzione)` solo se ogni socio avesse moltissimi prestiti. `IS NULL` è indicizzabile. | `ref` → `ref` con `key_len` maggiore |
| 3 `anno BETWEEN 1940 AND 1960` | `CREATE INDEX idx_libri_anno ON libri (anno)`; il predicato è un intervallo | `ALL` → `range` (su 7 righe l'ottimizzatore può comunque preferire `ALL`: 3 libri su 7 non sono selettivi) |
| 4 `email = '...'` | **già presente** (`UNIQUE`) | `const` |

### Esercizio 7

Le funzioni applicate alla colonna impediscono la ricerca ordinata nel B-tree (condizione non sargable).

```sql
-- 1: intervallo semiaperto sulla colonna "nuda" (6 prestiti: ids 1–6)
WHERE data_prestito >= '2024-09-01' AND data_prestito < '2024-10-01'

-- 2: DATEDIFF(x, d) > 30  <=>  d < x - 30 giorni  (4 prestiti: ids 1–4)
WHERE data_prestito < DATE_SUB('2024-10-15', INTERVAL 30 DAY)   -- cioè < '2024-09-15'
```

3: `LIKE '%rosa'` ha un jolly **iniziale**, quindi non c'è un prefisso da cercare nell'indice ordinato: non è riscrivibile in modo sargable. Alternative: un indice `FULLTEXT` con `MATCH ... AGAINST`, oppure memorizzare una colonna con il titolo rovesciato (`REVERSE`) e cercare `LIKE 'asor%'` su quella.

### Esercizio 8

```sql
CREATE USER 'bibliotecario'@'localhost' IDENTIFIED BY 'Pwd!Lunga-e-Casuale-7';

GRANT SELECT ON biblioteca.libri             TO 'bibliotecario'@'localhost';
GRANT SELECT ON biblioteca.autori            TO 'bibliotecario'@'localhost';
GRANT SELECT ON biblioteca.v_soci_pubblica   TO 'bibliotecario'@'localhost';  -- niente email
GRANT SELECT, INSERT ON biblioteca.prestiti  TO 'bibliotecario'@'localhost';
GRANT UPDATE (data_restituzione) ON biblioteca.prestiti TO 'bibliotecario'@'localhost';
-- nessun DELETE concesso
```

(Serve `SELECT` su `prestiti` perché `UPDATE ... WHERE id_prestito = ...` deve leggere la colonna del filtro.) Un `SHOW GRANTS` mostra a grandi linee:

```text
GRANT USAGE ON *.* TO `bibliotecario`@`localhost`
GRANT SELECT ON `biblioteca`.`libri` TO `bibliotecario`@`localhost`
GRANT SELECT ON `biblioteca`.`autori` TO `bibliotecario`@`localhost`
GRANT SELECT ON `biblioteca`.`v_soci_pubblica` TO `bibliotecario`@`localhost`
GRANT SELECT, INSERT, UPDATE (`data_restituzione`) ON `biblioteca`.`prestiti` TO `bibliotecario`@`localhost`
```

```sql
REVOKE INSERT ON biblioteca.prestiti FROM 'bibliotecario'@'localhost';
```

---

## Livello avanzato

### Esercizio 9

```sql
DELIMITER //
CREATE PROCEDURE registra_prestito(IN p_libro INT, IN p_socio INT, IN p_data DATE)
BEGIN
    DECLARE v_disp INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;                                    -- ripropone l'errore al chiamante
    END;

    START TRANSACTION;
    SELECT copie_disponibili INTO v_disp
    FROM libri WHERE id_libro = p_libro FOR UPDATE;  -- blocca la riga del libro

    IF v_disp IS NULL OR v_disp < 1 THEN             -- libro inesistente o esaurito
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nessuna copia disponibile';
    END IF;

    INSERT INTO prestiti (id_libro, id_socio, data_prestito) VALUES (p_libro, p_socio, p_data);
    UPDATE libri SET copie_disponibili = copie_disponibili - 1 WHERE id_libro = p_libro;
    COMMIT;
END //
DELIMITER ;

CALL registra_prestito(4, 1, '2024-10-12');   -- 1984: da 4 a 3 copie
CALL registra_prestito(5, 1, '2024-10-12');   -- La fattoria degli animali: 0 copie
```

```text
Query OK, 0 rows affected (0.01 sec)

ERROR 1644 (45000): Nessuna copia disponibile
```

### Esercizio 10

a)

```sql
DELIMITER //
CREATE FUNCTION giorni_di_prestito(p_id_prestito INT) RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_giorni INT;
    SELECT DATEDIFF(COALESCE(data_restituzione, '2024-10-15'), data_prestito)  -- aperto → data fissa
    INTO v_giorni FROM prestiti WHERE id_prestito = p_id_prestito;
    RETURN v_giorni;
END //
DELIMITER ;

SELECT id_prestito, giorni_di_prestito(id_prestito) AS giorni
FROM prestiti WHERE id_prestito IN (2, 3) ORDER BY id_prestito;
```

```text
+-------------+--------+
| id_prestito | giorni |
+-------------+--------+
|           2 |     40 |
|           3 |     21 |
+-------------+--------+
2 rows in set (0.00 sec)
```

(Prestito 2: dal 05/09 al 15/10 = 40 giorni, ancora aperto; prestito 3: dal 10/09 al 01/10 = 21 giorni.)

b)

```sql
DELIMITER //
CREATE TRIGGER trg_restituzione
AFTER UPDATE ON prestiti
FOR EACH ROW
BEGIN
    IF OLD.data_restituzione IS NULL AND NEW.data_restituzione IS NOT NULL THEN
        UPDATE libri SET copie_disponibili = copie_disponibili + 1
        WHERE id_libro = NEW.id_libro;               -- la copia torna disponibile
    END IF;
END //
DELIMITER ;

UPDATE prestiti SET data_restituzione = '2024-10-14' WHERE id_prestito = 2;
SELECT id_libro, copie_disponibili FROM libri WHERE id_libro = 3;
```

```text
+----------+-------------------+
| id_libro | copie_disponibili |
+----------+-------------------+
|        3 |                 4 |
+----------+-------------------+
1 row in set (0.00 sec)
```

(Il prestito 2 riguarda il libro 3, che passa da 3 a 4 copie.)

c) **Vantaggi**: la regola è applicata sempre, qualunque applicazione modifichi i dati; non si può dimenticare l'aggiornamento. **Svantaggi**: logica nascosta e difficile da testare e versionare; se l'applicazione aggiorna già `copie_disponibili` a mano si ottiene un conteggio doppio; il trigger non gestisce da solo la riapertura di un prestito (`NEW` torna `NULL`) né l'inserimento. In alternativa si può eliminare la colonna ridondante `copie_disponibili` e calcolarla con `copie_totali − COUNT(prestiti aperti)`, evitando del tutto il rischio di incoerenza.

### Esercizio 11

```sql
CREATE TABLE riepilogo_prestiti (
    giorno DATE PRIMARY KEY,
    prestiti_aperti INT NOT NULL
) ENGINE=InnoDB;

SET GLOBAL event_scheduler = ON;

CREATE EVENT ev_riepilogo_prestiti
ON SCHEDULE EVERY 1 DAY STARTS CURRENT_TIMESTAMP
DO
    INSERT INTO riepilogo_prestiti (giorno, prestiti_aperti)
    SELECT CURDATE(), COUNT(*) FROM prestiti WHERE data_restituzione IS NULL
    ON DUPLICATE KEY UPDATE prestiti_aperti = VALUES(prestiti_aperti);  -- rieseguibile nello stesso giorno
```

Sui dati iniziali il conteggio inserito sarebbe 5 (prestiti 2, 4, 5, 6, 7). La tabella è una **vista materializzata** simulata: contiene una copia calcolata del risultato di una query, aggiornata periodicamente (e quindi non sempre attuale).

### Esercizio 12

a) Query generata: `SELECT titolo, anno FROM libri WHERE titolo LIKE '%' OR '1'='1%'`. Il primo termine `LIKE '%'` è già vero per ogni titolo: restituisce **tutti i 7 libri**, anche se lo scopo era cercarne uno solo (e con altri input si può arrivare ad altre tabelle con `UNION SELECT`).

b)

```python
cursor.execute(
    "SELECT titolo, anno FROM libri WHERE titolo LIKE %s",
    ("%" + titolo + "%",))        # i jolly fanno parte del VALORE, non della query
```

c)

```sql
PREPARE ricerca FROM 'SELECT titolo, anno FROM libri WHERE titolo LIKE ?';
SET @t = '%rosa%';
EXECUTE ricerca USING @t;
DEALLOCATE PREPARE ricerca;
```

```text
+--------------------+------+
| titolo             | anno |
+--------------------+------+
| Il nome della rosa | 1980 |
+--------------------+------+
1 row in set (0.00 sec)
```

d) Utente applicativo con minimo privilegio (solo `SELECT` sul catalogo); validazione dell'input (lunghezza, caratteri); non mostrare all'utente i messaggi d'errore SQL; uso di un ORM/query builder.

### Esercizio 13

```bash
# a) backup coerente con routine, trigger ed eventi
mysqldump -u root -p --single-transaction --routines --triggers --events biblioteca > biblioteca.sql

# b) compresso con data
mysqldump -u root -p --single-transaction --routines --triggers --events biblioteca | gzip > biblioteca_$(date +%F).sql.gz

# c) ripristino in un database nuovo
mysql -u root -p -e "CREATE DATABASE biblioteca_test CHARACTER SET utf8mb4"
gunzip < biblioteca_2024-10-15.sql.gz | mysql -u root -p biblioteca_test
```

d) Verifica: confrontare l'elenco (`SHOW TABLES`), il numero di righe (`SELECT COUNT(*) FROM prestiti;` → 7 nello stato iniziale) e i checksum (`CHECKSUM TABLE biblioteca.prestiti, biblioteca_test.prestiti;`), oltre a `SHOW PROCEDURE STATUS` e `SHOW TRIGGERS` per le routine e i trigger.

### Esercizio 14

```sql
ALTER TABLE libri ADD metadati JSON NULL;

UPDATE libri
SET metadati = '{"lingua_originale": "inglese", "generi": ["distopico", "politico"]}'
WHERE id_libro = 4;

-- a) JSON_UNQUOTE toglie le virgolette
SELECT JSON_UNQUOTE(JSON_EXTRACT(metadati, '$.lingua_originale')) AS lingua
FROM libri WHERE id_libro = 4;
```

```text
+---------+
| lingua  |
+---------+
| inglese |
+---------+
1 row in set (0.00 sec)
```

```sql
-- b) primo elemento dell'array
SELECT JSON_UNQUOTE(JSON_EXTRACT(metadati, '$.generi[0]')) AS primo_genere
FROM libri WHERE id_libro = 4;
```

```text
+--------------+
| primo_genere |
+--------------+
| distopico    |
+--------------+
1 row in set (0.00 sec)
```

```sql
-- c) aggiunge la chiave "edizione"
UPDATE libri SET metadati = JSON_SET(metadati, '$.edizione', 2) WHERE id_libro = 4;
SELECT JSON_EXTRACT(metadati, '$.edizione') AS edizione FROM libri WHERE id_libro = 4;
```

```text
+----------+
| edizione |
+----------+
| 2        |
+----------+
1 row in set (0.00 sec)
```

Se i generi servono per filtrare spesso, un array in JSON è la scelta sbagliata: la relazione *libri–generi* è **N:M** e va modellata con le tabelle `generi` e `libri_generi`, con chiavi esterne, indici e join; con il JSON si perdono integrità referenziale e ricerche efficienti.
