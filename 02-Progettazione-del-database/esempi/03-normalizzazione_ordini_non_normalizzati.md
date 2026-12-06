# Esempio 03 – Normalizzare una tabella ordini non normalizzata

**Livello:** Avanzato

## Traccia

Un dipendente ha registrato gli ordini in un foglio unico. Individua le dipendenze funzionali, porta la tabella in 1FN, 2FN e 3FN, e verifica che la scomposizione non perda informazioni. Usa i dati reali degli ordini 1, 2 e 8 del Negozio.

## Soluzione

**Passo 1 – La tabella di partenza (non 1FN).** Nel campo `prodotti` ci sono liste.

```text
ordini_foglio(id_ordine, data_ordine, id_cliente, cliente, citta, prodotti)
```

| id_ordine | data_ordine | id_cliente | cliente | citta | prodotti |
|--:|---|--:|---|---|---|
| 1 | 2024-01-10 | 1 | Anna Rossi | Torino | Notebook 15 pollici ×1 (799.00); Mouse wireless ×2 (19.90) |
| 2 | 2024-02-14 | 1 | Anna Rossi | Torino | Introduzione a SQL ×1 (29.90); Romanzo giallo ×3 (12.50) |
| 8 | 2024-04-18 | 6 | Paolo Ferrari | Milano | Notebook 15 pollici ×1 (799.00); Tastiera meccanica ×1 (59.90); Cuffie bluetooth ×1 (49.90) |

Problemi: impossibile sommare le quantità, cercare "tutti gli ordini col Notebook" senza `LIKE`, aggiornare un singolo prezzo.

**Passo 2 – 1FN: valori atomici, una riga per prodotto d'ordine.** Chiave: `(id_ordine, id_prodotto)`.

```text
ordini_1fn(id_ordine, id_prodotto, data_ordine, id_cliente, cliente, citta, prodotto, categoria, quantita, prezzo_unitario)
```

```text
+-----------+-------------+------------+---------------+--------+-------------+---------------------+-------------+----------+-----------------+
| id_ordine | data_ordine | id_cliente | cliente       | citta  | id_prodotto | prodotto            | categoria   | quantita | prezzo_unitario |
+-----------+-------------+------------+---------------+--------+-------------+---------------------+-------------+----------+-----------------+
|         1 | 2024-01-10  |          1 | Anna Rossi    | Torino |           1 | Notebook 15 pollici | Informatica |        1 |          799.00 |
|         1 | 2024-01-10  |          1 | Anna Rossi    | Torino |           2 | Mouse wireless      | Informatica |        2 |           19.90 |
|         2 | 2024-02-14  |          1 | Anna Rossi    | Torino |           5 | Introduzione a SQL  | Libri       |        1 |           29.90 |
|         2 | 2024-02-14  |          1 | Anna Rossi    | Torino |           6 | Romanzo giallo      | Libri       |        3 |           12.50 |
|         8 | 2024-04-18  |          6 | Paolo Ferrari | Milano |           1 | Notebook 15 pollici | Informatica |        1 |          799.00 |
|         8 | 2024-04-18  |          6 | Paolo Ferrari | Milano |           3 | Tastiera meccanica  | Informatica |        1 |           59.90 |
|         8 | 2024-04-18  |          6 | Paolo Ferrari | Milano |          14 | Cuffie bluetooth    | Informatica |        1 |           49.90 |
+-----------+-------------+------------+---------------+--------+-------------+---------------------+-------------+----------+-----------------+
7 rows in set (0.00 sec)
```

Qui si vede la ridondanza: "Anna Rossi, Torino" compare 4 volte e "Notebook 15 pollici" 2 volte. Sull'intero database la tabella piatta avrebbe 27 righe per 15 ordini.

**Passo 3 – Dipendenze funzionali.**

| DF | Tipo rispetto alla chiave `(id_ordine, id_prodotto)` |
|---|---|
| `id_ordine → data_ordine, id_cliente` | parziale |
| `id_cliente → cliente, citta` | transitiva (via `id_ordine`) |
| `id_prodotto → prodotto, categoria` | parziale |
| `(id_ordine, id_prodotto) → quantita, prezzo_unitario` | piena |

Per verificare sui dati, materializziamo la tabella piatta completa (tutti gli ordini):

