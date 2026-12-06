# Quiz di autovalutazione – Progettazione del database

Dieci domande a risposta multipla (A–D, una sola corretta). Le soluzioni sono in fondo alla pagina: prova a rispondere prima di guardarle.

---

**Domanda 1.** In uno schema E/R, la cardinalità N:M tra Ordine e Prodotto, quando si traduce nel modello relazionale, diventa:

- A) una FK `id_prodotto` in `ordini`
- B) una FK `id_ordine` in `prodotti`
- C) una nuova tabella con le chiavi di entrambe come FK
- D) un attributo multivalore in `ordini`

**Domanda 2.** Quale tra questi è un attributo *derivato* nel Negozio online?

- A) il totale di un ordine (somma di quantità × prezzo_unitario)
- B) l'email del cliente
- C) la data dell'ordine
- D) la giacenza di un prodotto inserita dal magazzino

**Domanda 3.** `clienti` ha come candidate `{id_cliente}` e `{email}`. Quale affermazione è corretta?

- A) `{id_cliente, email}` è una chiave candidata
- B) `email` non può essere chiave perché è una stringa
- C) Solo la chiave primaria garantisce l'unicità
- D) `email` è una chiave alternativa se si sceglie `id_cliente` come primaria

**Domanda 4.** Si esegue `INSERT INTO ordini (id_cliente, data_ordine) VALUES (99, '2024-08-01');` ma non esiste il cliente 99. Cosa succede?

- A) L'ordine viene inserito con `id_cliente` = NULL
- B) Errore 1452: vincolo di chiave esterna violato
- C) L'ordine viene inserito e il cliente 99 creato automaticamente
- D) Errore 1451: impossibile cancellare la riga padre

**Domanda 5.** In `prodotti`, la FK `id_categoria` è dichiarata con `ON DELETE SET NULL`. Cosa accade ai prodotti della categoria "Sport" se la categoria viene cancellata?

- A) Vengono cancellati anche i prodotti
- B) L'operazione è rifiutata
- C) Restano, con `id_categoria` impostato a NULL
- D) Passano alla categoria con id più basso

**Domanda 6.** Quale schema viola la **1FN**?

- A) `ordini(id_ordine, data_ordine, prodotti)` con `prodotti` = "Mouse, Cavo, Tastiera"
- B) `categorie(id_categoria, nome)`
- C) `dettaglio_ordini(id_ordine, id_prodotto, quantita, prezzo_unitario)`
- D) `clienti(id_cliente, nome, cognome, email)`

**Domanda 7.** La relazione `r(id_ordine, id_prodotto, nome_prodotto, quantita)` ha chiave `(id_ordine, id_prodotto)` e DF `id_prodotto → nome_prodotto`. È in 1FN ma non in:

- A) 1FN
- B) 3FN, ma è in 2FN
- C) BCNF, ma è in 2FN
- D) 2FN, a causa di una dipendenza parziale

**Domanda 8.** Data `ordini_cl(id_ordine, id_cliente, citta)` con DF `id_ordine → id_cliente` e `id_cliente → citta`, la relazione:

- A) viola la 1FN
- B) è in 2FN ma non in 3FN per la dipendenza transitiva
- C) è già in BCNF
- D) viola la 2FN perché la chiave è composta

**Domanda 9.** Considera:

```sql
SELECT COUNT(*) AS totale, COUNT(commento) AS con_commento FROM recensioni;
```

Sul database Negozio (10 recensioni, 4 con `commento` NULL) cosa restituisce?

- A) totale = 10, con_commento = 6
- B) totale = 10, con_commento = 10
- C) totale = 6, con_commento = 6
- D) totale = 10, con_commento = 4

**Domanda 10.** `turni(socio, sala, bibliotecario)` con DF `(socio, sala) → bibliotecario` e `bibliotecario → sala`. Quale affermazione è vera?

- A) È in BCNF perché ha una chiave composta
- B) Non è nemmeno in 1FN
- C) È in 3FN ma non in BCNF
- D) Viola la 2FN

---

## Soluzioni

**1 – C.** *Una nuova tabella con le chiavi di entrambe come FK* (`dettaglio_ordini`, con PK composta ed eventuali attributi dell'associazione). A e B vanno bene solo per 1:N, e solo dal lato "molti"; D: un attributo multivalore non rispetta la 1FN.

**2 – A.** *Il totale di un ordine* è calcolabile dalle righe. Email, data e giacenza sono dati primari inseriti, non calcolati da altri attributi.

**3 – D.** *`email` è una chiave alternativa se si sceglie `id_cliente` come primaria.* A è falsa (non minimale: è solo superchiave); B: il tipo non conta; C: anche `UNIQUE` garantisce l'unicità.

**4 – B.** *Errore 1452: vincolo di chiave esterna violato* (Cannot add or update a child row). A: NULL non viene sostituito, e `id_cliente` è NOT NULL; C: il DBMS non crea righe da solo; D: l'errore 1451 riguarda la cancellazione/modifica del padre, non l'inserimento del figlio.

**5 – C.** *Restano, con `id_categoria` impostato a NULL.* A descrive `CASCADE`, B descrive `RESTRICT`; D non è una politica esistente.

**6 – A.** *`ordini(id_ordine, data_ordine, prodotti)` con lista nel campo*: valore non atomico. Le altre tabelle hanno valori atomici e una chiave.

**7 – D.** *2FN, a causa di una dipendenza parziale*: `nome_prodotto` dipende solo da `id_prodotto`, parte della chiave. A: è in 1FN; B e C: se non è in 2FN non può essere in 3FN/BCNF (le forme sono annidate).

**8 – B.** *In 2FN ma non in 3FN*: la chiave `id_ordine` è semplice, quindi nessuna dipendenza parziale, ma `citta` dipende transitivamente da `id_ordine`. A: valori atomici; C: `id_cliente` non è superchiave; D: la chiave è semplice, non composta.

**9 – A.** *totale = 10, con_commento = 6.* `COUNT(*)` conta tutte le righe, `COUNT(colonna)` ignora i NULL (10 − 4 = 6). B ignora i NULL, C confonde le due funzioni, D scambia il numero di NULL con quello dei valori presenti.

**10 – C.** *È in 3FN ma non in BCNF.* Tutti gli attributi sono primi (chiavi `(socio,sala)` e `(socio,bibliotecario)`), quindi 3FN vale; ma `bibliotecario → sala` ha un determinante che non è superchiave. A: la chiave composta non basta; B: valori atomici; D: nessun attributo non primo, quindi nessuna dipendenza parziale.

---

⬅️ [Guida 04](04-normalizzazione.md) · [README del capitolo](README.md) · ➡️ [Capitolo 03 – DDL e integrità referenziale](../03-DDL-e-integrita-referenziale/README.md)
