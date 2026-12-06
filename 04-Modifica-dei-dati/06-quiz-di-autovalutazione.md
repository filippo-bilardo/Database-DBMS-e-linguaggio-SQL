# Quiz di autovalutazione – Capitolo 4

Dieci domande a scelta multipla (A–D), una sola risposta corretta. Le domande 2, 6, 9 e 10 fanno riferimento al database **Negozio online** appena caricato (`database-esempio/`). Le soluzioni sono in fondo alla pagina: prova a rispondere prima di leggerle.

---

**1.** Quale delle seguenti istruzioni appartiene al DML (*Data Manipulation Language*)?

- A. `CREATE TABLE clienti (...)`
- B. `TRUNCATE TABLE clienti`
- C. `UPDATE clienti SET citta = 'Roma' WHERE id_cliente = 4`
- D. `DROP TABLE clienti`

**2.** Sul Negozio online si esegue (senza safe-updates):

```sql
UPDATE prodotti SET prezzo = prezzo * 1.1;
```

Che cosa succede?

- A. Il prezzo di tutti i 15 prodotti viene aumentato del 10%
- B. Viene aumentato solo il prezzo dei prodotti con giacenza maggiore di 0
- C. L'istruzione è rifiutata perché manca la `WHERE`
- D. Viene aumentato il prezzo solo del primo prodotto

**3.** La tabella `categorie` contiene 5 righe (id da 1 a 5). Si esegue:

```sql
INSERT INTO categorie (nome) VALUES ('Auto'), ('Moto'), ('Libri usati');
SELECT LAST_INSERT_ID();
```

Qual è il risultato della `SELECT`?

- A. 8
- B. 7
- C. `NULL`
- D. 6

**4.** Quale affermazione su `DELETE FROM t;` e `TRUNCATE TABLE t;` in MariaDB/MySQL (InnoDB) è corretta?

- A. Entrambe possono essere annullate con `ROLLBACK` dentro una transazione
- B. `TRUNCATE` azzera il contatore `AUTO_INCREMENT` e non può essere annullata con `ROLLBACK`
- C. `DELETE` senza `WHERE` elimina anche la struttura della tabella
- D. `TRUNCATE` accetta una clausola `WHERE` per scegliere le righe

**5.** In quale caso si ottiene l'errore **1452** (*Cannot add or update a child row*)?

- A. Si inserisce un cliente con un'email già presente
- B. Si cancella una categoria che ha prodotti
- C. Si inserisce un ordine con `id_cliente = 999`, che non esiste in `clienti`
- D. Si inserisce un cliente con `nome` uguale a `NULL`

**6.** Si esegue sul Negozio appena caricato:

```sql
DELETE FROM clienti WHERE id_cliente = 1;
```

La cliente 1 (Anna Rossi) ha ordini e `ordini.id_cliente` ha la FK senza azioni `ON DELETE`. Risultato?

- A. Errore 1451: non si può cancellare una riga padre referenziata
- B. Viene cancellata la cliente e restano gli ordini senza proprietario
- C. Vengono cancellati la cliente e tutti i suoi ordini
- D. Errore 1062: valore duplicato

**7.** Con `INSERT ... ON DUPLICATE KEY UPDATE`, MariaDB/MySQL riporta `2 rows affected`. Che cosa significa?

- A. Sono state inserite due righe nuove
- B. Sono state cancellate due righe
- C. L'istruzione ha prodotto due errori
- D. Una riga esistente in conflitto è stata aggiornata (con valori diversi dai precedenti)

**8.** Che cosa fa `REPLACE INTO categorie (id_categoria, nome) VALUES (1, 'Informatica e tecnologia');` sul Negozio?

- A. Aggiorna soltanto la colonna `nome`, senza toccare nient'altro
- B. Cancella la riga con id 1 e la reinserisce; per `ON DELETE SET NULL` i prodotti collegati perdono la categoria
- C. Non fa nulla perché la riga esiste già
- D. Fallisce sempre con errore 1062

**9.** Sul Negozio appena caricato (10 recensioni, di cui 4 con `commento` NULL) si esegue:

```sql
DELETE FROM recensioni WHERE commento IS NULL;
SELECT COUNT(*) FROM recensioni;
```

Che cosa restituisce la `SELECT`?

- A. 4
- B. 10
- C. 6
- D. 0

**10.** Sul Negozio appena caricato (15 ordini, di cui 1 `annullato`):

```sql
START TRANSACTION;
DELETE FROM ordini WHERE stato = 'annullato';
ROLLBACK;
SELECT COUNT(*) FROM ordini;
```

Quanto vale il risultato?

- A. 15
- B. 14
- C. 0
- D. Errore: `DELETE` non è ammesso in una transazione

---

## Soluzioni

**1 – C.** `UPDATE clienti SET citta = 'Roma' WHERE id_cliente = 4` modifica i *dati*: è DML. `CREATE`, `DROP` e `TRUNCATE` (A, D, B) sono DDL: agiscono sulla struttura o ricreano la tabella.

**2 – A.** Senza `WHERE` l'`UPDATE` coinvolge tutte le righe: tutti i 15 prezzi aumentano del 10%. B e D non corrispondono a nessuna condizione scritta; C sarebbe vera solo con `--safe-updates` attivo (errore 1175), che l'enunciato esclude.

**3 – D.** Dopo un `INSERT` multi-riga `LAST_INSERT_ID()` restituisce l'id della **prima** riga inserita: 6 (le tre nuove righe hanno id 6, 7, 8). A e B sono gli id delle righe successive, C sarebbe il caso di nessun `AUTO_INCREMENT` generato.

**4 – B.** `TRUNCATE` è DDL: azzera `AUTO_INCREMENT` e provoca un commit implicito, quindi non è annullabile. A è falsa (solo `DELETE` lo è); C è falsa (`DELETE` lascia la tabella, vuota); D è falsa (`TRUNCATE` non ha `WHERE`).

**5 – C.** Errore 1452: una riga *figlia* (l'ordine) punta a un padre inesistente. A produce 1062 (UNIQUE), B produce 1451 (padre con figli, se la FK è RESTRICT), D produce 1048 (NOT NULL).

**6 – A.** `ordini.id_cliente` usa l'azione predefinita `RESTRICT`: la cancellazione del padre è rifiutata con errore 1451. B descriverebbe un database privo di FK; C richiederebbe `ON DELETE CASCADE`; D riguarda i valori duplicati, non le cancellazioni.

**7 – D.** Con `ON DUPLICATE KEY UPDATE` il conteggio è 1 per riga inserita, **2** per riga esistente aggiornata, 0 per riga esistente invariata. Non indica due inserimenti (A), cancellazioni (B) o errori (C).

**8 – B.** `REPLACE` = `DELETE` + `INSERT`. Cancellando la categoria 1 scatta `ON DELETE SET NULL` su `prodotti.id_categoria`. A descrive `UPDATE`/`ON DUPLICATE KEY UPDATE`; C e D sono sbagliate: `REPLACE` proprio per i duplicati serve e non genera 1062.

**9 – C.** Le 4 recensioni con commento NULL (id 2, 5, 8, 9) vengono cancellate: 10 − 4 = **6**. A è il numero di righe cancellate, B il valore iniziale, D si avrebbe con `DELETE` senza `WHERE`.

**10 – A.** `ROLLBACK` annulla il `DELETE` (e la cancellazione a cascata del dettaglio): gli ordini restano **15**. B sarebbe il risultato con `COMMIT`; C e D sono errate perché `DELETE` è ammesso e transazionale.
