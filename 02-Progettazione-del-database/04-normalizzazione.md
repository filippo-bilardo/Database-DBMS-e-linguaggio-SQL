# Guida 04 – La normalizzazione: 1FN, 2FN, 3FN, BCNF

## Perché normalizzare

Immagina una rubrica in cui, accanto a ogni telefonata registrata, scrivi di nuovo nome, indirizzo e datore di lavoro dell'interlocutore. Quando l'interlocutore cambia indirizzo, devi correggerlo in cento righe: se ne dimentichi una, la rubrica contiene due indirizzi diversi per la stessa persona e non sai quale sia giusto. Il problema non è lo spazio sprecato (oggi un disco costa poco), ma la **coerenza**: un dato che esiste in più copie può diventare contraddittorio. La normalizzazione è la tecnica che garantisce che *ogni fatto sia memorizzato in un solo posto*.

La teoria della normalizzazione, sviluppata da Codd, Boyce e altri negli anni Settanta, fornisce criteri oggettivi — le **forme normali** — per giudicare se una tabella è ben progettata, e procedure per correggerla. Si basa sul concetto di **dipendenza funzionale**, che formalizza intuizioni come "l'id del cliente determina la sua città". Le forme normali sono *annidate*: ogni forma implica le precedenti (BCNF ⊂ 3FN ⊂ 2FN ⊂ 1FN).

Questa guida chiude il percorso della progettazione. Nella [guida 03](03-traduzione-er-relazionale.md) abbiamo tradotto uno schema E/R in tabelle: la normalizzazione è la **verifica** di quel risultato (o la **cura** quando si parte da una tabella "piatta", ad esempio importata da Excel). Nel [capitolo 03](../03-DDL-e-integrita-referenziale/README.md) lo schema normalizzato verrà finalmente creato con `CREATE TABLE`.

Uno schema ottenuto da una traduzione E/R fatta bene è spesso già normalizzato. Ma se si parte da una tabella "tutta in uno" (tipica di un foglio Excel) servono criteri per correggerla. La **normalizzazione** è il procedimento che elimina le **ridondanze** e le **anomalie** scomponendo le tabelle in altre più piccole, senza perdere informazioni.

## 1. Il problema: ridondanza e anomalie

Consideriamo una tabella unica con i dati dell'ordine, del cliente e del prodotto (dati reali del Negozio):

```text
ordini_piatta(id_ordine, data_ordine, id_cliente, cliente, citta, id_prodotto, prodotto, categoria, quantita, prezzo_unitario)
```

| id_ordine | data_ordine | id_cliente | cliente | citta | id_prodotto | prodotto | categoria | quantita | prezzo_unitario |
|--:|---|--:|---|---|--:|---|---|--:|--:|
| 1 | 2024-01-10 | 1 | Anna Rossi | Torino | 1 | Notebook 15 pollici | Informatica | 1 | 799.00 |
| 1 | 2024-01-10 | 1 | Anna Rossi | Torino | 2 | Mouse wireless | Informatica | 2 | 19.90 |
| 2 | 2024-02-14 | 1 | Anna Rossi | Torino | 5 | Introduzione a SQL | Libri | 1 | 29.90 |

| Anomalia | Descrizione | Esempio |
|---|---|---|
| **Di aggiornamento** | Un dato ripetuto va cambiato in più righe | Anna Rossi cambia città: da modificare in ogni riga dei suoi ordini; dimenticarne una crea incoerenza |
| **Di inserimento** | Non si può inserire un dato senza un altro | Non si può registrare un nuovo cliente che non ha ancora ordinato |
| **Di cancellazione** | Cancellando un dato si perde anche altro | Cancellando l'unico ordine di un cliente, si perde il cliente |

