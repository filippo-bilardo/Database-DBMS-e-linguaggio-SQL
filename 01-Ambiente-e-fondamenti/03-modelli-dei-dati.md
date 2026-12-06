# Guida 03 – Modelli dei dati: gerarchico, reticolare, relazionale, NoSQL

Abbiamo visto che un database è una collezione organizzata di dati gestita da un DBMS. Resta una domanda: **come si organizzano** i dati? Un ordine con le sue righe, un cliente con i suoi ordini, un prodotto presente in molti ordini: bisogna decidere quali "mattoncini" usare e come collegarli. La risposta è il **modello dei dati**, e nella storia dell'informatica ne sono stati proposti diversi, ciascuno nato per risolvere i limiti del precedente.

Un'analogia: per descrivere una famiglia si può disegnare un **albero genealogico** (gerarchico), una **mappa di legami** con frecce in tutte le direzioni (reticolare), una **serie di schede ordinate** collegate da numeri di riferimento (relazionale) oppure **un dossier completo per persona** con dentro tutto ciò che la riguarda (documentale). Nessuna è "giusta" in assoluto: ognuna rende facili alcune domande e difficili altre.

Questa guida percorre i modelli in ordine cronologico, spiegando il problema che ogni nuovo modello risolve, e giustifica perché in tutto il corso useremo quello **relazionale**. Riprende i concetti di ridondanza e coerenza della [guida 01](01-dati-informazioni-archivi.md) e i livelli di astrazione della [guida 02](02-il-dbms.md): un modello dei dati appartiene al livello *logico*. La [guida 04](04-ambiente-di-lavoro.md) ci permetterà poi di provare il modello relazionale su un server reale.

Un modello dei dati (definizione più rigorosa) è composto da tre elementi: **strutture** (come si rappresentano i dati), **vincoli** (quali configurazioni sono valide) e **operazioni** (come si leggono e si modificano). Confrontare i modelli significa confrontare questi tre aspetti.

Un **modello dei dati** è l'insieme di concetti con cui si descrivono struttura, collegamenti e vincoli dei dati. Ne esistono diversi, nati in epoche e per esigenze differenti.

## 1. Modello gerarchico (anni '60)

I dati formano un **albero**: ogni record ha un solo padre. Tipico di IBM IMS.

```mermaid
flowchart TD
  CL[Cliente: Anna Rossi] --> O1[Ordine 1]
  CL --> O2[Ordine 2]
  O1 --> R1[Riga: Mouse x2]
  O1 --> R2[Riga: Notebook x1]
```

- **Pro**: accesso rapidissimo lungo il percorso padre→figlio.
- **Contro**: una relazione molti-a-molti (un prodotto presente in molti ordini) obbliga a duplicare i dati; modificare la struttura è costoso.

Oggi lo ritroviamo nel file system (cartelle), in XML e nei documenti JSON annidati.

