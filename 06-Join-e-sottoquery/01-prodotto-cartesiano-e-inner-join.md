# 01 – Prodotto cartesiano e INNER JOIN

## Introduzione

Il modello relazionale nasce da un'idea precisa: **non ripetere mai la stessa informazione in più punti**. Per questo, nel Negozio, il nome della categoria "Informatica" è scritto una sola volta in `categorie`, mentre ogni prodotto si limita a conservare il numero `id_categoria` come riferimento. È la normalizzazione che hai visto nei capitoli 2 e 3: elimina ridondanze e anomalie di aggiornamento, ma ha un prezzo, perché i dati che ci servono *insieme* si trovano ora in tabelle *diverse*.

Pensa a una rubrica telefonica e a un elenco di codici postali tenuti su due fogli separati: per scrivere l'indirizzo completo di un amico devi leggere il suo codice nel primo foglio e andare a cercarlo nel secondo. La **join** è esattamente questo "andare a cercare", fatto dal DBMS per tutte le righe contemporaneamente. Senza di essa, un database ben progettato sarebbe quasi inutilizzabile; con essa, la separazione in tabelle diventa invisibile a chi scrive le query.

In questa guida costruiamo il concetto partendo dalla sua forma più grezza, il **prodotto cartesiano**, e vedremo come la condizione di join lo trasforma nell'`INNER JOIN`, l'operazione più usata di tutto SQL. Le guide precedenti (capitolo 5) ti hanno dato `SELECT`, `WHERE` e `NULL` su una sola tabella: qui li userai su più tabelle. Nella [guida 02](02-outer-join-cross-join-e-self-join.md) vedremo cosa fare delle righe che la `INNER JOIN` scarta, e nella [guida 03](03-sottoquery.md) un modo alternativo di combinare le tabelle.

## Definizione rigorosa

In algebra relazionale la **join** di due relazioni *R* e *S* con condizione *θ* è la selezione σ<sub>θ</sub> applicata al prodotto cartesiano *R × S*:

> R ⨝<sub>θ</sub> S = σ<sub>θ</sub>(R × S)

Quando θ è un'uguaglianza fra chiave esterna e chiave primaria si parla di **equi-join** (è il caso di quasi tutte le join); con altri operatori (`<`, `>`, `<>`, `BETWEEN`) di **theta-join**. In SQL la condizione si scrive nella clausola `ON`. Il DBMS **non** costruisce davvero il prodotto cartesiano per poi filtrarlo (sarebbe lentissimo): l'ottimizzatore sceglie un algoritmo (nested loop con indice, hash join, merge join) che produce lo stesso risultato in modo efficiente. Dal punto di vista logico, però, ragionare con "prodotto + filtro" ti permette di prevedere sempre il risultato corretto.

## Perché servono le join

Nel Negozio, la tabella `prodotti` contiene solo `id_categoria` (un numero), mentre il nome della categoria sta in `categorie`. Per mostrare "Notebook 15 pollici – Informatica" occorre **collegare** le due tabelle attraverso la chiave esterna: questa operazione si chiama **join**.

## Il prodotto cartesiano

Il **prodotto cartesiano** di due tabelle è l'insieme di *tutte* le coppie (riga della prima, riga della seconda). Con *m* e *n* righe produce *m × n* righe.

```sql
SELECT COUNT(*) AS righe
FROM categorie CROSS JOIN prodotti;   -- 5 categorie x 15 prodotti
```

```text
+-------+
| righe |
+-------+
|    75 |
+-------+
1 row in set (0.00 sec)
```

La sintassi "storica" elenca le tabelle separate da virgola; limitiamoci a 2 categorie e 2 prodotti:

```sql
SELECT c.nome AS categoria, p.nome AS prodotto
FROM categorie c, prodotti p
WHERE c.id_categoria <= 2 AND p.id_prodotto <= 2
ORDER BY 1, 2;
```

```text
+-------------+---------------------+
| categoria   | prodotto            |
+-------------+---------------------+
| Informatica | Mouse wireless      |
| Informatica | Notebook 15 pollici |
| Libri       | Mouse wireless      |
| Libri       | Notebook 15 pollici |
+-------------+---------------------+
4 rows in set (0.00 sec)
```

Sono 4 coppie, ma "Mouse wireless – Libri" è priva di senso: il prodotto non appartiene a quella categoria. Serve una **condizione di join** che tenga solo le coppie in cui la chiave esterna coincide con la chiave primaria.

```mermaid
flowchart LR
    P[prodotti: 15 righe] --> X((prodotto cartesiano<br/>75 righe))
    C[categorie: 5 righe] --> X
    X -->|ON p.id_categoria = c.id_categoria| R[14 righe sensate]
```

## INNER JOIN

```sql
SELECT p.nome, c.nome AS categoria      -- colonne di tabelle diverse
FROM prodotti AS p                      -- alias "p"
INNER JOIN categorie AS c               -- alias "c"
        ON c.id_categoria = p.id_categoria   -- condizione di join
ORDER BY p.id_prodotto;
```

