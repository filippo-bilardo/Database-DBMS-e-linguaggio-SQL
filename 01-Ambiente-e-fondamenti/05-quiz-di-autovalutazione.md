# Guida 05 – Quiz di autovalutazione

Dieci domande a scelta multipla (una sola risposta corretta). Le soluzioni sono in fondo.

**1.** Quale tra i seguenti NON è un problema tipico dell'archiviazione su file separati?

- A) Ridondanza dei dati
- B) Rischio di incoerenza tra copie dello stesso dato
- C) Impossibilità di salvare dati su disco
- D) Dipendenza dei programmi dal formato dei file

**2.** Il valore `19.90` isolato, senza altro contesto, è:

- A) Un'informazione completa
- B) Un dato
- C) Una conoscenza
- D) Uno schema

**3.** Quale componente di un DBMS sceglie il modo più efficiente per eseguire una query?

- A) Il gestore delle connessioni
- B) Il client
- C) L'ottimizzatore
- D) Il volume Docker

**4.** Aggiungere un indice senza dover modificare le query esistenti è un esempio di:

- A) Indipendenza fisica
- B) Atomicità
- C) Indipendenza logica
- D) Durabilità

**5.** Durante un ordine il server si interrompe dopo aver inserito la riga in `ordini` ma prima delle righe di `dettaglio_ordini`. Quale proprietà ACID garantisce che l'ordine parziale non resti nel database?

- A) Atomicità
- B) Isolamento
- C) Durabilità
- D) Consistenza referenziale del client

**6.** In quale modello un record può avere più padri, collegati con puntatori?

- A) Gerarchico
- B) Relazionale
- C) Documentale
- D) Reticolare

**7.** Nel modello relazionale, come si collega un ordine al cliente che lo ha effettuato?

- A) Con un puntatore fisico al record del cliente
- B) Con un valore nella colonna `id_cliente` uguale alla chiave del cliente
- C) Annidando il cliente dentro l'ordine
- D) Con il nome della tabella dei clienti

**8.** Cosa fa questo comando?

```bash
docker run --name db -e MARIADB_ROOT_PASSWORD=x -p 3307:3306 -d mariadb:11
```

- A) Avvia MariaDB raggiungibile dal computer sulla porta 3307
- B) Avvia MariaDB raggiungibile sulla porta 3306 e 3307 dentro il container
- C) Si collega a un server MariaDB esistente sulla porta 3307
- D) Elimina il container `db`

**9.** Hai avviato `mysql -u studente -p` e lanci `SHOW TABLES;`. Ottieni `ERROR 1046 (3D000): No database selected`. Che cosa devi fare?

- A) Riavviare il server
- B) Eseguire `USE negozio;`
- C) Creare un nuovo utente
- D) Aggiungere `\G` alla fine

**10.** Sul database `negozio` (12 clienti, di cui 4 a Torino) cosa restituisce `SELECT COUNT(*) AS n FROM clienti WHERE citta = 'Torino';`?

- A) Una riga con `n = 12`
- B) Una riga con `n = 4`
- C) Quattro righe con il nome dei clienti
- D) Una riga con `n = 8`

---

## Soluzioni

**1 → C)** *Impossibilità di salvare dati su disco.* I file salvano benissimo i dati su disco; A, B e D sono invece problemi reali dell'approccio a file.

**2 → B)** *Un dato.* Senza contesto (di cosa è il prezzo?) non è un'informazione (A) né conoscenza (C); lo schema (D) descrive la struttura, non un valore.

**3 → C)** *L'ottimizzatore.* Il gestore connessioni autentica gli utenti (A), il client invia solo le richieste (B), il volume Docker è un'area di memorizzazione (D).

**4 → A)** *Indipendenza fisica.* Cambia il livello fisico (indici) senza toccare le query. L'indipendenza logica (C) riguarda modifiche allo schema logico; atomicità e durabilità (B, D) sono proprietà ACID, non c'entrano.

**5 → A)** *Atomicità.* La transazione è "tutto o niente": al ripristino viene annullata. L'isolamento (B) riguarda transazioni concorrenti; la durabilità (C) garantisce la permanenza dei soli commit; D non è una proprietà ACID.

**6 → D)** *Reticolare.* Il gerarchico (A) ammette un solo padre; relazionale (B) e documentale (C) non usano puntatori tra record in questo modo.

**7 → B)** *Con un valore nella colonna `id_cliente` uguale alla chiave del cliente.* I puntatori fisici (A) sono del modello reticolare, l'annidamento (C) è tipico dei documenti, il nome della tabella (D) non identifica una riga.

**8 → A)** *Avvia MariaDB raggiungibile dal computer sulla porta 3307.* `-p 3307:3306` associa la porta 3307 dell'host alla 3306 del container. B è errata perché dentro il container la porta resta 3306; C: `docker run` crea un container, non si collega; D: per eliminare serve `docker rm`.

**9 → B)** *Eseguire `USE negozio;`.* L'errore indica che non c'è un database corrente. Riavviare (A) e creare utenti (C) non lo risolve; `\G` (D) cambia solo il formato dell'output.

**10 → B)** *Una riga con `n = 4`.* Torino: Anna Rossi, Luca Verdi, Davide Conti e Marco Rossi. `COUNT(*)` restituisce una sola riga (non C), e conta solo le righe filtrate (non 12), né 8 (che sarebbero i non-Torino, inclusi i NULL).
