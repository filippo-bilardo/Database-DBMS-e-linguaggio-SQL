INSERT INTO categorie (id_categoria, nome) VALUES
(1,'Informatica'),(2,'Libri'),(3,'Casa'),(4,'Sport'),(5,'Giochi');

INSERT INTO clienti (id_cliente, nome, cognome, email, citta, data_iscrizione) VALUES
(1,'Anna','Rossi','anna.rossi@mail.it','Torino','2023-01-15'),
(2,'Marco','Bianchi','marco.bianchi@mail.it','Milano','2023-02-20'),
(3,'Luca','Verdi','luca.verdi@mail.it','Torino','2023-03-05'),
(4,'Sara','Neri','sara.neri@mail.it','Roma','2023-03-18'),
(5,'Giulia','Russo','giulia.russo@mail.it',NULL,'2023-04-02'),
(6,'Paolo','Ferrari','paolo.ferrari@mail.it','Milano','2023-05-11'),
(7,'Elena','Gallo','elena.gallo@mail.it','Napoli','2023-06-21'),
(8,'Davide','Conti','davide.conti@mail.it','Torino','2023-07-07'),
(9,'Chiara','Marino','chiara.marino@mail.it',NULL,'2023-08-30'),
(10,'Franco','Greco','franco.greco@mail.it','Roma','2023-09-14'),
(11,'Anna','Bruno','anna.bruno@mail.it','Napoli','2023-10-01'),
(12,'Marco','Rossi','marco.rossi@mail.it','Torino','2023-11-23');

INSERT INTO prodotti (id_prodotto, nome, id_categoria, prezzo, giacenza) VALUES
(1,'Notebook 15 pollici',1,799.00,10),
(2,'Mouse wireless',1,19.90,50),
(3,'Tastiera meccanica',1,59.90,25),
(4,'Monitor 24 pollici',1,149.00,0),
(5,'Introduzione a SQL',2,29.90,40),
(6,'Romanzo giallo',2,12.50,60),
(7,'Manuale di Python',2,34.00,15),
(8,'Lampada da scrivania',3,24.90,30),
(9,'Sedia ergonomica',3,129.00,8),
(10,'Pallone da calcio',4,19.90,45),
(11,'Racchetta da tennis',4,89.00,12),
(12,'Zaino da trekking',4,64.50,0),
(13,'Cavo USB-C',1,7.90,200),
(14,'Cuffie bluetooth',1,49.90,35),
(15,'Poster vintage',NULL,9.90,100);

INSERT INTO ordini (id_ordine, id_cliente, data_ordine, stato) VALUES
(1,1,'2024-01-10','consegnato'),
(2,1,'2024-02-14','consegnato'),
(3,2,'2024-02-20','consegnato'),
(4,3,'2024-03-03','spedito'),
(5,4,'2024-03-15','consegnato'),
(6,2,'2024-03-28','annullato'),
(7,5,'2024-04-05','consegnato'),
(8,6,'2024-04-18','spedito'),
(9,1,'2024-05-02','in_lavorazione'),
(10,7,'2024-05-09','consegnato'),
(11,8,'2024-05-21','in_lavorazione'),
(12,3,'2024-06-01','consegnato'),
(13,10,'2024-06-12','spedito'),
(14,4,'2024-06-20','in_lavorazione'),
(15,6,'2024-07-01','consegnato');

INSERT INTO dettaglio_ordini (id_ordine, id_prodotto, quantita, prezzo_unitario) VALUES
(1,1,1,799.00),(1,2,2,19.90),
(2,5,1,29.90),(2,6,3,12.50),
(3,3,1,59.90),(3,13,2,7.90),
(4,9,1,129.00),
(5,10,2,19.90),(5,11,1,89.00),
(6,14,1,49.90),
(7,7,1,34.00),(7,8,1,24.90),
(8,1,1,799.00),(8,3,1,59.90),(8,14,1,49.90),
(9,5,2,29.90),
(10,8,2,24.90),(10,2,1,19.90),
(11,13,5,7.90),
(12,11,1,89.00),(12,6,1,12.50),
(13,2,1,19.90),(13,14,2,49.90),
(14,5,1,29.90),(14,7,1,34.00),
(15,9,1,129.00),(15,13,1,7.90);

INSERT INTO recensioni (id_recensione, id_prodotto, id_cliente, voto, commento) VALUES
(1,1,1,5,'Veloce e leggero'),
(2,1,6,4,NULL),
(3,2,1,3,'Funziona ma scatta'),
(4,5,1,5,'Chiaro e completo'),
(5,5,4,4,NULL),
(6,9,3,5,'Molto comoda'),
(7,14,6,2,'Batteria scarsa'),
(8,14,10,4,NULL),
(9,11,3,3,NULL),
(10,6,3,5,'Appassionante');
