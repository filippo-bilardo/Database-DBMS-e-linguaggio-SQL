# 02 – Le transazioni

Una **transazione** è una sequenza di istruzioni SQL che il DBMS tratta come **un'unica operazione indivisibile**: o vengono applicate tutte, o non viene applicata nessuna.

Esempio nel Negozio: registrare una vendita significa (1) inserire la riga in `dettaglio_ordini` e (2) scaricare `prodotti.giacenza`. Se il server si ferma tra i due passi, il magazzino sarebbe incoerente con gli ordini.

## Introduzione: perché servono le transazioni

Un database non è solo un archivio: è un sistema condiviso da molti utenti e programmi che leggono e scrivono **contemporaneamente**, e che può interrompersi in qualunque istante (crash del server, caduta della rete, errore nel programma). Le singole istruzioni SQL sono già indivisibili, ma le operazioni di business raramente si riducono a una sola istruzione. Una vendita nel Negozio modifica almeno due tabelle; se si verifica un'interruzione a metà, il database resta in uno stato che nessuna regola di business accetterebbe.

L'analogia classica è il bonifico bancario: togliere 100 euro da un conto e aggiungerli a un altro sono due operazioni, ma per il cliente esiste *un solo* evento, "il bonifico". Non è accettabile che il denaro sparisca (prima operazione riuscita, seconda no) né che compaia dal nulla. La **transazione** è lo strumento che permette di dichiarare al DBMS: "queste istruzioni formano un tutto". Il DBMS si assume poi l'onere di mantenere la promessa, anche in presenza di guasti e di altri utenti che lavorano sulle stesse righe.

Questa guida segue l'ordine: prima le garanzie (ACID), poi i comandi, poi i problemi della concorrenza e i meccanismi che li risolvono (isolamento, lock). Si collega alla [guida 01](01-viste.md) perché la vista presenta dati che una transazione può modificare, e prepara la [guida 03](03-indici-ed-explain.md): gli indici influenzano *quante righe* vengono bloccate da una transazione, quindi la velocità di una query e la concorrenza sono legate. Le procedure della [guida 04](04-programmabilita-routine-trigger-eventi.md) racchiuderanno transazioni complete in un'unica chiamata.

```mermaid
stateDiagram-v2
    [*] --> Attiva: START TRANSACTION
    Attiva --> Attiva: INSERT / UPDATE / DELETE
    Attiva --> Confermata: COMMIT
    Attiva --> Annullata: ROLLBACK
    Attiva --> Annullata: errore grave / deadlock / crash
    Confermata --> [*]
    Annullata --> [*]
```

## 1. Le proprietà ACID

| Lettera | Proprietà | Significato | Esempio |
|---|---|---|---|
| **A** | Atomicità | tutto o niente | inserimento riga e scarico magazzino insieme |
| **C** | Consistenza | dopo la transazione i vincoli sono rispettati | `giacenza >= 0`, chiavi esterne valide |
| **I** | Isolamento | transazioni concorrenti non si "vedono" a metà | due clienti che comprano l'ultimo pezzo |
| **D** | Durabilità | dopo il `COMMIT` i dati sopravvivono a un crash | log di transazione (*redo log*) su disco |

Le transazioni richiedono un motore che le supporti: in MySQL/MariaDB **InnoDB** (usato dallo schema del Negozio, `ENGINE=InnoDB`). Il vecchio MyISAM non le supporta.

## 2. I comandi

| Comando | Effetto |
|---|---|
| `START TRANSACTION` (o `BEGIN`) | apre la transazione |
| `COMMIT` | rende definitive le modifiche |
| `ROLLBACK` | annulla tutte le modifiche dall'inizio della transazione |
| `SAVEPOINT nome` | segna un punto intermedio |
| `ROLLBACK TO SAVEPOINT nome` | annulla solo fino a quel punto |
| `RELEASE SAVEPOINT nome` | elimina il punto di salvataggio |
| `SET autocommit = 0` | disattiva la conferma automatica |

Per default MySQL funziona in **autocommit**: ogni istruzione è una transazione a sé, confermata subito.

```sql
SELECT @@autocommit;
```

