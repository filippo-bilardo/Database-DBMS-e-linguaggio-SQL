# 02 – La clausola WHERE: filtrare le righe

Una tabella reale contiene migliaia o milioni di righe, ma una domanda concreta ne riguarda quasi sempre poche: «i prodotti sotto i 20 euro», «gli ordini di marzo», «i clienti di Torino». Leggere tutto e filtrare a mano nell'applicazione sarebbe lento (si trasferirebbero dati inutili) e fragile. `WHERE` risolve il problema spostando il filtro **dentro il DBMS**, che può anche usare gli indici per trovare le righe senza leggerle tutte.

Un'analogia: `WHERE` è il filtro di un foglio di calcolo, o il cestino di un sistema di raccolta differenziata: ogni riga passa davanti al «controllore», che applica la stessa domanda (il *predicato*) e la lascia passare solo se la risposta è «sì». Il predicato può essere semplice (`prezzo > 100`) o composto con operatori logici, intervalli, liste e pattern: gli strumenti di questa guida.

Nella guida 01 abbiamo scelto le colonne (proiezione); qui scegliamo le righe (selezione). Un avvertimento che anticipa la guida 03: per `WHERE` una riga passa **solo** se il predicato è vero; quando il risultato è «sconosciuto» (a causa dei `NULL`) la riga viene scartata, e questo è all'origine di molti errori silenziosi. Nella guida 06 vedremo infine perché `WHERE` non può usare gli alias definiti nella `SELECT`.

`WHERE` seleziona le **righe** che soddisfano una **condizione** (un *predicato*). Il DBMS valuta la condizione su ogni riga e tiene solo quelle per cui il risultato è **vero**. Le righe per cui è falso — o sconosciuto (guida 03) — vengono scartate.

```sql
SELECT nome, prezzo
FROM prodotti
WHERE prezzo > 100       -- predicato: vero/falso per ogni riga
ORDER BY prezzo;
```

```text
+---------------------+--------+
| nome                | prezzo |
+---------------------+--------+
| Sedia ergonomica    | 129.00 |
| Monitor 24 pollici  | 149.00 |
| Notebook 15 pollici | 799.00 |
+---------------------+--------+
3 rows in set (0.00 sec)
```

## 1. Operatori di confronto

| Operatore | Significato | Note |
|-----------|-------------|------|
| `=` | uguale | un solo `=` (non `==`) |
| `<>` oppure `!=` | diverso | `<>` è lo standard SQL |
| `<` `<=` `>` `>=` | ordinamento | valgono per numeri, testi e date |

Le **stringhe** vanno fra apici singoli (`'Torino'`), i numeri no. Le **date** si scrivono come stringhe in formato ISO `'AAAA-MM-GG'`. In MySQL il confronto fra testi è per default **insensibile a maiuscole/minuscole** (collation `utf8mb4_general_ci` o simili); in PostgreSQL e SQLite `=` è invece sensibile (SQLite lo è per `=`, non per `LIKE`).

> **Errori comuni**
> Usare i doppi apici per un valore di testo: `WHERE citta = "Torino"` in MySQL funziona, ma in PostgreSQL dà `ERROR: column "Torino" does not exist` perché i doppi apici indicano un *identificatore*. Usa sempre gli **apici singoli** per i valori.

Il confronto fra tipi diversi segue regole di conversione: `prezzo > '100'` funziona perché MySQL converte la stringa in numero, ma è bene confrontare sempre valori dello **stesso tipo**. Per i testi, maiuscole e minuscole contano o meno secondo la *collation*: nel Negozio `citta = 'torino'` trova comunque i clienti di Torino in MySQL/MariaDB, mentre in PostgreSQL e SQLite no.

> **Tip & Trick**
> Per forzare il confronto sensibile alle maiuscole in MySQL usa `WHERE BINARY citta = 'torino'`; per renderlo insensibile in PostgreSQL usa `LOWER(citta) = 'torino'` (o `ILIKE`).

## 2. Operatori logici: AND, OR, NOT

Più condizioni si combinano così:

| Operatore | Il risultato è vero quando… |
|-----------|------------------------------|
| `A AND B` | A e B sono entrambe vere |
| `A OR B`  | almeno una fra A e B è vera |
| `NOT A`   | A è falsa |

