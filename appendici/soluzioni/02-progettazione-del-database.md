# Soluzioni – Capitolo 02: Progettazione del database

Soluzioni degli [esercizi proposti](../../02-Progettazione-del-database/esercizi/01-er_biblioteca_base.md) sullo scenario Biblioteca. Prova prima a risolverli da solo: esistono più soluzioni valide, quelle qui riportate sono motivate ma non uniche.

---

## Esercizi 01 – Modello E/R

### Esercizio 1

1. **Entità**: Libro, Autore, Copia, Socio, Prestito. *Editore* può restare un attributo di Libro (qui è solo un nome); diventa entità se servono altri suoi dati (sede, contatti).
2. **Attributi**:

| Entità | Attributi | Note |
|---|---|---|
| Libro | isbn, titolo, anno, editore | tutti obbligatori |
| Autore | nome, cognome, nazionalita?, anno_nascita | `nazionalita` opzionale |
| Copia | n_copia, scaffale, stato | |
| Socio | tessera, nome, cognome, email, data_iscrizione, telefono | `telefono` **multivalore** |
| Prestito | data_prestito, data_prevista, data_restituzione? | `data_restituzione` opzionale (NULL finché in corso) |

3. **Chiavi**: Libro → `isbn` (naturale, standard e stabile); Autore → surrogata `id_autore` (nome+cognome non sono univoci: omonimie); Socio → `tessera` (codice assegnato dalla biblioteca, stabile), con `email` come chiave alternativa; Prestito → surrogata `id_prestito`.
4. **Entità debole**: *Copia*, che dipende da Libro (identificazione esterna). Chiave: (`isbn`, `n_copia`).
5. **Derivati**: il numero di copie disponibili (si conta con una query sullo stato) e i giorni di ritardo (differenza fra la data di restituzione e quella prevista). Non si memorizzano.

### Esercizio 2

1–2. Associazioni e cardinalità:

| Associazione | Cardinalità | Tipo |
|---|---|---|
| Autore *scrive* Libro | autore: (1,N) libri*; libro: (1,N) autori | N:M |
| Libro *ha* Copia (identificante) | libro: (1,N) copie; copia: (1,1) libro | 1:N |
| Socio *effettua* Prestito | socio: (0,N) prestiti; prestito: (1,1) socio | 1:N |
| Copia *è oggetto di* Prestito | copia: (0,N) prestiti; prestito: (1,1) copia | 1:N |

\* un autore presente in archivio ha almeno un libro.

3. Attributi propri: nessuno su *scrive* (potrebbe esserci `ruolo` per curatore/traduttore). Il prestito ha i suoi attributi (date).
4. Diagramma:

```mermaid
erDiagram
    AUTORE }|--|{ LIBRO : scrive
    LIBRO ||--|{ COPIA : "ha (identificante)"
    SOCIO ||--o{ PRESTITO : effettua
    COPIA ||--o{ PRESTITO : "è oggetto di"

    LIBRO {
        string isbn PK
        string titolo
        int anno
        string editore
    }
    AUTORE {
        int id_autore PK
        string nome
        string cognome
        string nazionalita "opzionale"
        int anno_nascita
    }
    COPIA {
        string isbn PK, FK
        int n_copia PK
        string scaffale
        string stato
    }
    SOCIO {
        int tessera PK
        string nome
        string cognome
        string email UK
        date data_iscrizione
    }
    PRESTITO {
        int id_prestito PK
        date data_prestito
        date data_prevista
        date data_restituzione "opzionale"
    }
```

5. **Prestito come entità o come associazione N:M Socio–Copia?** Come associazione N:M la chiave sarebbe (socio, copia), ma lo stesso socio può prendere la stessa copia più volte: servirebbe aggiungere la data alla chiave. Rendere Prestito un'**entità** con chiave surrogata è più semplice, permette di referenziarlo (multe, solleciti) e non limita le ripetizioni.

---

## Esercizi 02 – Schema relazionale

### Esercizio 3

```text
libri(isbn PK, titolo, anno, editore)
autori(id_autore PK, nome, cognome, nazionalita?, anno_nascita)
libri_autori(isbn PK/FK → libri, id_autore PK/FK → autori)
copie(isbn PK/FK → libri, n_copia PK, scaffale, stato)
soci(tessera PK, nome, cognome, email UNIQUE, data_iscrizione)
telefoni_soci(tessera PK/FK → soci, telefono PK)
prestiti(id_prestito PK, tessera FK → soci, isbn FK, n_copia FK, data_prestito, data_prevista, data_restituzione?)
```

