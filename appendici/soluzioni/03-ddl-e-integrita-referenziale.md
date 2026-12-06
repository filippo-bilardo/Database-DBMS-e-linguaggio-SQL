# Soluzioni – Capitolo 03: DDL e integrità referenziale

Le soluzioni usano lo scenario **Biblioteca** descritto negli [esercizi](../../03-DDL-e-integrita-referenziale/esercizi/01-base.md). Le tracce sono in [base](../../03-DDL-e-integrita-referenziale/esercizi/01-base.md), [intermedio](../../03-DDL-e-integrita-referenziale/esercizi/02-intermedio.md) e [avanzato](../../03-DDL-e-integrita-referenziale/esercizi/03-avanzato.md).

---

## Esercizio 1.1

```sql
DROP DATABASE IF EXISTS biblioteca;                 -- niente errore se non esiste: script rieseguibile
CREATE DATABASE biblioteca
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;  -- UTF-8 completo (4 byte)
USE biblioteca;
```

`IF EXISTS` evita l'errore `ERROR 1008 (HY000): Can't drop database 'biblioteca'; database doesn't exist` alla prima esecuzione. `utf8` di MySQL è in realtà `utf8mb3`: copre solo 3 byte per carattere e non memorizza emoji né molti ideogrammi; `utf8mb4` è UTF-8 completo.

## Esercizio 1.2

```sql
CREATE TABLE autori (
  id_autore INT AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(50) NOT NULL,
  cognome VARCHAR(50) NOT NULL,
  nazionalita VARCHAR(40) NULL                       -- facoltativa
) ENGINE=InnoDB;

CREATE TABLE soci (
  id_socio INT AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(50) NOT NULL,
  cognome VARCHAR(50) NOT NULL,
  email VARCHAR(100) NOT NULL UNIQUE,                -- un'email = un socio
  data_iscrizione DATE NOT NULL,
  attivo BOOLEAN NOT NULL DEFAULT TRUE               -- alias di TINYINT(1), default 1
) ENGINE=InnoDB;
```

## Esercizio 1.3

