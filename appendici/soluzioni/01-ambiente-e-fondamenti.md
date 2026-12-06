# Soluzioni – Capitolo 1: Ambiente e fondamenti

## Esercizi 01 – Concetti di base

**1.1** a) dato (una data senza contesto); b) informazione (dati + contesto); c) conoscenza (sintesi che guida una decisione); d) dato (un codice ISBN, che diventa informazione solo associato a un libro).

**1.2** Esempi (ne bastano quattro):

| Problema | Esempio | Soluzione col DBMS |
|---|---|---|
| Ridondanza | Nome e telefono dell'autore ripetuti per ogni suo libro | Tabella `autori` separata, richiamata tramite `id_autore` |
| Incoerenza | Un socio cambia telefono in `soci.xlsx` ma non in `prestiti.xlsx` | Il dato esiste una volta sola |
| Mancanza di vincoli | Un prestito per un libro inesistente o una data di restituzione precedente al prestito | Chiavi esterne e `CHECK` |
| Accesso concorrente | Due bibliotecari salvano insieme `prestiti.xlsx`: un prestito si perde | Transazioni e isolamento |
| Sicurezza | Chi apre il file vede anche le email dei soci | Privilegi per utente e per tabella |
| Omonimie | Due soci "Mario Rossi" indistinguibili in `prestiti.xlsx` | Chiave primaria `id_socio` |

**1.3** a) logico; b) esterno; c) fisico; d) fisico.

**1.4** Esempi:
- *Atomicità*: il prestito è inserito ma il server si ferma prima di segnare il libro "non disponibile" → libro prestato che risulta ancora disponibile.
- *Consistenza*: nessun vincolo impedisce un secondo prestito attivo dello stesso libro → stato incoerente.
- *Isolamento*: due bibliotecari prestano insieme l'ultima copia: entrambi leggono "disponibile" e il libro è prestato due volte.
- *Durabilità*: il prestito è confermato ma un guasto prima della scrittura sul disco lo cancella → il socio ha il libro, la biblioteca non lo sa.

**1.5** `Field` = nome della colonna; `Type` = tipo di dato; `Null` = se ammette valori mancanti (`YES`/`NO`); `Key` = ruolo di chiave (`PRI` chiave primaria); `Default` = valore predefinito; `Extra` = proprietà aggiuntive (`auto_increment`: numero assegnato dal server). Ammette valori mancanti solo `telefono`.

## Esercizi 02 – Modelli e ambiente

**2.1**

```mermaid
flowchart TD
  S[Socio: Mario Esposito] --> P1[Prestito 2024-03-15]
  S --> P2[Prestito 2024-04-02]
  P1 --> L1[Libro: Il nome della rosa]
  P2 --> L2[Libro: Il nome della rosa]
```

Ogni prestito ha un solo padre (il socio): se lo stesso libro è prestato a più soci, i suoi dati (titolo, autore) vanno **duplicati** sotto ogni prestito, con rischio di incoerenza.

**2.2**

```text
autori                         libri
+----------+----------+---------+   +----------+----------------------+----------+------+
| id_autore| nome     | cognome |   | id_libro | titolo               | id_autore| anno |
+----------+----------+---------+   +----------+----------------------+----------+------+
|        1 | Umberto  | Eco     |   |        1 | Il nome della rosa   |        1 | 1980 |
+----------+----------+---------+   +----------+----------------------+----------+------+

soci                                         prestiti
+----------+--------+----------+              +-------------+----------+----------+----------------+
| id_socio | nome   | cognome  |              | id_prestito | id_libro | id_socio | data_prestito  |
+----------+--------+----------+              +-------------+----------+----------+----------------+
|        1 | Mario  | Esposito |              |           1 |        1 |        1 | 2024-03-15     |
+----------+--------+----------+              +-------------+----------+----------+----------------+
```

