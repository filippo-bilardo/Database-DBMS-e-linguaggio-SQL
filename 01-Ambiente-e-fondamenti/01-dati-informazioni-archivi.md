# Guida 01 – Dati, informazioni e archivi: dal file system ai database

Ogni organizzazione, dal piccolo negozio alla banca, vive di dati: chi sono i clienti, che cosa si vende, quanto resta in magazzino. Per decenni questi dati sono stati registrati in modo spontaneo: un quaderno, un foglio di calcolo, un file di testo per ogni programma. Finché le cose da ricordare sono poche, tutto funziona. Il problema nasce quando i dati crescono, quando più persone li modificano e quando serve rispondere a domande nuove ("quali clienti di Torino hanno ordinato più di una volta?").

Un'analogia: un archivio cartaceo in cui ogni ufficio tiene la **propria** copia della scheda del cliente. Se il cliente cambia indirizzo, bisogna avvisare tutti gli uffici; se uno dimentica, in azienda circolano due indirizzi diversi e nessuno sa quale sia giusto. Il database nasce per sostituire le molte copie con **un'unica fonte** condivisa e controllata.

Questa guida apre il capitolo: definisce i termini di base (dato, informazione, archivio), mostra concretamente perché l'approccio a file non basta e introduce il concetto di database. Nella [guida 02](02-il-dbms.md) vedremo il software che realizza queste promesse (il DBMS), nella [guida 03](03-modelli-dei-dati.md) i diversi modi di organizzare i dati e nella [guida 04](04-ambiente-di-lavoro.md) installeremo l'ambiente per provarli.

## 1. Dato, informazione, conoscenza

Un **dato** è una rappresentazione grezza di un fatto, priva di significato se presa da sola. Un'**informazione** è il dato interpretato in un contesto. Una **conoscenza** nasce dall'insieme di informazioni che permettono di decidere.

| Livello | Esempio (negozio online) |
|---|---|
| Dato | `19.90` |
| Informazione | "Il *Mouse wireless* costa 19,90 €" |
| Conoscenza | "Il mouse ha lo stesso prezzo del pallone da calcio: posso proporre un'offerta combinata" |

Il numero `19.90` da solo non dice nulla: serve sapere *di che cosa* è il prezzo, in che valuta, a quale data. Un database memorizza dati **insieme alla loro struttura**, in modo che il significato resti ricostruibile.

Più rigorosamente: il dato è un **simbolo** (numero, testo, data) con un **tipo** (intero, decimale, testo...) che ne stabilisce le operazioni lecite; non ha senso sommare due cognomi né confrontare una data con un prezzo. Anche i **metadati** (dati sui dati: nome e tipo delle colonne) sono dati, ma descrivono gli altri. Un database contiene entrambi: i valori (`Anna`) e la loro descrizione (`nome VARCHAR(50)`).

> **Best practice**
> Registra ogni dato nel tipo più adatto al suo significato (una data come `DATE`, un prezzo come `DECIMAL`, non testo). Il tipo è la prima, gratuita forma di controllo sui dati.

## 2. Gli archivi

Un **archivio** è un insieme organizzato di dati registrati su un supporto persistente. Gli elementi base sono:

- **campo**: la più piccola unità con significato (`cognome`);
- **record**: insieme di campi relativi a una stessa entità (un cliente);
- **file/archivio**: insieme di record omogenei (tutti i clienti).

## 3. L'approccio a file (file system)

Prima dei database ogni applicazione gestiva i propri file, ad esempio `clienti.csv`:

```text
id;nome;cognome;citta
1;Anna;Rossi;Torino
2;Marco;Bianchi;Milano
```

e un secondo file `ordini.csv` che ripete nome e città del cliente per ogni ordine. Funziona finché i dati sono pochi, ma emergono problemi sistematici.

| Problema | Esempio concreto |
|---|---|
| **Ridondanza** | Nome e città di Anna Rossi sono copiati in ogni suo ordine |
| **Incoerenza** | Anna cambia città: aggiorno `clienti.csv` ma non `ordini.csv` |
| **Dipendenza dai programmi** | Aggiungere una colonna `email` obbliga a riscrivere tutti i programmi che leggono il file |
| **Accesso concorrente** | Due operatori salvano lo stesso file: vince l'ultimo, l'altro perde le modifiche |
| **Mancanza di vincoli** | Nessuno impedisce un prezzo negativo o due clienti con la stessa email |
| **Sicurezza limitata** | I permessi sono per file intero, non per singola informazione |
| **Difficoltà di ricerca** | Ogni interrogazione nuova richiede un nuovo programma |
| **Recupero dopo guasti** | Un crash a metà scrittura lascia il file corrotto |

### Un caso concreto di ridondanza

Immagina un unico file piatto `ordini_piatto` che per ogni ordine ripete i dati del cliente. Nel database `negozio` i tre ordini di Anna Rossi (id 1, 2 e 9) sarebbero scritti così:

```sql
SELECT o.id_ordine, o.data_ordine, c.nome, c.cognome, c.citta
FROM ordini o
JOIN clienti c ON c.id_cliente = o.id_cliente  -- ricostruisce la riga "piatta"
WHERE o.id_cliente = 1
ORDER BY o.id_ordine;
```

```text
+-----------+-------------+------+---------+--------+
| id_ordine | data_ordine | nome | cognome | citta  |
+-----------+-------------+------+---------+--------+
|         1 | 2024-01-10  | Anna | Rossi   | Torino |
|         2 | 2024-02-14  | Anna | Rossi   | Torino |
|         9 | 2024-05-02  | Anna | Rossi   | Torino |
+-----------+-------------+------+---------+--------+
3 rows in set (0.00 sec)
```

