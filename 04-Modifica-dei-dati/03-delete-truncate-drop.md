# Guida 03 – DELETE, TRUNCATE e DROP

## Perché servono tre comandi diversi

Un database non può crescere all'infinito: dati errati vanno corretti, ordini annullati rimossi, tabelle di prova eliminate, archivi svuotati a fine anno. Ma "eliminare" non ha un solo significato. Quando in ufficio si fa pulizia si può: strappare *alcuni* fogli da un faldone (`DELETE`), svuotare *tutto* il faldone lasciandolo sullo scaffale (`TRUNCATE`), oppure buttare anche il faldone e lo scaffale (`DROP`). I tre comandi SQL corrispondono a queste azioni, con costi, velocità e possibilità di recupero molto diversi.

Il problema è che nel modello relazionale le righe sono **collegate** da chiavi esterne: eliminare un cliente che ha ordini lascerebbe ordini "orfani", che puntano a qualcosa che non esiste. Perciò il DBMS applica le regole `ON DELETE` dichiarate nel capitolo 3, e questa guida spiega come interagiscono con i comandi di eliminazione.

Dopo `INSERT` ([guida 01](01-insert-inserire-righe.md)) e `UPDATE` ([guida 02](02-update-modificare-righe.md)) completiamo qui il ciclo di vita dei dati. Quasi tutte le cautele già viste (anteprima con `SELECT`, `WHERE` obbligatoria, safe-updates) valgono ancora; in più, la [guida 05](05-transazioni-per-annullare-errori.md) mostrerà come rendere annullabile un `DELETE`.

Eliminare dati può significare tre cose molto diverse: togliere **alcune righe**, svuotare **una tabella**, eliminare **la tabella stessa**. Ognuna ha il suo comando.

## 1. DELETE: eliminare righe

```sql
DELETE FROM nome_tabella
WHERE condizione;
```

Come per `UPDATE`, la `WHERE` decide quali righe sono coinvolte. Esempio: eliminiamo le recensioni senza commento. Prima l'anteprima:

```sql
SELECT id_recensione, id_prodotto, voto
FROM recensioni
WHERE commento IS NULL
ORDER BY id_recensione;
```

```text
+---------------+-------------+------+
| id_recensione | id_prodotto | voto |
+---------------+-------------+------+
|             2 |           1 |    4 |
|             5 |           5 |    4 |
|             8 |          14 |    4 |
|             9 |          11 |    3 |
+---------------+-------------+------+
4 rows in set (0.00 sec)
```

```sql
DELETE FROM recensioni WHERE commento IS NULL; -- stessa WHERE della SELECT
```

```text
Query OK, 4 rows affected (0.00 sec)
```

```sql
SELECT COUNT(*) AS n_recensioni FROM recensioni;
```

```text
+--------------+
| n_recensioni |
+--------------+
|            6 |
+--------------+
1 row in set (0.00 sec)
```

Senza `WHERE`, `DELETE FROM recensioni;` cancella **tutte** le righe (la tabella resta, vuota). Valgono le stesse protezioni viste per `UPDATE`: anteprima, safe-updates, transazione. Anche qui sono ammessi `ORDER BY ... LIMIT n` in MariaDB/MySQL.

### DELETE e chiavi esterne

Le chiavi esterne (capitolo 3) proteggono dalle cancellazioni che lascerebbero righe "orfane". Proviamo a eliminare la cliente 1, che ha degli ordini:

```sql
DELETE FROM clienti WHERE id_cliente = 1;
```

```text
ERROR 1451 (23000): Cannot delete or update a parent row: a foreign key constraint fails (`negozio`.`ordini`, CONSTRAINT `ordini_ibfk_1` FOREIGN KEY (`id_cliente`) REFERENCES `clienti` (`id_cliente`))
```

Il comportamento dipende dall'azione dichiarata sulla chiave esterna:

| Clausola `ON DELETE` | Effetto sulle righe figlie | Dove nel Negozio |
|---|---|---|
| `RESTRICT` / `NO ACTION` (predefinita) | cancellazione del padre **rifiutata** (errore 1451) | `ordini.id_cliente`, `recensioni.*` |
| `CASCADE` | anche le righe figlie vengono cancellate | `dettaglio_ordini.id_ordine` |
| `SET NULL` | la colonna figlia diventa `NULL` | `prodotti.id_categoria` |

Esempio di `CASCADE`: cancellando l'ordine 6, spariscono da sole le sue righe di dettaglio.

```sql
DELETE FROM ordini WHERE id_ordine = 6; -- annullato; il dettaglio (1 riga) viene eliminato dal CASCADE
```

```text
Query OK, 1 row affected (0.00 sec)
```

