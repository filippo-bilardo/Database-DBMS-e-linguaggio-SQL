# Capitolo 8 – Argomenti avanzati

Dopo aver imparato a progettare, popolare e interrogare un database, questo capitolo affronta ciò che serve per usarlo **in modo affidabile, veloce e sicuro** in un sistema reale: viste, transazioni, indici, codice nel database, sicurezza e un primo sguardo oltre il modello relazionale.

## Obiettivi di apprendimento

Al termine del capitolo sarai in grado di:

- creare e usare **viste**, anche aggiornabili con `WITH CHECK OPTION`, per semplificare query e nascondere dati;
- raggruppare istruzioni in **transazioni** (`START TRANSACTION`, `COMMIT`, `ROLLBACK`, `SAVEPOINT`) spiegando le proprietà **ACID**;
- distinguere i **livelli di isolamento** e i fenomeni di concorrenza (dirty read, non-repeatable read, phantom) e riconoscere un **deadlock**;
- creare **indici** (semplici e composti), leggere un piano `EXPLAIN` e sapere **quando non usarli**;
- scrivere **stored procedure, funzioni, trigger ed eventi** di base;
- gestire **utenti e privilegi** (`CREATE USER`, `GRANT`, `REVOKE`) con il principio del minimo privilegio;
- difendersi dalla **SQL injection** con i prepared statement ed effettuare **backup** con `mysqldump`;
- usare il tipo **JSON** e collocare il modello relazionale rispetto ai database NoSQL.

## Prerequisiti

- Schema e dati del **Negozio online** ([schema](../database-esempio/negozio_schema.sql), [dati](../database-esempio/negozio_dati.sql)).
- Capitoli precedenti: DDL e vincoli (cap. 3), modifica dei dati (cap. 4), `SELECT`, join e sottoquery (cap. 5–6), `GROUP BY` e aggregazioni (cap. 7).

## Mappa del capitolo

```mermaid
flowchart LR
    V["01 Viste"] --> T["02 Transazioni"]
    T --> I["03 Indici ed EXPLAIN"]
    I --> P["04 Routine, trigger, eventi"]
    P --> S["05 Sicurezza e backup"]
    S --> N["06 NoSQL e JSON"]
    N --> Q["07 Quiz"]
```

| Guida | Contenuto | Parole chiave |
|---|---|---|
| [01 – Le viste](01-viste.md) | tabelle virtuali, privacy, viste aggiornabili | `CREATE VIEW`, `WITH CHECK OPTION` |
| [02 – Le transazioni](02-transazioni.md) | ACID, savepoint, isolamento, deadlock | `COMMIT`, `ROLLBACK`, `FOR UPDATE` |
| [03 – Indici ed EXPLAIN](03-indici-ed-explain.md) | B-tree, composti, sargability, piani di esecuzione | `CREATE INDEX`, `EXPLAIN`, `type`, `key` |
| [04 – Routine, trigger, eventi](04-programmabilita-routine-trigger-eventi.md) | codice salvato nel database | `PROCEDURE`, `FUNCTION`, `TRIGGER`, `EVENT` |
| [05 – Sicurezza e backup](05-sicurezza-e-backup.md) | utenti, privilegi, injection, dump | `GRANT`, `REVOKE`, `PREPARE`, `mysqldump` |
| [06 – NoSQL e JSON](06-nosql-e-json.md) | famiglie NoSQL, colonne JSON | `JSON_EXTRACT`, `JSON_SET` |
| [07 – Quiz di autovalutazione](07-quiz-di-autovalutazione.md) | 10 domande con soluzioni | |

Materiali collegati:

- **Esempi svolti**: [01 vista](esempi/01-vista_riepilogo_ordini.md) · [02 indici ed EXPLAIN](esempi/02-indici_explain.md) · [03 transazione](esempi/03-transazione_trasferimento.md)
- **Esercizi** (scenario Biblioteca): [base](esercizi/01-livello-base.md) · [intermedio](esercizi/02-livello-intermedio.md) · [avanzato](esercizi/03-livello-avanzato.md)
- **Soluzioni**: [appendici/soluzioni/08-argomenti-avanzati.md](../appendici/soluzioni/08-argomenti-avanzati.md)

> **Nota sugli output.** Le `SELECT` sul Negozio mostrano risultati calcolati sui dati dello script. Gli output di `EXPLAIN` sono scritti a mano per un piano tipico: su tabelle di 15 righe l'ottimizzatore reale può scegliere piani diversi; contano la lettura delle colonne e il ragionamento.

## Sintesi

1. Una **vista** è una `SELECT` con nome: semplifica le query, centralizza le formule e nasconde colonne riservate; con `WITH CHECK OPTION` protegge le scritture.
2. Una **transazione** rende un gruppo di istruzioni atomico: ACID = Atomicità, Consistenza, Isolamento, Durabilità. Usa `COMMIT`/`ROLLBACK`, `SAVEPOINT` per annullamenti parziali e tienila breve.
3. I **livelli di isolamento** bilanciano correttezza e concorrenza (default InnoDB: `REPEATABLE READ`); i **deadlock** si prevengono accedendo alle risorse in ordine costante e ritentando.
4. Un **indice B-tree** accelera `=`, intervalli, `ORDER BY` e prefissi `LIKE`, ma costa spazio e scritture: non usarlo su tabelle piccole o colonne poco selettive; negli indici composti vale il prefisso più a sinistra.
5. `EXPLAIN` mostra come il DBMS eseguirà la query: guarda `type` (da `const` a `ALL`), `key`, `rows` ed `Extra`; evita funzioni sulle colonne indicizzate.
6. **Procedure, funzioni, trigger ed eventi** portano logica nel database: utili per atomicità, audit e attività periodiche, ma meno portabili e più difficili da testare.
7. **Sicurezza**: utenti dedicati, minimo privilegio con `GRANT`/`REVOKE`, prepared statement contro la SQL injection, backup regolari e *testati* con `mysqldump`.
8. **JSON** e NoSQL sono complementi, non sostituti: il modello relazionale resta la scelta per dati strutturati, collegati e transazionali.

## Dopo il capitolo

Questo è l'ultimo capitolo del corso. Per ripassare e consolidare: le soluzioni degli esercizi in [appendici/soluzioni](../appendici/soluzioni/) e i capitoli precedenti, a partire da [07 – Raggruppamento e aggregazione](../07-Raggruppamento-e-aggregazione/README.md).

---
⬅️ [Capitolo 7 – Raggruppamento e aggregazione](../07-Raggruppamento-e-aggregazione/README.md)
