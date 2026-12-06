# Esercizi 01 – Concetti di base (scenario Biblioteca)

**Scenario.** Una biblioteca comunale gestisce **libri**, **autori**, **soci** e **prestiti**. Oggi tiene tutto in tre fogli Excel: `libri.xlsx` (titolo, autore, nome e telefono dell'autore, anno), `soci.xlsx` (nome, cognome, email, telefono) e `prestiti.xlsx` (titolo, nome e cognome del socio, data prestito, data restituzione).

## Esercizio 1.1 – Dato, informazione, conoscenza (Base)

Per ciascun elemento indica se è un dato, un'informazione o una conoscenza:

a) `2024-03-15`
b) "Il socio Mario Esposito ha preso in prestito *Il nome della rosa* il 15/03/2024"
c) "Il 70 % dei prestiti riguarda romanzi: conviene acquistarne di più"
d) `978-88-452-9987-1`

## Esercizio 1.2 – Problemi dei file (Base)

Individua nei tre fogli almeno **quattro** problemi (ridondanza, incoerenza, ecc.), ciascuno con un esempio concreto. Poi indica, per ciascuno, come lo risolverebbe un DBMS.

## Esercizio 1.3 – Livelli di astrazione (Intermedio)

Associa ogni elemento al livello **esterno**, **logico** o **fisico**:

a) la tabella `soci` con la colonna `email` UNIQUE
b) una vista per i bibliotecari che mostra solo titolo e stato dei prestiti
c) un indice sulla colonna `titolo`
d) i file `.ibd` sul disco del server

## Esercizio 1.4 – ACID (Intermedio)

Il prestito di un libro richiede: (1) inserire il prestito, (2) segnare il libro come "non disponibile". Descrivi uno scenario in cui manca ciascuna proprietà ACID (una per volta) e le conseguenze per la biblioteca.

## Esercizio 1.5 – Lettura di un output (Base)

Spiega che cosa significano le colonne `Field`, `Type`, `Null`, `Key`, `Extra` leggendo questo output e dì quale colonna ammette valori mancanti:

```text
+-------------+-------------+------+-----+---------+----------------+
| Field       | Type        | Null | Key | Default | Extra          |
+-------------+-------------+------+-----+---------+----------------+
| id_socio    | int(11)     | NO   | PRI | NULL    | auto_increment |
| cognome     | varchar(50) | NO   |     | NULL    |                |
| telefono    | varchar(20) | YES  |     | NULL    |                |
+-------------+-------------+------+-----+---------+----------------+
```

---
➡️ [Esercizi 02](02-modelli_e_ambiente.md)
