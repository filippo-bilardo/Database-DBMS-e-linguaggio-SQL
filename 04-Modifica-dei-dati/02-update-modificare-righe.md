# Guida 02 – UPDATE: modificare righe esistenti

## Perché esiste l'UPDATE

I dati cambiano nel tempo: un cliente si trasferisce, un prodotto viene scontato, una giacenza scende a ogni vendita. Si potrebbe cancellare la riga e reinserirla con i valori nuovi, ma sarebbe scomodo e pericoloso: si perderebbe l'identità della riga (la chiave primaria, i legami con le righe figlie) e si violerebbero le chiavi esterne. `UPDATE` risolve il problema modificando **sul posto** solo le colonne indicate, lasciando intatto tutto il resto.

Un'analogia: la scheda di un socio in una biblioteca di quartiere. Quando il socio cambia indirizzo non si butta la scheda e se ne compila un'altra; si cancella e si riscrive la sola riga dell'indirizzo. L'`UPDATE` è la gomma e la penna del DBMS. Come tutte le gomme, però, se la usi senza guardare cancelli tutto: per questo gran parte della guida è dedicata a *selezionare con precisione* le righe e a proteggersi dagli errori.

Nella [guida 01](01-insert-inserire-righe.md) abbiamo creato le righe; qui impariamo a cambiarle. La condizione `WHERE` che useremo è la stessa che ritroverai nel capitolo 5 per le `SELECT`, e le stesse precauzioni varranno per il `DELETE` della [guida 03](03-delete-truncate-drop.md).

**Come lavora l'UPDATE:** per ogni riga della tabella il DBMS valuta la `WHERE`; se è vera calcola le espressioni del `SET` (usando i valori correnti della riga), poi scrive la riga e controlla di nuovo tutti i vincoli. Se *una sola* riga violasse un vincolo, l'intera istruzione viene annullata e nessuna riga cambia.

`UPDATE` cambia il valore di una o più colonne in righe **già presenti**. Non crea e non elimina righe: ne altera il contenuto.

```sql
UPDATE nome_tabella
SET colonna1 = espressione1, colonna2 = espressione2
WHERE condizione;
```

## 1. UPDATE con WHERE

```sql
UPDATE prodotti
SET giacenza = 20, prezzo = 139.00 -- più colonne: separate da virgola (NON "AND")
WHERE id_prodotto = 4; -- chiave primaria: una sola riga coinvolta
```

```text
Query OK, 1 row affected (0.00 sec)
Rows matched: 1  Changed: 1  Warnings: 0
```

Le due righe di conferma vanno lette con attenzione:

- **Rows matched**: righe che soddisfano la `WHERE`;
- **Changed**: righe il cui contenuto è *davvero* cambiato. Se imposti un valore uguale a quello esistente, MariaDB/MySQL non la conta (*affected rows* = righe cambiate).

La `WHERE` usa le stesse condizioni della `SELECT` (`=`, `IN`, `BETWEEN`, `IS NULL`...). Per scegliere le righe da modificare puoi usare anche una sottoquery:

```sql
UPDATE prodotti
SET prezzo = prezzo + 1 -- l'espressione usa il valore corrente
WHERE id_categoria = (SELECT id_categoria FROM categorie WHERE nome = 'Libri');
```

```text
Query OK, 3 rows affected (0.00 sec)
Rows matched: 3  Changed: 3  Warnings: 0
```

```sql
SELECT id_prodotto, nome, prezzo FROM prodotti WHERE id_categoria = 2 ORDER BY id_prodotto;
```

```text
+-------------+--------------------+--------+
| id_prodotto | nome               | prezzo |
+-------------+--------------------+--------+
|           5 | Introduzione a SQL |  30.90 |
|           6 | Romanzo giallo     |  13.50 |
|           7 | Manuale di Python  |  35.00 |
+-------------+--------------------+--------+
3 rows in set (0.00 sec)
```

## 2. Espressioni nel SET

Il lato destro di `SET` può essere una costante, una colonna, un calcolo, una funzione o un `CASE`. Il valore è calcolato **riga per riga** usando i valori *prima* della modifica (in MariaDB/MySQL, però, le assegnazioni multiple sono valutate da sinistra a destra: se scrivi `SET a = a + 1, b = a`, `b` vede già la `a` nuova. In PostgreSQL e nello standard SQL avviene il contrario).

```sql
UPDATE prodotti
SET giacenza = giacenza - 1 -- vendita di un pezzo
WHERE id_prodotto = 2;

UPDATE prodotti
SET prezzo = CASE -- regola diversa a seconda della riga
               WHEN giacenza = 0 THEN prezzo * 0.80 -- esaurito: sconto 20%
               ELSE prezzo
             END
WHERE id_categoria = 4;
```

