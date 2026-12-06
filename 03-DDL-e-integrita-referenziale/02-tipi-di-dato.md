# 02 – I tipi di dato

Un computer memorizza solo sequenze di bit: che 01000001 sia il numero 65, la lettera «A» o un colore dipende da come lo si interpreta. Il **tipo di dato** è proprio l'istruzione di interpretazione che il DBMS associa a una colonna. Senza tipi, una colonna `prezzo` potrebbe contenere `19.90`, `"gratis"` o `"boh"`, e sommarla o ordinarla diventerebbe impossibile o, peggio, sbagliato in silenzio.

Il problema che i tipi risolvono ha tre facce. **Correttezza**: il tipo rifiuta i valori impossibili (la data `'2024-02-30'`, il testo in una colonna numerica). **Operazioni**: solo un tipo numerico si può sommare, solo una data permette di calcolare «quanti giorni sono passati». **Spazio e velocità**: un `TINYINT` occupa 1 byte, un `BIGINT` 8; su milioni di righe e sugli indici la differenza è tangibile. Pensa ai tipi come ai contenitori di una cucina: il barattolo dello zucchero non è quello del brodo, e usare quello giusto evita sprechi e pasticci.

Questa guida si inserisce fra la guida 01, che ha mostrato dove si scrive il tipo (dentro `CREATE TABLE`), e la guida 03, in cui vedremo come il tipo si affianca ai vincoli per proteggere il dato. Gli esempi usano le colonne del Negozio online (`prezzo`, `stato`, `data_iscrizione`, ...).

## Come scegliere un tipo: tre domande

1. **Che natura ha il dato?** Un numero su cui si fanno calcoli (`INT`, `DECIMAL`), un'etichetta (`VARCHAR`), un istante (`DATE`/`DATETIME`)? Un codice come l'ISBN o il CAP *sembra* un numero ma non si somma mai e può iniziare con zero: è testo (`CHAR`).
2. **Quanto è grande?** Si sceglie il tipo più piccolo che contiene tutti i valori plausibili, lasciando margine di crescita.
3. **Serve precisione esatta?** Per denaro e quantità contabili sì (`DECIMAL`); per misure fisiche l'approssimazione binaria (`FLOAT`/`DOUBLE`) è accettabile.

Ogni colonna ha dunque un **tipo** che stabilisce quali valori accetta, quanto spazio occupa e quali operazioni sono permesse. Scegliere il tipo giusto è già una forma di **integrità**: una colonna `DATE` rifiuta `'31/02/2024'`.

## 1. Numeri interi

| Tipo | Byte | Intervallo (con segno) | Uso tipico |
|---|---|---|---|
| `TINYINT` | 1 | −128 … 127 | voti 1–5, flag, età |
| `SMALLINT` | 2 | −32 768 … 32 767 | anni, piccole quantità |
| `INT` | 4 | ≈ ±2,1 miliardi | chiavi primarie, quantità |
| `BIGINT` | 8 | ≈ ±9,2·10¹⁸ | contatori enormi, log |

Con `UNSIGNED` si eliminano i negativi raddoppiando il massimo (`INT UNSIGNED`: 0 … ≈ 4,29 miliardi). In `recensioni.voto` basta `TINYINT`.

Il numero tra parentesi in `INT(11)` (visibile in `DESCRIBE` nelle versioni meno recenti) è solo una *larghezza di visualizzazione*, **non** limita i valori: `INT(3)` contiene comunque fino a ≈ 2,1 miliardi. Per questo MySQL 8 lo ha eliminato.

Se si supera l'intervallo, l'esito dipende dalla modalità SQL del server. In modalità **rigorosa** (`STRICT_TRANS_TABLES`, default di MySQL 5.7+ e MariaDB 10.2+) l'`INSERT` fallisce; in modalità permissiva il valore viene "ritagliato" al massimo consentito, con un semplice warning:

```sql
INSERT INTO recensioni (id_prodotto, id_cliente, voto) VALUES (1, 2, 300);   -- TINYINT arriva a 127
```

```text
ERROR 1264 (22003): Out of range value for column 'voto' at row 1
```

> **Errori comuni**
> **Errore:** scegliere un tipo troppo piccolo per una chiave che crescerà (es. `id TINYINT AUTO_INCREMENT PRIMARY KEY`).
> **Messaggio:** quando il contatore raggiunge il massimo, MariaDB risponde `ERROR 167 (22003): Out of range value for column 'id' at row 1`, MySQL `ERROR 1062 (23000): Duplicate entry '127' for key 'PRIMARY'`.
> **Correzione:** `ALTER TABLE t MODIFY id INT UNSIGNED AUTO_INCREMENT;` — meglio ancora dimensionare bene fin dall'inizio: `INT` per le chiavi.

## 2. Numeri decimali

| Tipo | Precisione | Quando |
|---|---|---|
| `DECIMAL(p,s)` (= `NUMERIC`) | **Esatta** | denaro, quantità contabili |
| `FLOAT`, `DOUBLE` | Approssimata (binaria) | misure scientifiche |

