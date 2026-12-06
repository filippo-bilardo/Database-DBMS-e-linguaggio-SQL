# 06 – L'ordine logico di esecuzione di una SELECT

Chi impara SQL incontra presto un errore che sembra assurdo: «ho definito l'alias `valore_magazzino` nella `SELECT`, perché il `WHERE` dice che non esiste?». La risposta sta nel fatto che l'ordine in cui **scriviamo** le clausole (`SELECT` per prima) non è l'ordine in cui il DBMS le **valuta** (`FROM` per prima). Capire questa differenza serve a prevedere cosa può fare ciascuna clausola e cosa no, e spiega perché certe query sono sbagliate o inefficienti.

Un'analogia: una ricetta si legge dal titolo («Torta di mele») ma si prepara dagli ingredienti: prima si prendono le mele (`FROM`), si scartano quelle marce (`WHERE`), si tagliano (`SELECT`), si dispongono nella teglia (`ORDER BY`) e solo alla fine si decide quante fette servire (`LIMIT`). Il titolo è la prima cosa scritta ma l'ultima a esistere come «prodotto finito».

Questa guida chiude il capitolo riunendo tutto ciò che abbiamo visto: la proiezione e gli alias (guida 01), il filtro `WHERE` (02), i `NULL` e `CASE` (03), `ORDER BY` e `LIMIT` (04), le funzioni (05). Nei capitoli 06 e 07 aggiungeremo `JOIN`, `GROUP BY` e `HAVING`: questo schema permette di collocarli subito nella sequenza giusta.

## 1. Si scrive in un ordine, si esegue in un altro

