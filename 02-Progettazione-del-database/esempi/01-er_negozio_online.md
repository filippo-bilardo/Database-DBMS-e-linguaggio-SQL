# Esempio 01 – Progettare lo schema E/R del Negozio online

**Livello:** Base

## Traccia

Partendo dai requisiti del Negozio online, individua entità, attributi, chiavi e associazioni con le relative cardinalità, e disegna lo schema E/R.

> *Requisiti.* Il negozio vende prodotti, ciascuno con nome, prezzo e giacenza, appartenenti al più a una categoria (nome univoco). I clienti hanno nome, cognome, email univoca, città (facoltativa) e data di iscrizione. Un cliente effettua ordini; di ogni ordine si registrano data e stato (in lavorazione, spedito, consegnato, annullato). Ogni ordine contiene uno o più prodotti con la quantità e il prezzo unitario applicato. I clienti possono recensire i prodotti con un voto da 1 a 5 e un commento facoltativo.

## Soluzione

**Passo 1 – Sostantivi e verbi.**

| Sostantivo | Decisione | Motivo |
|---|---|---|
| prodotto, categoria, cliente, ordine, recensione | **entità** | hanno attributi propri e vita autonoma |
| nome, prezzo, giacenza, email, città, data, stato, voto, commento | **attributi** | proprietà elementari |
| quantità, prezzo unitario | attributi **dell'associazione** *contiene* | dipendono dalla coppia ordine–prodotto |

| Verbo | Associazione |
|---|---|
| appartiene a | Prodotto – Categoria |
| effettua | Cliente – Ordine |
| contiene | Ordine – Prodotto |
| recensisce | Cliente – Prodotto |

**Passo 2 – Chiavi.** Per ogni entità scegliamo una chiave surrogata numerica (`id_...`) e dichiariamo univoci gli identificatori naturali: `categoria.nome`, `cliente.email`.

**Passo 3 – Cardinalità.**

| Associazione | Lato A | Lato B | Tipo |
|---|---|---|---|
| Categoria – Prodotto | una categoria: (0,N) prodotti | un prodotto: (0,1) categoria | 1:N |
| Cliente – Ordine | un cliente: (0,N) ordini | un ordine: (1,1) cliente | 1:N |
| Ordine – Prodotto | un ordine: (1,N) prodotti | un prodotto: (0,N) ordini | N:M |
| Cliente – Prodotto (recensione) | un cliente: (0,N) | un prodotto: (0,N) | N:M |

**Controlli sui dati.** Il prodotto "Poster vintage" non ha categoria: per questo il minimo lato Prodotto è 0. I clienti Anna Bruno, Chiara Marino e Marco Rossi non hanno ordini: per questo il minimo lato Cliente è 0.

**Passo 4 – Diagramma.**

```mermaid
erDiagram
    CATEGORIA |o--o{ PRODOTTO : classifica
    CLIENTE ||--o{ ORDINE : effettua
    ORDINE }o--o{ PRODOTTO : contiene
    CLIENTE }o--o{ PRODOTTO : recensisce

    CATEGORIA {
        int id_categoria PK
        string nome UK
    }
    CLIENTE {
        int id_cliente PK
        string nome
        string cognome
        string email UK
        string citta "opzionale"
        date data_iscrizione
    }
    PRODOTTO {
        int id_prodotto PK
        string nome
        decimal prezzo
        int giacenza
    }
    ORDINE {
        int id_ordine PK
        date data_ordine
        string stato
    }
```

Gli attributi delle associazioni N:M, che Mermaid non può mostrare sulla linea, sono: *contiene* (`quantita`, `prezzo_unitario`) e *recensisce* (`voto`, `commento`).

**Perché non `totale` in ORDINE?** Il totale è derivabile (somma di quantità × prezzo_unitario) e non si memorizza: eviteremmo un calcolo, ma introdurremmo il rischio di incoerenza.

---

⬅️ [README del capitolo](../README.md) · ➡️ [Esempio 02](02-traduzione_negozio_schema.md)
