# 02 – Le funzioni di aggregazione

## Perché servono le funzioni di aggregazione

Le query viste nei capitoli 5 e 6 lavorano **riga per riga**: ogni riga della tabella produce al massimo una riga del risultato. Ma le domande di business sono quasi sempre sull'insieme: *quanti prodotti abbiamo? qual è il più caro? quanto vale il magazzino?* Per rispondere senza scaricare tutti i dati nell'applicazione e sommarli a mano, SQL offre le funzioni di aggregazione: il calcolo avviene nel DBMS, vicino ai dati, e viaggia sulla rete solo il risultato.

Un'analogia: la tabella è un registro di classe con i voti di ogni studente. Leggere il registro significa fare una `SELECT`; calcolare la media della classe, il voto più alto e il numero di assenti significa usare aggregate. Dal registro (molte righe) si passa a una riga di sintesi. Il punto delicato, che occupa metà di questa guida, è che cosa succede quando alcuni voti mancano: gli *assenti* (`NULL`) non devono essere trattati come zero.

Questa guida si collega alla [guida 01](01-il-database-negozio-base-dei-report.md), che ha fissato il Negozio come base dei report, e prepara la [guida 03](03-group-by-having-rollup.md): qui l'aggregata si applica a **tutta** la tabella (un solo gruppo implicito), là a **gruppi** di righe.

Una **funzione di aggregazione** (o *aggregata*) riceve molte righe e restituisce **un solo valore**. Finora ogni riga della tabella produceva una riga del risultato; con le aggregate l'intera tabella (o un gruppo di righe) si *riduce* a una riga.

| Funzione | Che cosa calcola | Tipo di colonna |
|---|---|---|
| `COUNT(*)` | numero di righe | – |
| `COUNT(col)` | numero di valori **non `NULL`** | qualsiasi |
| `COUNT(DISTINCT col)` | numero di valori non `NULL` **distinti** | qualsiasi |
| `SUM(col)` | somma | numerico |
| `AVG(col)` | media aritmetica | numerico |
| `MIN(col)` / `MAX(col)` | minimo / massimo | numerico, testo, data |

## 2.1 Un primo riepilogo

```sql
SELECT COUNT(*)      AS n_prodotti,  -- tutte le righe
       MIN(prezzo)   AS piu_economico, -- minimo
       MAX(prezzo)   AS piu_caro,      -- massimo
       ROUND(AVG(prezzo), 2) AS prezzo_medio -- media arrotondata a 2 decimali
FROM prodotti;
```

```text
+------------+---------------+----------+--------------+
| n_prodotti | piu_economico | piu_caro | prezzo_medio |
+------------+---------------+----------+--------------+
|         15 |          7.90 |      799 |        99.95 |
+------------+---------------+----------+--------------+
1 row in set (0.00 sec)
```

Si possono usare espressioni dentro le aggregate: il valore del magazzino è la somma di `prezzo * giacenza`.

```sql
SELECT ROUND(SUM(prezzo * giacenza), 2) AS valore_magazzino FROM prodotti;
```

```text
+------------------+
| valore_magazzino |
+------------------+
|         20997.50 |
+------------------+
1 row in set (0.00 sec)
```

`MIN` e `MAX` funzionano anche su testo e date (ordine alfabetico e cronologico):

```sql
SELECT MIN(data_iscrizione) AS primo_iscritto, MAX(data_iscrizione) AS ultimo_iscritto, MIN(cognome) AS primo_cognome FROM clienti;
```

```text
+----------------+-----------------+---------------+
| primo_iscritto | ultimo_iscritto | primo_cognome |
+----------------+-----------------+---------------+
| 2023-01-15     | 2023-11-23      | Bianchi       |
+----------------+-----------------+---------------+
1 row in set (0.00 sec)
```

## 2.2 Le aggregate e i valori NULL

Regola fondamentale: **le funzioni di aggregazione ignorano i `NULL`**, con una sola eccezione, `COUNT(*)`, che conta le righe qualunque sia il contenuto.

```sql
SELECT COUNT(*)      AS clienti_totali,   -- 12 righe
       COUNT(citta)  AS con_citta,        -- i NULL non vengono contati
       COUNT(*) - COUNT(citta) AS senza_citta
FROM clienti;
```

```text
+----------------+-----------+-------------+
| clienti_totali | con_citta | senza_citta |
+----------------+-----------+-------------+
|             12 |        10 |           2 |
+----------------+-----------+-------------+
1 row in set (0.00 sec)
```

Il comportamento influenza la media. Le recensioni hanno 4 commenti `NULL`; la media dei voti però non ne risente, perché `voto` è `NOT NULL`. Vediamo invece una colonna con `NULL`, `id_categoria`:

```sql
SELECT COUNT(*) AS prodotti, COUNT(id_categoria) AS con_categoria, COUNT(DISTINCT id_categoria) AS categorie_usate FROM prodotti;
```

```text
+----------+---------------+-----------------+
| prodotti | con_categoria | categorie_usate |
+----------+---------------+-----------------+
|       15 |            14 |               4 |
+----------+---------------+-----------------+
1 row in set (0.00 sec)
```

