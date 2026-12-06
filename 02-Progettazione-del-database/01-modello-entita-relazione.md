# Guida 01 – Progettazione concettuale: il modello Entità/Relazione

## Perché serve una progettazione

Chi costruisce una casa non inizia posando mattoni: prima l'architetto disegna una **planimetria**, che il committente può leggere e correggere senza sapere nulla di cemento armato. Il modello Entità/Relazione (proposto da Peter Chen nel 1976) è la planimetria di un database: un disegno comprensibile anche a chi non conosce SQL (il titolare del negozio, un docente, un bibliotecario), che permette di verificare *insieme* se si sono capiti i requisiti prima di scrivere codice.

Il problema che risolve è molto concreto. Se si inizia direttamente con `CREATE TABLE`, si tende a copiare la struttura di un foglio Excel: una tabella gigante con tutto dentro. Il capitolo 01 ha mostrato che un archivio così produce ridondanza e incoerenze; correggere lo schema *dopo* che contiene migliaia di righe e applicazioni collegate è costoso, mentre cambiare un rettangolo in un disegno costa un minuto. Lo schema E/R è anche **documentazione**: tra un anno spiegherà perché esiste la tabella `dettaglio_ordini`.

Questa guida apre il capitolo: introduce il linguaggio del disegno (entità, attributi, chiavi, associazioni, cardinalità). La [guida 02](02-modello-relazionale-chiavi-vincoli.md) descrive il modello in cui il DBMS conserva davvero i dati, la [guida 03](03-traduzione-er-relazionale.md) spiega come passare dal disegno alle tabelle e la [guida 04](04-normalizzazione.md) fornisce gli strumenti per controllarne la qualità. Il filo conduttore è il **Negozio online** del database di esempio.

## Le fasi della progettazione

Prima di scrivere una sola istruzione SQL bisogna decidere **che cosa** il database deve rappresentare. La progettazione si svolge in tre fasi, dal più astratto al più concreto:

```mermaid
flowchart LR
    A[Analisi dei requisiti<br/>testo / interviste] --> B[Progettazione concettuale<br/>schema E/R]
    B --> C[Progettazione logica<br/>schema relazionale]
    C --> D[Progettazione fisica<br/>SQL, tipi, indici]
```

Questa guida tratta la fase **concettuale**: il risultato è uno schema **Entità/Relazione (E/R)**, indipendente dal DBMS scelto.

| Fase | Domanda a cui risponde | Prodotto | Dipende dal DBMS? |
|---|---|---|---|
| Analisi dei requisiti | Che cosa serve all'utente? | Testo, glossario dei termini | No |
| Concettuale | Quali informazioni e legami esistono? | Schema E/R | No |
| Logica | Come si organizzano in tabelle? | Schema relazionale | Solo del modello (relazionale) |
| Fisica | Con quali tipi, indici, motore? | Script SQL (`CREATE TABLE`) | Sì (MariaDB, PostgreSQL, SQLite...) |

Separare le fasi evita di "pensare in SQL" troppo presto: nella fase concettuale non ha senso chiedersi se un campo sarà `INT` o `VARCHAR(50)`.

> **Best practice**: durante l'analisi compila un **glossario**: per ogni termine dei requisiti (cliente, ordine, "spedito"...) scrivi una definizione di una riga e i sinonimi da unificare (ad esempio "utente" e "cliente"). Gran parte degli errori di progetto nasce da due persone che chiamano con lo stesso nome cose diverse.

## 1. Dai requisiti allo schema: il Negozio online

Partiamo da una descrizione a parole (i *requisiti*):

> Il negozio vende **prodotti**, ciascuno appartenente al più a una **categoria**. I **clienti** si registrano con nome, cognome, email univoca e città (facoltativa). Un cliente effettua **ordini**; ogni ordine ha una data e uno stato e contiene uno o più prodotti, ciascuno con una quantità e il prezzo applicato. I clienti possono scrivere **recensioni** (voto 1–5 e commento facoltativo) sui prodotti.

