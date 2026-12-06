# Guida 03 – Traduzione dallo schema E/R allo schema relazionale

## Dal disegno alle tabelle

Il modello E/R permette di rappresentare liberamente un'associazione N:M con una semplice linea; il modello relazionale no: una tabella contiene solo valori atomici e i legami si realizzano **ripetendo la chiave** di una riga in un'altra. La traduzione (o *ristrutturazione e traduzione*) colma questo divario. Ci sono due ragioni per cui conviene seguire regole precise invece di "disegnare le tabelle a occhio": la prima è che lo schema risultante conserva *tutta* l'informazione del progetto concettuale (nessun legame perso); la seconda è che, applicando le regole, il risultato è quasi sempre già normalizzato, evitando correzioni successive.

Un'analogia: una sala da pranzo per un matrimonio. Le associazioni 1:N sono come il cartellino col nome della tavola scritto *sul foglio dell'invitato* (ogni invitato ha un solo tavolo): basta una colonna in più. Le N:M sono come un elenco a parte "invitato – brindisi a cui partecipa", perché ciascuno può partecipare a più brindisi e ogni brindisi ha più invitati: serve un foglio nuovo. È la stessa logica che usiamo qui.

La guida riprende le definizioni di chiave e vincolo della [guida 02](02-modello-relazionale-chiavi-vincoli.md) e produce lo schema che la [guida 04](04-normalizzazione.md) controllerà con le forme normali. Prima di tradurre, si effettua in genere una fase di **ristrutturazione** dello schema E/R: eliminare le generalizzazioni, gli attributi multivalore e le entità non necessarie, e scegliere le chiavi primarie.

| Elemento da ristrutturare | Operazione prima della traduzione |
|---|---|
| Attributi derivati (es. `totale`) | Eliminarli (si calcolano) |
| Generalizzazioni | Sostituirle con associazioni o accorpamenti (§6) |
| Attributi multivalore | Trasformarli in entità collegata (§5) |
| Identificatori assenti | Introdurre una chiave surrogata |

> **Best practice**: traduci in quest'ordine: (1) entità forti, (2) entità deboli, (3) associazioni 1:N e 1:1, (4) associazioni N:M. Così la tabella referenziata esiste sempre prima della FK che la richiama, e puoi scrivere gli `CREATE TABLE` nello stesso ordine senza errori.

## 1. Regola base: le entità diventano tabelle

Ogni entità → una tabella; ogni attributo → una colonna; l'identificatore → chiave primaria; gli attributi opzionali ammettono NULL.

```text
clienti(id_cliente, nome, cognome, email, citta?, data_iscrizione)
categorie(id_categoria, nome)
prodotti(id_prodotto, nome, prezzo, giacenza)
ordini(id_ordine, data_ordine, stato)
```

## 2. Associazione 1:N → chiave esterna sul lato "N"

La tabella del lato **molti** riceve una colonna che referenzia la chiave del lato **uno**.

```mermaid
erDiagram
    CLIENTE ||--o{ ORDINE : effettua
```

Un cliente ha molti ordini, ogni ordine ha un solo cliente → `ordini` riceve `id_cliente`:

```text
ordini(id_ordine, id_cliente FK → clienti, data_ordine, stato)
```

Se la partecipazione del lato N è **opzionale** (min = 0 sul lato uno), la FK ammette NULL. È il caso `Categoria–Prodotto` con prodotti senza categoria: `prodotti.id_categoria` è `NULL`able (il Poster vintage). Se invece è obbligatoria (ogni ordine *deve* avere un cliente) la FK è `NOT NULL`.

> **Errori comuni**: mettere la FK dal lato sbagliato (`clienti.id_ordine`). Si finirebbe a poter associare a un cliente *un solo* ordine, oppure a duplicare il cliente per ogni ordine. Regola: **la FK sta dove c'è il "molti"**.

**Navigare l'associazione.** La FK permette di ricostruire il legame con un `JOIN`; con la cardinalità (0,N) lato cliente, alcuni clienti non compaiono nel join (quelli senza ordini): per includerli serve un `LEFT JOIN`. Numero di ordini per città (ordini 1:N dei clienti):

