DROP DATABASE IF EXISTS negozio;
CREATE DATABASE negozio CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE negozio;

CREATE TABLE categorie (
  id_categoria INT AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(50) NOT NULL UNIQUE
) ENGINE=InnoDB;

CREATE TABLE clienti (
  id_cliente INT AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(50) NOT NULL,
  cognome VARCHAR(50) NOT NULL,
  email VARCHAR(100) NOT NULL UNIQUE,
  citta VARCHAR(50) NULL,
  data_iscrizione DATE NOT NULL
) ENGINE=InnoDB;

CREATE TABLE prodotti (
  id_prodotto INT AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(100) NOT NULL,
  id_categoria INT NULL,
  prezzo DECIMAL(8,2) NOT NULL CHECK (prezzo >= 0),
  giacenza INT NOT NULL DEFAULT 0 CHECK (giacenza >= 0),
  FOREIGN KEY (id_categoria) REFERENCES categorie(id_categoria)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE ordini (
  id_ordine INT AUTO_INCREMENT PRIMARY KEY,
  id_cliente INT NOT NULL,
  data_ordine DATE NOT NULL,
  stato ENUM('in_lavorazione','spedito','consegnato','annullato') NOT NULL DEFAULT 'in_lavorazione',
  FOREIGN KEY (id_cliente) REFERENCES clienti(id_cliente)
) ENGINE=InnoDB;

CREATE TABLE dettaglio_ordini (
  id_ordine INT NOT NULL,
  id_prodotto INT NOT NULL,
  quantita INT NOT NULL CHECK (quantita > 0),
  prezzo_unitario DECIMAL(8,2) NOT NULL,
  PRIMARY KEY (id_ordine, id_prodotto),
  FOREIGN KEY (id_ordine) REFERENCES ordini(id_ordine) ON DELETE CASCADE,
  FOREIGN KEY (id_prodotto) REFERENCES prodotti(id_prodotto)
) ENGINE=InnoDB;

CREATE TABLE recensioni (
  id_recensione INT AUTO_INCREMENT PRIMARY KEY,
  id_prodotto INT NOT NULL,
  id_cliente INT NOT NULL,
  voto TINYINT NOT NULL CHECK (voto BETWEEN 1 AND 5),
  commento VARCHAR(255) NULL,
  FOREIGN KEY (id_prodotto) REFERENCES prodotti(id_prodotto),
  FOREIGN KEY (id_cliente) REFERENCES clienti(id_cliente)
) ENGINE=InnoDB;

SOURCE negozio_dati.sql;
