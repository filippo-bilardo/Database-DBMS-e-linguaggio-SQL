# 01 – SELECT, alias, espressioni e DISTINCT

Un database serve a poco se si possono solo inserire dati: il valore sta nel **ritrovarli**. Nei capitoli precedenti abbiamo costruito e popolato il Negozio; ora ci serve un modo per fare domande come «quali prodotti abbiamo?», «quanto vale il magazzino?», «in quali città abitano i clienti?». Questo è il problema che risolve la `SELECT`: descrivere, in un linguaggio vicino all'inglese, **quali dati vogliamo**, lasciando al DBMS il compito di scoprire *come* andarli a prendere.

Un'analogia: la tabella è un grande foglio di calcolo. Con la `SELECT` non modifichiamo il foglio, ma ne ricaviamo una *vista di lettura*: scegliamo quali colonne mostrare (come nascondere le altre), possiamo aggiungere colonne calcolate (come una formula in una cella) e dare loro un'intestazione chiara. Il foglio originale resta intatto.

Questa guida si occupa della parte «verticale» di una query, cioè **quali colonne** compaiono e **come sono calcolate**. Nella guida 02 passeremo alla parte «orizzontale» (quali righe, con `WHERE`), nella 03 a come trattare i valori mancanti, nella 04 all'ordinamento; la 06 riunirà tutto in un unico ordine di esecuzione. Qui impareremo anche `DISTINCT`, che agisce sul risultato finale e per questo è un buon ponte verso le guide successive.

Un'**interrogazione** (in inglese *query*) è una richiesta che rivolgiamo al DBMS per leggere dati. In SQL si scrive con l'istruzione `SELECT`, che **non modifica** nulla: restituisce una tabella di risultato (il *result set*) costruita a partire dalle tabelle del database. In tutto il capitolo usiamo il database **Negozio online** (`database-esempio/negozio_schema.sql` e `negozio_dati.sql`).

## 1. La forma minima: SELECT … FROM

```sql
SELECT colonna1, colonna2   -- COSA voglio vedere (proiezione)
FROM   tabella;             -- DA DOVE lo leggo
```

Scegliere le colonne si chiama **proiezione**; scegliere le righe (guida 02) si chiama **selezione**. Le parole chiave non distinguono maiuscole e minuscole; per convenzione le scriviamo in MAIUSCOLO.

```sql
SELECT * FROM categorie;
```

```text
+--------------+-------------+
| id_categoria | nome        |
+--------------+-------------+
|            1 | Informatica |
|            2 | Libri       |
|            3 | Casa        |
|            4 | Sport       |
|            5 | Giochi      |
+--------------+-------------+
5 rows in set (0.00 sec)
```

L'asterisco `*` significa «tutte le colonne». È comodo per esplorare, ma nel codice vero conviene **elencare le colonne**: se qualcuno aggiunge una colonna alla tabella, la query con `*` cambia comportamento senza avviso.

> **Best practice**
> Evita `SELECT *` nelle applicazioni e nelle viste: elenca solo le colonne necessarie. Si trasferiscono meno dati, la query è più leggibile e non si rompe se lo schema evolve.

L'ordine delle colonne nel risultato è quello scritto nella `SELECT`, non quello della tabella:

```sql
SELECT nome, prezzo FROM prodotti ORDER BY id_prodotto LIMIT 5;
```

```text
+---------------------+--------+
| nome                | prezzo |
+---------------------+--------+
| Notebook 15 pollici | 799.00 |
| Mouse wireless      |  19.90 |
| Tastiera meccanica  |  59.90 |
| Monitor 24 pollici  | 149.00 |
| Introduzione a SQL  |  29.90 |
+---------------------+--------+
5 rows in set (0.00 sec)
```

### Proiezione e selezione a confronto

In algebra relazionale la scelta delle colonne si chiama **proiezione** (π) e la scelta delle righe **selezione** (σ). Una `SELECT` combina le due operazioni; è utile non confondere i nomi: in SQL la parola `SELECT` indica la *proiezione*, mentre la «selezione» di righe è affidata a `WHERE`.

```mermaid
flowchart LR
  T["Tabella prodotti<br/>15 righe × 5 colonne"] -->|"WHERE: righe (selezione)"| R["poche righe"]
  R -->|"SELECT: colonne (proiezione)"| X["risultato<br/>righe × colonne scelte"]
```