`DECIMAL(8,2)` ha 8 cifre totali di cui 2 decimali: valori da −999999,99 a 999999,99. È il tipo di `prodotti.prezzo`. `DECIMAL` lavora in base 10, perciò `0.1` è memorizzato esattamente; `FLOAT`/`DOUBLE` lavorano in base 2, dove `0.1` ha sviluppo periodico e viene approssimato (come 1/3 in base 10).

Sul Negozio, la somma dei prezzi di listino è esatta al centesimo:

```sql
SELECT SUM(prezzo) AS totale_listino FROM prodotti;
```

```text
+----------------+
| totale_listino |
+----------------+
|        1499.20 |
+----------------+
1 row in set (0.00 sec)
```

Con una colonna `FLOAT` lo stesso calcolo potrebbe restituire un valore come `1499.2000122...`. Inoltre un valore con troppe cifre decimali (`19.999` in una colonna `DECIMAL(8,2)`) viene **arrotondato** a `20.00`, con una semplice nota 1265 (*Data truncated*), anche in modalità rigorosa: non viene rifiutato.

> **Tip & Trick**
> `SELECT 0.1 + 0.2 = 0.3;` restituisce `1` con i letterali `DECIMAL` di MySQL, mentre `SELECT 0.1e0 + 0.2e0 = 0.3e0;` (valori `DOUBLE`) restituisce `0`: una dimostrazione immediata del perché non si usa `FLOAT` per i soldi.

> **Errori comuni**
> **Errore:** usare `FLOAT` per i prezzi: `0.1 + 0.2` non vale esattamente `0.3`, e le somme accumulano errori di arrotondamento.
> **Correzione:** `DECIMAL(10,2)`. Inoltre, inserire un valore fuori range in `DECIMAL(8,2)` dà `ERROR 1264 (22003): Out of range value for column 'prezzo' at row 1`.

## 3. Testo

| Tipo | Descrizione |
|---|---|
| `CHAR(n)` | Lunghezza **fissa** (riempita di spazi): codici fissi, es. `CHAR(2)` per la sigla provincia |
| `VARCHAR(n)` | Lunghezza **variabile**, massimo `n` caratteri: nomi, email |
| `TEXT` | Testi lunghi (fino a 64 KB); in MySQL non ammette un `DEFAULT` letterale (MariaDB sì) |
| `ENUM('a','b',...)` | Un valore scelto da un elenco chiuso |

`CHAR` e `VARCHAR` differiscono nella memorizzazione: `CHAR(5)` occupa sempre 5 posizioni (i valori più corti sono completati con spazi, che vengono tolti in lettura), `VARCHAR(100)` occupa solo i caratteri usati più 1–2 byte per la lunghezza. In `utf8mb4` ogni carattere può pesare fino a 4 byte, quindi `VARCHAR(100)` richiede al massimo 400 byte (+ lunghezza). Regola pratica: `CHAR` per codici a lunghezza davvero fissa (sigla provincia, CAP, ISBN-13), `VARCHAR` per tutto il resto. Il limite `n` è espresso in **caratteri**, non in byte, e un valore più lungo viene rifiutato in modalità rigorosa: `ERROR 1406 (22001): Data too long for column 'nome' at row 1`.

> **Best practice**
> Non dimensionare tutte le stringhe a `VARCHAR(255)` "per sicurezza": il limite è anche una forma di validazione (un CAP di 50 caratteri è un errore). Scegli lunghezze motivate dal dominio: 50 per nomi, 100 per email e titoli, 255 per commenti brevi, come nel Negozio.

`ENUM` è usato in `ordini.stato`:

```sql
stato ENUM('in_lavorazione','spedito','consegnato','annullato') NOT NULL DEFAULT 'in_lavorazione'
```

Internamente è memorizzato come numero (1, 2, ...) ma si legge e scrive come testo. Con i dati del Negozio:

```sql
SELECT stato, COUNT(*) AS n FROM ordini GROUP BY stato ORDER BY stato;
```

```text
+----------------+---+
| stato          | n |
+----------------+---+
| in_lavorazione | 3 |
| spedito        | 3 |
| consegnato     | 8 |
| annullato      | 1 |
+----------------+---+
4 rows in set (0.00 sec)
```

Attenzione: `ORDER BY` su un `ENUM` ordina per **posizione nell'elenco di dichiarazione** (`in_lavorazione` = 1, `spedito` = 2, ...), non in ordine alfabetico, come mostra l'output. Per l'ordine alfabetico si usa `ORDER BY CAST(stato AS CHAR)`. Svantaggio: aggiungere un valore richiede un `ALTER TABLE`; l'alternativa più flessibile è una **tabella di decodifica** con chiave esterna. Un valore non ammesso dà `ERROR 1265 (01000): Data truncated for column 'stato' at row 1` (modalità rigorosa).

## 4. Date e ore