```text
+----------------------+-------------+
| nome                 | categoria   |
+----------------------+-------------+
| Notebook 15 pollici  | Informatica |
| Mouse wireless       | Informatica |
| Tastiera meccanica   | Informatica |
| Monitor 24 pollici   | Informatica |
| Introduzione a SQL   | Libri       |
| Romanzo giallo       | Libri       |
| Manuale di Python    | Libri       |
| Lampada da scrivania | Casa        |
| Sedia ergonomica     | Casa        |
| Pallone da calcio    | Sport       |
| Racchetta da tennis  | Sport       |
| Zaino da trekking    | Sport       |
| Cavo USB-C           | Informatica |
| Cuffie bluetooth     | Informatica |
+----------------------+-------------+
14 rows in set (0.00 sec)
```

Osserva: i prodotti sono 15 ma il risultato ne ha **14**. "Poster vintage" ha `id_categoria` `NULL`, e `NULL = qualcosa` non è mai vero: nell'`INNER JOIN` quella riga scompare. Anche la categoria "Giochi" (nessun prodotto) non compare. L'`INNER JOIN` tiene **solo le righe con corrispondenza su entrambi i lati**.

| Tabella | Righe totali | Righe nel risultato |
|---|---|---|
| `prodotti` | 15 | 14 (manca il Poster, categoria `NULL`) |
| `categorie` | 5 | 4 (manca Giochi, nessun prodotto) |

### Alias e colonne qualificate

L'alias (`AS p`; `AS` è facoltativo) abbrevisce i nomi e permette di distinguere colonne omonime (qui `nome` esiste in entrambe le tabelle). Quando una colonna è ambigua il DBMS dà errore.

> **Errori comuni – colonna ambigua**
> ```sql
> SELECT nome FROM prodotti p JOIN categorie c ON c.id_categoria = p.id_categoria;
> ```
> `ERROR 1052 (23000): Column 'nome' in field list is ambiguous`
> **Correzione:** qualifica la colonna: `SELECT p.nome ...`.

> **Errori comuni – colonna inesistente nella condizione**
> ```sql
> SELECT p.nome, c.nome
> FROM prodotti p JOIN categorie c ON c.id = p.id_categoria;
> ```
> `ERROR 1054 (42S22): Unknown column 'c.id' in 'on clause'`
> **Correzione:** il nome della chiave primaria è `id_categoria`: `ON c.id_categoria = p.id_categoria`. Se sei in dubbio, controlla lo schema con `DESCRIBE categorie;`.

> **Errori comuni – dimenticare la condizione**
> `FROM prodotti, categorie` senza `WHERE`, o una `ON` sbagliata, produce un prodotto cartesiano (75 righe invece di 14) senza alcun errore: controlla sempre il numero di righe attese. Con tabelle da milioni di righe può bloccare il server.

> **Differenze tra DBMS**
> `JOIN` equivale a `INNER JOIN` in tutti i DBMS. In MySQL/MariaDB `ON` è opzionale (e `JOIN` si comporta come `CROSS JOIN`), in PostgreSQL e SQLite è obbligatoria (o `USING`) per le join non `CROSS`.

### Chiavi e direzione della join

La join più frequente collega una **chiave esterna** (`prodotti.id_categoria`) alla **chiave primaria** a cui punta (`categorie.id_categoria`). La relazione è *uno-a-molti*: per ogni prodotto c'è al più una categoria, per ogni categoria ci possono essere molti prodotti. Conoscere la cardinalità ti permette di prevedere il numero di righe del risultato.

| Relazione | Esempio nel Negozio | Righe del risultato rispetto a quelle del lato "molti" |
|---|---|---|
| uno-a-molti | `prodotti` → `categorie` | stesso numero (o meno, se la FK è `NULL`) |
| molti-a-molti (tramite ponte) | `ordini` ↔ `prodotti` via `dettaglio_ordini` | tante quante le righe del ponte |
| uno-a-molti "al contrario" | `clienti` → `ordini` | **moltiplica** le righe del lato "uno" |

Quest'ultima riga è la fonte della maggior parte dei risultati "con righe doppie": se parti da `clienti` e colleghi `ordini`, un cliente con 3 ordini compare 3 volte.

> **Differenze tra DBMS**
> Il confronto fra stringhe nella `ON` dipende dalla *collation*: in MySQL/MariaDB il confronto di default è case-insensitive (`'torino' = 'Torino'` è vero), in PostgreSQL no. Per le join su chiavi numeriche il problema non esiste, un motivo in più per preferire chiavi surrogate intere.

## Un ulteriore esempio: tre tabelle e un filtro

Quali recensioni hanno dato il voto massimo, e chi le ha scritte? `recensioni` collega `prodotti` e `clienti`: due join dalla stessa tabella "centrale".

```sql
SELECT c.cognome, p.nome AS prodotto, r.voto
FROM recensioni r
JOIN clienti c  ON c.id_cliente  = r.id_cliente    -- chi ha scritto
JOIN prodotti p ON p.id_prodotto = r.id_prodotto   -- su cosa
WHERE r.voto = 5                                   -- il filtro agisce sulle righe già unite
ORDER BY r.id_recensione;
```

