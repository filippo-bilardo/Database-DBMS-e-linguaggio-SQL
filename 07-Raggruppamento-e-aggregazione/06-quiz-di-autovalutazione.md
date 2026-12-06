# 06 – Quiz di autovalutazione

Dieci domande a scelta multipla (una sola risposta corretta). Per le domande sul codice fai riferimento al database Negozio descritto nella [guida 01](01-il-database-negozio-base-dei-report.md). Le soluzioni sono in fondo alla pagina: prova a rispondere prima di leggerle.

---

**1.** Nella tabella `clienti` (12 righe) due clienti hanno `citta` uguale a `NULL`. Che cosa restituisce `SELECT COUNT(citta) FROM clienti;`?

- A) 12, perché `COUNT` conta sempre tutte le righe
- B) 2, perché conta i valori `NULL`
- C) 10, perché `COUNT(colonna)` ignora i valori `NULL`
- D) 4, perché conta le città diverse

**2.** Qual è la differenza corretta tra `WHERE` e `HAVING`?

- A) `WHERE` filtra le righe prima del raggruppamento, `HAVING` filtra i gruppi dopo il calcolo delle aggregate
- B) `WHERE` filtra i gruppi, `HAVING` le singole righe
- C) Sono equivalenti; `HAVING` è solo il nome usato con `GROUP BY`
- D) `HAVING` si può usare solo senza `GROUP BY`

**3.** Che cosa restituisce `SELECT COUNT(DISTINCT id_cliente) FROM ordini;`?

- A) 15, il numero di ordini
- B) 12, il numero di clienti
- C) 1, perché c'è un solo gruppo
- D) 9, il numero di clienti che hanno almeno un ordine

**4.** Con `ONLY_FULL_GROUP_BY` attivo, la query `SELECT citta, cognome, COUNT(*) FROM clienti GROUP BY citta;` produce l'errore 1055. Perché?

- A) Perché `COUNT(*)` non si può usare con `GROUP BY`
- B) Perché `cognome` non è nel `GROUP BY` né dentro una funzione di aggregazione, quindi il suo valore per il gruppo è indeterminato
- C) Perché `citta` contiene dei `NULL`
- D) Perché manca la clausola `ORDER BY`

**5.** Una colonna numerica contiene i valori `10`, `NULL`, `20`. Quanto vale `AVG(colonna)`?

- A) 10, perché il `NULL` conta come 0 e la media è 30/3
- B) `NULL`, perché la presenza di un `NULL` annulla la media
- C) 15, perché il `NULL` viene ignorato e la media è 30/2
- D) 20, perché si considera il valore massimo

**6.** Che cosa restituisce questa query?

```sql
SELECT stato, COUNT(*) AS n
FROM ordini
GROUP BY stato
HAVING COUNT(*) > 3;
```

- A) Quattro righe, una per ogni stato, con il numero di ordini
- B) Nessuna riga, perché `HAVING` richiede `WHERE`
- C) Una riga per `consegnato` e una per `spedito`
- D) Una sola riga: `consegnato` con `n` = 8

**7.** Che cosa indicano, in un risultato con `GROUP BY categoria, prodotto WITH ROLLUP`, le righe in cui `prodotto` è `NULL` e `categoria` ha un valore?

- A) Il subtotale della categoria
- B) Prodotti privi di nome
- C) Un errore dovuto a dati mancanti
- D) Il totale generale

**8.** Date quattro righe ordinate per voto decrescente (5, 4, 4, 3), quali valori restituisce `RANK() OVER (ORDER BY voto DESC)`?

- A) 1, 2, 3, 4
- B) 1, 2, 2, 4
- C) 1, 2, 2, 3
- D) 1, 1, 2, 3

**9.** Quale affermazione su `GROUP_CONCAT` e sulle funzioni equivalenti è corretta?

