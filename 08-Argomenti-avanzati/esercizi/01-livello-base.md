# Esercizi 01 – Livello base (viste e transazioni)

## Scenario: Biblioteca

Per gli esercizi di questo capitolo usiamo un secondo scenario, la **Biblioteca**. Esegui lo script seguente per crearlo (vale anche per i file `02` e `03`).

```sql
CREATE DATABASE biblioteca CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE biblioteca;

CREATE TABLE autori (
  id_autore INT AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(50) NOT NULL,
  cognome VARCHAR(50) NOT NULL,
  nazione VARCHAR(50) NOT NULL
) ENGINE=InnoDB;

CREATE TABLE libri (
  id_libro INT AUTO_INCREMENT PRIMARY KEY,
  titolo VARCHAR(150) NOT NULL,
  id_autore INT NOT NULL,
  anno INT NOT NULL,
  copie_totali INT NOT NULL CHECK (copie_totali >= 0),
  copie_disponibili INT NOT NULL CHECK (copie_disponibili >= 0),
  FOREIGN KEY (id_autore) REFERENCES autori(id_autore)
) ENGINE=InnoDB;

CREATE TABLE soci (
  id_socio INT AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(50) NOT NULL,
  cognome VARCHAR(50) NOT NULL,
  email VARCHAR(100) NOT NULL UNIQUE,
  citta VARCHAR(50) NULL,
  data_iscrizione DATE NOT NULL
) ENGINE=InnoDB;

CREATE TABLE prestiti (
  id_prestito INT AUTO_INCREMENT PRIMARY KEY,
  id_libro INT NOT NULL,
  id_socio INT NOT NULL,
  data_prestito DATE NOT NULL,
  data_restituzione DATE NULL,            -- NULL = prestito ancora aperto
  FOREIGN KEY (id_libro) REFERENCES libri(id_libro),
  FOREIGN KEY (id_socio) REFERENCES soci(id_socio)
) ENGINE=InnoDB;

INSERT INTO autori VALUES
(1,'Italo','Calvino','Italia'),(2,'Umberto','Eco','Italia'),
(3,'George','Orwell','Regno Unito'),(4,'Jane','Austen','Regno Unito');

INSERT INTO libri VALUES
(1,'Il barone rampante',1,1957,3,2),
(2,'Se una notte d''inverno un viaggiatore',1,1979,2,2),
(3,'Il nome della rosa',2,1980,4,3),
(4,'1984',3,1949,5,4),
(5,'La fattoria degli animali',3,1945,2,0),
(6,'Orgoglio e pregiudizio',4,1813,3,3),
(7,'Il pendolo di Foucault',2,1988,1,1);

INSERT INTO soci VALUES
(1,'Giorgia','Marchi','giorgia.marchi@mail.it','Torino','2024-01-10'),
(2,'Matteo','Fontana','matteo.fontana@mail.it','Milano','2024-02-15'),
(3,'Sofia','Riva','sofia.riva@mail.it',NULL,'2024-03-01'),
(4,'Luca','Serra','luca.serra@mail.it','Torino','2024-04-20'),
(5,'Marta','Villa','marta.villa@mail.it','Roma','2024-05-05');

INSERT INTO prestiti VALUES
(1,1,1,'2024-09-02','2024-09-20'),(2,3,2,'2024-09-05',NULL),
(3,4,1,'2024-09-10','2024-10-01'),(4,5,3,'2024-09-12',NULL),
(5,5,4,'2024-09-15',NULL),(6,4,5,'2024-09-18',NULL),
(7,1,2,'2024-10-02',NULL);
```

`copie_disponibili` = `copie_totali` − numero di prestiti aperti (con `data_restituzione IS NULL`).

---

## Esercizio 1 – Vista dei libri disponibili

Crea la vista `v_libri_disponibili` con le colonne `titolo`, `autore` (cognome) e `copie_disponibili`, limitata ai libri con almeno una copia disponibile. Poi scrivi la query che la interroga mostrando i risultati in ordine alfabetico di titolo.

## Esercizio 2 – Vista per la privacy

La segreteria deve vedere i soci senza l'indirizzo email. Crea `v_soci_pubblica` con `id_socio`, `nome`, `cognome`, `citta`. Scrivi la query che estrae da essa i soci di Torino. Spiega a parole perché una vista è preferibile a una copia della tabella.

## Esercizio 3 – Prestito atomico

Il socio 3 (Sofia Riva) prende in prestito il libro 6 (*Orgoglio e pregiudizio*) il `2024-10-10`. Scrivi la transazione che inserisce il prestito **e** decrementa `copie_disponibili`, confermandola con `COMMIT`. Quali proprietà ACID entrano in gioco e perché le due istruzioni non vanno eseguite in autocommit?

## Esercizio 4 – Annullare un errore

Dopo `START TRANSACTION` esegui per sbaglio `UPDATE libri SET copie_disponibili = 0;` (senza `WHERE`). Come ripristini la situazione? Che cosa sarebbe successo se avessi lasciato attivo l'autocommit?

---
➡️ [Livello intermedio](02-livello-intermedio.md) · ⬆️ [README del capitolo](../README.md)
