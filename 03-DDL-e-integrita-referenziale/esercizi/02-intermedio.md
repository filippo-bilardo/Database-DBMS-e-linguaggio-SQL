# Esercizi 02 – Livello intermedio (scenario Biblioteca)

Si usano le entità descritte negli [Esercizi 01](01-base.md); `autori` e `soci` sono già stati creati.

## Esercizio 2.1 – `libri` e `prestiti` con chiavi esterne

Scrivi i `CREATE TABLE` di `libri` e `prestiti` con tutti i vincoli indicati nella tabella delle entità (`CHECK` compresi, con nomi espliciti `chk_...`). Per le chiavi esterne:

- se un autore viene eliminato, i suoi libri restano in catalogo con autore sconosciuto; se cambia il codice dell'autore, il libro lo segue;
- un libro o un socio che hanno prestiti registrati **non** devono poter essere eliminati.

Indica l'ordine corretto di creazione di tutte e quattro le tabelle.

## Esercizio 2.2 – Evoluzione dello schema

La biblioteca chiede alcune modifiche. Scrivi gli `ALTER TABLE` necessari:

1. aggiungere a `soci` la colonna facoltativa `telefono` (`VARCHAR(20)`) subito dopo `email`;
2. aggiungere a `libri` la colonna `genere` di tipo `ENUM('narrativa','saggistica','ragazzi','fumetti')` con default `'narrativa'`;
3. aggiungere a `prestiti` la colonna `multa` `DECIMAL(5,2) NOT NULL DEFAULT 0` con un `CHECK (multa >= 0)` nominato;
4. allungare `soci.cognome` a 80 caratteri mantenendo `NOT NULL`;
5. rimuovere `soci.telefono`.

## Esercizio 2.3 – Diagnosi degli errori

Per ciascuna istruzione indica **se fallisce**, il codice d'errore e la correzione. Supponi lo schema dell'esercizio 2.1 già popolato con almeno un autore (id 1), un libro (id 1) e un socio (id 1) con email `giulia.neri@mail.it`.

```sql
-- a
INSERT INTO soci (nome, cognome, email, data_iscrizione)
VALUES ('Gianni', 'Neri', 'giulia.neri@mail.it', '2024-01-10');
-- b
INSERT INTO prestiti (id_libro, id_socio, data_prestito, data_scadenza)
VALUES (7, 1, '2024-05-01', '2024-05-31');
-- c
INSERT INTO libri (titolo, isbn, copie_totali, copie_disponibili)
VALUES ('Test', '9780000000001', 2, 3);
-- d
CREATE TABLE recensioni_libri (
  id_recensione INT PRIMARY KEY,
  id_libro BIGINT NOT NULL,
  FOREIGN KEY (id_libro) REFERENCES libri (id_libro)
);
-- e
DELETE FROM libri WHERE id_libro = 1;   -- il libro 1 ha un prestito registrato
```

---

⬅️ [Esercizi 01](01-base.md) · ➡️ [Esercizi 03 – Livello avanzato](03-avanzato.md)
