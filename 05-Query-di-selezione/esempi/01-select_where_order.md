# Esempio 01 – Filtrare e ordinare i prodotti

**Livello:** Base

## Traccia

Elenca nome e prezzo dei prodotti dell'Informatica (id 1) che costano meno di 60 euro, dal più economico al più caro.

## Soluzione

**Passo 1.** Combiniamo due condizioni con `AND` e ordiniamo.

```sql
SELECT nome, prezzo -- colonne richieste
FROM prodotti -- tabella sorgente
WHERE id_categoria = 1 AND prezzo < 60 -- due condizioni in AND
ORDER BY prezzo ASC; -- ordinamento crescente
```

**Output atteso:**

```text
+--------------------+--------+
| nome               | prezzo |
+--------------------+--------+
| Cavo USB-C         |   7.90 |
| Mouse wireless     |  19.90 |
| Cuffie bluetooth   |  49.90 |
| Tastiera meccanica |  59.90 |
+--------------------+--------+
4 rows in set (0.00 sec)
```

## Perché funziona

`WHERE` filtra le righe *prima* della proiezione; `ORDER BY` è l'ultima operazione logica prima di `LIMIT`.
