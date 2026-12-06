# 01 – Le viste

Una **vista** (*view*) è una `SELECT` salvata nel database con un nome. Non contiene dati propri: ogni volta che la si interroga, il DBMS esegue la query sottostante sulle tabelle reali. Per questo si parla anche di *tabella virtuale*.

```mermaid
flowchart LR
    A[prodotti] --> V[[v_catalogo]]
    B[categorie] --> V
    V --> Q["SELECT ... FROM v_catalogo"]
```

## Introduzione: il problema che le viste risolvono

Nel Negozio, per sapere "quanto vale ogni ordine" bisogna scrivere un `JOIN` tra `ordini` e `dettaglio_ordini`, moltiplicare `quantita * prezzo_unitario`, sommare e raggruppare. Se dieci report e tre applicazioni hanno bisogno di quel calcolo, ognuno finirà per riscriverlo, e prima o poi due versioni daranno risultati diversi (uno dimentica gli ordini annullati, l'altro arrotonda in modo diverso). Il problema è la **duplicazione della logica**: le regole di calcolo vivono in molti posti invece che in uno solo.

Un'analogia: la vista è come una *finestra* sul database. Non sposta i dati e non ne crea una copia: permette di guardare solo una parte (alcune colonne, alcune righe) e già "predisposta" (con join e calcoli fatti). Chi guarda attraverso la finestra non sa, e non deve sapere, come è fatta la stanza dietro. Questa è l'idea di **indipendenza logica**: se domani `prodotti` verrà spezzata in due tabelle, basterà ridefinire la vista e le query che la usano continueranno a funzionare.

In questo capitolo le viste vengono per prime perché non introducono nulla di nuovo nel linguaggio: sono `SELECT` che già conosci, a cui si dà un nome. Servono però a capire due idee che torneranno nelle guide successive: la separazione tra *come i dati sono memorizzati* e *come vengono presentati* (che ritroveremo negli indici, [guida 03](03-indici-ed-explain.md)) e il controllo di *chi può vedere cosa* (permessi, [guida 05](05-sicurezza-e-backup.md)). Le modifiche concorrenti ai dati, invece, sono il tema della [guida 02](02-transazioni.md).

## 1. Perché usare le viste

| Obiettivo | Esempio sul Negozio |
|---|---|
| **Semplificare** query ricorrenti | nascondere il JOIN prodotti–categorie |
| **Riservatezza** | esporre i clienti senza la colonna `email` |
| **Astrazione / compatibilità** | se la tabella cambia, si adegua la vista e le applicazioni restano invariate |
| **Coerenza** | la stessa formula (es. il totale di un ordine) è definita in un solo posto |

## 2. Creare, modificare, eliminare

```sql
CREATE VIEW v_catalogo AS                         -- nome della vista
SELECT p.id_prodotto, p.nome,
       COALESCE(c.nome, '(senza categoria)') AS categoria, -- LEFT JOIN: il Poster non ha categoria
       p.prezzo, p.giacenza
FROM prodotti p
LEFT JOIN categorie c ON c.id_categoria = p.id_categoria;
```

```text
Query OK, 0 rows affected (0.01 sec)
```

La vista si usa come una tabella qualsiasi:

```sql
SELECT id_prodotto, nome, categoria, prezzo
FROM v_catalogo
WHERE giacenza > 0 AND prezzo < 20
ORDER BY id_prodotto;
```

```text
+-------------+-------------------+-------------------+--------+
| id_prodotto | nome              | categoria         | prezzo |
+-------------+-------------------+-------------------+--------+
|           2 | Mouse wireless    | Informatica       |  19.90 |
|           6 | Romanzo giallo    | Libri             |  12.50 |
|          10 | Pallone da calcio | Sport             |  19.90 |
|          13 | Cavo USB-C        | Informatica       |   7.90 |
|          15 | Poster vintage    | (senza categoria) |   9.90 |
+-------------+-------------------+-------------------+--------+
5 rows in set (0.00 sec)
```

Comandi di gestione:

```sql
CREATE OR REPLACE VIEW v_catalogo AS ...;  -- ridefinisce la vista senza prima eliminarla
ALTER VIEW v_catalogo AS ...;              -- equivalente: sostituisce la definizione
SHOW CREATE VIEW v_catalogo;               -- mostra la SELECT salvata
DROP VIEW IF EXISTS v_catalogo;            -- elimina la vista (i dati delle tabelle restano intatti)
```

> **Best practice**
> Prefissa le viste (`v_`) per distinguerle dalle tabelle e scrivi sempre l'elenco delle colonne invece di `SELECT *`: con `*` una nuova colonna della tabella base può comparire (o non comparire) nella vista in modo imprevisto.

## 3. Viste e riservatezza

Una vista può mostrare solo alcune colonne e solo alcune righe. Combinata con i privilegi (guida [05](05-sicurezza-e-backup.md)) permette di dare accesso ai dati senza dare accesso alle tabelle.

```sql
CREATE VIEW v_clienti_pubblici AS
SELECT id_cliente, nome, cognome, citta   -- email e data_iscrizione restano nascoste
FROM clienti;

SELECT * FROM v_clienti_pubblici WHERE citta = 'Torino' ORDER BY id_cliente;
```

```text
+------------+--------+---------+--------+
| id_cliente | nome   | cognome | citta  |
+------------+--------+---------+--------+
|          1 | Anna   | Rossi   | Torino |
|          3 | Luca   | Verdi   | Torino |
|          8 | Davide | Conti   | Torino |
|         12 | Marco  | Rossi   | Torino |
+------------+--------+---------+--------+
4 rows in set (0.00 sec)
```

## 4. Viste su viste e riuso

Si può costruire una vista sopra un'altra. Partendo da `v_totale_ordini` (vedi l'[esempio 01](esempi/01-vista_riepilogo_ordini.md)) calcoliamo la spesa per cliente escludendo gli ordini annullati:

```sql
SELECT c.cognome, c.nome, ROUND(SUM(t.totale), 2) AS speso
FROM clienti c
JOIN v_totale_ordini t ON t.id_cliente = c.id_cliente
WHERE t.stato <> 'annullato'               -- l'ordine 6 (annullato) non conta
GROUP BY c.id_cliente, c.cognome, c.nome
ORDER BY speso DESC, c.id_cliente
LIMIT 3;
```

```text
+---------+-------+---------+
| cognome | nome  | speso   |
+---------+-------+---------+
| Ferrari | Paolo | 1045.70 |
| Rossi   | Anna  |  966.00 |
| Verdi   | Luca  |  230.50 |
+---------+-------+---------+
3 rows in set (0.00 sec)
```

Verifica a mano per Paolo Ferrari: ordine 8 = 799,00 + 59,90 + 49,90 = 908,80; ordine 15 = 129,00 + 7,90 = 136,90; totale 1045,70.

> **Tip & Trick**
> Una vista non è più veloce della query che contiene: il DBMS la "espande" (algoritmo `MERGE`) oppure ne materializza il risultato in una tabella temporanea (`TEMPTABLE`). Con viste annidate e aggregazioni controlla sempre il piano con `EXPLAIN` (guida [03](03-indici-ed-explain.md)).

## 5. Vista, sottoquery, CTE o tabella temporanea?

Esistono più modi per dare un nome a un risultato intermedio. La differenza principale è **per quanto tempo e per chi** il nome esiste.

| Strumento | Dura | Visibile a | Memorizza dati | Si usa per |
|---|---|---|---|---|
| Sottoquery in `FROM` (tabella derivata) | una query | solo quella query | no | calcoli usa-e-getta |
| CTE (`WITH ...`, MySQL 8 / MariaDB ≥ 10.2) | una query | solo quella query | no | query lunghe leggibili, ricorsione |
| **Vista** | permanente | tutte le sessioni autorizzate | no | logica condivisa, privacy |
| Tabella temporanea (`CREATE TEMPORARY TABLE`) | la sessione | solo la sessione | **sì** | risultati intermedi riusati più volte |
| Tabella di riepilogo + evento | permanente | tutti | **sì** | report pesanti (vista materializzata simulata) |

