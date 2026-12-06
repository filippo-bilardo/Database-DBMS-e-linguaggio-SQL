# Guida 05 – Transazioni: annullare gli errori (cenni)

## Perché servono le transazioni

Finora ogni istruzione è stata trattata come un fatto isolato. La realtà è fatta di operazioni composte: registrare un ordine significa creare la testata, inserire le righe, scalare il magazzino. Se il server si interrompe, o una delle istruzioni fallisce, *dopo* la prima e *prima* dell'ultima, il database resta in uno stato incoerente: un ordine senza righe, o un magazzino scalato per una vendita mai registrata. È come un bonifico bancario: l'addebito su un conto e l'accredito sull'altro devono avvenire insieme, oppure per nulla.

La **transazione** è la risposta: un gruppo di istruzioni trattato come un'unica operazione indivisibile, che si conclude con `COMMIT` (tutto diventa permanente) o con `ROLLBACK` (tutto viene annullato come se non fosse mai accaduto). Per noi ha anche un secondo valore, più pratico: è una *rete di sicurezza* contro gli errori umani visti nelle guide [02](02-update-modificare-righe.md) e [03](03-delete-truncate-drop.md), come un `UPDATE` senza `WHERE`.

Il capitolo 8 approfondirà isolamento e lock; qui ci interessano il linguaggio di base e i comportamenti che influenzano il lavoro quotidiano di modifica dei dati.

Abbiamo visto che `UPDATE` e `DELETE` sbagliati possono fare danni irreversibili. Le **transazioni** permettono di raggruppare più istruzioni in un'unità che si conclude con `COMMIT` (conferma) oppure con `ROLLBACK` (annullamento). Qui ne vediamo solo l'uso pratico; la teoria completa (ACID, isolamento, lock) è nel capitolo 8.

## 1. Autocommit e transazioni esplicite

Per impostazione predefinita MariaDB/MySQL funziona in modalità **autocommit**: ogni istruzione è una transazione a sé e viene confermata subito. Per ottenere il controllo si apre una transazione esplicita:

| Comando | Effetto |
|---|---|
| `START TRANSACTION;` (o `BEGIN;`) | sospende l'autocommit: da qui le modifiche sono provvisorie |
| `COMMIT;` | rende **permanenti** tutte le modifiche fatte dall'inizio |
| `ROLLBACK;` | **annulla** tutte le modifiche fatte dall'inizio |
| `SAVEPOINT nome;` / `ROLLBACK TO nome;` | punto di ripristino intermedio |

Le transazioni richiedono un motore transazionale: **InnoDB** (predefinito, usato in tutto il corso). Con MyISAM `ROLLBACK` non ha alcun effetto.

```mermaid
stateDiagram-v2
    [*] --> Autocommit
    Autocommit --> InTransazione: START TRANSACTION
    InTransazione --> InTransazione: INSERT / UPDATE / DELETE
    InTransazione --> Autocommit: COMMIT (modifiche permanenti)
    InTransazione --> Autocommit: ROLLBACK (modifiche annullate)
```

### Le proprietà ACID in breve

Una transazione affidabile garantisce quattro proprietà, riassunte dall'acronimo **ACID**:

| Proprietà | Significato | Esempio nel Negozio |
|---|---|---|
| **A**tomicità | tutto o niente | ordine + dettaglio + magazzino: o tutti o nessuno |
| **C**oerenza | i vincoli restano sempre rispettati | `giacenza >= 0` non viene mai violato da una transazione confermata |
| **I**solamento | le transazioni simultanee non si "vedono" a metà | un altro utente non vede il tuo ordine finché non fai `COMMIT` |
| **D**urabilità | dopo il `COMMIT` i dati sopravvivono a un crash | un'interruzione di corrente non cancella l'ordine confermato |

Per l'isolamento, vediamo cosa accade con due connessioni (con il livello predefinito di InnoDB, `REPEATABLE READ`):

```mermaid
sequenceDiagram
    participant A as Sessione A
    participant B as Sessione B
    A->>A: START TRANSACTION
    A->>A: UPDATE prodotti SET giacenza = 0 WHERE id_prodotto = 2
    B->>B: SELECT giacenza FROM prodotti WHERE id_prodotto = 2
    Note over B: B vede ancora 50: la modifica di A non è confermata
    A->>A: COMMIT
    B->>B: SELECT giacenza FROM prodotti WHERE id_prodotto = 2
    Note over B: ora vede 0 (nuova lettura fuori da una transazione di B)
```