```sql
SELECT nome, prezzo, giacenza
FROM prodotti
WHERE id_categoria = 1 AND prezzo < 60   -- Informatica E sotto i 60 euro
ORDER BY prezzo;
```

```text
+--------------------+--------+----------+
| nome               | prezzo | giacenza |
+--------------------+--------+----------+
| Cavo USB-C         |   7.90 |      200 |
| Mouse wireless     |  19.90 |       50 |
| Cuffie bluetooth   |  49.90 |       35 |
| Tastiera meccanica |  59.90 |       25 |
+--------------------+--------+----------+
4 rows in set (0.00 sec)
```

### Precedenza: AND lega più di OR

Come nell'aritmetica la moltiplicazione precede l'addizione, in SQL l'ordine di valutazione è **`NOT`, poi `AND`, poi `OR`**. Vogliamo i prodotti di Sport o Casa che costano meno di 50 €. Questa versione sembra giusta ma non lo è:

```sql
SELECT nome, id_categoria, prezzo
FROM prodotti
WHERE id_categoria = 4 OR id_categoria = 3 AND prezzo < 50   -- = 4 OR (3 AND <50)
ORDER BY id_prodotto;
```

```text
+----------------------+--------------+--------+
| nome                 | id_categoria | prezzo |
+----------------------+--------------+--------+
| Lampada da scrivania |            3 |  24.90 |
| Pallone da calcio    |            4 |  19.90 |
| Racchetta da tennis  |            4 |  89.00 |
| Zaino da trekking    |            4 |  64.50 |
+----------------------+--------------+--------+
4 rows in set (0.00 sec)
```

La racchetta (89 €) e lo zaino (64,50 €) compaiono perché la condizione `prezzo < 50` si lega solo alla categoria 3. Con le **parentesi** si ottiene ciò che si intendeva:

```sql
SELECT nome, id_categoria, prezzo
FROM prodotti
WHERE (id_categoria = 4 OR id_categoria = 3) AND prezzo < 50
ORDER BY id_prodotto;
```

```text
+----------------------+--------------+--------+
| nome                 | id_categoria | prezzo |
+----------------------+--------------+--------+
| Lampada da scrivania |            3 |  24.90 |
| Pallone da calcio    |            4 |  19.90 |
+----------------------+--------------+--------+
2 rows in set (0.00 sec)
```

> **Best practice**
> Quando mescoli `AND` e `OR`, scrivi **sempre le parentesi**, anche se non strettamente necessarie: chi legge non deve ricordare la tabella delle precedenze.

Riepilogo delle **precedenze** nel `WHERE`, dalla più alta alla più bassa:

| Livello | Operatori |
|---------|-----------|
| 1 | parentesi `( )` |
| 2 | `*  /  %` poi `+  -` |
| 3 | confronti `=  <>  <  >  <=  >=`, `BETWEEN`, `IN`, `LIKE`, `IS NULL` |
| 4 | `NOT` |
| 5 | `AND` |
| 6 | `OR` |

Un altro esempio sul Negozio: i prodotti **esauriti o molto abbondanti** (giacenza 0 oppure oltre 100) si esprimono con un `OR`, perché sono due casi alternativi:

```sql
SELECT nome, giacenza
FROM prodotti
WHERE giacenza = 0 OR giacenza > 100   -- due casi alternativi
ORDER BY id_prodotto;
```

```text
+--------------------+----------+
| nome               | giacenza |
+--------------------+----------+
| Monitor 24 pollici |        0 |
| Zaino da trekking  |        0 |
| Cavo USB-C         |      200 |
+--------------------+----------+
3 rows in set (0.00 sec)
```

> **Errori comuni**
> Scrivere due confronti «all'italiana»: `WHERE prezzo > 10 AND < 50;` dà
> `ERROR 1064 (42000): You have an error in your SQL syntax; ... near '< 50' at line 1`. Ogni condizione richiede entrambi gli operandi: `prezzo > 10 AND prezzo < 50`. Altro errore frequente è `WHERE stato = 'spedito' OR 'annullato'` che **non** dà errore ma è sbagliato: `'annullato'` da solo viene valutato come numero (0, falso), quindi la condizione equivale a `stato = 'spedito'`. Si scrive `stato IN ('spedito', 'annullato')`.

`NOT` nega un'intera condizione: `WHERE NOT (prezzo >= 30)` equivale a `WHERE prezzo < 30` e restituisce 7 prodotti (da Cavo USB-C a Introduzione a SQL). Quando possibile preferisci l'operatore opposto: è più leggibile.