| Operazione | Riduce… | Clausola SQL |
|-----------|---------|--------------|
| Proiezione | il numero di **colonne** | elenco dopo `SELECT` |
| Selezione | il numero di **righe** | `WHERE` (guida 02) |

Le colonne si possono anche **ripetere o riordinare** a piacere, e si possono inserire **costanti**, che compaiono identiche in ogni riga:

```sql
SELECT nome, 'EUR' AS valuta, prezzo   -- 'EUR' è una costante: stessa per ogni riga
FROM prodotti
WHERE id_prodotto <= 3
ORDER BY id_prodotto;
```

```text
+---------------------+--------+--------+
| nome                | valuta | prezzo |
+---------------------+--------+--------+
| Notebook 15 pollici | EUR    | 799.00 |
| Mouse wireless      | EUR    |  19.90 |
| Tastiera meccanica  | EUR    |  59.90 |
+---------------------+--------+--------+
3 rows in set (0.00 sec)
```

Il risultato di una `SELECT` è a sua volta una tabella (senza nome): questa proprietà, detta **chiusura** dell'algebra relazionale, permetterà di usare una query dentro un'altra (sottoquery, capitolo 06).

> **Best practice**
> Elenca le colonne nell'ordine in cui servono a chi legge il risultato (chiavi e descrizioni per prime, poi le misure). Per codice stabile, dai alle costanti un alias: `'EUR'` senza `AS valuta` produrrebbe un'intestazione illeggibile che coincide con il valore stesso.

> **Errori comuni**
> Sbagliare il nome di una colonna: `SELECT nom, prezzo FROM prodotti;` produce
> `ERROR 1054 (42S22): Unknown column 'nom' in 'field list'`. Controlla i nomi con `DESCRIBE prodotti;`. Analogamente, una tabella inesistente (`FROM prodotto`) dà `ERROR 1146 (42S02): Table 'negozio.prodotto' doesn't exist`.

## 2. Gli alias di colonna: AS

Un **alias** è un nome alternativo, valido per la sola durata della query, dato a una colonna del risultato. Serve a rendere leggibili le intestazioni e a dare un nome alle espressioni calcolate.

```sql
SELECT nome AS prodotto,               -- rinomina la colonna
       prezzo AS prezzo_netto,
       ROUND(prezzo * 1.22, 2) AS prezzo_ivato  -- espressione con nome
FROM prodotti
WHERE id_prodotto <= 5
ORDER BY id_prodotto;
```

```text
+---------------------+--------------+--------------+
| prodotto            | prezzo_netto | prezzo_ivato |
+---------------------+--------------+--------------+
| Notebook 15 pollici |       799.00 |       974.78 |
| Mouse wireless      |        19.90 |        24.28 |
| Tastiera meccanica  |        59.90 |        73.08 |
| Monitor 24 pollici  |       149.00 |       181.78 |
| Introduzione a SQL  |        29.90 |        36.48 |
+---------------------+--------------+--------------+
5 rows in set (0.00 sec)
```

La parola `AS` è facoltativa (`prezzo prezzo_netto` funziona), ma **scriverla sempre** evita ambiguità, ad esempio quando si dimentica una virgola. Se l'alias contiene spazi o caratteri speciali va racchiuso fra apici inversi (backtick) in MySQL, fra doppi apici in PostgreSQL e SQLite: `` AS `prezzo ivato` ``. Meglio evitarli e usare `snake_case`.

L'alias vive **solo nel risultato**: non rinomina la colonna nella tabella e, come vedremo nella guida 06, non è utilizzabile ovunque nella stessa query. In particolare un alias non può essere riusato da un'altra espressione dello stesso `SELECT`:

```sql
SELECT prezzo * 1.22 AS prezzo_ivato,
       prezzo_ivato * 2 AS doppio      -- tentativo di riusare l'alias
FROM prodotti;
```

```text
ERROR 1054 (42S22): Unknown column 'prezzo_ivato' in 'field list'
```

Si risolve ripetendo l'espressione (`prezzo * 1.22 * 2`).

> **Best practice**
> Scegli alias che descrivono il **significato** (`valore_magazzino`) e non la formula (`prezzo_per_giacenza`); usa sempre `snake_case` minuscolo e senza spazi, così l'alias funziona senza apici in qualunque DBMS e client.

> **Tip & Trick**
> Nel client `mysql`, terminando la query con `\G` invece di `;` ottieni il risultato in verticale (una riga per colonna): ideale con molte colonne o testi lunghi. Esempio: `SELECT * FROM prodotti WHERE id_prodotto = 1\G`.