```sql
SELECT cl.citta, COUNT(o.id_ordine) AS n_ordini -- COUNT(colonna) non conta i NULL del LEFT JOIN
FROM clienti cl
LEFT JOIN ordini o ON o.id_cliente = cl.id_cliente -- tiene anche i clienti senza ordini
GROUP BY cl.citta -- NULL forma un gruppo a sé
ORDER BY n_ordini DESC, cl.citta;
```

```text
+--------+----------+
| citta  | n_ordini |
+--------+----------+
| Torino |        6 |
| Milano |        4 |
| Roma   |        3 |
| NULL   |        1 |
| Napoli |        1 |
+--------+----------+
5 rows in set (0.00 sec)
```

> **Errori comuni**
>
> *Errore*: inserire un ordine per un cliente inesistente (FK sul lato N, riferimento orfano).
> ```sql
> INSERT INTO ordini (id_cliente, data_ordine) VALUES (99, '2024-08-01');
> ```
> ```text
> ERROR 1452 (23000): Cannot add or update a child row: a foreign key constraint fails (`negozio`.`ordini`, CONSTRAINT `ordini_ibfk_1` FOREIGN KEY (`id_cliente`) REFERENCES `clienti` (`id_cliente`))
> ```
> *Correzione*: inserire prima il cliente (il "padre") e poi l'ordine, oppure usare un `id_cliente` esistente. L'ordine di inserimento rispecchia l'ordine di traduzione: prima le tabelle referenziate.

## 3. Associazione N:M → nuova tabella ponte

Non si può rappresentare con una sola colonna. Si crea una **tabella di associazione** (*tabella ponte*) che contiene:

- le chiavi primarie di entrambe le entità, come FK;
- gli eventuali attributi propri dell'associazione;
- come chiave primaria, la **combinazione** delle due FK (se la coppia è unica).

```mermaid
erDiagram
    ORDINE }o--o{ PRODOTTO : contiene
```

diventa

```text
dettaglio_ordini(id_ordine FK, id_prodotto FK, quantita, prezzo_unitario)
PK (id_ordine, id_prodotto)
```

La PK composta impone che nello stesso ordine un prodotto compaia una sola volta (con `quantita`). Si noti `prezzo_unitario`: è copiato dal prodotto al momento dell'acquisto, perché il listino può cambiare e lo storico degli ordini non deve cambiare con esso. **Non è una ridondanza da eliminare**: è un dato storico diverso da `prodotti.prezzo`.

Anche `Cliente–Prodotto` tramite recensioni è N:M con attributi `voto` e `commento`. Qui si è scelto una **chiave surrogata** `id_recensione`:

```text
recensioni(id_recensione, id_prodotto FK, id_cliente FK, voto, commento?)
```

È una scelta progettuale: con la PK composta (`id_prodotto`, `id_cliente`) un cliente potrebbe recensire un prodotto una sola volta; con la surrogata si lasciano più recensioni (si potrebbe aggiungere `UNIQUE(id_prodotto,id_cliente)` per vietarlo).

| Alternativa per la tabella ponte | Vantaggi | Svantaggi |
|---|---|---|
| PK composta (FK1, FK2) | Nessuna colonna in più, vincola l'unicità | Più colonne nelle FK di tabelle che la referenziano |
| PK surrogata + UNIQUE(FK1,FK2) | Facile da referenziare, permette ripetizioni controllate | Una colonna e un indice in più |

**Interrogare la tabella ponte.** Per rispondere a domande che attraversano un'associazione N:M si fa un join *a due salti*: entità → ponte → entità. Per esempio, le righe più numerose fra gli ordini:

```sql
SELECT o.id_ordine, COUNT(*) AS n_righe, SUM(d.quantita) AS pezzi -- righe e pezzi dell'ordine
FROM ordini o
JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine -- primo salto: ordine → ponte
GROUP BY o.id_ordine
ORDER BY n_righe DESC, o.id_ordine
LIMIT 3;
```

```text
+-----------+---------+-------+
| id_ordine | n_righe | pezzi |
+-----------+---------+-------+
|         8 |       3 |     3 |
|         1 |       2 |     3 |
|         2 |       2 |     4 |
+-----------+---------+-------+
3 rows in set (0.00 sec)
```

La minima cardinalità 0 del lato Prodotto si vede con un `LEFT JOIN` sul ponte: i prodotti mai ordinati.

