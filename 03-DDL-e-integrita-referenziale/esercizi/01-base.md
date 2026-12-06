# Esercizi 01 – Livello base (scenario Biblioteca)

**Scenario.** Una biblioteca civica gestisce **autori**, **libri**, **soci** e **prestiti**. Per i primi esercizi sono richieste solo le tabelle `autori` e `soci`. Le soluzioni sono in [`appendici/soluzioni/03-ddl-e-integrita-referenziale.md`](../../appendici/soluzioni/03-ddl-e-integrita-referenziale.md).

Descrizione delle entità (da usare in tutti gli esercizi del capitolo):

| Entità | Attributi |
|---|---|
| Autore | codice, nome, cognome, nazionalità (facoltativa) |
| Socio | codice, nome, cognome, email (unica), data di iscrizione, flag "attivo" (default sì) |
| Libro | codice, titolo, ISBN (13 cifre, unico), anno di pubblicazione (facoltativo), autore (facoltativo), copie totali (≥ 1, default 1), copie disponibili (≥ 0 e ≤ copie totali) |
| Prestito | codice, libro, socio, data di prestito, data di scadenza (≥ data di prestito), data di restituzione (vuota finché il libro è fuori) |

## Esercizio 1.1 – Il database

Scrivi lo script che (a) elimina il database `biblioteca` se esiste, (b) lo ricrea con charset `utf8mb4` e collation `utf8mb4_unicode_ci`, (c) lo seleziona. Spiega in una riga perché si usa `IF EXISTS` e perché `utf8mb4` è preferibile a `utf8`.

## Esercizio 1.2 – Le tabelle `autori` e `soci`

Scrivi i `CREATE TABLE` di `autori` e `soci` secondo la tabella delle entità, rispettando le convenzioni di naming del capitolo (chiavi `id_<entità>`, `snake_case`). Sono richiesti: chiave primaria autogenerata, `NOT NULL` dove il dato è obbligatorio, `UNIQUE` sull'email, `DEFAULT` sul flag `attivo`, motore InnoDB.

## Esercizio 1.3 – Scegliere i tipi

Per ciascun attributo seguente indica il tipo di dato MariaDB più adatto e motiva la scelta in una riga: (a) ISBN a 13 cifre, che può iniziare con `0`; (b) anno di pubblicazione; (c) data di scadenza di un prestito; (d) numero di copie; (e) multa in euro per ritardo (es. 3,50); (f) stato di un socio tra `attivo`, `sospeso`, `cessato`.

## Esercizio 1.4 – Leggere `DESCRIBE`

Dato l'output seguente, scrivi il `CREATE TABLE` che lo ha prodotto e indica quali colonne ammettono `NULL`.

```text
+-------------+--------------+------+-----+---------+----------------+
| Field       | Type         | Null | Key | Default | Extra          |
+-------------+--------------+------+-----+---------+----------------+
| id_editore  | int(11)      | NO   | PRI | NULL    | auto_increment |
| ragione     | varchar(80)  | NO   | UNI | NULL    |                |
| sito_web    | varchar(120) | YES  |     | NULL    |                |
| paese       | varchar(40)  | NO   |     | Italia  |                |
+-------------+--------------+------+-----+---------+----------------+
```

---

➡️ [Esercizi 02 – Livello intermedio](02-intermedio.md)
