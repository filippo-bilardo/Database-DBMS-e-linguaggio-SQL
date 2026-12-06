# Guida 02 – Progettazione logica: il modello relazionale, chiavi e vincoli

## Perché un modello logico

Lo schema E/R descrive la realtà con rettangoli e rombi; un DBMS, però, non sa che farsene di un disegno. Serve un modello **formale** e **uniforme** con cui rappresentare i dati in modo che possano essere interrogati con un linguaggio dichiarativo. Prima del 1970 i dati si memorizzavano in strutture dipendenti dal programma (gerarchie, reti di puntatori, come visto nel capitolo 01): per trovare un dato bisognava "navigare" i puntatori. Edgar F. Codd propose di rappresentare *tutto* con un solo costrutto, la **relazione**, basata sulla teoria degli insiemi, separando ciò che i dati *sono* da come vengono memorizzati.

Un'analogia: le tabelle del modello relazionale sono come i fogli di un registro ordinato, ciascuno su un argomento (clienti, ordini...) e collegati fra loro non da frecce ma dai **valori** ripetuti: il numero cliente scritto nell'ordine permette di ritrovare la scheda del cliente. È questo il principio che rende SQL così potente: i legami sono dati, non puntatori fisici.

Questa guida si colloca fra il disegno concettuale ([guida 01](01-modello-entita-relazione.md)) e le regole di traduzione ([guida 03](03-traduzione-er-relazionale.md)): definisce il vocabolario (relazione, chiave, vincolo) di cui la traduzione ha bisogno, e che la [normalizzazione](04-normalizzazione.md) userà per valutare la qualità dello schema.

## 1. Terminologia

| Termine formale | Termine SQL / informale | Esempio nel Negozio |
|---|---|---|
| Relazione | Tabella | `clienti` |
| Attributo | Colonna / campo | `email` |
| Ennupla (tupla) | Riga / record | `(1,'Anna','Rossi',...)` |
| Dominio | Tipo di dato + vincoli | `prezzo` ≥ 0, DECIMAL(8,2) |
| Grado | Numero di colonne | 6 per `clienti` |
| Cardinalità | Numero di righe | 12 per `clienti` |
| Schema | Nome + attributi | `clienti(id_cliente, nome, cognome, email, citta, data_iscrizione)` |

Una relazione è un **insieme** di tuple: non esistono due righe uguali e l'ordine delle righe e delle colonne non ha significato. Per questo ogni tabella deve avere una chiave. Ogni cella contiene un **valore atomico** (non liste né sottotabelle): è la base della prima forma normale (guida 04).

**Relazione matematica e tabella SQL.** Formalmente una relazione è un sottoinsieme del prodotto cartesiano dei domini dei suoi attributi. Una *tabella SQL* se ne discosta in due punti: può ammettere righe duplicate (se manca una chiave) e le colonne hanno un ordine. Per questo si dice che una tabella senza chiave primaria **non è una vera relazione**:

| Proprietà | Relazione (teoria) | Tabella SQL |
|---|---|---|
| Righe duplicate | impossibili | possibili se non c'è PK/UNIQUE |
| Ordine delle righe | irrilevante | irrilevante senza `ORDER BY` |
| Valori mancanti | non previsti | `NULL` |
| Colonne | insieme di attributi | elenco ordinato di colonne |

> **Tip & Trick**: il client `mysql` mostra la struttura di una tabella con `DESCRIBE clienti;` e il comando completo con `SHOW CREATE TABLE clienti\G`. Sono il modo più rapido per "rileggere" lo schema relazionale di un database esistente.

> **Tip & Trick**: nella notazione testuale degli schemi si **sottolinea** la chiave primaria e si indica con `#` o con un asterisco la chiave esterna. In Markdown useremo **grassetto** per le chiavi primarie e *corsivo* per le esterne: `ordini(`**`id_ordine`**`,` *`id_cliente`*`, data_ordine, stato)`.

## 2. Chiavi nel modello relazionale