- *Copia*: la PK include la PK del libro (entità debole).
- Libro–Autore N:M → tabella ponte `libri_autori` con PK composta.
- *telefono* multivalore → tabella `telefoni_soci` con PK (`tessera`, `telefono`).
- In `prestiti` le FK sono `tessera` (verso `soci`) e la FK **composta** (`isbn`, `n_copia`) verso `copie`: una FK deve referenziare l'intera chiave composta. PK: `id_prestito`.

### Esercizio 4

1. `NOT NULL`: tutte le colonne tranne `autori.nazionalita` e `prestiti.data_restituzione`. `UNIQUE`: `soci.email`, `libri.isbn` (già PK). `CHECK`: `prestiti.data_prevista >= data_prestito`; `copie.stato IN ('disponibile','in_prestito','smarrita')`; `libri.anno > 0`.
2. Politiche:

| FK | ON DELETE | Motivo |
|---|---|---|
| `copie.isbn → libri` | CASCADE (oppure RESTRICT se esistono prestiti storici) | la copia non ha senso senza libro |
| `libri_autori.isbn`, `.id_autore` | CASCADE | il legame cade con uno dei due lati |
| `telefoni_soci.tessera → soci` | CASCADE | dato dipendente dal socio |
| `prestiti.tessera → soci` | RESTRICT | lo storico dei prestiti non si perde; per i soci usciti si usa una colonna `attivo` |
| `prestiti.(isbn,n_copia) → copie` | RESTRICT | non si elimina una copia con storico |

3. `ERROR 1452 (23000): Cannot add or update a child row: a foreign key constraint fails ...`
4. `data_restituzione` **non è una FK**, è una semplice data opzionale: NULL significa "copia non ancora restituita". Le FK possono essere NULL solo se la partecipazione è opzionale; qui `tessera` e (`isbn`,`n_copia`) sono obbligatorie e NOT NULL.

### Esercizio 5

1.
```mermaid
erDiagram
    PERSONA ||--o| SOCIO : "è"
    PERSONA ||--o| BIBLIOTECARIO : "è"
    PERSONA {
        int id_persona PK
        string nome
        string cognome
        string email
    }
    SOCIO {
        int id_persona PK, FK
        date data_iscrizione
    }
    BIBLIOTECARIO {
        int id_persona PK, FK
        decimal stipendio
        string turno
    }
```
2. **Sovrapposta** (una persona può essere socio e bibliotecario). Se nel sistema ogni persona è almeno una delle due, è anche **totale**; altrimenti parziale.
3. Strategia consigliata: **una tabella per ogni entità** (`persone`, `soci(id_persona PK/FK)`, `bibliotecari(id_persona PK/FK)`). Gli accorpamenti non vanno bene: accorpare nel padre produrrebbe molti NULL e non rappresenta bene la sovrapposizione; accorpare nei figli duplicherebbe i dati comuni per chi è sia socio sia bibliotecario.

---

## Esercizi 03 – Normalizzazione

### Esercizio 6

1. Il campo `autori` contiene liste ("M. Corti, L. Bassi"): non atomico. In 1FN si crea una riga per autore:

| tessera | nome_socio | comune | isbn | titolo | editore | sede_editore | autore | data_prestito | data_restituzione |
|--:|---|---|---|---|---|---|---|---|---|
| 101 | Giulia Serra | Cuneo | 978-88-0001 | Il sentiero | Alba Edizioni | Torino | M. Corti | 2024-03-02 | 2024-03-20 |
| 101 | Giulia Serra | Cuneo | 978-88-0001 | Il sentiero | Alba Edizioni | Torino | L. Bassi | 2024-03-02 | 2024-03-20 |
| 101 | Giulia Serra | Cuneo | 978-88-0002 | Notti d'estate | Alba Edizioni | Torino | R. Fenoglio | 2024-03-02 | NULL |
| 102 | Paolo Valle | Asti | 978-88-0001 | Il sentiero | Alba Edizioni | Torino | M. Corti | 2024-04-11 | 2024-04-25 |
| 102 | Paolo Valle | Asti | 978-88-0001 | Il sentiero | Alba Edizioni | Torino | L. Bassi | 2024-04-11 | 2024-04-25 |
| 103 | Irene Lodi | Alba | 978-88-0003 | Atlante dei fiumi | Monte Editore | Aosta | A. Rivetti | 2024-04-12 | NULL |

Chiave: (`tessera`, `isbn`, `data_prestito`, `autore`).

2. Dipendenze funzionali:

| DF | Tipo |
|---|---|
| `tessera → nome_socio, comune` | parziale |
| `isbn → titolo, editore` | parziale |
| `editore → sede_editore` | transitiva (`isbn → editore → sede_editore`) |
| `(tessera, isbn, data_prestito) → data_restituzione` | parziale (non dipende da `autore`) |