## 3. BETWEEN: intervalli

`x BETWEEN a AND b` equivale a `x >= a AND x <= b`: gli **estremi sono inclusi**.

```sql
SELECT nome, prezzo
FROM prodotti
WHERE prezzo BETWEEN 20 AND 50     -- 20 <= prezzo <= 50
ORDER BY prezzo, nome;
```

```text
+----------------------+--------+
| nome                 | prezzo |
+----------------------+--------+
| Lampada da scrivania |  24.90 |
| Introduzione a SQL   |  29.90 |
| Manuale di Python    |  34.00 |
| Cuffie bluetooth     |  49.90 |
+----------------------+--------+
4 rows in set (0.00 sec)
```

Funziona anche con le date: tutti gli ordini di marzo 2024.

```sql
SELECT id_ordine, data_ordine
FROM ordini
WHERE data_ordine BETWEEN '2024-03-01' AND '2024-03-31'
ORDER BY data_ordine;
```

```text
+-----------+-------------+
| id_ordine | data_ordine |
+-----------+-------------+
|         4 | 2024-03-03  |
|         5 | 2024-03-15  |
|         6 | 2024-03-28  |
+-----------+-------------+
3 rows in set (0.00 sec)
```

> **Errori comuni**
> Con colonne `DATETIME`/`TIMESTAMP`, `BETWEEN '2024-03-01' AND '2024-03-31'` **esclude** gli istanti del 31 marzo dopo le 00:00:00 (`'2024-03-31'` significa `'2024-03-31 00:00:00'`). Per gli intervalli di tempo usa l'estremo superiore *aperto*: `data >= '2024-03-01' AND data < '2024-04-01'`. Nessun errore dal DBMS: semplicemente righe «mancanti».

## 4. IN: appartenenza a un insieme

`x IN (v1, v2, …)` equivale a `x = v1 OR x = v2 OR …` ma è più compatto.

```sql
SELECT id_ordine, stato
FROM ordini
WHERE stato IN ('spedito', 'annullato')
ORDER BY id_ordine;
```

```text
+-----------+-----------+
| id_ordine | stato     |
+-----------+-----------+
|         4 | spedito   |
|         6 | annullato |
|         8 | spedito   |
|        13 | spedito   |
+-----------+-----------+
4 rows in set (0.00 sec)
```

Come per gli altri operatori esiste la forma negata: `NOT IN`, `NOT BETWEEN`, `NOT LIKE`. Ad esempio, gli ordini ancora «aperti» (né consegnati né annullati):

```sql
SELECT id_ordine, stato
FROM ordini
WHERE stato NOT IN ('consegnato', 'annullato')
ORDER BY id_ordine;
```

```text
+-----------+----------------+
| id_ordine | stato          |
+-----------+----------------+
|         4 | spedito        |
|         8 | spedito        |
|         9 | in_lavorazione |
|        11 | in_lavorazione |
|        13 | spedito        |
|        14 | in_lavorazione |
+-----------+----------------+
6 rows in set (0.00 sec)
```

`NOT BETWEEN 10 AND 100` seleziona i prezzi *fuori* intervallo (7,90 €, 9,90 €, 129 €, 149 €, 799 €), cioè `prezzo < 10 OR prezzo > 100`.

> **Best practice**
> Preferisci `IN` a una catena di `OR` sulla stessa colonna: è più corto, meno soggetto a errori di precedenza e il DBMS lo ottimizza altrettanto bene (o meglio).

`NOT IN` esclude i valori elencati; attenzione però ai `NULL` (guida 03). Nel capitolo 06 vedremo che dentro le parentesi può comparire anche una sottoquery.

## 5. LIKE: ricerca per pattern

`LIKE` confronta un testo con un **modello** che usa due caratteri jolly:

| Jolly | Significato | Esempio | Corrisponde a |
|-------|-------------|---------|---------------|
| `%` | zero o più caratteri qualsiasi | `'R%'` | Rossi, Russo |
| `_` | esattamente un carattere | `'_o%'` | Notebook, Mouse, Romanzo… |

```sql
SELECT nome, cognome
FROM clienti
WHERE cognome LIKE 'R%'      -- cognomi che iniziano per R
ORDER BY id_cliente;
```