```text
+---------+---------------------+------+
| cognome | prodotto            | voto |
+---------+---------------------+------+
| Rossi   | Notebook 15 pollici |    5 |
| Rossi   | Introduzione a SQL  |    5 |
| Verdi   | Sedia ergonomica    |    5 |
| Verdi   | Romanzo giallo      |    5 |
+---------+---------------------+------+
4 rows in set (0.00 sec)
```

Nell'`INNER JOIN` spostare un filtro da `ON` a `WHERE` (o viceversa) **non cambia il risultato**; con le outer join, invece, cambia (guida 02). Per ora scegli per leggibilità: collegamenti in `ON`, filtri in `WHERE`.

## Join multiple

Si possono concatenare più join: ogni `JOIN` aggiunge una tabella, collegandola a una già presente. Per vedere le righe degli ordini 1 e 8 con cliente e prodotto servono quattro tabelle:

```sql
SELECT o.id_ordine, c.cognome, p.nome AS prodotto, d.quantita, d.prezzo_unitario
FROM ordini o
JOIN clienti c          ON c.id_cliente  = o.id_cliente    -- ordine -> cliente
JOIN dettaglio_ordini d ON d.id_ordine   = o.id_ordine     -- ordine -> righe
JOIN prodotti p         ON p.id_prodotto = d.id_prodotto   -- riga   -> prodotto
WHERE o.id_ordine IN (1, 8)
ORDER BY o.id_ordine, p.id_prodotto;
```

```text
+-----------+---------+---------------------+----------+-----------------+
| id_ordine | cognome | prodotto            | quantita | prezzo_unitario |
+-----------+---------+---------------------+----------+-----------------+
|         1 | Rossi   | Notebook 15 pollici |        1 |          799.00 |
|         1 | Rossi   | Mouse wireless      |        2 |           19.90 |
|         8 | Ferrari | Notebook 15 pollici |        1 |          799.00 |
|         8 | Ferrari | Tastiera meccanica  |        1 |           59.90 |
|         8 | Ferrari | Cuffie bluetooth    |        1 |           49.90 |
+-----------+---------+---------------------+----------+-----------------+
5 rows in set (0.00 sec)
```

`dettaglio_ordini` è la tabella ponte della relazione molti-a-molti fra `ordini` e `prodotti`: è la strada obbligata per collegarle.

> **Best practice**
> - Usa sempre alias brevi e significativi e qualifica **tutte** le colonne nelle query con più tabelle.
> - Scrivi la join esplicita (`JOIN ... ON`) e lascia in `WHERE` solo i filtri: separa il "come collego" dal "cosa filtro".
> - Una join su *k* tabelle richiede *k − 1* condizioni di collegamento: contale.

> **Tip & Trick**
> Costruisci le join in modo incrementale: scrivi la prima, controlla il numero di righe, aggiungi la successiva e ricontrolla. Se le righe esplodono, hai una condizione mancante o una relazione uno-a-molti non prevista.

Se la condizione usa colonne con lo stesso nome si può scrivere `USING (id_cliente)` al posto di `ON a.id_cliente = b.id_cliente`: più breve, ma meno esplicito. Esempio sull'ordine 3, con il totale di ogni riga:

```sql
SELECT p.nome, d.quantita, d.prezzo_unitario,
       d.quantita * d.prezzo_unitario AS totale_riga   -- colonna calcolata
FROM dettaglio_ordini d
JOIN prodotti p USING (id_prodotto)                    -- la colonna id_prodotto esiste in entrambe
WHERE d.id_ordine = 3
ORDER BY p.id_prodotto;
```

```text
+--------------------+----------+-----------------+-------------+
| nome               | quantita | prezzo_unitario | totale_riga |
+--------------------+----------+-----------------+-------------+
| Tastiera meccanica |        1 |           59.90 |       59.90 |
| Cavo USB-C         |        2 |            7.90 |       15.80 |
+--------------------+----------+-----------------+-------------+
2 rows in set (0.00 sec)
```

Nota che `prezzo_unitario` è conservato nella riga d'ordine: è il prezzo *al momento dell'acquisto*, che può differire dal `prezzo` attuale di `prodotti`. È una scelta di progetto voluta, non una ridondanza.

> **Best practice**
> Nei report che uniscono `dettaglio_ordini` e `prodotti` usa `prezzo_unitario` della riga d'ordine per i totali storici, non `prodotti.prezzo`: i listini cambiano, gli ordini passati no.

> **Tip & Trick**
> Per controllare una join prima di fidarti del risultato confronta i conteggi: `SELECT COUNT(*) FROM ordini;` (15) e `SELECT COUNT(*) FROM ordini o JOIN clienti c ON c.id_cliente = o.id_cliente;` devono coincidere, perché ogni ordine ha esattamente un cliente. Se aumentano, hai moltiplicato le righe.

---
Successiva: [02 – Outer join, CROSS JOIN e self join](02-outer-join-cross-join-e-self-join.md) · Indice: [README](README.md)
