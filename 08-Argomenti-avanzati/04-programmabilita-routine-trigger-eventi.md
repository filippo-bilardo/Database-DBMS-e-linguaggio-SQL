# 04 – Stored procedure, funzioni, trigger ed eventi

Finora il codice SQL è stato inviato dal client una istruzione alla volta. MySQL/MariaDB permette di **salvare nel database** blocchi di codice, con variabili, condizioni e cicli. Sono le *routine* (procedure e funzioni), i *trigger* e gli *eventi*.

| Oggetto | Come parte | Restituisce | Tipico uso |
|---|---|---|---|
| **Stored procedure** | `CALL nome(...)`, a richiesta | niente (parametri `OUT`, result set) | operazioni complesse, es. registrare una vendita |
| **Funzione** (*stored function*) | dentro una query: `SELECT f(x)` | **un valore** | calcoli riutilizzabili |
| **Trigger** | automaticamente su `INSERT`/`UPDATE`/`DELETE` | niente | audit, regole di integrità |
| **Evento** (*event*) | a orari programmati | niente | pulizie e riepiloghi periodici |

## Introduzione: portare la logica vicino ai dati

SQL è un linguaggio **dichiarativo**: descrive *quale* risultato si vuole, non i passi per ottenerlo. È ideale per interrogare i dati, ma non per esprimere procedure: "se la giacenza è sufficiente allora scarica il magazzino, altrimenti segnala l'errore, e in ogni caso registra il tentativo". Per queste esigenze servono variabili, condizioni, cicli e gestione degli errori, cioè un linguaggio **procedurale**. MySQL e MariaDB ne includono uno (SQL/PSM) che viene eseguito *dentro* il server.

Perché farlo dentro il database invece che nel programma Python o PHP che lo usa? Per tre ragioni. (1) **Coerenza**: una regola codificata una sola volta vale per tutte le applicazioni (sito, app mobile, script di importazione). (2) **Prestazioni**: una procedura che esegue dieci query evita dieci andate e ritorno sulla rete. (3) **Sicurezza**: si può permettere a un utente di eseguire `CALL registra_vendita(...)` senza dargli alcun permesso diretto sulle tabelle ([guida 05](05-sicurezza-e-backup.md)). Il rovescio della medaglia è che la logica nascosta nel database è più difficile da versionare, testare e portare su un altro DBMS: va usata con giudizio.

L'analogia è quella di un ristorante: la *stored procedure* è una ricetta scritta nel libro della cucina ("prepara il piatto X"), che qualunque cameriere può richiedere con un nome; il *trigger* è una regola automatica ("ogni volta che un piatto viene servito, scala gli ingredienti dal magazzino"); l'*evento* è un compito programmato ("ogni sera alle 23 pulire il forno"). Questa guida si appoggia alle [transazioni](02-transazioni.md) (le procedure le racchiudono) e agli [indici](03-indici-ed-explain.md) (le query dentro le routine devono essere efficienti), e prepara la parte di [sicurezza](05-sicurezza-e-backup.md).

## 1. Il delimitatore

Il corpo di una routine contiene `;`, che il client interpreterebbe come fine comando. Si cambia temporaneamente il delimitatore (comando del **client**, non SQL):

```sql
DELIMITER //
-- ... CREATE PROCEDURE ... END //
DELIMITER ;
```

## 2. Stored procedure

Procedura che registra una vendita in modo atomico, riprendendo la transazione dell'[esempio 03](esempi/03-transazione_trasferimento.md) ma rendendola riutilizzabile:

```sql
DELIMITER //
CREATE PROCEDURE registra_vendita(
    IN p_ordine   INT,        -- parametri di ingresso
    IN p_prodotto INT,
    IN p_qta      INT)
BEGIN
    DECLARE v_giacenza INT;                   -- variabili locali
    DECLARE v_prezzo   DECIMAL(8,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION     -- se qualunque errore SQL:
    BEGIN
        ROLLBACK;                             --   annulla tutto
        RESIGNAL;                             --   e ripropone l'errore al chiamante
    END;

    START TRANSACTION;
    SELECT giacenza, prezzo INTO v_giacenza, v_prezzo
    FROM prodotti WHERE id_prodotto = p_prodotto
    FOR UPDATE;                               -- blocca la riga del prodotto

    IF v_giacenza < p_qta THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Giacenza insufficiente';
    END IF;

    INSERT INTO dettaglio_ordini (id_ordine, id_prodotto, quantita, prezzo_unitario)
    VALUES (p_ordine, p_prodotto, p_qta, v_prezzo);
    UPDATE prodotti SET giacenza = giacenza - p_qta WHERE id_prodotto = p_prodotto;
    COMMIT;
END //
DELIMITER ;
```