Il messaggio conta solo le righe di `ordini`: le righe cancellate a cascata non vengono incluse. Lo verifichiamo: prima della cancellazione `dettaglio_ordini` contiene 27 righe, l'ordine 6 ne possiede una (il prodotto 14); dopo il `DELETE` ne restano 26.

```sql
SELECT COUNT(*) AS n_righe FROM dettaglio_ordini;
```

```text
+---------+
| n_righe |
+---------+
|      26 |
+---------+
1 row in set (0.00 sec)
```

Con `SET NULL`, invece, `DELETE FROM categorie WHERE nome = 'Sport';` riesce e i tre prodotti sportivi restano nel database con `id_categoria = NULL`.

### Cancellare in base ai dati di altre tabelle

Quali prodotti non sono mai stati ordinati? L'anteprima con `NOT IN` ci dà tre candidati (4, 12 e 15):

```sql
SELECT id_prodotto, nome
FROM prodotti
WHERE id_prodotto NOT IN (SELECT id_prodotto FROM dettaglio_ordini) -- mai comparsi in un ordine
ORDER BY id_prodotto;
```

```text
+-------------+--------------------+
| id_prodotto | nome               |
+-------------+--------------------+
|           4 | Monitor 24 pollici |
|          12 | Zaino da trekking  |
|          15 | Poster vintage     |
+-------------+--------------------+
3 rows in set (0.00 sec)
```

La stessa `WHERE` si può trasportare in un `DELETE FROM prodotti WHERE id_prodotto NOT IN (...)`. In MariaDB/MySQL esiste anche `DELETE p FROM prodotti p LEFT JOIN dettaglio_ordini d ON ... WHERE d.id_prodotto IS NULL`, più veloce su tabelle grandi, non portabile. Con `NOT IN` attenzione ai `NULL` nella sottoquery: se anche un solo valore fosse `NULL`, la condizione non sarebbe mai vera e non verrebbe cancellata alcuna riga (qui `id_prodotto` è `NOT NULL` e il problema non si pone).