Un trucco per l'analisi: i **sostantivi** diventano candidati *entità* o *attributi*, i **verbi** (effettua, contiene, scrive, appartiene) diventano candidati *relazioni*.

## 2. Entità e attributi

Un'**entità** è una classe di oggetti del mondo reale che interessano al sistema e hanno esistenza autonoma (Cliente, Prodotto). Una singola istanza (Anna Rossi) è un'**occorrenza** dell'entità.

Un **attributo** è una proprietà elementare dell'entità (nome, prezzo). Per ogni attributo si indica il dominio (testo, intero, data...) e se è obbligatorio.

| Tipo di attributo | Significato | Esempio nel Negozio |
|---|---|---|
| Semplice | Non scomponibile | `prezzo` |
| Composto | Formato da parti | `indirizzo` = via + CAP + città |
| Multivalore | Più valori per occorrenza | più `telefono` per cliente |
| Opzionale | Può mancare (NULL) | `citta`, `commento` |
| Derivato | Calcolabile da altri dati | `totale_ordine` = Σ quantità × prezzo |

> **Best practice**: non memorizzare gli attributi derivati (es. il totale dell'ordine) se si possono calcolare con una query: evitano incoerenze. Si memorizzano solo per motivi di prestazioni, sapendo di doverli mantenere aggiornati.

**Un attributo derivato in pratica.** Il totale dell'ordine non esiste come colonna: si ottiene ogni volta dalle righe (ordini 1–4 del Negozio):

```sql
SELECT o.id_ordine, SUM(d.quantita * d.prezzo_unitario) AS totale -- somma di quantità × prezzo di ogni riga
FROM ordini o
JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine -- righe dell'ordine
WHERE o.id_ordine <= 4 -- solo i primi quattro ordini
GROUP BY o.id_ordine -- un totale per ordine
ORDER BY o.id_ordine;
```

```text
+-----------+--------+
| id_ordine | totale |
+-----------+--------+
|         1 | 838.80 |
|         2 |  67.40 |
|         3 |  75.70 |
|         4 | 129.00 |
+-----------+--------+
4 rows in set (0.00 sec)
```

Se il totale fosse una colonna di `ordini`, ogni modifica a una riga (quantità, prezzo) dovrebbe aggiornarla: dimenticarlo produrrebbe due "verità" diverse nello stesso database.

**Attributi composti e granularità.** Un attributo composto va spezzato quando si cerca o si ordina per le sue parti. `indirizzo` come unico testo non permette di rispondere a "quanti clienti abitano a Torino?"; scomposto in `via`, `cap`, `citta` sì. Nel Negozio solo la città interessa, perciò esiste solo `citta`. Regola: la **granularità** dell'attributo dipende dalle interrogazioni previste.

> **Tip & Trick**: per testare se un attributo è "atomico abbastanza", elenca le domande che l'utente farà ("quanti clienti per città?", "ordina per cognome"). Se una domanda richiede di *tagliare a pezzi il testo* (`SUBSTRING`, `LIKE '%...'`), l'attributo va scomposto.

## 3. Chiavi

Una **chiave candidata** è un insieme minimo di attributi che identifica univocamente ogni occorrenza. Fra le candidate si sceglie la **chiave primaria**; le altre restano chiavi **alternative**.

Nell'entità Cliente: `email` è una chiave candidata (univoca per requisito); anche un codice numerico `id_cliente` lo è. Si preferisce `id_cliente` come primaria, perché stabile (l'email può cambiare) e compatta; `email` resta alternativa (`UNIQUE`).

| Tipo di chiave | Caratteristica | Pro | Contro |
|---|---|---|---|
| **Naturale** (email, codice fiscale) | Dato del mondo reale | Significato intrinseco | Può cambiare, può essere lunga |
| **Surrogata** (`id_cliente` auto-numerico) | Numero senza significato | Stabile, compatta, veloce nei join | Non è informativa; serve comunque `UNIQUE` sulla chiave naturale |

