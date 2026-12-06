# 07 – Quiz di autovalutazione

Rispondi alle 10 domande, poi controlla le soluzioni in fondo. Ogni domanda ha **una sola** risposta corretta. Le query fanno riferimento al database `negozio` nello stato originale (15 ordini, 12 clienti).

---

**1. Quale proprietà ACID garantisce che le due istruzioni di una vendita (inserimento della riga d'ordine e scarico del magazzino) vengano applicate entrambe oppure nessuna?**

- A) Consistenza
- B) Isolamento
- C) Atomicità
- D) Durabilità

---

**2. Che cosa restituisce l'ultima query?**

```sql
START TRANSACTION;
DELETE FROM ordini WHERE id_ordine = 6;
ROLLBACK;
SELECT COUNT(*) FROM ordini;
```

- A) 15
- B) 14
- C) 0
- D) Errore: manca il `COMMIT`

---

**3. Qual è il livello di isolamento predefinito di InnoDB?**

- A) `READ UNCOMMITTED`
- B) `READ COMMITTED`
- C) `SERIALIZABLE`
- D) `REPEATABLE READ`

---

**4. Su `ordini` esiste un indice su `data_ordine`. Quale condizione permette di utilizzarlo in modo efficiente?**

- A) `WHERE MONTH(data_ordine) = 5`
- B) `WHERE data_ordine >= '2024-05-01' AND data_ordine < '2024-06-01'`
- C) `WHERE data_ordine + 0 = 20240502`
- D) `WHERE CAST(data_ordine AS CHAR) LIKE '%05%'`

---

**5. È definito `CREATE INDEX idx_cs ON ordini (id_cliente, stato);`. Quale query NON può sfruttarlo?**

- A) `WHERE id_cliente = 1`
- B) `WHERE id_cliente = 1 AND stato = 'consegnato'`
- C) `WHERE stato = 'spedito'`
- D) `WHERE id_cliente = 4 AND stato <> 'annullato'`

---

**6. `EXPLAIN SELECT * FROM ordini WHERE stato = 'spedito';` mostra `type = ALL`, `key = NULL`, `rows = 15`. Che cosa significa?**

- A) Il DBMS legge tutte le 15 righe della tabella (scansione completa) e le filtra
- B) Il DBMS usa la chiave primaria e legge 15 righe
- C) Il DBMS ha trovato una sola riga tramite un indice univoco
- D) La query è errata e non verrà eseguita

---

**7. Data la vista, che cosa accade eseguendo l'`INSERT`?**

```sql
CREATE VIEW v_prodotti_economici AS
SELECT id_prodotto, nome, prezzo FROM prodotti
WHERE prezzo < 20
WITH CHECK OPTION;

INSERT INTO v_prodotti_economici (nome, prezzo) VALUES ('Tablet', 250.00);
```

- A) La riga viene inserita in `prodotti` ma non è visibile nella vista
- B) La riga viene inserita e anche visibile nella vista
- C) La riga viene inserita e il prezzo ridotto automaticamente a 19.99
- D) L'inserimento è rifiutato con `ERROR 1369 (HY000): CHECK OPTION failed`

---

**8. Qual è la difesa principale contro la SQL injection?**

- A) Cifrare la connessione con TLS
- B) Usare prepared statement (query parametriche), senza concatenare l'input nel testo SQL
- C) Usare sempre un utente con privilegi `ALL` così da evitare errori
- D) Convertire l'input in maiuscolo prima di inviarlo al database

---

**9. L'utente `app` possiede solo `GRANT SELECT ON negozio.prodotti TO 'app'@'localhost';`. Che cosa succede se esegue `SELECT email FROM clienti;`?**

- A) Restituisce le 12 email, perché `SELECT` è concesso
- B) Restituisce un insieme vuoto
- C) `ERROR 1142 (42000): SELECT command denied to user 'app'@'localhost' for table 'clienti'`
- D) Restituisce solo le email dei clienti che hanno ordinato prodotti

---

**10. Nella tabella `prodotti_extra` il documento del Mouse (`id_prodotto = 2`) è `{"colore": "nero", "wireless": true, "tag": ["ufficio"]}`. Che cosa restituisce `SELECT JSON_EXTRACT(attributi, '$.ram_gb') FROM prodotti_extra WHERE id_prodotto = 2;`?**

- A) Un errore: percorso JSON inesistente
- B) `0`
- C) Una stringa vuota
- D) `NULL`

---

## Soluzioni

**1 – C) Atomicità.** Atomicità = "tutto o niente". *A* è sbagliata: la consistenza garantisce il rispetto dei vincoli, non l'indivisibilità. *B*: l'isolamento riguarda la visibilità tra transazioni concorrenti. *D*: la durabilità riguarda la persistenza dopo il `COMMIT`.

**2 – A) 15.** Il `ROLLBACK` annulla la `DELETE`, quindi gli ordini restano 15. *B* sarebbe vero con `COMMIT`. *C* non ha senso (la tabella non viene svuotata). *D*: `ROLLBACK` chiude correttamente la transazione, non serve `COMMIT`.

**3 – D) `REPEATABLE READ`.** È il default di InnoDB (a differenza di PostgreSQL, che usa `READ COMMITTED`, opzione *B*). *A* è il livello più debole e *C* il più rigoroso: nessuno dei due è predefinito.

**4 – B) Intervallo diretto sulla colonna.** La colonna compare "nuda" e il confronto è un intervallo (`range`) sfruttabile dal B-tree. *A*, *C* e *D* applicano funzioni/operazioni alla colonna e rendono la condizione non *sargable* (scansione completa).

**5 – C) `WHERE stato = 'spedito'`.** Manca la colonna più a sinistra (`id_cliente`): regola del prefisso. *A* usa il prefisso, *B* entrambe le colonne, *D* usa `id_cliente` in uguaglianza (la condizione `<>` su `stato` viene poi verificata sulle righe trovate).

**6 – A) Scansione completa.** `type = ALL` e `key = NULL` indicano *full table scan*; `rows` è la stima delle righe lette. *B* e *C* implicherebbero `key` valorizzata (`PRIMARY`) e tipi `index`/`const`; *D*: `EXPLAIN` non esegue la query ed è valido.

**7 – D) Rifiuto con ERROR 1369.** `WITH CHECK OPTION` impedisce scritture che violano il `WHERE` della vista (250 non è < 20). *A* sarebbe il comportamento senza `CHECK OPTION`; *B* è impossibile perché 250 non soddisfa `prezzo < 20`; *C*: il DBMS non modifica i valori.

**8 – B) Prepared statement.** Separando codice e dati, l'input non può cambiare la struttura della query. *A* protegge il traffico in rete, non l'iniezione; *C* peggiora il danno (viola il minimo privilegio); *D* non neutralizza apici e operatori.

**9 – C) Errore 1142.** Il privilegio è limitato alla tabella `prodotti`: nessun accesso a `clienti` (minimo privilegio). *A*, *B* e *D* presuppongono un accesso che non è stato concesso: un permesso mancante genera un errore, non un risultato parziale.

**10 – D) `NULL`.** Un percorso JSON valido ma assente nel documento produce `NULL`. *A*: l'errore si ha solo per percorsi sintatticamente invalidi. *B* e *C* sono valori che il DBMS non inventa.

---
⬅️ [06 – NoSQL e JSON](06-nosql-e-json.md) · ⬆️ [README del capitolo](README.md)
