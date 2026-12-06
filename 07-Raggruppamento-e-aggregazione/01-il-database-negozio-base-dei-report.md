# 01 – Il database Negozio: la base dei nostri report

## Perché partire dai dati

Un database contiene migliaia o milioni di righe, ma nessuno le legge una per una: chi gestisce un negozio vuole sapere *quanto ha incassato questo mese*, *quali clienti comprano di più*, *quali prodotti non si vendono*. Sono domande che non hanno come risposta una riga della tabella, ma un **numero ricavato da molte righe**. L'aggregazione è lo strumento di SQL che trasforma i dati elementari in informazione sintetica, ed è ciò che distingue un semplice elenco da un **report**.

Per imparare ad aggregare serve però un terreno di prova adeguato. Una tabella con tre righe tutte diverse non mostrerebbe nessun problema reale: servono duplicati (per capire `DISTINCT` e i gruppi), valori `NULL` (per capire come le funzioni li trattano), categorie con tanti e con pochi elementi, clienti che non hanno mai ordinato, prodotti mai venduti. Il Negozio online, che accompagna il corso dal capitolo 4, è stato costruito apposta con questi casi limite.

Pensa a un registro di cassa: ogni scontrino è una riga di `ordini` e le sue voci sono le righe di `dettaglio_ordini`. A fine giornata il commerciante non rilegge gli scontrini, ma somma gli incassi, magari divisi per reparto. Nel resto del capitolo faremo lo stesso con SQL. Questa guida è il **punto di partenza comune**: fissa schema, dimensioni e definizioni. La [guida 02](02-funzioni-di-aggregazione.md) introdurrà le funzioni che riassumono una tabella intera, la [03](03-group-by-having-rollup.md) i raggruppamenti, la [04](04-report-completi-sul-negozio.md) i report completi e la [05](05-funzioni-finestra.md) le funzioni finestra.

In questo capitolo impariamo a **riassumere** i dati: contare, sommare, calcolare medie, raggruppare. Per farlo servono tabelle con abbastanza righe, con valori `NULL` e con duplicati. Useremo quindi per tutta la guida lo scenario **Negozio online** introdotto nei capitoli precedenti. Prima di scrivere query di aggregazione ripassiamone struttura e contenuto.

## 1.1 Come caricare il database

Lo schema e i dati sono nei file della cartella `database-esempio/` alla radice del corso:

- [`negozio_schema.sql`](../database-esempio/negozio_schema.sql): crea il database `negozio`, le sei tabelle e i vincoli; alla fine esegue `SOURCE negozio_dati.sql;`
- [`negozio_dati.sql`](../database-esempio/negozio_dati.sql): contiene gli `INSERT` di tutte le righe.

Dal client a riga di comando, posizionati nella cartella `database-esempio/` ed esegui:

```bash
mysql -u root -p < negozio_schema.sql
mysql -u root -p negozio
```

> **Tip & Trick** – Se `SOURCE` non trova il file, il motivo è quasi sempre la cartella corrente: lancia `mysql` dalla cartella che contiene `negozio_dati.sql` oppure usa il percorso assoluto.

## 1.2 Le tabelle e le relazioni

```mermaid
erDiagram
    categorie ||--o{ prodotti : "classifica"
    clienti ||--o{ ordini : "effettua"
    ordini ||--|{ dettaglio_ordini : "contiene"
    prodotti ||--o{ dettaglio_ordini : "compare in"
    clienti ||--o{ recensioni : "scrive"
    prodotti ||--o{ recensioni : "riceve"
    categorie { int id_categoria PK
        varchar nome }
    clienti { int id_cliente PK
        varchar nome
        varchar cognome
        varchar email
        varchar citta "NULL ammesso"
        date data_iscrizione }
    prodotti { int id_prodotto PK
        varchar nome
        int id_categoria FK "NULL ammesso"
        decimal prezzo
        int giacenza }
    ordini { int id_ordine PK
        int id_cliente FK
        date data_ordine
        enum stato }
    dettaglio_ordini { int id_ordine PK
        int id_prodotto PK
        int quantita
        decimal prezzo_unitario }
    recensioni { int id_recensione PK
        int id_prodotto FK
        int id_cliente FK
        tinyint voto
        varchar commento "NULL ammesso" }
```