- A) In PostgreSQL si usa `GROUP_CONCAT(col SEPARATOR ',')`, identico a MariaDB
- B) In SQLite `group_concat` accetta `ORDER BY` e `SEPARATOR` come in MariaDB
- C) `GROUP_CONCAT` include i valori `NULL` come testo «NULL»
- D) In PostgreSQL l'equivalente è `STRING_AGG(col, ', ' ORDER BY col)`

**10.** Quante righe restituisce la query seguente e che cosa vale `n` in ciascuna?

```sql
SELECT id_prodotto, COUNT(*) OVER () AS n
FROM prodotti
WHERE id_categoria = 2;
```

- A) Una riga con `n` = 3
- B) Tre righe, con `n` = 1, 2, 3
- C) Tre righe, ognuna con `n` = 3
- D) Quindici righe, con `n` = 3

---

## Soluzioni

**1 – C.** *10, perché `COUNT(colonna)` ignora i valori `NULL`.* A è sbagliata: il conteggio di tutte le righe è `COUNT(*)`. B: i `NULL` non vengono contati, è il contrario. D descriverebbe `COUNT(DISTINCT citta)`.

**2 – A.** *`WHERE` filtra le righe prima del raggruppamento, `HAVING` filtra i gruppi dopo il calcolo delle aggregate.* B inverte i ruoli; C è falsa perché solo `HAVING` accetta aggregate; D è falsa perché `HAVING` si usa tipicamente proprio con `GROUP BY`.

**3 – D.** *9, il numero di clienti che hanno almeno un ordine.* Gli ordini sono 15 (A), ma alcuni clienti ne hanno più di uno; i clienti sono 12 (B), tre dei quali non hanno ordinato; C sarebbe vera solo senza `DISTINCT` su un unico gruppo, e comunque il valore sarebbe diverso.

**4 – B.** *Perché `cognome` non è nel `GROUP BY` né dentro una funzione di aggregazione, quindi il suo valore per il gruppo è indeterminato.* A: `COUNT(*)` è perfettamente ammesso; C: i `NULL` formano semplicemente un gruppo; D: `ORDER BY` è facoltativo.

**5 – C.** *15, perché il `NULL` viene ignorato e la media è 30/2.* A tratta il `NULL` come 0, ma le aggregate lo escludono (servirebbe `AVG(COALESCE(col,0))`); B è falsa perché il `NULL` non contagia l'aggregata; D non ha senso.

**6 – D.** *Una sola riga: `consegnato` con `n` = 8.* Gli stati hanno 8, 3, 3 e 1 ordini: solo `consegnato` supera 3. A ignora l'`HAVING`; B è falsa, `HAVING` non richiede `WHERE`; C è sbagliata perché `spedito` ha solo 3 ordini (e `3 > 3` è falso).

**7 – A.** *Il subtotale della categoria.* B e C interpretano il `NULL` come dato mancante, mentre qui è generato da `ROLLUP`; D descrive la riga con *entrambe* le colonne `NULL`.

**8 – B.** *1, 2, 2, 4.* `RANK` assegna la stessa posizione ai pari merito e poi salta. A è `ROW_NUMBER`; C è `DENSE_RANK`; D non corrisponde a nessuna delle tre funzioni.

**9 – D.** *In PostgreSQL l'equivalente è `STRING_AGG(col, ', ' ORDER BY col)`.* A è falsa: `GROUP_CONCAT` esiste in MariaDB/MySQL (e in SQLite come `group_concat`), non in PostgreSQL; B è falsa perché SQLite usa solo `group_concat(col, sep)` senza `ORDER BY` interno; C è falsa perché i `NULL` vengono saltati.

**10 – C.** *Tre righe, ognuna con `n` = 3.* Il `WHERE` seleziona i 3 prodotti della categoria 2 (non 15, quindi D è errata); `COUNT(*) OVER ()` non collassa le righe e ripete il conteggio dell'intera finestra su ciascuna. A descriverebbe un `GROUP BY`; B un numero progressivo (`ROW_NUMBER`).

---
Precedente: [05 – Funzioni finestra](05-funzioni-finestra.md) · Torna al [README del capitolo](README.md)
