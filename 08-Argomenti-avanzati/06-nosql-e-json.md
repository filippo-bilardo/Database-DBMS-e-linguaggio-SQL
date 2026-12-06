# 06 – Cenni a NoSQL e al tipo JSON

## Introduzione: quando lo schema fisso diventa un limite

Il modello relazionale impone che ogni riga di una tabella abbia le stesse colonne. È la sua forza (dati prevedibili, vincoli, join) ma in certi casi anche un limite. Nel catalogo del Negozio un notebook ha RAM e processore, una maglietta ha taglia e colore, un libro ha numero di pagine e ISBN: aggiungere una colonna per ogni attributo possibile produce una tabella con decine di colonne quasi sempre `NULL`; creare una tabella per ogni tipo di prodotto complica ogni query. Parallelamente, a partire dagli anni 2000, i grandi servizi web (motori di ricerca, social network) hanno avuto bisogno di gestire volumi di dati e quantità di richieste che un singolo server relazionale non reggeva: sono nati così i database **NoSQL**, che rinunciano a una parte delle garanzie relazionali in cambio di flessibilità e scalabilità.

È importante evitare le contrapposizioni ideologiche: "NoSQL" non significa "meglio" o "moderno", e non è un'unica tecnologia. È una famiglia di soluzioni, ciascuna ottimizzata per un problema (cache velocissime, documenti, grafi, serie temporali). I database relazionali hanno poi assorbito le idee più utili: MySQL, MariaDB e PostgreSQL oggi hanno un tipo `JSON` che consente di mescolare, nella stessa tabella, colonne rigide e un campo flessibile.

La guida chiude il capitolo e il corso con uno sguardo d'insieme: da un lato mostra come scegliere lo strumento giusto in base ai requisiti (consistenza ACID delle [transazioni](02-transazioni.md) oppure scalabilità e flessibilità), dall'altro come usare JSON dentro MySQL, richiamando [indici](03-indici-ed-explain.md) (colonne generate indicizzate) e [sicurezza](05-sicurezza-e-backup.md) (anche i campi JSON sono dati personali da proteggere).

## 1. Che cosa significa NoSQL

**NoSQL** ("not only SQL") indica database che non usano il modello relazionale a tabelle fisse. Nati per esigenze di grandi volumi, scalabilità orizzontale (molti server economici) e dati con struttura variabile.

| Famiglia | Modello | Esempi | Uso tipico |
|---|---|---|---|
| **Chiave–valore** | coppie chiave → valore | Redis | cache, sessioni, carrello |
| **Documenti** | documenti JSON/BSON | MongoDB, CouchDB | cataloghi con attributi variabili |
| **Colonnari / wide-column** | famiglie di colonne | Cassandra, HBase | log e serie temporali massive |
| **Grafo** | nodi e archi | Neo4j | social network, raccomandazioni |

### Relazionale o NoSQL?

| Aspetto | Relazionale (MySQL) | NoSQL (tipico) |
|---|---|---|
| Schema | rigido, definito in anticipo | flessibile |
| Consistenza | **ACID** forte | spesso *consistenza eventuale* (BASE) |
| Join e query complesse | potenti (SQL) | limitati o assenti |
| Scalabilità | soprattutto verticale | orizzontale |
| Quando | dati strutturati, transazioni, integrità (ordini, pagamenti) | dati variabili, enormi volumi, bassa latenza |

Il **teorema CAP** afferma che, in presenza di partizioni di rete, un sistema distribuito deve scegliere tra consistenza e disponibilità: molti NoSQL privilegiano la disponibilità. Non esiste un "migliore" in assoluto: molti sistemi usano entrambi (*persistenza poliglotta*), ad esempio MySQL per gli ordini e Redis per le sessioni.

### Lo stesso dato in quattro modelli

Prendiamo il Mouse wireless (prodotto 2, prezzo 19,90, 50 pezzi):

