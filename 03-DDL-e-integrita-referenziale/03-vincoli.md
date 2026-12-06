# 03 – I vincoli di integrità

Un database è un patrimonio condiviso: lo usano più applicazioni, più persone, a volte script scritti anni fa. Se la correttezza dei dati dipendesse dalla buona volontà di ciascuno, prima o poi comparirebbero un prezzo negativo, due clienti con la stessa email, un voto pari a 17. Il **vincolo di integrità** sposta la difesa dove deve stare: *dentro il database*, che rifiuta qualsiasi scrittura contraria alle regole, da qualunque programma arrivi. È la differenza tra un cartello «vietato l'accesso» e una porta chiusa a chiave.

Tecnicamente, un **vincolo** (*constraint*) è una regola dichiarata nello schema che il DBMS verifica a ogni `INSERT`, `UPDATE` e `DELETE`. I vincoli traducono nel linguaggio SQL le regole di business emerse nella progettazione (capitolo 02): «ogni cliente ha un'email, e non ce ne sono due uguali», «il prezzo non è mai negativo». Si distinguono per *ambito*: vincoli di **dominio** (riguardano il valore di una colonna: `NOT NULL`, `DEFAULT`, `CHECK`, e il tipo stesso visto nella guida 02), vincoli di **chiave** (`PRIMARY KEY`, `UNIQUE`: identificano le righe) e vincoli di **integrità referenziale** (`FOREIGN KEY`: legano le tabelle, guida 04).

Una proprietà fondamentale è l'**atomicità** del controllo: un'istruzione che viola un vincolo viene annullata per intero. Un `INSERT` di 100 righe in cui la 57ª è invalida non ne inserisce 56 (in InnoDB, salvo `INSERT IGNORE`): o va tutto bene o non cambia nulla.

Un vincolo può essere dichiarato **di colonna** (subito dopo il tipo, riguarda una sola colonna) o **di tabella** (in fondo alla definizione, può riguardare più colonne e avere un nome). Le due forme sono equivalenti quando coinvolgono una sola colonna.

| Vincolo | Garantisce | Esempio nel Negozio |
|---|---|---|
| `NOT NULL` | il valore è obbligatorio | `clienti.cognome` |
| `DEFAULT` | valore usato se omesso | `prodotti.giacenza` = 0 |
| `PRIMARY KEY` | identificazione univoca e non nulla | `clienti.id_cliente` |
| `UNIQUE` | nessun duplicato | `clienti.email` |
| `CHECK` | condizione logica sul valore | `prezzo >= 0` |
| `FOREIGN KEY` | riferimento a una riga esistente | `ordini.id_cliente` (guida 04) |

## 1. NOT NULL e DEFAULT

`NULL` significa "valore assente/sconosciuto" (non è zero né stringa vuota). Di default ogni colonna ammette `NULL`; `NOT NULL` lo vieta.

```sql
-- versione semplificata di clienti: la definizione completa è nella guida 05
CREATE TABLE clienti (
  id_cliente INT AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(50) NOT NULL,        -- obbligatorio
  citta VARCHAR(50) NULL,           -- facoltativa: esplicito che può mancare
  data_iscrizione DATE NOT NULL
);
```

Nel Negozio `citta` è l'unica colonna opzionale di `clienti`: Giulia Russo e Chiara Marino non l'hanno indicata.

`NULL` ha una logica particolare, detta **a tre valori**: ogni confronto con `NULL` non è né vero né falso ma *sconosciuto*. Perciò `citta = NULL` non è mai vero (si scrive `citta IS NULL`), e un `CHECK` il cui risultato è sconosciuto **non** viene considerato violato. Questa è la ragione per cui un `CHECK (prezzo >= 0)` va sempre accompagnato da `NOT NULL`, se il valore è obbligatorio.

> **Best practice**
> Dichiara `NOT NULL` per **default** e consenti `NULL` solo quando "assente" ha davvero un significato distinto (città non indicata, commento non scritto). Una colonna nullable obbliga ogni query futura a gestire il caso `NULL`.

`DEFAULT` fornisce un valore quando l'`INSERT` omette la colonna:

```sql
INSERT INTO prodotti (nome, prezzo) VALUES ('Penna', 1.20);   -- giacenza = 0 per DEFAULT
```

