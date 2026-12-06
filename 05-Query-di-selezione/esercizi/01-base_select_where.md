# Esercizi 01 – Livello base: SELECT, WHERE, ORDER BY

## Scenario: la Biblioteca

Per gli esercizi usiamo un secondo database, **Biblioteca** (autori, libri, soci, prestiti). Crea e popola le tabelle con lo script seguente (MySQL/MariaDB); vale per tutti e tre i file di esercizi.

```sql
CREATE DATABASE biblioteca CHARACTER SET utf8mb4;
USE biblioteca;

CREATE TABLE autori (
  id_autore INT AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(50) NOT NULL,
  cognome VARCHAR(50) NOT NULL,
  nazione VARCHAR(50) NULL
);
CREATE TABLE libri (
  id_libro INT AUTO_INCREMENT PRIMARY KEY,
  titolo VARCHAR(100) NOT NULL,
  id_autore INT NULL,
  anno_pubblicazione INT NOT NULL,
  genere VARCHAR(30) NULL,
  pagine INT NOT NULL,
  copie_disponibili INT NOT NULL DEFAULT 0,
  FOREIGN KEY (id_autore) REFERENCES autori(id_autore)
);
CREATE TABLE soci (
  id_socio INT AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(50) NOT NULL,
  cognome VARCHAR(50) NOT NULL,
  citta VARCHAR(50) NULL,
  data_iscrizione DATE NOT NULL,
  email VARCHAR(100) NOT NULL UNIQUE
);
CREATE TABLE prestiti (
  id_prestito INT AUTO_INCREMENT PRIMARY KEY,
  id_libro INT NOT NULL,
  id_socio INT NOT NULL,
  data_prestito DATE NOT NULL,
  data_scadenza DATE NOT NULL,
  data_restituzione DATE NULL,
  FOREIGN KEY (id_libro) REFERENCES libri(id_libro),
  FOREIGN KEY (id_socio) REFERENCES soci(id_socio)
);

INSERT INTO autori VALUES
(1,'Italo','Calvino','Italia'),(2,'Umberto','Eco','Italia'),(3,'Elena','Ferrante','Italia'),
(4,'George','Orwell','Regno Unito'),(5,'Jane','Austen','Regno Unito'),(6,'Haruki','Murakami','Giappone'),
(7,'Isaac','Asimov','Stati Uniti'),(8,'Autore','Ignoto',NULL);

INSERT INTO libri VALUES
(1,'Il barone rampante',1,1957,'romanzo',304,3),(2,'Le città invisibili',1,1972,'romanzo',176,2),
(3,'Il nome della rosa',2,1980,'giallo',503,4),(4,'Il pendolo di Foucault',2,1988,'romanzo',640,0),
(5,'L''amica geniale',3,2011,'romanzo',331,5),(6,'1984',4,1949,'distopia',328,2),
(7,'La fattoria degli animali',4,1945,'distopia',141,0),(8,'Orgoglio e pregiudizio',5,1813,'classico',432,3),
(9,'Norwegian Wood',6,1987,'romanzo',389,1),(10,'Fondazione',7,1951,'fantascienza',255,2),
(11,'Dizionario di informatica',NULL,2005,NULL,820,1),(12,'Io, robot',7,1950,'fantascienza',253,0);

INSERT INTO soci VALUES
(1,'Giorgio','Mancini','Bologna','2021-09-01','giorgio.mancini@mail.it'),
(2,'Francesca','Leone','Firenze','2022-01-10','francesca.leone@mail.it'),
(3,'Matteo','Fontana',NULL,'2022-03-15','matteo.fontana@mail.it'),
(4,'Silvia','Costa','Bologna','2022-09-20','silvia.costa@mail.it'),
(5,'Andrea','Moretti','Padova','2023-02-02','andrea.moretti@mail.it'),
(6,'Laura','Mancini','Firenze','2023-05-18','laura.mancini@mail.it'),
(7,'Davide','Barbieri',NULL,'2023-10-09','davide.barbieri@mail.it'),
(8,'Marta','Riva','Bologna','2024-01-12','marta.riva@mail.it');

INSERT INTO prestiti VALUES
(1,1,1,'2024-01-10','2024-02-09','2024-02-01'),(2,3,2,'2024-01-15','2024-02-14','2024-02-20'),
(3,6,1,'2024-02-05','2024-03-06','2024-03-01'),(4,5,4,'2024-02-12','2024-03-13','2024-03-10'),
(5,3,5,'2024-03-01','2024-03-31',NULL),(6,9,6,'2024-03-10','2024-04-09','2024-04-05'),
(7,2,1,'2024-03-20','2024-04-19',NULL),(8,8,2,'2024-04-02','2024-05-02','2024-05-15'),
(9,10,7,'2024-04-15','2024-05-15','2024-05-10'),(10,1,4,'2024-05-06','2024-06-05',NULL);
```

Nota: in `libri` il «Dizionario di informatica» non ha autore né genere (`NULL`); due soci non hanno la città. Le soluzioni sono in [appendici/soluzioni/05-query-di-selezione.md](../../appendici/soluzioni/05-query-di-selezione.md).

---

## Esercizio 1.1 – Elenco ordinato

Mostra il titolo e l'anno di pubblicazione di tutti i libri, dal più recente al più vecchio; a parità di anno, in ordine alfabetico di titolo.

## Esercizio 1.2 – Libri voluminosi

Mostra titolo e numero di pagine dei libri con più di 400 pagine, dal più lungo al più breve.

## Esercizio 1.3 – Soci di due città

Mostra, in un'unica colonna chiamata `socio`, nome e cognome (separati da uno spazio) dei soci che abitano a Bologna o a Firenze, insieme alla città. Ordina per cognome e poi per nome.

## Esercizio 1.4 – Generi presenti

Elenca i generi letterari presenti in catalogo, senza ripetizioni e senza il valore mancante, in ordine alfabetico.

---

➡️ Prossimo: [02 – Livello intermedio](02-intermedio_null_in_limit.md)
