# Esercizi 02 – Livello intermedio

Scenario **Biblioteca**: lo script di creazione è nel file [01-livello_base.md](01-livello_base.md). Ogni esercizio parte dal database appena caricato.

## Esercizio 2.1 – Archiviare i prestiti conclusi

1. Crea una tabella `prestiti_archivio` con le stesse colonne di `prestiti` (usa `CREATE TABLE ... LIKE`).
2. Con `INSERT ... SELECT` copia nell'archivio tutti i prestiti **già restituiti** (`data_restituzione` non nulla).
3. Elimina da `prestiti` i prestiti archiviati.
4. Mostra il contenuto dell'archivio e dei prestiti rimasti (id, libro, socio), ordinati per id.
5. Spiega perché conviene fare l'operazione in una transazione e in quale ordine vanno eseguiti i passaggi 2 e 3.

## Esercizio 2.2 – Più copie per i classici

La biblioteca raddoppia le copie dei libri pubblicati **prima del 1960**.

1. Scrivi la `SELECT` di anteprima che mostra id, titolo, anno e copie dei libri interessati.
2. Scrivi lo `UPDATE` corrispondente usando un'espressione nel `SET`.
3. Rileggi i dati. Che cosa succede al libro con 0 copie? Perché il raddoppio non lo "riempie"?

## Esercizio 2.3 – Pulizia dei soci inattivi

1. Elenca i soci con `attivo = 0` che **non hanno mai** effettuato prestiti.
2. Elimina esattamente quei soci con un unico `DELETE` (sottoquery nella `WHERE`).
3. Prova a eliminare il socio 1. Riporta il codice e il messaggio d'errore che ti aspetti e spiega la causa.
4. Prova a inserire un prestito per un socio con id 99: quale errore ottieni e perché?

---

⬅️ [Livello base](01-livello_base.md) · ➡️ [Livello avanzato](03-livello_avanzato.md)
