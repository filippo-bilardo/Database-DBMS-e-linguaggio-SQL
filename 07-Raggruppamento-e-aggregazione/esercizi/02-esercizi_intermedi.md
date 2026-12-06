# Esercizi di livello intermedio – Raggruppamento e aggregazione

Scenario Biblioteca: tabelle `autori`, `libri`, `soci`, `prestiti`, descritte in [01-esercizi_base.md](01-esercizi_base.md).

## Esercizio 4 – Generi con molti libri

Elenca i generi che hanno almeno 3 libri pubblicati dopo il 1900, indicando il numero di libri e l'anno medio. Spiega quali condizioni vanno in `WHERE` e quali in `HAVING`.

## Esercizio 5 – Prestiti per socio, con i non restituiti

Per ogni socio (anche quelli senza prestiti) mostra il nome, il numero totale di prestiti e il numero di prestiti ancora non restituiti (`data_restituzione` `NULL`). Ordina per numero di prestiti decrescente e poi per nome.

## Esercizio 6 – Titoli per autore

Per ogni autore con almeno un libro mostra il nome e l'elenco dei titoli in ordine alfabetico, separati da `; `. Scrivi la versione MariaDB/MySQL e indica come cambia in PostgreSQL e SQLite.

## Esercizio 7 – Prestiti per mese

Calcola per ogni mese (formato `AAAA-MM`) il numero di prestiti iniziati e il numero di soci diversi che hanno preso in prestito. Indica la funzione per estrarre il mese in MariaDB/MySQL.