| Attributo | Tipo | Motivazione |
|---|---|---|
| (a) ISBN | `CHAR(13)` | codice di lunghezza fissa, non numerico in senso aritmetico; un `INT` perderebbe gli zeri iniziali (e 13 cifre eccedono l'`INT`) |
| (b) Anno | `SMALLINT` (oppure `YEAR`) | basta un intero a 2 byte; `YEAR` copre solo 1901–2155 |
| (c) Scadenza | `DATE` | solo giorno; garantisce date valide e permette `DATEDIFF` |
| (d) Copie | `SMALLINT UNSIGNED` (o `INT`) | piccolo intero non negativo |
| (e) Multa | `DECIMAL(5,2)` | importo in denaro: precisione esatta |
| (f) Stato socio | `ENUM('attivo','sospeso','cessato')` | insieme chiuso di valori; alternativa: tabella di decodifica + FK |

## Esercizio 1.4

```sql
CREATE TABLE editori (
  id_editore INT AUTO_INCREMENT PRIMARY KEY,
  ragione VARCHAR(80) NOT NULL UNIQUE,
  sito_web VARCHAR(120) NULL,
  paese VARCHAR(40) NOT NULL DEFAULT 'Italia'
) ENGINE=InnoDB;
```

Ammette `NULL` solo `sito_web` (colonna `Null = YES`). `Key = UNI` su `ragione` indica `UNIQUE`; `PRI` la chiave primaria.

---

## Esercizio 2.1

Ordine: `autori` e `soci` (indipendenti) → `libri` → `prestiti`.

```sql
CREATE TABLE libri (
  id_libro INT AUTO_INCREMENT PRIMARY KEY,
  titolo VARCHAR(150) NOT NULL,
  isbn CHAR(13) NOT NULL UNIQUE,
  anno_pubblicazione SMALLINT NULL,
  id_autore INT NULL,                                -- NULL ammesso: richiesto da SET NULL
  copie_totali INT NOT NULL DEFAULT 1,
  copie_disponibili INT NOT NULL,
  CONSTRAINT chk_copie_totali CHECK (copie_totali >= 1),
  CONSTRAINT chk_copie_disp   CHECK (copie_disponibili >= 0),
  CONSTRAINT chk_copie        CHECK (copie_disponibili <= copie_totali),
  CONSTRAINT fk_libri_autori FOREIGN KEY (id_autore)
    REFERENCES autori (id_autore)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE prestiti (
  id_prestito INT AUTO_INCREMENT PRIMARY KEY,
  id_libro INT NOT NULL,
  id_socio INT NOT NULL,
  data_prestito DATE NOT NULL,
  data_scadenza DATE NOT NULL,
  data_restituzione DATE NULL,                       -- NULL = libro ancora fuori
  CONSTRAINT chk_scadenza CHECK (data_scadenza >= data_prestito),
  CONSTRAINT fk_prestiti_libri FOREIGN KEY (id_libro)
    REFERENCES libri (id_libro) ON DELETE RESTRICT,  -- esplicito: equivale al default
  CONSTRAINT fk_prestiti_soci FOREIGN KEY (id_socio)
    REFERENCES soci (id_socio) ON DELETE RESTRICT
) ENGINE=InnoDB;
```

Nota: in MySQL un `CHECK` non può usare una colonna coinvolta in un'azione referenziale `SET NULL`/`CASCADE`; qui i `CHECK` non toccano `id_autore`, quindi sono ammessi.

## Esercizio 2.2

```sql
ALTER TABLE soci ADD COLUMN telefono VARCHAR(20) NULL AFTER email;                       -- 1
ALTER TABLE libri ADD COLUMN genere
  ENUM('narrativa','saggistica','ragazzi','fumetti') NOT NULL DEFAULT 'narrativa';       -- 2
ALTER TABLE prestiti ADD COLUMN multa DECIMAL(5,2) NOT NULL DEFAULT 0,
  ADD CONSTRAINT chk_multa CHECK (multa >= 0);                                           -- 3
ALTER TABLE soci MODIFY COLUMN cognome VARCHAR(80) NOT NULL;                             -- 4
ALTER TABLE soci DROP COLUMN telefono;                                                   -- 5
```

Il punto 4 richiede di **ripetere** `NOT NULL`: `MODIFY` ridefinisce la colonna per intero e ciò che non è indicato torna al default (nullabile).

## Esercizio 2.3

| | Esito | Errore | Correzione |
|---|---|---|---|
| a | Fallisce | `ERROR 1062 (23000): Duplicate entry 'giulia.neri@mail.it' for key 'email'` | usare un'email diversa (o aggiornare il socio esistente) |
| b | Fallisce | `ERROR 1452 (23000): Cannot add or update a child row: a foreign key constraint fails (...)` | il libro 7 non esiste: usare un `id_libro` valido |
| c | Fallisce | `ERROR 3819 (HY000): Check constraint 'chk_copie' is violated.` (MariaDB: `` ERROR 4025 (23000): CONSTRAINT `chk_copie` failed for `biblioteca`.`libri` ``) | `copie_disponibili` ≤ `copie_totali` |
| d | Fallisce | MariaDB: `` ERROR 1005 (HY000): Can't create table `biblioteca`.`recensioni_libri` (errno: 150 "Foreign key constraint is incorrectly formed") ``; MySQL 8: `ERROR 3780` (colonne incompatibili) | `id_libro` deve essere `INT` come `libri.id_libro` |
| e | Fallisce | `ERROR 1451 (23000): Cannot delete or update a parent row: a foreign key constraint fails (...)` | registrare/eliminare prima i prestiti del libro (o non eliminare il libro) |

---

## Esercizio 3.1

Risultati in sequenza:

1. `DELETE FROM autori WHERE id_autore = 3;` → **riesce**; `ON DELETE SET NULL`: il libro 3 (*1984*) resta con `id_autore` `NULL`.
2. `DELETE FROM libri WHERE id_libro = 1;` → **`ERROR 1451`**: il libro ha il prestito 1 (`RESTRICT`).
3. `DELETE FROM soci WHERE id_socio = 2;` → **`ERROR 1451`**: il socio 2 ha il prestito 3.
4. `UPDATE autori SET id_autore = 20 WHERE id_autore = 2;` → **riesce**; `ON UPDATE CASCADE` porta `libri.id_autore` del libro 2 a 20.
5. `INSERT INTO prestiti ... (99, 1, ...)` → **`ERROR 1452`**: il libro 99 non esiste.

Verifica:

```sql
SELECT id_libro, titolo, id_autore FROM libri ORDER BY id_libro;
SELECT COUNT(*) FROM prestiti;
```

```text
+----------+-----------------------+-----------+
| id_libro | titolo                | id_autore |
+----------+-----------------------+-----------+
|        1 | Il nome della rosa    |         1 |
|        2 | Il barone rampante    |        20 |
|        3 | 1984                  |      NULL |
|        4 | Antologia di racconti |      NULL |
+----------+-----------------------+-----------+
4 rows in set (0.00 sec)

+----------+
| COUNT(*) |
+----------+
|        3 |
+----------+
1 row in set (0.00 sec)
```

## Esercizio 3.2

```sql
CREATE TABLE libri_autori (
  id_libro INT NOT NULL,
  id_autore INT NOT NULL,
  PRIMARY KEY (id_libro, id_autore),                 -- una coppia compare una sola volta
  CONSTRAINT fk_la_libri  FOREIGN KEY (id_libro)  REFERENCES libri (id_libro)   ON DELETE CASCADE,
  CONSTRAINT fk_la_autori FOREIGN KEY (id_autore) REFERENCES autori (id_autore) ON DELETE CASCADE
) ENGINE=InnoDB;

INSERT INTO libri_autori (id_libro, id_autore)       -- travaso dei dati esistenti
SELECT id_libro, id_autore FROM libri WHERE id_autore IS NOT NULL;

SHOW CREATE TABLE libri\G                            -- rivela il nome della FK
ALTER TABLE libri
  DROP FOREIGN KEY fk_libri_autori,                  -- nome dato nell'esercizio 2.1 (se automatico: libri_ibfk_1)
  DROP COLUMN id_autore;                             -- la FK va tolta prima (o nello stesso ALTER) della colonna
```

Senza nome esplicito il DBMS genera `libri_ibfk_1`, visibile nella riga `CONSTRAINT ... FOREIGN KEY` di `SHOW CREATE TABLE`. Partendo dai dati dell'esercizio (senza le modifiche di 3.1) i libri con autore sono 3, quindi la tabella ponte riceve 3 righe.

## Esercizio 3.3

1. `TRUNCATE TABLE libri;` → `ERROR 1701 (42000): Cannot truncate a table referenced in a foreign key constraint (...)`: `libri` è padre di `prestiti`. `TRUNCATE` non verifica riga per riga e rifiuta qualunque tabella referenziata, anche se i figli fossero vuoti.
2. `prestiti` non è referenziata da nessuno, quindi:

```sql
TRUNCATE TABLE prestiti;       -- svuota e azzera AUTO_INCREMENT: il prossimo id è 1
```

   `DELETE FROM prestiti;` elimina riga per riga (più lento, annullabile con `ROLLBACK`, attiva trigger) e **non** azzera il contatore: con i dati iniziali il prossimo prestito avrebbe id 4 (o più, se nel frattempo qualche `INSERT` fallito ha consumato valori del contatore, come nell'esercizio 3.1). Per riavviare il contatore dopo un `DELETE` serve `ALTER TABLE prestiti AUTO_INCREMENT = 1;`.
3. Prima i figli, poi i padri:

```sql
DROP TABLE prestiti;
DROP TABLE libri_autori;      -- se creata nell'esercizio 3.2
DROP TABLE libri;
DROP TABLE soci;
DROP TABLE autori;
```

## Esercizio 3.4

| Caso | `ON DELETE` | Motivazione |
|---|---|---|
| a `soci` → `prestiti` | `RESTRICT` | lo storico dei prestiti ha valore (statistiche, multe); per "cancellare" un socio si usa `attivo = 0` |
| b `libri` → `prestiti` | `RESTRICT` | non si elimina un libro con prestiti registrati |
| c `autori` → `libri` | `SET NULL` | il libro esiste indipendentemente dall'autore; richiede `id_autore` nullable |
| d `libri` → `libri_autori` | `CASCADE` | la riga ponte non ha significato senza il libro |
| e `soci` → `tessere_digitali` | `CASCADE` | la tessera dipende interamente dal socio (composizione) |

Vincolo sulla durata:

```sql
ALTER TABLE prestiti
  ADD CONSTRAINT chk_durata CHECK (DATEDIFF(data_scadenza, data_prestito) <= 60);
```

`DATEDIFF` è una funzione deterministica e quindi ammessa nei `CHECK` di MariaDB ≥ 10.2 e MySQL ≥ 8.0.16 (funzioni non deterministiche come `NOW()` o `CURDATE()` non lo sono). Se `data_scadenza` è `NULL` il `CHECK` risulta sconosciuto e la riga è accettata: qui la colonna è `NOT NULL`.