> **Tip & Trick**
> Per sperimentare l'isolamento apri **due** finestre del client `mysql` sullo stesso database: in una esegui `START TRANSACTION` e una modifica senza `COMMIT`, nell'altra rileggi i dati. Se la seconda sessione prova a modificare la *stessa riga*, resta in attesa del lock fino al `COMMIT`/`ROLLBACK` della prima.

> **Errori comuni**
> Lasciare una transazione aperta (dimenticando `COMMIT`/`ROLLBACK`): le righe modificate restano bloccate e un altro utente che tenta di modificarle riceve, dopo l'attesa di default (50 secondi), un errore.
> ```sql
> UPDATE prodotti SET prezzo = 25.00 WHERE id_prodotto = 8; -- dalla sessione B, mentre A ha una transazione aperta sulla stessa riga
> ```
> ```text
> ERROR 1205 (HY000): Lock wait timeout exceeded; try restarting transaction
> ```
> **Correzione:** nella sessione A chiudere la transazione con `COMMIT` o `ROLLBACK`; in generale tenere le transazioni brevi. Se due transazioni si bloccano a vicenda, il DBMS ne annulla una con `ERROR 1213 (40001): Deadlock found when trying to get lock; try restarting transaction`: l'applicazione deve semplicemente ripeterla.

## 2. Esempio: rimediare a un UPDATE senza WHERE

```sql
START TRANSACTION; -- da qui in poi tutto è annullabile
```

```sql
SELECT MIN(prezzo) AS min_prezzo, MAX(prezzo) AS max_prezzo, COUNT(*) AS n FROM prodotti; -- stato iniziale
```

```text
+------------+------------+----+
| min_prezzo | max_prezzo | n  |
+------------+------------+----+
|       7.90 |     799.00 | 15 |
+------------+------------+----+
1 row in set (0.00 sec)
```

```sql
UPDATE prodotti SET prezzo = 0; -- errore: manca la WHERE
```

```text
Query OK, 15 rows affected (0.00 sec)
Rows matched: 15  Changed: 15  Warnings: 0
```

```sql
SELECT MIN(prezzo) AS min_prezzo, MAX(prezzo) AS max_prezzo, COUNT(*) AS n FROM prodotti; -- il danno è visibile
```

```text
+------------+------------+----+
| min_prezzo | max_prezzo | n  |
+------------+------------+----+
|       0.00 |       0.00 | 15 |
+------------+------------+----+
1 row in set (0.00 sec)
```

```sql
ROLLBACK; -- annulliamo: i prezzi tornano quelli di prima
```

```sql
SELECT MIN(prezzo) AS min_prezzo, MAX(prezzo) AS max_prezzo, COUNT(*) AS n FROM prodotti;
```

```text
+------------+------------+----+
| min_prezzo | max_prezzo | n  |
+------------+------------+----+
|       7.90 |     799.00 | 15 |
+------------+------------+----+
1 row in set (0.00 sec)
```

Se tutto fosse stato corretto avremmo scritto `COMMIT;`. Finché non si conferma, le modifiche sono visibili **solo alla propria connessione**: gli altri utenti continuano a vedere i dati precedenti.

> **Attenzione: dopo il COMMIT non si torna indietro**
> Se la transazione è già stata confermata (o la connessione era in autocommit), `ROLLBACK` non fa nulla. L'unico rimedio è un backup (o, in casi particolari, il *binary log*).

## 3. Quando serve davvero: operazioni composte

Registrare un ordine richiede *più* modifiche che devono riuscire **tutte insieme o nessuna**:

```sql
START TRANSACTION;

INSERT INTO ordini (id_cliente, data_ordine) VALUES (2, '2024-08-05'); -- 1) testata dell'ordine (id 16)

INSERT INTO dettaglio_ordini (id_ordine, id_prodotto, quantita, prezzo_unitario)
VALUES (LAST_INSERT_ID(), 3, 1, 59.90); -- 2) riga d'ordine

UPDATE prodotti SET giacenza = giacenza - 1 WHERE id_prodotto = 3; -- 3) scarico del magazzino

COMMIT; -- tutte e tre le modifiche diventano definitive insieme
```