> **Tip & Trick**
> Per riconoscere un modello gerarchico nascosto: se per rispondere a "quali ordini contengono il Mouse wireless?" devi scorrere **tutti** i clienti e tutti i loro ordini, la struttura ad albero ti sta penalizzando, perché il percorso di accesso è uno solo (dall'alto verso il basso).

## 2. Modello reticolare (CODASYL, anni '60-'70)

Generalizza l'albero: un record può avere **più padri**, quindi i dati formano un **grafo** con puntatori espliciti.

```mermaid
flowchart LR
  O1[Ordine 1] --> P1[Mouse wireless]
  O10[Ordine 10] --> P1
  O1 --> P2[Notebook 15 pollici]
```

- **Pro**: rappresenta le relazioni molti-a-molti senza duplicare.
- **Contro**: il programmatore deve **navigare** i puntatori record per record; le applicazioni dipendono dalla struttura fisica.

Nel nostro Negozio, il Mouse wireless compare negli ordini 1, 10 e 13: nel reticolare esiste **un solo** record "Mouse wireless" puntato da tre ordini, senza duplicarlo. Ma per sapere "quali prodotti ha ordinato Anna?" il programma deve seguire a mano la catena cliente → ordine → riga → prodotto: si descrive *come* arrivare ai dati, non *quali* dati si vogliono. Cambiare la struttura dei puntatori obbliga a riscrivere i programmi: manca l'**indipendenza dai dati** vista nella guida 02.

> **Tip & Trick**
> Il modello reticolare non è estinto: ritorna nei **database a grafo** (Neo4j), che sono nodi e archi, ma con un linguaggio di interrogazione dichiarativo (Cypher) al posto della navigazione manuale.

## 3. Modello relazionale (Codd, 1970)

Edgar F. Codd propose di rappresentare tutto con **relazioni**, cioè **tabelle**: righe (tuple) e colonne (attributi). I collegamenti non sono puntatori ma **valori**: la colonna `id_cliente` in `ordini` ripete il valore della chiave di `clienti`.

Frammento reale del database `negozio`:

```text
clienti                               ordini
+------------+------+---------+       +-----------+------------+
| id_cliente | nome | cognome |       | id_ordine | id_cliente |
+------------+------+---------+       +-----------+------------+
|          1 | Anna | Rossi   | <---- |         1 |          1 |
+------------+------+---------+       |         2 |          1 |
                                      |         9 |          1 |
                                      +-----------+------------+
```

Gli ordini 1, 2 e 9 appartengono ad Anna Rossi perché contengono il **valore** 1 nella colonna `id_cliente`.

Con lo stesso principio si risponde a domande che attraversano più tabelle. Le righe dell'ordine 1, nel Negozio, sono nella tabella `dettaglio_ordini` e si ritrovano i nomi dei prodotti tramite il valore `id_prodotto`:

```sql
SELECT p.nome, d.quantita          -- nome dal prodotto, quantità dalla riga d'ordine
FROM dettaglio_ordini d
JOIN prodotti p ON p.id_prodotto = d.id_prodotto  -- collegamento per valore
WHERE d.id_ordine = 1
ORDER BY p.nome;
```

```text
+---------------------+----------+
| nome                | quantita |
+---------------------+----------+
| Mouse wireless      |        2 |
| Notebook 15 pollici |        1 |
+---------------------+----------+
2 rows in set (0.00 sec)
```

Nessun puntatore: se i prodotti vengono spostati su disco o riordinati, la query non cambia. Questo è il senso concreto dell'indipendenza fisica.

### Terminologia del modello relazionale

| Termine matematico | Termine SQL | Esempio |
|---|---|---|
| Relazione | Tabella | `clienti` |
| Tupla | Riga (record) | `(1, 'Anna', 'Rossi', ...)` |
| Attributo | Colonna (campo) | `cognome` |
| Dominio | Tipo di dato | `VARCHAR(50)` |
| Chiave primaria | `PRIMARY KEY` | `id_cliente` |
| Chiave esterna | `FOREIGN KEY` | `ordini.id_cliente` |

Una relazione è un **insieme** di tuple: in teoria l'ordine delle righe non conta (per questo in SQL serve `ORDER BY`) e non ci sono righe identiche (garantito dalla chiave primaria).

> **Best practice**
> Dai a ogni tabella una chiave primaria e usa lo stesso nome per la colonna e per il suo riferimento (`id_cliente` in `clienti` e in `ordini`): rende lo schema leggibile e le query più semplici da scrivere.

> **Errori comuni**
> *Errore*: confondere l'ordine di inserimento con un ordine garantito. Senza `ORDER BY` il DBMS può restituire le righe in qualunque ordine; scrivere `SELECT nome FROM prodotti LIMIT 1;` e aspettarsi "il primo inserito" può dare risultati diversi dopo un indice o un aggiornamento. Correzione: indicare sempre `ORDER BY id_prodotto`. (Nessun messaggio d'errore: è un bug silenzioso.)

Vantaggi decisivi:

- **dichiaratività**: si dice *che cosa* si vuole (SQL), non *come* trovarlo;
- **indipendenza dai dati** fisici;
- base matematica solida (algebra relazionale) che consente l'ottimizzazione;
- vincoli di integrità (chiavi primarie, chiavi esterne).

È il modello di MariaDB, MySQL, PostgreSQL, Oracle, SQL Server, SQLite, e quello che studieremo in dettaglio nel [capitolo 2](../02-Progettazione-del-database/README.md).

## 4. NoSQL (anni 2000)

"NoSQL" (*Not Only SQL*) indica DBMS non relazionali, nati per grandi volumi, scalabilità orizzontale e schemi flessibili (web, big data).

| Famiglia | Idea | Esempi | Caso d'uso |
|---|---|---|---|
| **Chiave-valore** | Coppie chiave→valore | Redis, DynamoDB | Cache, sessioni |
| **Documentale** | Documenti JSON | MongoDB, CouchDB | Cataloghi, contenuti |
| **Colonnare** | Colonne raggruppate | Cassandra, HBase | Log, serie storiche |
| **A grafo** | Nodi e archi | Neo4j | Social network, raccomandazioni |

