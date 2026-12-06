# Esercizi 03 – Livello avanzato (scenario Biblioteca)

Si parte dallo schema completo (`autori`, `soci`, `libri`, `prestiti`) degli esercizi precedenti, popolato così:

```sql
INSERT INTO autori (id_autore, nome, cognome, nazionalita) VALUES
(1,'Umberto','Eco','Italia'),(2,'Italo','Calvino','Italia'),(3,'George','Orwell','Regno Unito');

INSERT INTO soci (id_socio, nome, cognome, email, data_iscrizione) VALUES
(1,'Giulia','Neri','giulia.neri@mail.it','2023-09-01'),
(2,'Marco','Villa','marco.villa@mail.it','2023-10-12');

INSERT INTO libri (id_libro, titolo, isbn, anno_pubblicazione, id_autore, copie_totali, copie_disponibili) VALUES
(1,'Il nome della rosa','9788845292613',1980,1,3,2),
(2,'Il barone rampante','9788804668787',1957,2,2,2),
(3,'1984','9780451524935',1949,3,4,3),
(4,'Antologia di racconti','9788800000001',NULL,NULL,1,1);

INSERT INTO prestiti (id_prestito, id_libro, id_socio, data_prestito, data_scadenza, data_restituzione) VALUES
(1,1,1,'2024-03-01','2024-03-31',NULL),
(2,3,1,'2024-03-05','2024-04-04','2024-03-20'),
(3,3,2,'2024-04-01','2024-05-01',NULL);
```

## Esercizio 3.1 – Prevedere gli effetti delle azioni referenziali

Esegui **in sequenza** (ciascuna istruzione sul risultato della precedente) le istruzioni seguenti. Prima di lanciarle, prevedi per ognuna se riesce o fallisce (con codice d'errore) e cosa cambia; poi verifica con `SELECT id_libro, titolo, id_autore FROM libri ORDER BY id_libro;` e `SELECT COUNT(*) FROM prestiti;`.

```sql
DELETE FROM autori WHERE id_autore = 3;
DELETE FROM libri WHERE id_libro = 1;
DELETE FROM soci WHERE id_socio = 2;
UPDATE autori SET id_autore = 20 WHERE id_autore = 2;
INSERT INTO prestiti (id_libro, id_socio, data_prestito, data_scadenza)
VALUES (99, 1, '2024-05-01', '2024-05-31');
```

## Esercizio 3.2 – Relazione molti-a-molti

Un libro può avere più autori e un autore più libri. Modifica lo schema: crea la tabella ponte `libri_autori` (chiave primaria composta, due chiavi esterne con `ON DELETE CASCADE` da entrambi i lati), travasa i dati esistenti con un `INSERT ... SELECT` dalla colonna `libri.id_autore` (escludendo i `NULL`) e infine elimina la colonna `libri.id_autore` insieme alla sua chiave esterna. Indica quale nome ha la FK e come lo scopri (`SHOW CREATE TABLE`).

## Esercizio 3.3 – DELETE, TRUNCATE, DROP

La biblioteca vuole azzerare i prestiti di prova.

1. Spiega perché `TRUNCATE TABLE libri;` fallisce e con quale errore.
2. Scrivi la sequenza corretta per svuotare **solo** `prestiti` in modo che il successivo prestito riparta dall'id 1, e spiega la differenza rispetto a `DELETE FROM prestiti;` (considera i dati iniziali riportati sopra).
3. Scrivi la sequenza di `DROP TABLE` che elimina l'intero schema senza errori di integrità e senza usare `SET FOREIGN_KEY_CHECKS = 0`.

## Esercizio 3.4 – Progetta tu le azioni referenziali

Per ciascun caso scegli `RESTRICT`, `CASCADE` o `SET NULL` per `ON DELETE` e motiva (storico, privacy, coerenza):

| Caso | Padre → figlio |
|---|---|
| a | `soci` → `prestiti` |
| b | `libri` → `prestiti` |
| c | `autori` → `libri` |
| d | `libri` → `libri_autori` (tabella ponte) |
| e | `soci` → `tessere_digitali` (una tessera per socio, senza senso fuori dal socio) |

Aggiungi infine un vincolo `CHECK` che impedisca prestiti con durata superiore a 60 giorni (suggerimento: `DATEDIFF`; verifica se la tua versione di MySQL/MariaDB lo accetta).

---

⬅️ [Esercizi 02](02-intermedio.md) · 📘 [Soluzioni](../../appendici/soluzioni/03-ddl-e-integrita-referenziale.md)
