# Esercizi 02 – Schema relazionale della Biblioteca (livello intermedio)

Si usa lo scenario Biblioteca descritto negli [esercizi 01](01-er_biblioteca_base.md) (libri, autori, copie, soci, prestiti).

## Esercizio 3 – Traduzione E/R → relazionale

Partendo dallo schema E/R ottenuto negli esercizi 01:

1. Traduci ogni entità in una tabella, indicando la chiave primaria. Per l'entità debole *Copia* indica la chiave composta.
2. Traduci l'associazione N:M Libro–Autore: nome della tabella ponte, colonne, chiave primaria.
3. Traduci l'attributo multivalore *telefono* del socio.
4. Traduci l'associazione che coinvolge i prestiti: dove stanno le chiavi esterne? Qual è la PK della tabella `prestiti`?
5. Scrivi lo schema finale nella notazione testuale del capitolo (`tabella(col PK, col FK → altra, col?)`), con `?` per gli attributi opzionali.

## Esercizio 4 – Vincoli e politiche di integrità

Per lo schema dell'esercizio 3:

1. Indica quali colonne sono `NOT NULL`, quali `UNIQUE` e quali richiedono un `CHECK` (ad esempio data di restituzione prevista non anteriore alla data di prestito).
2. Per ciascuna chiave esterna scegli la politica `ON DELETE` (RESTRICT, CASCADE, SET NULL) e motivala. In particolare: cosa deve accadere alle copie se si cancella un libro dal catalogo? E ai prestiti storici se si cancella un socio?
3. Quale messaggio d'errore di MariaDB si ottiene se si inserisce un prestito con un `id_socio` inesistente? (Indica il numero e il testo iniziale.)
4. Dato il prestito con `data_restituzione` NULL, spiega cosa significa e come la FK e il NULL interagiscono (la colonna è una FK? Perché sì o perché no?).

## Esercizio 5 – Strategie per una generalizzazione

La biblioteca vuole gestire anche il **personale** (bibliotecari con stipendio e turno). Sia i soci sia il personale hanno nome, cognome, email; una persona può essere socio e bibliotecario insieme.

1. Disegna con `erDiagram` l'entità *Persona* generalizzata in *Socio* e *Bibliotecario*.
2. La generalizzazione è totale o parziale? Esclusiva o sovrapposta?
3. Scegli una delle tre strategie di traduzione (accorpare nel padre, nei figli, una tabella per entità) e giustifica la scelta alla luce delle risposte precedenti.

---

⬅️ [Esercizi 01](01-er_biblioteca_base.md) · ➡️ [Esercizi 03](03-normalizzazione_biblioteca.md)