| Tabella | Contenuto | Chiave primaria | Chiavi esterne |
|---|---|---|---|
| `categorie` | Categorie merceologiche | `id_categoria` | – |
| `clienti` | Anagrafica clienti (`citta` può essere `NULL`) | `id_cliente` | – |
| `prodotti` | Catalogo (`id_categoria` può essere `NULL`) | `id_prodotto` | `id_categoria` → `categorie` |
| `ordini` | Testata dell'ordine con `stato` | `id_ordine` | `id_cliente` → `clienti` |
| `dettaglio_ordini` | Righe d'ordine: quantità e prezzo applicato | (`id_ordine`, `id_prodotto`) | → `ordini`, → `prodotti` |
| `recensioni` | Voti da 1 a 5, `commento` può essere `NULL` | `id_recensione` | → `prodotti`, → `clienti` |

Nota: `dettaglio_ordini.prezzo_unitario` è il prezzo **al momento dell'acquisto** e può differire da `prodotti.prezzo`. Per calcolare un fatturato si usa sempre il primo.

## 1.3 Quante righe abbiamo? (conteggi calcolati)

Usiamo subito `COUNT(*)`, la funzione che conta le righe, per verificare il caricamento:

```sql
SELECT 'categorie' AS tabella, COUNT(*) AS righe FROM categorie
UNION ALL SELECT 'clienti', COUNT(*) FROM clienti
UNION ALL SELECT 'prodotti', COUNT(*) FROM prodotti
UNION ALL SELECT 'ordini', COUNT(*) FROM ordini
UNION ALL SELECT 'dettaglio_ordini', COUNT(*) FROM dettaglio_ordini
UNION ALL SELECT 'recensioni', COUNT(*) FROM recensioni;
```

```text
+------------------+-------+
| tabella          | righe |
+------------------+-------+
| categorie        |     5 |
| clienti          |    12 |
| prodotti         |    15 |
| ordini           |    15 |
| dettaglio_ordini |    27 |
| recensioni       |    10 |
+------------------+-------+
6 rows in set (0.00 sec)
```

| Tabella | Righe |
|---|---|
| `categorie` | 5 |
| `clienti` | 12 |
| `prodotti` | 15 |
| `ordini` | 15 |
| `dettaglio_ordini` | 27 |
| `recensioni` | 10 |

Se il tuo database restituisce numeri diversi, il caricamento non è andato a buon fine: ripeti i comandi della sezione 1.1.

## 1.4 Le particolarità dei dati

I dati sono costruiti per mettere alla prova le aggregazioni:

| Particolarità | Dove | Perché è utile |
|---|---|---|
| `NULL` | `clienti.citta` (2 clienti), `prodotti.id_categoria` (il *Poster vintage*), `recensioni.commento` (4 recensioni) | Le funzioni aggregate trattano i `NULL` in modo speciale |
| Duplicati | Nomi *Anna* e *Marco*, cognome *Rossi*, prezzo 19.90 (2 prodotti) | `COUNT(DISTINCT ...)` e raggruppamenti |
| Giacenza 0 | *Monitor 24 pollici*, *Zaino da trekking* | Filtri e somme ponderate |
| Ordine annullato | ordine 6 | Decidere se includerlo nel fatturato |
| Prodotti mai venduti | *Monitor*, *Zaino*, *Poster* | `LEFT JOIN` e conteggi a zero |
| Clienti senza ordini | 3 clienti | Report con valori a zero |

Gli ordini per stato sono:

```sql
SELECT stato, COUNT(*) AS n FROM ordini GROUP BY stato ORDER BY n DESC, stato;
```

```text
+----------------+---+
| stato          | n |
+----------------+---+
| consegnato     | 8 |
| in_lavorazione | 3 |
| spedito        | 3 |
| annullato      | 1 |
+----------------+---+
4 rows in set (0.00 sec)
```

Il totale delle righe d'ordine, ignorando lo stato, vale **2848.3** euro; escludendo l'ordine annullato scende a **2798.4** euro. Nei report useremo la seconda definizione di *fatturato*.

> **Best practice** – Prima di creare un report, definisci per iscritto che cosa vuol dire ogni misura (fatturato = somma di `quantita * prezzo_unitario` degli ordini non annullati). Due colleghi con definizioni diverse otterranno numeri diversi dalla stessa query.

> **Differenze tra DBMS** – Gli script del corso usano `AUTO_INCREMENT`, `ENUM` ed `ENGINE=InnoDB`, tipici di MariaDB/MySQL. In PostgreSQL si usano `SERIAL`/`IDENTITY` e un tipo `ENUM` creato con `CREATE TYPE`; in SQLite `INTEGER PRIMARY KEY` e `CHECK`. Le query di aggregazione del capitolo, invece, sono quasi identiche ovunque.

