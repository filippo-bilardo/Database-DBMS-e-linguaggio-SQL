# Capitolo 02 – Progettazione del database

Prima di creare le tabelle bisogna decidere **che cosa** memorizzare e **come** organizzarlo. In questo capitolo si parte dai requisiti del Negozio online e si arriva a uno schema relazionale corretto e normalizzato, passando per il modello Entità/Relazione.

## Obiettivi di apprendimento

Al termine del capitolo sarai in grado di:

- analizzare dei requisiti e individuare entità, attributi, chiavi e associazioni;
- stabilire le cardinalità e disegnare diagrammi E/R con Mermaid `erDiagram`;
- descrivere il modello relazionale: relazioni, tuple, chiavi primarie, alternative ed esterne, NULL;
- applicare i vincoli di integrità e scegliere le politiche `ON DELETE`;
- tradurre uno schema E/R in schema relazionale (regole 1:1, 1:N, N:M, entità deboli, generalizzazioni);
- individuare le dipendenze funzionali e normalizzare fino a 1FN, 2FN, 3FN e BCNF.

## Prerequisiti

- [Capitolo 01 – Ambiente e fondamenti](../01-Ambiente-e-fondamenti/README.md): concetti di DBMS e modello relazionale.
- Nessuna conoscenza di SQL avanzato: gli esempi usano solo qualche semplice `SELECT`.

## Mappa del capitolo

```mermaid
flowchart LR
    R[Requisiti] --> G1[Guida 01<br/>Modello E/R]
    G1 --> G2[Guida 02<br/>Modello relazionale]
    G2 --> G3[Guida 03<br/>Traduzione E/R → relazionale]
    G3 --> G4[Guida 04<br/>Normalizzazione]
    G4 --> Q[Quiz 05]
```

| Risorsa | Contenuto |
|---|---|
| [Guida 01 – Modello Entità/Relazione](01-modello-entita-relazione.md) | entità, attributi, chiavi, cardinalità, entità deboli, generalizzazioni |
| [Guida 02 – Modello relazionale, chiavi e vincoli](02-modello-relazionale-chiavi-vincoli.md) | tabelle, PK/FK, NULL, integrità referenziale |
| [Guida 03 – Traduzione E/R → relazionale](03-traduzione-er-relazionale.md) | regole per 1:1, 1:N, N:M, entità deboli, generalizzazioni |
| [Guida 04 – Normalizzazione](04-normalizzazione.md) | dipendenze funzionali, 1FN, 2FN, 3FN, BCNF |
| [Quiz di autovalutazione](05-quiz-di-autovalutazione.md) | 10 domande con soluzioni |
| Esempi (Negozio online) | [01 E/R](esempi/01-er_negozio_online.md) · [02 traduzione](esempi/02-traduzione_negozio_schema.md) · [03 normalizzazione](esempi/03-normalizzazione_ordini_non_normalizzati.md) |
| Esercizi (Biblioteca) | [01 E/R](esercizi/01-er_biblioteca_base.md) · [02 schema relazionale](esercizi/02-schema_relazionale_biblioteca.md) · [03 normalizzazione](esercizi/03-normalizzazione_biblioteca.md) |
| Soluzioni | [Appendice: soluzioni capitolo 02](../appendici/soluzioni/02-progettazione-del-database.md) |

## Lo schema del Negozio online

Il risultato del capitolo è lo schema usato in tutto il corso (script in `database-esempio/`):

```mermaid
erDiagram
    categorie ||--o{ prodotti : id_categoria
    clienti ||--o{ ordini : id_cliente
    clienti ||--o{ recensioni : id_cliente
    prodotti ||--o{ recensioni : id_prodotto
    ordini ||--|{ dettaglio_ordini : id_ordine
    prodotti ||--o{ dettaglio_ordini : id_prodotto
```

## Sintesi

1. La progettazione procede in tre fasi: **concettuale** (E/R), **logica** (relazionale), **fisica** (SQL).
2. Le **entità** hanno attributi e una chiave; le **associazioni** hanno cardinalità (min, max) e talvolta attributi propri.
3. Una **chiave primaria** identifica ogni riga e non è mai NULL; le **chiavi esterne** realizzano i legami e garantiscono l'integrità referenziale, con politiche `RESTRICT`, `CASCADE`, `SET NULL`.
4. Traduzione: entità → tabelle; **1:N** → FK sul lato "molti"; **N:M** → tabella ponte con le due FK; **1:1** → FK `UNIQUE` o fusione; entità debole → PK composta con quella dell'entità forte.
5. Le **dipendenze funzionali** descrivono ciò che i requisiti impongono (`X → Y`) e guidano la normalizzazione.
6. **1FN**: valori atomici; **2FN**: niente dipendenze parziali dalla chiave; **3FN**: niente dipendenze transitive; **BCNF**: ogni determinante è superchiave.
7. Normalizzare elimina ridondanze e anomalie di inserimento, aggiornamento e cancellazione; la denormalizzazione è un'eccezione motivata dalle prestazioni.
8. Il Negozio online (6 tabelle) è in 3FN/BCNF.

## Prossimo capitolo

Nel [capitolo 03 – DDL e integrità referenziale](../03-DDL-e-integrita-referenziale/README.md) trasformeremo lo schema relazionale in vere tabelle con `CREATE TABLE`, tipi di dato, `PRIMARY KEY`, `FOREIGN KEY` e vincoli.