```text
+--------+---------+
| nome   | cognome |
+--------+---------+
| Anna   | Rossi   |
| Giulia | Russo   |
| Marco  | Rossi   |
+--------+---------+
3 rows in set (0.00 sec)
```

Altri modelli utili sul Negozio: `nome LIKE '%pollici'` (finisce per «pollici»: 2 prodotti), `email LIKE '%rossi%'` (contiene «rossi»: 2 clienti), `nome LIKE '_o%'` (seconda lettera «o»: 5 prodotti). Per cercare un `%` o `_` letterale si usa il carattere di escape: `LIKE '50\%%'` in MySQL (oppure `LIKE '50!%%' ESCAPE '!'`, valido ovunque).

> **Best practice**
> Un pattern che **inizia con `%`** (`LIKE '%rossi'`) impedisce al DBMS di usare un indice sulla colonna e costringe a leggere tutte le righe. Con `LIKE 'Ros%'` invece l'indice è sfruttabile (capitolo 08).

> **Differenze tra DBMS**
> In MySQL e SQLite `LIKE` ignora maiuscole/minuscole (SQLite solo per l'ASCII). In PostgreSQL `LIKE` è **sensibile**: per ignorarle si usa `ILIKE`. 

Quando i valori da confrontare sono tre o quattro, `LIKE` con `OR` è accettabile: `nome LIKE 'Cavo%' OR nome LIKE '%USB%'` trova «Cavo USB-C». Per ricerche testuali serie su grandi volumi esistono però gli **indici full-text** (capitolo 08), più veloci e capaci di ordinare per pertinenza.

> **Errori comuni**
> Cercare una parola intera con `=` e il carattere jolly: `WHERE cognome = 'R%'` **non dà errore** ma restituisce `Empty set (0.00 sec)`: senza `LIKE` il `%` è un carattere normale. Correzione: `WHERE cognome LIKE 'R%'`.

> **Tip & Trick**
> Con `LIKE` il carattere `_` vale «un carattere qualsiasi»: utile per formati fissi, ad esempio `codice LIKE 'AB__'` (due caratteri qualsiasi dopo «AB»). Ricorda che lo spazio finale può falsare i confronti con `=`: MySQL ignora gli spazi finali nei `CHAR/VARCHAR` con `=`, ma non con `LIKE`.

## 6. REGEXP: espressioni regolari (cenni)

Quando `LIKE` non basta, MySQL/MariaDB offrono `REGEXP` (sinonimo `RLIKE`) con le espressioni regolari: `^` inizio, `$` fine, `[BV]` uno fra i caratteri, `|` alternativa, `.` un carattere qualsiasi.

```sql
SELECT nome, cognome
FROM clienti
WHERE cognome REGEXP '^[BV]'    -- cognomi che iniziano per B o V
ORDER BY id_cliente;
```

```text
+-------+---------+
| nome  | cognome |
+-------+---------+
| Marco | Bianchi |
| Luca  | Verdi   |
| Anna  | Bruno   |
+-------+---------+
3 rows in set (0.00 sec)
```

> **Differenze tra DBMS**
> PostgreSQL usa l'operatore `~` (`cognome ~ '^[BV]'`, `~*` per ignorare il maiuscolo); SQLite non ha `REGEXP` di default (richiede un'estensione). `REGEXP` non sfrutta gli indici: usalo con parsimonia.

## 7. Confronto fra operatori

| Obiettivo | Operatore | Indici sfruttabili? |
|-----------|-----------|----------------------|
| Valore esatto | `=` | sì |
| Intervallo | `BETWEEN`, `>=`/`<` | sì |
| Elenco di valori | `IN` | sì |
| Prefisso | `LIKE 'abc%'` | sì |
| Contiene / suffisso | `LIKE '%abc%'` | no |
| Pattern complesso | `REGEXP` | no |

> **Tip & Trick**
> Un `LIMIT` alla fine di una query di prova (`... LIMIT 10;`) evita di inondare il terminale su tabelle grandi. E per debug di un `WHERE` complesso, parti dalla `SELECT *` senza filtro e aggiungi **una condizione alla volta**.

---

⬅️ [01 – SELECT, alias, espressioni e DISTINCT](01-select-alias-espressioni-distinct.md) · ➡️ [03 – NULL e logica a tre valori](03-null-logica-tre-valori.md)
