# Capitolo 6 – Join e sottoquery

Finora abbiamo interrogato **una tabella alla volta**. Un database relazionale, però, distribuisce le informazioni su più tabelle collegate da chiavi esterne: per rispondere a domande reali ("quali clienti hanno comprato un notebook?", "quali categorie non hanno prodotti?") bisogna **combinare** le tabelle. In questo capitolo impari le due tecniche fondamentali: le **join** e le **sottoquery**.

## Obiettivi di apprendimento

Al termine del capitolo sarai in grado di:

- spiegare il prodotto cartesiano e perché una join senza condizione è quasi sempre un errore;
- scrivere `INNER JOIN`, `LEFT JOIN`, `RIGHT JOIN` e `CROSS JOIN`, con alias di tabella;
- emulare la `FULL OUTER JOIN` in MySQL/MariaDB con `UNION` e riconoscere il supporto nativo di PostgreSQL;
- usare la self join e concatenare join su più tabelle;
- combinare risultati con `UNION`, `UNION ALL`, `INTERSECT`, `EXCEPT`;
- scrivere sottoquery scalari, di lista, correlate e tabelle derivate;
- scegliere fra `IN`, `EXISTS` e `JOIN` motivando la scelta;
- evitare il trabocchetto di `NOT IN` con i `NULL` e usare `ANY`/`ALL`;
- semplificare query complesse con le CTE (`WITH`).

## Prerequisiti

Capitolo 5 (`SELECT`, `WHERE`, `ORDER BY`, `NULL`, `DISTINCT`) e capitolo 3 (chiavi primarie ed esterne). Useremo il database **Negozio online** (`database-esempio/negozio_schema.sql` e `negozio_dati.sql`).

## Mappa del capitolo

| Guida | Argomento |
|---|---|
| [01 – Prodotto cartesiano e INNER JOIN](01-prodotto-cartesiano-e-inner-join.md) | Come si combinano le tabelle, alias, join multiple |
| [02 – Outer join, CROSS JOIN e self join](02-outer-join-cross-join-e-self-join.md) | `LEFT`/`RIGHT`/`FULL`, righe senza corrispondenza, join di una tabella con se stessa |
| [03 – Sottoquery](03-sottoquery.md) | Scalari, di lista, correlate, tabelle derivate |
| [04 – IN, EXISTS, JOIN, NOT IN e ANY/ALL](04-in-exists-join-e-not-in.md) | Confronto fra le alternative e trabocchetto dei `NULL` |
| [05 – Operatori insiemistici e CTE](05-operatori-insiemistici-e-cte.md) | `UNION`, `INTERSECT`, `EXCEPT`, `WITH` |
| [06 – Quiz di autovalutazione](06-quiz-di-autovalutazione.md) | 10 domande con soluzioni |

Esempi svolti: [esempi/](esempi/). Esercizi sul database Biblioteca: [esercizi/](esercizi/) (soluzioni in [appendici](../appendici/soluzioni/06-join-e-sottoquery.md)).

```mermaid
flowchart LR
    A[Più tabelle] --> B[JOIN: colonne affiancate]
    A --> C[Sottoquery: query dentro una query]
    A --> D[UNION/INTERSECT/EXCEPT: righe impilate]
    B --> E[INNER / OUTER / CROSS / self]
    C --> F[scalare / lista / correlata / derivata]
    F --> G[CTE: sottoquery con nome]
```

## Sintesi

1. Il **prodotto cartesiano** accoppia ogni riga di una tabella con ogni riga dell'altra; la condizione `ON` ne seleziona le coppie sensate.
2. `INNER JOIN` tiene solo le righe con corrispondenza; `LEFT`/`RIGHT JOIN` conservano anche quelle senza corrispondenza, riempiendo con `NULL`.
3. Per trovare le righe "orfane" si usa `LEFT JOIN ... WHERE colonna_destra IS NULL`.
4. MySQL/MariaDB non hanno `FULL OUTER JOIN`: si emula con `LEFT JOIN UNION RIGHT JOIN`; PostgreSQL la supporta nativamente.
5. Una **sottoquery** è una `SELECT` annidata: scalare (un valore), di lista (una colonna), correlata (dipende dalla riga esterna), derivata (usata come tabella in `FROM`).
6. `EXISTS` è l'alternativa sicura a `NOT IN`, che con un solo `NULL` nella lista non restituisce mai righe.
7. `UNION` elimina i duplicati, `UNION ALL` no (ed è più veloce); `INTERSECT`/`EXCEPT` sono assenti nelle versioni di MySQL più vecchie (MariaDB li ha da 10.3).
8. Le **CTE** (`WITH`) danno un nome alle sottoquery e rendono le query lunghe leggibili e riutilizzabili.

**Prossimo capitolo:** [07 – Raggruppamento e aggregazione](../07-Raggruppamento-e-aggregazione/README.md), dove `GROUP BY` e `HAVING` completeranno gli strumenti d'analisi.
