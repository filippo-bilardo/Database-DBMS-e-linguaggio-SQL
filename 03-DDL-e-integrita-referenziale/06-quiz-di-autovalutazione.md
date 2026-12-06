# 06 – Quiz di autovalutazione

Dieci domande a scelta multipla (una sola risposta corretta). Per le domande su codice si fa riferimento al database [Negozio online](05-schema-negozio-passo-passo.md) appena creato (e ricreato prima di ogni domanda). Le soluzioni sono in fondo.

---

**Domanda 1.** Quale tipo di dato è più adatto per la colonna `prezzo` di un prodotto?

- A) `FLOAT`
- B) `INT`
- C) `DECIMAL(8,2)`
- D) `VARCHAR(8)`

**Domanda 2.** Quale affermazione su `TRUNCATE TABLE` e `DROP TABLE` è corretta?

- A) `TRUNCATE` elimina tutte le righe mantenendo la struttura e azzera il contatore `AUTO_INCREMENT`
- B) `TRUNCATE` può essere annullato con `ROLLBACK` come `DELETE`
- C) `DROP TABLE` elimina le righe ma mantiene la struttura della tabella
- D) `TRUNCATE` accetta una clausola `WHERE` per scegliere le righe

**Domanda 3.** Quale situazione provoca `ERROR 1452 (23000): Cannot add or update a child row: a foreign key constraint fails`?

- A) Inserire una seconda riga con la stessa email di un cliente
- B) Inserire un prodotto con prezzo negativo
- C) Eliminare un cliente che ha già effettuato ordini
- D) Inserire un ordine con `id_cliente = 999`, che non esiste in `clienti`

**Domanda 4.** Si esegue:

```sql
DELETE FROM clienti WHERE id_cliente = 3;
```

Nella tabella `ordini` la FK verso `clienti` è dichiarata senza `ON DELETE`. Luca Verdi ha 2 ordini. Cosa accade?

- A) Il cliente e i suoi 2 ordini vengono eliminati
- B) Errore 1451: la riga padre è ancora referenziata e l'operazione viene rifiutata
- C) Il cliente viene eliminato e `ordini.id_cliente` diventa `NULL`
- D) Errore 1452: la riga figlia non è valida

**Domanda 5.** Dopo il popolamento, si esegue:

```sql
DELETE FROM categorie WHERE id_categoria = 4;
SELECT COUNT(*) FROM prodotti WHERE id_categoria IS NULL;
```

(la FK ha `ON DELETE SET NULL`). Cosa restituisce la `SELECT`?

- A) 4
- B) 1
- C) 0
- D) 3

**Domanda 6.** Dopo il popolamento, si esegue:

```sql
DELETE FROM ordini WHERE id_ordine = 1;
SELECT COUNT(*) FROM dettaglio_ordini;
```

Considerando `dettaglio_ordini.id_ordine ... ON DELETE CASCADE` e le 27 righe iniziali, qual è il risultato?

- A) 27
- B) 26
- C) 25
- D) Un errore di integrità referenziale

**Domanda 7.** Qual è la differenza corretta tra `PRIMARY KEY` e `UNIQUE`?

- A) `UNIQUE` non ammette mai valori `NULL`
- B) Una tabella può avere più chiavi primarie ma una sola `UNIQUE`
- C) La chiave primaria ammette valori `NULL`, `UNIQUE` no
- D) Una tabella ha una sola chiave primaria (non nulla) e può avere più vincoli `UNIQUE`

**Domanda 8.** Per poter usare `ON DELETE SET NULL` su una chiave esterna, la colonna figlia deve:

- A) essere dichiarata `NOT NULL`
- B) ammettere valori `NULL`
- C) appartenere a una tabella MyISAM
- D) essere anche chiave primaria

**Domanda 9.** Quale ordine di creazione delle tabelle del Negozio funziona senza errori sulle chiavi esterne?

- A) `categorie`, `clienti`, `prodotti`, `ordini`, `dettaglio_ordini`, `recensioni`
- B) `dettaglio_ordini`, `ordini`, `prodotti`, `clienti`, `categorie`, `recensioni`
- C) `ordini`, `clienti`, `prodotti`, `categorie`, `recensioni`, `dettaglio_ordini`
- D) Ordine alfabetico: `categorie`, `clienti`, `dettaglio_ordini`, `ordini`, `prodotti`, `recensioni`

