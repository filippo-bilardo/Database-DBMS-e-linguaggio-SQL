# Esercizi 02 – Livello intermedio (indici, EXPLAIN, savepoint, privilegi)

Usa lo scenario **Biblioteca** definito in [01-livello-base.md](01-livello-base.md).

## Esercizio 5 – SAVEPOINT

In una sola transazione registra due prestiti per il socio 4: libro 3 e libro 7 (data `2024-10-12`), aggiornando ogni volta `copie_disponibili`. Dopo il primo prestito crea un `SAVEPOINT`; poi scopri che il libro 7 ha l'ultima copia da riservare e decidi di annullare **solo** il secondo prestito, mantenendo il primo. Scrivi la sequenza completa di comandi.

## Esercizio 6 – Quali indici?

Per ciascuna query indica se serve un indice, quale (anche composto) e quale `type` ti aspetti in `EXPLAIN` prima e dopo (`ALL`, `ref`, `range`...):

1. `SELECT * FROM prestiti WHERE id_socio = 2;`
2. `SELECT * FROM prestiti WHERE id_socio = 2 AND data_restituzione IS NULL;`
3. `SELECT * FROM libri WHERE anno BETWEEN 1940 AND 1960;`
4. `SELECT * FROM soci WHERE email = 'luca.serra@mail.it';`

Tieni presente quali indici InnoDB crea già in automatico (chiavi primarie, `UNIQUE`, chiavi esterne).

## Esercizio 7 – Riscrivere per usare l'indice

Esiste un indice su `prestiti(data_prestito)`. Spiega perché le seguenti condizioni non lo sfruttano e riscrivile in forma *sargable*:

1. `WHERE YEAR(data_prestito) = 2024 AND MONTH(data_prestito) = 9`
2. `WHERE DATEDIFF('2024-10-15', data_prestito) > 30`
3. `WHERE titolo LIKE '%rosa'` (su `libri`, con indice su `titolo`): è riscrivibile? Se no, perché?

## Esercizio 8 – Utente con minimo privilegio

Crea l'utente `bibliotecario`@`localhost` che deve: consultare `libri` e `autori`; registrare prestiti (`INSERT`) e chiuderli (`UPDATE` solo della colonna `data_restituzione`); vedere i soci **senza email** tramite la vista `v_soci_pubblica`; non poter cancellare nulla. Scrivi i comandi `CREATE USER` e `GRANT`, il `SHOW GRANTS` atteso a grandi linee e il comando per revocare l'`INSERT` su `prestiti`.

---
⬅️ [Livello base](01-livello-base.md) · ➡️ [Livello avanzato](03-livello-avanzato.md)
