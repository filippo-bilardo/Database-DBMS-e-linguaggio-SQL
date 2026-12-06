# Esempio 01 – Prima sessione con il client mysql

**Livello:** Base

## Traccia

Dopo aver installato MariaDB, collegati con il client, carica lo script `negozio_schema.sql`, esplora il database e fai una prima interrogazione.

## Soluzione

**Passo 1.** Entra nella cartella degli script (lo script usa un percorso relativo) e avvia il client.

```bash
cd database-esempio
mysql -u studente -p
```

```text
Enter password: ********
Welcome to the MariaDB monitor.  Commands end with ; or \g.

MariaDB [(none)]>
```

**Passo 2.** Elenco dei database. (L'output dipende dal tuo server: `negozio` non c'è ancora.)

```sql
SHOW DATABASES; -- elenca i database visibili all'utente
```

```text
+--------------------+
| Database           |
+--------------------+
| information_schema |
| mysql              |
| performance_schema |
| sys                |
+--------------------+
4 rows in set (0.00 sec)
```

**Passo 3.** Carica lo script. Crea il database `negozio`, lo seleziona (`USE`), crea le tabelle e inserisce i dati.

```sql
source negozio_schema.sql -- esegue il file; mostra "Query OK" per ogni istruzione
```

```text
Query OK, 0 rows affected (0.01 sec)
Query OK, 1 row affected (0.00 sec)
Database changed
Query OK, 0 rows affected (0.02 sec)
...
Query OK, 10 rows affected (0.00 sec)
Records: 10  Duplicates: 0  Warnings: 0
...
```

(Con la clausola `DROP DATABASE IF EXISTS` iniziale lo script si può rieseguire: azzera e ricrea tutto.)

**Passo 4.** Ora `negozio` esiste.

```sql
SHOW DATABASES; -- ripetiamo
```

```text
+--------------------+
| Database           |
+--------------------+
| information_schema |
| mysql              |
| negozio            |
| performance_schema |
| sys                |
+--------------------+
5 rows in set (0.00 sec)
```

**Passo 5.** Le tabelle del database corrente (lo script ha già eseguito `USE negozio;`).

```sql
SELECT DATABASE(); -- conferma il database corrente
SHOW TABLES;       -- elenca le tabelle
```

```text
+------------+
| DATABASE() |
+------------+
| negozio    |
+------------+
1 row in set (0.00 sec)

+-------------------+
| Tables_in_negozio |
+-------------------+
| categorie         |
| clienti           |
| dettaglio_ordini  |
| ordini            |
| prodotti          |
| recensioni        |
+-------------------+
6 rows in set (0.00 sec)
```

**Passo 6.** Una prima `SELECT`.

```sql
SELECT nome, cognome, citta -- colonne da mostrare
FROM clienti                -- tabella sorgente
WHERE citta = 'Torino'      -- solo i clienti di Torino
ORDER BY id_cliente;        -- ordine stabile
```

```text
+--------+---------+--------+
| nome   | cognome | citta  |
+--------+---------+--------+
| Anna   | Rossi   | Torino |
| Luca   | Verdi   | Torino |
| Davide | Conti   | Torino |
| Marco  | Rossi   | Torino |
+--------+---------+--------+
4 rows in set (0.00 sec)
```

**Passo 7.** Esci.

```sql
exit
```

```text
Bye
```

## Perché funziona

`source` legge il file e invia ogni istruzione al server come se la digitassi. Il database creato dallo script resta sul server: alla sessione successiva basta `USE negozio;`.
