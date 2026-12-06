# 02 – Outer join, CROSS JOIN e self join

## Introduzione

Nella [guida 01](01-prodotto-cartesiano-e-inner-join.md) abbiamo visto che l'`INNER JOIN` è una "porta selettiva": passa solo ciò che ha un partner dall'altra parte. Per molte domande è esattamente ciò che serve, ma per altre è una trappola. Se un direttore chiede "l'elenco di tutti i clienti con il numero di ordini", e tu usi una `INNER JOIN`, i clienti che non hanno mai ordinato **spariscono dal report**, e con loro proprio l'informazione più interessante: chi sono i clienti inattivi. Il risultato è corretto dal punto di vista logico, ma risponde a una domanda diversa da quella posta.

Un'analogia: immagina l'appello in una classe. L'`INNER JOIN` elenca solo gli studenti che hanno consegnato il compito; la `LEFT JOIN` parte dall'elenco completo della classe e accanto a ciascuno scrive il voto, lasciando uno spazio vuoto (`NULL`) per chi non ha consegnato. Le **outer join** (join esterne) servono a questo: scegliere quale elenco è "quello completo" e non perdere mai le sue righe.

In questa guida vedremo le tre varianti di outer join, la tecnica dell'anti-join per cercare le assenze, poi due casi speciali che non usano il collegamento chiave esterna → chiave primaria: il `CROSS JOIN` (tutte le combinazioni) e la **self join** (una tabella unita a se stessa). Ci servirà il `NULL` e la logica a tre valori del capitolo 5; nella [guida 03](03-sottoquery.md) ritroveremo le stesse domande risolte con le sottoquery e nella [guida 04](04-in-exists-join-e-not-in.md) le confronteremo.

## Definizione rigorosa

Una **outer join** restituisce tutte le righe dell'inner join *più* le righe del lato (o dei lati) "preservato" che non hanno trovato partner, completate con `NULL` per le colonne del lato non preservato. Il lato preservato è quello indicato da `LEFT`, `RIGHT` o da entrambi (`FULL`). Il lato "sinistro" è la tabella scritta **prima** della parola `JOIN`.

Conseguenza importante: le colonne del lato non preservato possono essere `NULL` in due modi diversi, per assenza del partner **o** perché il dato è davvero `NULL`. Per distinguerli si testa sempre una colonna `NOT NULL` (di solito la chiave primaria).

## Il problema delle righe senza corrispondenza

L'`INNER JOIN` scarta le righe prive di partner. Spesso però sono proprio quelle che interessano: "quali clienti non hanno mai ordinato?". Le **outer join** (join esterne) conservano le righe di un lato anche senza corrispondenza, riempiendo con `NULL` le colonne dell'altro.

| Join | Righe conservate |
|---|---|
| `INNER JOIN` | solo le coppie con corrispondenza |
| `LEFT JOIN` | tutte le righe della tabella **di sinistra** (quella prima di `JOIN`) |
| `RIGHT JOIN` | tutte le righe della tabella **di destra** |
| `FULL OUTER JOIN` | tutte le righe di entrambe |

```mermaid
flowchart TB
    subgraph LEFT JOIN
    L1[sinistra con partner] --- R1[destra]
    L2[sinistra senza partner] -.NULL.- R2[colonne destra = NULL]
    end
```

## LEFT JOIN

Elenchiamo le categorie "Casa" e "Giochi" con i loro prodotti:

```sql
SELECT c.nome AS categoria, p.nome AS prodotto
FROM categorie c
LEFT JOIN prodotti p ON p.id_categoria = c.id_categoria   -- categorie è a sinistra: le conserva tutte
WHERE c.id_categoria IN (3, 5)
ORDER BY 1, 2;
```

```text
+-----------+----------------------+
| categoria | prodotto             |
+-----------+----------------------+
| Casa      | Lampada da scrivania |
| Casa      | Sedia ergonomica     |
| Giochi    | NULL                 |
+-----------+----------------------+
3 rows in set (0.00 sec)
```

"Giochi" compare con `NULL` al posto del prodotto: non ne ha.

### LEFT JOIN e conteggi: il confronto con `COUNT`

Un uso molto frequente della `LEFT JOIN` è il conteggio per gruppo (anticipiamo `COUNT` e `GROUP BY` del capitolo 7, che raggruppa le righe e le conta). Numero di ordini per alcuni clienti, inclusi quelli senza ordini:

