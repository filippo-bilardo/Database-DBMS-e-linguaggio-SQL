# Esercizi 03 – Livello avanzato

Scenario **Biblioteca**: lo script di creazione è nel file [01-livello_base.md](01-livello_base.md). Ogni esercizio parte dal database appena caricato.

## Esercizio 3.1 – Carico di nuovi arrivi (upsert)

La biblioteca riceve due volumi:

| Titolo | Id autore | Anno | Copie | ISBN |
|---|---|---|---|---|
| Il nome della rosa | 1 | 1980 | 2 | 9788800000011 |
| Palomar | 2 | 1983 | 2 | 9788800000103 |

Il primo è già in catalogo (stesso ISBN): le copie devono essere **sommate**; il secondo è nuovo: va inserito.

1. Scrivi **un'unica** istruzione MariaDB/MySQL che gestisca entrambi i casi (`ON DUPLICATE KEY UPDATE`).
2. Scrivi l'equivalente per PostgreSQL.
3. Spiega perché `REPLACE INTO` non sarebbe adatto (considera chiavi esterne e valori delle altre colonne) e che cosa farebbe `INSERT IGNORE`.
4. Mostra con una `SELECT` il risultato per i due ISBN.

## Esercizio 3.2 – Un prestito è tutto o niente

Registrare un prestito richiede due modifiche: inserire la riga in `prestiti` e decrementare `copie_disponibili` del libro.

1. Scrivi la transazione che registra il prestito del libro 4 al socio 3 in data `2024-06-10` e conferma.
2. Scrivi la transazione che tenta di prestare il libro 6 (0 copie) al socio 2: quale istruzione fallisce e con quale tipo di errore? Che cosa devi fare subito dopo?
3. Dopo il tentativo fallito, quante righe contiene `prestiti` se hai correttamente annullato? E se avessi dimenticato il `ROLLBACK` e chiuso con `COMMIT`?

## Esercizio 3.3 – Diagnosi degli errori

Per ciascuna istruzione indica **se riesce**, e se fallisce il codice d'errore MariaDB/MySQL e il vincolo violato.

```sql
-- a)
INSERT INTO libri (titolo, id_autore, anno_pubblicazione, isbn)
VALUES ('Doppione', 1, 1990, '9788800000011');
-- b)
INSERT INTO soci (nome, cognome, email, data_iscrizione)
VALUES (NULL, 'Rossi', 'rossi@mail.it', '2024-09-01');
-- c)
INSERT INTO prestiti (id_libro, id_socio, data_prestito)
VALUES (42, 1, '2024-09-01');
-- d)
DELETE FROM autori WHERE id_autore = 1;
-- e)
UPDATE libri SET copie_disponibili = copie_disponibili - 1 WHERE id_libro = 6;
-- f)
REPLACE INTO autori (id_autore, nome, cognome) VALUES (3, 'Eric', 'Blair');
```

Per la `f)` ragiona sul fatto che `REPLACE` esegue un `DELETE` seguito da un `INSERT`.

---

⬅️ [Livello intermedio](02-livello_intermedio.md) · 📘 [Soluzioni](../../appendici/soluzioni/04-modifica-dei-dati.md)