Esistono anche gli **alias di tabella** (`FROM prodotti AS p`), indispensabili con i join (capitolo 06).

## 3. Espressioni nella SELECT

Dopo `SELECT` non servono solo nomi di colonna: può comparire qualsiasi **espressione**, cioè una combinazione di colonne, costanti, operatori e funzioni, valutata riga per riga.

| Tipo | Operatori | Esempio |
|------|-----------|---------|
| Aritmetici | `+  -  *  /  %` (e `DIV` per la divisione intera in MySQL) | `prezzo * giacenza` |
| Stringa | `CONCAT()` (MySQL); `\|\|` (standard) | `CONCAT(nome, ' ', cognome)` |
| Costanti | numeri e stringhe fra apici singoli | `'EUR' AS valuta` |

Valore del magazzino per prodotto, dal più alto:

```sql
SELECT nome, prezzo * giacenza AS valore_magazzino
FROM prodotti
WHERE giacenza > 0
ORDER BY valore_magazzino DESC
LIMIT 5;
```

```text
+---------------------+------------------+
| nome                | valore_magazzino |
+---------------------+------------------+
| Notebook 15 pollici |          7990.00 |
| Cuffie bluetooth    |          1746.50 |
| Cavo USB-C          |          1580.00 |
| Tastiera meccanica  |          1497.50 |
| Introduzione a SQL  |          1196.00 |
+---------------------+------------------+
5 rows in set (0.00 sec)
```

Concatenare nome e cognome in MySQL/MariaDB:

```sql
SELECT CONCAT(nome, ' ', cognome) AS cliente, citta
FROM clienti
ORDER BY id_cliente
LIMIT 4;
```

```text
+---------------+--------+
| cliente       | citta  |
+---------------+--------+
| Anna Rossi    | Torino |
| Marco Bianchi | Milano |
| Luca Verdi    | Torino |
| Sara Neri     | Roma   |
+---------------+--------+
4 rows in set (0.00 sec)
```

> **Differenze tra DBMS**
> In MySQL l'operatore `||` è per default un **OR logico**, non la concatenazione: usa `CONCAT()`. PostgreSQL e SQLite usano `||` (PostgreSQL ha anche `CONCAT()`). In MySQL esiste `SET sql_mode = 'PIPES_AS_CONCAT'` per cambiare comportamento, ma è sconsigliato. Una `SELECT` senza `FROM` (`SELECT 2 + 3;`) funziona in tutti e tre i DBMS; Oracle richiede `FROM DUAL`.

Le espressioni seguono le **precedenze** dell'aritmetica: prima `*`, `/`, `%`, poi `+`, `-`; le parentesi forzano l'ordine. Con valori semplici: `7 + 3 * 2` dà 13, mentre `(7 + 3) * 2` dà 20. Una espressione è valutata **riga per riga**: per i prodotti 4 e 13 il valore di magazzino è calcolato così:

```sql
SELECT id_prodotto, prezzo, giacenza,
       prezzo * giacenza AS valore,     -- espressione che usa due colonne
       giacenza * 2      AS doppia      -- espressione con una costante
FROM prodotti
WHERE id_prodotto IN (4, 13)
ORDER BY id_prodotto;
```

```text
+-------------+--------+----------+---------+--------+
| id_prodotto | prezzo | giacenza | valore  | doppia |
+-------------+--------+----------+---------+--------+
|           4 | 149.00 |        0 |    0.00 |      0 |
|          13 |   7.90 |      200 | 1580.00 |    400 |
+-------------+--------+----------+---------+--------+
2 rows in set (0.00 sec)
```

Il **tipo** del risultato segue quello degli operandi: `DECIMAL × INT` resta `DECIMAL` (e conserva i centesimi), mentre un'operazione con `FLOAT/DOUBLE` produce un valore approssimato. Per questo gli importi vanno in `DECIMAL`.

> **Differenze tra DBMS**
> La divisione fra interi: in MySQL/MariaDB `10 / 4` dà `2.5000`; in PostgreSQL e SQLite dà `2` (divisione intera). Per ottenere un decimale ovunque scrivi `10 / 4.0` o `CAST(10 AS DECIMAL) / 4`.

> **Tip & Trick**
> `SELECT` senza `FROM` è un'ottima calcolatrice e un banco di prova per funzioni: `SELECT ROUND(799 * 1.22, 2), NOW();`.

## 4. DISTINCT: eliminare i duplicati

