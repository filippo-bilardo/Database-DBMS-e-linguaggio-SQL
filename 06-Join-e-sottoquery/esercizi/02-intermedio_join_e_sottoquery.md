# Esercizi – Livello intermedio

Database **Biblioteca** (schema e dati nell'[esercizio 1](01-base_join_biblioteca.md)).

## Esercizio 2.1 – Join a tre tabelle

Mostra nome e cognome del socio, titolo del libro e data di prestito per tutti i prestiti **non ancora restituiti**, ordinati per data di prestito.

## Esercizio 2.2 – Self join

Per ogni socio mostra il suo cognome e il cognome del socio che lo ha presentato (`NULL` se non c'è). Poi riscrivi la query in modo da mostrare solo i soci che *hanno* un presentatore.

## Esercizio 2.3 – Tre modi per un'esclusione

Trova i libri **mai prestati** in tre modi diversi: con `NOT EXISTS`, con `LEFT JOIN ... IS NULL`, con `NOT IN`. I tre risultati coincidono? Spiega perché `NOT IN` è sicuro in questo caso.

## Esercizio 2.4 – Sottoquery scalare

Mostra i libri con prezzo superiore al prezzo medio del catalogo, dal più caro al più economico.

---
Precedente: [01](01-base_join_biblioteca.md) · Successivo: [03 – Livello avanzato](03-avanzato_correlate_e_cte.md)
