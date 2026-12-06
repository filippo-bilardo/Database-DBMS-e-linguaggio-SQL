# 04 – IN, EXISTS, JOIN, NOT IN e ANY/ALL

## Introduzione

SQL è un linguaggio **dichiarativo**: descrivi *che cosa* vuoi, non *come* ottenerlo. Una conseguenza è che la stessa domanda ammette spesso più formulazioni equivalenti. "Quali clienti hanno almeno un ordine?" si può scrivere con un `IN`, con un `EXISTS` o con una `JOIN`: tre frasi diverse per un'unica richiesta. Come in italiano ("non è vero che nessuno ha risposto" e "qualcuno ha risposto"), le formulazioni equivalenti non sono tutte ugualmente chiare, né ugualmente sicure.

Dopo aver imparato le join (guide [01](01-prodotto-cartesiano-e-inner-join.md) e [02](02-outer-join-cross-join-e-self-join.md)) e le sottoquery ([guida 03](03-sottoquery.md)), ora devi saper **scegliere**. Questa guida è il confronto: per ogni scelta vediamo leggibilità, correttezza (ci sono differenze se compaiono i `NULL`?), duplicati e prestazioni. In particolare affronteremo il più famoso bug silenzioso di SQL, `NOT IN` con i `NULL`, che ha prodotto report sbagliati in innumerevoli applicazioni senza mai generare un errore.

Chiuderemo con `ANY` e `ALL`, che generalizzano il confronto fra un valore e un intero insieme di valori. Sono meno usati, ma completano il quadro e fanno capire bene la differenza fra "almeno uno" e "tutti".

## Come ragiona il DBMS: semi-join e anti-join

Le operazioni "esiste almeno una corrispondenza" e "non esiste nessuna corrispondenza" hanno un nome nell'algebra relazionale: **semi-join** e **anti-join**. A differenza della join normale non restituiscono colonne dell'altra tabella e non moltiplicano mai le righe. `IN`/`EXISTS` sono la forma di semi-join, `NOT IN`/`NOT EXISTS`/`LEFT JOIN ... IS NULL` la forma di anti-join.

```mermaid
flowchart LR
    A[clienti] --> S{esiste un ordine<br/>con quel id_cliente?}
    S -->|sì: semi-join, IN / EXISTS| R1[cliente nel risultato<br/>una sola volta]
    S -->|no: anti-join, NOT EXISTS| R2[cliente nel risultato]
```

Per la domanda "quali clienti hanno almeno un ordine?" esistono tre soluzioni equivalenti: `IN`, `EXISTS` e `JOIN`. Vediamole sullo stesso problema.

## Le tre soluzioni

**1. `IN` con sottoquery di lista**

```sql
SELECT nome, cognome FROM clienti
WHERE id_cliente IN (SELECT id_cliente FROM ordini)
ORDER BY id_cliente;
```

**2. `EXISTS` con sottoquery correlata**: `EXISTS` è vero se la sottoquery restituisce **almeno una riga**; il contenuto del `SELECT` interno è irrilevante (per convenzione `SELECT 1`).

```sql
SELECT c.nome, c.cognome FROM clienti c
WHERE EXISTS (SELECT 1 FROM ordini o WHERE o.id_cliente = c.id_cliente)
ORDER BY c.id_cliente;
```

Entrambe restituiscono:

```text
+--------+---------+
| nome   | cognome |
+--------+---------+
| Anna   | Rossi   |
| Marco  | Bianchi |
| Luca   | Verdi   |
| Sara   | Neri    |
| Giulia | Russo   |
| Paolo  | Ferrari |
| Elena  | Gallo   |
| Davide | Conti   |
| Franco | Greco   |
+--------+---------+
9 rows in set (0.00 sec)
```

**3. `JOIN`**: attenzione, un cliente con più ordini compare più volte!

```sql
SELECT c.id_cliente, c.nome, c.cognome
FROM clienti c JOIN ordini o ON o.id_cliente = c.id_cliente
WHERE c.id_cliente <= 2 ORDER BY 1;
```

```text
+------------+-------+---------+
| id_cliente | nome  | cognome |
+------------+-------+---------+
|          1 | Anna  | Rossi   |
|          1 | Anna  | Rossi   |
|          1 | Anna  | Rossi   |
|          2 | Marco | Bianchi |
|          2 | Marco | Bianchi |
+------------+-------+---------+
5 rows in set (0.00 sec)
```

Anna ha 3 ordini, Marco 2 (vedi il conteggio della guida 03): la join moltiplica le righe. Serve `SELECT DISTINCT` per ottenere gli stessi 9 clienti.

Stesso concetto con una condizione aggiuntiva: clienti con almeno un ordine **in lavorazione**. `IN` ed `EXISTS` restituiscono lo stesso risultato:

```sql
SELECT c.cognome
FROM clienti c
WHERE EXISTS (SELECT 1 FROM ordini o
              WHERE o.id_cliente = c.id_cliente      -- correlazione
                AND o.stato = 'in_lavorazione')      -- condizione aggiuntiva
ORDER BY c.id_cliente;
-- equivalente: WHERE id_cliente IN (SELECT id_cliente FROM ordini WHERE stato = 'in_lavorazione')
```

