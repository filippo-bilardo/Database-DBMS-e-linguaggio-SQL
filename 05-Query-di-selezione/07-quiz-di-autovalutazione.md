# 07 – Quiz di autovalutazione

Rispondi alle 10 domande, poi confronta con le **Soluzioni** in fondo. Dove non indicato diversamente, le query si riferiscono al database **Negozio online** (12 clienti, 15 prodotti, MySQL/MariaDB).

---

**1. Quale clausola di una `SELECT` viene eseguita per prima nell'ordine logico?**

- A) `SELECT`
- B) `WHERE`
- C) `FROM`
- D) `ORDER BY`

---

**2. Che cosa restituisce `SELECT nome FROM clienti WHERE citta = NULL;`?**

- A) Nessuna riga e nessun errore (`Empty set`)
- B) I due clienti con città mancante (Giulia e Chiara)
- C) Tutti i 12 clienti
- D) Un errore di sintassi, perché `NULL` richiede `IS`

---

**3. Quante righe restituisce `SELECT nome FROM clienti WHERE citta <> 'Torino';` (4 clienti abitano a Torino, 2 hanno `citta` `NULL`)?**

- A) 12
- B) 8
- C) 7
- D) 6

---

**4. Quante righe restituisce `SELECT nome FROM prodotti WHERE prezzo BETWEEN 20 AND 50;`?** (Prezzi: 799, 19.90, 59.90, 149, 29.90, 12.50, 34, 24.90, 129, 19.90, 89, 64.50, 7.90, 49.90, 9.90)

- A) 3
- B) 4
- C) 5
- D) 6

---

**5. Quante righe restituisce la seguente query?**

```sql
SELECT nome FROM prodotti
WHERE id_categoria = 4 OR id_categoria = 3 AND prezzo < 50;
```

(Categoria 4: Pallone 19.90, Racchetta 89, Zaino 64.50. Categoria 3: Lampada 24.90, Sedia 129.)

- A) 2
- B) 3
- C) 4
- D) 5

---

**6. Perché `SELECT nome FROM clienti WHERE id_cliente NOT IN (1, 2, NULL);` restituisce `Empty set`?**

- A) Perché `x <> NULL` è `UNKNOWN`, quindi la condizione complessiva non è mai `TRUE`
- B) Perché `NOT IN` non accetta valori numerici
- C) Perché `NULL` viene trattato come 0 e i clienti 1 e 2 vengono esclusi tutti
- D) Perché `IN` e `NOT IN` ignorano la lista se contiene `NULL`

---

**7. Quali righe restituisce questa query?**

```sql
SELECT nome FROM prodotti
ORDER BY prezzo DESC, id_prodotto
LIMIT 3 OFFSET 3;
```

- A) Notebook 15 pollici, Monitor 24 pollici, Sedia ergonomica
- B) Monitor 24 pollici, Sedia ergonomica, Racchetta da tennis
- C) Zaino da trekking, Tastiera meccanica, Cuffie bluetooth
- D) Racchetta da tennis, Zaino da trekking, Tastiera meccanica

---

**8. Che cosa succede eseguendo questa query?**

```sql
SELECT nome, prezzo * giacenza AS valore FROM prodotti WHERE valore > 1500;
```

- A) Restituisce i 3 prodotti con valore maggiore di 1500
- B) `ERROR 1054 (42S22): Unknown column 'valore' in 'where clause'`, perché l'alias viene creato dopo il `WHERE`
- C) `ERROR 1064 (42000)`: `AS` non è ammesso con espressioni
- D) Restituisce tutti i prodotti, perché `valore` è `NULL`

---

**9. Quante righe restituisce `SELECT DISTINCT citta FROM clienti;`?**

- A) 5: le quattro città (Milano, Napoli, Roma, Torino) più una riga `NULL`
- B) 4: `DISTINCT` elimina anche i `NULL`
- C) 12: `DISTINCT` non agisce sulle colonne di testo
- D) 6: una riga per ogni città, due per i `NULL`