```sql
CREATE TABLE ordini_1fn AS -- tabella piatta (27 righe)
SELECT o.id_ordine, o.data_ordine, cl.id_cliente, cl.nome || ' ' || cl.cognome AS cliente, -- dati ordine e cliente
       cl.citta, p.id_prodotto, p.nome AS prodotto, ca.nome AS categoria, d.quantita, d.prezzo_unitario -- dati prodotto e riga
FROM ordini o
JOIN clienti cl ON cl.id_cliente = o.id_cliente -- ordine → cliente
JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine -- ordine → righe
JOIN prodotti p ON p.id_prodotto = d.id_prodotto -- riga → prodotto
LEFT JOIN categorie ca ON ca.id_categoria = p.id_categoria; -- LEFT: il prodotto può non avere categoria
```

> **Differenze tra DBMS**: la concatenazione `||` vale in SQLite e PostgreSQL; in MariaDB/MySQL si usa `CONCAT(cl.nome, ' ', cl.cognome)` (con `||` si ottiene un OR logico, salvo `SQL_MODE=PIPES_AS_CONCAT`).

Ora cerchiamo violazioni della DF `id_cliente → citta`:

```sql
SELECT id_cliente, COUNT(DISTINCT citta) AS n_citta -- quante città diverse per cliente
FROM ordini_1fn
GROUP BY id_cliente -- un gruppo per cliente
HAVING COUNT(DISTINCT citta) > 1; -- violazione: più di una città
```

```text
Empty set (0.00 sec)
```

Nessuna violazione: i dati sono coerenti con la DF (che resta comunque un requisito, non una deduzione dai dati).

**Passo 4 – 2FN: eliminare le dipendenze parziali.**

```text
ordini_cl(id_ordine PK, data_ordine, id_cliente, cliente, citta)
prodotti_cat(id_prodotto PK, prodotto, categoria)
dettaglio_ordini(id_ordine PK/FK, id_prodotto PK/FK, quantita, prezzo_unitario)
```

**Passo 5 – 3FN: eliminare le dipendenze transitive.**

```text
clienti(id_cliente PK, nome, cognome, citta, …)
ordini(id_ordine PK, id_cliente FK, data_ordine)
categorie(id_categoria PK, nome)
prodotti(id_prodotto PK, nome, id_categoria FK, prezzo, giacenza)
dettaglio_ordini(id_ordine PK/FK, id_prodotto PK/FK, quantita, prezzo_unitario)
```

Sono le 5 tabelle del Negozio (più `recensioni`, che nasce da un'altra associazione). Il cliente non si ripete più: la sua città vive in **un solo posto**.

```mermaid
flowchart LR
    F["ordini_foglio<br/>(liste)"] --> A["1FN<br/>ordini_1fn"]
    A --> B["2FN<br/>ordini_cl, prodotti_cat, dettaglio_ordini"]
    B --> C["3FN<br/>clienti, ordini, categorie, prodotti, dettaglio_ordini"]
```

**Passo 6 – Le anomalie scompaiono.** Nella tabella piatta non compaiono i clienti senza ordini (*anomalia di inserimento*). Nello schema normalizzato sì:

```sql
SELECT nome, cognome -- clienti registrati ma senza alcun ordine
FROM clienti
WHERE id_cliente NOT IN (SELECT id_cliente FROM ordini) -- nessun ordine collegato
ORDER BY nome;
```

```text
+--------+---------+
| nome   | cognome |
+--------+---------+
| Anna   | Bruno   |
| Chiara | Marino  |
| Marco  | Rossi   |
+--------+---------+
3 rows in set (0.00 sec)
```

Nella tabella piatta questi 3 clienti non potevano esistere.

**Passo 7 – Scomposizione senza perdita.** I `JOIN` sulle chiavi ricostruiscono la tabella piatta (è proprio come l'abbiamo creata). Il vincolo di chiave `(id_ordine, id_prodotto)` è rispettato: le coppie distinte sono tante quante le righe.

```sql
SELECT COUNT(*) AS n -- coppie (ordine, prodotto) distinte
FROM (SELECT DISTINCT id_ordine, id_prodotto FROM ordini_1fn) t;
```

```text
+----+
| n  |
+----+
| 27 |
+----+
1 row in set (0.00 sec)
```

**Conclusione:** lo schema è in 3FN, e anche in BCNF: in ogni tabella gli unici determinanti sono le chiavi.

---

⬅️ [Esempio 02](02-traduzione_negozio_schema.md) · [README del capitolo](../README.md)
