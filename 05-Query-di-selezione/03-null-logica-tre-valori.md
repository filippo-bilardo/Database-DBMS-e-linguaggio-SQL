# 03 – NULL, logica a tre valori e CASE

Nel mondo reale i dati sono spesso incompleti: di un cliente non conosciamo la città, di un prodotto nuovo non è ancora stata decisa la categoria, una recensione può non avere commento. Un database deve poter rappresentare questa situazione senza inventare valori finti come `0`, `''` oppure `'N/D'`, che sarebbero indistinguibili da dati veri (un prezzo di 0 € è un'informazione, un prezzo sconosciuto no). Per questo SQL introduce il valore speciale `NULL`.

Il prezzo da pagare è che la logica del linguaggio non è più a due valori (vero/falso) ma a **tre**: vero, falso e *sconosciuto*. Un'analogia: se non sai dove abita Giulia e ti chiedo «abita a Torino?», non puoi rispondere né sì né no, ma solo «non lo so». E se ti chiedo «Giulia e Chiara abitano nella stessa città?» la risposta è ancora «non lo so», anche se per entrambe la città è mancante.

Questa guida collega la `WHERE` della guida 02 al problema dei dati mancanti: spiega perché certe query «perdono» righe, come individuarle (`IS NULL`), come sostituirle in uscita (`COALESCE`, `IFNULL`) e come costruire colonne condizionali con `CASE`. È anche la base per capire, nei capitoli 06 e 07, i join esterni e le funzioni di aggregazione, che trattano i `NULL` in modo particolare.

## 1. Che cos'è NULL

`NULL` non è un numero, né una stringa vuota: significa **«valore assente o sconosciuto»**. Nel Negozio ci sono tre colonne che lo ammettono: `clienti.citta` (clienti 5 e 9), `prodotti.id_categoria` (il «Poster vintage») e `recensioni.commento` (4 recensioni).

Poiché un valore sconosciuto non può essere confrontato, **ogni confronto che coinvolge `NULL` dà come risultato un terzo valore: `UNKNOWN`** (sconosciuto).

```sql
SELECT 1 + NULL AS somma, NULL = NULL AS uguali, NULL IS NULL AS e_null, COALESCE(NULL, NULL, 3) AS primo_non_null;
```

```text
+-------+--------+--------+----------------+
| somma | uguali | e_null | primo_non_null |
+-------+--------+--------+----------------+
| NULL  | NULL   |      1 |              3 |
+-------+--------+--------+----------------+
1 row in set (0.00 sec)
```

Qualsiasi operazione aritmetica con `NULL` dà `NULL`; `NULL = NULL` **non è vero** (è `UNKNOWN`). Per verificare l'assenza serve l'operatore apposito `IS NULL` (o `IS NOT NULL`).

Il `NULL` si propaga: poiché è sconosciuto, ogni operazione che lo contiene ha risultato sconosciuto.

| Espressione | Risultato |
|-------------|-----------|
| `5 + NULL` | `NULL` |
| `CONCAT('Roma', NULL)` | `NULL` (MySQL) |
| `NULL > 3` | `UNKNOWN` |
| `NULL = NULL` | `UNKNOWN` |
| `NULL AND FALSE` | `FALSE` |
| `NULL OR TRUE` | `TRUE` |

Le ultime due righe mostrano che l'incertezza scompare quando l'altro operando basta a decidere. Nel `SELECT` un `NULL` compare come tale; nella console MySQL si vede la parola `NULL`.

> **Best practice**
> Decidi in fase di progetto (capitolo 03) quali colonne ammettono `NULL`: usa `NOT NULL` quando il dato è sempre disponibile. Se `NULL` ha un significato preciso (es. «ordine non ancora spedito»), documentalo; non mescolarlo con stringhe vuote o valori sentinella nella stessa colonna.

## 2. La logica a tre valori

`WHERE` tiene una riga solo se la condizione è **TRUE**: sia `FALSE` sia `UNKNOWN` la scartano. Le tabelle di verità degli operatori logici con `UNKNOWN` (U):

| A | B | A AND B | A OR B |
|---|---|---------|--------|
| TRUE | U | U | TRUE |
| FALSE | U | FALSE | U |
| U | U | U | U |

| A | NOT A |
|---|-------|
| TRUE | FALSE |
| FALSE | TRUE |
| U | U |

```mermaid
flowchart LR
  R[Riga] --> C{Condizione WHERE}
  C -->|TRUE| K[Riga nel risultato]
  C -->|FALSE| D[Scartata]
  C -->|UNKNOWN| D
```

### Il caso tipico: «diverso da» e i NULL

Quanti clienti **non** abitano a Torino? Sono 12 clienti, 4 a Torino, 2 senza città. Ci aspetteremmo 8:

```sql
SELECT nome, citta
FROM clienti
WHERE citta <> 'Torino'
ORDER BY id_cliente;
```

```text
+--------+--------+
| nome   | citta  |
+--------+--------+
| Marco  | Milano |
| Sara   | Roma   |
| Paolo  | Milano |
| Elena  | Napoli |
| Franco | Roma   |
| Anna   | Napoli |
+--------+--------+
6 rows in set (0.00 sec)
```

Giulia e Chiara (citta `NULL`) mancano: `NULL <> 'Torino'` è `UNKNOWN`. Anche `NOT (citta = 'Torino')` restituisce le stesse 6 righe. Se i clienti senza città vanno inclusi, bisogna dirlo:

```sql
SELECT nome, citta
FROM clienti
WHERE citta <> 'Torino' OR citta IS NULL    -- gestione esplicita del NULL
ORDER BY id_cliente;
```

```text
+--------+--------+
| nome   | citta  |
+--------+--------+
| Marco  | Milano |
| Sara   | Roma   |
| Giulia | NULL   |
| Paolo  | Milano |
| Elena  | Napoli |
| Chiara | NULL   |
| Franco | Roma   |
| Anna   | Napoli |
+--------+--------+
8 rows in set (0.00 sec)
```

## 3. IS NULL e IS NOT NULL

```sql
SELECT nome, cognome FROM clienti WHERE citta IS NULL;
```

```text
+--------+---------+
| nome   | cognome |
+--------+---------+
| Giulia | Russo   |
| Chiara | Marino  |
+--------+---------+
2 rows in set (0.00 sec)
```

> **Errori comuni**
> `SELECT nome FROM clienti WHERE citta = NULL;` **non dà errore**: restituisce `Empty set (0.00 sec)`, perché `citta = NULL` è sempre `UNKNOWN`. È un errore silenzioso, quindi pericoloso. Correzione: `WHERE citta IS NULL`.

> **Tip & Trick**
> MySQL (solo lui) offre l'operatore *null-safe* `<=>`: `citta <=> NULL` è vero se `citta` è `NULL`, e `a <=> b` è vero anche quando entrambi sono `NULL`. PostgreSQL usa `IS NOT DISTINCT FROM`; SQLite `IS`.

Un altro esempio: le recensioni senza commento, etichettate con `CASE` (vedi più avanti) o filtrate con `IS NOT NULL`. Le recensioni con commento sono 6 su 10, perché `commento IS NOT NULL` esclude le 4 con commento mancante.

> **Errori comuni**
> Confondere `NULL` con la stringa vuota o con `0`: `WHERE commento = ''` non trova le recensioni con commento `NULL`, e viceversa `IS NULL` non trova un commento vuoto `''`. Sono due valori diversi. Un'altra sintassi errata è `WHERE citta IS = NULL`, che dà `ERROR 1064 (42000): You have an error in your SQL syntax; ... near '= NULL' at line 1`: la forma corretta è `IS NULL`, senza `=`.

## 4. NOT IN e NULL: una trappola

`x NOT IN (1, 2, NULL)` equivale a `x <> 1 AND x <> 2 AND x <> NULL`: l'ultimo termine è sempre `UNKNOWN`, quindi il risultato non è mai `TRUE`.

```sql
SELECT nome FROM clienti WHERE id_cliente NOT IN (1, 2, NULL);
```

```text
Empty set (0.00 sec)
```

Nessuna riga, anche se i clienti 3–12 non sono né 1 né 2! Il problema compare soprattutto quando la lista è prodotta da una sottoquery che può contenere `NULL` (capitolo 06); si risolve escludendo i `NULL` o usando `NOT EXISTS`.

## 5. COALESCE e IFNULL: sostituire i NULL

`COALESCE(v1, v2, …)` restituisce il **primo argomento non `NULL`**. È standard SQL, quindi funziona su MySQL, PostgreSQL e SQLite. `IFNULL(a, b)` è la versione a due argomenti di MySQL/SQLite (in PostgreSQL non esiste: usa `COALESCE`).

```sql
SELECT nome, cognome,
       COALESCE(citta, '(non indicata)') AS citta   -- se NULL mostra il testo
FROM clienti
WHERE id_cliente IN (4, 5, 9)
ORDER BY id_cliente;
```

```text
+--------+---------+----------------+
| nome   | cognome | citta          |
+--------+---------+----------------+
| Sara   | Neri    | Roma           |
| Giulia | Russo   | (non indicata) |
| Chiara | Marino  | (non indicata) |
+--------+---------+----------------+
3 rows in set (0.00 sec)
```

```sql
SELECT id_prodotto, voto,
       IFNULL(commento, '-') AS commento     -- equivalente a COALESCE(commento, '-')
FROM recensioni
WHERE id_prodotto IN (1, 5)
ORDER BY id_recensione;
```

```text
+-------------+------+-------------------+
| id_prodotto | voto | commento          |
+-------------+------+-------------------+
|           1 |    5 | Veloce e leggero  |
|           1 |    4 | -                 |
|           5 |    5 | Chiaro e completo |
|           5 |    4 | -                 |
+-------------+------+-------------------+
4 rows in set (0.00 sec)
```

Il risultato mostra `-` solo **in uscita**: i dati nella tabella restano `NULL`. Il tipo dei due argomenti deve essere compatibile (non mescolare numeri e testo senza conversione).

Il complemento è `NULLIF(a, b)`, che restituisce `NULL` se `a = b`: utile per evitare divisioni per zero (`x / NULLIF(y, 0)`). Esempio: il prezzo «per pezzo in magazzino» (valore irrilevante, serve a mostrare la tecnica) non è calcolabile per i prodotti a giacenza 0:

```sql
SELECT nome,
       ROUND(prezzo / NULLIF(giacenza, 0), 2) AS prezzo_per_pezzo   -- giacenza 0 -> NULL, niente divisione per zero
FROM prodotti
WHERE id_prodotto IN (1, 4, 12)
ORDER BY id_prodotto;
```

```text
+---------------------+------------------+
| nome                | prezzo_per_pezzo |
+---------------------+------------------+
| Notebook 15 pollici |            79.90 |
| Monitor 24 pollici  |             NULL |
| Zaino da trekking   |             NULL |
+---------------------+------------------+
3 rows in set (0.00 sec)
```

> **Tip & Trick**
> `COALESCE` accetta quanti argomenti vuoi e li prova in ordine: `COALESCE(telefono_cellulare, telefono_fisso, 'nessun recapito')`. In MySQL, per default, una divisione per zero in una `SELECT` restituisce `NULL` con un avviso; negli `INSERT/UPDATE` in modalità rigorosa genera `ERROR 1365 (22012): Division by 0`.

> **Best practice**
> Usa `COALESCE` anziché `IFNULL`/`ISNULL`/`NVL` se vuoi codice portabile. Dichiara `NOT NULL` le colonne che devono sempre avere un valore: meno `NULL`, meno trappole.

## 6. CASE: logica condizionale nelle query

`CASE` è l'«if» di SQL: è un'espressione, quindi si usa in `SELECT`, `WHERE`, `ORDER BY`. Esistono due forme.

**CASE ricercato** (con condizioni arbitrarie) — valuta i `WHEN` in ordine e si ferma al primo vero; senza `ELSE`, se nessuno è vero il risultato è `NULL`:

```sql
SELECT nome, prezzo,
       CASE
         WHEN prezzo < 20  THEN 'economico'
         WHEN prezzo < 100 THEN 'medio'      -- qui prezzo è già >= 20
         ELSE 'costoso'
       END AS fascia
FROM prodotti
ORDER BY id_prodotto;
```

```text
+----------------------+--------+-----------+
| nome                 | prezzo | fascia    |
+----------------------+--------+-----------+
| Notebook 15 pollici  | 799.00 | costoso   |
| Mouse wireless       |  19.90 | economico |
| Tastiera meccanica   |  59.90 | medio     |
| Monitor 24 pollici   | 149.00 | costoso   |
| Introduzione a SQL   |  29.90 | medio     |
| Romanzo giallo       |  12.50 | economico |
| Manuale di Python    |  34.00 | medio     |
| Lampada da scrivania |  24.90 | medio     |
| Sedia ergonomica     | 129.00 | costoso   |
| Pallone da calcio    |  19.90 | economico |
| Racchetta da tennis  |  89.00 | medio     |
| Zaino da trekking    |  64.50 | medio     |
| Cavo USB-C           |   7.90 | economico |
| Cuffie bluetooth     |  49.90 | medio     |
| Poster vintage       |   9.90 | economico |
+----------------------+--------+-----------+
15 rows in set (0.00 sec)
```

**CASE semplice** (confronta un'espressione con valori):

```sql
SELECT id_ordine,
       CASE stato
         WHEN 'consegnato' THEN 'Chiuso'
         WHEN 'annullato'  THEN 'Chiuso'
         ELSE 'Aperto'
       END AS esito
FROM ordini
ORDER BY id_ordine
LIMIT 6;
```

```text
+-----------+--------+
| id_ordine | esito  |
+-----------+--------+
|         1 | Chiuso |
|         2 | Chiuso |
|         3 | Chiuso |
|         4 | Aperto |
|         5 | Chiuso |
|         6 | Chiuso |
+-----------+--------+
6 rows in set (0.00 sec)
```

`CASE` si può usare anche per **etichettare** i `NULL` e per **ordinare** secondo un criterio personalizzato. Le recensioni (prime 5) con un testo che dice se c'è il commento:

```sql
SELECT id_recensione, voto,
       CASE WHEN commento IS NULL THEN 'senza commento'
            ELSE 'con commento'
       END AS tipo
FROM recensioni
WHERE id_recensione <= 5
ORDER BY id_recensione;
```

```text
+---------------+------+----------------+
| id_recensione | voto | tipo           |
+---------------+------+----------------+
|             1 |    5 | con commento   |
|             2 |    4 | senza commento |
|             3 |    3 | con commento   |
|             4 |    5 | con commento   |
|             5 |    4 | senza commento |
+---------------+------+----------------+
5 rows in set (0.00 sec)
```

| Forma | Quando usarla |
|-------|---------------|
| `CASE colonna WHEN valore THEN …` | confronti di **uguaglianza** su un'unica colonna |
| `CASE WHEN condizione THEN …` | intervalli, `IS NULL`, condizioni su più colonne |

> **Best practice**
> Specifica sempre `ELSE`, anche solo con un valore esplicito come `'altro'`: rende evidente il comportamento sui casi imprevisti e sui `NULL`. Ordina i `WHEN` dal caso più specifico al più generale, perché vince il primo vero.

Attenzione: nel `CASE` semplice, `WHEN NULL` non funziona mai (equivale a `= NULL`); per i `NULL` usa il `CASE` ricercato con `IS NULL`.

> **Differenze tra DBMS**
> MySQL ha anche la funzione `IF(condizione, se_vero, se_falso)`, non standard e assente in PostgreSQL/SQLite (che ha `IIF`). `CASE` funziona ovunque: preferiscilo.

> **Errori comuni**
> Dimenticare `END`: `ERROR 1064 (42000): You have an error in your SQL syntax; ... near 'FROM prodotti' at line 6`. Ogni `CASE` va chiuso con `END`. E se dimentichi `ELSE`, le righe non coperte diventano `NULL` senza avviso.

---

⬅️ [02 – WHERE](02-where-operatori.md) · ➡️ [04 – ORDER BY, LIMIT e OFFSET](04-order-by-limit-offset.md)