```sql
SELECT c.id_cliente, c.cognome,
       COUNT(o.id_ordine) AS n_ordini          -- conta solo i valori non NULL del lato destro
FROM clienti c
LEFT JOIN ordini o ON o.id_cliente = c.id_cliente
WHERE c.id_cliente IN (1, 9, 11)
GROUP BY c.id_cliente, c.cognome
ORDER BY 1;
```

```text
+------------+---------+----------+
| id_cliente | cognome | n_ordini |
+------------+---------+----------+
|          1 | Rossi   |        3 |
|          9 | Marino  |        0 |
|         11 | Bruno   |        0 |
+------------+---------+----------+
3 rows in set (0.00 sec)
```

Con una `INNER JOIN` i clienti 9 e 11 non apparirebbero affatto: il conteggio "0" esiste solo con la outer join.

> **Errori comuni – `COUNT(*)` con la `LEFT JOIN`**
> `COUNT(*)` conta le **righe**, e la riga di una categoria senza prodotti esiste (con `NULL` a destra): il risultato è 1 invece di 0, senza alcun messaggio d'errore.
> ```sql
> SELECT c.nome, COUNT(*) AS n_prodotti          -- sbagliato: Giochi risulta 1
> FROM categorie c LEFT JOIN prodotti p ON p.id_categoria = c.id_categoria
> GROUP BY c.id_categoria, c.nome;
> ```
> **Correzione:** `COUNT(p.id_prodotto)`, che ignora i `NULL`: per "Giochi" restituisce 0 (con `COUNT(*)` restituirebbe 1).

### Join esterne a catena

Si possono concatenare più `LEFT JOIN`: ogni passo conserva le righe del precedente. Cliente → ordini → righe d'ordine, per tre clienti diversi:

```sql
SELECT c.cognome, o.id_ordine, d.id_prodotto
FROM clienti c
LEFT JOIN ordini o           ON o.id_cliente = c.id_cliente   -- Marino e Rossi (id 12) senza ordini
LEFT JOIN dettaglio_ordini d ON d.id_ordine  = o.id_ordine    -- altrimenti si perderebbero qui
WHERE c.id_cliente IN (7, 9, 12)
ORDER BY c.id_cliente, o.id_ordine, d.id_prodotto;
```

```text
+---------+-----------+-------------+
| cognome | id_ordine | id_prodotto |
+---------+-----------+-------------+
| Gallo   |        10 |           2 |
| Gallo   |        10 |           8 |
| Marino  | NULL      | NULL        |
| Rossi   | NULL      | NULL        |
+---------+-----------+-------------+
4 rows in set (0.00 sec)
```

Se il secondo passo fosse una `INNER JOIN`, la riga con `NULL` del cliente Marino verrebbe scartata (`NULL = qualcosa` non è mai vero): **una inner join dopo una left join annulla l'effetto della outer join**. Mantieni `LEFT` per tutta la catena.

> **Best practice**
> In una catena di join che parte da una tabella "da preservare", scrivi tutte le join successive come `LEFT JOIN` e metti i filtri sulle tabelle opzionali nella clausola `ON` (non in `WHERE`).

### Trovare le righe "orfane" (anti-join)

Combinando `LEFT JOIN` con `WHERE colonna_destra IS NULL` si ottengono le righe di sinistra **senza** corrispondenza. Clienti che non hanno mai fatto ordini:

```sql
SELECT c.id_cliente, c.nome, c.cognome
FROM clienti c
LEFT JOIN ordini o ON o.id_cliente = c.id_cliente
WHERE o.id_ordine IS NULL      -- chiave primaria di ordini: è NULL solo se non c'è corrispondenza
ORDER BY 1;
```

```text
+------------+--------+---------+
| id_cliente | nome   | cognome |
+------------+--------+---------+
|          9 | Chiara | Marino  |
|         11 | Anna   | Bruno   |
|         12 | Marco  | Rossi   |
+------------+--------+---------+
3 rows in set (0.00 sec)
```

Il test va fatto su una colonna **NOT NULL** (meglio la chiave primaria) del lato destro, altrimenti un `NULL` "vero" nei dati viene confuso con l'assenza di partner.

Allo stesso modo, il prodotto senza categoria:

```sql
SELECT p.nome, p.id_categoria, c.nome AS categoria
FROM prodotti p
LEFT JOIN categorie c ON c.id_categoria = p.id_categoria
WHERE c.id_categoria IS NULL
ORDER BY 1;
```

