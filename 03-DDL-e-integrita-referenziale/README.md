# Capitolo 03 – DDL e integrità referenziale

Finora abbiamo progettato lo schema "sulla carta" (E/R e modello relazionale). In questo capitolo lo realizziamo davvero in **MariaDB/MySQL** con il **DDL** (*Data Definition Language*): creiamo database e tabelle, scegliamo i tipi di dato e dichiariamo i vincoli che proteggono i dati, in particolare le **chiavi esterne**. Alla fine avremo costruito il database **Negozio online** usato nel resto del corso.

## Obiettivi di apprendimento

- Creare, selezionare ed eliminare database e tabelle con `CREATE`, `ALTER`, `DROP`, impostando charset `utf8mb4`.
- Scegliere i tipi di dato appropriati (`INT`, `DECIMAL`, `VARCHAR`, `DATE`, `ENUM`, ...) e conoscere le differenze con PostgreSQL e SQLite (`AUTO_INCREMENT` vs `SERIAL`/`IDENTITY`).
- Dichiarare vincoli: `PRIMARY KEY`, `UNIQUE`, `NOT NULL`, `DEFAULT`, `CHECK`, `FOREIGN KEY`.
- Scegliere le azioni referenziali (`ON DELETE`/`ON UPDATE`: `RESTRICT`, `CASCADE`, `SET NULL`).
- Ispezionare lo schema con `SHOW TABLES`, `DESCRIBE`, `SHOW CREATE TABLE`.
- Distinguere `DELETE`, `TRUNCATE` e `DROP`, e conoscere il ruolo degli indici.
- Riconoscere e correggere gli errori più frequenti: definizione errata di una FK (MariaDB 1005 *errno 150*, MySQL 1215/3780/1824), 1452, 1451, 1062, `CHECK` violato (MySQL 3819, MariaDB 4025).

## Prerequisiti

- Capitolo 01: ambiente MariaDB/MySQL funzionante e uso del client.
- Capitolo 02: modello relazionale, chiavi primarie ed esterne, traduzione E/R → relazionale.

## Mappa del capitolo

| Guida | Contenuto |
|---|---|
| [01 – Database e tabelle](01-database-e-tabelle.md) | `CREATE/ALTER/DROP`, charset, `SHOW`/`DESCRIBE`, `DROP` vs `TRUNCATE` |
| [02 – Tipi di dato](02-tipi-di-dato.md) | numerici, testo, date, `ENUM`, `AUTO_INCREMENT`, differenze fra DBMS |
| [03 – Vincoli](03-vincoli.md) | `NOT NULL`, `DEFAULT`, `PRIMARY KEY`, `UNIQUE`, `CHECK`, indici |
| [04 – Chiavi esterne](04-chiavi-esterne.md) | integrità referenziale, azioni `ON DELETE`/`ON UPDATE`, errori 1005/1451/1452 |
| [05 – Schema Negozio passo-passo](05-schema-negozio-passo-passo.md) | script completo di creazione e popolamento, verifica dei conteggi |
| [06 – Quiz di autovalutazione](06-quiz-di-autovalutazione.md) | 10 domande con soluzioni commentate |

Materiale pratico: [esempi](esempi/01-tabella-fornitori.md) ([02](esempi/02-alter-table-fk-fornitori.md), [03](esempi/03-indirizzi-cascade-e-collaudo.md)) · esercizi sulla Biblioteca ([base](esercizi/01-base.md), [intermedio](esercizi/02-intermedio.md), [avanzato](esercizi/03-avanzato.md)) · [soluzioni](../appendici/soluzioni/03-ddl-e-integrita-referenziale.md).

```mermaid
flowchart LR
    A[01 Database e tabelle] --> B[02 Tipi di dato]
    B --> C[03 Vincoli]
    C --> D[04 Chiavi esterne]
    D --> E[05 Schema Negozio]
    E --> F[06 Quiz]
```

## Sintesi

1. Il **DDL** definisce la struttura (`CREATE`, `ALTER`, `DROP`); il DML ne gestisce il contenuto. Usa `IF [NOT] EXISTS` per script rieseguibili e `utf8mb4` come charset.
2. Il **tipo di dato** è già un vincolo: `DECIMAL` per il denaro, `DATE` per le date, `INT` per le chiavi; `AUTO_INCREMENT` (MySQL) corrisponde a `SERIAL`/`IDENTITY` (PostgreSQL) e a `INTEGER PRIMARY KEY` (SQLite).
3. I **vincoli** (`NOT NULL`, `UNIQUE`, `PRIMARY KEY`, `CHECK`, `DEFAULT`) fanno rispettare le regole al DBMS, indipendentemente dalle applicazioni; dai loro un nome esplicito.
4. Una **chiave esterna** garantisce l'integrità referenziale: impedisce figli orfani (1452) e padri eliminati ancora referenziati (1451).
5. Le **azioni referenziali** (`RESTRICT`, `CASCADE`, `SET NULL`) si scelgono in base al significato dei dati: cascata per le composizioni, `RESTRICT` per i dati storici, `SET NULL` per legami facoltativi.
6. Le tabelle si **creano dal padre al figlio** e si eliminano dal figlio al padre; `TRUNCATE` e `DROP` falliscono su tabelle referenziate.
7. `DELETE` è annullabile e selettivo; `TRUNCATE` è veloce e azzera `AUTO_INCREMENT`; `DROP` elimina anche la struttura.
8. Lo schema **Negozio** conta 6 tabelle e 84 righe (5 + 12 + 15 + 15 + 27 + 10), con `NULL`, duplicati e giacenze a zero per gli esempi dei capitoli successivi.

## Prossimo capitolo

Con lo schema pronto passiamo al DML: nel [Capitolo 04 – Modifica dei dati](../04-Modifica-dei-dati/) impareremo `INSERT`, `UPDATE`, `DELETE` e le transazioni, mettendo alla prova i vincoli appena dichiarati.

➡️ Inizia da [01 – Database e tabelle](01-database-e-tabelle.md).
