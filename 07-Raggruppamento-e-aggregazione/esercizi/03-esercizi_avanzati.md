# Esercizi di livello avanzato – Raggruppamento e aggregazione

Scenario Biblioteca: tabelle `autori`, `libri`, `soci`, `prestiti`, descritte in [01-esercizi_base.md](01-esercizi_base.md).

## Esercizio 8 – Libri e autori mai coinvolti

(a) Elenca i libri **mai prestati**. (b) Elenca gli autori **senza libri** nel catalogo. (c) Mostra, per ogni libro, il numero di prestiti (anche 0) e la durata media in giorni dei prestiti già restituiti (`NULL` se nessuno è restituito); usa `DATEDIFF` in MariaDB/MySQL.

## Esercizio 9 – Classifica dei soci con RANK

Classifica i soci in base al numero di prestiti con `RANK()` e `DENSE_RANK()`, mostrando nome, numero di prestiti e le due posizioni. Poi estrai con una sottoquery solo i soci nelle prime 2 posizioni di `DENSE_RANK`.

## Esercizio 10 – Prestiti cumulati e subtotali

(a) Per ogni mese mostra il numero di prestiti e il totale cumulato da inizio anno (`SUM() OVER`). (b) Costruisci con `WITH ROLLUP` il conteggio dei prestiti per `genere` e `titolo` con subtotali per genere e totale generale. (c) Per ogni socio mostra il libro più recente preso in prestito usando `ROW_NUMBER()`.

## Esercizio 11 – Diagnosi dell'errore 1055

Un collega scrive `SELECT a.nome, a.nazione, l.titolo, COUNT(*) FROM autori a JOIN libri l ON l.id_autore = a.id_autore GROUP BY a.nome;` e ottiene `ERROR 1055`. Spiega l'errore e proponi due correzioni diverse: una che mostra un libro per riga con il numero di libri dell'autore (funzione finestra) e una che restituisce una riga per autore con il numero di libri e la lista dei titoli.