```text
+---------+
| cognome |
+---------+
| Rossi   |
| Neri    |
| Conti   |
+---------+
3 rows in set (0.00 sec)
```

> **Best practice**
> Dentro `EXISTS` scrivi `SELECT 1` (o `SELECT *`): rende evidente che non ti interessano le colonne, solo l'esistenza della riga. Metti sempre la condizione di correlazione (`o.id_cliente = c.id_cliente`): senza, la sottoquery non dipende dalla riga esterna ed `EXISTS` diventa vero o falso per *tutte* le righe.

> **Tip & Trick**
> Per stabilire quale forma è più veloce sui tuoi dati non indovinare: anteponi `EXPLAIN` alle due query e confronta i piani (in MariaDB cerca `type` e `rows`; con un indice su `ordini.id_cliente` il costo è basso in entrambi i casi).

## Confronto

| Criterio | `IN` | `EXISTS` | `JOIN` |
|---|---|---|---|
| Leggibilità | ottima per liste semplici | buona, esprime "esiste un..." | ottima se servono colonne dell'altra tabella |
| Duplicati | no (filtro, non moltiplica) | no | **sì**, serve `DISTINCT` |
| Colonne dell'altra tabella | non accessibili | non accessibili | accessibili |
| `NULL` nella lista | **pericoloso con `NOT IN`** | sicuro | sicuro |
| Prestazioni | buone con liste piccole o indicizzate | ottime con indice sulla colonna di correlazione (si ferma alla prima corrispondenza) | ottime con indici; l'ottimizzatore ha più libertà |

Regole pratiche:

- servono **colonne** dell'altra tabella → `JOIN`;
- serve solo **verificare l'esistenza** → `EXISTS` (o `IN`), senza duplicati e senza `DISTINCT`;
- esclusione ("non hanno...") → `NOT EXISTS` o `LEFT JOIN ... IS NULL`, **mai** `NOT IN` su colonne che possono contenere `NULL`.

> **Errori comuni – alias sbagliato nella correlazione**
> ```sql
> SELECT c.cognome FROM clienti c
> WHERE EXISTS (SELECT 1 FROM ordini o WHERE o.id_cliente = cl.id_cliente);
> ```
> `ERROR 1054 (42S22): Unknown column 'cl.id_cliente' in 'where clause'`
> **Correzione:** nella sottoquery usa lo stesso alias definito nella query esterna (`c.id_cliente`). Senza alias esterno la correlazione non è possibile.

> **Differenze tra DBMS**
> Le prestazioni dipendono dal DBMS e dalla versione: MariaDB ≥ 10.x e PostgreSQL trasformano spesso `IN`/`EXISTS` in semi-join. Verifica con `EXPLAIN` invece di fidarti di regole generali.

## Il trabocchetto di NOT IN con i NULL

Quali **categorie** non hanno nessun prodotto? Scriviamo, in modo apparentemente corretto:

```sql
SELECT nome FROM categorie
WHERE id_categoria NOT IN (SELECT id_categoria FROM prodotti);
```

```text
Empty set (0.00 sec)
```

Risultato **vuoto**, ma "Giochi" non ha prodotti! Il motivo: `prodotti.id_categoria` contiene un `NULL` (Poster vintage). `x NOT IN (1,2,3,4,NULL)` equivale a `x<>1 AND x<>2 AND x<>3 AND x<>4 AND x<>NULL`; l'ultimo termine è `UNKNOWN`, quindi l'intera condizione non può mai essere vera (nella logica a tre valori `TRUE AND UNKNOWN = UNKNOWN`). Per `id_categoria = 5` abbiamo `5<>1 … AND UNKNOWN`, scartata.

Per vedere il meccanismo in azione senza tabelle, prova direttamente le espressioni (il client mostra `NULL`, `1`, `0`):

```sql
SELECT 5 NOT IN (1, 2, NULL) AS a,   -- NULL: 5<>1 AND 5<>2 AND 5<>NULL = TRUE AND TRUE AND UNKNOWN
       5 NOT IN (1, 2, 3)    AS b,   -- 1: tutti i confronti sono veri
       1 NOT IN (1, NULL)    AS c,   -- 0: un confronto è falso, quindi il tutto è falso
       5 IN (1, NULL)        AS d;   -- NULL: nessun vero, ma anche un UNKNOWN
```

```text
+------+---+---+------+
| a    | b | c | d    |
+------+---+---+------+
| NULL | 1 | 0 | NULL |
+------+---+---+------+
1 row in set (0.00 sec)
```

La tabella di verità della logica a tre valori spiega tutto: `AND` è vero solo se *tutti* gli operandi sono veri, ed è falso se *almeno uno* è falso; con un `UNKNOWN` e il resto vero il risultato è `UNKNOWN`, e `WHERE` scarta le righe che non valgono `TRUE`.