```sql
CALL registra_vendita(11, 2, 2);   -- 2 mouse sull'ordine 11 (giacenza 50 → 48)
CALL registra_vendita(11, 4, 1);   -- il Monitor ha giacenza 0
```

```text
Query OK, 0 rows affected (0.01 sec)

ERROR 1644 (45000): Giacenza insufficiente
```

Il secondo `CALL` fallisce, l'handler fa `ROLLBACK` e il database resta invariato.

| Parametro | Direzione |
|---|---|
| `IN` (default) | valore passato alla procedura |
| `OUT` | valore restituito al chiamante (`CALL p(@x)`) |
| `INOUT` | entrambe |

Costrutti di controllo: `IF ... THEN ... ELSEIF ... ELSE ... END IF`, `CASE`, `WHILE ... DO ... END WHILE`, `LOOP`, `REPEAT`. Gestione: `DROP PROCEDURE IF EXISTS nome;`, `SHOW PROCEDURE STATUS WHERE Db='negozio';`.

### Parametri `OUT` e uso del risultato

Una procedura può restituire valori tramite parametri `OUT`, che il chiamante legge in una **variabile di sessione** (prefisso `@`):

```sql
DELIMITER //
CREATE PROCEDURE speso_cliente(IN p_cliente INT, OUT p_totale DECIMAL(10,2))
READS SQL DATA
BEGIN
    SELECT COALESCE(SUM(d.quantita * d.prezzo_unitario), 0)   -- 0 se non ha ordini
    INTO p_totale
    FROM ordini o
    JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine
    WHERE o.id_cliente = p_cliente AND o.stato <> 'annullato';
END //
DELIMITER ;

CALL speso_cliente(1, @totale);     -- Anna Rossi (ordini 1, 2, 9)
SELECT @totale AS speso_anna;
```

```text
Query OK, 0 rows affected (0.00 sec)

+------------+
| speso_anna |
+------------+
|     966.00 |
+------------+
1 row in set (0.00 sec)
```

Calcolo: 838,80 (ordine 1) + 67,40 (ordine 2) + 59,80 (ordine 9) = 966,00, valore già visto nella [guida 01](01-viste.md).

## 3. Funzioni

Una funzione **restituisce un valore** ed è usabile in qualunque espressione:

```sql
DELIMITER //
CREATE FUNCTION totale_ordine(p_ordine INT) RETURNS DECIMAL(10,2)
READS SQL DATA                                   -- legge dati ma non li modifica
BEGIN
    DECLARE v_tot DECIMAL(10,2);
    SELECT COALESCE(SUM(quantita * prezzo_unitario), 0)   -- 0 se l'ordine non ha righe
    INTO v_tot
    FROM dettaglio_ordini WHERE id_ordine = p_ordine;
    RETURN v_tot;
END //
DELIMITER ;

SELECT id_ordine, totale_ordine(id_ordine) AS totale
FROM ordini WHERE id_ordine IN (1, 8, 9) ORDER BY id_ordine;
```

Sul database originale (prima delle modifiche degli esempi precedenti):

```text
+-----------+--------+
| id_ordine | totale |
+-----------+--------+
|         1 | 838.80 |
|         8 | 908.80 |
|         9 |  59.80 |
+-----------+--------+
3 rows in set (0.00 sec)
```

> **Procedura o funzione?** La funzione si compone dentro `SELECT`/`WHERE` ma non può fare `COMMIT`; la procedura può gestire transazioni e restituire più result set, ma si invoca solo con `CALL`.

> **Best practice**
> Dichiara `DETERMINISTIC` (stesso input → stesso output), `READS SQL DATA` o `NO SQL` per far funzionare i log binari e aiutare l'ottimizzatore. Usa prefissi di parametri (`p_`) e variabili (`v_`) per non confonderli con i nomi di colonna: `WHERE id_ordine = id_ordine` è sempre vero!

### Condizioni con `CASE`: una funzione di classificazione

`IF` e `CASE` permettono di codificare regole di business. Classifichiamo i clienti in fasce in base alla spesa:

```sql
DELIMITER //
CREATE FUNCTION fascia_cliente(p_speso DECIMAL(10,2)) RETURNS VARCHAR(10)
DETERMINISTIC                      -- stesso input, stesso output: non legge tabelle
BEGIN
    RETURN CASE
        WHEN p_speso >= 500 THEN 'gold'
        WHEN p_speso >= 100 THEN 'silver'
        ELSE 'base'
    END;
END //
DELIMITER ;

SELECT c.id_cliente, c.cognome, t.speso, fascia_cliente(t.speso) AS fascia
FROM clienti c
JOIN (SELECT o.id_cliente, SUM(d.quantita * d.prezzo_unitario) AS speso
      FROM ordini o JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine
      WHERE o.stato <> 'annullato' GROUP BY o.id_cliente) t ON t.id_cliente = c.id_cliente
WHERE c.id_cliente IN (1, 2, 3, 6) ORDER BY c.id_cliente;
```

