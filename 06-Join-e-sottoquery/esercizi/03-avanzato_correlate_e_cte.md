# Esercizi – Livello avanzato

Database **Biblioteca** (schema e dati nell'[esercizio 1](01-base_join_biblioteca.md)).

## Esercizio 3.1 – Sottoquery correlata

Trova i libri il cui prezzo supera la media dei prezzi **dei libri dello stesso genere**.

## Esercizio 3.2 – Il trabocchetto di NOT IN

Scrivi la query "autori senza libri" con `NOT IN (SELECT id_autore FROM libri)`. Cosa restituisce? Spiega il motivo e correggila in due modi.

## Esercizio 3.3 – Operatori insiemistici

Trova i soci che hanno preso in prestito **sia** un romanzo **sia** un libro di fantascienza, usando `INTERSECT`. Riscrivi poi la query con due `EXISTS` (per MySQL anteriore alla 8.0.31).

## Esercizio 3.4 – CTE

Con una CTE che calcola il numero di prestiti per socio, elenca i soci con un numero di prestiti **superiore alla media** dei soci che hanno almeno un prestito.

## Esercizio 3.5 – FULL OUTER JOIN

Scrivi una query (emulata con `UNION`) che mostri tutti i libri e tutti gli autori accoppiati, includendo i libri senza autore e gli autori senza libri.

---
Precedente: [02](02-intermedio_join_e_sottoquery.md) · Soluzioni: [appendici](../../appendici/soluzioni/06-join-e-sottoquery.md)
