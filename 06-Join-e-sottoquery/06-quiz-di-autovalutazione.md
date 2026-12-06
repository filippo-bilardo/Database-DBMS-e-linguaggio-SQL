# 06 – Quiz di autovalutazione

Scegli **una sola** risposta per ogni domanda. Le query si riferiscono al database Negozio. Soluzioni in fondo.

**1.** Quante righe restituisce `SELECT * FROM categorie CROSS JOIN prodotti;` (5 categorie, 15 prodotti)?

- A) 15
- B) 20
- C) 75
- D) 5

**2.** Quante righe restituisce `SELECT * FROM prodotti p INNER JOIN categorie c ON c.id_categoria = p.id_categoria;`?

- A) 14
- B) 15
- C) 5
- D) 16

**3.** Cosa restituisce questa query?
```sql
SELECT c.nome FROM clienti c
LEFT JOIN ordini o ON o.id_cliente = c.id_cliente
WHERE o.id_ordine IS NULL;
```

- A) I clienti che hanno più di un ordine
- B) Tutti i clienti, con `NULL` dove manca l'ordine
- C) Gli ordini senza cliente
- D) I clienti che non hanno mai fatto ordini (Chiara, Anna, Marco)

**4.** Come si ottiene in MySQL/MariaDB l'equivalente di una `FULL OUTER JOIN`?

- A) `FULL JOIN` con la parola chiave `OUTER`
- B) `LEFT JOIN` e `RIGHT JOIN` combinate con `UNION`
- C) `CROSS JOIN` seguita da `WHERE`
- D) `INNER JOIN` con `UNION ALL`

**5.** Cosa restituisce?
```sql
SELECT nome FROM categorie
WHERE id_categoria NOT IN (SELECT id_categoria FROM prodotti);
```

- A) La categoria "Giochi"
- B) Tutte le categorie
- C) Nessuna riga, perché `prodotti.id_categoria` contiene un `NULL`
- D) Un errore di sintassi

**6.** Cosa succede con `SELECT nome FROM prodotti WHERE prezzo = (SELECT prezzo FROM prodotti WHERE id_categoria = 4);`?

- A) Errore 1242: `Subquery returns more than 1 row`
- B) Restituisce i prodotti Sport
- C) Restituisce il prodotto più economico
- D) Restituisce una riga con `NULL`

**7.** Quale affermazione su `EXISTS` è corretta?

- A) Restituisce le righe della sottoquery
- B) Funziona solo con sottoquery scalari
- C) Richiede sempre `SELECT *` nella sottoquery
- D) È vero se la sottoquery restituisce almeno una riga e non è influenzato dai `NULL` come `NOT IN`

**8.** Quante righe restituisce?
```sql
SELECT citta FROM clienti WHERE id_cliente <= 4
UNION ALL
SELECT citta FROM clienti WHERE id_cliente BETWEEN 3 AND 6;
```

- A) 4
- B) 8
- C) 6
- D) 3

**9.** Quale affermazione sulle CTE è corretta?

- A) Sono tabelle permanenti salvate nel database
- B) Possono essere usate solo con `UNION`
- C) Sono sottoquery con nome, definite con `WITH` e valide solo per la query che segue
- D) Sono più veloci di qualunque sottoquery

**10.** Cosa restituisce questa self join?
```sql
SELECT a.id_cliente, b.id_cliente
FROM clienti a JOIN clienti b
  ON a.nome = b.nome AND a.id_cliente < b.id_cliente;
```

- A) 2 coppie: (1, 11) e (2, 12)
- B) 4 coppie: ogni coppia in entrambi i sensi
- C) 12 righe, una per cliente
- D) Nessuna riga, perché una tabella non si può unire a se stessa

---

## Soluzioni

**1 – C) 75.** Il prodotto cartesiano dà 5 × 15 righe. A, B e D non corrispondono a nessun prodotto fra i conteggi delle tabelle.

**2 – A) 14.** Il Poster vintage ha `id_categoria` `NULL`, quindi non ha corrispondenza e l'`INNER JOIN` lo scarta; 15 sarebbe il numero di prodotti (B), 5 quello delle categorie (C), 16 quello della `FULL OUTER JOIN` (D).

**3 – D) I clienti che non hanno mai fatto ordini (Chiara, Anna, Marco).** `LEFT JOIN ... IS NULL` è un anti-join. A richiederebbe un conteggio; B ignorerebbe il filtro `WHERE`; C è l'opposto (ordini senza cliente non esistono per la chiave esterna).

**4 – B) `LEFT JOIN` e `RIGHT JOIN` combinate con `UNION`.** MySQL non ha `FULL JOIN` (A). Una `CROSS JOIN` produce il prodotto cartesiano (C); `INNER JOIN` con `UNION ALL` (D) perderebbe le righe senza partner.

**5 – C) Nessuna riga, perché `prodotti.id_categoria` contiene un `NULL`.** `NOT IN` con un `NULL` nella lista è `UNKNOWN` per ogni riga. A sarebbe la risposta "attesa" ma errata; B e D non sono ciò che accade (la query è valida).

**6 – A) Errore 1242.** La sottoquery restituisce tre righe (Sport) ma l'operatore `=` richiede un valore singolo. B, C e D presuppongono che la query sia accettata.

**7 – D) È vero se la sottoquery restituisce almeno una riga e non è influenzato dai `NULL` come `NOT IN`.** A è falsa (restituisce un booleano); B è falsa (di solito è correlata); C è falsa: il contenuto del `SELECT` è irrilevante.

**8 – B) 8.** `UNION ALL` mantiene i duplicati: 4 + 4 righe. A conta una sola delle due parti; C e D non corrispondono a nessuna somma dei risultati (con `UNION` semplice le righe sarebbero 4).

**9 – C) Sono sottoquery con nome, definite con `WITH` e valide solo per la query che segue.** Non sono permanenti (A, quello sono le viste), non dipendono da `UNION` (B) e non sono garantite più veloci (D).

**10 – A) 2 coppie: (1, 11) e (2, 12).** Sono i clienti con lo stesso nome (Anna, Marco); `a.id_cliente < b.id_cliente` elimina le coppie speculari. B contano due volte, C ignora la condizione, D è falsa: la self join è lecita con due alias.