Una `SELECT` restituisce **tutte** le righe, anche uguali: SQL lavora su *multiinsiemi* (bag), non su insiemi. Le città dei 12 clienti, per esempio, si ripetono:

```sql
SELECT DISTINCT citta FROM clienti ORDER BY citta;
```

```text
+--------+
| citta  |
+--------+
| NULL   |
| Milano |
| Napoli |
| Roma   |
| Torino |
+--------+
5 rows in set (0.00 sec)
```

Osservazioni importanti:

- `DISTINCT` si applica all'**intera riga** di risultato, non alla sola prima colonna. `SELECT DISTINCT id_categoria, prezzo` scarta solo le coppie identiche.
- Per `DISTINCT` due `NULL` sono considerati **uguali** fra loro (un solo `NULL` nel risultato), mentre nei confronti `NULL = NULL` non è vero (guida 03).
- `DISTINCT` costringe il DBMS a confrontare/ordinare le righe: ha un costo. Non usarlo «per sicurezza» per nascondere duplicati che indicano una query sbagliata (tipicamente un join errato).

```sql
SELECT DISTINCT id_categoria, prezzo
FROM prodotti
WHERE id_categoria = 4 OR id_categoria = 3
ORDER BY 1, 2;    -- ordina per prima e seconda colonna del SELECT
```

```text
+--------------+--------+
| id_categoria | prezzo |
+--------------+--------+
|            3 |  24.90 |
|            3 | 129.00 |
|            4 |  19.90 |
|            4 |  64.50 |
|            4 |  89.00 |
+--------------+--------+
5 rows in set (0.00 sec)
```

Un esempio con più colonne: le coppie *nome-cognome* dei clienti che si chiamano Anna o Marco. Il nome da solo si ripete (Anna ×2, Marco ×2) ma le coppie sono tutte diverse, quindi `DISTINCT` **non elimina nulla**:

```sql
SELECT DISTINCT nome, cognome
FROM clienti
WHERE nome IN ('Anna', 'Marco')
ORDER BY cognome, nome;
```

```text
+-------+---------+
| nome  | cognome |
+-------+---------+
| Marco | Bianchi |
| Anna  | Bruno   |
| Anna  | Rossi   |
| Marco | Rossi   |
+-------+---------+
4 rows in set (0.00 sec)
```

Invece `SELECT DISTINCT cognome FROM clienti WHERE cognome LIKE 'R%'` restituisce solo `Rossi` e `Russo`: Anna e Marco Rossi collassano in una riga.

| Query | Righe | Perché |
|-------|-------|--------|
| `SELECT citta FROM clienti` | 12 | una per cliente |
| `SELECT DISTINCT citta FROM clienti` | 5 | 4 città + `NULL` |
| `SELECT DISTINCT nome, cognome FROM clienti WHERE nome IN ('Anna','Marco')` | 4 | le coppie sono già univoche |

> **Best practice**
> Prima di aggiungere `DISTINCT`, chiediti **perché** compaiono duplicati. Se la tabella ha una chiave primaria e la query è su una sola tabella, i duplicati compaiono solo se non selezioni la chiave; se nascono da join (capitolo 06) spesso indicano una condizione mancante, non un bisogno di `DISTINCT`.

> **Tip & Trick**
> Per sapere *quanti valori diversi* ci sono basta, nel capitolo 07, `COUNT(DISTINCT colonna)`. Per ora, un modo rapido per ispezionare i valori possibili di una colonna a bassa cardinalità (stato ordine, categoria) è `SELECT DISTINCT stato FROM ordini ORDER BY stato;`.

> **Errori comuni**
> Scrivere `SELECT DISTINCT nome, DISTINCT cognome FROM clienti;` produce
> `ERROR 1064 (42000): You have an error in your SQL syntax; ... near 'DISTINCT cognome FROM clienti'`.
> `DISTINCT` compare **una volta sola**, subito dopo `SELECT`, e vale per tutte le colonne: `SELECT DISTINCT nome, cognome FROM clienti;`.

> **Errori comuni**
> Un errore di battitura come `SELECT nome FORM prodotti;` dà
> `ERROR 1064 (42000): You have an error in your SQL syntax; check the manual ... near 'FORM prodotti' at line 1`. Il messaggio indica sempre il punto **dove il parser si è fermato**: guarda subito *prima* di quel punto.

---

⬅️ [README del capitolo](README.md) · ➡️ [02 – La clausola WHERE](02-where-operatori.md)
