# Capitolo 05 – Query di selezione

Dopo aver creato il database (capitolo 03) e averlo popolato (capitolo 04), è il momento di **interrogarlo**. L'istruzione `SELECT` è il cuore di SQL: la useremo in ogni capitolo successivo. In questo capitolo impariamo a leggere i dati di **una sola tabella** in modo preciso; i join arriveranno nel capitolo 06 e il raggruppamento nel 07.

## Obiettivi di apprendimento

Al termine del capitolo sarai in grado di:

- scrivere `SELECT` che proiettano colonne, costanti ed espressioni, assegnando alias leggibili;
- filtrare le righe con `WHERE`, combinando confronti, `AND`/`OR`/`NOT`, `BETWEEN`, `IN`, `LIKE` e (a grandi linee) `REGEXP`;
- spiegare la **logica a tre valori** (`TRUE`/`FALSE`/`UNKNOWN`) e gestire i `NULL` con `IS NULL`, `COALESCE`, `IFNULL`;
- eliminare duplicati con `DISTINCT`, ordinare con `ORDER BY` e limitare/paginare con `LIMIT`/`OFFSET`;
- calcolare colonne condizionali con `CASE`;
- usare le principali funzioni su stringhe, numeri e date in MySQL/MariaDB, riconoscendo le differenze con PostgreSQL e SQLite;
- prevedere il risultato di una query conoscendo l'**ordine logico di esecuzione** delle clausole.

## Prerequisiti

- Capitolo 03: schema del Negozio (`database-esempio/negozio_schema.sql`).
- Capitolo 04: i dati di esempio (`database-esempio/negozio_dati.sql`), con `NULL`, duplicati e prodotti a giacenza 0.
- Saper usare il client `mysql` o uno strumento grafico per eseguire una query.

## Mappa del capitolo

| Guida | Argomento | Concetti chiave |
|-------|-----------|-----------------|
| [01 – SELECT, alias, espressioni e DISTINCT](01-select-alias-espressioni-distinct.md) | Proiezione e calcoli | `SELECT`, `AS`, `CONCAT`, `DISTINCT` |
| [02 – WHERE](02-where-operatori.md) | Selezione delle righe | confronti, `AND/OR/NOT`, `BETWEEN`, `IN`, `LIKE`, `REGEXP` |
| [03 – NULL, logica a tre valori e CASE](03-null-logica-tre-valori.md) | Valori mancanti | `IS NULL`, `COALESCE`, `IFNULL`, `CASE` |
| [04 – ORDER BY, LIMIT e OFFSET](04-order-by-limit-offset.md) | Ordinare e paginare | `ORDER BY`, `LIMIT`, `OFFSET` |
| [05 – Funzioni scalari](05-funzioni-stringa-numeriche-date.md) | Stringhe, numeri, date | `UPPER`, `ROUND`, `DATE_FORMAT`, `DATEDIFF`, `YEAR` |
| [06 – Ordine logico di esecuzione](06-ordine-logico-di-esecuzione.md) | Come ragiona il DBMS | `FROM → WHERE → SELECT → ORDER BY → LIMIT` |
| [07 – Quiz di autovalutazione](07-quiz-di-autovalutazione.md) | Verifica | 10 domande con soluzioni |

Materiale collegato:

- **Esempi svolti** (cartella [`esempi/`](esempi/)): [01](esempi/01-select_where_order.md), [02](esempi/02-null_like_in.md), [03](esempi/03-distinct_case_limit.md).
- **Esercizi proposti** (cartella [`esercizi/`](esercizi/)) sullo scenario *Biblioteca*: [01 base](esercizi/01-base_select_where.md), [02 intermedio](esercizi/02-intermedio_null_in_limit.md), [03 avanzato](esercizi/03-avanzato_case_date.md).
- **Soluzioni**: [appendici/soluzioni/05-query-di-selezione.md](../appendici/soluzioni/05-query-di-selezione.md).

```mermaid
flowchart LR
  G1[01 SELECT e alias] --> G2[02 WHERE]
  G2 --> G3[03 NULL e CASE]
  G3 --> G4[04 ORDER BY e LIMIT]
  G4 --> G5[05 Funzioni]
  G5 --> G6[06 Ordine logico]
  G6 --> Q[07 Quiz]
```

## Sintesi

1. `SELECT … FROM …` **proietta** le colonne; `*` è comodo per esplorare ma da evitare nel codice di produzione. Gli **alias** (`AS`) danno nomi leggibili alle espressioni.
2. `WHERE` **seleziona le righe**: tiene solo quelle per cui la condizione è `TRUE`. `AND` ha precedenza su `OR`: usa le parentesi.
3. `BETWEEN` include gli estremi, `IN` sostituisce una catena di `OR`, `LIKE` usa `%` e `_`; `REGEXP` è per pattern complessi ed è specifico (MySQL).
4. `NULL` significa «sconosciuto»: ogni confronto con `NULL` dà `UNKNOWN` e scarta la riga. Si testa con `IS NULL` e si sostituisce con `COALESCE`; attenzione a `<>` e `NOT IN`.
5. `DISTINCT` toglie le righe duplicate (considerando i `NULL` uguali); senza `ORDER BY` l'ordine delle righe **non è garantito**; per paginare usa `LIMIT … OFFSET …` con un ordinamento univoco.
6. `CASE` introduce logica condizionale nelle query; le funzioni scalari (`CONCAT`, `ROUND`, `DATE_FORMAT`, `DATEDIFF`…) variano molto fra DBMS.
7. L'ordine logico è `FROM → WHERE → SELECT → DISTINCT → ORDER BY → LIMIT`: per questo gli alias non si vedono nel `WHERE` ma sì nell'`ORDER BY`. Evita funzioni sulle colonne nel `WHERE` per non perdere gli indici.

## Prossimo capitolo

Finora abbiamo interrogato una tabella alla volta. Il [capitolo 06 – Join e sottoquery](../06-Join-e-sottoquery/) mostra come combinare dati da più tabelle (clienti + ordini + prodotti), sfruttando le chiavi esterne.
