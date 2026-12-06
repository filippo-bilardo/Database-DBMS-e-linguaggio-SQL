# 04 – Chiavi esterne e integrità referenziale

Le tabelle di un database relazionale sono *isole* che comunicano solo tramite valori ripetuti: l'ordine 4 «sa» di appartenere a Luca Verdi perché contiene il numero 3, lo stesso che identifica Luca in `clienti`. Questo meccanismo è semplice ed elegante, ma ha un punto debole: il numero 3 è solo un numero. Nessuno garantisce che esista davvero un cliente 3, né che continui a esistere domani. È come un biglietto con scritto «consegnare a casa 12 di via Po»: se la casa è stata demolita, il biglietto resta senza senso.

L'**integrità referenziale** è la proprietà che impedisce questa situazione: ogni riferimento deve puntare a una riga che esiste. La **chiave esterna** è lo strumento con cui la dichiariamo. Risolve un problema che il progetto E/R aveva già individuato come *associazione* tra entità e che ora diventa una regola eseguita automaticamente dal DBMS, anche mentre i dati cambiano (cancellazioni e modifiche), grazie alle *azioni referenziali*.

Questa guida è la naturale continuazione della 03: la chiave primaria e `UNIQUE` identificano le righe di *una* tabella, la chiave esterna collega le righe di *due* tabelle. Nella guida 05 le chiavi esterne diventeranno la struttura portante dello schema completo del Negozio; nei capitoli 05-06 le useremo per i `JOIN`.

**Terminologia.** Nella relazione tra `clienti` e `ordini`, `clienti` è la tabella **padre** (o *referenziata*) e `ordini` la **figlia** (o *referenziante*). Una riga figlia dipende dal padre; un padre può avere zero, una o molte figlie (relazione 1:N). La riga figlia priva di padre si dice **orfana**: l'obiettivo della chiave esterna è che le righe orfane non esistano mai.

## 1. Il problema e la soluzione

Un ordine appartiene a un cliente: la colonna `ordini.id_cliente` contiene un numero. Senza controlli, nulla impedisce di scrivere `id_cliente = 999`, cioè un ordine di un cliente inesistente (una riga orfana).

La **chiave esterna** (*foreign key*, FK) è la colonna (o le colonne) della tabella **figlia** che referenzia la chiave primaria (o una colonna `UNIQUE`) della tabella **padre**. Il diagramma riassume le sei relazioni padre → figlia del Negozio, ciascuna realizzata da una chiave esterna:

```mermaid
erDiagram
    categorie ||--o{ prodotti : "classifica"
    clienti ||--o{ ordini : "effettua"
    clienti ||--o{ recensioni : "scrive"
    prodotti ||--o{ recensioni : "riceve"
    ordini ||--|{ dettaglio_ordini : "contiene"
    prodotti ||--o{ dettaglio_ordini : "compare in"
```

## 2. Sintassi

```sql
CREATE TABLE ordini (
  id_ordine INT AUTO_INCREMENT PRIMARY KEY,
  id_cliente INT NOT NULL,
  data_ordine DATE NOT NULL,
  CONSTRAINT fk_ordini_clienti
    FOREIGN KEY (id_cliente)               -- colonna della tabella figlia
    REFERENCES clienti (id_cliente)        -- colonna della tabella padre
) ENGINE=InnoDB;
```

Regole da rispettare, altrimenti la creazione fallisce:

1. la colonna padre deve essere `PRIMARY KEY` o `UNIQUE` (cioè indicizzata);
2. i due tipi devono essere **identici** (`INT` con `INT`, stessa signedness `UNSIGNED`, stesso charset per i testi);
3. la tabella padre deve **esistere già**: le tabelle si creano dal padre al figlio;
4. entrambe devono essere InnoDB.