3. **2FN** (eliminazione delle parziali):
```text
soci(tessera PK, nome_socio, comune)
libri(isbn PK, titolo, editore, sede_editore)
libri_autori(isbn PK/FK, autore PK)
prestiti(tessera PK/FK, isbn PK/FK, data_prestito PK, data_restituzione?)
```
**3FN** (eliminazione della transitiva `editore → sede_editore`):
```text
soci(tessera PK, nome_socio, comune)
editori(editore PK, sede_editore)
libri(isbn PK, titolo, editore FK → editori)
libri_autori(isbn PK/FK → libri, autore PK)
prestiti(tessera PK/FK → soci, isbn PK/FK → libri, data_prestito PK, data_restituzione?)
```
4. Anomalie: *aggiornamento*: se Giulia Serra cambia comune, va modificato in più righe; *inserimento*: non si può registrare un nuovo libro non ancora prestato (né un nuovo socio senza prestiti); *cancellazione*: eliminando l'unico prestito di Irene Lodi si perdono sia il socio sia il libro "Atlante dei fiumi" e la sede di Monte Editore.
5. Il foglio si ricostruisce con: `prestiti JOIN soci USING(tessera) JOIN libri USING(isbn) JOIN editori USING(editore) JOIN libri_autori USING(isbn)`. È senza perdita perché ogni join avviene su una chiave di almeno una delle due parti.
6. Libro–Autore è **N:M**: tabella ponte `libri_autori(isbn, autore)` (meglio con una tabella `autori(id_autore, …)` e `id_autore` nella ponte, per evitare le omonimie).

### Esercizio 7

1. DF: `(socio, gruppo) → animatore`, `gruppo → animatore`, `animatore → gruppo`. Chiavi candidate: `(socio, gruppo)` e `(socio, animatore)`.
2. Tutti gli attributi sono primi, quindi la relazione è in **3FN**. Non è in **BCNF**: in `animatore → gruppo` (e in `gruppo → animatore`) il determinante non è superchiave.
3. La coppia gruppo–animatore è ripetuta per ogni socio iscritto al gruppo: aggiornando l'animatore di un gruppo bisogna toccare tante righe.
4. Scomposizione:
```text
gruppi(gruppo PK, animatore UNIQUE NOT NULL)
partecipazioni(socio PK/FK, gruppo PK/FK → gruppi)
```
In questo caso non si perde nessuna DF: `(socio, gruppo) → animatore` si ricava via join, mentre `gruppo → animatore` e `animatore → gruppo` sono garantite da PK e `UNIQUE` di `gruppi`.

### Esercizio 8

1. Elenco prestiti con titolo e nome del socio (ordinati):
```sql
SELECT p.data_prestito, l.titolo, s.nome_socio -- data, titolo del libro, nome del socio
FROM prestiti p -- tabella dei prestiti
JOIN soci s ON s.tessera = p.tessera -- FK verso il socio
JOIN libri l ON l.isbn = p.isbn -- FK verso il libro
ORDER BY p.data_prestito, s.nome_socio; -- ordine deterministico
```
Output sui 4 prestiti del foglio:
```text
+---------------+--------------------+--------------+
| data_prestito | titolo             | nome_socio   |
+---------------+--------------------+--------------+
| 2024-03-02    | Il sentiero        | Giulia Serra |
| 2024-03-02    | Notti d'estate     | Giulia Serra |
| 2024-04-11    | Il sentiero        | Paolo Valle  |
| 2024-04-12    | Atlante dei fiumi  | Irene Lodi   |
+---------------+--------------------+--------------+
4 rows in set (0.00 sec)
```
2. Violazioni di `tessera → comune`:
```sql
SELECT tessera, COUNT(DISTINCT comune) AS n_comuni -- comuni distinti per socio
FROM prestiti_foglio -- tabella piatta
GROUP BY tessera -- un gruppo per socio
HAVING COUNT(DISTINCT comune) > 1; -- più di un comune: DF violata
```
Sul foglio dato: `Empty set (0.00 sec)`.
3. Una vista (`CREATE VIEW`) risolve solo la **comodità** (la query complessa è nascosta), non le prestazioni: i join vengono eseguiti ad ogni lettura. La denormalizzazione (es. una tabella di riepilogo ricalcolata ogni notte per le statistiche) è giustificata per report pesanti su molti dati, dove i join costano e un leggero ritardo nell'aggiornamento è accettabile.

---

⬅️ [Torna al capitolo 02](../../02-Progettazione-del-database/README.md)