| Modello | Rappresentazione |
|---|---|
| **Relazionale** | riga `(2, 'Mouse wireless', 1, 19.90, 50)` in `prodotti`, collegata a `categorie` da una chiave esterna |
| **Chiave–valore** (Redis) | `SET prodotto:2 "Mouse wireless|19.90|50"` — il DBMS non conosce la struttura del valore |
| **Documento** (MongoDB) | `{ "_id": 2, "nome": "Mouse wireless", "prezzo": 19.90, "giacenza": 50, "categoria": { "nome": "Informatica" } }` — la categoria è *annidata* nel documento |
| **Grafo** (Neo4j) | nodo `(:Prodotto {nome:'Mouse wireless'})` con arco `-[:IN_CATEGORIA]->(:Categoria {nome:'Informatica'})` |

Il documento annidato evita il join (la lettura è veloce) ma duplica i dati: se la categoria viene rinominata, va aggiornata in tutti i documenti. È il compromesso tra **normalizzazione** (nessuna ridondanza, join necessari) e **denormalizzazione** (letture veloci, ridondanza da gestire), già affrontato nella progettazione.

### ACID e BASE

| | ACID (relazionale) | BASE (molti NoSQL) |
|---|---|---|
| Significato | Atomicity, Consistency, Isolation, Durability | *Basically Available, Soft state, Eventual consistency* |
| Dopo una scrittura | tutti vedono subito il dato nuovo | le repliche si allineano *dopo un po'* |
| Priorità | correttezza | disponibilità e velocità |
| Esempio adatto | pagamento, scarico magazzino | "mi piace" ai post, contatore visite |

> **Best practice**
> Scegli il tipo di database dal **problema**, non dalla moda: per ordini, pagamenti e magazzino (relazioni, transazioni, vincoli) il relazionale è la scelta di default; aggiungi un componente NoSQL (es. Redis per le sessioni o la cache) solo quando hai un requisito misurabile che il database relazionale non soddisfa.

## 2. Il tipo JSON in MySQL/MariaDB

**JSON** (*JavaScript Object Notation*) è un formato testuale per dati strutturati: oggetti `{"chiave": valore}`, array `[...]`, numeri, stringhe, booleani, `null`. MySQL ha il tipo nativo `JSON`, che valida il formato e lo memorizza in forma binaria ottimizzata. È un compromesso utile quando poche colonne hanno attributi **variabili** (e non vale la pena creare decine di colonne quasi sempre `NULL`).

Aggiungiamo al Negozio una tabella di attributi extra (dati di esempio *illustrativi*, non presenti nello script del database):

```sql
CREATE TABLE prodotti_extra (
    id_prodotto INT PRIMARY KEY,
    attributi   JSON NOT NULL,                       -- documento JSON libero
    FOREIGN KEY (id_prodotto) REFERENCES prodotti(id_prodotto)
) ENGINE=InnoDB;

INSERT INTO prodotti_extra (id_prodotto, attributi) VALUES
(1, '{"ram_gb": 16, "colore": "grigio", "tag": ["lavoro", "portatile"]}'),
(2, '{"colore": "nero", "wireless": true, "tag": ["ufficio"]}');
```

```text
Query OK, 2 rows affected (0.00 sec)
Records: 2  Duplicates: 0  Warnings: 0
```

Un JSON malformato è rifiutato: `ERROR 3140 (22032): Invalid JSON text: "Missing a closing quotation mark in string." at position 15 ...` (MySQL; in MariaDB `ERROR 4025 (23000): CONSTRAINT ... failed`).

### Estrarre valori

I percorsi (*path*) partono da `$`: `$.colore` è la chiave `colore`, `$.tag[0]` il primo elemento dell'array.

```sql
SELECT p.id_prodotto, p.nome,
       JSON_UNQUOTE(JSON_EXTRACT(e.attributi, '$.colore')) AS colore  -- estrae e toglie le virgolette
FROM prodotti p
JOIN prodotti_extra e ON e.id_prodotto = p.id_prodotto
ORDER BY p.id_prodotto;
```