**Domanda 10.** Quale errore produce questa istruzione (MySQL 8)?

```sql
INSERT INTO recensioni (id_prodotto, id_cliente, voto, commento) VALUES (1, 1, 7, 'Ottimo');
```

- A) `ERROR 1452` (chiave esterna violata)
- B) `ERROR 1062` (voce duplicata)
- C) `ERROR 3819`: Check constraint violated (su MariaDB `ERROR 4025`)
- D) `ERROR 1215`: Cannot add foreign key constraint

---

## Soluzioni

| 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|----|
| C | A | D | B | A | C | D | B | A | C |

**1 – C) `DECIMAL(8,2)`.** È un tipo a precisione esatta, adatto al denaro. `FLOAT` è approssimato (errori di arrotondamento); `INT` perde i centesimi; `VARCHAR` non permette calcoli né controlli numerici.

**2 – A) `TRUNCATE` elimina tutte le righe mantenendo la struttura e azzera il contatore `AUTO_INCREMENT`.** B è falsa: `TRUNCATE` è DDL e fa commit implicito. C descrive `TRUNCATE`, non `DROP`, che elimina anche la struttura. D è falsa: `TRUNCATE` non ha `WHERE` (serve `DELETE`).

**3 – D) Inserire un ordine con `id_cliente = 999`.** Si scrive una riga *figlia* con riferimento inesistente. A produce 1062 (duplicato `UNIQUE`), B produce 3819/4025 (`CHECK`), C produce 1451 (padre ancora referenziato).

**4 – B) Errore 1451.** Senza azione, vale `RESTRICT`: il padre referenziato non si elimina. A richiederebbe `ON DELETE CASCADE`; C `ON DELETE SET NULL` (e la colonna è comunque `NOT NULL`); D è il codice per l'operazione inversa, cioè scrivere un figlio orfano.

**5 – A) 4.** Il prodotto "Poster vintage" era già senza categoria; i tre prodotti sportivi (10, 11, 12) lo diventano: 1 + 3 = 4. B ignora l'effetto dell'azione `SET NULL`, C la ignora del tutto, D conta solo i prodotti modificati dimenticando il Poster.

**6 – C) 25.** L'ordine 1 ha 2 righe di dettaglio (prodotti 1 e 2), eliminate a cascata: 27 − 2 = 25. A ignora la cascata; B ne conta una sola; D è sbagliata perché la cascata è proprio la dichiarazione che evita l'errore.

**7 – D) Una tabella ha una sola chiave primaria (non nulla) e può avere più vincoli `UNIQUE`.** A è falsa: `UNIQUE` ammette `NULL`. B inverte i ruoli. C è falsa: la chiave primaria non ammette mai `NULL`.

**8 – B) ammettere valori `NULL`.** `SET NULL` deve poter scrivere `NULL`; con `NOT NULL` la definizione è rifiutata. Il motore dev'essere InnoDB (non MyISAM, che ignora le FK) e la colonna non è obbligatoriamente chiave primaria (una PK non può essere `NULL`).

**9 – A) `categorie`, `clienti`, `prodotti`, `ordini`, `dettaglio_ordini`, `recensioni`.** Ogni padre precede i figli. B e C creano figli prima dei padri (MariaDB `ERROR 1005 ... errno: 150`, MySQL `ERROR 1824`); D mette `dettaglio_ordini` prima di `ordini` e `prodotti`, che referenzia.

**10 – C) Errore 3819.** `voto = 7` viola `CHECK (voto BETWEEN 1 AND 5)`; le FK sono rispettate (prodotto 1 e cliente 1 esistono), quindi non c'è 1452; nessun vincolo `UNIQUE` è coinvolto (1062); 1215 è un errore di definizione della FK, che compare solo in fase di `CREATE`/`ALTER`.

---

⬅️ [05 – Schema Negozio](05-schema-negozio-passo-passo.md) · 🏠 [README del capitolo](README.md)