Un esempio con `CASE` sui prodotti sportivi (solo lo Zaino ha giacenza 0, quindi solo lui viene scontato del 20%: 64.50 → 51.60):

```sql
SELECT id_prodotto, nome, prezzo, giacenza FROM prodotti WHERE id_categoria = 4 ORDER BY id_prodotto;
```

```text
+-------------+---------------------+--------+----------+
| id_prodotto | nome                | prezzo | giacenza |
+-------------+---------------------+--------+----------+
|          10 | Pallone da calcio   |  19.90 |       45 |
|          11 | Racchetta da tennis |  89.00 |       12 |
|          12 | Zaino da trekking   |  51.60 |        0 |
+-------------+---------------------+--------+----------+
3 rows in set (0.00 sec)
```

(Output dopo l'esecuzione dello `UPDATE ... CASE` mostrato sopra, partendo dai dati iniziali.) Nota che il `CASE` ha un ramo `ELSE prezzo`: senza `ELSE` le righe non coincidenti diventerebbero `NULL`, e per una colonna `NOT NULL` l'istruzione fallirebbe.

> **Errori comuni**
> Dimenticare il ramo `ELSE` di un `CASE` nel `SET` di una colonna `NOT NULL`.
> ```sql
> UPDATE prodotti SET prezzo = CASE WHEN giacenza = 0 THEN prezzo * 0.8 END;
> ```
> ```text
> ERROR 1048 (23000): Column 'prezzo' cannot be null
> ```
> **Correzione:** aggiungere `ELSE prezzo` (mantiene il valore attuale) oppure limitare la `WHERE` alle sole righe da modificare (`WHERE giacenza = 0`, e quindi senza `CASE`).

> **Best practice**
> Preferisci espressioni *relative* (`giacenza = giacenza - 1`) a valori assoluti letti prima dall'applicazione (`SET giacenza = 49`): con due vendite simultanee la versione relativa è sempre corretta, quella assoluta rischia di sovrascrivere la modifica dell'altro utente (*lost update*).

Un caso classico è la gestione dei `NULL`: per sostituire i valori mancanti si usa `IS NULL`, **mai** `= NULL`.

```sql
SELECT id_cliente, nome, citta FROM clienti WHERE citta IS NULL ORDER BY id_cliente;
```

```text
+------------+--------+-------+
| id_cliente | nome   | citta |
+------------+--------+-------+
|          5 | Giulia | NULL  |
|          9 | Chiara | NULL  |
+------------+--------+-------+
2 rows in set (0.00 sec)
```

```sql
UPDATE clienti SET citta = 'Non indicata' WHERE citta IS NULL; -- 2 righe
UPDATE clienti SET citta = NULL WHERE citta = 'Non indicata';  -- operazione inversa
```

> **Errori comuni**
> `WHERE citta = NULL` non trova mai nulla, perché il confronto con `NULL` non è né vero né falso ma *sconosciuto*.
> ```sql
> UPDATE clienti SET citta = 'Roma' WHERE citta = NULL;
> ```
> ```text
> Query OK, 0 rows affected (0.00 sec)
> Rows matched: 0  Changed: 0  Warnings: 0
> ```
> **Correzione:** `WHERE citta IS NULL`.

## 3. Il rischio dell'UPDATE senza WHERE

Se si dimentica la `WHERE`, **tutte** le righe della tabella vengono modificate, senza alcun avviso:

```sql
UPDATE prodotti SET prezzo = 0; -- manca la WHERE!
```

```text
Query OK, 15 rows affected (0.00 sec)
Rows matched: 15  Changed: 15  Warnings: 0
```

Non esiste un "annulla" automatico: se non si è in una transazione (guida 05) o non c'è un backup, i prezzi originali sono persi. Le difese sono tre:

1. **Anteprima con SELECT**: prima si scrive `SELECT * FROM prodotti WHERE id_categoria = 4;`, si controllano le righe, poi si sostituisce `SELECT *` con `UPDATE ... SET ...` mantenendo la stessa `WHERE`.
2. **Modalità safe-updates**: rifiuta `UPDATE`/`DELETE` senza `WHERE` su colonna chiave.
3. **Transazione** con `ROLLBACK` possibile.

### La modalità safe-updates

```sql
SET SQL_SAFE_UPDATES = 1; -- valida per la sessione corrente
UPDATE prodotti SET prezzo = 0;
```

```text
ERROR 1175 (HY000): You are using safe update mode and you tried to update a table without a WHERE that uses a KEY column
```

Anche `WHERE prezzo > 0` verrebbe rifiutata, perché `prezzo` non è una chiave/indice. Il client si avvia già in questa modalità con `mysql --safe-updates` (alias `--i-am-a-dummy`); MySQL Workbench la attiva di default. Si disattiva con `SET SQL_SAFE_UPDATES = 0;`.

> **Best practice**
> Sui database di produzione lavora con `--safe-updates` e abitua le dita alla sequenza: *scrivi la WHERE per prima*, esegui la SELECT, solo dopo trasforma in UPDATE.

> **Tip & Trick**
> Per limitare i danni o lavorare a blocchi si può aggiungere `ORDER BY` e `LIMIT` (solo MariaDB/MySQL):
> ```sql
> UPDATE prodotti SET giacenza = giacenza + 10
> ORDER BY giacenza ASC LIMIT 3; -- rifornisce i 3 prodotti più scarsi
> ```
> Con `--safe-updates` un `LIMIT` rende lecita l'istruzione anche senza `WHERE` su chiave.

## 4. UPDATE su più tabelle

### Il limite della sottoquery sulla stessa tabella

In MariaDB/MySQL non si può modificare una tabella e leggerla nella stessa istruzione con una sottoquery diretta. Vogliamo scontare del 10% i prodotti con prezzo sopra la media (la media è 99.9467):

```sql
UPDATE prodotti SET prezzo = ROUND(prezzo * 0.90, 2)
WHERE prezzo > (SELECT AVG(prezzo) FROM prodotti);
```

```text
ERROR 1093 (HY000): You can't specify target table 'prodotti' for update in FROM clause
```

Si aggira racchiudendo la sottoquery in una *tabella derivata*, che viene calcolata prima:

```sql
UPDATE prodotti
SET prezzo = ROUND(prezzo * 0.90, 2)
WHERE prezzo > (SELECT m FROM (SELECT AVG(prezzo) AS m FROM prodotti) AS t); -- media calcolata in anticipo
```

```text
Query OK, 3 rows affected (0.00 sec)
Rows matched: 3  Changed: 3  Warnings: 0
```

Interessati: Notebook (799.00 → 719.10), Monitor (149.00 → 134.10), Sedia (129.00 → 116.10).

> **Errori comuni**
> Violare una chiave esterna con un `UPDATE`.
> ```sql
> UPDATE ordini SET id_cliente = 999 WHERE id_ordine = 1;
> ```
> ```text
> ERROR 1452 (23000): Cannot add or update a child row: a foreign key constraint fails (`negozio`.`ordini`, CONSTRAINT `ordini_ibfk_1` FOREIGN KEY (`id_cliente`) REFERENCES `clienti` (`id_cliente`))
> ```
> **Correzione:** il nuovo valore della chiave esterna deve esistere nella tabella padre; verifica con `SELECT id_cliente FROM clienti WHERE id_cliente = 999;` o inserisci prima il cliente.

### UPDATE con JOIN
Quando il criterio dipende da un'altra tabella si può usare una sottoquery (come sopra) oppure, in MariaDB/MySQL, una `JOIN` direttamente nell'`UPDATE`:

```sql
UPDATE prodotti p
JOIN categorie c ON c.id_categoria = p.id_categoria -- collega ogni prodotto alla sua categoria
SET p.prezzo = p.prezzo + 1 -- si modifica la colonna con alias qualificato
WHERE c.nome = 'Libri';
```

È equivalente alla versione con sottoquery. La `JOIN` è più leggibile quando bisogna usare colonne dell'altra tabella nel `SET`; la sottoquery è portabile su ogni DBMS.

> **Tip & Trick**
> `SELECT ROW_COUNT();` subito dopo un `UPDATE` restituisce il numero di righe cambiate: utile negli script per verificare che l'aggiornamento abbia toccato esattamente le righe attese. Per modificare la chiave primaria con propagazione ai figli serve `ON UPDATE CASCADE` (come per `prodotti.id_categoria`), altrimenti l'aggiornamento è rifiutato se la riga ha figli.

> **Differenze tra DBMS**
>
> | | MariaDB/MySQL | PostgreSQL | SQLite |
> |---|---|---|---|
> | UPDATE con altra tabella | `UPDATE t JOIN u ON ... SET ...` | `UPDATE t SET ... FROM u WHERE ...` | `UPDATE ... FROM` (≥ 3.33) |
> | `ORDER BY`/`LIMIT` in UPDATE | sì | no (si usa sottoquery) | solo se compilato con l'opzione |
> | Righe "affected" | solo righe *cambiate* | righe corrispondenti | righe corrispondenti |

---

⬅️ [Guida 01 – INSERT](01-insert-inserire-righe.md) · ➡️ [Guida 03 – DELETE, TRUNCATE e DROP](03-delete-truncate-drop.md)
