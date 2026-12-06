# Esercizi 03 – Livello avanzato: CASE, date, funzioni e ordine logico

Database **Biblioteca** (script in [01 – Livello base](01-base_select_where.md)). Soluzioni in [appendici/soluzioni/05-query-di-selezione.md](../../appendici/soluzioni/05-query-di-selezione.md).

## Esercizio 3.1 – Classificazione per lunghezza

Per ogni libro mostra titolo, pagine e una colonna `tipo` con: `'breve'` (meno di 200 pagine), `'medio'` (da 200 a 399), `'lungo'` (400 o più). Ordina per pagine crescenti e, a parità, per `id_libro`.

## Esercizio 3.2 – Restituzioni in ritardo

Mostra i prestiti restituiti **dopo** la data di scadenza, con `id_prestito`, `data_scadenza`, `data_restituzione` e i **giorni di ritardo** (colonna `giorni_ritardo`). Ordina dal ritardo maggiore al minore. Scrivi la soluzione per MySQL e indica come cambia in PostgreSQL e SQLite.

## Esercizio 3.3 – Stato di ogni prestito

Per ogni prestito mostra `id_prestito` e una colonna `esito` con `'in corso'` (non restituito), `'in tempo'` (restituito entro la scadenza) o `'in ritardo'`. Attenzione ai `NULL`: l'ordine dei `WHEN` conta.

## Esercizio 3.4 – Soci iscritti nel 2023

Mostra l'email in **maiuscolo**, la città (`'n/d'` se mancante) e la data di iscrizione dei soci iscritti nel 2023, in ordine di iscrizione. Scrivi il filtro sulla data **in forma sargable**, senza applicare funzioni alla colonna, e spiega perché è preferibile a `YEAR(data_iscrizione) = 2023`.

## Esercizio 3.5 – Trova l'errore

La query seguente dovrebbe elencare i libri con più di 300 pagine, mostrando anche le pagine «in migliaia», ma genera un errore. Individua l'errore, spiega **in base all'ordine logico di esecuzione** perché si verifica e correggila in due modi diversi.

```sql
SELECT titolo, pagine / 1000 AS migliaia
FROM libri
WHERE migliaia > 0.3
ORDER BY migliaia DESC;
```

## Esercizio 3.6 – Sfida: scadenza prorogata

Per ogni prestito non ancora restituito mostra `id_prestito`, `data_scadenza` e una colonna `nuova_scadenza` ottenuta aggiungendo 15 giorni; formatta entrambe le date come `GG/MM/AAAA`. Ordina per `id_prestito`.

---

⬅️ [02 – Livello intermedio](02-intermedio_null_in_limit.md) · 🏠 [README del capitolo](../README.md)