> **Errori comuni**
> **Errore:** omettere una colonna `NOT NULL` priva di `DEFAULT`: `INSERT INTO clienti (nome) VALUES ('Ugo');`
> **Messaggio:** `ERROR 1364 (HY000): Field 'cognome' doesn't have a default value`. Passando esplicitamente `NULL`: `ERROR 1048 (23000): Column 'cognome' cannot be null`.
> **Correzione:** fornire il valore, oppure dichiarare un `DEFAULT` sensato.

## 2. PRIMARY KEY

La **chiave primaria** identifica ogni riga: è `UNIQUE` + `NOT NULL`, e ce n'è **una sola** per tabella. Può essere:

- **semplice**, su una colonna (`id_cliente INT PRIMARY KEY`);
- **composta**, su più colonne, dichiarata a livello di tabella:

```sql
CREATE TABLE dettaglio_ordini (
  id_ordine INT NOT NULL,
  id_prodotto INT NOT NULL,
  quantita INT NOT NULL,
  prezzo_unitario DECIMAL(8,2) NOT NULL,
  PRIMARY KEY (id_ordine, id_prodotto)   -- la coppia è unica: un prodotto compare una volta per ordine
);
```

Qui né `id_ordine` né `id_prodotto` da soli sono unici (l'ordine 1 ha due righe, il prodotto 2 compare in più ordini), ma la **coppia** sì.

**Chiave naturale o surrogata?** Una chiave *naturale* è un dato reale che identifica già la riga (codice fiscale, ISBN); una *surrogata* è un numero artificiale senza significato (`AUTO_INCREMENT`).

| | Naturale | Surrogata |
|---|---|---|
| Esempio | `email` | `id_cliente` |
| Stabilità | può cambiare (il cliente cambia indirizzo email) → tocca tutte le FK | non cambia mai |
| Dimensione | spesso lunga (`VARCHAR(100)`), copiata in ogni FK | 4 byte |
| Significato | leggibile | nessuno |

Il nostro Negozio usa chiavi surrogate e protegge l'unicità del dato naturale con `UNIQUE`: l'email di un cliente è unica ma può cambiare, quindi la chiave primaria è `id_cliente` e sull'email si mette `UNIQUE`. Si noti che nome e cognome **non** possono essere chiave: nei dati ci sono due «Anna» e due «Marco», e due cognomi «Rossi»:

```sql
SELECT cognome, COUNT(*) AS n FROM clienti GROUP BY cognome HAVING COUNT(*) > 1 ORDER BY cognome;
```

```text
+---------+---+
| cognome | n |
+---------+---+
| Rossi   | 2 |
+---------+---+
1 row in set (0.00 sec)
```

> **Tip & Trick**
> Prima di aggiungere una `PRIMARY KEY` o un `UNIQUE` a una tabella già popolata, cerca i duplicati con `GROUP BY ... HAVING COUNT(*) > 1`, come sopra: se il risultato non è vuoto il vincolo non può essere creato.

## 3. UNIQUE

Vieta i duplicati ma, a differenza della chiave primaria, ne può esistere più di uno per tabella e **ammette `NULL`** (anche più di uno, perché due `NULL` non sono considerati uguali).

```sql
email VARCHAR(100) NOT NULL UNIQUE                 -- a livello di colonna
CONSTRAINT uq_cliente_email UNIQUE (email)         -- a livello di tabella, con nome
```

> **Errori comuni**
> **Errore:** inserire un'email già presente: `INSERT INTO clienti (nome, cognome, email, data_iscrizione) VALUES ('Anna','Rossi','anna.rossi@mail.it','2024-01-01');`
> **Messaggio:** `ERROR 1062 (23000): Duplicate entry 'anna.rossi@mail.it' for key 'email'` (MySQL 8: `for key 'clienti.email'`). Lo stesso errore si ha duplicando una chiave primaria: `Duplicate entry '1' for key 'PRIMARY'`.
> **Correzione:** verificare con `SELECT` se la riga esiste e aggiornarla (`UPDATE`) invece di reinserirla; oppure usare `INSERT IGNORE` / `ON DUPLICATE KEY UPDATE` (capitolo 04).

> **Errori comuni**
> **Errore:** aggiungere un `UNIQUE` a una tabella che contiene già duplicati: `ALTER TABLE clienti ADD CONSTRAINT uq_cognome UNIQUE (cognome);`
> **Messaggio:** `ERROR 1062 (23000): Duplicate entry 'Rossi' for key 'uq_cognome'`.
> **Correzione:** ripulire o correggere i dati duplicati (e valutare se il vincolo ha senso: due clienti possono davvero chiamarsi «Rossi»), oppure unire più colonne in un vincolo composto.

## 4. CHECK

`CHECK (condizione)` accetta la riga solo se la condizione è vera (o sconosciuta, `NULL`).

```sql
prezzo DECIMAL(8,2) NOT NULL CHECK (prezzo >= 0),          -- su una colonna
giacenza INT NOT NULL DEFAULT 0 CHECK (giacenza >= 0),
voto TINYINT NOT NULL CHECK (voto BETWEEN 1 AND 5),
CONSTRAINT chk_date CHECK (data_fine >= data_inizio)       -- su più colonne, a livello di tabella (es. una tabella promozioni)
```

Un tentativo di violarlo:

```sql
INSERT INTO prodotti (nome, id_categoria, prezzo, giacenza) VALUES ('Omaggio', 1, -5.00, 3);
```

```text
ERROR 3819 (HY000): Check constraint 'prodotti_chk_1' is violated.
```

Su **MariaDB** il messaggio è `` ERROR 4025 (23000): CONSTRAINT `prodotti.prezzo` failed for `negozio`.`prodotti` ``. Se il vincolo è dato in `CREATE TABLE` senza nome, il DBMS ne genera uno (`prodotti_chk_1`, ...): meglio **nominarlo** con `CONSTRAINT chk_prezzo CHECK (...)`.

> **Differenze tra DBMS**
> `CHECK` è applicato da MariaDB ≥ 10.2.1 e MySQL ≥ **8.0.16**; nelle versioni precedenti di MySQL era **accettato ma ignorato**. PostgreSQL e SQLite lo applicano da sempre. Il `CHECK` di SQLite è l'unico modo per imitare un `ENUM`.

> **Best practice**
> Dai un nome esplicito ai vincoli (`pk_`, `uq_`, `chk_`, `fk_`): i messaggi di errore e gli `ALTER TABLE ... DROP CONSTRAINT` diventano leggibili. Usa `CHECK` per regole semplici e locali alla riga; regole che coinvolgono altre tabelle vanno in chiavi esterne o trigger.

## 5. Indici (cenni)

Quando una tabella cresce, cercare una riga scorrendo tutte le altre (*full table scan*) diventa lento: con un milione di clienti, trovare «Rossi» significherebbe leggerli tutti.
Un **indice** è una struttura ausiliaria (tipicamente un B-tree) che permette di trovare le righe senza scorrere tutta la tabella, come l'indice analitico di un libro. `PRIMARY KEY` e `UNIQUE` creano automaticamente un indice; anche le chiavi esterne ne ottengono uno. Si possono aggiungere indici su colonne usate spesso in `WHERE` o `JOIN`:

```sql
CREATE INDEX idx_clienti_cognome ON clienti (cognome);   -- accelera le ricerche per cognome
SHOW INDEX FROM clienti;                                 -- elenca gli indici della tabella
DROP INDEX idx_clienti_cognome ON clienti;               -- lo elimina
```

Costo: ogni indice occupa spazio e rallenta `INSERT`/`UPDATE`/`DELETE`, quindi non va creato "su tutto".

| Colonna | Indice utile? | Perché |
|---|---|---|
| `clienti.email` | già presente (`UNIQUE`) | usata nel login, deve essere unica |
| `ordini.id_cliente` | già presente (creato dalla FK) | usata nei join con `clienti` |
| `clienti.cognome` | sì, se si cerca spesso per cognome | `WHERE cognome = ...` |
| `ordini.stato` | di solito no | solo 4 valori distinti: poco selettivo |

Il criterio è la **selettività**: un indice paga quando restringe molto il numero di righe da leggere. Approfondimenti nel capitolo 08.

> **Tip & Trick**
> Per sapere se una query usa un indice: `EXPLAIN SELECT * FROM clienti WHERE cognome = 'Rossi';` e leggere la colonna `key`.

---

⬅️ [02 – Tipi di dato](02-tipi-di-dato.md) · ➡️ [04 – Chiavi esterne](04-chiavi-esterne.md)
