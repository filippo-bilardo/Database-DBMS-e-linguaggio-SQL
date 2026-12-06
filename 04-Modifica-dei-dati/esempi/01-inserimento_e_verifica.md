# Esempio 01 – Inserire un cliente e verificarlo

**Livello:** Base

## Traccia

Registra la nuova cliente *Laura Fontana* (laura.fontana@mail.it, di Bologna, iscritta il 2024-08-01) e controlla che sia stata inserita.

## Soluzione

**Passo 1.** Inseriamo la riga indicando esplicitamente le colonne.

```sql
INSERT INTO clienti (nome, cognome, email, citta, data_iscrizione) -- elenco esplicito delle colonne (id_cliente è AUTO_INCREMENT)
VALUES ('Laura', 'Fontana', 'laura.fontana@mail.it', 'Bologna', '2024-08-01'); -- valori nello stesso ordine delle colonne
```

**Output atteso:**

```text
Query OK, 1 row affected (0.00 sec)
```

**Passo 2.** Verifichiamo l'inserimento. Il nuovo id è 13 perché i clienti esistenti sono 12.

```sql
SELECT id_cliente, nome, cognome, citta -- colonne da mostrare
FROM clienti -- tabella interrogata
WHERE email = 'laura.fontana@mail.it'; -- la email è UNIQUE: al massimo una riga
```

**Output atteso:**

```text
+------------+-------+---------+---------+
| id_cliente | nome  | cognome | citta   |
+------------+-------+---------+---------+
|         13 | Laura | Fontana | Bologna |
+------------+-------+---------+---------+
1 row in set (0.00 sec)
```

## Perché funziona

Indicare le colonne rende l'`INSERT` robusto: se in futuro si aggiunge una colonna alla tabella, la query continua a funzionare.