| `A` | `B` | `A AND B` | `A OR B` |
|---|---|---|---|
| TRUE | UNKNOWN | UNKNOWN | TRUE |
| FALSE | UNKNOWN | FALSE | UNKNOWN |
| UNKNOWN | UNKNOWN | UNKNOWN | UNKNOWN |

Per questo `IN` (che è un `OR` di uguaglianze) "perdona" i `NULL` (basta un `TRUE`), mentre `NOT IN` (un `AND` di disuguaglianze) no.

> **Tip & Trick**
> Per testare al volo se una colonna può dare problemi con `NOT IN`: `SELECT COUNT(*) FROM prodotti WHERE id_categoria IS NULL;` (qui 1). Se non è 0, evita `NOT IN`.

Tre correzioni equivalenti, tutte con lo stesso risultato:

```sql
-- a) NOT EXISTS
SELECT nome FROM categorie c
WHERE NOT EXISTS (SELECT 1 FROM prodotti p WHERE p.id_categoria = c.id_categoria);

-- b) NOT IN con esclusione esplicita dei NULL
SELECT nome FROM categorie
WHERE id_categoria NOT IN (SELECT id_categoria FROM prodotti WHERE id_categoria IS NOT NULL);

-- c) anti-join
SELECT c.nome FROM categorie c
LEFT JOIN prodotti p ON p.id_categoria = c.id_categoria
WHERE p.id_prodotto IS NULL;
```

```text
+--------+
| nome   |
+--------+
| Giochi |
+--------+
1 row in set (0.00 sec)
```

Se invece la sottoquery non può restituire `NULL` (come `dettaglio_ordini.id_prodotto`, parte della chiave primaria), `NOT IN` funziona: i prodotti mai ordinati sono

```sql
SELECT nome FROM prodotti
WHERE id_prodotto NOT IN (SELECT id_prodotto FROM dettaglio_ordini)
ORDER BY nome;
```

```text
+--------------------+
| nome               |
+--------------------+
| Monitor 24 pollici |
| Poster vintage     |
| Zaino da trekking  |
+--------------------+
3 rows in set (0.00 sec)
```

> **Errori comuni – `NOT IN` che "non trova niente"**
> Non c'è alcun messaggio d'errore: il DBMS restituisce semplicemente `Empty set`. È un bug silenzioso, per questo è pericoloso. **Correzione:** `NOT EXISTS`, `LEFT JOIN ... IS NULL`, oppure `WHERE col IS NOT NULL` nella sottoquery.

> **Best practice**
> Per le esclusioni adotta `NOT EXISTS` come scelta predefinita: è corretto anche se in futuro i dati conterranno `NULL`.

## ANY e ALL

Confrontano un valore con **tutti** i valori restituiti da una sottoquery di lista:

| Costrutto | Vero se il confronto è vero... | Equivalente |
|---|---|---|
| `x = ANY (lista)` | per **almeno uno** | `x IN (lista)` |
| `x > ANY (lista)` | per almeno uno | `x > MIN(lista)` |
| `x > ALL (lista)` | per **tutti** | `x > MAX(lista)` |
| `x <> ALL (lista)` | per tutti | `x NOT IN (lista)` |

Prodotti più cari di **tutti** i prodotti della categoria Casa (24,90 e 129,00):

```sql
SELECT nome, prezzo
FROM prodotti
WHERE prezzo > ALL (SELECT prezzo FROM prodotti WHERE id_categoria = 3)   -- maggiore di ogni prezzo della lista
ORDER BY prezzo;
```

```text
+---------------------+--------+
| nome                | prezzo |
+---------------------+--------+
| Monitor 24 pollici  | 149.00 |
| Notebook 15 pollici | 799.00 |
+---------------------+--------+
2 rows in set (0.00 sec)
```

Con `ANY`: libri più cari di *almeno un* prodotto Casa, cioè con prezzo > 24,90:

```sql
SELECT nome, prezzo
FROM prodotti
WHERE id_categoria = 2
  AND prezzo > ANY (SELECT prezzo FROM prodotti WHERE id_categoria = 3)
ORDER BY nome;
```

```text
+--------------------+--------+
| nome               | prezzo |
+--------------------+--------+
| Introduzione a SQL |  29.90 |
| Manuale di Python  |  34.00 |
+--------------------+--------+
2 rows in set (0.00 sec)
```

> **Errori comuni – ANY/ALL con lista vuota o `NULL`**
> `x > ALL (lista vuota)` è **vero** per ogni riga; `x > ALL` con un `NULL` nella lista non è mai vero (stesso meccanismo di `NOT IN`). Filtra i `NULL` nella sottoquery.

> **Differenze tra DBMS**
> `ANY`/`ALL` sono supportati da MySQL/MariaDB e PostgreSQL; **SQLite non li supporta**: usa `MAX`/`MIN` come in tabella.

> **Tip & Trick**
> `MAX`/`MIN` (con sottoquery scalare) sono spesso più leggibili e veloci di `ALL`/`ANY`.

---
Precedente: [03](03-sottoquery.md) · Successiva: [05 – Operatori insiemistici e CTE](05-operatori-insiemistici-e-cte.md)
