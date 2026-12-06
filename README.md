# Database, DBMS e linguaggio SQL

Corso in italiano per studenti di scuola secondaria superiore (informatica/telecomunicazioni) e del primo anno universitario. DBMS di riferimento: **MariaDB/MySQL**, con riquadri sulle differenze con PostgreSQL e SQLite.

Obiettivo finale: progettare un database (E/R → relazionale → normalizzato), implementarlo in SQL, interrogarlo, ottimizzarlo e metterlo in sicurezza.

## Capitoli

| N. | Capitolo | Contenuti |
|----|----------|-----------|
| 01 | [Ambiente e fondamenti](01-Ambiente-e-fondamenti/README.md) | Dati e archivi, DBMS, modelli dei dati, installazione (Docker, Codespaces), client |
| 02 | [Progettazione del database](02-Progettazione-del-database/README.md) | Modello E/R, modello relazionale, traduzione, normalizzazione |
| 03 | [DDL e integrità referenziale](03-DDL-e-integrita-referenziale/README.md) | CREATE/ALTER/DROP, tipi, vincoli, chiavi esterne, script completo del Negozio |
| 04 | [Modifica dei dati](04-Modifica-dei-dati/README.md) | INSERT, UPDATE, DELETE, TRUNCATE, upsert, transazioni di base |
| 05 | [Query di selezione](05-Query-di-selezione/README.md) | SELECT, WHERE, NULL, ORDER BY, LIMIT, funzioni |
| 06 | [Join e sottoquery](06-Join-e-sottoquery/README.md) | Join, sottoquery, IN/EXISTS, UNION, CTE |
| 07 | [Raggruppamento e aggregazione](07-Raggruppamento-e-aggregazione/README.md) | Aggregati, GROUP BY, HAVING, ROLLUP, funzioni finestra |
| 08 | [Argomenti avanzati](08-Argomenti-avanzati/README.md) | Viste, transazioni, indici/EXPLAIN, routine, sicurezza, JSON |

## Struttura di ogni capitolo

- `README.md`: obiettivi, prerequisiti, mappa, sintesi.
- Guide `01-…`, `02-…`: teoria (la numerazione riparte da 01 in ogni capitolo); l'ultima è il **quiz** con soluzioni.
- `esempi/`: esempi svolti con SQL commentato e output atteso.
- `esercizi/`: tracce a difficoltà crescente (scenario **Biblioteca**); soluzioni in [`appendici/soluzioni/`](appendici/soluzioni/).

## Database di esempio

Scenario **Negozio online**: [schema](database-esempio/negozio_schema.sql) e [dati](database-esempio/negozio_dati.sql).

```bash
cd database-esempio
mysql -u root -p < negozio_schema.sql
```

## Appendici

- [A – Cheat sheet SQL](appendici/A-cheat-sheet-sql.md)
- [B – Glossario](appendici/B-glossario.md)
- [C – Differenze tra dialetti SQL](appendici/C-differenze-dialetti-sql.md)
- [D – Soluzioni degli esercizi](appendici/soluzioni/)

> Gli output mostrati sono calcolati sui dati dello script; quelli di comandi amministrativi (`SHOW`, `EXPLAIN`, messaggi d'errore) sono attesi e possono variare leggermente con la versione del DBMS.