Se il passo 3 fallisse (ad esempio per il `CHECK (giacenza >= 0)` su un prodotto esaurito), l'applicazione eseguirebbe `ROLLBACK` e il database non conterrebbe un ordine "a metà", con la riga d'ordine ma il magazzino non aggiornato. Nota: la singola istruzione fallita viene annullata da sola, ma le precedenti della transazione **restano in sospeso** finché non si decide con `COMMIT` o `ROLLBACK`.

> **Best practice**
> Nelle applicazioni racchiudi le operazioni composte in un blocco `try/catch`: `START TRANSACTION` all'inizio, `COMMIT` se tutto riesce, `ROLLBACK` nel `catch`. Non lasciare la decisione a chi usa il programma.

## 4. SAVEPOINT

```sql
START TRANSACTION;
UPDATE prodotti SET giacenza = giacenza + 10 WHERE id_categoria = 1; -- modifica A
SAVEPOINT dopo_a; -- segnalibro
UPDATE prodotti SET prezzo = prezzo * 2; -- modifica B: errata
ROLLBACK TO dopo_a; -- annulla solo B, A resta
COMMIT; -- conferma A
```

Verifica: resta l'effetto di A (giacenza del Mouse wireless 50 → 60) e non quello di B (prezzo ancora 19.90).

```sql
SELECT id_prodotto, nome, prezzo, giacenza FROM prodotti WHERE id_prodotto = 2;
```

```text
+-------------+----------------+--------+----------+
| id_prodotto | nome           | prezzo | giacenza |
+-------------+----------------+--------+----------+
|           2 | Mouse wireless |  19.90 |       60 |
+-------------+----------------+--------+----------+
1 row in set (0.00 sec)
```

## 5. Cosa NON si annulla

- **Le istruzioni DDL** (`CREATE`, `ALTER`, `DROP`, `TRUNCATE`, `RENAME`) provocano un *commit implicito*: la transazione in corso viene chiusa e confermata. Per questo un `TRUNCATE` o un `DROP` sbagliato non si recupera con `ROLLBACK`.
- Le tabelle non transazionali (MyISAM).
- Tutto ciò che è già stato confermato con `COMMIT`.

> **Best practice**
> Prima di una modifica massiva in produzione: (1) `START TRANSACTION;` (2) esegui l'`UPDATE`/`DELETE`; (3) controlla il numero di righe "affected" e fai delle `SELECT` di verifica; (4) solo se tutto torna, `COMMIT;`, altrimenti `ROLLBACK;`. Non lasciare mai transazioni aperte a lungo: tengono bloccate le righe modificate per gli altri utenti.

> **Tip & Trick**
> `SELECT @@autocommit;` mostra 1 se è attivo. Con `SET autocommit = 0;` ogni istruzione apre implicitamente una transazione e va chiusa a mano con `COMMIT`: comodo per sessioni "caute", ma facile da dimenticare.

> **Errori comuni**
> Eseguire `ROLLBACK` dopo un `TRUNCATE` aspettandosi di riavere i dati.
> ```sql
> START TRANSACTION;
> TRUNCATE TABLE recensioni;
> ROLLBACK;
> SELECT COUNT(*) FROM recensioni;
> ```
> ```text
> +----------+
> | COUNT(*) |
> +----------+
> |        0 |
> +----------+
> ```
> **Correzione:** per poter annullare, usare `DELETE FROM recensioni;` dentro la transazione (più lento ma annullabile), oppure fare prima un backup.

> **Differenze tra DBMS**
> In PostgreSQL e SQLite anche molte istruzioni DDL (`CREATE TABLE`, `DROP TABLE`, in PostgreSQL pure `TRUNCATE`) sono annullabili con `ROLLBACK`. In MariaDB/MySQL no. In SQLite la transazione si apre con `BEGIN;`.

---

⬅️ [Guida 04 – Vincoli, errori e upsert](04-vincoli-errori-e-upsert.md) · ➡️ [Quiz di autovalutazione](06-quiz-di-autovalutazione.md)