**Misurare la ridondanza.** Materializzando la tabella piatta con tutti gli ordini del Negozio (come nell'[esempio 03](esempi/03-normalizzazione_ordini_non_normalizzati.md)) si ottiene:

```sql
SELECT COUNT(*) AS righe, COUNT(DISTINCT id_cliente) AS clienti_distinti, COUNT(DISTINCT id_prodotto) AS prodotti_distinti
FROM ordini_piatta; -- tabella piatta con una riga per ogni (ordine, prodotto)
```

```text
+-------+------------------+-------------------+
| righe | clienti_distinti | prodotti_distinti |
+-------+------------------+-------------------+
|    27 |                9 |                12 |
+-------+------------------+-------------------+
1 row in set (0.00 sec)
```

27 righe per soli 9 clienti: i dati di ciascun cliente sono ripetuti in media 3 volte (Anna Rossi, per esempio, compare in 5 righe con la stessa città). Inoltre i **3 clienti senza ordini** e i **3 prodotti mai ordinati** (Monitor, Zaino, Poster) non compaiono affatto: è l'anomalia di inserimento in azione.

> **Best practice**: parti sempre da una domanda: "questo dato è una proprietà di *che cosa*?". La città è una proprietà del cliente, non dell'ordine; il prezzo di listino è una proprietà del prodotto; la quantità è una proprietà della coppia ordine–prodotto. Ogni fatto va nella tabella dell'oggetto di cui è proprietà.

> **Errori comuni**
>
> *Errore*: tentare di mettere una lista nei campi di tipo numerico, convinti di "risparmiare una tabella".
> ```sql
> INSERT INTO dettaglio_ordini (id_ordine, id_prodotto, quantita, prezzo_unitario)
> VALUES (15, '2,3', 1, 19.90);
> ```
> ```text
> ERROR 1366 (22007): Incorrect integer value: '2,3' for column `negozio`.`dettaglio_ordini`.`id_prodotto` at row 1
> ```
> *Correzione*: una riga per ogni prodotto: `(15, 2, ...)` e `(15, 3, ...)`. Il messaggio compare solo in modalità SQL *strict* (default in MariaDB 10.2+ e MySQL 5.7+); in modalità non strict il valore `'2,3'` viene silenziosamente troncato a `2`, perdendo il dato.

## 2. Dipendenze funzionali

Una **dipendenza funzionale** (DF) `X → Y` (X *determina* Y) vale se due righe con lo stesso valore di X hanno sempre lo stesso valore di Y. Le DF derivano dai **requisiti**, non dai dati che capita di vedere.

Nella tabella piatta:

- `id_ordine → data_ordine, id_cliente` (un ordine ha una sola data e un solo cliente)
- `id_cliente → cliente, citta`
- `id_prodotto → prodotto, categoria`
- `id_ordine, id_prodotto → quantita, prezzo_unitario`

La **chiave** della tabella è l'insieme di attributi che determina tutti gli altri: qui `(id_ordine, id_prodotto)`. Un attributo è **primo** se fa parte di una chiave, **non primo** altrimenti.

Tipi di DF utili:

| Tipo | Definizione | Esempio |
|---|---|---|
| **Piena** | Y dipende dall'intera chiave | `(id_ordine,id_prodotto) → quantita` |
| **Parziale** | Y dipende solo da *parte* della chiave composta | `id_prodotto → prodotto` |
| **Transitiva** | `A → B` e `B → C` con B non chiave: allora `A → C` per transitività | `id_ordine → id_cliente → citta` |

### Ragionare con le dipendenze: assiomi e chiusura

Dalle DF note se ne derivano altre con le **regole di Armstrong**:

| Regola | Enunciato | Esempio |
|---|---|---|
| Riflessività | se Y ⊆ X allora `X → Y` | `(id_ordine, id_prodotto) → id_ordine` |
| Aumento | se `X → Y` allora `XZ → YZ` | `id_cliente → citta` ⇒ `(id_cliente, id_ordine) → (citta, id_ordine)` |
| Transitività | se `X → Y` e `Y → Z` allora `X → Z` | `id_ordine → id_cliente` e `id_cliente → citta` ⇒ `id_ordine → citta` |

La **chiusura** `X⁺` di un insieme di attributi è l'insieme di *tutti* gli attributi che X determina. Per trovare una chiave si calcola la chiusura: X è superchiave se `X⁺` contiene tutti gli attributi della relazione. Esempio sulla tabella piatta, con le DF del paragrafo precedente:

```text
X = {id_ordine, id_prodotto}
X⁺ = {id_ordine, id_prodotto}
   + data_ordine, id_cliente      (da id_ordine → data_ordine, id_cliente)
   + cliente, citta               (da id_cliente → cliente, citta)
   + prodotto, categoria          (da id_prodotto → prodotto, categoria)
   + quantita, prezzo_unitario    (da X → quantita, prezzo_unitario)
X⁺ = tutti i 10 attributi  ⇒  X è superchiave
```

Ed è **minimale**: `{id_ordine}⁺` non contiene `quantita`, e `{id_prodotto}⁺` neppure; quindi X è chiave candidata. Procedura pratica: parti da un insieme, aggiungi gli attributi determinati finché non cambia più nulla.

> **Tip & Trick**: per trovare le chiavi guarda gli attributi che **non compaiono mai a destra** di una DF: devono stare in ogni chiave (qui `id_ordine` e `id_prodotto`). Se la loro chiusura copre tutto, hai già la chiave.

> **Best practice**: scrivi le DF **dai requisiti** (non osservando i dati) e rivedile con chi conosce il dominio. "Ogni ordine ha un solo cliente" è un requisito; "in questi dati ogni città ha un solo CAP" può essere solo una coincidenza.

## 3. Prima forma normale (1FN)

> Una relazione è in **1FN** se ogni attributo contiene un solo valore **atomico** (niente liste né gruppi ripetuti) e ha una chiave.

Violazione tipica: un solo campo `prodotti = "Notebook, Mouse"` (o colonne `prodotto1`, `prodotto2`, `prodotto3`). Correzione: **una riga per ogni valore**, con una chiave composta che le distingua:

| id_ordine | … | prodotti (NON 1FN) |
|---|---|---|
| 1 | … | Notebook 15 pollici (x1), Mouse wireless (x2) |

→ due righe, chiave `(id_ordine, id_prodotto)`. Una query tipo "quali ordini contengono il Mouse?" con una lista in un campo richiederebbe `LIKE '%Mouse%'`: fragile e lenta.

> **Errori comuni**: usare il campo di testo con valori separati da virgola e poi scoprire che `WHERE prodotti = 'Mouse wireless'` non trova l'ordine 1, mentre `LIKE '%Mouse%'` trova anche "Mouse pad". Nessun messaggio d'errore: il database restituisce risultati sbagliati in silenzio, ed è il peggiore dei casi.

## 4. Seconda forma normale (2FN)

> Una relazione è in **2FN** se è in 1FN e **ogni attributo non primo dipende dall'intera chiave** (nessuna dipendenza parziale).

Il problema esiste solo con chiavi **composte**. Nella tabella 1FN con chiave `(id_ordine, id_prodotto)`:

- `data_ordine`, `id_cliente`, `cliente`, `citta` dipendono solo da `id_ordine` ✗
- `prodotto`, `categoria` dipendono solo da `id_prodotto` ✗
- `quantita`, `prezzo_unitario` dipendono da entrambi ✓

Scomposizione:

```text
ordini_cl(id_ordine, data_ordine, id_cliente, cliente, citta)
prodotti_cat(id_prodotto, prodotto, categoria)
dettaglio_ordini(id_ordine, id_prodotto, quantita, prezzo_unitario)
```

Una tabella con chiave semplice (un solo attributo) in 1FN è automaticamente in 2FN.

## 5. Terza forma normale (3FN)

> Una relazione è in **3FN** se è in 2FN e **nessun attributo non primo dipende transitivamente dalla chiave**; equivalentemente, per ogni DF `X → A` o X è superchiave o A è primo.

Nelle tabelle precedenti restano:

- `ordini_cl`: `id_ordine → id_cliente → cliente, citta` (transitiva)
- `prodotti_cat`: `id_prodotto → categoria` e il nome della categoria dipende dalla categoria stessa

Scomposizione finale:

```text
clienti(id_cliente, nome, cognome, citta, …)
ordini(id_ordine, data_ordine, id_cliente)
categorie(id_categoria, nome)
prodotti(id_prodotto, nome, id_categoria, …)
dettaglio_ordini(id_ordine, id_prodotto, quantita, prezzo_unitario)
```

È esattamente lo schema del Negozio. La normalizzazione e la traduzione E/R arrivano allo stesso risultato: a conferma che un buon E/R produce già schemi normalizzati.

```mermaid
flowchart LR
    N["Tabella piatta<br/>valori multipli"] -->|"1FN: valori atomici"| A["1FN"]
    A -->|"2FN: via DF parziali"| B["2FN"]
    B -->|"3FN: via DF transitive"| C["3FN"]
    C -->|"BCNF: ogni determinante è chiave"| D["BCNF"]
```

## 6. Forma normale di Boyce-Codd (BCNF)

> Una relazione è in **BCNF** se per ogni DF non banale `X → Y`, X è una **superchiave**.

La BCNF è più restrittiva della 3FN: la 3FN tollera `X → A` con A primo, la BCNF no. Le due differiscono solo quando ci sono più chiavi candidate sovrapposte.

Esempio classico (Biblioteca): le sale di lettura hanno ciascuna un solo bibliotecario responsabile; un bibliotecario sorveglia una sola sala.

```text
turni(socio, sala, bibliotecario)
DF: (socio, sala) → bibliotecario        -- chiave candidata (socio, sala)
    bibliotecario → sala                  -- ogni bibliotecario ha una sola sala
```

Chiavi candidate: `(socio, sala)` e `(socio, bibliotecario)`. Tutti gli attributi sono primi, quindi è in **3FN**; ma `bibliotecario → sala` ha come determinante `bibliotecario`, che non è superchiave: **non è in BCNF**. La ridondanza: il legame bibliotecario–sala è ripetuto per ogni socio.

Scomposizione BCNF:

```text
sale_bibliotecari(bibliotecario PK, sala)
turni_soci(socio, bibliotecario)  PK (socio, bibliotecario)
```

Prezzo da pagare: la DF `(socio, sala) → bibliotecario` non è più verificabile in una sola tabella (si perde la *conservazione delle dipendenze*). Per questo, in pratica, ci si ferma spesso alla 3FN, che si può sempre ottenere senza perdite di dipendenze, e si usa la BCNF quando è fattibile.

| Forma | Elimina | Condizione |
|---|---|---|
| 1FN | Valori multipli / gruppi ripetuti | Attributi atomici, chiave definita |
| 2FN | Dipendenze parziali | Ogni attributo non primo dipende da tutta la chiave |
| 3FN | Dipendenze transitive | Nessun non primo dipende da un non-chiave |
| BCNF | Determinanti non chiave | Ogni determinante è superchiave |

## 7. Scomposizione senza perdita e denormalizzazione

Una scomposizione è **senza perdita (lossless)** se la tabella originale si ricostruisce con un `JOIN` delle parti. Si garantisce se l'attributo comune alle due parti è chiave in almeno una di esse (esempio: `id_cliente` è chiave di `clienti`).

La normalizzazione ha un costo: più tabelle significano più `JOIN` nelle interrogazioni. In casi motivati (report, data warehouse) si ricorre alla **denormalizzazione**, duplicando consapevolmente alcuni dati per velocità, magari mantenuti da trigger o ricalcolati periodicamente.

**Quando la scomposizione perde informazioni.** Non ogni scomposizione è corretta: se le parti si ricongiungono su un attributo che *non è chiave*, il join produce righe **spurie**. Dividiamo `prodotti` in `ra(nome, prezzo)` e `rb(prezzo, giacenza)` e ricongiungiamo su `prezzo`:

```sql
SELECT COUNT(*) AS righe_ricostruite -- dovrebbero essere 15, quante le righe di prodotti
FROM ra JOIN rb ON ra.prezzo = rb.prezzo; -- il prezzo non è chiave: si ripete (19.90 compare due volte)
```

```text
+-------------------+
| righe_ricostruite |
+-------------------+
|                17 |
+-------------------+
1 row in set (0.00 sec)
```

Il Mouse wireless (giacenza 50) e il Pallone da calcio (giacenza 45) hanno entrambi prezzo 19.90: il join li incrocia e produce 4 righe invece di 2, ad esempio "Mouse wireless – 45", falsa. Nessun errore viene segnalato: l'informazione è semplicemente corrotta. Scomponendo invece su `id_prodotto`, che è chiave, le righe ricostruite sono 15.

> **Errori comuni**
>
> *Errore*: dopo aver scomposto, cancellare un record "padre" ancora referenziato da altre tabelle.
> ```sql
> DELETE FROM prodotti WHERE id_prodotto = 1;
> ```
> ```text
> ERROR 1451 (23000): Cannot delete or update a parent row: a foreign key constraint fails (`negozio`.`dettaglio_ordini`, CONSTRAINT `dettaglio_ordini_ibfk_2` FOREIGN KEY (`id_prodotto`) REFERENCES `prodotti` (`id_prodotto`))
> ```
> *Correzione*: è il prezzo dell'integrità. Si gestisce eliminando prima i figli, oppure rendendo il prodotto "non più in catalogo" con una colonna di stato, preservando lo storico degli ordini.

**Un esempio di denormalizzazione.** Memorizzare `ordini.totale` evita di sommare le righe ad ogni lettura, ma introduce una dipendenza `id_ordine → totale` che deve essere aggiornata *a ogni modifica* di `dettaglio_ordini`. È accettabile solo con un meccanismo che garantisca l'allineamento (trigger, transazioni, ricalcolo notturno) e con un controllo periodico, ad esempio confrontando il totale memorizzato con `SUM(quantita * prezzo_unitario)`.

| Soluzione | Letture | Scritture | Rischio incoerenza |
|---|---|---|---|
| Totale calcolato (3FN) | più costose (join + SUM) | semplici | nullo |
| Totale memorizzato (denormalizzato) | veloci | più complesse | alto, se non mantenuto |
| Vista `CREATE VIEW` sul totale calcolato | comode (query nascosta) | semplici | nullo (ma costo di calcolo invariato) |

**Oltre la BCNF (cenni).** Esistono forme superiori: la **4FN** elimina le *dipendenze multivalore* (un cliente con più telefoni *e* più indirizzi indipendenti, nella stessa tabella, genera il prodotto cartesiano delle combinazioni) e la **5FN** i casi di join non decomponibili. Nella pratica, uno schema in 3FN/BCNF derivato da un buon E/R raramente le viola: la soluzione è, di nuovo, una tabella per ogni attributo multivalore.

> **Best practice**: normalizza fino alla 3FN di default; denormalizza solo dopo aver *misurato* un problema di prestazioni, e documenta la scelta.

> **Tip & Trick**: per verificare una DF su dati esistenti usa una query che cerca violazioni, ad esempio `SELECT id_cliente FROM ordini_piatta GROUP BY id_cliente HAVING COUNT(DISTINCT citta) > 1;`. Se restituisce righe, `id_cliente → citta` **non** vale nei dati. Attenzione: se non restituisce righe, non è comunque una prova (le DF derivano dai requisiti, non dai dati).

> **Differenze tra DBMS**: la normalizzazione è teoria relazionale, valida per MariaDB, PostgreSQL e SQLite. Alcuni DBMS offrono colonne JSON (`JSON` in MariaDB/MySQL, `jsonb` in PostgreSQL) che permettono di memorizzare strutture annidate: usarle per dati che si interrogano di frequente viola lo spirito della 1FN.

## Verifica rapida

1. La tabella `recensioni(id_recensione, id_prodotto, id_cliente, voto, commento)` è in 3FN? Perché?
2. Quando una relazione con chiave semplice può violare la 2FN?
3. Fornisci un esempio di relazione in 3FN ma non in BCNF.

---

⬅️ [Guida 03](03-traduzione-er-relazionale.md) · ➡️ [Quiz di autovalutazione](05-quiz-di-autovalutazione.md)