```text
+------------+---------+---------+--------+
| id_cliente | cognome | speso   | fascia |
+------------+---------+---------+--------+
|          1 | Rossi   |  966.00 | gold   |
|          2 | Bianchi |   75.70 | base   |
|          3 | Verdi   |  230.50 | silver |
|          6 | Ferrari | 1045.70 | gold   |
+------------+---------+---------+--------+
4 rows in set (0.00 sec)
```

### Gestione degli errori: gli handler

| Tipo di handler | Quando si attiva | Dopo l'esecuzione |
|---|---|---|
| `EXIT HANDLER` | all'errore indicato | esce dal blocco `BEGIN ... END` corrente |
| `CONTINUE HANDLER` | all'errore indicato | prosegue con l'istruzione successiva |

Le condizioni gestibili sono `SQLEXCEPTION` (qualunque errore), `SQLWARNING`, `NOT FOUND` (cursore esaurito, `SELECT INTO` senza righe) o un codice preciso (es. `1062` per chiave duplicata). L'handler di `registra_vendita` usa `RESIGNAL` per non nascondere l'errore al chiamante: una procedura che fa `ROLLBACK` e poi tace farebbe credere all'applicazione che la vendita sia riuscita.

> **Best practice**
> Tieni gli script delle routine in file `.sql` sotto controllo di versione (Git) e applicali con una migrazione, esattamente come il resto del codice. Il database non conserva la storia delle modifiche: senza file, la "verità" esiste solo nel server di produzione.

> **Tip & Trick**
> `SHOW CREATE PROCEDURE registra_vendita\G` mostra il codice salvato; `SELECT ROUTINE_NAME, ROUTINE_TYPE FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA = 'negozio';` elenca tutte le routine. Per fare il debug stampa i valori con `SELECT v_giacenza AS debug;` dentro la procedura, e dopo un errore usa `SHOW WARNINGS;`.

> **Errori comuni**
> 1. Creare una funzione senza dichiarare le sue caratteristiche quando il *binary log* è attivo:
> ```text
> ERROR 1418 (HY000): This function has none of DETERMINISTIC, NO SQL, or READS SQL DATA in its declaration and binary logging is enabled (you *might* want to use the less safe log_bin_trust_function_creators variable)
> ```
> **Correzione**: aggiungi `DETERMINISTIC`, `NO SQL` o `READS SQL DATA` alla definizione.
> 2. Ricreare una routine già esistente:
> ```text
> ERROR 1304 (42000): PROCEDURE registra_vendita already exists
> ```
> **Correzione**: `DROP PROCEDURE IF EXISTS registra_vendita;` prima del `CREATE` (non esiste `CREATE OR REPLACE` per le routine in MySQL; in MariaDB sì).

## 4. Trigger

Un **trigger** è codice associato a una tabella ed eseguito automaticamente *prima* (`BEFORE`) o *dopo* (`AFTER`) un `INSERT`, `UPDATE` o `DELETE`. Dentro il trigger `NEW` indica la riga nuova e `OLD` quella precedente.

Combinazioni possibili e uso tipico (`OLD` esiste solo per `UPDATE`/`DELETE`, `NEW` solo per `INSERT`/`UPDATE`):

| Momento | Evento | `OLD` / `NEW` | Uso tipico nel Negozio |
|---|---|---|---|
| `BEFORE` | `INSERT` | `NEW` modificabile | normalizzare l'email (`SET NEW.email = LOWER(NEW.email)`) |
| `BEFORE` | `UPDATE` | `OLD`, `NEW` modificabile | rifiutare un prezzo negativo con `SIGNAL` |
| `AFTER` | `INSERT` | `NEW` in sola lettura | scaricare la giacenza dopo una riga d'ordine |
| `AFTER` | `UPDATE` | `OLD`, `NEW` | audit dei cambi di prezzo (esempio sotto) |
| `AFTER` | `DELETE` | `OLD` | archiviare le righe eliminate |

Regola pratica: `BEFORE` per **validare o correggere** ciò che sta per essere scritto, `AFTER` per **reagire** a una modifica già avvenuta (audit, aggiornamento di tabelle collegate).

