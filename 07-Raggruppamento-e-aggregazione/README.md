# Capitolo 7 – Raggruppamento e aggregazione

Fin qui le query restituivano righe della tabella. In questo capitolo impariamo a **riassumere** i dati: contare, sommare, calcolare medie, suddividere in gruppi e costruire report completi sul database Negozio, fino a un'introduzione alle funzioni finestra.

## Obiettivi di apprendimento

Al termine del capitolo sarai in grado di:

- usare `COUNT`, `SUM`, `AVG`, `MIN` e `MAX` e prevedere il loro comportamento con i valori `NULL`;
- distinguere `COUNT(*)`, `COUNT(colonna)` e `COUNT(DISTINCT colonna)`;
- raggruppare le righe con `GROUP BY` su una o più colonne;
- scegliere tra `WHERE` e `HAVING` conoscendo l'ordine logico di esecuzione di una query;
- spiegare e correggere l'errore 1055 legato a `ONLY_FULL_GROUP_BY`;
- concatenare valori con `GROUP_CONCAT` (e conoscere `STRING_AGG` e `group_concat` di SQLite) e calcolare subtotali con `ROLLUP`;
- costruire report sul Negozio: fatturato per cliente, categoria e mese, prodotti mai venduti, media dei voti;
- usare `RANK`, `ROW_NUMBER`, `SUM() OVER` e `PARTITION BY` per classifiche e totali progressivi.

## Prerequisiti

- Query di selezione: `SELECT`, `WHERE`, `ORDER BY`, `DISTINCT` (capitolo 5).
- `JOIN` (anche `LEFT JOIN`) e sottoquery (capitolo 6).
- Il database Negozio caricato da `database-esempio/negozio_schema.sql` e `negozio_dati.sql`.

## Mappa del capitolo

| Guida | Argomento | Concetti chiave |
|---|---|---|
| [01 – Il database Negozio](01-il-database-negozio-base-dei-report.md) | Riepilogo di tabelle, relazioni, conteggi e particolarità dei dati | Schema, `NULL`, duplicati, definizione di fatturato |
| [02 – Funzioni di aggregazione](02-funzioni-di-aggregazione.md) | `COUNT`, `SUM`, `AVG`, `MIN`, `MAX` | `NULL`, `COUNT(DISTINCT)`, ordine logico |
| [03 – GROUP BY, HAVING e ROLLUP](03-group-by-having-rollup.md) | Gruppi, filtri sui gruppi, errore 1055, `GROUP_CONCAT`, `ROLLUP` | `WHERE` vs `HAVING`, `ONLY_FULL_GROUP_BY` |
| [04 – Report completi sul Negozio](04-report-completi-sul-negozio.md) | Fatturato, prodotti mai venduti, media voti | `LEFT JOIN` + aggregate, fan-out |
| [05 – Funzioni finestra](05-funzioni-finestra.md) | `RANK`, `ROW_NUMBER`, `SUM OVER`, `LAG` | `OVER`, `PARTITION BY` |
| [06 – Quiz di autovalutazione](06-quiz-di-autovalutazione.md) | 10 domande con soluzioni | – |

```mermaid
flowchart LR
    G1[01 Database Negozio] --> G2[02 Funzioni di aggregazione]
    G2 --> G3[03 GROUP BY, HAVING, ROLLUP]
    G3 --> G4[04 Report completi]
    G4 --> G5[05 Funzioni finestra]
    G5 --> G6[06 Quiz]
```

Materiale di pratica:

- [Esempi svolti](esempi/): tre esempi di difficoltà crescente (base, intermedio, avanzato) con traccia, soluzione e output;
- [Esercizi proposti](esercizi/) sullo scenario Biblioteca: [base](esercizi/01-esercizi_base.md), [intermedi](esercizi/02-esercizi_intermedi.md), [avanzati](esercizi/03-esercizi_avanzati.md);
- [Soluzioni degli esercizi](../appendici/soluzioni/07-raggruppamento-e-aggregazione.md) (consultale dopo aver provato).

## Sintesi

1. Le funzioni di aggregazione riducono molte righe a un solo valore e **ignorano i `NULL`**; fa eccezione `COUNT(*)`.
2. `COUNT(*)` conta le righe, `COUNT(colonna)` i valori non `NULL`, `COUNT(DISTINCT colonna)` i valori diversi.
3. `GROUP BY` forma un gruppo per ogni combinazione di valori; la `SELECT` può contenere solo colonne raggruppate e aggregate (altrimenti errore 1055 con `ONLY_FULL_GROUP_BY`).
4. `WHERE` filtra le righe prima del raggruppamento, `HAVING` i gruppi dopo; le aggregate non si usano nel `WHERE`.
5. `GROUP_CONCAT` (MariaDB/MySQL), `STRING_AGG` (PostgreSQL) e `group_concat` (SQLite) uniscono i valori di un gruppo; `WITH ROLLUP` aggiunge subtotali e totale.
6. Nei report si usa `LEFT JOIN` per non perdere le righe senza corrispondenze, `COALESCE` per i `NULL` e attenzione al *fan-out* dei `JOIN` multipli.
7. Le funzioni finestra (`OVER`, `PARTITION BY`) calcolano classifiche e totali progressivi **senza collassare** le righe.

## Prossimo capitolo

Nel [capitolo 8 – Argomenti avanzati](../08-Argomenti-avanzati/) proseguiremo con gli strumenti avanzati per rendere robusti ed efficienti i database e le query costruite finora.