```text
+--------------+
| @@autocommit |
+--------------+
|            1 |
+--------------+
1 row in set (0.00 sec)
```

### Esempio completo con SAVEPOINT

Aggiungiamo due prodotti all'ordine 11 (cliente 8, che contiene già 5 Cavi USB-C), poi sbagliamo un terzo inserimento e lo annulliamo senza perdere i primi due.

```sql
START TRANSACTION;
INSERT INTO dettaglio_ordini VALUES (11, 2, 1, 19.90);   -- mouse
INSERT INTO dettaglio_ordini VALUES (11, 3, 1, 59.90);   -- tastiera
SAVEPOINT dopo_mouse_tastiera;                           -- punto sicuro
INSERT INTO dettaglio_ordini VALUES (11, 14, 9, 49.90);  -- errore: 9 cuffie!
ROLLBACK TO SAVEPOINT dopo_mouse_tastiera;               -- annulla solo l'ultimo INSERT
COMMIT;                                                  -- conferma i primi due
SELECT * FROM dettaglio_ordini WHERE id_ordine = 11 ORDER BY id_prodotto;
```

```text
+-----------+-------------+----------+-----------------+
| id_ordine | id_prodotto | quantita | prezzo_unitario |
+-----------+-------------+----------+-----------------+
|        11 |           2 |        1 |           19.90 |
|        11 |           3 |        1 |           59.90 |
|        11 |          13 |        5 |            7.90 |
+-----------+-------------+----------+-----------------+
3 rows in set (0.00 sec)
```

```mermaid
sequenceDiagram
    participant C as Client
    participant DB as InnoDB
    C->>DB: START TRANSACTION
    C->>DB: INSERT (11,2) / INSERT (11,3)
    C->>DB: SAVEPOINT dopo_mouse_tastiera
    C->>DB: INSERT (11,14,9)
    C->>DB: ROLLBACK TO SAVEPOINT
    C->>DB: COMMIT
    DB-->>C: 2 righe rese definitive
```

> **Best practice**
> Tieni le transazioni **brevi**: nessuna attesa dell'utente tra `START TRANSACTION` e `COMMIT`. Una transazione lunga mantiene lock e rallenta tutti gli altri. Gestisci sempre nel codice applicativo il ramo di errore con `ROLLBACK`.

> **Errori comuni**
> 1. Dimenticare il `COMMIT`: la sessione vede le modifiche, ma le altre no, e alla chiusura della connessione vanno perse.
> 2. Credere che `ROLLBACK` annulli anche `CREATE`, `ALTER`, `DROP`, `TRUNCATE`: queste istruzioni DDL causano un **commit implicito** e non sono annullabili.
> 3. Usare tabelle MyISAM: `ROLLBACK` non produce errori ma **non annulla nulla** (`Warning 1196: Some non-transactional changed tables couldn't be rolled back`).

### Come InnoDB mantiene le promesse: undo log, redo log, MVCC

Le proprietà ACID non sono magia: derivano da meccanismi precisi.

| Meccanismo | Che cosa memorizza | Garantisce |
|---|---|---|
| **Undo log** | il valore *precedente* di ogni riga modificata | `ROLLBACK` (atomicità) e letture coerenti |
| **Redo log** (*write-ahead log*) | le modifiche *prima* che arrivino sulle pagine dati | recupero dopo un crash (durabilità) |
| **Lock di riga** | quali righe sono in uso da una transazione | isolamento nelle scritture |
| **MVCC** (*Multi-Version Concurrency Control*) | più versioni della stessa riga, ricostruite dall'undo log | isolamento nelle letture **senza bloccare** |

L'idea della **MVCC** è che chi legge non debba aspettare chi scrive: quando A modifica la giacenza del Mouse da 50 a 49 ma non ha ancora fatto `COMMIT`, B continua a vedere la versione "50" ricostruita dall'undo log. Per questo le `SELECT` normali in InnoDB non si bloccano e la concorrenza è alta. I lock servono solo quando due transazioni vogliono **scrivere** la stessa riga.

La durabilità dipende anche dal parametro `innodb_flush_log_at_trx_commit`: con il valore `1` (default) il redo log viene scritto su disco a ogni `COMMIT`, e nemmeno un'interruzione di corrente fa perdere una transazione confermata; con `0` o `2` si guadagna velocità accettando di poter perdere gli ultimi secondi di transazioni.