```sql
SELECT p.nome, COUNT(d.id_ordine) AS n_ordini -- COUNT sul ponte: 0 se nessuna riga
FROM prodotti p
LEFT JOIN dettaglio_ordini d ON d.id_prodotto = p.id_prodotto -- secondo salto: prodotto → ponte
GROUP BY p.id_prodotto, p.nome
HAVING COUNT(d.id_ordine) = 0 -- solo i mai ordinati
ORDER BY p.id_prodotto;
```

```text
+--------------------+----------+
| nome               | n_ordini |
+--------------------+----------+
| Monitor 24 pollici |        0 |
| Zaino da trekking  |        0 |
| Poster vintage     |        0 |
+--------------------+----------+
3 rows in set (0.00 sec)
```

> **Best practice**: nella tabella ponte dichiara entrambe le FK come `NOT NULL` (sono parte della PK) e indicizza la seconda colonna della PK composta se ti serve cercare "per prodotto": l'indice della PK parte da `id_ordine` e non aiuta le ricerche per `id_prodotto` (InnoDB crea comunque un indice sulla FK).

> **Tip & Trick**: per capire se serve la PK composta o la surrogata, chiediti "la stessa coppia può comparire due volte?". Per `dettaglio_ordini` no (una riga per prodotto: si somma la quantità), per `recensioni` dipende dal requisito. Se la risposta è "no", la PK composta fa da vincolo gratuito.

> **Errori comuni**
>
> *Errore*: ripetere lo stesso prodotto in due righe dello stesso ordine invece di aggiornare la quantità.
> ```sql
> INSERT INTO dettaglio_ordini (id_ordine, id_prodotto, quantita, prezzo_unitario) VALUES (1, 2, 1, 19.90);
> ```
> ```text
> ERROR 1062 (23000): Duplicate entry '1-2' for key 'PRIMARY'
> ```
> *Correzione*: modificare la riga esistente (`UPDATE dettaglio_ordini SET quantita = quantita + 1 WHERE id_ordine = 1 AND id_prodotto = 2;`) oppure, in un caricamento, usare `INSERT ... ON DUPLICATE KEY UPDATE`.

**Prezzo storico e coerenza.** Sui dati del Negozio `prezzo_unitario` coincide oggi con `prodotti.prezzo` (nessuna riga differisce), ma sono due dati concettualmente distinti: appena il listino cambia, i due valori divergono e solo quello in `dettaglio_ordini` fotografa la vendita.

> **Differenze tra DBMS**: la tabella ponte e le FK si traducono allo stesso modo ovunque. Cambiano la sintassi della chiave surrogata (`AUTO_INCREMENT` in MariaDB/MySQL, `GENERATED ALWAYS AS IDENTITY` in PostgreSQL, `INTEGER PRIMARY KEY` in SQLite) e, in SQLite, il fatto che le FK sono **disattivate di default**: vanno abilitate per ogni connessione con `PRAGMA foreign_keys = ON;`.

## 4. Associazione 1:1

Tre soluzioni, scelte in base alle partecipazioni:

| Caso | Soluzione |
|---|---|
| Una partecipazione obbligatoria, l'altra opzionale | FK (con `UNIQUE`) nella tabella del lato **obbligatorio** → nessun NULL |
| Entrambe obbligatorie | Fondere le due entità in **una sola tabella** (oppure FK + UNIQUE) |
| Entrambe opzionali | Tabella separata per l'associazione, oppure FK `UNIQUE` NULLable |

Esempio (non presente nel Negozio): `Cliente` ha 0..1 `Profilo` (preferenze, avatar), un profilo appartiene a un solo cliente. Il profilo è dipendente: la FK va nel profilo, `UNIQUE`, e può fungere da PK:

```text
profili(id_cliente PK/FK → clienti, avatar, newsletter)
```

```mermaid
erDiagram
    CLIENTE ||--o| PROFILO : possiede
```

La FK `UNIQUE` è ciò che distingue 1:1 da 1:N: senza `UNIQUE` lo stesso cliente potrebbe avere più profili. La PK del profilo coincide con la FK, il che garantisce al tempo stesso l'unicità e l'identificazione. Se invece la partecipazione fosse opzionale da entrambi i lati e le occorrenze collegate fossero poche, la tabella separata evita colonne quasi sempre NULL.