Collegamenti: `libri.id_autore → autori.id_autore`; `prestiti.id_libro → libri.id_libro`; `prestiti.id_socio → soci.id_socio`. (L'anno 1980 è quello di prima pubblicazione del romanzo.)

**2.3**

```json
{
  "id_prestito": 1,
  "data_prestito": "2024-03-15",
  "socio": { "id_socio": 1, "nome": "Mario", "cognome": "Esposito", "email": "mario@mail.it" },
  "libro": { "id_libro": 1, "titolo": "Il nome della rosa", "autore": "Umberto Eco" }
}
```

Vantaggio: un'unica lettura restituisce tutto il prestito. Svantaggio: l'email è copiata in ogni documento di prestito del socio; se cambia, bisogna aggiornarli tutti. Nel relazionale è un solo `UPDATE` su `soci`.

**2.4** (a) relazionale (dati strutturati, vincoli, transazioni); (b) chiave-valore (Redis: accesso rapidissimo per chiave, dati temporanei); (c) a grafo (Neo4j: relazioni socio–libro–genere da percorrere); (d) colonnare o documentale (volumi enormi di scritture append-only, schema flessibile).

**2.5**

```bash
docker run --name db-biblioteca \
  -e MARIADB_ROOT_PASSWORD=biblio123 \
  -p 3310:3306 \
  -v biblio_dati:/var/lib/mysql \
  -d mariadb:11

mysql -h 127.0.0.1 -P 3310 -u root -p
```

**2.6**
a) Server non avviato (o socket diverso) → `sudo systemctl start mariadb` o `docker start <container>`.
b) Nessun database corrente → `USE biblioteca;` oppure indicare il database nel comando di connessione.
c) Utente o password errati, o utente inesistente per quell'host → verificare le credenziali, oppure creare l'utente con `CREATE USER` e `GRANT`.
d) La porta 3306 dell'host è già occupata → cambiare mappatura (`-p 3307:3306`) o fermare l'altro server.

## Esercizi 03 – Sfide

**3.1**

```bash
cd cartella_dello_script          # lo script può contenere percorsi relativi
mysql -u studente -p              # chiede la password; compare il prompt MariaDB [(none)]>
```

```sql
source biblioteca.sql   -- una serie di "Query OK"; il database viene creato
USE biblioteca;         -- "Database changed" (se lo script non l'ha già fatto)
SHOW TABLES;            -- 4 righe: autori, libri, prestiti, soci (ordine alfabetico)
DESCRIBE libri;         -- una riga per colonna, con Field/Type/Null/Key/Default/Extra
exit                    -- "Bye"
```

**3.2**

```sql
CREATE USER 'bibliotecario'@'%' IDENTIFIED BY 'una_password_robusta';
GRANT SELECT ON biblioteca.* TO 'bibliotecario'@'%';
FLUSH PRIVILEGES;
```

È preferibile a `root` per il **principio del minimo privilegio**: se l'applicazione viene compromessa o ha un bug, l'attaccante o l'errore non possono cancellare tabelle né modificare dati.

**3.3**

```sql
SELECT titolo FROM libri;                                  -- (a) 1 colonna, una riga per libro
SELECT titolo, anno FROM libri WHERE anno > 2000 ORDER BY titolo;  -- (b) 2 colonne, solo i libri dopo il 2000, in ordine alfabetico
SELECT COUNT(*) AS num_libri FROM libri;                   -- (c) 1 colonna, 1 sola riga con il totale
```

**3.4**

| | Nativa | Docker | Codespaces |
|---|---|---|---|
| Avvio | Installazione lunga, dipende dall'OS | Un comando (dopo aver installato Docker) | Pochi minuti, dal browser |
| Isolamento | Bassa (servizio di sistema) | Alta | Alta |
| Riproducibilità | Bassa (versioni diverse) | Alta (stessa immagine) | Molto alta |
| Persistenza | File locali | Volume Docker | Nel codespace (da salvare su GitHub) |
| Requisiti PC | Permessi di installazione | Docker (impegnativo su PC vecchi) | Solo browser e connessione |

Per 25 computer eterogenei: **Codespaces** (nessuna installazione, ambiente identico), con Docker come alternativa per chi lavora offline.

**3.5** Traccia di risposta: (1) *Integrità*: oggi si può registrare un prestito per un libro inesistente; il DBMS lo rifiuta con una chiave esterna. (2) *Concorrenza*: due bibliotecari non possono più sovrascrivere il lavoro l'uno dell'altro grazie a transazioni e isolamento. (3) *Assenza di ridondanza*: il telefono di un socio si corregge una sola volta. (4) *Sicurezza e backup*: privilegi per utente (il volontario vede solo i libri) e ripristino dopo un guasto. Concludere con costo basso (MariaDB è gratuito) e con la possibilità di ottenere qualsiasi elenco con una query SQL.
