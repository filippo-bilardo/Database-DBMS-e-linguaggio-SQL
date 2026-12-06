# Esercizi 03 – Sfide (scenario Biblioteca)

## Esercizio 3.1 – Sessione guidata (Intermedio)

Supponi di avere lo script `biblioteca.sql` (fornito dal bibliotecario) che crea il database `biblioteca` con tabelle `autori`, `libri`, `soci`, `prestiti`. Scrivi la **sequenza di comandi** (shell + client) per: collegarti come utente `studente`, eseguire lo script, selezionare il database, elencare le tabelle, vedere la struttura di `libri`, uscire. Indica per ogni comando che cosa ti aspetti di vedere.

## Esercizio 3.2 – Utente dedicato (Intermedio)

Scrivi le istruzioni SQL per creare l'utente `bibliotecario` (password a scelta) con privilegi **solo di lettura** (`SELECT`) sul database `biblioteca`. Perché è preferibile a usare `root` nell'applicazione?

## Esercizio 3.3 – Prime query (Base/Intermedio)

Nella tabella `libri(id_libro, titolo, id_autore, anno)` scrivi le query per: (a) tutti i titoli; (b) i libri pubblicati dopo il 2000 ordinati per titolo; (c) il numero di libri. Per ciascuna descrivi la forma dell'output (numero di colonne, numero di righe) senza inventare dati.

## Esercizio 3.4 – Confronto di ambienti (Avanzato)

Compila una tabella che confronta installazione nativa, Docker e Codespaces per: tempo di avvio, isolamento, riproducibilità, persistenza dati, requisiti del computer. Raccomanda un'opzione per una classe di 25 studenti con computer eterogenei e giustifica.

## Esercizio 3.5 – Excel vs database (Avanzato)

Redigi un breve ragionamento (10-15 righe) per convincere il direttore della biblioteca a passare dai fogli Excel a un DBMS, usando almeno **tre** proprietà del DBMS viste nel capitolo e un esempio concreto per ciascuna.

---
⬅️ [Esercizi 02](02-modelli_e_ambiente.md) | [Soluzioni](../../appendici/soluzioni/01-ambiente-e-fondamenti.md)