> **Errori comuni**
> Scrivere `DELETE` come una `SELECT` (con l'asterisco).
> ```sql
> DELETE * FROM clienti WHERE id_cliente = 12;
> ```
> ```text
> ERROR 1064 (42000): You have an error in your SQL syntax; check the manual that corresponds to your MariaDB server version for the right syntax to use near '* FROM clienti WHERE id_cliente = 12' at line 1
> ```
> **Correzione:** `DELETE` elimina righe intere, non colonne: `DELETE FROM clienti WHERE id_cliente = 12;`.

> **Best practice**
> Esegui sempre il `DELETE` con una condizione sulla **chiave primaria** quando devi eliminare una riga precisa (`WHERE id_ordine = 6`), non su colonne descrittive come `nome` o `citta`, che possono essere duplicate (due "Anna", due "Rossi"): cancelleresti più righe del previsto.

> **Tip & Trick**
> Per cancellare molte righe senza bloccare la tabella a lungo, procedi a blocchi: `DELETE FROM log_accessi WHERE data < '2023-01-01' LIMIT 10000;` ripetuto finché `ROW_COUNT()` vale 0. Ogni blocco è una piccola transazione e il log del server non esplode.

> **Best practice**
> Scegli l'azione `ON DELETE` in fase di progetto, in base al significato dei dati: un ordine *possiede* le proprie righe (CASCADE); un cliente con ordini non va cancellato (RESTRICT, oppure meglio una colonna `attivo` – *cancellazione logica*); una categoria può sparire senza distruggere i prodotti (SET NULL).

## 2. TRUNCATE: svuotare una tabella

```sql
TRUNCATE TABLE prodotti_esauriti;
```

```text
Query OK, 0 rows affected (0.01 sec)
```

`TRUNCATE` elimina **tutte** le righe in blocco, senza `WHERE`, senza scorrere riga per riga: è molto più veloce di `DELETE` su tabelle grandi. In realtà internamente è un'operazione DDL: la tabella viene ricreata vuota. Da qui le differenze:

- **azzera** il contatore `AUTO_INCREMENT` (il prossimo id torna a 1);
- **non è annullabile** con `ROLLBACK`: provoca un *commit implicito*;
- non attiva i trigger `ON DELETE` e il numero di righe cancellate non è riportato (in InnoDB mostra 0);
- è **rifiutata** se la tabella è referenziata da una chiave esterna:

```sql
TRUNCATE TABLE categorie;
```

```text
ERROR 1701 (42000): Cannot truncate a table referenced in a foreign key constraint (`negozio`.`prodotti`, CONSTRAINT `prodotti_ibfk_1`)
```

**Perché `TRUNCATE` è più veloce?** `DELETE` deve leggere ogni riga, registrarla nel log per poterla annullare, aggiornare gli indici e attivare eventuali trigger. `TRUNCATE` scarta in blocco i dati della tabella e la ricrea: costa quasi lo stesso con 10 righe o con 10 milioni.

> **Errori comuni**
> Cercare di svuotare solo una parte della tabella con `TRUNCATE`.
> ```sql
> TRUNCATE TABLE recensioni WHERE voto < 3;
> ```
> ```text
> ERROR 1064 (42000): You have an error in your SQL syntax; check the manual that corresponds to your MariaDB server version for the right syntax to use near 'WHERE voto < 3' at line 1
> ```
> **Correzione:** `TRUNCATE` non ammette condizioni; per eliminare solo alcune righe serve `DELETE FROM recensioni WHERE voto < 3;`.

> **Best practice**
> Riserva `TRUNCATE` ad ambienti di test, tabelle temporanee o di staging (caricamenti ripetuti): mai su tabelle di produzione senza un backup verificato, perché non esiste `ROLLBACK`.

## 3. DROP: eliminare la tabella

```sql
DROP TABLE prodotti_esauriti;            -- elimina righe, struttura, indici
DROP TABLE IF EXISTS prodotti_esauriti;  -- nessun errore se la tabella non esiste
```

Dopo il `DROP` la tabella non esiste più: una `SELECT` darebbe `ERROR 1146 (42S02): Table 'negozio.prodotti_esauriti' doesn't exist`. `DROP DATABASE` fa lo stesso con un intero database.

## 4. Confronto

| Caratteristica | `DELETE` | `TRUNCATE` | `DROP TABLE` |
|---|---|---|---|
| Tipo | DML | DDL | DDL |
| Cosa elimina | righe scelte (o tutte) | tutte le righe | righe **e** struttura |
| `WHERE` | sì | no | no |
| Velocità su tabelle grandi | lenta (riga per riga) | molto veloce | molto veloce |
| `ROLLBACK` possibile | **sì** (in transazione) | no | no |
| `AUTO_INCREMENT` | mantenuto | azzerato | tabella inesistente |
| Con chiavi esterne che la referenziano | consentito (secondo `ON DELETE`) | rifiutato | rifiutato |
| La tabella esiste ancora | sì | sì | **no** |

```mermaid
flowchart TD
    A[Devo eliminare dati] --> B{Tutta la tabella,<br/>struttura compresa?}
    B -- sì --> D[DROP TABLE]
    B -- no --> C{Tutte le righe?}
    C -- sì, e posso rinunciare al ROLLBACK --> T[TRUNCATE TABLE]
    C -- no, solo alcune --> E[DELETE ... WHERE]
    C -- sì, ma voglio poter annullare --> E2[DELETE senza WHERE<br/>dentro una transazione]
```

> **Differenze tra DBMS**
> SQLite non ha `TRUNCATE`: si usa `DELETE FROM tabella;` (ottimizzato internamente). PostgreSQL ha `TRUNCATE` ed è **transazionale** (annullabile con `ROLLBACK`), supporta `TRUNCATE ... RESTART IDENTITY` per azzerare le sequenze e `CASCADE` per svuotare anche le tabelle collegate. In MariaDB/MySQL, `TRUNCATE` non è annullabile.

> **Errori comuni**
> Usare `DROP` credendo di svuotare soltanto: la struttura va persa e anche le query successive falliscono.
> ```sql
> DROP TABLE recensioni;
> INSERT INTO recensioni (id_prodotto, id_cliente, voto) VALUES (1, 1, 5);
> ```
> ```text
> ERROR 1146 (42S02): Table 'negozio.recensioni' doesn't exist
> ```
> **Correzione:** per svuotare usa `TRUNCATE TABLE` o `DELETE`; se serve ricreare la tabella, riesegui il `CREATE TABLE`. Nota inoltre che `DROP` su una tabella referenziata da chiave esterna è rifiutato (errore 1451 in MariaDB, 3730 in MySQL 8) finché non si elimina prima la tabella figlia.

> **Tip & Trick**
> Per pulire l'ambiente di test durante lo sviluppo: `SET FOREIGN_KEY_CHECKS = 0;` seguito dai `TRUNCATE`, poi `SET FOREIGN_KEY_CHECKS = 1;`. Mai in produzione: disattiva i controlli di integrità e lascia passare dati incoerenti.

---

⬅️ [Guida 02 – UPDATE](02-update-modificare-righe.md) · ➡️ [Guida 04 – Vincoli, errori e upsert](04-vincoli-errori-e-upsert.md)
