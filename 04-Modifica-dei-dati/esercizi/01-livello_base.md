# Esercizi 01 – Livello base (INSERT e UPDATE semplici)

## Lo scenario: Biblioteca

Per gli esercizi usiamo un secondo scenario, **Biblioteca**, diverso dal Negozio online degli esempi. Carica lo script seguente in MariaDB/MySQL.

```mermaid
erDiagram
    AUTORI ||--o{ LIBRI : scrive
    LIBRI ||--o{ PRESTITI : "è prestato in"
    SOCI ||--o{ PRESTITI : richiede
```

```sql
DROP DATABASE IF EXISTS biblioteca;
CREATE DATABASE biblioteca CHARACTER SET utf8mb4;
USE biblioteca;

CREATE TABLE autori (
  id_autore INT AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(50) NOT NULL,
  cognome VARCHAR(50) NOT NULL,
  nazionalita VARCHAR(50) NULL
) ENGINE=InnoDB;

CREATE TABLE libri (
  id_libro INT AUTO_INCREMENT PRIMARY KEY,
  titolo VARCHAR(150) NOT NULL,
  id_autore INT NOT NULL,
  anno_pubblicazione INT NOT NULL,
  copie_disponibili INT NOT NULL DEFAULT 1 CHECK (copie_disponibili >= 0),
  isbn CHAR(13) NOT NULL UNIQUE,
  FOREIGN KEY (id_autore) REFERENCES autori(id_autore)
) ENGINE=InnoDB;

CREATE TABLE soci (
  id_socio INT AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(50) NOT NULL,
  cognome VARCHAR(50) NOT NULL,
  email VARCHAR(100) NOT NULL UNIQUE,
  data_iscrizione DATE NOT NULL,
  attivo TINYINT(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB;

CREATE TABLE prestiti (
  id_prestito INT AUTO_INCREMENT PRIMARY KEY,
  id_libro INT NOT NULL,
  id_socio INT NOT NULL,
  data_prestito DATE NOT NULL,
  data_restituzione DATE NULL, -- NULL = libro ancora in prestito
  FOREIGN KEY (id_libro) REFERENCES libri(id_libro),
  FOREIGN KEY (id_socio) REFERENCES soci(id_socio)
) ENGINE=InnoDB;

INSERT INTO autori (id_autore, nome, cognome, nazionalita) VALUES
(1,'Umberto','Eco','Italia'),(2,'Italo','Calvino','Italia'),
(3,'George','Orwell','Regno Unito'),(4,'Elena','Ferrante',NULL);

INSERT INTO libri (id_libro, titolo, id_autore, anno_pubblicazione, copie_disponibili, isbn) VALUES
(1,'Il nome della rosa',1,1980,3,'9788800000011'),
(2,'Il pendolo di Foucault',1,1988,2,'9788800000028'),
(3,'Il barone rampante',2,1957,2,'9788800000035'),
(4,'Le città invisibili',2,1972,1,'9788800000042'),
(5,'1984',3,1949,4,'9788800000059'),
(6,'La fattoria degli animali',3,1945,0,'9788800000066');

INSERT INTO soci (id_socio, nome, cognome, email, data_iscrizione, attivo) VALUES
(1,'Giorgio','Moretti','giorgio.moretti@mail.it','2024-01-10',1),
(2,'Marta','Colombo','marta.colombo@mail.it','2024-02-03',1),
(3,'Piero','Serra','piero.serra@mail.it','2024-02-20',1),
(4,'Ilaria','Fabbri','ilaria.fabbri@mail.it','2024-03-08',0),
(5,'Luigi','Sala','luigi.sala@mail.it','2024-03-15',0);

INSERT INTO prestiti (id_prestito, id_libro, id_socio, data_prestito, data_restituzione) VALUES
(1,1,1,'2024-03-01','2024-03-20'),
(2,5,1,'2024-04-02',NULL),
(3,3,2,'2024-04-10','2024-04-30'),
(4,5,3,'2024-05-05',NULL),
(5,2,2,'2024-05-12',NULL);
```

> **Nota:** ogni esercizio parte dal database **appena caricato** con questo script (ricaricalo prima di ciascuno), così i risultati non dipendono dagli esercizi precedenti. Le soluzioni sono in [Appendice – Soluzioni cap. 4](../../appendici/soluzioni/04-modifica-dei-dati.md).

---

## Esercizio 1.1 – Nuovo socio

Iscrivi la socia **Sofia Greco**, email `sofia.greco@mail.it`, data di iscrizione `2024-09-01`. Non specificare né l'id né la colonna `attivo`. Poi scrivi una `SELECT` che mostri id, nome, cognome e `attivo` della nuova socia e spiega perché `attivo` vale 1.

## Esercizio 1.2 – Un autore e tre libri

1. Inserisci l'autore **Primo Levi** (nazionalità Italia) e leggi con `LAST_INSERT_ID()` l'id generato.
2. Con **una sola** istruzione `INSERT` inserisci tre suoi libri, indicando l'id autore ottenuto:
   - *Se questo è un uomo* (1947, 2 copie, ISBN `9788800000073`)
   - *La tregua* (1963, 1 copia, ISBN `9788800000080`)
   - *Il sistema periodico* (1975, 1 copia, ISBN `9788800000097`)
3. Mostra id, titolo e anno dei libri di Levi, ordinati per id.

## Esercizio 1.3 – Correzioni sui dati

1. Il libro *La fattoria degli animali* (id 6) ha ricevuto 5 nuove copie: imposta `copie_disponibili` a 5 (una sola riga!).
2. Di Elena Ferrante non è nota la nazionalità: è Italiana. Aggiorna **tutti** gli autori con nazionalità mancante usando la condizione corretta per i `NULL`.
3. Spiega perché `WHERE nazionalita = NULL` non avrebbe modificato nulla.

---

➡️ [Livello intermedio](02-livello_intermedio.md)