**Perché non usare il nome come chiave?** Nel Negozio ci sono due clienti di nome *Anna* (Rossi e Bruno), due *Marco* (Bianchi e Rossi) e due cognomi *Rossi* (Anna e Marco): né `nome`, né `cognome`, né la coppia sono affidabili in generale (due omonimi veri sono sempre possibili). Una chiave deve essere unica **per requisito**, non per coincidenza dei dati attuali. L'`email`, invece, è unica per requisito.

```sql
SELECT nome, COUNT(*) AS quanti -- quanti clienti hanno lo stesso nome
FROM clienti
GROUP BY nome
HAVING COUNT(*) > 1 -- solo i nomi ripetuti
ORDER BY nome;
```

```text
+-------+--------+
| nome  | quanti |
+-------+--------+
| Anna  |      2 |
| Marco |      2 |
+-------+--------+
2 rows in set (0.00 sec)
```

Se per errore si dichiarasse `UNIQUE` sul nome (o si tentasse di inserire due volte la stessa email, che è davvero univoca), il DBMS rifiuta l'inserimento:

> **Errori comuni**
>
> *Errore*: scegliere come chiave un attributo non univoco per requisito, oppure registrare due volte lo stesso cliente.
> ```sql
> INSERT INTO clienti (nome, cognome, email, citta, data_iscrizione)
> VALUES ('Anna', 'Rossi', 'anna.rossi@mail.it', 'Torino', '2024-08-01');
> ```
> ```text
> ERROR 1062 (23000): Duplicate entry 'anna.rossi@mail.it' for key 'email'
> ```
> *Correzione*: il rifiuto è il comportamento voluto (la chiave alternativa `email` fa il suo lavoro). Prima di inserire si cerca il cliente esistente; se si tratta di una persona diversa serve un'email diversa. L'errore vero è invece *scegliere come UNIQUE* un attributo come `nome`, che bloccherebbe un secondo cliente di nome Anna.

> **Best practice**: per ogni entità decidi la chiave **prima** di disegnare le associazioni, e annota quali altri attributi sono univoci (`UK`). Preferisci chiavi surrogate numeriche per le entità i cui dati "naturali" possono cambiare (email, nome, codice).

## 4. Relazioni (associazioni) e cardinalità

Una **relazione** (o *associazione*) esprime un legame logico tra entità. Per non confonderla con la "relazione" del modello relazionale (la tabella) useremo spesso il termine *associazione*.

La **cardinalità** dice quante occorrenze di una entità possono essere collegate a quante dell'altra. Si indica come coppia **(min, max)** per ciascun lato:

- min = 0: partecipazione **opzionale**; min = 1: **obbligatoria**;
- max = 1 oppure max = N (molti).

Ragionando sui requisiti del Negozio:

| Associazione | Lettura | Cardinalità | Tipo |
|---|---|---|---|
| Cliente *effettua* Ordine | un cliente effettua 0..N ordini; un ordine è effettuato da esattamente 1 cliente | 1 : N | uno-a-molti |
| Categoria *classifica* Prodotto | una categoria ha 0..N prodotti; un prodotto ha 0..1 categoria | 1 : N | uno-a-molti (lato prodotto opzionale) |
| Ordine *contiene* Prodotto | un ordine ha 1..N prodotti; un prodotto compare in 0..N ordini | N : M | molti-a-molti |
| Cliente *scrive* Recensione su Prodotto | un cliente recensisce 0..N prodotti; un prodotto ha 0..N recensioni | N : M | molti-a-molti |

Un'associazione può avere **attributi propri**: `contiene` ha `quantita` e `prezzo_unitario`, che non appartengono né all'ordine né al prodotto, ma *alla coppia*. Idem `voto` e `commento` per la recensione.

> **Tip & Trick**: per decidere il tipo, chiediti due volte "un X può avere più Y?" e "un Y può avere più X?". Due "sì" → N:M; un solo "sì" → 1:N; due "no" → 1:1.

