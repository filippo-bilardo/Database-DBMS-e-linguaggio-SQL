# Appendice A – Cheat sheet SQL

## DDL
```sql
CREATE DATABASE negozio CHARACTER SET utf8mb4;
USE negozio;
CREATE TABLE t (id INT AUTO_INCREMENT PRIMARY KEY, nome VARCHAR(50) NOT NULL UNIQUE,
  id_c INT, FOREIGN KEY (id_c) REFERENCES c(id) ON DELETE SET NULL);
ALTER TABLE t ADD COLUMN note TEXT;
ALTER TABLE t DROP COLUMN note;
DROP TABLE t;
CREATE INDEX idx_nome ON t (nome);
```

## DML
```sql
INSERT INTO t (nome) VALUES ('a'), ('b');
UPDATE t SET nome = 'x' WHERE id = 1;
DELETE FROM t WHERE id = 1;
TRUNCATE TABLE t;
```

## Query
```sql
SELECT DISTINCT col, expr AS alias
FROM t1 JOIN t2 ON t2.fk = t1.pk
WHERE cond
GROUP BY col HAVING COUNT(*) > 1
ORDER BY col DESC
LIMIT 10 OFFSET 0;
```

| Operatore | Esempio |
|---|---|
| Confronto | `=  <>  <  <=  >  >=` |
| Intervallo / insieme | `BETWEEN 1 AND 5`, `IN (1,2)` |
| Pattern | `LIKE 'A%'` |
| NULL | `IS NULL`, `IS NOT NULL`, `COALESCE(x, 0)` |
| Aggregati | `COUNT SUM AVG MIN MAX` |
| Join | `INNER`, `LEFT`, `RIGHT`, `CROSS` |
| Insiemi | `UNION`, `UNION ALL` |

## Ordine logico di esecuzione
`FROM/JOIN → WHERE → GROUP BY → HAVING → SELECT → DISTINCT → ORDER BY → LIMIT`

## Transazioni e permessi
```sql
START TRANSACTION; ... COMMIT;  -- oppure ROLLBACK;
CREATE USER 'app'@'localhost' IDENTIFIED BY '...';
GRANT SELECT, INSERT ON negozio.* TO 'app'@'localhost';
REVOKE INSERT ON negozio.* FROM 'app'@'localhost';
```

## Client mysql
`SHOW DATABASES; SHOW TABLES; DESCRIBE t; SHOW CREATE TABLE t; SOURCE file.sql; \G (output verticale)`
