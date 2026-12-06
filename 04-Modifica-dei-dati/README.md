# Capitolo 4 – Modifica dei dati

Finora abbiamo creato le strutture (capitolo 3). Ora impariamo a **riempirle e mantenerle**: inserire, aggiornare ed eliminare righe, capire perché a volte il DBMS rifiuta le nostre istruzioni e come rimediare agli errori.

## Obiettivi di apprendimento

Al termine del capitolo sarai in grado di:

- inserire righe con `INSERT` (singola, multi-riga, `INSERT ... SELECT`) e gestire `AUTO_INCREMENT` e `LAST_INSERT_ID()`;
- modificare dati con `UPDATE`, usando espressioni nel `SET` e una `WHERE` precisa;
- riconoscere il rischio di `UPDATE`/`DELETE` senza `WHERE` e usare anteprime con `SELECT` e la modalità *safe-updates*;
- scegliere fra `DELETE`, `TRUNCATE` e `DROP` in base a cosa si vuole eliminare;
- leggere e correggere gli errori di vincolo 1062, 1048, 1451, 1452;
- gestire i conflitti di chiave con `INSERT IGNORE`, `ON DUPLICATE KEY UPDATE` e `REPLACE`, conoscendo gli equivalenti PostgreSQL e SQLite;
- annullare gli errori con le transazioni (`START TRANSACTION`, `COMMIT`, `ROLLBACK`).

## Prerequisiti

- Capitolo 3: `CREATE TABLE`, chiavi primarie ed esterne, vincoli `NOT NULL`, `UNIQUE`, `CHECK`, azioni `ON DELETE`.
- Un database `negozio` caricato con gli script in [`database-esempio/`](../database-esempio/negozio_schema.sql) (schema e dati).
- Conoscenza elementare di `SELECT ... WHERE` (approfondita nel capitolo 5): qui la usiamo solo per le anteprime.

## Mappa del capitolo

```mermaid
flowchart LR
    G1[01 INSERT] --> G2[02 UPDATE]
    G2 --> G3[03 DELETE / TRUNCATE / DROP]
    G3 --> G4[04 Vincoli, errori, upsert]
    G4 --> G5[05 Transazioni]
    G5 --> Q[06 Quiz]
```

| Contenuto | Argomenti principali |
|---|---|
| [Guida 01 – INSERT](01-insert-inserire-righe.md) | forme di `INSERT`, `DEFAULT`, `INSERT ... SELECT`, `AUTO_INCREMENT`, `LAST_INSERT_ID()` |
| [Guida 02 – UPDATE](02-update-modificare-righe.md) | `SET` con espressioni, `WHERE`, `UPDATE` senza `WHERE`, safe-updates, `UPDATE` con join |
| [Guida 03 – DELETE, TRUNCATE, DROP](03-delete-truncate-drop.md) | tre modi di eliminare, `ON DELETE`, tabella comparativa |
| [Guida 04 – Vincoli, errori e upsert](04-vincoli-errori-e-upsert.md) | errori 1062/1048/1451/1452, `IGNORE`, `ON DUPLICATE KEY UPDATE`, `REPLACE`, PostgreSQL/SQLite |
| [Guida 05 – Transazioni](05-transazioni-per-annullare-errori.md) | `COMMIT`, `ROLLBACK`, `SAVEPOINT`, cosa non si annulla |
| [Quiz di autovalutazione](06-quiz-di-autovalutazione.md) | 10 domande con soluzioni commentate |

Materiale collegato:

- **Esempi svolti** (scenario Negozio): [01 – Inserimento e verifica](esempi/01-inserimento_e_verifica.md), [02 – UPDATE con WHERE](esempi/02-update_con_where.md), [03 – DELETE e vincoli](esempi/03-delete_e_vincoli.md).
- **Esercizi proposti** (scenario Biblioteca): [base](esercizi/01-livello_base.md), [intermedio](esercizi/02-livello_intermedio.md), [avanzato](esercizi/03-livello_avanzato.md).
- **Soluzioni degli esercizi**: [appendici/soluzioni/04-modifica-dei-dati.md](../appendici/soluzioni/04-modifica-dei-dati.md).

## Sintesi

1. `INSERT`, `UPDATE` e `DELETE` sono istruzioni **DML**: modificano i dati, non la struttura. Indica sempre l'elenco esplicito delle colonne nell'`INSERT`.
2. `INSERT` multi-riga e `INSERT ... SELECT` sono più efficienti e atomici rispetto a molti `INSERT` singoli; `LAST_INSERT_ID()` restituisce l'ultimo id generato **nella propria connessione** (il primo, per gli inserimenti multi-riga).
3. `UPDATE` e `DELETE` senza `WHERE` agiscono su **tutte** le righe: prima una `SELECT` di anteprima, poi la modifica; attiva `--safe-updates` in ambienti delicati.
4. `DELETE` elimina righe (annullabile, rispetta le FK), `TRUNCATE` svuota la tabella (veloce, azzera `AUTO_INCREMENT`, non annullabile), `DROP` elimina anche la struttura.
5. I vincoli proteggono l'integrità: **1062** duplicato, **1048** `NULL` non ammesso, **1452** figlio senza padre, **1451** padre con figli. L'istruzione che li viola fallisce per intero.
6. Per i conflitti di chiave preferisci `ON DUPLICATE KEY UPDATE` (PostgreSQL/SQLite: `ON CONFLICT`); `INSERT IGNORE` nasconde errori, `REPLACE` è un `DELETE` + `INSERT` con effetti collaterali sulle FK.
7. Le **transazioni** (`START TRANSACTION` … `COMMIT`/`ROLLBACK`) rendono più operazioni "tutto o niente" e permettono di annullare un errore, ma non coprono DDL (`TRUNCATE`, `DROP`) né ciò che è già stato confermato.

## Prossimo capitolo

Ora che sai popolare e modificare un database, nel [capitolo 5 – Query di selezione](../05-Query-di-selezione/) imparerai a interrogarlo con `SELECT`, filtri, ordinamenti e funzioni.