**Verificare le cardinalità minime sui dati.** I requisiti dicono *cosa deve valere*; i dati esistenti possono confermare o smentire un'ipotesi. Il minimo 0 di Cliente–Ordine è giustificato se esistono clienti senza ordini, e il minimo 0 di Prodotto–Categoria se esistono prodotti senza categoria:

```sql
SELECT COUNT(*) AS clienti_senza_ordini -- clienti con partecipazione 0 all'associazione "effettua"
FROM clienti cl
WHERE NOT EXISTS (SELECT 1 FROM ordini o WHERE o.id_cliente = cl.id_cliente); -- nessun ordine collegato
```

```text
+----------------------+
| clienti_senza_ordini |
+----------------------+
|                    3 |
+----------------------+
1 row in set (0.00 sec)
```

```sql
SELECT id_prodotto, nome -- prodotti senza categoria
FROM prodotti
WHERE id_categoria IS NULL; -- IS NULL, non "= NULL"
```

```text
+-------------+----------------+
| id_prodotto | nome           |
+-------------+----------------+
|          15 | Poster vintage |
+-------------+----------------+
1 row in set (0.00 sec)
```

Attenzione però: se *non* ci fossero clienti senza ordini, il minimo non sarebbe necessariamente 1. Un'assenza di casi nei dati non dimostra un vincolo, che si decide con i requisiti.

**Notazioni a confronto.** Esistono più "dialetti" grafici per lo stesso concetto:

| Notazione | Entità | Cardinalità | Dove si trova |
|---|---|---|---|
| **Chen** | rettangolo; associazione = rombo | coppie (min,max) o 1/N sulle linee | libri di testo italiani |
| **Zampa di gallina** (crow's foot) | rettangolo con attributi | simboli `\|\|`, `o\|`, `}o`, `}\|` agli estremi | Mermaid, strumenti come MySQL Workbench, DBeaver |
| **UML** (classi) | rettangolo a tre sezioni | molteplicità `1`, `0..1`, `0..*` | progettazione a oggetti |

Corrispondenza fra (min,max) e simboli Mermaid del lato considerato: (1,1) → `||`, (0,1) → `o|`, (0,N) → `}o`, (1,N) → `}|`.

> **Differenze tra DBMS**: Mermaid, E/R e normalizzazione sono indipendenti dal DBMS. Il passaggio a MariaDB, PostgreSQL o SQLite cambia solo la fase fisica; MySQL Workbench e DBeaver possono generare il diagramma E/R a partire da un database esistente (*reverse engineering*), utile per documentare database già in uso.

> **Errori comuni**
>
> *Errore*: considerare obbligatoria (1,1) una partecipazione che nella realtà è opzionale, ad esempio "ogni prodotto ha una categoria". Tradotta in SQL, la FK diventa `NOT NULL`:
> ```sql
> INSERT INTO prodotti (nome, id_categoria, prezzo, giacenza)
> VALUES ('Poster vintage 2', NULL, 9.90, 100);
> ```
> ```text
> ERROR 1048 (23000): Column 'id_categoria' cannot be null
> ```
> *Correzione*: rivedere lo schema E/R con chi conosce il business: se esistono prodotti senza categoria (come il Poster vintage) il minimo è 0 e la colonna deve ammettere NULL.

## 5. Il diagramma E/R con Mermaid

Mermaid usa il tipo `erDiagram`. La notazione delle estremità è quella "a zampa di gallina": `||` esattamente uno, `o|` zero o uno, `}o` zero o molti, `}|` uno o molti.

```mermaid
erDiagram
    CLIENTE ||--o{ ORDINE : effettua
    CATEGORIA |o--o{ PRODOTTO : classifica
    ORDINE ||--|{ RIGA_ORDINE : contiene
    PRODOTTO ||--o{ RIGA_ORDINE : "compare in"
    CLIENTE ||--o{ RECENSIONE : scrive
    PRODOTTO ||--o{ RECENSIONE : riceve

    CLIENTE {
        int id_cliente PK
        string nome
        string cognome
        string email UK
        string citta "opzionale"
        date data_iscrizione
    }
    PRODOTTO {
        int id_prodotto PK
        string nome
        decimal prezzo
        int giacenza
    }
```

Nel diagramma sopra l'associazione N:M `Ordine–Prodotto` è già mostrata "spezzata" tramite `RIGA_ORDINE` (che è il dettaglio dell'ordine): è la rappresentazione che emergerà nella traduzione (guida 03). In uno schema E/R puro si disegnerebbe un'unica associazione `ORDINE }o--o{ PRODOTTO : contiene` con gli attributi `quantita` e `prezzo_unitario`.