```text
+----------------+--------------+-----------+
| nome           | id_categoria | categoria |
+----------------+--------------+-----------+
| Poster vintage | NULL         | NULL      |
+----------------+--------------+-----------+
1 row in set (0.00 sec)
```

> **Errori comuni – `WHERE` che annulla la `LEFT JOIN`**
> Un filtro sulla tabella destra in `WHERE` elimina le righe con `NULL` e trasforma di fatto la outer join in una inner join. Confronta (prodotti 1, 5, 6, 15; categoria "Libri"):
> ```sql
> -- filtro in ON: i prodotti non-libri restano, con categoria NULL
> SELECT p.nome, c.nome AS categoria FROM prodotti p
> LEFT JOIN categorie c ON c.id_categoria = p.id_categoria AND c.nome = 'Libri'
> WHERE p.id_prodotto IN (1,5,6,15) ORDER BY p.id_prodotto;
> ```
> ```text
> +---------------------+-----------+
> | nome                | categoria |
> +---------------------+-----------+
> | Notebook 15 pollici | NULL      |
> | Introduzione a SQL  | Libri     |
> | Romanzo giallo      | Libri     |
> | Poster vintage      | NULL      |
> +---------------------+-----------+
> 4 rows in set (0.00 sec)
> ```
> Spostando `c.nome = 'Libri'` nel `WHERE` restano solo "Introduzione a SQL" e "Romanzo giallo" (2 righe). Regola: i filtri sul lato *opzionale* vanno in `ON`.

## RIGHT JOIN

`A RIGHT JOIN B` equivale a `B LEFT JOIN A`: cambia solo il lato conservato.

```sql
SELECT c.nome AS categoria, p.nome AS prodotto
FROM prodotti p
RIGHT JOIN categorie c ON c.id_categoria = p.id_categoria   -- categorie (destra) conservata
WHERE c.id_categoria IN (4, 5)
ORDER BY 1, 2;
```

```text
+-----------+---------------------+
| categoria | prodotto            |
+-----------+---------------------+
| Giochi    | NULL                |
| Sport     | Pallone da calcio   |
| Sport     | Racchetta da tennis |
| Sport     | Zaino da trekking   |
+-----------+---------------------+
4 rows in set (0.00 sec)
```

> **Best practice**
> Preferisci sempre `LEFT JOIN` e metti a sinistra la tabella "principale": leggere query con `LEFT` e `RIGHT` mescolati è faticoso e fonte di errori.

## FULL OUTER JOIN

> **Errori comuni – `FULL OUTER JOIN` in MySQL/MariaDB**
> ```sql
> SELECT p.nome, c.nome FROM prodotti p
> FULL OUTER JOIN categorie c ON c.id_categoria = p.id_categoria;
> ```
> `ERROR 1064 (42000): You have an error in your SQL syntax; check the manual that corresponds to your MariaDB server version for the right syntax to use near 'FULL OUTER JOIN categorie c ON c.id_categoria = p.id_categoria' at line 2`
> **Correzione:** emula con `LEFT JOIN ... UNION ... RIGHT JOIN` (vedi sotto).

Conserva le righe senza partner di **entrambi** i lati. Nel Negozio: "Poster vintage" (senza categoria) *e* "Giochi" (senza prodotti).

**PostgreSQL** (nativa):

```sql
SELECT p.nome AS prodotto, c.nome AS categoria
FROM prodotti p
FULL OUTER JOIN categorie c ON c.id_categoria = p.id_categoria;
```

**MySQL/MariaDB** non la supportano: si emula con l'unione di una `LEFT JOIN` e di una `RIGHT JOIN`. `UNION` elimina le righe duplicate (quelle con partner, presenti in entrambe le parti):

```sql
SELECT p.nome AS prodotto, c.nome AS categoria
FROM prodotti p LEFT JOIN categorie c ON c.id_categoria = p.id_categoria
UNION
SELECT p.nome, c.nome
FROM prodotti p RIGHT JOIN categorie c ON c.id_categoria = p.id_categoria
ORDER BY categoria, prodotto;
```

```text
+----------------------+-------------+
| prodotto             | categoria   |
+----------------------+-------------+
| Poster vintage       | NULL        |
| Lampada da scrivania | Casa        |
| Sedia ergonomica     | Casa        |
| NULL                 | Giochi      |
| Cavo USB-C           | Informatica |
| Cuffie bluetooth     | Informatica |
| Monitor 24 pollici   | Informatica |
| Mouse wireless       | Informatica |
| Notebook 15 pollici  | Informatica |
| Tastiera meccanica   | Informatica |
| Introduzione a SQL   | Libri       |
| Manuale di Python    | Libri       |
| Romanzo giallo       | Libri       |
| Pallone da calcio    | Sport       |
| Racchetta da tennis  | Sport       |
| Zaino da trekking    | Sport       |
+----------------------+-------------+
16 rows in set (0.00 sec)
```