```text
+-------------+---------------------+--------+
| id_prodotto | nome                | colore |
+-------------+---------------------+--------+
|           1 | Notebook 15 pollici | grigio |
|           2 | Mouse wireless      | nero   |
+-------------+---------------------+--------+
2 rows in set (0.00 sec)
```

Una chiave assente restituisce `NULL`, non un errore (documenti diversi possono avere attributi diversi):

```sql
SELECT id_prodotto, JSON_EXTRACT(attributi, '$.ram_gb') AS ram_gb
FROM prodotti_extra ORDER BY id_prodotto;
```

```text
+-------------+--------+
| id_prodotto | ram_gb |
+-------------+--------+
|           1 | 16     |
|           2 | NULL   |
+-------------+--------+
2 rows in set (0.00 sec)
```

Scorciatoia MySQL: `attributi->'$.colore'` equivale a `JSON_EXTRACT`, e `attributi->>'$.colore'` a `JSON_UNQUOTE(JSON_EXTRACT(...))`.

### Modificare e produrre JSON

```sql
UPDATE prodotti_extra
SET attributi = JSON_SET(attributi, '$.ram_gb', 32)   -- aggiunge/aggiorna una chiave
WHERE id_prodotto = 1;
```

Per **generare** JSON dai dati relazionali (utile per le API):

```sql
SELECT JSON_OBJECT('id', id_prodotto, 'nome', nome, 'prezzo', prezzo) AS doc
FROM prodotti WHERE id_prodotto <= 2 ORDER BY id_prodotto;
```

```text
+------------------------------------------------------------+
| doc                                                        |
+------------------------------------------------------------+
| {"id": 1, "nome": "Notebook 15 pollici", "prezzo": 799.00} |
| {"id": 2, "nome": "Mouse wireless", "prezzo": 19.90}       |
+------------------------------------------------------------+
2 rows in set (0.00 sec)
```

Altre funzioni utili: `JSON_ARRAYAGG`, `JSON_CONTAINS`, `JSON_KEYS`, `JSON_TABLE` (trasforma un JSON in righe, MySQL 8).

### Cercare dentro il JSON e trasformarlo in righe

`JSON_CONTAINS(documento, valore)` verifica la presenza di un valore (il valore da cercare è a sua volta JSON, quindi una stringa va tra doppi apici dentro gli apici SQL):

```sql
SELECT id_prodotto
FROM prodotti_extra
WHERE JSON_CONTAINS(attributi, '"portatile"', '$.tag');   -- prodotti con il tag "portatile"
```

```text
+-------------+
| id_prodotto |
+-------------+
|           1 |
+-------------+
1 row in set (0.00 sec)
```

`JSON_TABLE` (MySQL 8, MariaDB ≥ 10.6) fa il percorso inverso: trasforma un array JSON in **righe**, tornando al mondo relazionale e permettendo `JOIN` e filtri normali:

```sql
SELECT e.id_prodotto, t.tag
FROM prodotti_extra e,
     JSON_TABLE(e.attributi, '$.tag[*]' COLUMNS (tag VARCHAR(30) PATH '$')) AS t
ORDER BY e.id_prodotto, t.tag;
```

```text
+-------------+-----------+
| id_prodotto | tag       |
+-------------+-----------+
|           1 | lavoro    |
|           1 | portatile |
|           2 | ufficio   |
+-------------+-----------+
3 rows in set (0.00 sec)
```

Nota il costo: per cercare "tutti i prodotti con tag X" il DBMS deve esaminare ogni documento. Con una vera tabella `tag_prodotti(id_prodotto, tag)` indicizzata sulla colonna `tag` la ricerca sarebbe immediata e sarebbe possibile imporre vincoli. Il JSON è comodo, non gratuito.

### Aggregare dati relazionali in JSON

`JSON_ARRAYAGG` raccoglie i valori di un gruppo in un array, utile per costruire la risposta di un'API in una sola query:

```sql
SELECT c.nome AS categoria, JSON_ARRAYAGG(p.nome) AS nomi
FROM categorie c
JOIN prodotti p ON p.id_categoria = c.id_categoria
WHERE c.id_categoria = 2
GROUP BY c.id_categoria, c.nome;
```