> **Differenze tra DBMS**: Mermaid, E/R e normalizzazione sono indipendenti dal DBMS. Le differenze (MariaDB, PostgreSQL, SQLite) emergono solo nella fase fisica, per i tipi di dato e le chiavi auto-incrementali.

## 6. Entità deboli

Un'**entità debole** non ha una chiave propria sufficiente: si identifica solo grazie all'entità "forte" da cui dipende (**identificazione esterna**). Esempio: in una biblioteca, la `Copia` di un libro ha un numero progressivo (1, 2, 3...) valido solo *all'interno* del libro; la copia 2 esiste per molti libri. La chiave è quindi (`id_libro`, `n_copia`).

```mermaid
erDiagram
    LIBRO ||--|{ COPIA : "ha (identificante)"
    LIBRO {
        int id_libro PK
        string titolo
    }
    COPIA {
        int id_libro PK, FK
        int n_copia PK
        string stato
    }
```

Nel Negozio online `dettaglio_ordini` è un caso simile: una riga è identificata da (`id_ordine`, `id_prodotto`). Se l'ordine viene cancellato, anche le sue righe perdono significato (si userà `ON DELETE CASCADE`).

## 7. Generalizzazioni (cenni)

Una **generalizzazione** (relazione *is-a*) raggruppa entità con attributi comuni in una entità padre. Esempio: `Utente` (nome, email) generalizza `Cliente` e `Amministratore`. Si classifica con due proprietà:

- **totale / parziale**: ogni utente è per forza di uno dei sottotipi?
- **esclusiva / sovrapposta**: un utente può essere di più sottotipi insieme?

```mermaid
erDiagram
    UTENTE ||--o| CLIENTE : "è un"
    UTENTE ||--o| AMMINISTRATORE : "è un"
    UTENTE {
        int id_utente PK
        string email
    }
    CLIENTE {
        int id_utente PK, FK
        string citta
    }
    AMMINISTRATORE {
        int id_utente PK, FK
        string ruolo
    }
```

Le generalizzazioni non esistono nel modello relazionale: nella guida 03 vedremo come eliminarle. Nel nostro Negozio non servono.

## 8. Errori comuni nella modellazione concettuale

> **Errori comuni**
>
> 1. **Attributo al posto di entità**: scrivere `categoria` come testo dentro Prodotto. Se la categoria ha una vita propria (altri attributi, più prodotti) è un'entità. *Conseguenza*: la stessa categoria scritta in modi diversi ("Libri", "libri ") e anomalie di aggiornamento.
> 2. **Attributo multivalore** (`telefoni = "333..., 347..."`): in un campo si memorizza un solo valore. Va trasformato in entità/tabella a parte.
> 3. **Cardinalità invertita**: disegnare Cliente–Ordine come 1:N dal lato sbagliato porta, in SQL, a mettere la chiave esterna nella tabella sbagliata. Il sintomo tipico in MariaDB è `ERROR 1452 (23000): Cannot add or update a child row: a foreign key constraint fails`.
> 4. **Ridondanza**: inserire in Ordine anche `nome_cliente`. Il dato è già in Cliente.

## Verifica rapida

1. Perché `totale_ordine` è un attributo derivato?
2. Che cardinalità ha Cliente–Ordine, lato Ordine, secondo i requisiti?
3. Perché `Copia` è un'entità debole?

---

⬅️ [README del capitolo](README.md) · ➡️ [Guida 02 – Il modello relazionale](02-modello-relazionale-chiavi-vincoli.md)
