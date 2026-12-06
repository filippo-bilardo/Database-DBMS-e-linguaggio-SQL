# Esercizi 02 – Modelli dei dati e ambiente (scenario Biblioteca)

## Esercizio 2.1 – Modello gerarchico (Intermedio)

Disegna (anche con Mermaid) i dati della biblioteca in forma **gerarchica**: socio → prestiti → libro. Quale problema nasce quando lo stesso libro è prestato a soci diversi?

## Esercizio 2.2 – Modello relazionale (Intermedio)

Dati questi fatti: il libro *Il nome della rosa* (id 1) di Umberto Eco (id autore 1); il socio Mario Esposito (id 1); un prestito del libro 1 al socio 1 il 2024-03-15. Scrivi le righe corrispondenti nelle quattro tabelle `autori`, `libri`, `soci` e `prestiti`, e sottolinea le colonne che realizzano i collegamenti.

## Esercizio 2.3 – Modello documentale (Intermedio)

Scrivi lo stesso prestito come documento JSON annidato. Indica un vantaggio e uno svantaggio rispetto alla versione relazionale quando il socio cambia indirizzo email.

## Esercizio 2.4 – Scelta del modello (Avanzato)

Per ciascuna esigenza scegli la famiglia di database più adatta e motiva: (a) anagrafica soci e prestiti; (b) cache delle ricerche recenti nel catalogo online; (c) rete di "chi ha letto cosa" per raccomandazioni; (d) log di milioni di accessi al sito.

## Esercizio 2.5 – Docker (Base)

Scrivi il comando `docker run` per avviare un container MariaDB 11 chiamato `db-biblioteca`, con password root `biblio123`, raggiungibile dal computer sulla porta **3310**, con volume `biblio_dati`. Poi scrivi il comando per collegarti dal computer con il client `mysql` come root.

## Esercizio 2.6 – Diagnosi errori (Intermedio)

Per ogni messaggio indica la causa probabile e la correzione:

a) `ERROR 2002 (HY000): Can't connect to local MySQL server through socket '/run/mysqld/mysqld.sock' (2)`
b) `ERROR 1046 (3D000): No database selected`
c) `ERROR 1045 (28000): Access denied for user 'bibliotecario'@'localhost' (using password: YES)`
d) `docker: Error response from daemon: ... Bind for 0.0.0.0:3306 failed: port is already allocated`

---
⬅️ [Esercizi 01](01-concetti_base.md) | ➡️ [Esercizi 03](03-sfide_avanzate.md)
