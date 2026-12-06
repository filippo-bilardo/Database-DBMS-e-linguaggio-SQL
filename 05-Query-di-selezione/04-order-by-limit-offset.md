# 04 – ORDER BY, LIMIT e OFFSET

Quando guardiamo un elenco, quasi sempre vogliamo un certo **ordine** (i più cari in cima, gli ordini dal più recente, i clienti in ordine alfabetico) e spesso solo una **porzione** (i primi 10, la seconda pagina). Se questi due compiti fossero lasciati all'applicazione, bisognerebbe scaricare tutte le righe per poi scartarne la maggior parte. `ORDER BY` e `LIMIT/OFFSET` li spostano nel DBMS, che può anche sfruttare indici già ordinati.

Un'analogia: una tabella è un sacchetto di biglie colorate, non una fila. Se vuoi una fila devi dire per quale criterio ordinarla; e se ti serve solo «la terza fila da dieci biglie», devi dire da dove partire e quante prenderne. È la stessa logica con cui un sito di e-commerce mostra i prodotti «dal più economico» in pagine da 20.

Questa guida segue la `WHERE` (guida 02, quali righe) e i `NULL` (guida 03, che influenzano anche l'ordinamento): stabilisce **in che ordine** e **quante** righe restituire. Nella guida 06 vedremo che sono le ultime due operazioni logiche di una query, ed è per questo che `ORDER BY` può usare gli alias e `LIMIT` agisce sul risultato già ordinato.

## 1. Perché serve ORDER BY

Una tabella relazionale è un **insieme** di righe: non ha un ordine intrinseco. Senza `ORDER BY` il DBMS può restituire le righe in qualunque ordine (spesso quello di inserimento o di un indice, ma **nessuno lo garantisce**, e può cambiare dopo un aggiornamento o con un altro piano di esecuzione). Se l'ordine conta, va richiesto esplicitamente.

```sql
SELECT nome, prezzo
FROM prodotti
ORDER BY prezzo DESC, nome ASC;   -- prima il più caro; a pari prezzo, ordine alfabetico
```

```text
+----------------------+--------+
| nome                 | prezzo |
+----------------------+--------+
| Notebook 15 pollici  | 799.00 |
| Monitor 24 pollici   | 149.00 |
| Sedia ergonomica     | 129.00 |
| Racchetta da tennis  |  89.00 |
| Zaino da trekking    |  64.50 |
| Tastiera meccanica   |  59.90 |
| Cuffie bluetooth     |  49.90 |
| Manuale di Python    |  34.00 |
| Introduzione a SQL   |  29.90 |
| Lampada da scrivania |  24.90 |
| Mouse wireless       |  19.90 |
| Pallone da calcio    |  19.90 |
| Romanzo giallo       |  12.50 |
| Poster vintage       |   9.90 |
| Cavo USB-C           |   7.90 |
+----------------------+--------+
15 rows in set (0.00 sec)
```

Regole:

- `ASC` (crescente) è il default; `DESC` è decrescente. Si specifica **per ciascuna colonna**.
- Il secondo criterio decide solo i **pari merito** del primo: qui Mouse e Pallone hanno entrambi 19,90 € e vengono ordinati per nome.
- Si può ordinare per una colonna non presente nella `SELECT`, per un **alias** (`ORDER BY valore_magazzino`), per una **espressione**, o per **posizione** (`ORDER BY 2`): quest'ultima è comoda in console ma fragile, perché cambia significato se riordini le colonne.
- I testi sono ordinati secondo la *collation* della colonna (in MySQL tipicamente senza distinguere maiuscole e accenti).

### Ordinamenti personalizzati con CASE

A volte l'ordine alfabetico non è quello voluto: gli stati degli ordini hanno una sequenza di lavorazione (`in_lavorazione`, `spedito`, `consegnato`, `annullato`). Con `CASE` nell'`ORDER BY` si assegna un numero a ciascun valore:

```sql
SELECT id_ordine, stato
FROM ordini
WHERE id_ordine <= 8
ORDER BY CASE stato
           WHEN 'in_lavorazione' THEN 1
           WHEN 'spedito'        THEN 2
           WHEN 'consegnato'     THEN 3
           ELSE 4                       -- annullato
         END,
         id_ordine;                     -- criterio secondario
```

```text
+-----------+------------+
| id_ordine | stato      |
+-----------+------------+
|         4 | spedito    |
|         8 | spedito    |
|         1 | consegnato |
|         2 | consegnato |
|         3 | consegnato |
|         5 | consegnato |
|         7 | consegnato |
|         6 | annullato  |
+-----------+------------+
8 rows in set (0.00 sec)
```

(Fra gli ordini 1-8 non ce ne sono in lavorazione: il primo ordine nel risultato è quindi uno `spedito`.) Nota: la colonna `stato` è un `ENUM` in MySQL, e `ORDER BY stato` ordinerebbe secondo l'**indice di posizione** dell'ENUM (l'ordine di dichiarazione), non alfabetico: un'altra buona ragione per esplicitare l'ordine voluto.

> **Best practice**
> Specifica sempre l'ordinamento in modo **completo e deterministico**: se il criterio principale può avere pari merito, aggiungi in coda la chiave primaria. Così due esecuzioni della stessa query danno lo stesso risultato.

> **Errori comuni**
> Ordinare per una colonna inesistente o per una posizione fuori range: `SELECT nome, prezzo FROM prodotti ORDER BY 3;` dà
> `ERROR 1054 (42S22): Unknown column '3' in 'order clause'`, perché il `SELECT` ha solo 2 colonne. Allo stesso modo `ORDER BY prezo` dà `ERROR 1054 (42S22): Unknown column 'prezo' in 'order clause'`.

### Dove vanno i NULL?

```sql
SELECT nome, citta FROM clienti ORDER BY citta, nome;
```

```text
+--------+--------+
| nome   | citta  |
+--------+--------+
| Chiara | NULL   |
| Giulia | NULL   |
| Marco  | Milano |
| Paolo  | Milano |
| Anna   | Napoli |
| Elena  | Napoli |
| Franco | Roma   |
| Sara   | Roma   |
| Anna   | Torino |
| Davide | Torino |
| Luca   | Torino |
| Marco  | Torino |
+--------+--------+
12 rows in set (0.00 sec)
```

In MySQL/MariaDB e SQLite i `NULL` sono considerati i valori **più piccoli**: stanno in testa con `ASC`, in coda con `DESC`.

> **Differenze tra DBMS**
> PostgreSQL fa l'opposto: i `NULL` sono i più grandi (in coda con `ASC`). Si controlla con `ORDER BY citta ASC NULLS FIRST` (supportato anche da SQLite ≥ 3.30, **non** da MySQL). In MySQL per mandare i `NULL` in fondo: `ORDER BY citta IS NULL, citta`.

Per avere i `NULL` **in fondo** anche in ordine crescente (cosa che di solito è più naturale per un elenco) si ordina prima per `citta IS NULL` (che vale 0 per i dati presenti e 1 per i mancanti) e poi per la colonna:

```sql
SELECT nome, citta
FROM clienti
ORDER BY citta IS NULL, citta, nome;   -- prima i valori presenti, poi i NULL
```

```text
+--------+--------+
| nome   | citta  |
+--------+--------+
| Marco  | Milano |
| Paolo  | Milano |
| Anna   | Napoli |
| Elena  | Napoli |
| Franco | Roma   |
| Sara   | Roma   |
| Anna   | Torino |
| Davide | Torino |
| Luca   | Torino |
| Marco  | Torino |
| Chiara | NULL   |
| Giulia | NULL   |
+--------+--------+
12 rows in set (0.00 sec)
```

> **Tip & Trick**
> `ORDER BY` accetta qualsiasi espressione: `ORDER BY LENGTH(nome) DESC` ordina per lunghezza del nome (Informatica, Giochi, poi Libri e Sport a pari lunghezza), `ORDER BY RAND()` in MySQL mescola le righe (con `LIMIT 1` pesca una riga a caso, ma è costoso su tabelle grandi).

## 2. LIMIT: limitare il numero di righe

`LIMIT n` restituisce al massimo *n* righe; combinato con `ORDER BY` risponde a domande tipo «i primi N»:

```sql
SELECT nome, prezzo
FROM prodotti
ORDER BY prezzo DESC
LIMIT 3;          -- i 3 prodotti più cari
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

`LIMIT` **senza** `ORDER BY` restituisce righe arbitrarie: va quasi sempre accompagnato da un ordinamento. Il caso del «massimo» (la riga con il valore più alto) si può risolvere con `ORDER BY … DESC LIMIT 1`: ad esempio il cliente iscritto per ultimo è Marco Rossi (2023-11-23). Attenzione però ai pari merito: se due righe hanno lo stesso valore massimo, `LIMIT 1` ne restituisce solo una, arbitraria. Per ottenere *tutti* i pari merito servono le sottoquery (capitolo 06).

| Scopo | Query |
|-------|-------|
| Prodotto più caro | `ORDER BY prezzo DESC LIMIT 1` |
| 3 più economici | `ORDER BY prezzo ASC, id_prodotto LIMIT 3` |
| Ultimo cliente iscritto | `ORDER BY data_iscrizione DESC LIMIT 1` |

> **Errori comuni**
> Valori negativi o non numerici in `LIMIT`: `SELECT nome FROM prodotti LIMIT -1;` dà
> `ERROR 1064 (42000): You have an error in your SQL syntax; ... near '-1' at line 1`. `LIMIT` accetta solo interi non negativi letterali (o parametri di prepared statement).

## 3. OFFSET: saltare righe e paginare

`OFFSET m` salta le prime *m* righe. Con `LIMIT n OFFSET m` si ottiene la **pagina** (m/n)+1:

```sql
SELECT nome, prezzo
FROM prodotti
ORDER BY prezzo DESC, id_prodotto   -- id_prodotto: criterio finale che rende l'ordine totale
LIMIT 3 OFFSET 3;                   -- pagina 2 (righe dalla 4ª alla 6ª)
```

```text
+---------------------+--------+
| nome                | prezzo |
+---------------------+--------+
| Racchetta da tennis |  89.00 |
| Zaino da trekking   |  64.50 |
| Tastiera meccanica  |  59.90 |
+---------------------+--------+
3 rows in set (0.00 sec)
```

La stessa cosa si scrive in MySQL anche come `LIMIT 3, 3` (**attenzione**: in questa forma il primo numero è l'offset!). Meglio la forma esplicita `LIMIT … OFFSET …`.

| Pagina (3 righe) | Clausola |
|------------------|----------|
| 1 | `LIMIT 3 OFFSET 0` |
| 2 | `LIMIT 3 OFFSET 3` |
| 3 | `LIMIT 3 OFFSET 6` → Cuffie bluetooth, Manuale di Python, Introduzione a SQL |

> **Errori comuni**
> Paginare con un criterio di ordinamento **non univoco** (es. solo `ORDER BY prezzo`): Mouse wireless e Pallone da calcio costano uguale e il DBMS può metterli in ordine diverso fra una richiesta e l'altra, così una riga può comparire in due pagine o in nessuna. Correzione: aggiungere una colonna univoca, come la chiave primaria (`ORDER BY prezzo DESC, id_prodotto`).

> **Differenze tra DBMS**
> | DBMS | Primi 3 salto 3 |
> |------|-----------------|
> | MySQL / MariaDB | `LIMIT 3 OFFSET 3` (o `LIMIT 3, 3`) |
> | PostgreSQL | `LIMIT 3 OFFSET 3` oppure standard `OFFSET 3 ROWS FETCH NEXT 3 ROWS ONLY` |
> | SQLite | `LIMIT 3 OFFSET 3` |
> | SQL Server / Oracle 12c+ | `OFFSET 3 ROWS FETCH NEXT 3 ROWS ONLY` (SQL Server: anche `TOP`) |

> **Best practice**
> `OFFSET` grandi sono lenti: il DBMS deve comunque scorrere e scartare le righe saltate. Per tabelle molto grandi si usa la *keyset pagination* (`WHERE id > ultimo_id_visto ORDER BY id LIMIT 20`).

> **Tip & Trick**
> Ordinamento per alias, per espressione e `LIMIT` insieme sono la ricetta delle classifiche: `SELECT nome, prezzo*giacenza AS valore FROM prodotti ORDER BY valore DESC LIMIT 3;` → Notebook (7990.00), Cuffie bluetooth (1746.50), Cavo USB-C (1580.00).

---

⬅️ [03 – NULL e CASE](03-null-logica-tre-valori.md) · ➡️ [05 – Funzioni scalari](05-funzioni-stringa-numeriche-date.md)