Se una colonna contiene solo `NULL` (o la tabella è vuota dopo il `WHERE`) `COUNT` restituisce `0`, mentre `SUM`, `AVG`, `MIN`, `MAX` restituiscono `NULL`, non 0. Per forzare lo zero si usa `COALESCE`:

```sql
SELECT COUNT(*) AS n, SUM(prezzo) AS somma, COALESCE(SUM(prezzo), 0) AS somma_o_zero FROM prodotti WHERE prezzo > 10000;
```

```text
+---+-------+--------------+
| n | somma | somma_o_zero |
+---+-------+--------------+
| 0 | NULL  |            0 |
+---+-------+--------------+
1 row in set (0.00 sec)
```

> **Errori comuni** – Pensare che `AVG(col)` divida per il numero di righe. In realtà divide per il numero di valori **non `NULL`**. Se `3` prodotti avessero `NULL` come prezzo, `AVG(prezzo)` sarebbe `SUM(prezzo)/COUNT(prezzo)`, non `SUM(prezzo)/COUNT(*)`. Quando vuoi che il `NULL` valga zero scrivi `AVG(COALESCE(col, 0))`.

## 2.3 COUNT(*), COUNT(col) e COUNT(DISTINCT col)

Le tre varianti rispondono a domande diverse. Sulla tabella `clienti`:

```sql
SELECT COUNT(*)               AS righe,
       COUNT(citta)           AS citta_non_null,
       COUNT(DISTINCT citta)  AS citta_diverse,
       COUNT(DISTINCT nome)   AS nomi_diversi
FROM clienti;
```

```text
+-------+----------------+---------------+--------------+
| righe | citta_non_null | citta_diverse | nomi_diversi |
+-------+----------------+---------------+--------------+
|    12 |             10 |             4 |           10 |
+-------+----------------+---------------+--------------+
1 row in set (0.00 sec)
```

Ci sono 12 clienti, 10 con città, ma solo 4 città diverse (Torino, Milano, Roma, Napoli): `DISTINCT` elimina i duplicati *prima* di contare e ignora i `NULL`.

Un caso tipico: quanti clienti hanno effettuato almeno un ordine? Contare le righe di `ordini` darebbe 15, perché alcuni clienti ordinano più volte.

```sql
SELECT COUNT(*) AS ordini, COUNT(DISTINCT id_cliente) AS clienti_con_ordini
FROM ordini;
```

```text
+--------+--------------------+
| ordini | clienti_con_ordini |
+--------+--------------------+
|     15 |                  9 |
+--------+--------------------+
1 row in set (0.00 sec)
```

> **Differenze tra DBMS** – `COUNT(DISTINCT a, b)` (più colonne) è accettato da MariaDB/MySQL ma non da PostgreSQL e SQLite: lì si usa una sottoquery con `SELECT DISTINCT a, b`. In PostgreSQL `AVG` su interi restituisce un `numeric`; in SQLite `AVG` restituisce sempre un reale.

## 2.4 DISTINCT anche in SUM e AVG

`SUM(DISTINCT prezzo)` somma ogni prezzo una volta sola. Nel catalogo il prezzo 19.90 compare due volte:

```sql
SELECT SUM(prezzo) AS somma, SUM(DISTINCT prezzo) AS somma_distinti, ROUND(AVG(prezzo),2) AS media, ROUND(AVG(DISTINCT prezzo),2) AS media_distinti FROM prodotti;
```

```text
+---------+----------------+-------+----------------+
| somma   | somma_distinti | media | media_distinti |
+---------+----------------+-------+----------------+
| 1499.20 |        1479.30 | 99.95 |         105.66 |
+---------+----------------+-------+----------------+
1 row in set (0.00 sec)
```

Questo uso è raro e di solito indica una domanda mal posta: usalo solo se il significato è davvero «valori diversi».

## 2.5 Dove si possono usare le aggregate

Le aggregate compaiono in `SELECT`, in `HAVING` e in `ORDER BY`, **mai in `WHERE`**, perché il `WHERE` filtra le righe *prima* che qualunque calcolo di gruppo avvenga. Vedremo il motivo nella guida 03.

```mermaid
flowchart LR
    A[FROM / JOIN] --> B[WHERE<br/>filtra le righe]
    B --> C[GROUP BY<br/>forma i gruppi]
    C --> D[HAVING<br/>filtra i gruppi]
    D --> E[SELECT<br/>aggregate e colonne]
    E --> F[ORDER BY]
    F --> G[LIMIT]
```

> **Errori comuni**
> ```sql
> SELECT nome FROM prodotti WHERE prezzo = MAX(prezzo);
> ```
> ```text
> ERROR 1111 (HY000): Invalid use of group function
> ```
> **Correzione:** calcola il massimo in una sottoquery scalare:
> ```sql
> SELECT nome FROM prodotti WHERE prezzo = (SELECT MAX(prezzo) FROM prodotti);
> ```

```sql
SELECT nome, prezzo FROM prodotti WHERE prezzo = (SELECT MAX(prezzo) FROM prodotti);
```