- **Superchiave**: insieme di attributi che non ammette due tuple con gli stessi valori.
- **Chiave candidata**: superchiave *minimale* (togliendo un attributo non è più univoca).
- **Chiave primaria (PK)**: la candidata scelta; non ammette NULL.
- **Chiave alternativa**: le altre candidate, dichiarate `UNIQUE`.
- **Chiave esterna (FK, foreign key)**: attributi di una relazione che referenziano la chiave primaria di un'altra, creando il legame.

Esempio su `clienti`: `{id_cliente}` e `{email}` sono candidate; `{id_cliente, nome}` è superchiave ma non minimale. Su `dettaglio_ordini` la chiave primaria è **composta**: `(id_ordine, id_prodotto)`; né `id_ordine` (un ordine ha più righe) né `id_prodotto` (un prodotto è in più ordini) bastano da soli.

> **Differenze tra DBMS**: la chiave surrogata si dichiara con `AUTO_INCREMENT` in MariaDB/MySQL, `GENERATED ... AS IDENTITY` (o `SERIAL`) in PostgreSQL, `INTEGER PRIMARY KEY` (alias di rowid) in SQLite.

## 3. NULL: il valore "assente"

`NULL` non è zero né stringa vuota: significa *valore sconosciuto o non applicabile*. Nel Negozio `clienti.citta` è NULL per Giulia Russo, `prodotti.id_categoria` è NULL per il Poster vintage, `recensioni.commento` è NULL per la recensione 2. Una chiave primaria non può mai essere NULL; una chiave esterna *può* esserlo se la partecipazione all'associazione è opzionale (il poster senza categoria).

Il NULL introduce una **logica a tre valori** (vero, falso, sconosciuto): qualunque confronto con NULL, compreso `NULL = NULL`, non è vero né falso ma *sconosciuto*, e `WHERE` tiene solo le righe "vere". Ecco l'effetto sui 12 clienti:

```sql
SELECT COUNT(*) AS tot, COUNT(citta) AS con_citta -- COUNT(*) conta le righe, COUNT(colonna) ignora i NULL
FROM clienti;
```

```text
+-----+-----------+
| tot | con_citta |
+-----+-----------+
|  12 |        10 |
+-----+-----------+
1 row in set (0.00 sec)
```

```sql
SELECT COUNT(*) AS n FROM clienti WHERE citta = NULL; -- confronto sbagliato: mai vero
SELECT nome, cognome FROM clienti WHERE citta IS NULL ORDER BY id_cliente; -- confronto corretto
```

```text
+---+
| n |
+---+
| 0 |
+---+
1 row in set (0.00 sec)

+--------+---------+
| nome   | cognome |
+--------+---------+
| Giulia | Russo   |
| Chiara | Marino  |
+--------+---------+
2 rows in set (0.00 sec)
```

> **Errori comuni**
>
> *Errore*: `WHERE citta = NULL` (o `<> NULL`). Il DBMS **non segnala alcun errore** e restituisce 0 righe, il che rende il bug difficile da notare.
> ```sql
> SELECT nome FROM clienti WHERE citta = NULL;
> ```
> ```text
> Empty set (0.00 sec)
> ```
> *Correzione*: usare `IS NULL` / `IS NOT NULL`. In MariaDB/MySQL esiste anche l'operatore `<=>` (uguaglianza null-safe).

Un altro uso dei NULL richiede attenzione: `UNIQUE` ammette più NULL in MariaDB/MySQL (e in PostgreSQL e SQLite), perché due "sconosciuti" non sono considerati uguali; SQL Server invece ne accetta uno solo.

## 4. Vincoli di integrità

Un **vincolo** è una regola che ogni istanza valida del database deve rispettare. Il DBMS la fa rispettare automaticamente.

| Vincolo | Cosa garantisce | Esempio nel Negozio |
|---|---|---|
| **Di dominio** | Tipo e intervallo del valore | `CHECK (voto BETWEEN 1 AND 5)` |
| **NOT NULL** | Il valore è obbligatorio | `clienti.email` |
| **Di chiave (UNIQUE / PK)** | Nessun duplicato | `UNIQUE(email)`, `PK(id_cliente)` |
| **Di integrità referenziale (FK)** | Il valore esterno esiste nella tabella referenziata | `ordini.id_cliente → clienti` |
| **Di tupla / ennupla** | Condizione su più attributi di una riga | `prezzo >= 0 AND giacenza >= 0` |