Esempio di vista con aggregazione, utile per un cruscotto: incasso per categoria, escludendo gli ordini annullati.

```sql
CREATE VIEW v_incasso_categorie AS
SELECT COALESCE(c.nome, '(senza categoria)') AS categoria,   -- il Poster non ha categoria
       SUM(d.quantita)                       AS pezzi,
       SUM(d.quantita * d.prezzo_unitario)   AS incasso
FROM dettaglio_ordini d
JOIN ordini o        ON o.id_ordine = d.id_ordine
JOIN prodotti p      ON p.id_prodotto = d.id_prodotto
LEFT JOIN categorie c ON c.id_categoria = p.id_categoria
WHERE o.stato <> 'annullato'                                 -- regola di business: una sola volta, qui
GROUP BY c.id_categoria, c.nome;

SELECT * FROM v_incasso_categorie ORDER BY incasso DESC;
```

```text
+-------------+-------+---------+
| categoria   | pezzi | incasso |
+-------------+-------+---------+
| Informatica |    19 | 2010.30 |
| Casa        |     5 |  332.70 |
| Libri       |    10 |  237.60 |
| Sport       |     4 |  217.80 |
+-------------+-------+---------+
4 rows in set (0.00 sec)
```

La categoria "Informatica" vale 19 pezzi: 2 notebook (ordini 1 e 8) + 4 mouse + 2 tastiere + 8 cavi USB-C + 3 cuffie = 19, perché le cuffie dell'ordine annullato (6) non sono contate. Nessun prodotto senza categoria compare, perché il Poster vintage non è mai stato ordinato. Ora ogni report usa `v_incasso_categorie` e la regola "gli annullati non contano" vive in un solo punto.

### Come il DBMS esegue una vista

Quando scrivi `SELECT ... FROM v_catalogo WHERE prezzo < 20`, MySQL/MariaDB sceglie tra due algoritmi (`CREATE ALGORITHM = MERGE | TEMPTABLE | UNDEFINED VIEW ...`):

| Algoritmo | Cosa fa | Conseguenza |
|---|---|---|
| `MERGE` | fonde la definizione della vista nella query esterna (come se avessi scritto la query completa) | gli indici delle tabelle base sono sfruttati; la vista è aggiornabile |
| `TEMPTABLE` | esegue la vista, salva il risultato in una tabella temporanea e poi la interroga | nessun indice sul risultato; vista **non** aggiornabile |

Con `UNDEFINED` (default) decide il server: usa `MERGE` quando possibile. Le viste con `GROUP BY`, `DISTINCT`, aggregazioni o `UNION` non possono essere fuse e usano `TEMPTABLE`. Per questo il filtro `WHERE totale > 200` applicato a `v_totale_ordini` viene valutato *dopo* il calcolo dei totali di tutti gli ordini.

> **Best practice**
> Dai alle viste nomi che descrivano il *contenuto di business* (`v_incasso_categorie`, non `v_report1`) e documenta in un commento la regola che incorporano. Mantieni le viste **semplici e a un solo livello**: catene di viste su viste su viste rendono impossibile capire cosa viene davvero eseguito.

> **Tip & Trick**
> Per elencare solo le viste del database corrente: `SHOW FULL TABLES WHERE Table_type = 'VIEW';`. Per ritrovare la definizione di una vista scritta da altri: `SHOW CREATE VIEW v_incasso_categorie\G`. Per sapere quali viste dipendono da una tabella (prima di modificarla) interroga `information_schema.VIEWS` cercando il nome della tabella nella colonna `VIEW_DEFINITION`.