## 1.5 Come "leggere" il modello per costruire i report

Le tabelle del Negozio hanno due ruoli diversi, e riconoscerli aiuta a scrivere query corrette:

| Ruolo | Tabelle | Cosa contengono | Esempio di misura |
|---|---|---|---|
| **Anagrafiche** (dimensioni) | `clienti`, `prodotti`, `categorie` | Le "cose" per cui raggruppiamo | per cliente, per categoria |
| **Eventi** (fatti) | `ordini`, `dettaglio_ordini`, `recensioni` | Ciò che accade e si può misurare | fatturato, pezzi venduti, voto |

Un report quasi sempre unisce un fatto con una o più anagrafiche (`JOIN`), raggruppa per le colonne dell'anagrafica (`GROUP BY`) e applica una aggregata alla misura. La granularità del fatto è importante: `ordini` ha una riga per ordine, `dettaglio_ordini` una riga per *prodotto in ordine*. Se vuoi contare ordini partendo da `dettaglio_ordini` dovrai usare `COUNT(DISTINCT id_ordine)`.

```mermaid
flowchart LR
    A[Anagrafiche<br/>clienti, prodotti, categorie] -->|JOIN| R[Righe collegate]
    F[Fatti<br/>ordini, dettaglio_ordini, recensioni] -->|JOIN| R
    R -->|GROUP BY| G[Gruppi]
    G -->|SUM, COUNT, AVG| X[Report]
```

Verifichiamo con un'unica query alcune proprietà dei dati che ci serviranno nei report:

```sql
SELECT (SELECT COUNT(*) FROM clienti
        WHERE id_cliente NOT IN (SELECT id_cliente FROM ordini)) AS clienti_senza_ordini,
       (SELECT COUNT(*) FROM prodotti WHERE id_categoria IS NULL) AS prodotti_senza_categoria,
       (SELECT MIN(data_ordine) FROM ordini) AS primo_ordine,
       (SELECT MAX(data_ordine) FROM ordini) AS ultimo_ordine;
```

```text
+----------------------+--------------------------+--------------+---------------+
| clienti_senza_ordini | prodotti_senza_categoria | primo_ordine | ultimo_ordine |
+----------------------+--------------------------+--------------+---------------+
|                    3 |                        1 | 2024-01-10   | 2024-07-01    |
+----------------------+--------------------------+--------------+---------------+
1 row in set (0.00 sec)
```

Gli ordini coprono quindi sette mesi, da gennaio a luglio 2024; tre clienti non hanno mai ordinato (`NOT IN` è sicuro qui perché `ordini.id_cliente` è `NOT NULL`) e un prodotto non ha categoria. Sono esattamente i casi in cui un `INNER JOIN` farebbe "sparire" righe dal report.

> **Best practice** – Prima di aggregare, esplora la tabella con poche query di controllo (conteggi, minimo e massimo delle date, presenza di `NULL`). Conoscere la forma dei dati evita di interpretare male i risultati.

> **Tip & Trick** – Nel client `mysql` il comando `DESCRIBE dettaglio_ordini;` (o `SHOW CREATE TABLE dettaglio_ordini\G`) mostra rapidamente colonne, tipi e chiavi senza riaprire lo script; `SHOW TABLES;` elenca le sei tabelle e conferma il caricamento.

> **Errori comuni** – Interrogare il database prima di averlo creato o dopo aver scelto quello sbagliato.
> ```sql
> SELECT COUNT(*) FROM clienti;
> ```
> ```text
> ERROR 1046 (3D000): No database selected
> ```
> Se il database non esiste: `ERROR 1049 (42000): Unknown database 'negozio'`. **Correzione:** esegui prima `negozio_schema.sql`, poi `USE negozio;`.

> **Errori comuni** – Rieseguire `negozio_dati.sql` su un database già popolato.
> ```text
> ERROR 1062 (23000): Duplicate entry '1' for key 'PRIMARY'
> ```
> **Correzione:** ricrea tutto rieseguendo `negozio_schema.sql`, che inizia con `DROP DATABASE IF EXISTS negozio;` e carica di nuovo i dati.

---
[Capitolo 07](README.md) · Successiva: [02 – Funzioni di aggregazione](02-funzioni-di-aggregazione.md)
