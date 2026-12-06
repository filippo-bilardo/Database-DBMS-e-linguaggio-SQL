# Appendice C – Differenze tra dialetti SQL

| Aspetto | MariaDB/MySQL | PostgreSQL | SQLite |
|---|---|---|---|
| Chiave auto-incrementale | `AUTO_INCREMENT` | `SERIAL` / `GENERATED ... AS IDENTITY` | `INTEGER PRIMARY KEY` (`AUTOINCREMENT`) |
| Limite righe | `LIMIT n OFFSET m` | `LIMIT n OFFSET m` / `FETCH FIRST` | `LIMIT n OFFSET m` |
| Concatenazione | `CONCAT(a,b)` | `a \|\| b` | `a \|\| b` |
| Booleano | `TINYINT(1)` / `BOOLEAN` | `BOOLEAN` | interi 0/1 |
| Tipi data | `DATE`, `DATETIME`, `TIMESTAMP` | `DATE`, `TIMESTAMP` | testo/numeri, funzioni `date()` |
| Formato data | `DATE_FORMAT` | `TO_CHAR` | `strftime` |
| Differenza date | `DATEDIFF(a,b)` | `a - b` | `julianday(a)-julianday(b)` |
| Aggregazione testo | `GROUP_CONCAT` | `STRING_AGG` | `group_concat` |
| Upsert | `ON DUPLICATE KEY UPDATE` | `ON CONFLICT DO UPDATE` | `ON CONFLICT DO UPDATE` |
| FULL OUTER JOIN | emulato con `UNION` | nativo | recente (≥ 3.39) |
| INTERSECT / EXCEPT | MariaDB ≥ 10.3; MySQL ≥ 8.0.31 | nativi | nativi |
| CHECK | applicato (MySQL ≥ 8.0.16, MariaDB ≥ 10.2) | applicato | applicato |
| Chiavi esterne | solo InnoDB | sempre | `PRAGMA foreign_keys = ON` |
| Tipizzazione | rigida | rigida | dinamica (affinità) |
| Quote identificatori | `` `nome` `` | `"nome"` | `"nome"` o `` ` `` |