```text
+---------------------+--------+
| nome                | prezzo |
+---------------------+--------+
| Notebook 15 pollici |    799 |
+---------------------+--------+
1 row in set (0.00 sec)
```

> **Tip & Trick** – Mescolare colonne normali e aggregate senza `GROUP BY` (`SELECT nome, MAX(prezzo) FROM prodotti`) è l'errore più frequente; ne parliamo nella guida 03 con l'errore 1055.

> **Best practice** – Dai sempre un alias (`AS`) alle aggregate: i nomi automatici come `COUNT(DISTINCT id_cliente)` sono scomodi nelle applicazioni e nei report.

## 2.6 Aggregazione condizionale

A volte servono più conteggi diversi in un'unica passata, ciascuno con la sua condizione. Poiché `WHERE` filtra *tutte* le righe, si inserisce la condizione **dentro** l'aggregata con `CASE`: sfruttando il fatto che le aggregate ignorano i `NULL`, `COUNT(CASE WHEN cond THEN 1 END)` conta solo le righe che soddisfano `cond`, mentre `SUM(CASE WHEN cond THEN 1 ELSE 0 END)` fa lo stesso sommando uni e zeri.

```sql
SELECT SUM(CASE WHEN giacenza = 0 THEN 1 ELSE 0 END) AS esauriti,   -- somma di 1/0
       SUM(CASE WHEN giacenza > 0 THEN 1 ELSE 0 END) AS disponibili,
       COUNT(CASE WHEN prezzo > 50 THEN 1 END) AS sopra_50          -- il CASE senza ELSE dà NULL
FROM prodotti;
```

```text
+----------+-------------+----------+
| esauriti | disponibili | sopra_50 |
+----------+-------------+----------+
|        2 |          13 |        6 |
+----------+-------------+----------+
1 row in set (0.00 sec)
```

È una tecnica molto usata nei cruscotti: una sola scansione della tabella produce molti indicatori. Con tre `SELECT` separate la tabella sarebbe letta tre volte.

> **Tip & Trick** – In MariaDB/MySQL un confronto restituisce 1 o 0, quindi `SUM(giacenza = 0)` equivale a `SUM(CASE WHEN giacenza = 0 THEN 1 ELSE 0 END)` ed è più breve. Non è portabile: PostgreSQL non somma booleani (lì si usa `COUNT(*) FILTER (WHERE giacenza = 0)`).

## 2.7 Media semplice e media ponderata

`AVG` calcola la media **semplice**: ogni riga pesa uguale. Se le righe rappresentano quantità diverse, il risultato può ingannare. Nel Negozio il prezzo medio del catalogo non coincide con il prezzo medio *realmente pagato per pezzo venduto*, perché alcuni prodotti vengono venduti in quantità molto maggiori di altri. La media ponderata si calcola come `SUM(valore * peso) / SUM(peso)`:

```sql
SELECT (SELECT ROUND(AVG(prezzo), 2) FROM prodotti) AS media_catalogo,
       ROUND(SUM(quantita * prezzo_unitario) / SUM(quantita), 2) AS prezzo_medio_venduto,
       ROUND(AVG(prezzo_unitario), 2) AS media_semplice_righe
FROM dettaglio_ordini;
```

```text
+----------------+----------------------+----------------------+
| media_catalogo | prezzo_medio_venduto | media_semplice_righe |
+----------------+----------------------+----------------------+
|          99.95 |                73.03 |                97.75 |
+----------------+----------------------+----------------------+
1 row in set (0.00 sec)
```

Tre numeri, tre domande diverse: 99.95 è il prezzo medio dei prodotti a listino, 97.75 la media dei prezzi delle righe d'ordine (ogni riga pesa uguale), 73.03 il prezzo medio pagato per ciascun pezzo. Scegli la media che risponde alla domanda del committente.

> **Best practice** – Quando una media è usata per decisioni, scrivi accanto che cosa rappresenta (per riga, per pezzo, per cliente) e verifica se serve la versione ponderata. Documenta anche come tratti i `NULL`.

> **Errori comuni** – Dividere due interi pensando di ottenere una percentuale intera: in MariaDB/MySQL l'operatore `/` restituisce un decimale, ma in SQLite e PostgreSQL la divisione tra interi è **intera** (`7/2` vale `3`). **Correzione:** moltiplica per `1.0` (`SUM(a) * 1.0 / SUM(b)`) o usa `CAST(... AS DECIMAL)` per ottenere lo stesso risultato su tutti i DBMS.

> **Differenze tra DBMS** – `MIN`/`MAX` su testo dipendono dalla *collation*: in MariaDB/MySQL con `utf8mb4_unicode_ci` maiuscole e minuscole sono equivalenti, in SQLite il confronto è binario di default (le maiuscole precedono le minuscole). Sui prodotti del Negozio `MIN(nome)` è *Cavo USB-C* e `MAX(nome)` è *Zaino da trekking* in entrambi i casi.

---
Precedente: [01 – Il database Negozio](01-il-database-negozio-base-dei-report.md) · Successiva: [03 – GROUP BY, HAVING e ROLLUP](03-group-by-having-rollup.md)