> **Best practice**
> Nelle applicazioni disattiva l'autocommit **solo per le operazioni che lo richiedono** e racchiudi ogni unità di lavoro in un blocco esplicito (`START TRANSACTION ... COMMIT`), con `ROLLBACK` in caso di eccezione. Non lasciare mai transazioni aperte "per comodità" tra una richiesta web e l'altra.

> **Tip & Trick**
> `START TRANSACTION READ ONLY;` dichiara una transazione di sola lettura (più economica e utile per report coerenti: tutte le `SELECT` vedono lo stesso snapshot). Per vedere se la sessione ha una transazione aperta, controlla `SELECT @@in_transaction;` (MariaDB) oppure `SHOW ENGINE INNODB STATUS\G` e cerca *TRANSACTIONS*.

### Che cosa succede quando un'istruzione fallisce dentro una transazione

Un errore in una singola istruzione (violazione di vincolo, chiave duplicata) annulla **quella istruzione**, ma *non* l'intera transazione, che resta aperta. Sta al programma decidere se proseguire, tornare a un `SAVEPOINT` o fare `ROLLBACK`. Fa eccezione il deadlock, in cui InnoDB annulla l'intera transazione "vittima".

```sql
START TRANSACTION;
UPDATE prodotti SET giacenza = giacenza - 1 WHERE id_prodotto = 4;   -- il Monitor ha giacenza 0
```

```text
ERROR 3819 (HY000): Check constraint 'prodotti_chk_2' is violated.
```

(In MariaDB il messaggio è `ERROR 4025 (23000): CONSTRAINT `prodotti.giacenza` failed for `negozio`.`prodotti``.) Il vincolo `giacenza >= 0` impedisce la vendita di un prodotto esaurito. La transazione però **è ancora aperta**: eventuali istruzioni precedenti sono ancora sospese e vanno annullate con `ROLLBACK` o confermate consapevolmente. I prodotti con giacenza 0 nel Negozio sono proprio il 4 (Monitor) e il 12 (Zaino):

```text
+-------------+--------------------+----------+
| id_prodotto | nome               | giacenza |
+-------------+--------------------+----------+
|           4 | Monitor 24 pollici |        0 |
|          12 | Zaino da trekking  |        0 |
+-------------+--------------------+----------+
2 rows in set (0.00 sec)
```

> **Errori comuni**
> 1. Credere che un errore SQL chiuda la transazione e proseguire con altre istruzioni, confermando poi con `COMMIT`: il risultato è una **conferma parziale** (alcune istruzioni sì, altre no). **Correzione**: controlla l'esito di ogni istruzione; in caso di errore esegui `ROLLBACK` (o `ROLLBACK TO SAVEPOINT`).
> 2. Tornare a un savepoint che non esiste o è già stato rilasciato:
> ```sql
> ROLLBACK TO SAVEPOINT dopo_mouse;
> ```
> ```text
> ERROR 1305 (42000): SAVEPOINT dopo_mouse does not exist
> ```
> **Correzione**: verifica il nome e ricorda che `COMMIT`, `ROLLBACK` e `START TRANSACTION` cancellano tutti i savepoint della transazione.

## 3. Concorrenza e problemi di isolamento

Se molte sessioni lavorano insieme, senza isolamento si verificano anomalie:

| Fenomeno | Descrizione | Esempio |
|---|---|---|
| **Dirty read** (lettura sporca) | si legge un dato modificato da un'altra transazione *non ancora confermata* | A scarica il Mouse (50 → 49) ma poi fa `ROLLBACK`; B ha letto 49 |
| **Non-repeatable read** | rileggendo la stessa riga nella stessa transazione si trova un valore diverso | B legge giacenza 50, A conferma 49, B rilegge 49 |
| **Phantom read** | rieseguendo la stessa query compaiono righe nuove | B conta 3 ordini `in_lavorazione`, A ne inserisce uno e conferma, B ne conta 4 |

### Livelli di isolamento SQL