In un file piatto "Anna Rossi, Torino" comparirebbe **tre volte**; se si trasferisce a Milano vanno corrette tre righe (e le future). Nel database è memorizzata una sola riga in `clienti` e la query la ricompone quando serve. (La sintassi `JOIN` sarà spiegata nel [capitolo 6](../06-Join-e-sottoquery/README.md): per ora basta vedere che il dato non è duplicato.)

> **Best practice**
> Ogni informazione va memorizzata **in un solo posto**; le altre parti del sistema la richiamano tramite un identificatore (`id_cliente`). È il principio che guiderà la normalizzazione nel capitolo 2.

> **Errori comuni**
> *Errore*: "un foglio Excel condiviso è un database". Un foglio di calcolo non garantisce vincoli, transazioni né accesso concorrente sicuro: è un archivio, non un DBMS.

> **Errori comuni**
> *Errore*: usare come "chiave" il nome. Con due clienti chiamati Anna e due cognomi Rossi (come in `negozio`: Anna Rossi e Marco Rossi) un file che identifica le persone per cognome le confonde. Una volta che il dato è in un database, si risolve con una chiave numerica: `UPDATE clienti SET citta = 'Milano' WHERE nome = 'Anna';` modificherebbe **entrambe** le Anna (Rossi e Bruno) senza alcun errore dal DBMS. Correzione: filtrare per chiave, `WHERE id_cliente = 1;`.

> **Tip & Trick**
> Quando valuti un archivio chiediti: "se questo dato cambia, in quanti punti devo modificarlo?". Se la risposta è più di uno, c'è ridondanza.

## 4. La soluzione: il database

Un **database** (base di dati) è una collezione di dati **integrata** (senza ridondanze inutili), **condivisa** fra più utenti e applicazioni, **persistente** e **coerente** secondo regole dichiarate. Il software che lo gestisce è il **DBMS** (vedi [guida 02](02-il-dbms.md)).

```mermaid
flowchart LR
  subgraph File["Approccio a file"]
    A1[Programma fatturazione] --> F1[(clienti1.csv)]
    A2[Programma magazzino] --> F2[(clienti2.csv)]
  end
  subgraph DB["Approccio database"]
    B1[Programma fatturazione] --> D[DBMS]
    B2[Programma magazzino] --> D
    D --> DB1[(negozio)]
  end
```

Nel database ogni dato è memorizzato **una volta sola**; le applicazioni lo ottengono tramite il DBMS. Nel nostro database di esempio `negozio`, il cliente Anna Rossi compare una sola volta in `clienti`, e gli ordini la richiamano con `id_cliente = 1`.

### Le tre caratteristiche in dettaglio

- **Integrazione**: i dati di clienti, prodotti e ordini convivono nello stesso database e sono collegati fra loro (un ordine *riferisce* un cliente), così le domande che attraversano più entità ricevono risposta con una sola query.
- **Condivisione**: l'applicazione web, il magazzino e la contabilità leggono gli stessi dati. Il DBMS regola gli accessi simultanei.
- **Persistenza e coerenza**: i dati sopravvivono allo spegnimento del programma e rispettano regole dichiarate (es. il prezzo non è negativo, l'email è unica).

Un database contiene anche i **valori mancanti**: nel `negozio` due clienti non hanno la città.

```sql
SELECT nome, citta FROM clienti WHERE citta IS NULL ORDER BY id_cliente;
```

```text
+--------+-------+
| nome   | citta |
+--------+-------+
| Giulia | NULL  |
| Chiara | NULL  |
+--------+-------+
2 rows in set (0.00 sec)
```

`NULL` significa "valore sconosciuto/assente", ed è diverso da una stringa vuota o da zero: un file CSV non ha un modo standard per distinguerli.

> **Differenze tra DBMS**
> La rappresentazione di `NULL` e dei tipi cambia: SQLite è "debolmente tipizzato" (accetta testo in una colonna numerica), MariaDB/MySQL e PostgreSQL applicano i tipi dichiarati. In un CSV tutto è testo.

> **Best practice**
> Prima di scegliere uno strumento fai un piccolo "audit" dei dati: quante entità, quanti utenti scrivono, quali regole devono valere sempre. Sono queste risposte, non la moda del momento, a motivare l'uso di un DBMS.

## 5. Confronto file system / database

| Aspetto | File system | Database + DBMS |
|---|---|---|
| Struttura dei dati | Nel programma | Descritta nel database (schema) |
| Ridondanza | Alta | Controllata |
| Vincoli di integrità | A carico del programmatore | Dichiarati e imposti dal DBMS |
| Accesso concorrente | Non gestito | Gestito (transazioni, lock) |
| Interrogazione | Programma ad hoc | Linguaggio dichiarativo (SQL) |
| Sicurezza | Per file | Per utente, tabella, colonna |
| Ripristino | Manuale | Log e backup integrati |

> **Tip & Trick**
> Un file CSV resta ottimo per **scambiare** dati e per piccole analisi. Regola pratica: se i dati hanno relazioni tra loro, più utenti li modificano o le regole di coerenza contano, usa un database.

## 6. Dove si usano i database

Banche (conti e movimenti), e-commerce (catalogo, ordini), scuole (registro elettronico), biblioteche (libri e prestiti, il nostro scenario degli esercizi), sistemi sanitari, social network. Ogni volta che un sito mostra "i tuoi ordini", sotto c'è tipicamente una query SQL.

---
⬅️ [README del capitolo](README.md) | ➡️ [Guida 02 – Il DBMS](02-il-dbms.md)