```text
+-----------+---------------------------------------------------------------+
| categoria | nomi                                                          |
+-----------+---------------------------------------------------------------+
| Libri     | ["Introduzione a SQL", "Romanzo giallo", "Manuale di Python"] |
+-----------+---------------------------------------------------------------+
1 row in set (0.00 sec)
```

(L'ordine degli elementi dell'array non è garantito se non si impone un ordinamento; in MariaDB ≥ 10.5 si può scrivere `JSON_ARRAYAGG(p.nome ORDER BY p.nome)`.)

> **Tip & Trick**
> `JSON_PRETTY(attributi)` formatta il documento su più righe per leggerlo facilmente; `JSON_VALID(testo)` restituisce 1 se il testo è JSON ben formato (utile per verificare dati importati da fonti esterne); `JSON_KEYS(attributi)` elenca le chiavi di un documento.

> **Best practice**
> Concorda e documenta le **chiavi attese** del JSON (nome, tipo, obbligatorietà) come se fossero colonne: senza uno schema, in due anni la stessa informazione comparirà come `ram`, `ram_gb` e `RAM`. Dove possibile aggiungi un controllo (`CHECK (JSON_VALID(attributi))` in MariaDB; MySQL 8 valida già il tipo `JSON`).

> **Errori comuni**
> 1. Scrivere un JSON con sintassi da JavaScript (chiavi senza apici, apici singoli):
> ```sql
> INSERT INTO prodotti_extra (id_prodotto, attributi) VALUES (3, '{colore: nero}');
> ```
> ```text
> ERROR 3140 (22032): Invalid JSON text: "Missing a name for object member." at position 1 in value for column 'prodotti_extra.attributi'.
> ```
> **Correzione**: in JSON le chiavi e le stringhe vogliono i **doppi apici**: `'{"colore": "nero"}'`.
> 2. Usare l'operatore `->` o `->>` su MariaDB, che non lo supporta:
> ```text
> ERROR 1064 (42000): You have an error in your SQL syntax; check the manual that corresponds to your MariaDB server version for the right syntax to use near '->'$.colore' ...
> ```
> **Correzione**: usa `JSON_EXTRACT`/`JSON_VALUE`, funzioni portabili tra MySQL e MariaDB.

> **Differenze tra DBMS**
> In **MariaDB** `JSON` è un alias di `LONGTEXT` con controllo `JSON_VALID`; non esiste l'operatore `->>`, si usa `JSON_VALUE(attributi, '$.colore')`. **PostgreSQL** ha `json` e soprattutto `jsonb` (binario, indicizzabile con indici GIN, operatori `->`, `->>`). **SQLite** offre le funzioni `json_extract`, `json_object`.

> **Best practice**
> Usa JSON solo per attributi davvero variabili o per dati "a blocco" non interrogati spesso. Ciò che compare in `JOIN`, `WHERE`, chiavi o vincoli (prezzo, categoria, email) deve restare in **colonne normali**: JSON non permette chiavi esterne né vincoli di tipo sui campi interni e le ricerche sui campi interni sono lente senza colonne generate indicizzate.

> **Errori comuni**
> Memorizzare in JSON un elenco che andrebbe in una tabella collegata (ad esempio gli articoli di un ordine in `{"righe": [...]}`): si perdono integrità referenziale, somme e join. Il modello relazionale resta la scelta giusta per i dati strutturati e collegati.

> **Tip & Trick**
> Per cercare spesso su un campo JSON, crea una **colonna generata** e indicizzala:
> ```sql
> ALTER TABLE prodotti_extra
>   ADD colore VARCHAR(30) GENERATED ALWAYS AS (JSON_UNQUOTE(JSON_EXTRACT(attributi, '$.colore'))) STORED,
>   ADD INDEX idx_extra_colore (colore);
> ```

---
⬅️ [05 – Sicurezza e backup](05-sicurezza-e-backup.md) · ➡️ [07 – Quiz di autovalutazione](07-quiz-di-autovalutazione.md)
