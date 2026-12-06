# Esercizi di livello base – Raggruppamento e aggregazione

## Lo scenario: Biblioteca

Gli esercizi usano un secondo scenario, la **Biblioteca**, per non ripetere il Negozio. Crea le tabelle e inserisci i dati con gli script seguenti (MariaDB/MySQL). Il libro 9 non ha autore (`NULL`), l'autrice 5 non ha libri, il socio 4 non ha città, il socio 6 non ha prestiti, e alcuni prestiti non sono ancora restituiti (`data_restituzione` `NULL`).

```sql
CREATE DATABASE biblioteca CHARACTER SET utf8mb4;
USE biblioteca;

CREATE TABLE autori (
  id_autore INT AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(80) NOT NULL,
  nazione VARCHAR(40) NOT NULL
);
CREATE TABLE libri (
  id_libro INT AUTO_INCREMENT PRIMARY KEY,
  titolo VARCHAR(120) NOT NULL,
  id_autore INT NULL,
  genere VARCHAR(30) NOT NULL,
  anno INT NOT NULL,
  copie INT NOT NULL,
  FOREIGN KEY (id_autore) REFERENCES autori(id_autore)
);
CREATE TABLE soci (
  id_socio INT AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(80) NOT NULL,
  citta VARCHAR(50) NULL,
  data_iscrizione DATE NOT NULL
);
CREATE TABLE prestiti (
  id_prestito INT AUTO_INCREMENT PRIMARY KEY,
  id_libro INT NOT NULL,
  id_socio INT NOT NULL,
  data_prestito DATE NOT NULL,
  data_restituzione DATE NULL,
  FOREIGN KEY (id_libro) REFERENCES libri(id_libro),
  FOREIGN KEY (id_socio) REFERENCES soci(id_socio)
);

INSERT INTO autori (id_autore, nome, nazione) VALUES
(1,'Italo Calvino','Italia'),(2,'Umberto Eco','Italia'),(3,'Isaac Asimov','USA'),
(4,'Jane Austen','Regno Unito'),(5,'Elena Ferrante','Italia');

INSERT INTO libri (id_libro, titolo, id_autore, genere, anno, copie) VALUES
(1,'Il barone rampante',1,'Romanzo',1957,3),
(2,'Le città invisibili',1,'Romanzo',1972,2),
(3,'Il nome della rosa',2,'Giallo',1980,4),
(4,'Il pendolo di Foucault',2,'Romanzo',1988,2),
(5,'Io, robot',3,'Fantascienza',1950,3),
(6,'Fondazione',3,'Fantascienza',1951,2),
(7,'Orgoglio e pregiudizio',4,'Romanzo',1813,5),
(8,'Emma',4,'Romanzo',1815,1),
(9,'Breve storia del tempo',NULL,'Saggio',1988,2),
(10,'Cosmicomiche',1,'Fantascienza',1965,1);

INSERT INTO soci (id_socio, nome, citta, data_iscrizione) VALUES
(1,'Giorgio Neri','Torino','2022-09-01'),
(2,'Marta Fabbri','Milano','2022-10-15'),
(3,'Luigi Sala','Torino','2023-01-10'),
(4,'Irene Costa',NULL,'2023-02-20'),
(5,'Paola Riva','Milano','2023-03-05'),
(6,'Tommaso Villa','Roma','2023-04-12');

INSERT INTO prestiti (id_prestito, id_libro, id_socio, data_prestito, data_restituzione) VALUES
(1,1,1,'2024-01-08','2024-01-30'),
(2,3,1,'2024-01-20','2024-02-10'),
(3,3,2,'2024-02-02','2024-02-25'),
(4,5,2,'2024-02-12','2024-03-01'),
(5,7,3,'2024-02-18','2024-03-10'),
(6,3,3,'2024-03-05',NULL),
(7,5,4,'2024-03-11','2024-03-30'),
(8,1,5,'2024-03-20',NULL),
(9,7,5,'2024-04-02','2024-04-20'),
(10,6,1,'2024-04-09',NULL),
(11,3,5,'2024-04-15','2024-05-02'),
(12,10,2,'2024-05-06','2024-05-20'),
(13,8,3,'2024-05-14',NULL),
(14,3,4,'2024-05-30','2024-06-15');
```

Consegna: scrivi query compatibili con MariaDB/MySQL; ordina sempre i risultati per renderli deterministici. Le soluzioni sono in [appendici/soluzioni/07-raggruppamento-e-aggregazione.md](../../appendici/soluzioni/07-raggruppamento-e-aggregazione.md): consultale solo dopo aver tentato.

## Esercizio 1 – Riepilogo del catalogo

Con una sola query restituisci: il numero di libri, il numero totale di copie, l'anno del libro più antico e di quello più recente, l'anno medio di pubblicazione arrotondato a due decimali. Poi, con una seconda query, mostra per quanti libri `id_autore` è valorizzato e quanti autori diversi compaiono nei libri: spiega perché i due numeri sono diversi dal numero di libri.

## Esercizio 2 – Libri per genere

Per ogni genere mostra il numero di libri e il numero di copie complessive; ordina dal genere con più libri e, a parità, in ordine alfabetico di genere.

## Esercizio 3 – Soci per città

Mostra quanti soci ci sono per ogni città. I soci senza città devono comparire con l'etichetta `Non indicata`.