> **Errori comuni**
>
> *Errore*: tradurre una 1:1 con una FK senza `UNIQUE` e ritrovarsi con due profili per lo stesso cliente.
> ```sql
> INSERT INTO profili (id_cliente, avatar, newsletter) VALUES (1, 'a.png', 1);
> INSERT INTO profili (id_cliente, avatar, newsletter) VALUES (1, 'b.png', 0);
> ```
> ```text
> ERROR 1062 (23000): Duplicate entry '1' for key 'PRIMARY'
> ```
> *Correzione*: l'errore compare solo se `id_cliente` è PK (o `UNIQUE`) in `profili`, ed è proprio la protezione desiderata. Se lo schema usa una PK surrogata `id_profilo`, aggiungere `UNIQUE (id_cliente)`.

> **Tip & Trick**: una 1:1 con partecipazioni obbligatorie da entrambi i lati è spesso un segnale che le due entità sono in realtà una sola: prima di creare due tabelle, chiediti se non convenga fonderle.

## 5. Entità deboli e attributi particolari

- **Entità debole** → tabella la cui PK **include** la PK dell'entità forte: `copie(id_libro, n_copia, stato)` con PK (`id_libro`, `n_copia`) e FK `id_libro → libri`.
- **Attributo multivalore** (`telefono` del cliente) → nuova tabella: `telefoni_cliente(id_cliente FK, telefono)` con PK (`id_cliente`, `telefono`).
- **Attributo composto** (`indirizzo`) → di norma si spezza in colonne (`via`, `cap`, `citta`).
- **Attributo derivato** → non si traduce (si calcola con una query).

## 6. Generalizzazioni (cenni)

Tre strategie per `Utente` ⊃ `Cliente`, `Amministratore`:

| Strategia | Schema | Quando |
|---|---|---|
| **Accorpare i figli nel padre** | un'unica `utenti(…, tipo, citta?, ruolo?)` | sottotipi simili; molti NULL se differiscono |
| **Accorpare il padre nei figli** | `clienti(...)` e `amministratori(...)` con anche gli attributi comuni | generalizzazione totale ed esclusiva |
| **Una tabella per ogni entità** | `utenti` + `clienti(id_utente PK/FK)` + `amministratori(id_utente PK/FK)` | caso più generale e flessibile |

## 7. Derivazione completa dello schema Negozio

Riepilogo delle decisioni applicate (la derivazione dettagliata è nell'[esempio 02](esempi/02-traduzione_negozio_schema.md)):

| Elemento E/R | Regola | Risultato |
|---|---|---|
| Entità Cliente, Categoria, Prodotto, Ordine, Recensione | regola base | 5 tabelle |
| Cliente 1:N Ordine | FK sul lato N | `ordini.id_cliente NOT NULL` |
| Categoria 1:N Prodotto (opzionale) | FK sul lato N, NULLable | `prodotti.id_categoria` NULL ammesso |
| Ordine N:M Prodotto | tabella ponte | `dettaglio_ordini` |
| Cliente N:M Prodotto (recensione) | tabella ponte con surrogata | `recensioni` |

```mermaid
erDiagram
    categorie ||--o{ prodotti : "id_categoria"
    clienti ||--o{ ordini : "id_cliente"
    clienti ||--o{ recensioni : "id_cliente"
    prodotti ||--o{ recensioni : "id_prodotto"
    ordini ||--|{ dettaglio_ordini : "id_ordine"
    prodotti ||--o{ dettaglio_ordini : "id_prodotto"
```

> **Best practice**: nomina le FK come la PK che referenziano (`id_cliente` in `ordini` e in `clienti`), usa nomi di tabella al plurale e colonne in `snake_case`. I `JOIN ... USING(id_cliente)` risultano naturali.

> **Tip & Trick**: per verificare una traduzione, "rileggi" ogni FK come una frase: *"ogni riga di `ordini` appartiene a un cliente"*. Se la frase non corrisponde ai requisiti, la FK è nel posto sbagliato.

## Verifica rapida

1. Dove va la FK in una associazione Docente 1:N Corso?
2. Quante tabelle servono per tradurre un'associazione N:M fra due entità?
3. Perché `prezzo_unitario` sta in `dettaglio_ordini` e non basta `prodotti.prezzo`?

---

⬅️ [Guida 02](02-modello-relazionale-chiavi-vincoli.md) · ➡️ [Guida 04 – La normalizzazione](04-normalizzazione.md)
