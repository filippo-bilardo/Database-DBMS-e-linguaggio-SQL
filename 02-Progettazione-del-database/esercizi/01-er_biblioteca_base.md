# Esercizi 01 – Modello E/R della Biblioteca (livello base)

## Lo scenario

> Una biblioteca comunale gestisce **libri**, **autori**, **soci** e **prestiti**.
>
> - Di ogni libro si conoscono ISBN (univoco), titolo, anno di pubblicazione ed editore. Un libro può avere più autori e un autore può aver scritto più libri.
> - Di ogni autore: nome, cognome, nazionalità (facoltativa) e anno di nascita.
> - La biblioteca possiede una o più **copie fisiche** di ogni libro; ogni copia ha un numero progressivo all'interno del libro (copia 1, 2, 3…), una collocazione (scaffale) e uno stato (disponibile, in prestito, smarrita).
> - Ogni socio ha un numero di tessera univoco, nome, cognome, email, data di iscrizione e un recapito telefonico (può averne più d'uno).
> - Un **prestito** riguarda un socio e una copia, ha la data di inizio, la data prevista di restituzione e la data effettiva di restituzione (assente finché la copia non è rientrata). Una stessa copia può essere prestata più volte nel tempo, ma a un solo socio per volta.

## Esercizio 1 – Entità, attributi, chiavi

1. Individua le entità del testo, distinguendole dagli attributi.
2. Per ogni entità elenca gli attributi, specificando quelli opzionali, quelli composti e quelli multivalore.
3. Individua per ogni entità le chiavi candidate e scegli la chiave primaria, motivando la scelta (naturale o surrogata?).
4. Quale entità è **debole**? Da quale entità dipende e quale è la sua chiave?
5. Esiste un attributo *derivato* che conviene non memorizzare? (Ad esempio relativo al ritardo di restituzione o al numero di copie disponibili.)

## Esercizio 2 – Associazioni e cardinalità

1. Individua tutte le associazioni tra le entità e dai loro un nome (verbo).
2. Per ciascuna scrivi la cardinalità (min, max) per entrambi i lati e il tipo (1:1, 1:N, N:M).
3. Individua gli eventuali attributi propri delle associazioni.
4. Disegna lo schema completo con un diagramma Mermaid `erDiagram` (entità con gli attributi principali, PK/FK/UK indicati).
5. Il prestito è un'entità o un'associazione N:M fra Socio e Copia con attributi? Discuti le due scelte e spiega perché qui si preferisce una delle due (suggerimento: lo stesso socio può prendere in prestito la stessa copia più volte).

---

⬅️ [README del capitolo](../README.md) · ➡️ [Esercizi 02](02-schema_relazionale_biblioteca.md)