| Tipo | Formato | Esempio |
|---|---|---|
| `DATE` | `AAAA-MM-GG` | `'2024-03-15'` |
| `TIME` | `HH:MM:SS` | `'14:30:00'` |
| `DATETIME` | data + ora, nessun fuso | `'2024-03-15 14:30:00'` |
| `TIMESTAMP` | data + ora, convertita in UTC; intervallo 1970–2038 | aggiornabile automaticamente |
| `YEAR` | anno a 4 cifre | `2024` |

Le date si scrivono **sempre** nel formato ISO `AAAA-MM-GG`, come in `clienti.data_iscrizione DATE`. Il vantaggio di avere un vero tipo data è che si può confrontare, ordinare e fare aritmetica. Sul Negozio, prima e ultima iscrizione:

```sql
SELECT MIN(data_iscrizione) AS prima, MAX(data_iscrizione) AS ultima FROM clienti;
```

```text
+------------+------------+
| prima      | ultima     |
+------------+------------+
| 2023-01-15 | 2023-11-23 |
+------------+------------+
1 row in set (0.00 sec)
```

Con `VARCHAR` il confronto sarebbe testuale (e `'15/01/2023'` ordinerebbe prima di `'02/02/2023'`...). Una data non valida è rifiutata: `ERROR 1292 (22007): Incorrect date value: '2023-02-30' for column 'data_iscrizione' at row 1`. Differenza `DATETIME` / `TIMESTAMP`: il secondo è memorizzato in UTC e riconvertito nel fuso della sessione, con intervallo limitato al 2038; il primo è "letterale" e arriva al 9999.

> **Tip & Trick**
> Funzioni utili sulle date: `CURDATE()` (oggi), `NOW()` (adesso), `DATEDIFF('2024-07-01','2024-06-20')` → `11`, `DATE_ADD(data, INTERVAL 30 DAY)`. Per le colonne di audit usa `DEFAULT CURRENT_TIMESTAMP` e `ON UPDATE CURRENT_TIMESTAMP`: il DBMS le compila da solo. Per registrare quando una riga è stata creata e modificata l'ultima volta:
>
> ```sql
> creato_il     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
> modificato_il TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
> ```

## 5. Altri tipi utili

- `BOOLEAN` è un alias di `TINYINT(1)`: `TRUE` = 1, `FALSE` = 0.
- `BLOB`: dati binari (immagini); di solito è meglio salvare il file su disco e il suo percorso in una `VARCHAR`.
- `JSON`: documenti JSON (in MariaDB alias di `LONGTEXT` con controllo di validità).

## 6. AUTO_INCREMENT e le differenze fra DBMS

`AUTO_INCREMENT` fa generare al DBMS un numero progressivo quando la colonna viene omessa nell'`INSERT`. Deve essere su una colonna indicizzata (di norma la chiave primaria).

```sql
INSERT INTO categorie (nome) VALUES ('Musica');   -- id_categoria assegnato automaticamente
SELECT LAST_INSERT_ID();                          -- ultimo id generato in questa connessione
```

```text
+------------------+
| LAST_INSERT_ID() |
+------------------+
|                6 |
+------------------+
1 row in set (0.00 sec)
```

(Il valore 6 vale se la tabella contiene solo le 5 categorie del Negozio.) Gli id eliminati **non vengono riutilizzati**: possono esserci "buchi" nella sequenza, ed è normale.

> **Differenze tra DBMS**
>
> | | MariaDB/MySQL | PostgreSQL | SQLite |
> |---|---|---|---|
> | Chiave autogenerata | `INT AUTO_INCREMENT` | `SERIAL` oppure `INT GENERATED ALWAYS AS IDENTITY` (standard SQL) | `INTEGER PRIMARY KEY` (alias di rowid; `AUTOINCREMENT` opzionale) |
> | Booleano | alias di `TINYINT(1)` | `BOOLEAN` vero | 0/1 in un intero |
> | Stringhe | `VARCHAR(n)` con limite | `VARCHAR(n)` o `TEXT` | il limite `n` è **ignorato** |
> | Enumerazione | `ENUM(...)` | `CREATE TYPE ... AS ENUM` | non esiste: si usa `CHECK (stato IN (...))` |
> | Date | tipi `DATE`, `DATETIME` | `DATE`, `TIMESTAMP` | nessun tipo: testo ISO, `REAL` o `INTEGER` |
> | Tipizzazione | rigida | rigida | **dinamica**: accetta testo in una colonna `INT` |

> **Best practice**
> Scegli il tipo **più piccolo che basta ma non troppo stretto**: `INT` per le chiavi, `DECIMAL` per i soldi, `DATE` per le date (mai `VARCHAR`), `VARCHAR` dimensionato sul dato reale (es. 100 per un'email, non 255 "per sicurezza" ovunque).

> **Tip & Trick**
> `SELECT 7 / 2, 7 DIV 2, 7 % 2;` restituisce `3.5000`, `3`, `1`: la divisione `/` produce un decimale, `DIV` il quoziente intero. Utile per capire come i tipi influenzano i calcoli.

---

⬅️ [01 – Database e tabelle](01-database-e-tabelle.md) · ➡️ [03 – Vincoli](03-vincoli.md)