Lo stesso ordine in formato documento:

```json
{
  "id_ordine": 1,
  "cliente": { "nome": "Anna", "cognome": "Rossi" },
  "righe": [ { "prodotto": "Mouse wireless", "quantita": 2 } ]
}
```

I dati sono annidati e duplicati: lettura veloce di un ordine intero, ma aggiornare il nome del cliente richiede di toccare tanti documenti.

### Il teorema CAP e il modello BASE (cenni)

In un sistema distribuito su più server non si possono garantire contemporaneamente **C**onsistenza, **A**vailability (disponibilità) e **P**artition tolerance (tolleranza ai guasti di rete): se la rete si spezza bisogna sacrificare la prima o la seconda. Molti DBMS NoSQL scelgono la disponibilità e una **consistenza eventuale**: dopo una scrittura, i vari server diventano coerenti *dopo un breve intervallo*. Questo approccio è indicato con **BASE** (*Basically Available, Soft state, Eventually consistent*) in contrapposizione ad ACID.

| | ACID (relazionale) | BASE (molti NoSQL) |
|---|---|---|
| Priorità | Correttezza immediata | Disponibilità e scalabilità |
| Esempio adatto | Saldo di un conto, giacenza | Contatore di "mi piace", cache |
| Scalabilità | Tipicamente verticale (server più potente) | Orizzontale (più server) |

> **Tip & Trick**
> Domanda guida per scegliere: "posso tollerare che per qualche istante due utenti vedano valori diversi?". Per la giacenza di un prodotto in magazzino **no** (si venderebbe due volte l'ultimo pezzo), per il numero di visualizzazioni di una pagina **sì**.

> **Best practice**
> Parti dal relazionale e passa a NoSQL solo quando hai misurato un problema concreto (volumi, flessibilità dello schema). Una scelta "per moda" fa perdere vincoli e transazioni che poi si dovranno riscrivere a mano nell'applicazione.

> **Errori comuni**
> *Errore*: usare un modello non relazionale e poi cercare in esso le operazioni tipiche dell'SQL. In MariaDB, ad esempio, scrivere una query SQL su una tabella inesistente (perché i dati erano in un documento altrove) dà: `ERROR 1146 (42S02): Table 'negozio.ordini_documenti' doesn't exist`. Correzione: verificare con `SHOW TABLES;` quali tabelle esistono davvero e, se i dati sono documenti JSON, memorizzarli in una colonna di tipo `JSON` di una tabella esistente.

## 5. Confronto

| Caratteristica | Gerarchico | Reticolare | Relazionale | NoSQL |
|---|---|---|---|---|
| Struttura | Albero | Grafo di record | Tabelle | Variabile (documenti, grafi...) |
| Collegamenti | Padre-figlio | Puntatori | Valori (chiavi) | Riferimenti o annidamento |
| Linguaggio | Navigazione | Navigazione | SQL (dichiarativo) | API / linguaggi propri |
| Schema | Rigido | Rigido | Rigido | Spesso flessibile |
| Transazioni ACID | Limitate | Limitate | Sì (standard) | Dipende (spesso BASE) |
| Uso odierno | Storico/XML | Storico | Dominante | Applicazioni specifiche |

> **Best practice**
> Non è una gara: per dati strutturati con relazioni e vincoli forti (ordini, fatture, anagrafiche) il relazionale è la scelta di default. Si valuta NoSQL quando servono schema variabile, volumi enormi o accessi molto specifici. Molti sistemi reali usano entrambi (*persistenza poliglotta*).

> **Differenze tra DBMS**
> Anche i DBMS relazionali moderni hanno tipi JSON: MariaDB/MySQL (`JSON`), PostgreSQL (`jsonb`), SQLite (funzioni JSON). La distinzione relazionale/NoSQL è oggi meno netta.

> **Errori comuni**
> *Errore*: "NoSQL significa niente SQL e niente struttura". Anche in NoSQL i dati hanno una struttura, semplicemente è gestita in modo diverso (spesso dall'applicazione).

---
⬅️ [Guida 02](02-il-dbms.md) | ➡️ [Guida 04 – Ambiente di lavoro](04-ambiente-di-lavoro.md)