| Livello | Dirty read | Non-repeatable | Phantom |
|---|---|---|---|
| `READ UNCOMMITTED` | possibile | possibile | possibile |
| `READ COMMITTED` | no | possibile | possibile |
| `REPEATABLE READ` (default InnoDB) | no | no | no* |
| `SERIALIZABLE` | no | no | no |

\* In InnoDB `REPEATABLE READ` evita i fantasmi nelle letture normali grazie a uno *snapshot* della transazione, e con i *gap lock* nelle letture con blocco; lo standard SQL lo permetterebbe.

```sql
SELECT @@transaction_isolation;                          -- MySQL 8 e MariaDB ≥ 11.1 (prima: @@tx_isolation)
SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;  -- cambia il livello per la sessione
```

```text
+-------------------------+
| @@transaction_isolation |
+-------------------------+
| REPEATABLE-READ         |
+-------------------------+
1 row in set (0.00 sec)
```

### Simulazione con due sessioni (REPEATABLE READ)

| Passo | Sessione A | Sessione B |
|---|---|---|
| 1 | `START TRANSACTION;` | `START TRANSACTION;` |
| 2 | | `SELECT giacenza FROM prodotti WHERE id_prodotto=2;` → **50** |
| 3 | `UPDATE prodotti SET giacenza=49 WHERE id_prodotto=2;` | |
| 4 | | `SELECT giacenza ... id_prodotto=2;` → **50** (A non ha ancora confermato) |
| 5 | `COMMIT;` | |
| 6 | | `SELECT giacenza ... id_prodotto=2;` → **50** (snapshot della propria transazione) |
| 7 | | `COMMIT;` poi nuova `SELECT` → **49** |

In `READ COMMITTED` al passo 6 B vedrebbe 49 (non-repeatable read); in `READ UNCOMMITTED` B vedrebbe 49 già al passo 4.

## 4. Lock, `SELECT ... FOR UPDATE` e deadlock

Per garantire l'isolamento InnoDB usa **lock a livello di riga**. Per leggere una riga che si intende modificare subito dopo, bloccandola per gli altri:

```sql
START TRANSACTION;
SELECT giacenza FROM prodotti WHERE id_prodotto = 2 FOR UPDATE;  -- blocca la riga del Mouse
UPDATE prodotti SET giacenza = giacenza - 1 WHERE id_prodotto = 2;
COMMIT;                                                          -- rilascia il lock
```

Senza `FOR UPDATE`, due sessioni potrebbero leggere entrambe 1 come giacenza e vendere lo stesso ultimo pezzo (*lost update*). Alternativa più semplice: un solo `UPDATE ... SET giacenza = giacenza - 1 WHERE id_prodotto = 2 AND giacenza > 0`, atomico per natura.

### Deadlock (cenni)

Un **deadlock** si ha quando due transazioni si attendono a vicenda:

| Passo | Sessione A | Sessione B |
|---|---|---|
| 1 | `UPDATE prodotti SET giacenza=giacenza-1 WHERE id_prodotto=2;` | |
| 2 | | `UPDATE prodotti SET giacenza=giacenza-1 WHERE id_prodotto=5;` |
| 3 | `UPDATE ... WHERE id_prodotto=5;` (attende B) | |
| 4 | | `UPDATE ... WHERE id_prodotto=2;` (attende A: **ciclo**) |

InnoDB lo rileva e annulla una delle due (la "vittima"):

```text
ERROR 1213 (40001): Deadlock found when trying to get lock; try restarting transaction
```

Se invece la sessione attende troppo un lock (nessun ciclo): `ERROR 1205 (HY000): Lock wait timeout exceeded; try restarting transaction`.

> **Tip & Trick**
> Per ridurre i deadlock acquisisci le risorse **sempre nello stesso ordine** (es. prodotti per `id_prodotto` crescente) e prevedi nell'applicazione un nuovo tentativo dopo l'errore 1213. Per diagnosticare: `SHOW ENGINE INNODB STATUS\G` (sezione *LATEST DETECTED DEADLOCK*).

### Lost update: un esempio numerico

Il Mouse ha giacenza 50. Due clienti, A e B, acquistano rispettivamente 2 e 3 pezzi nello stesso istante. Se ciascuno **legge** il valore, lo elabora nell'applicazione e **scrive** il risultato, può accadere:

| Istante | A | B | Giacenza nel DB |
|---|---|---|---|
| 1 | legge 50 | | 50 |
| 2 | | legge 50 | 50 |
| 3 | scrive 50 − 2 = 48 | | 48 |
| 4 | | scrive 50 − 3 = 47 | **47** (corretto: 45) |

L'aggiornamento di A è andato perso. Si hanno tre rimedi, dal più semplice al più generale:

| Soluzione | Esempio | Quando |
|---|---|---|
| Aggiornamento relativo atomico | `UPDATE prodotti SET giacenza = giacenza - 3 WHERE id_prodotto = 2 AND giacenza >= 3;` | calcoli semplici su una riga (consigliato) |
| Lock pessimistico | `SELECT ... FOR UPDATE` dentro una transazione | logica complessa tra lettura e scrittura |
| Lock ottimistico | colonna `versione`: `UPDATE ... WHERE id = ? AND versione = ?`; se 0 righe modificate, riprova | conflitti rari, transazioni lunghe |

La prima soluzione è sempre atomica: la lettura e la scrittura avvengono dentro la stessa istruzione e InnoDB blocca la riga per la sua durata. Il controllo `AND giacenza >= 3` evita giacenze negative; il programma verifica `ROW_COUNT()` (0 righe = vendita rifiutata).

### Lock condivisi ed esclusivi

| Tipo | Istruzione | Altre sessioni possono... |
|---|---|---|
| Condiviso (*shared*, S) | `SELECT ... FOR SHARE` (MySQL 8; `LOCK IN SHARE MODE` in MariaDB) | leggere con lock condiviso, ma non scrivere |
| Esclusivo (*exclusive*, X) | `SELECT ... FOR UPDATE`, `UPDATE`, `DELETE` | né scrivere né bloccare in lettura |

InnoDB blocca le righe che **scorre** per trovare quelle da modificare, non solo quelle modificate. Senza un indice adatto, un `UPDATE ... WHERE stato = 'spedito'` su `ordini` (nessun indice su `stato`) deve scorrere tutta la tabella, bloccando potenzialmente ogni riga: ecco perché gli indici ([guida 03](03-indici-ed-explain.md)) riducono i conflitti oltre a velocizzare le query. I 3 ordini `in_lavorazione` (9, 11, 14) sono le uniche righe da modificare, ma senza indice il DBMS deve esaminare tutti i 15 ordini.

> **Best practice**
> Racchiudi nella transazione solo le istruzioni strettamente necessarie, prepara i dati *prima* di aprirla e gestisci il ritentativo dopo `ERROR 1213`/`1205` con un numero limitato di tentativi (es. 3) e una breve attesa casuale.

> **Tip & Trick**
> Se una sessione sembra "bloccata", da un'altra connessione usa `SHOW FULL PROCESSLIST;` per trovare la query in attesa e, se necessario, `KILL <id>;`. In MySQL 8 la vista `performance_schema.data_lock_waits` indica chi blocca chi.

> **Errori comuni**
> Lasciare aperta una transazione con un lock (ad esempio una `UPDATE` senza `COMMIT` in una finestra di client dimenticata): le altre sessioni che toccano la stessa riga restano in attesa e dopo `innodb_lock_wait_timeout` (50 secondi) ricevono
> ```text
> ERROR 1205 (HY000): Lock wait timeout exceeded; try restarting transaction
> ```
> **Correzione**: chiudi (`COMMIT`/`ROLLBACK`) o termina (`KILL`) la sessione che detiene il lock, e riduci la durata delle transazioni.

> **Differenze tra DBMS**
> PostgreSQL ha come default `READ COMMITTED` (InnoDB: `REPEATABLE READ`) e non implementa `READ UNCOMMITTED` (si comporta come `READ COMMITTED`). SQLite permette un solo scrittore alla volta sull'intero database. In PostgreSQL anche il DDL è transazionale (`ROLLBACK` annulla un `CREATE TABLE`), in MySQL no.

---
⬅️ [01 – Le viste](01-viste.md) · ➡️ [03 – Indici ed EXPLAIN](03-indici-ed-explain.md)