> **Errori comuni**
> 1. Ricreare una vista già esistente con `CREATE VIEW`:
> ```sql
> CREATE VIEW v_catalogo AS SELECT id_prodotto, nome FROM prodotti;
> ```
> ```text
> ERROR 1050 (42S01): Table 'v_catalogo' already exists
> ```
> **Correzione**: `CREATE OR REPLACE VIEW v_catalogo AS ...` oppure `DROP VIEW IF EXISTS` prima.
> 2. Modificare o eliminare una tabella base senza controllare le viste: dopo `DROP TABLE categorie;` la query `SELECT * FROM v_catalogo;` fallisce con
> ```text
> ERROR 1356 (HY000): View 'negozio.v_catalogo' references invalid table(s) or column(s) or function(s) or definer/invoker of view lack rights to use them
> ```
> **Correzione**: ripristina la tabella/colonna oppure ridefinisci la vista (`CHECK TABLE v_catalogo` segnala le viste rotte). Nota che MySQL consente il `DROP` della tabella anche se esistono viste che la usano: nessuna dipendenza è bloccata.

### Chi esegue la vista: `SQL SECURITY`

Una vista ha un **definer** (chi l'ha creata). Con `SQL SECURITY DEFINER` (default) la query sottostante viene eseguita con i privilegi del definer, e questo permette di dare a un utente il `SELECT` sulla vista senza dargli accesso alle tabelle. Con `SQL SECURITY INVOKER` si usano invece i privilegi di chi interroga. Questa differenza è la base dell'uso delle viste come strumento di sicurezza (vedi [guida 05](05-sicurezza-e-backup.md)).

> **Best practice**
> Scegli `SQL SECURITY DEFINER` quando la vista serve a *esporre* un sottoinsieme di dati a utenti che non possono leggere le tabelle, e assicurati che il definer abbia **solo** i privilegi necessari: un definer con `ALL PRIVILEGES` trasforma ogni vista in una potenziale scorciatoia verso tutti i dati.

## 6. Viste aggiornabili e `WITH CHECK OPTION`

Una vista basata su **una sola tabella**, senza `GROUP BY`, `DISTINCT`, funzioni di aggregazione, `UNION` o sottoquery in `SELECT`, è **aggiornabile**: `INSERT`, `UPDATE` e `DELETE` sulla vista agiscono sulla tabella base.

Il problema: tramite la vista si può inserire una riga che poi la vista stessa *non vede più*. `WITH CHECK OPTION` lo impedisce.

```sql
CREATE VIEW v_prodotti_economici AS
SELECT id_prodotto, nome, prezzo
FROM prodotti
WHERE prezzo < 20
WITH CHECK OPTION;                          -- ogni scrittura deve rispettare il WHERE

INSERT INTO v_prodotti_economici (nome, prezzo) VALUES ('Penna', 1.50);  -- ok
INSERT INTO v_prodotti_economici (nome, prezzo) VALUES ('Tablet', 250.00);
```

```text
Query OK, 1 row affected (0.00 sec)

ERROR 1369 (HY000): CHECK OPTION failed 'negozio.v_prodotti_economici'
```

> **Errori comuni**
> Aggiornare una vista con aggregazioni:
> ```sql
> UPDATE v_totale_ordini SET totale = 0 WHERE id_ordine = 1;
> ```
> ```text
> ERROR 1288 (HY000): The target table v_totale_ordini of the UPDATE is not updatable
> ```
> **Correzione**: modifica la tabella base (`dettaglio_ordini`); un totale calcolato non si "scrive".
> Un secondo errore tipico: inserire tramite una vista che omette colonne `NOT NULL` senza default (`ERROR 1364 (HY000): Field 'nome' doesn't have a default value`).

## 7. Viste e viste materializzate

| | Vista | Vista materializzata |
|---|---|---|
| Dati memorizzati | no, ricalcolati a ogni uso | sì, copia del risultato |
| Aggiornamento | sempre attuale | va rinfrescata |
| MySQL/MariaDB | **sì** | **non supportata** |

> **Differenze tra DBMS**
> PostgreSQL offre `CREATE MATERIALIZED VIEW` + `REFRESH MATERIALIZED VIEW`; Oracle ha costrutti analoghi. In MySQL/MariaDB si simula con una tabella di riepilogo aggiornata da un evento (guida [04](04-programmabilita-routine-trigger-eventi.md)). SQLite supporta le viste normali ma non quelle aggiornabili senza trigger `INSTEAD OF`.

---
⬅️ [README del capitolo](README.md) · ➡️ [02 – Le transazioni](02-transazioni.md)