14 coppie + Poster + Giochi = 16 righe. Variante più efficiente: una `LEFT JOIN` completa, seguita da `UNION ALL` con le sole righe di `categorie` prive di prodotti (`... WHERE p.id_prodotto IS NULL`): niente eliminazione dei duplicati.

> **Differenze tra DBMS**
> `FULL OUTER JOIN`: nativa in PostgreSQL; non esiste in MySQL/MariaDB (emulazione con `UNION`); SQLite supporta `RIGHT` e `FULL OUTER JOIN` solo dalla versione 3.39; prima mancavano entrambe.

> **Tip & Trick**
> La `FULL OUTER JOIN` serve soprattutto per **riconciliare** due insiemi di dati (es. un elenco di prodotti e un listino): le righe con `NULL` a sinistra o a destra sono le discrepanze. Nel Negozio ne trovi due: il Poster (senza categoria) e Giochi (senza prodotti).

## CROSS JOIN

`CROSS JOIN` è il prodotto cartesiano **voluto**, senza `ON`. Utile per generare tutte le combinazioni (taglie × colori, giorni × fasce orarie) o per affiancare un valore singolo a ogni riga:

```sql
SELECT c.nome AS categoria, p.nome AS prodotto
FROM categorie c
CROSS JOIN (SELECT nome FROM prodotti WHERE id_prodotto = 15) AS p   -- 5 x 1 righe
ORDER BY 1;
```

```text
+-------------+----------------+
| categoria   | prodotto       |
+-------------+----------------+
| Casa        | Poster vintage |
| Giochi      | Poster vintage |
| Informatica | Poster vintage |
| Libri       | Poster vintage |
| Sport       | Poster vintage |
+-------------+----------------+
5 rows in set (0.00 sec)
```

(Il `CROSS JOIN` con una tabella derivata è spiegato nella [guida 03](03-sottoquery.md).)

> **Best practice**
> Usa `CROSS JOIN` solo quando il prodotto cartesiano è l'intento e ne conosci la dimensione (*m × n*): scrivilo esplicitamente, così chi legge capisce che non è una `ON` dimenticata.

## Self join

Una **self join** unisce una tabella con **se stessa**; servono due alias diversi per distinguere i due "ruoli". Esempio: coppie di clienti con lo stesso nome.

```sql
SELECT a.nome, a.cognome, a.id_cliente, b.id_cliente AS id_b
FROM clienti a
JOIN clienti b ON a.nome = b.nome            -- stesso nome
              AND a.id_cliente < b.id_cliente -- ogni coppia una volta sola, mai un cliente con se stesso
ORDER BY 3, 4;
```

```text
+-------+---------+------------+------+
| nome  | cognome | id_cliente | id_b |
+-------+---------+------------+------+
| Anna  | Rossi   |          1 |   11 |
| Marco | Bianchi |          2 |   12 |
+-------+---------+------------+------+
2 rows in set (0.00 sec)
```

La condizione `a.id_cliente < b.id_cliente` evita le coppie (1,1) e i doppioni (1,11)/(11,1). Un altro caso: prodotti con lo stesso prezzo.

```sql
SELECT p1.nome AS prodotto_a, p2.nome AS prodotto_b, p1.prezzo
FROM prodotti p1
JOIN prodotti p2 ON p1.prezzo = p2.prezzo AND p1.id_prodotto < p2.id_prodotto;
```

```text
+----------------+-------------------+--------+
| prodotto_a     | prodotto_b        | prezzo |
+----------------+-------------------+--------+
| Mouse wireless | Pallone da calcio |  19.90 |
+----------------+-------------------+--------+
1 row in set (0.00 sec)
```

La self join serve tipicamente per gerarchie (dipendente → capo), confronti fra righe della stessa tabella e ricerca di duplicati.

> **Tip & Trick**
> Per ricordare le join: disegna due cerchi. `INNER` = intersezione; `LEFT` = cerchio sinistro intero; l'anti-join `LEFT ... IS NULL` = cerchio sinistro **meno** l'intersezione.

---
Precedente: [01](01-prodotto-cartesiano-e-inner-join.md) · Successiva: [03 – Sottoquery](03-sottoquery.md)
