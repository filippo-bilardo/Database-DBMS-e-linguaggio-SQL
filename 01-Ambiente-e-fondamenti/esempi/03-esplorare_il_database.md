# Esempio 03 – Esplorare il database con DESCRIBE e verificare i vincoli

**Livello:** Intermedio / Avanzato

## Traccia

Ispeziona la struttura delle tabelle `categorie` e `prodotti`, leggi i 3 prodotti più cari, poi verifica che il DBMS imponga i vincoli dichiarati nello schema.

## Soluzione

**Passo 1.** Struttura di `categorie`.

```sql
DESCRIBE categorie; -- colonne, tipi, NULL ammesso, chiave, default
```

```text
+--------------+-------------+------+-----+---------+----------------+
| Field        | Type        | Null | Key | Default | Extra          |
+--------------+-------------+------+-----+---------+----------------+
| id_categoria | int(11)     | NO   | PRI | NULL    | auto_increment |
| nome         | varchar(50) | NO   | UNI | NULL    |                |
+--------------+-------------+------+-----+---------+----------------+
2 rows in set (0.00 sec)
```

Lettura: `PRI` = chiave primaria; `UNI` = valori unici; `auto_increment` = il numero è assegnato dal server. (MySQL 8 mostra `int` senza `(11)`.)

**Passo 2.** Struttura di `prodotti`.

```sql
DESCRIBE prodotti;
```

```text
+--------------+--------------+------+-----+---------+----------------+
| Field        | Type         | Null | Key | Default | Extra          |
+--------------+--------------+------+-----+---------+----------------+
| id_prodotto  | int(11)      | NO   | PRI | NULL    | auto_increment |
| nome         | varchar(100) | NO   |     | NULL    |                |
| id_categoria | int(11)      | YES  | MUL | NULL    |                |
| prezzo       | decimal(8,2) | NO   |     | NULL    |                |
| giacenza     | int(11)      | NO   |     | 0       |                |
+--------------+--------------+------+-----+---------+----------------+
5 rows in set (0.00 sec)
```

`id_categoria` ammette `NULL` (prodotti senza categoria) e `MUL` indica che è una colonna indicizzata, qui per la chiave esterna.

**Passo 3.** I tre prodotti più cari.

```sql
SELECT nome, prezzo   -- due colonne
FROM prodotti         -- tabella
ORDER BY prezzo DESC  -- dal più caro
LIMIT 3;              -- solo 3 righe
```

```text
+---------------------+--------+
| nome                | prezzo |
+---------------------+--------+
| Notebook 15 pollici | 799.00 |
| Monitor 24 pollici  | 149.00 |
| Sedia ergonomica    | 129.00 |
+---------------------+--------+
3 rows in set (0.00 sec)
```

**Passo 4.** Il DBMS rifiuta dati non validi: prezzo negativo e categoria inesistente.

```sql
INSERT INTO prodotti (nome, id_categoria, prezzo, giacenza)
VALUES ('Prova', 1, -5, 1); -- viola CHECK (prezzo >= 0)
```

```text
ERROR 4025 (23000): CONSTRAINT `prodotti.prezzo` failed for `negozio`.`prodotti`
```

```sql
INSERT INTO prodotti (nome, id_categoria, prezzo, giacenza)
VALUES ('Prova', 99, 5, 1); -- la categoria 99 non esiste
```

```text
ERROR 1452 (23000): Cannot add or update a child row: a foreign key constraint fails (`negozio`.`prodotti`, CONSTRAINT `prodotti_ibfk_1` FOREIGN KEY (`id_categoria`) REFERENCES `categorie` (`id_categoria`) ON DELETE SET NULL ON UPDATE CASCADE)
```

**Passo 5.** Output verticale con `\G`.

```sql
SELECT * FROM categorie WHERE id_categoria = 1\G
```

```text
*************************** 1. row ***************************
id_categoria: 1
        nome: Informatica
1 row in set (0.00 sec)
```

## Perché funziona

Lo schema dichiara regole (tipi, `CHECK`, chiavi esterne) e il DBMS le impone: nessuna applicazione può aggirarle. Nel [capitolo 3](../../03-DDL-e-integrita-referenziale/README.md) imparerai a scriverle tu.
