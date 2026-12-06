# Esempio 02 – Dal diagramma E/R allo schema relazionale del Negozio

**Livello:** Intermedio

## Traccia

Applica le regole di traduzione allo schema E/R dell'[esempio 01](01-er_negozio_online.md) per ottenere lo schema relazionale, indicando PK, FK, vincoli e politiche di integrità. Verifica poi con due query che le FK collegano davvero le tabelle sui dati del database `negozio`.

## Soluzione

**Passo 1 – Entità → tabelle.**

```text
categorie(id_categoria, nome)
clienti(id_cliente, nome, cognome, email, citta?, data_iscrizione)
prodotti(id_prodotto, nome, prezzo, giacenza)
ordini(id_ordine, data_ordine, stato)
```

**Passo 2 – Associazioni 1:N → FK sul lato N.**

- Categoria 1:N Prodotto → `prodotti.id_categoria` (NULL ammesso, perché il minimo è 0);
- Cliente 1:N Ordine → `ordini.id_cliente` (NOT NULL, perché il minimo è 1).

**Passo 3 – Associazioni N:M → tabelle ponte.**

- *contiene* → `dettaglio_ordini(id_ordine, id_prodotto, quantita, prezzo_unitario)`, PK composta (`id_ordine`, `id_prodotto`);
- *recensisce* → `recensioni(id_recensione, id_prodotto, id_cliente, voto, commento?)` con PK surrogata, per consentire più recensioni dello stesso cliente.

**Passo 4 – Schema finale con vincoli.**

| Tabella | PK | FK (azione ON DELETE) | Altri vincoli |
|---|---|---|---|
| `categorie` | `id_categoria` | – | `nome` UNIQUE NOT NULL |
| `clienti` | `id_cliente` | – | `email` UNIQUE NOT NULL; `citta` NULL |
| `prodotti` | `id_prodotto` | `id_categoria → categorie` (SET NULL) | `prezzo ≥ 0`, `giacenza ≥ 0` |
| `ordini` | `id_ordine` | `id_cliente → clienti` (RESTRICT) | `stato` ∈ {in_lavorazione, spedito, consegnato, annullato} |
| `dettaglio_ordini` | (`id_ordine`, `id_prodotto`) | `id_ordine → ordini` (CASCADE); `id_prodotto → prodotti` (RESTRICT) | `quantita > 0` |
| `recensioni` | `id_recensione` | `id_prodotto → prodotti`; `id_cliente → clienti` | `voto` tra 1 e 5; `commento` NULL |

**Passo 5 – Diagramma dello schema logico.**

```mermaid
erDiagram
    categorie ||--o{ prodotti : id_categoria
    clienti ||--o{ ordini : id_cliente
    clienti ||--o{ recensioni : id_cliente
    prodotti ||--o{ recensioni : id_prodotto
    ordini ||--|{ dettaglio_ordini : id_ordine
    prodotti ||--o{ dettaglio_ordini : id_prodotto
```

**Passo 6 – Verifica con una FK opzionale.** Mostriamo i prodotti 14 e 15 con la rispettiva categoria; con `LEFT JOIN` il prodotto senza categoria (FK NULL) non scompare.

```sql
SELECT p.nome AS prodotto, ca.nome AS categoria -- nome del prodotto e della categoria
FROM prodotti p -- tabella con la FK
LEFT JOIN categorie ca ON ca.id_categoria = p.id_categoria -- LEFT JOIN: tiene anche le righe con FK NULL
WHERE p.id_prodotto IN (14, 15) -- due prodotti campione
ORDER BY p.id_prodotto; -- ordine deterministico
```

**Output atteso:**

```text
+------------------+-------------+
| prodotto         | categoria   |
+------------------+-------------+
| Cuffie bluetooth | Informatica |
| Poster vintage   | NULL        |
+------------------+-------------+
2 rows in set (0.00 sec)
```

**Passo 7 – Verifica con una FK obbligatoria (1:N).** Quanti ordini hanno i primi tre clienti?

```sql
SELECT cl.id_cliente, cl.nome, COUNT(DISTINCT o.id_ordine) AS n_ordini -- ordini distinti per cliente
FROM clienti cl -- lato "uno"
JOIN ordini o ON o.id_cliente = cl.id_cliente -- la FK collega i due lati
GROUP BY cl.id_cliente, cl.nome -- un gruppo per cliente
ORDER BY cl.id_cliente -- ordine deterministico
LIMIT 3; -- solo i primi tre
```

**Output atteso:**

```text
+------------+-------+----------+
| id_cliente | nome  | n_ordini |
+------------+-------+----------+
|          1 | Anna  |        3 |
|          2 | Marco |        2 |
|          3 | Luca  |        2 |
+------------+-------+----------+
3 rows in set (0.00 sec)
```

> Lo script `CREATE TABLE` completo con questi vincoli è in `database-esempio/negozio_schema.sql` e verrà spiegato riga per riga nel [capitolo 03](../../03-DDL-e-integrita-referenziale/README.md).

---

⬅️ [Esempio 01](01-er_negozio_online.md) · ➡️ [Esempio 03](03-normalizzazione_ordini_non_normalizzati.md)
