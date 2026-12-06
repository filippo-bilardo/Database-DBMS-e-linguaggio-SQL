# Esercizi 02 – Livello intermedio: NULL, IN, BETWEEN, LIMIT

Database **Biblioteca** (script in [01 – Livello base](01-base_select_where.md)). Soluzioni in [appendici/soluzioni/05-query-di-selezione.md](../../appendici/soluzioni/05-query-di-selezione.md).

## Esercizio 2.1 – Dati mancanti nel catalogo

Trova i libri per i quali **manca il genere oppure manca l'autore**. Mostra `id_libro`, `titolo`, `id_autore`, `genere`. Spiega perché `WHERE genere = NULL` non è una soluzione valida.

## Esercizio 2.2 – Romanzi e fantascienza dell'epoca

Mostra titolo, anno e genere dei libri pubblicati **fra il 1950 e il 1990 (estremi inclusi)** il cui genere è `romanzo` oppure `fantascienza`. Usa `BETWEEN` e `IN`. Ordina per anno crescente.

## Esercizio 2.3 – Prestiti ancora in corso

Un prestito è in corso se non ha data di restituzione. Mostra `id_prestito`, `id_libro`, `data_scadenza` e una colonna `restituzione` che contenga il testo `'in corso'` al posto del valore mancante. Ordina per scadenza.

## Esercizio 2.4 – Classifica per lunghezza

Mostra titolo e pagine dei **3 libri più lunghi**; poi, con una seconda query, i libri **dal 4º al 6º posto**. Rendi l'ordinamento deterministico anche in caso di pari merito.

## Esercizio 2.5 – Cognomi e titoli con LIKE

(a) Elenca i cognomi dei soci che iniziano per `M`. (b) Elenca i titoli dei libri che iniziano con la parola «Il» seguita da spazio. Ordina alfabeticamente.

---

⬅️ [01 – Livello base](01-base_select_where.md) · ➡️ [03 – Livello avanzato](03-avanzato_case_date.md)
