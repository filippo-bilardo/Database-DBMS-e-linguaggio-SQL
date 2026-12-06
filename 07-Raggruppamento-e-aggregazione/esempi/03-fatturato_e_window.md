# Esempio 03 – Fatturato per cliente e funzioni finestra

**Livello:** Avanzato

## Traccia

Calcola il fatturato (esclusi gli annullati) per cliente con nome e cognome, ordinato dal maggiore, e assegna una classifica.

## Soluzione

**Passo 1.** Aggregazione su tre tabelle.

```sql
SELECT c.cognome, c.nome,
       SUM(d.quantita * d.prezzo_unitario) AS fatturato -- somma dei totali di riga
FROM clienti c
JOIN ordini o ON o.id_cliente = c.id_cliente
JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine
WHERE o.stato <> 'annullato' -- escludiamo gli ordini annullati
GROUP BY c.id_cliente, c.cognome, c.nome -- raggruppamento per cliente
ORDER BY fatturato DESC, c.cognome;
```

**Output atteso:**

```text
+---------+--------+-----------+
| cognome | nome   | fatturato |
+---------+--------+-----------+
| Ferrari | Paolo  |   1045.70 |
| Rossi   | Anna   |    966.00 |
| Verdi   | Luca   |    230.50 |
| Neri    | Sara   |    192.70 |
| Greco   | Franco |    119.70 |
| Bianchi | Marco  |     75.70 |
| Gallo   | Elena  |     69.70 |
| Russo   | Giulia |     58.90 |
| Conti   | Davide |     39.50 |
+---------+--------+-----------+
9 rows in set (0.00 sec)
```

**Passo 2.** Le funzioni finestra (MariaDB ≥ 10.2, MySQL ≥ 8.0) non riducono le righe.

```sql
SELECT cognome, fatturato,
       RANK() OVER (ORDER BY fatturato DESC) AS posizione -- funzione finestra: classifica con pari merito
FROM (
  SELECT c.cognome, SUM(d.quantita * d.prezzo_unitario) AS fatturato
  FROM clienti c
  JOIN ordini o ON o.id_cliente = c.id_cliente
  JOIN dettaglio_ordini d ON d.id_ordine = o.id_ordine
  WHERE o.stato <> 'annullato'
  GROUP BY c.id_cliente, c.cognome
) AS t -- tabella derivata (alias obbligatorio in MySQL)
ORDER BY posizione, cognome;
```

**Output atteso:**

```text
+---------+-----------+-----------+
| cognome | fatturato | posizione |
+---------+-----------+-----------+
| Ferrari |   1045.70 |         1 |
| Rossi   |    966.00 |         2 |
| Verdi   |    230.50 |         3 |
| Neri    |    192.70 |         4 |
| Greco   |    119.70 |         5 |
| Bianchi |     75.70 |         6 |
| Gallo   |     69.70 |         7 |
| Russo   |     58.90 |         8 |
| Conti   |     39.50 |         9 |
+---------+-----------+-----------+
9 rows in set (0.00 sec)
```

## Perché funziona

Una tabella derivata consente di applicare una funzione finestra al risultato di un raggruppamento.
