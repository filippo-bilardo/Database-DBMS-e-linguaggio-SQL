# Guida 04 – Vincoli, errori e upsert

## Perché i vincoli e perché gli errori sono utili

Un database è condiviso da molte persone e programmi, e ciascuno può sbagliare: un form che invia un campo vuoto, uno script lanciato due volte, un utente che cancella un cliente ancora presente negli ordini. Se la correttezza dei dati dipendesse soltanto dall'attenzione di chi scrive le query, prima o poi qualcosa si romperebbe. I **vincoli di integrità** spostano il controllo nel posto giusto: il DBMS, che applica le regole a *tutti*, sempre, in modo identico. Un errore di vincolo non è quindi un guasto, ma il sistema che funziona: ha impedito di salvare un dato incoerente.

Questa guida ha due scopi complementari. Primo, imparare a **leggere** i messaggi d'errore (codice, SQLSTATE, testo), capendo subito quale regola è stata violata. Secondo, imparare a **gestire** i conflitti *previsti*: quando un duplicato non è un errore ma una situazione normale ("se il prodotto c'è già, aumenta la giacenza") si usano `INSERT IGNORE`, `ON DUPLICATE KEY UPDATE` e `REPLACE`, che si comportano però in modi molto diversi.

Colleghiamo il discorso alle guide precedenti: gli errori 1452 e 1451 sono il rovescio di `INSERT` ([guida 01](01-insert-inserire-righe.md)) e `DELETE` ([guida 03](03-delete-truncate-drop.md)) con chiavi esterne; la [guida 05](05-transazioni-per-annullare-errori.md) mostrerà come raggruppare più istruzioni per non lasciare mai i dati a metà dopo un errore.

I vincoli dichiarati nello schema (`PRIMARY KEY`, `UNIQUE`, `NOT NULL`, `FOREIGN KEY`, `CHECK`) sono la **rete di sicurezza** del database: ogni `INSERT`, `UPDATE` e `DELETE` viene controllato e, se viola un vincolo, **l'intera istruzione fallisce** (nessuna riga viene modificata). Imparare a leggere gli errori è parte del mestiere.

## 1. Anatomia di un errore

```text
ERROR 1062 (23000): Duplicate entry 'anna.rossi@mail.it' for key 'email'
       │     │       └─ messaggio con i dettagli
       │     └─ SQLSTATE: codice standard a 5 caratteri (23000 = violazione di integrità)
       └─ codice numerico specifico di MariaDB/MySQL
```

## 2. I quattro errori più frequenti

| Codice | Causa | Vincolo violato |
|---|---|---|
| **1062** | valore duplicato in colonna `PRIMARY KEY` o `UNIQUE` | unicità |
| **1048** | `NULL` in colonna `NOT NULL` | obbligatorietà |
| **1452** | inserisco/modifico una riga figlia che punta a un padre inesistente | integrità referenziale |
| **1451** | cancello/modifico un padre che ha ancora figli | integrità referenziale |

### 1062 – Duplicate entry

`clienti.email` è `UNIQUE`, e `anna.rossi@mail.it` esiste già:

```sql
INSERT INTO clienti (nome, cognome, email, citta, data_iscrizione)
VALUES ('Anna', 'Rossi', 'anna.rossi@mail.it', 'Torino', '2024-08-01');
```

```text
ERROR 1062 (23000): Duplicate entry 'anna.rossi@mail.it' for key 'email'
```

Nota: nomi e cognomi uguali sono invece ammessi (ci sono già due "Anna" e due "Rossi"); solo l'email deve essere unica. In MySQL 8 la chiave è indicata come `'clienti.email'`.

### 1048 – Column cannot be null

```sql
INSERT INTO clienti (nome, cognome, email, data_iscrizione)
VALUES (NULL, 'Fontana', 'l.fontana@mail.it', '2024-08-01');
```

```text
ERROR 1048 (23000): Column 'nome' cannot be null
```

