# Esercizi 03 – Livello avanzato (routine, trigger, sicurezza, JSON)

Usa lo scenario **Biblioteca** definito in [01-livello-base.md](01-livello-base.md).

## Esercizio 9 – Procedura `registra_prestito`

Scrivi la stored procedure `registra_prestito(IN p_libro INT, IN p_socio INT, IN p_data DATE)` che, in transazione:

1. blocca la riga del libro con `FOR UPDATE` e legge `copie_disponibili`;
2. se non ce ne sono, fa `ROLLBACK` e solleva l'errore `'Nessuna copia disponibile'` con `SIGNAL SQLSTATE '45000'`;
3. altrimenti inserisce il prestito e decrementa `copie_disponibili`.

Mostra due chiamate: una che riesce (libro 4) e una che fallisce (libro 5, tutte le copie sono in prestito) con l'errore atteso.

## Esercizio 10 – Funzione e trigger

a) Scrivi la funzione `giorni_di_prestito(p_id_prestito INT)` che restituisce i giorni trascorsi dalla `data_prestito` fino a `data_restituzione` oppure, se il prestito è aperto, fino al `'2024-10-15'` (data fissa per rendere il risultato riproducibile). Usa `DATEDIFF` e `COALESCE`.

b) Scrivi il trigger `trg_restituzione` `AFTER UPDATE ON prestiti` che, quando `data_restituzione` passa da `NULL` a un valore, incrementa `copie_disponibili` del libro corrispondente. Verificalo chiudendo il prestito 2 con data `'2024-10-14'`.

c) Il trigger rende ridondante parte dell'applicazione o aumenta il rischio di incoerenze? Discuti vantaggi e svantaggi in 4–5 righe.

## Esercizio 11 – Evento di riepilogo

Crea la tabella `riepilogo_prestiti(giorno DATE PRIMARY KEY, prestiti_aperti INT)` e un evento giornaliero che inserisce (o aggiorna con `ON DUPLICATE KEY UPDATE`) il numero di prestiti aperti del giorno. A quale concetto delle viste (guida 01) è assimilabile questa tabella?

## Esercizio 12 – SQL injection

La pagina del catalogo costruisce la query così (Python):

```python
titolo = input("Titolo: ")
sql = "SELECT titolo, anno FROM libri WHERE titolo LIKE '%" + titolo + "%'"
```

a) Che query viene generata con l'input `' OR '1'='1`? Che cosa restituisce sul database Biblioteca (quante righe)?
b) Riscrivi il codice con una query parametrica.
c) Scrivi la stessa ricerca con `PREPARE`/`EXECUTE` lato server (parametro: `'%rosa%'`).
d) Elenca altre due contromisure oltre alle query parametriche.

## Esercizio 13 – Backup e ripristino

Scrivi i comandi per: (a) un backup di `biblioteca` coerente con le tabelle InnoDB che includa anche procedure, trigger ed eventi; (b) un backup compresso con la data nel nome; (c) il ripristino in un database nuovo `biblioteca_test`; (d) come verificheresti che il ripristino sia riuscito.

## Esercizio 14 – Un campo JSON

Aggiungi a `libri` una colonna `metadati JSON NULL`. Inserisci per il libro 4 il documento `{"lingua_originale": "inglese", "generi": ["distopico", "politico"]}`. Scrivi le query che: (a) estraggono la lingua originale come testo; (b) estraggono il primo genere; (c) aggiungono la chiave `"edizione": 2` con `JSON_SET`. Perché il genere non andrebbe invece modellato così se serve filtrare spesso i libri per genere?

---
⬅️ [Livello intermedio](02-livello-intermedio.md) · ⬆️ [README del capitolo](../README.md) · Soluzioni: [appendici/soluzioni/08-argomenti-avanzati.md](../../appendici/soluzioni/08-argomenti-avanzati.md)