> **Errori comuni**
> **Errore:** tipi diversi, es. `id_cliente BIGINT` che referenzia `clienti.id_cliente INT`, oppure tabella padre non ancora creata.
> **Messaggio:** MariaDB usa lo stesso messaggio per entrambi i casi: `` ERROR 1005 (HY000): Can't create table `negozio`.`ordini` (errno: 150 "Foreign key constraint is incorrectly formed") ``. MySQL 8 è più preciso: `ERROR 3780 (HY000): Referencing column 'id_cliente' and referenced column 'id_cliente' in foreign key constraint 'fk_ordini_clienti' are incompatible.` per i tipi diversi e `ERROR 1824 (HY000): Failed to open the referenced table 'clienti'` per il padre mancante. Nei manuali e nelle versioni più vecchie di MySQL si trova anche il generico `ERROR 1215 (HY000): Cannot add foreign key constraint`.
> **Correzione:** rendere identici i tipi, creare prima il padre; `SHOW ENGINE INNODB STATUS\G` (sezione *LATEST FOREIGN KEY ERROR*) spiega la causa esatta.

Una FK può anche essere **composta** e può essere `NULL`: se la colonna ammette `NULL`, una riga senza riferimento è lecita. È il caso di `prodotti.id_categoria`: il "Poster vintage" non ha categoria. Un controllo manuale dell'integrità (utile dopo importazioni o con `FOREIGN_KEY_CHECKS = 0`) cerca le righe orfane con un `LEFT JOIN`:

```sql
SELECT o.id_ordine
FROM ordini o
LEFT JOIN clienti c ON c.id_cliente = o.id_cliente
WHERE c.id_cliente IS NULL;      -- ordini il cui cliente non esiste
```

```text
Empty set (0.00 sec)
```

Nessun ordine orfano: la FK ha fatto il suo lavoro. Per la colonna facoltativa `id_categoria` l'analogo mostra invece l'unico prodotto "libero":

```sql
SELECT p.id_prodotto, p.nome
FROM prodotti p
LEFT JOIN categorie c ON c.id_categoria = p.id_categoria
WHERE c.id_categoria IS NULL;
```

```text
+-------------+----------------+
| id_prodotto | nome           |
+-------------+----------------+
|          15 | Poster vintage |
+-------------+----------------+
1 row in set (0.00 sec)
```

Qui non c'è nulla di sbagliato: il `NULL` è un riferimento *assente*, non *errato*. L'integrità referenziale vieta i riferimenti a righe inesistenti, non i riferimenti assenti.

> **Best practice**
> Dichiara sempre la FK invece di "fidarti" dell'applicazione, dai a ogni colonna FK lo stesso nome e tipo della colonna referenziata, e scegli `NOT NULL` quando il legame è obbligatorio (un ordine ha sempre un cliente) e `NULL` solo quando è facoltativo.

> **Tip & Trick**
> `SELECT * FROM information_schema.REFERENTIAL_CONSTRAINTS WHERE CONSTRAINT_SCHEMA = 'negozio';` elenca tutte le chiavi esterne del database con le relative regole `DELETE_RULE`/`UPDATE_RULE`: un colpo d'occhio per controllare le azioni referenziali.

## 3. Cosa impedisce la FK

Con i dati del Negozio:

**a) Inserire un figlio orfano**

```sql
INSERT INTO ordini (id_cliente, data_ordine) VALUES (999, '2024-08-01');
```

```text
ERROR 1452 (23000): Cannot add or update a child row: a foreign key constraint fails (`negozio`.`ordini`, CONSTRAINT `ordini_ibfk_1` FOREIGN KEY (`id_cliente`) REFERENCES `clienti` (`id_cliente`))
```

**b) Eliminare un padre che ha figli**

```sql
DELETE FROM clienti WHERE id_cliente = 3;    -- Luca Verdi ha 2 ordini e 3 recensioni
```

```text
ERROR 1451 (23000): Cannot delete or update a parent row: a foreign key constraint fails (`negozio`.`ordini`, CONSTRAINT `ordini_ibfk_1` FOREIGN KEY (`id_cliente`) REFERENCES `clienti` (`id_cliente`))
```

