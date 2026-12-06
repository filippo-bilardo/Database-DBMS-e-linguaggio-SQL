# Capitolo 1 – Ambiente di lavoro e fondamenti

## Obiettivi di apprendimento

Al termine del capitolo sarai in grado di:

- distinguere dato, informazione e conoscenza e spiegare i limiti dell'archiviazione su file;
- descrivere l'architettura client/server di un DBMS e le sue funzioni principali;
- spiegare i tre livelli di astrazione e le proprietà ACID;
- confrontare i modelli gerarchico, reticolare, relazionale e NoSQL;
- installare MariaDB/MySQL (nativo, Docker, Codespaces) e collegarti con il client `mysql`, phpMyAdmin o DBeaver;
- caricare il database `negozio` ed eseguire `SHOW DATABASES`, `USE`, `SHOW TABLES`, `DESCRIBE` e una prima `SELECT`.

## Prerequisiti

Conoscenze di base di informatica (file, cartelle, uso del terminale) e di logica. Nessuna esperienza sui database.

## Mappa del capitolo

| Guida | Contenuto |
|---|---|
| [01 – Dati, informazioni e archivi](01-dati-informazioni-archivi.md) | Dal file system ai database |
| [02 – Il DBMS](02-il-dbms.md) | Architettura, funzioni, livelli di astrazione, ACID |
| [03 – Modelli dei dati](03-modelli-dei-dati.md) | Gerarchico, reticolare, relazionale, NoSQL |
| [04 – Ambiente di lavoro](04-ambiente-di-lavoro.md) | Installazione, Docker, Codespaces, client |
| [05 – Quiz di autovalutazione](05-quiz-di-autovalutazione.md) | 10 domande con soluzioni |

```mermaid
flowchart LR
  G1[01 Dati e archivi] --> G2[02 DBMS] --> G3[03 Modelli] --> G4[04 Ambiente] --> G5[05 Quiz]
```

**Esempi** (con soluzione): [01 – Prima sessione con il client](esempi/01-prima_sessione_client.md), [02 – Avvio con Docker](esempi/02-docker_avvio_mariadb.md), [03 – Esplorare il database](esempi/03-esplorare_il_database.md).
**Esercizi** (scenario *Biblioteca*): [01 – Concetti di base](esercizi/01-concetti_base.md), [02 – Modelli e ambiente](esercizi/02-modelli_e_ambiente.md), [03 – Sfide](esercizi/03-sfide_avanzate.md). Le soluzioni sono in [appendici/soluzioni](../appendici/soluzioni/01-ambiente-e-fondamenti.md).

## Sintesi

1. I file separati causano ridondanza, incoerenza e dipendenza dai programmi; il database integra e condivide i dati.
2. Il **DBMS** si interpone tra applicazioni e dati: definisce, manipola, protegge e rende coerenti i dati.
3. MariaDB/MySQL sono **client/server** (porta 3306) con storage engine **InnoDB**, transazionale.
4. I tre livelli (esterno, logico, fisico) garantiscono l'**indipendenza dei dati**.
5. **ACID**: Atomicità, Consistenza, Isolamento, Durabilità.
6. Il **modello relazionale** (tabelle collegate da valori) è lo standard per dati strutturati; NoSQL risponde a esigenze specifiche.
7. Un ambiente funzionante si ottiene in pochi minuti con **Docker** o **Codespaces**; il client `mysql` è lo strumento base.
8. Comandi di esplorazione: `SHOW DATABASES`, `USE`, `SHOW TABLES`, `DESCRIBE`; script con `source`.

## Prossimo capitolo

➡️ [Capitolo 2 – Progettazione del database](../02-Progettazione-del-database/README.md): impareremo a progettare lo schema con il modello Entità/Relazione.