---

**10. Che cosa restituisce `SELECT DATEDIFF('2024-07-01', '2024-07-15');` in MySQL?**

- A) 14
- B) 15
- C) 0
- D) -14

---

## Soluzioni

**1 – C) `FROM`.** Prima di tutto il DBMS individua le righe di partenza; seguono `WHERE`, `SELECT`, `DISTINCT`, `ORDER BY`, `LIMIT`. `SELECT` (A) è scritta per prima ma eseguita dopo `WHERE`; `ORDER BY` (D) è quasi ultima.

**2 – A) Nessuna riga e nessun errore (`Empty set`).** `citta = NULL` è sempre `UNKNOWN`, quindi nessuna riga è selezionata. B sarebbe vera con `IS NULL`; C è falsa perché `UNKNOWN` scarta le righe; D è errata: la sintassi è valida, ed è proprio per questo che l'errore è insidioso.

**3 – D) 6.** I 4 torinesi sono esclusi dal confronto, e i 2 clienti con `citta` `NULL` danno `UNKNOWN` e sono scartati: 12 − 4 − 2 = 6. 8 (B) si otterrebbe con `OR citta IS NULL`; 12 e 7 non hanno giustificazione.

**4 – B) 4.** `BETWEEN` include gli estremi: 24.90, 29.90, 34.00, 49.90. Non rientra 19.90 (sotto 20) né 59.90 (sopra 50). Gli altri numeri derivano da conteggi errati degli estremi o dal confondere i limiti.

**5 – C) 4.** `AND` ha precedenza su `OR`: la condizione è `categoria = 4 OR (categoria = 3 AND prezzo < 50)`. Passano i 3 prodotti di categoria 4 più la Lampada (24.90), non la Sedia (129). Con le parentesi `(… OR …) AND prezzo < 50` sarebbero 2 (A); B e D non corrispondono a nessuna lettura della condizione.

**6 – A) Perché `x <> NULL` è `UNKNOWN`, quindi la condizione complessiva non è mai `TRUE`.** `NOT IN (1, 2, NULL)` equivale a `x <> 1 AND x <> 2 AND x <> NULL`. B è falsa (`NOT IN` accetta numeri); C è falsa (`NULL` non è 0); D è falsa: la lista non viene ignorata, è proprio il suo effetto a causare il risultato.

**7 – D) Racchetta da tennis, Zaino da trekking, Tastiera meccanica.** Ordinati per prezzo decrescente: 799, 149, 129, 89, 64.50, 59.90, …; `OFFSET 3` salta i primi 3, `LIMIT 3` prende il 4º, 5º e 6º. A è la pagina 1, B parte dal 2º, C parte dal 5º (offset 4).

**8 – B) `ERROR 1054 (42S22): Unknown column 'valore' in 'where clause'`.** `WHERE` è eseguito prima di `SELECT`, quindi l'alias non esiste ancora. La sintassi di `AS` è corretta (C); A sarebbe vera ripetendo l'espressione `prezzo * giacenza > 1500`; D è inventata.

**9 – A) 5.** `DISTINCT` rimuove i duplicati e considera i `NULL` uguali fra loro, quindi ne resta uno: Milano, Napoli, Roma, Torino e `NULL`. B è falsa (i `NULL` restano), C è falsa (`DISTINCT` vale per ogni tipo), D è falsa (i `NULL` si collassano in uno).

**10 – D) -14.** `DATEDIFF(d1, d2)` calcola d1 − d2: il primo argomento è il 1° luglio, 14 giorni *prima* del 15, quindi il risultato è negativo. A è il risultato con gli argomenti invertiti; B e C sono conteggi errati (nessuna funzione conta giorni inclusivi o restituisce 0 per date diverse).

---

⬅️ [06 – Ordine logico di esecuzione](06-ordine-logico-di-esecuzione.md) · 🏠 [README del capitolo](README.md)