Se invece si *omette* del tutto una colonna `NOT NULL` senza `DEFAULT`, in modalità SQL *strict* (predefinita) l'errore è `ERROR 1364 (HY000): Field 'nome' doesn't have a default value`.

### 1452 – Cannot add or update a child row

```sql
INSERT INTO ordini (id_cliente, data_ordine) VALUES (999, '2024-08-02'); -- il cliente 999 non esiste
```

```text
ERROR 1452 (23000): Cannot add or update a child row: a foreign key constraint fails (`negozio`.`ordini`, CONSTRAINT `ordini_ibfk_1` FOREIGN KEY (`id_cliente`) REFERENCES `clienti` (`id_cliente`))
```

**Regola mnemonica:** 1452 = "figlio senza padre" (si inserisce in modo sbagliato); 1451 = "padre con figli" (si cancella in modo sbagliato, vedi guida 03).

### CHECK

`prezzo >= 0` e `voto BETWEEN 1 AND 5` sono vincoli `CHECK`. In MariaDB ≥ 10.2.1 e MySQL ≥ 8.0.16 vengono applicati: l'errore è `ERROR 4025 (23000): CONSTRAINT ... failed` in MariaDB e `ERROR 3819 (HY000): Check constraint ... is violated` in MySQL. Nelle versioni precedenti MySQL li ignorava in silenzio.

> **Errori comuni**
> Reinserire una riga di una tabella con chiave primaria composta già presente (ad esempio rieseguendo due volte lo stesso script).
> ```sql
> INSERT INTO dettaglio_ordini (id_ordine, id_prodotto, quantita, prezzo_unitario)
> VALUES (1, 1, 1, 799.00);
> ```
> ```text
> ERROR 1062 (23000): Duplicate entry '1-1' for key 'PRIMARY'
> ```
> **Correzione:** la coppia (ordine, prodotto) è già presente; se serve cambiare la quantità si usa `UPDATE dettaglio_ordini SET quantita = quantita + 1 WHERE id_ordine = 1 AND id_prodotto = 1;` oppure un upsert (vedi sotto).

### Modalità SQL strict: errore o avviso?

Il comportamento davanti ai dati non validi dipende da `sql_mode`. Con la modalità **strict** (`STRICT_TRANS_TABLES`, attiva di default da MySQL 5.7 e MariaDB 10.2) un valore non valido fa **fallire** l'istruzione; senza strict il DBMS "aggiusta" il valore (tronca la stringa, converte `'abc'` in 0) e segnala solo un avviso. Il primo comportamento è molto più sicuro.

| Situazione | strict (predefinito) | non strict |
|---|---|---|
| Stringa più lunga della colonna | `ERROR 1406` | troncata, 1 avviso |
| `'molte'` in colonna `INT` | `ERROR 1366` | inserito `0`, 1 avviso |
| Colonna `NOT NULL` senza default omessa | `ERROR 1364` | inserito il valore implicito (`''`, `0`) |

```sql
SELECT @@sql_mode; -- mostra le modalità attive
```

> **Best practice**
> Lascia sempre attiva la modalità strict e gestisci gli errori nell'applicazione basandoti sul **codice** (1062, 1452...) e non sul testo del messaggio, che può cambiare fra versioni e lingue. Un errore chiaro oggi vale più di un dato corrotto scoperto fra sei mesi.

> **Errori comuni**
> Risolvere un errore 1452 inserendo il padre "al volo" con un id inventato, oppure disattivando i controlli con `FOREIGN_KEY_CHECKS = 0`.
> **Correzione:** inserire prima il padre (cliente, categoria...) e poi il figlio, usando `LAST_INSERT_ID()` o una `SELECT` per recuperare la chiave corretta. L'ordine corretto dei caricamenti è sempre: *tabelle padre → tabelle figlie*. Per le cancellazioni è il contrario.

> **Tip & Trick**
> Dopo un `INSERT` che segnala avvisi (`1 warning`), il comando `SHOW WARNINGS;` ne elenca il dettaglio. Per vedere l'ultimo errore di integrità referenziale in dettaglio: `SHOW ENGINE INNODB STATUS\G` (sezione *LATEST FOREIGN KEY ERROR*).

## 3. Cosa fare quando la riga esiste già: tre strategie

A volte un conflitto di chiave non è un errore da correggere, ma una situazione prevista ("inserisci il prodotto; se c'è già, aggiorna la giacenza"). MariaDB/MySQL offrono tre costrutti; sono spesso confusi, ma si comportano in modo molto diverso.

### INSERT IGNORE – "se c'è già, ignora"

```sql
INSERT IGNORE INTO clienti (nome, cognome, email, citta, data_iscrizione)
VALUES ('Anna', 'Rossi', 'anna.rossi@mail.it', 'Torino', '2024-08-01');
```

```text
Query OK, 0 rows affected, 1 warning (0.00 sec)
```

```sql
SHOW WARNINGS;
```

```text
+---------+------+------------------------------------------------------+
| Level   | Code | Message                                              |
+---------+------+------------------------------------------------------+
| Warning | 1062 | Duplicate entry 'anna.rossi@mail.it' for key 'email' |
+---------+------+------------------------------------------------------+
1 row in set (0.00 sec)
```

L'errore diventa un avviso e la riga viene saltata. Attenzione: `IGNORE` non agisce solo sui duplicati. Trasforma in avvisi anche altri errori (valori troncati, conversioni di tipo, `NULL` in colonne `NOT NULL` sostituiti con il valore implicito) e può quindi **nascondere problemi veri**.

### ON DUPLICATE KEY UPDATE – il vero "upsert"

"Upsert" = *update* + *insert*: se la riga non c'è la inserisce, se c'è già (conflitto su `PRIMARY KEY` o `UNIQUE`) la aggiorna.

```sql
INSERT INTO prodotti (id_prodotto, nome, id_categoria, prezzo, giacenza)
VALUES (13, 'Cavo USB-C', 1, 7.90, 50) -- il prodotto 13 esiste già con giacenza 200
ON DUPLICATE KEY UPDATE giacenza = giacenza + VALUES(giacenza); -- conflitto: aggiungo 50 alla giacenza esistente
```

```text
Query OK, 2 rows affected (0.00 sec)
```

```sql
SELECT id_prodotto, nome, giacenza FROM prodotti WHERE id_prodotto = 13;
```

```text
+-------------+------------+----------+
| id_prodotto | nome       | giacenza |
+-------------+------------+----------+
|          13 | Cavo USB-C |      250 |
+-------------+------------+----------+
1 row in set (0.00 sec)
```

Il numero di righe "affected" è una convenzione di MariaDB/MySQL: **1** = riga inserita, **2** = riga esistente aggiornata, **0** = riga esistente lasciata invariata. `VALUES(giacenza)` indica il valore che si sarebbe inserito; in MySQL ≥ 8.0.20 è deprecato a favore di un alias: `... VALUES (13, ...) AS nuovo ON DUPLICATE KEY UPDATE giacenza = giacenza + nuovo.giacenza;` (MariaDB usa ancora `VALUES()`).

### REPLACE – "cancella e reinserisci"

`REPLACE` funziona come `INSERT`, ma se la riga esiste già **la elimina** e ne inserisce una nuova. Dunque è un `DELETE` + `INSERT`, non un `UPDATE`:

```sql
REPLACE INTO categorie (id_categoria, nome) VALUES (1, 'Informatica e tecnologia');
```

```text
Query OK, 2 rows affected (0.00 sec)
```

L'effetto collaterale è pericoloso: poiché la riga della categoria 1 viene davvero cancellata, scatta `ON DELETE SET NULL` su `prodotti.id_categoria` e **tutti e sei i prodotti informatici perdono la categoria**. Con una tabella figlia `ON DELETE CASCADE`, le righe figlie verrebbero eliminate. Anche i valori delle colonne non indicate vengono riportati al `DEFAULT`.

### Un'alternativa portabile: INSERT ... SELECT ... WHERE NOT EXISTS

Quando si vuole "inserisci solo se non c'è" senza costrutti specifici del DBMS, si controlla l'esistenza nella stessa istruzione. Funziona identica su MariaDB/MySQL, PostgreSQL e SQLite (in MySQL serve la forma `FROM DUAL` se non c'è una tabella; MariaDB e PostgreSQL non la richiedono):

```sql
INSERT INTO clienti (nome, cognome, email, citta, data_iscrizione)
SELECT 'Anna', 'Rossi', 'anna.rossi@mail.it', 'Torino', '2024-08-01'
WHERE NOT EXISTS (SELECT 1 FROM clienti WHERE email = 'anna.rossi@mail.it'); -- l'email esiste: 0 righe inserite
```

```text
Query OK, 0 rows affected (0.00 sec)
Records: 0  Duplicates: 0  Warnings: 0
```

Con un'email nuova (`anna.verdi@mail.it`) la stessa istruzione inserisce la riga e il numero dei clienti passa da 12 a 13. Il vantaggio è che **solo** il duplicato viene ignorato, non altri errori; lo svantaggio è che in un ambiente con molti utenti simultanei è la `UNIQUE` a garantire l'unicità, non il controllo.

> **Tip & Trick**
> `SELECT ROW_COUNT();` dopo un upsert distingue i casi (1 inserita, 2 aggiornata, 0 invariata). Per il caso inverso (`INSERT IGNORE` che "salta") controlla `Warnings` o `SHOW WARNINGS`.

> **Errori comuni**
> Usare `REPLACE` o `INSERT IGNORE` per "sistemare" un errore 1062 senza capirne la causa.
> ```sql
> INSERT INTO clienti (nome, cognome, email, data_iscrizione)
> VALUES ('Marco', 'Rossi', 'marco.rossi@mail.it', '2024-08-01');
> ```
> ```text
> ERROR 1062 (23000): Duplicate entry 'marco.rossi@mail.it' for key 'email'
> ```
> **Correzione:** prima chiediti se è lo stesso cliente (allora `UPDATE` o upsert dei dati, non un nuovo inserimento) o un omonimo (allora serve un'altra email, perché è l'email a essere univoca). Silenziare l'errore nasconde un problema di dati.

### Confronto

| | `INSERT IGNORE` | `ON DUPLICATE KEY UPDATE` | `REPLACE` |
|---|---|---|---|
| Se la riga **non** esiste | inserisce | inserisce | inserisce |
| Se la riga esiste | salta la riga, avviso | **aggiorna** le colonne indicate | **cancella** e reinserisce |
| Colonne non indicate | – | restano invariate | tornano al DEFAULT |
| Effetti sui figli (FK) | nessuno | nessuno | scattano `ON DELETE` |
| `AUTO_INCREMENT` | può consumare id | può consumare id | nuovo id se non si indica la chiave |
| Rischio principale | nasconde altri errori | `VALUES()` deprecato in MySQL 8 | perdita di dati collegati |
| Quando usarlo | caricamenti "salta duplicati" | contatori, sincronizzazioni | quasi mai: preferire l'upsert |

> **Best practice**
> Per "inserisci o aggiorna" usa `ON DUPLICATE KEY UPDATE`: è esplicito, atomico e non tocca le righe collegate. Evita `REPLACE` su tabelle con chiavi esterne e `INSERT IGNORE` quando non vuoi davvero ignorare *tutti* i possibili errori.

> **Differenze tra DBMS**
>
> | Obiettivo | MariaDB/MySQL | PostgreSQL | SQLite |
> |---|---|---|---|
> | Salta i duplicati | `INSERT IGNORE ...` | `INSERT ... ON CONFLICT DO NOTHING` | `INSERT OR IGNORE ...` oppure `ON CONFLICT DO NOTHING` |
> | Upsert | `ON DUPLICATE KEY UPDATE col = VALUES(col)` | `ON CONFLICT (chiave) DO UPDATE SET col = EXCLUDED.col` | `ON CONFLICT (chiave) DO UPDATE SET col = excluded.col` (≥ 3.24) |
> | Sostituisci | `REPLACE INTO` | non esiste (si usa `MERGE`, ≥ 15) | `INSERT OR REPLACE` / `REPLACE INTO` |
>
> PostgreSQL e SQLite richiedono di indicare **su quale chiave** si verifica il conflitto, MariaDB/MySQL reagisce a *qualsiasi* chiave univoca. Esempio PostgreSQL equivalente al precedente:
> ```sql
> INSERT INTO prodotti (id_prodotto, nome, id_categoria, prezzo, giacenza)
> VALUES (13, 'Cavo USB-C', 1, 7.90, 50)
> ON CONFLICT (id_prodotto) DO UPDATE SET giacenza = prodotti.giacenza + EXCLUDED.giacenza;
> ```

---

⬅️ [Guida 03 – DELETE, TRUNCATE e DROP](03-delete-truncate-drop.md) · ➡️ [Guida 05 – Transazioni](05-transazioni-per-annullare-errori.md)