> **Errori comuni**
> **1452** → il valore che scrivi nella figlia non esiste nel padre: inserisci prima il padre (o correggi il valore).
> **1451** → stai togliendo/modificando un padre ancora referenziato: elimina prima i figli, oppure scegli un'azione referenziale (`CASCADE`, `SET NULL`) in fase di progetto.
> Mnemonico: **1452** = "Cannot add or update a *child* row" (problema sul figlio); **1451** = "Cannot delete or update a *parent* row" (problema sul padre).

> **Errori comuni**
> **Errore:** dichiarare `ON DELETE SET NULL` su una colonna `NOT NULL`.
> **Messaggio:** MySQL 8: `ERROR 1830 (HY000): Column 'id_cliente' cannot be NOT NULL: needed in a foreign key constraint 'fk_x' SET NULL`; MariaDB: `ERROR 1005 (HY000): Can't create table ... (errno: 150 "Foreign key constraint is incorrectly formed")`.
> **Correzione:** rendere la colonna nullable (`id_cliente INT NULL`) oppure scegliere un'altra azione (`RESTRICT`/`CASCADE`).

## 4. Azioni referenziali: ON DELETE e ON UPDATE

Si può indicare cosa fare delle righe figlie quando il padre viene eliminato (`ON DELETE`) o ne cambia la chiave (`ON UPDATE`):

| Azione | Effetto sulla riga figlia | Quando usarla |
|---|---|---|
| `RESTRICT` / `NO ACTION` (default) | l'operazione sul padre è **rifiutata** | dati importanti, es. un cliente con ordini |
| `CASCADE` | la figlia è eliminata / la FK aggiornata di conseguenza | parti "dipendenti": le righe d'ordine di un ordine |
| `SET NULL` | la FK della figlia diventa `NULL` (colonna deve ammetterlo) | legame facoltativo: categoria di un prodotto |
| `SET DEFAULT` | la FK assume il default (non supportato da InnoDB) | — |

Nel Negozio ci sono tutte e tre le scelte, motivate dal significato dei dati:

```sql
-- prodotti → categorie: se una categoria sparisce, il prodotto resta, senza categoria
FOREIGN KEY (id_categoria) REFERENCES categorie(id_categoria)
  ON UPDATE CASCADE ON DELETE SET NULL

-- dettaglio_ordini → ordini: eliminando un ordine spariscono le sue righe
FOREIGN KEY (id_ordine) REFERENCES ordini(id_ordine) ON DELETE CASCADE

-- ordini → clienti: nessuna azione = RESTRICT, un cliente con ordini non si cancella
FOREIGN KEY (id_cliente) REFERENCES clienti(id_cliente)
```

### Esempio: SET NULL

```sql
DELETE FROM categorie WHERE id_categoria = 4;          -- categoria "Sport"
SELECT id_prodotto, nome, id_categoria FROM prodotti
WHERE id_prodotto IN (10, 11, 12) ORDER BY id_prodotto;
```

```text
Query OK, 1 row affected (0.01 sec)

+-------------+---------------------+--------------+
| id_prodotto | nome                | id_categoria |
+-------------+---------------------+--------------+
|          10 | Pallone da calcio   |         NULL |
|          11 | Racchetta da tennis |         NULL |
|          12 | Zaino da trekking   |         NULL |
+-------------+---------------------+--------------+
3 rows in set (0.00 sec)
```

I tre prodotti (prima in categoria 4) restano nel catalogo, ora senza categoria.

### Esempio: CASCADE

```sql
DELETE FROM ordini WHERE id_ordine = 6;                -- ordine annullato di Marco Bianchi
SELECT COUNT(*) AS righe_ordine_6 FROM dettaglio_ordini WHERE id_ordine = 6;
```

```text
Query OK, 1 row affected (0.00 sec)

+----------------+
| righe_ordine_6 |
+----------------+
|              0 |
+----------------+
1 row in set (0.00 sec)
```

Prima del `DELETE` l'ordine 6 aveva 1 riga di dettaglio (le Cuffie bluetooth): è stata eliminata automaticamente. Allo stesso modo `ON UPDATE CASCADE` propaga un cambio di chiave: `UPDATE categorie SET id_categoria = 10 WHERE id_categoria = 1;` aggiorna automaticamente `prodotti.id_categoria` dei prodotti informatici.

