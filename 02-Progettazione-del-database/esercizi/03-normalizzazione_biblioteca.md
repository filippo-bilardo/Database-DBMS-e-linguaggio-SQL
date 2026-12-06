# Esercizi 03 – Normalizzazione nella Biblioteca (livello avanzato)

## Esercizio 6 – Dal foglio alle forme normali

Il bibliotecario tiene un unico foglio dei prestiti:

```text
prestiti_foglio(tessera, nome_socio, comune, isbn, titolo, editore, sede_editore, autori, data_prestito, data_restituzione)
```

| tessera | nome_socio | comune | isbn | titolo | editore | sede_editore | autori | data_prestito | data_restituzione |
|--:|---|---|---|---|---|---|---|---|---|
| 101 | Giulia Serra | Cuneo | 978-88-0001 | Il sentiero | Alba Edizioni | Torino | M. Corti, L. Bassi | 2024-03-02 | 2024-03-20 |
| 101 | Giulia Serra | Cuneo | 978-88-0002 | Notti d'estate | Alba Edizioni | Torino | R. Fenoglio | 2024-03-02 | NULL |
| 102 | Paolo Valle | Asti | 978-88-0001 | Il sentiero | Alba Edizioni | Torino | M. Corti, L. Bassi | 2024-04-11 | 2024-04-25 |
| 103 | Irene Lodi | Alba | 978-88-0003 | Atlante dei fiumi | Monte Editore | Aosta | A. Rivetti | 2024-04-12 | NULL |

Requisiti: un socio ha un solo nome e un solo comune; un ISBN identifica un solo titolo e un solo editore; un editore ha una sola sede; un socio può prendere lo stesso libro più volte in date diverse.

1. Quale vincolo di 1FN viene violato? Riscrivi la tabella in 1FN e indica la chiave (suggerimento: considera anche la data).
2. Elenca tutte le dipendenze funzionali e classificale (piene, parziali, transitive).
3. Porta lo schema in 2FN, poi in 3FN, scrivendo le tabelle risultanti con PK e FK.
4. Elenca (per esempio) un'anomalia di aggiornamento, una di inserimento e una di cancellazione presenti nella tabella di partenza.
5. Dimostra che la scomposizione è senza perdita: quali JOIN ricostruiscono il foglio?
6. Come gestisci gli *autori* multipli? Che tipo di associazione ottieni e con quale tabella ponte?

## Esercizio 7 – 3FN ma non BCNF

La biblioteca organizza gruppi di lettura. Ogni gruppo ha un solo animatore; ogni animatore guida un solo gruppo; un socio può partecipare a più gruppi ma è seguito, per ciascun gruppo, dal relativo animatore.

```text
partecipazioni(socio, gruppo, animatore)
```

1. Scrivi le dipendenze funzionali e individua le chiavi candidate.
2. La relazione è in 3FN? E in BCNF? Giustifica usando la definizione.
3. Individua la ridondanza concreta che si ha in caso di molti soci.
4. Scomponi in BCNF e dimmi se si perde qualche dipendenza funzionale. Come si potrebbe far rispettare comunque il vincolo?

## Esercizio 8 – Verifica sui dati e denormalizzazione

Dopo la normalizzazione la biblioteca vuole spesso mostrare in una stampa "titolo, nome del socio e data del prestito".

1. Scrivi (in SQL) la query che ricostruisce l'elenco dei prestiti con titolo e nome del socio, usando lo schema 3FN dell'esercizio 6 (nomi di tabella e colonne a tua scelta, coerenti con la soluzione).
2. Scrivi una query che verifichi, sulla tabella piatta, che la DF `tessera → comune` non sia violata.
3. Una vista (VIEW) risolverebbe il problema delle prestazioni o solo quello della comodità? Argomenta e indica un caso in cui la denormalizzazione sarebbe giustificata.

---

⬅️ [Esercizi 02](02-schema_relazionale_biblioteca.md) · [README del capitolo](../README.md) · Soluzioni: [appendice](../../appendici/soluzioni/02-progettazione-del-database.md)