### Integrità referenziale in azione

Se `ordini.id_cliente` vale 99 e il cliente 99 non esiste, avremmo un **ordine orfano**. Il vincolo di FK lo impedisce:

```sql
INSERT INTO ordini (id_cliente, data_ordine) VALUES (99, '2024-08-01');
```

```text
ERROR 1452 (23000): Cannot add or update a child row: a foreign key constraint fails (`negozio`.`ordini`, CONSTRAINT `ordini_ibfk_1` FOREIGN KEY (`id_cliente`) REFERENCES `clienti` (`id_cliente`))
```

E cosa succede se si cancella una riga *referenziata*? Si sceglie una **politica** per `ON DELETE` / `ON UPDATE`:

| Politica | Effetto alla cancellazione del padre | Uso nel Negozio |
|---|---|---|
| `RESTRICT` / `NO ACTION` | Rifiuta l'operazione se ci sono figli | `ordini → clienti` (default) |
| `CASCADE` | Cancella (o aggiorna) anche i figli | `dettaglio_ordini → ordini` |
| `SET NULL` | Mette NULL nella FK dei figli | `prodotti → categorie` |
| `SET DEFAULT` | Imposta il valore di default (non supportata da InnoDB) | – |

```mermaid
flowchart TD
    A[DELETE su riga padre] --> B{Esistono righe figlie?}
    B -- No --> OK[Operazione eseguita]
    B -- Sì --> C{Politica ON DELETE}
    C -- RESTRICT --> E[Errore 1451]
    C -- CASCADE --> F[Cancella anche i figli]
    C -- SET NULL --> G[FK dei figli = NULL]
```

Le scelte nel Negozio hanno una logica: un ordine non deve sparire se si elimina un cliente (RESTRICT: serve storico), le righe di un ordine non hanno senso senza ordine (CASCADE), un prodotto può restare "senza categoria" (SET NULL, coerente con la cardinalità 0..1).

> **Errori comuni**
>
> *Errore*: cancellare un cliente che ha ordini.
> ```sql
> DELETE FROM clienti WHERE id_cliente = 1;
> ```
> ```text
> ERROR 1451 (23000): Cannot delete or update a parent row: a foreign key constraint fails (`negozio`.`ordini`, CONSTRAINT `ordini_ibfk_1` FOREIGN KEY (`id_cliente`) REFERENCES `clienti` (`id_cliente`))
> ```
> *Correzione*: non è un malfunzionamento ma la protezione voluta. Si cancellano prima gli ordini figli (e le loro righe), oppure si usa una cancellazione logica (colonna `attivo`), oppure si ridefinisce la politica con `ON DELETE CASCADE` *solo se* il business lo consente.

> **Best practice**: dichiara sempre PK e FK nello schema; evita di "controllare in applicazione" ciò che il DBMS può garantire. Dai un nome esplicito ai vincoli (`CONSTRAINT fk_ordini_clienti ...`): i messaggi d'errore saranno più leggibili (lo vedremo nel capitolo 03).

### Vincoli di chiave e di dominio: altri casi

La PK composta di `dettaglio_ordini` impedisce di inserire due volte lo stesso prodotto nello stesso ordine:

```sql
INSERT INTO dettaglio_ordini (id_ordine, id_prodotto, quantita, prezzo_unitario)
VALUES (1, 1, 1, 799.00); -- la coppia (1, 1) esiste già
```

```text
ERROR 1062 (23000): Duplicate entry '1-1' for key 'PRIMARY'
```

I vincoli di dominio fermano valori fuori range, come un voto di 7 in `recensioni`:

```sql
INSERT INTO recensioni (id_prodotto, id_cliente, voto, commento) VALUES (2, 3, 7, 'Ottimo');
```

