# Esercizi – Livello base: join sulla Biblioteca

## Scenario Biblioteca

Gli esercizi di questo capitolo usano un secondo database, **Biblioteca**, diverso dal Negozio. Per eseguirli crea le tabelle e inserisci i dati seguenti.

```sql
CREATE TABLE autori (
  id_autore INT AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(50) NOT NULL, cognome VARCHAR(50) NOT NULL, nazione VARCHAR(50) NOT NULL
);
CREATE TABLE libri (
  id_libro INT AUTO_INCREMENT PRIMARY KEY,
  titolo VARCHAR(100) NOT NULL,
  id_autore INT NULL,                       -- NULL: autore non indicato
  anno INT NOT NULL, genere VARCHAR(30) NOT NULL, prezzo DECIMAL(6,2) NOT NULL,
  FOREIGN KEY (id_autore) REFERENCES autori(id_autore)
);
CREATE TABLE soci (
  id_socio INT AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(50) NOT NULL, cognome VARCHAR(50) NOT NULL,
  citta VARCHAR(50) NULL,
  id_presentatore INT NULL,                 -- socio che ha presentato il nuovo iscritto
  FOREIGN KEY (id_presentatore) REFERENCES soci(id_socio)
);
CREATE TABLE prestiti (
  id_prestito INT AUTO_INCREMENT PRIMARY KEY,
  id_libro INT NOT NULL, id_socio INT NOT NULL,
  data_prestito DATE NOT NULL,
  data_restituzione DATE NULL,              -- NULL: libro ancora in prestito
  FOREIGN KEY (id_libro) REFERENCES libri(id_libro),
  FOREIGN KEY (id_socio) REFERENCES soci(id_socio)
);

INSERT INTO autori VALUES (1,'Italo','Calvino','Italia'),(2,'Umberto','Eco','Italia'),
 (3,'Jane','Austen','Regno Unito'),(4,'Isaac','Asimov','Stati Uniti'),(5,'Elena','Ferrante','Italia');
INSERT INTO libri VALUES
 (1,'Il barone rampante',1,1957,'romanzo',12.00),(2,'Le città invisibili',1,1972,'romanzo',10.50),
 (3,'Il nome della rosa',2,1980,'giallo',15.00),(4,'Orgoglio e pregiudizio',3,1813,'romanzo',9.00),
 (5,'Io, robot',4,1950,'fantascienza',11.00),(6,'Fondazione',4,1951,'fantascienza',13.00),
 (7,'Manuale di bibliografia',NULL,2001,'saggio',20.00);
INSERT INTO soci VALUES (1,'Marta','Bassi','Torino',NULL),(2,'Luigi','Conte','Milano',1),
 (3,'Sofia','Dante','Torino',1),(4,'Enrico','Fabbri',NULL,2),(5,'Giada','Longo','Roma',NULL);
INSERT INTO prestiti VALUES
 (1,1,1,'2024-01-10','2024-01-24'),(2,3,1,'2024-02-01',NULL),(3,3,2,'2024-02-05','2024-02-19'),
 (4,5,2,'2024-03-01','2024-03-15'),(5,6,3,'2024-03-10',NULL),(6,1,3,'2024-04-02','2024-04-16'),
 (7,4,1,'2024-04-20','2024-05-04');
```

## Esercizio 1.1 – INNER JOIN

Elenca titolo del libro e cognome dell'autore, ordinati per `id_libro`. Quante righe ottieni? Perché non sono 7?

## Esercizio 1.2 – LEFT JOIN

Elenca **tutti** i libri con il cognome dell'autore; per i libri senza autore deve comparire `NULL`.

## Esercizio 1.3 – Righe orfane

Trova gli autori che non hanno nessun libro in catalogo.

---
Successivo: [02 – Livello intermedio](02-intermedio_join_e_sottoquery.md)