> **Best practice**
> Mantieni i trigger **brevi e deterministici** e documentali nello schema: una `UPDATE` che modifica 10.000 righe esegue il trigger 10.000 volte. Evita trigger che chiamano altri trigger a catena e non usarli per logiche che devono restare visibili nel codice applicativo.

Esempio: registrare ogni variazione di prezzo in una tabella di audit.

```sql
CREATE TABLE log_prezzi (
    id_log        INT AUTO_INCREMENT PRIMARY KEY,
    id_prodotto   INT NOT NULL,
    prezzo_vecchio DECIMAL(8,2) NOT NULL,
    prezzo_nuovo   DECIMAL(8,2) NOT NULL,
    quando        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

DELIMITER //
CREATE TRIGGER trg_prodotti_prezzo
AFTER UPDATE ON prodotti
FOR EACH ROW
BEGIN
    IF OLD.prezzo <> NEW.prezzo THEN          -- registra solo se il prezzo cambia davvero
        INSERT INTO log_prezzi (id_prodotto, prezzo_vecchio, prezzo_nuovo)
        VALUES (OLD.id_prodotto, OLD.prezzo, NEW.prezzo);
    END IF;
END //
DELIMITER ;

UPDATE prodotti SET prezzo = prezzo * 1.10 WHERE id_prodotto = 2;   -- +10% sul Mouse
SELECT id_prodotto, prezzo_vecchio, prezzo_nuovo FROM log_prezzi;
```

```text
+-------------+----------------+--------------+
| id_prodotto | prezzo_vecchio | prezzo_nuovo |
+-------------+----------------+--------------+
|           2 |          19.90 |        21.89 |
+-------------+----------------+--------------+
1 row in set (0.00 sec)
```

Calcolo: 19,90 × 1,10 = 21,89. Un `BEFORE` trigger è invece adatto a **validare o correggere** i valori (es. `SET NEW.email = LOWER(NEW.email)`, oppure `SIGNAL` per rifiutare l'operazione).

> **Tip & Trick**
> `SHOW TRIGGERS;` elenca i trigger, `DROP TRIGGER IF EXISTS trg_prodotti_prezzo;` li elimina. Se un trigger fallisce, fallisce anche l'istruzione che lo ha attivato.

> **Errori comuni**
> 1. Dimenticare `DELIMITER`: il client si ferma al primo `;` e segnala `ERROR 1064 (42000): You have an error in your SQL syntax ... near '' at line 4`. **Correzione**: cambia il delimitatore prima del `CREATE`.
> 2. Un trigger che modifica la stessa tabella su cui è definito:
> `ERROR 1442 (HY000): Can't update table 'prodotti' in stored function/trigger because it is already used by statement which invoked this stored function/trigger.`
> 3. Logica "nascosta": chi scrive `UPDATE` non sa che parte altro codice. Documenta i trigger e usali con parsimonia.

## 5. Eventi

Un **evento** è un'attività pianificata, come `cron` ma dentro il DBMS. Richiede lo scheduler attivo:

```sql
SET GLOBAL event_scheduler = ON;              -- richiede privilegio elevato (SUPER / SYSTEM_VARIABLES_ADMIN)

CREATE EVENT ev_pulizia_log_prezzi
ON SCHEDULE EVERY 1 DAY                       -- ogni giorno
STARTS CURRENT_TIMESTAMP
DO
    DELETE FROM log_prezzi
    WHERE quando < NOW() - INTERVAL 365 DAY;  -- elimina i log più vecchi di un anno
```

```text
Query OK, 0 rows affected (0.00 sec)
```

`SHOW EVENTS;` li elenca, `ALTER EVENT ... DISABLE` li sospende, `DROP EVENT` li elimina. Eventi tipici: pulizie, chiusura di ordini scaduti, riepiloghi per simulare le viste materializzate.

## 6. Quando usarli (e quando no)

| Vantaggi | Svantaggi |
|---|---|
| Logica centralizzata e coerente per ogni applicazione | Logica di business nascosta nel database, più difficile da versionare e testare |
| Meno traffico client–server (un `CALL` invece di molte query) | Sintassi poco portabile tra DBMS |
| Si possono dare i privilegi su `CALL` senza accesso alle tabelle | Debug limitato |

> **Differenze tra DBMS**
> PostgreSQL usa **PL/pgSQL** (`CREATE FUNCTION ... LANGUAGE plpgsql`; le procedure con `CALL` dalla v. 11; i trigger richiedono una funzione dedicata). SQLite non ha procedure né eventi; ha trigger semplici. Il codice di queste routine è quindi la parte meno portabile di SQL.

---
⬅️ [03 – Indici ed EXPLAIN](03-indici-ed-explain.md) · ➡️ [05 – Sicurezza e backup](05-sicurezza-e-backup.md)