```text
ERROR 4025 (23000): CONSTRAINT `recensioni.voto` failed for `negozio`.`recensioni`
```

> **Differenze tra DBMS**: il messaggio per la violazione di un `CHECK` cambia. MariaDB: `ERROR 4025 (23000): CONSTRAINT ... failed`; MySQL 8.0.16+: `ERROR 3819 (HY000): Check constraint 'recensioni_chk_1' is violated.`; PostgreSQL: `violates check constraint "recensioni_voto_check"`. Le versioni di MySQL precedenti alla 8.0.16 accettano la sintassi `CHECK` ma **la ignorano** in silenzio.

> **Errori comuni**
>
> *Errore*: dichiarare una FK con tipo diverso dalla chiave referenziata (ad esempio `id_cliente` `BIGINT` verso `INT`, o `INT` con segno verso `INT UNSIGNED`).
> ```sql
> CREATE TABLE note_cliente (
>   id_nota INT AUTO_INCREMENT PRIMARY KEY,
>   id_cliente BIGINT NOT NULL,
>   FOREIGN KEY (id_cliente) REFERENCES clienti(id_cliente)
> ) ENGINE=InnoDB;
> ```
> ```text
> ERROR 1215 (HY000): Cannot add foreign key constraint
> ```
> *Correzione*: la FK deve avere lo stesso tipo (e segno) della colonna referenziata: qui `id_cliente INT NOT NULL`. Si consulta `SHOW ENGINE INNODB STATUS\G` (sezione *LATEST FOREIGN KEY ERROR*) per i dettagli.

**Verificare l'integrità sui dati.** Con un `LEFT JOIN` si cercano le righe orfane (figli senza padre). Su un DBMS con FK attive il risultato è sempre 0; sui dati importati da altre fonti, o con le FK disattivate, può non esserlo:

```sql
SELECT COUNT(*) AS orfani -- ordini il cui cliente non esiste
FROM ordini o
LEFT JOIN clienti cl ON cl.id_cliente = o.id_cliente -- LEFT JOIN: tiene gli ordini anche senza cliente
WHERE cl.id_cliente IS NULL; -- ... e li isola
```

```text
+--------+
| orfani |
+--------+
|      0 |
+--------+
1 row in set (0.00 sec)
```

> **Tip & Trick**: prima di aggiungere una FK a una tabella già popolata, esegui questa query di controllo: se restituisce righe, `ALTER TABLE ... ADD FOREIGN KEY` fallirà con `ERROR 1452` e dovrai correggere i dati.

> **Best practice**: usa il tipo più piccolo che garantisce il dominio (`TINYINT` per un voto 1–5) e abbina sempre `NOT NULL` ai campi obbligatori: i NULL "per sbaglio" complicano ogni query successiva.

## 5. Dalla teoria allo schema: notazione

Lo schema relazionale finale (che deriveremo nella guida 03) si scrive così:

```text
categorie(id_categoria PK, nome UNIQUE NOT NULL)
clienti(id_cliente PK, nome, cognome, email UNIQUE, citta?, data_iscrizione)
prodotti(id_prodotto PK, nome, id_categoria FK? → categorie, prezzo, giacenza)
ordini(id_ordine PK, id_cliente FK → clienti, data_ordine, stato)
dettaglio_ordini(id_ordine PK/FK → ordini, id_prodotto PK/FK → prodotti, quantita, prezzo_unitario)
recensioni(id_recensione PK, id_prodotto FK → prodotti, id_cliente FK → clienti, voto, commento?)
```

Il punto interrogativo segna gli attributi opzionali (NULL ammesso).

## Verifica rapida

1. `{id_ordine, id_prodotto, quantita}` è chiave candidata di `dettaglio_ordini`? (Suggerimento: minimalità.)
2. Una FK può contenere NULL? In quale caso ha senso?
3. Perché `ordini → clienti` non usa `CASCADE`?

---

⬅️ [Guida 01](01-modello-entita-relazione.md) · ➡️ [Guida 03 – Traduzione E/R → relazionale](03-traduzione-er-relazionale.md)