SQL è un linguaggio **dichiarativo**: descriviamo *che cosa* vogliamo, non *come* ottenerlo. Tuttavia il risultato è definito come se il DBMS eseguisse le clausole in un preciso **ordine logico**, diverso da quello in cui le scriviamo. (Poi l'ottimizzatore può riordinare le operazioni per andare più veloce, ma deve sempre produrre lo stesso risultato.)

Ordine di **scrittura**:

```sql
SELECT DISTINCT espressioni
FROM tabella
WHERE condizione_sulle_righe
GROUP BY ...        -- capitolo 07
HAVING ...          -- capitolo 07
ORDER BY ...
LIMIT n OFFSET m;
```

Ordine **logico** di esecuzione:

```mermaid
flowchart TD
  A["1. FROM<br/>(tabelle, join)"] --> B["2. WHERE<br/>filtra le righe"]
  B --> C["3. GROUP BY<br/>(cap. 07)"]
  C --> D["4. HAVING<br/>(cap. 07)"]
  D --> E["5. SELECT<br/>calcola espressioni e alias"]
  E --> F["6. DISTINCT<br/>elimina duplicati"]
  F --> G["7. ORDER BY<br/>ordina"]
  G --> H["8. LIMIT / OFFSET<br/>taglia"]
```

| Passo | Clausola | Che cosa fa | Che cosa «vede» |
|-------|----------|-------------|-----------------|
| 1 | `FROM` | individua le righe di partenza | colonne delle tabelle |
| 2 | `WHERE` | scarta le righe non conformi | colonne originali (**non** gli alias) |
| 5 | `SELECT` | calcola le espressioni, assegna gli alias | colonne originali |
| 6 | `DISTINCT` | rimuove i duplicati | colonne del `SELECT` |
| 7 | `ORDER BY` | ordina il risultato | colonne originali **e alias** |
| 8 | `LIMIT/OFFSET` | tiene solo la finestra richiesta | risultato già ordinato |

## 2. Conseguenze pratiche

### 2.1 Gli alias non esistono ancora nel WHERE

L'alias nasce al passo 5, ma `WHERE` è eseguito al passo 2:

```sql
SELECT nome, prezzo * giacenza AS valore_magazzino
FROM prodotti
WHERE valore_magazzino > 1500;
```

```text
ERROR 1054 (42S22): Unknown column 'valore_magazzino' in 'where clause'
```

Correzione: **ripetere l'espressione** nel `WHERE` (oppure usare una sottoquery, capitolo 06).

```sql
SELECT nome, prezzo * giacenza AS valore_magazzino
FROM prodotti
WHERE prezzo * giacenza > 1500        -- l'alias qui non è visibile
ORDER BY valore_magazzino DESC;       -- ...ma qui sì: ORDER BY segue SELECT
```

```text
+---------------------+------------------+
| nome                | valore_magazzino |
+---------------------+------------------+
| Notebook 15 pollici |          7990.00 |
| Cuffie bluetooth    |          1746.50 |
| Cavo USB-C          |          1580.00 |
+---------------------+------------------+
3 rows in set (0.00 sec)
```

> **Differenze tra DBMS**
> PostgreSQL e SQLite seguono la stessa regola per `WHERE`. MySQL consente l'uso degli alias in `GROUP BY` e `HAVING` come estensione; SQLite li accetta anche nel `WHERE` (comportamento non standard, da non imitare se vuoi codice portabile).

Lo stesso vale per i calcoli *nello stesso* `SELECT`: un alias non è visibile alle altre espressioni, che vengono valutate «in parallelo» (si veda l'errore 1054 mostrato nella guida 01).

> **Errori comuni**
> Le funzioni di aggregazione (capitolo 07) non si possono usare nel `WHERE`: `SELECT nome FROM prodotti WHERE prezzo > AVG(prezzo);` dà
> `ERROR 1111 (HY000): Invalid use of group function`. Il `WHERE` agisce riga per riga *prima* di qualunque raggruppamento; per confrontare con la media serve una sottoquery (capitolo 06) oppure `HAVING` con `GROUP BY` (capitolo 07).

> **Tip & Trick**
> Per tenere la query leggibile senza ripetere un'espressione lunga nel `WHERE`, puoi scriverla una volta in una sottoquery o vista (capitoli 06 e 08); oppure spostare il calcolo sull'altro lato del confronto: `WHERE prezzo > 100 / 1.22` seleziona gli stessi 4 prodotti di `WHERE prezzo * 1.22 > 100` (Racchetta, Sedia, Monitor, Notebook), ma lascia `prezzo` «nuda» e quindi indicizzabile.

### 2.2 DISTINCT prima di ORDER BY, LIMIT dopo tutto

`DISTINCT` agisce sul risultato della `SELECT`, e solo dopo si ordina e si taglia. Per questo «le 3 città con più clienti» non si risolve con `DISTINCT … LIMIT 3` (servono raggruppamenti, capitolo 07), e `SELECT DISTINCT citta … LIMIT 2` restituisce 2 città *distinte*, non 2 righe grezze.

> **Errori comuni**
> In MySQL 5.7+/8.0 (modalità `ONLY_FULL_GROUP_BY` attiva) ordinare per una colonna che non è nella `SELECT` con `DISTINCT` è vietato: `SELECT DISTINCT citta FROM clienti ORDER BY data_iscrizione;` dà
> `ERROR 3065 (HY000): Expression #1 of ORDER BY clause is not in SELECT list, references column 'negozio.clienti.data_iscrizione' which is not in SELECT list; this is incompatible with DISTINCT`. Il motivo è logico: `DISTINCT` (passo 6) fonde righe diverse e per ciascuna città non esisterebbe una sola data da usare per ordinare. Si ordina per una colonna presente nella `SELECT`. (MariaDB è più permissiva e accetta la query.)

`LIMIT` viene **dopo** `ORDER BY`: per questo «i 3 più cari» funziona con `ORDER BY prezzo DESC LIMIT 3`.

### 2.3 Il WHERE non vede i risultati della SELECT né le funzioni di aggregazione

Una condizione come `WHERE SUM(quantita) > 10` è illegale perché i raggruppamenti avvengono *dopo* il `WHERE`; si usa `HAVING` (capitolo 07).

### 2.4 Esempio guidato

```sql
SELECT DISTINCT citta
FROM clienti
WHERE data_iscrizione >= '2023-06-01'
ORDER BY citta DESC
LIMIT 2;
```

Passo per passo sui 12 clienti:

1. `FROM clienti`: 12 righe.
2. `WHERE`: restano i clienti iscritti da giugno 2023 in poi: Elena (Napoli), Davide (Torino), Chiara (`NULL`), Franco (Roma), Anna Bruno (Napoli), Marco Rossi (Torino): 6 righe.
3. `SELECT citta`: Napoli, Torino, `NULL`, Roma, Napoli, Torino.
4. `DISTINCT`: Napoli, Torino, `NULL`, Roma.
5. `ORDER BY citta DESC`: Torino, Roma, Napoli, `NULL`.
6. `LIMIT 2`: Torino, Roma.

```text
+--------+
| citta  |
+--------+
| Torino |
| Roma   |
+--------+
2 rows in set (0.00 sec)
```

> **Tip & Trick**
> Quando una query dà risultati inattesi, esegui mentalmente (o davvero) i passi in ordine logico: prima `SELECT * FROM … WHERE …` per vedere le righe filtrate, poi aggiungi espressioni, `DISTINCT`, `ORDER BY`, `LIMIT`. In MySQL `EXPLAIN SELECT …` mostra poi il piano scelto dall'ottimizzatore (capitolo 08).

> **Best practice**
> Scrivi le clausole sempre nello stesso ordine e su righe separate, una per clausola: la query diventa una «scheda» leggibile e i diff nel controllo versione sono chiari.

### 2.5 Ordine logico e ordine fisico

L'ordine logico definisce **il risultato corretto**, ma il DBMS è libero di eseguire i passi in un ordine fisico diverso purché il risultato non cambi. Ad esempio, se esiste un indice su `prezzo`, per `ORDER BY prezzo DESC LIMIT 3` il DBMS legge l'indice dalla fine e si ferma dopo 3 righe, senza ordinare l'intera tabella. Il piano scelto si osserva con `EXPLAIN`.

| Concetto | Ordine logico | Ordine fisico (ottimizzatore) |
|----------|---------------|-------------------------------|
| Chi lo decide | lo standard SQL | il DBMS, in base a statistiche e indici |
| Cambia il risultato? | definisce il risultato | no, mai |
| Serve per… | prevedere cosa compare/non compare | capire prestazioni (`EXPLAIN`) |

> **Best practice**
> Ragiona con l'ordine **logico** quando scrivi la query e con l'ordine **fisico** (`EXPLAIN`) solo quando devi ottimizzarla. Non riscrivere la query per «aiutare» l'ottimizzatore finché non misuri un problema reale.

## 3. Riepilogo del capitolo in una query

Riuniamo tutto: espressioni, alias, `CASE`, `COALESCE`, filtri combinati, ordinamento e paginazione.

```sql
SELECT nome,
       prezzo,
       CASE WHEN giacenza = 0 THEN 'esaurito' ELSE 'disponibile' END AS stato_scorta,
       COALESCE(id_categoria, 0) AS categoria
FROM prodotti
WHERE (prezzo BETWEEN 10 AND 100 OR id_categoria IS NULL)
  AND nome NOT LIKE '%pollici'
ORDER BY prezzo DESC
LIMIT 5;
```

```text
+---------------------+--------+--------------+-----------+
| nome                | prezzo | stato_scorta | categoria |
+---------------------+--------+--------------+-----------+
| Racchetta da tennis |  89.00 | disponibile  |         4 |
| Zaino da trekking   |  64.50 | esaurito     |         4 |
| Tastiera meccanica  |  59.90 | disponibile  |         1 |
| Cuffie bluetooth    |  49.90 | disponibile  |         1 |
| Manuale di Python   |  34.00 | disponibile  |         2 |
+---------------------+--------+--------------+-----------+
5 rows in set (0.00 sec)
```

---

⬅️ [05 – Funzioni scalari](05-funzioni-stringa-numeriche-date.md) · ➡️ [07 – Quiz di autovalutazione](07-quiz-di-autovalutazione.md)