> **Best practice**
> Usa `CASCADE` solo per relazioni di **composizione** (la figlia non ha senso senza il padre). Per entità con valore storico/contabile (clienti, prodotti venduti) preferisci `RESTRICT` o una cancellazione logica (`attivo = 0`): una cascata sbagliata può cancellare migliaia di righe con un solo comando.

> **Differenze tra DBMS**
> **PostgreSQL**: stessa sintassi, supporta anche `SET DEFAULT` e vincoli `DEFERRABLE` (controllo rinviato al `COMMIT`). **SQLite**: le chiavi esterne sono **disattivate di default**; vanno attivate a ogni connessione con `PRAGMA foreign_keys = ON;`.

## 5. Cascate a catena

Le azioni si **propagano**: se un figlio è a sua volta padre di altre righe, l'azione scatta anche lì. Cancellando un cliente con `CASCADE` su `ordini` e su `dettaglio_ordini` sparirebbe l'intero albero. Nel Negozio non accade, e per scelta: la FK `ordini → clienti` è restrittiva. Luca Verdi (cliente 3) possiede 2 ordini con 3 righe di dettaglio complessive; la `DELETE` fallita della sezione 3 protegge tutto quell'albero. Se un solo ramo è `RESTRICT`, l'intera cancellazione viene rifiutata.

```mermaid
flowchart TD
    C[clienti: Luca Verdi] -->|RESTRICT| O[ordini 4 e 12]
    O -->|CASCADE| D[dettaglio_ordini: 3 righe]
    C -->|RESTRICT| R[recensioni: 3 righe]
```

| Scelta | Vantaggio | Rischio |
|---|---|---|
| `RESTRICT` | nessuna perdita accidentale | richiede di eliminare a mano i figli |
| `CASCADE` | pulizia automatica, nessun orfano | cancellazioni a catena molto estese |
| `SET NULL` | si conserva la riga figlia | si perde il legame (e i report per categoria/cliente) |

## 6. Ordine di creazione, popolamento ed eliminazione

Con le FK l'ordine delle operazioni conta:

```mermaid
flowchart LR
    A[categorie, clienti] --> B[prodotti, ordini]
    B --> C[dettaglio_ordini, recensioni]
```

- **Creare e popolare**: da sinistra a destra (padri prima dei figli).
- **Eliminare** tabelle o righe: da destra a sinistra (figli prima dei padri).

> **Tip & Trick**
> Per caricare grandi quantità di dati in ordine "scomodo" (o per ricreare lo schema) si può sospendere il controllo con `SET FOREIGN_KEY_CHECKS = 0;` e poi riattivarlo con `SET FOREIGN_KEY_CHECKS = 1;`. Non verifica i dati inseriti nel frattempo: usalo con cautela.

Per aggiungere o rimuovere una FK su una tabella esistente si usa `ALTER TABLE`. Ad esempio, per dare un nome leggibile alla FK `recensioni → prodotti`, che nello script è stata creata senza nome (il DBMS l'ha chiamata `recensioni_ibfk_1`, come mostra `SHOW CREATE TABLE recensioni\G`), la si elimina e la si ricrea:

```sql
ALTER TABLE recensioni DROP FOREIGN KEY recensioni_ibfk_1;   -- in MySQL/MariaDB: DROP FOREIGN KEY + nome
ALTER TABLE recensioni
  ADD CONSTRAINT fk_recensioni_prodotti                      -- stessa FK, ora con un nome esplicito
  FOREIGN KEY (id_prodotto) REFERENCES prodotti (id_prodotto);
```

L'aggiunta di una FK a una tabella già popolata fallisce con `ERROR 1452` se esistono righe orfane: conviene cercarle prima con il `LEFT JOIN ... IS NULL` del paragrafo 2.

---

⬅️ [03 – Vincoli](03-vincoli.md) · ➡️ [05 – Lo schema Negozio passo-passo](05-schema-negozio-passo-passo.md)
