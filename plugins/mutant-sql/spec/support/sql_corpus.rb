# frozen_string_literal: true

module MutantSpec
  # Real PostgreSQL statements covering the shapes the SQL mutator walks.
  #
  # Every statement in DIVERSE parses with pg_query, mutates without a
  # segfault, and every emitted mutation reparses and has no malformed NOT.
  module SqlCorpus
    DIVERSE = [
      # 1. WHERE / boolean nesting (AND/OR, all six comparison ops)
      'SELECT 1 FROM t WHERE a = 1',
      'SELECT 1 FROM t WHERE a <> 1',
      'SELECT 1 FROM t WHERE a < 1',
      'SELECT 1 FROM t WHERE a <= 1',
      'SELECT 1 FROM t WHERE a > 1',
      'SELECT 1 FROM t WHERE a >= 1',
      'SELECT 1 FROM t WHERE a = 1 AND b = 2',
      'SELECT 1 FROM t WHERE a = 1 OR b = 2',
      'SELECT 1 FROM t WHERE a = 1 AND b = 2 AND c = 3',
      'SELECT 1 FROM t WHERE a = 1 AND (b = 2 OR c = 3)',
      'SELECT 1 FROM t WHERE (a = 1 OR b = 2) AND (c = 3 OR d = 4)',
      'SELECT 1 FROM t WHERE a < 1 AND b >= 2 OR c <> 3',
      # 2. IN / NOT IN
      'SELECT 1 FROM t WHERE a IN (1, 2, 3)',
      'SELECT 1 FROM t WHERE a NOT IN (1, 2, 3)',
      'SELECT 1 FROM t WHERE a IN (SELECT b FROM u)',
      'SELECT 1 FROM t WHERE a NOT IN (SELECT b FROM u)',
      # 3. IS NULL / IS NOT NULL
      'SELECT 1 FROM t WHERE a IS NULL',
      'SELECT 1 FROM t WHERE a IS NOT NULL',
      'SELECT 1 FROM t WHERE a IS NULL AND b IS NOT NULL',
      # 4. LIKE / NOT LIKE
      "SELECT 1 FROM t WHERE a LIKE 'x%'",
      "SELECT 1 FROM t WHERE a NOT LIKE 'x%'",
      "SELECT 1 FROM t WHERE a LIKE '%or%' AND b = 1",
      "SELECT 1 FROM t WHERE a ILIKE 'X%'",
      # 5. BETWEEN / NOT BETWEEN / BETWEEN SYMMETRIC
      'SELECT 1 FROM t WHERE a BETWEEN 1 AND 5',
      'SELECT 1 FROM t WHERE a NOT BETWEEN 1 AND 5',
      'SELECT 1 FROM t WHERE a BETWEEN SYMMETRIC 5 AND 1',
      'SELECT 1 FROM t WHERE a NOT BETWEEN SYMMETRIC 5 AND 1',
      'SELECT 1 FROM t WHERE a BETWEEN 1 AND 5 AND b = 2',
      # 6. IS DISTINCT FROM / IS NOT DISTINCT FROM
      'SELECT 1 FROM t WHERE a IS DISTINCT FROM b',
      'SELECT 1 FROM t WHERE a IS NOT DISTINCT FROM b',
      'SELECT 1 FROM t WHERE a IS DISTINCT FROM 1 AND b = 2',
      # 7. ORDER BY ASC/DESC + NULLS FIRST/LAST
      'SELECT 1 FROM t ORDER BY a ASC',
      'SELECT 1 FROM t ORDER BY a DESC',
      'SELECT 1 FROM t ORDER BY a ASC NULLS FIRST',
      'SELECT 1 FROM t ORDER BY a DESC NULLS LAST',
      'SELECT 1 FROM t ORDER BY a ASC NULLS LAST, b DESC NULLS FIRST',
      'SELECT 1 FROM t ORDER BY a',
      # 8. EXISTS / NOT EXISTS (incl. nested & correlated) — segfault-prone shapes
      'SELECT 1 FROM t WHERE EXISTS (SELECT 1 FROM u)',
      'SELECT 1 FROM t WHERE NOT EXISTS (SELECT 1 FROM u)',
      'SELECT 1 FROM t WHERE EXISTS (SELECT 1 FROM u WHERE u.id = t.id)',
      'SELECT 1 FROM t WHERE NOT EXISTS (SELECT 1 FROM u WHERE u.id = t.id)',
      'SELECT 1 FROM t WHERE a = 1 AND EXISTS (SELECT 1 FROM u)',
      'SELECT 1 FROM t WHERE a = 1 AND NOT EXISTS (SELECT 1 FROM u)',
      'SELECT 1 FROM t WHERE EXISTS (SELECT 1 FROM u WHERE EXISTS (SELECT 1 FROM v))',
      'SELECT 1 FROM t WHERE NOT EXISTS (SELECT 1 FROM u WHERE NOT EXISTS (SELECT 1 FROM v))',
      # 9. Generic NOT(x) shapes (the new reduction)
      'SELECT 1 FROM t WHERE NOT (a = 1)',
      'SELECT 1 FROM t WHERE NOT (a = 1 AND b = 2)',
      'SELECT 1 FROM t WHERE NOT (a = 1 OR b = 2)',
      'SELECT 1 FROM t WHERE NOT (a IN (1, 2))',
      'SELECT 1 FROM t WHERE a = 1 AND NOT (b = 2)',
      # 10. Set operations (UNION ALL → UNION reduction)
      'SELECT a FROM t UNION ALL SELECT b FROM u',
      'SELECT a FROM t UNION SELECT b FROM u',
      'SELECT a FROM t INTERSECT ALL SELECT b FROM u',
      'SELECT a FROM t EXCEPT ALL SELECT b FROM u',
      'SELECT a FROM t UNION ALL SELECT b FROM u UNION ALL SELECT c FROM v',
      # 11. JOINs
      'SELECT * FROM t JOIN u ON t.id = u.id',
      'SELECT * FROM t LEFT JOIN u ON t.id = u.id',
      'SELECT * FROM t INNER JOIN u ON t.id = u.id AND t.a = u.b',
      'SELECT * FROM t JOIN u ON t.id = u.id JOIN v ON u.id = v.id',
      # 12. GROUP BY / HAVING aggregates
      'SELECT a, COUNT(*) FROM t GROUP BY a',
      'SELECT a, COUNT(*) FROM t GROUP BY a HAVING COUNT(*) > 1',
      'SELECT a, SUM(b) FROM t GROUP BY a HAVING SUM(b) >= 10 AND a <> 0',
      # 13. Window functions
      'SELECT a, ROW_NUMBER() OVER (ORDER BY a DESC) FROM t',
      'SELECT a, SUM(b) OVER (PARTITION BY a ORDER BY b ASC) FROM t',
      'SELECT a, LAG(a) OVER (ORDER BY a ASC NULLS FIRST) FROM t',
      # 14. CASE
      "SELECT CASE WHEN a = 1 THEN 'x' WHEN a = 2 THEN 'y' ELSE 'z' END FROM t",
      "SELECT CASE WHEN a = 1 AND b = 2 THEN 'x' ELSE 'z' END FROM t",
      # 15. CTE (WITH)
      'WITH cte AS (SELECT a FROM t WHERE a = 1) SELECT * FROM cte',
      'WITH cte AS (SELECT a FROM t WHERE a = 1 AND b = 2), ' \
      'cte2 AS (SELECT a FROM cte WHERE a <> 3) SELECT * FROM cte2',
      # 16. Regex edge cases (AST-over-regex proof)
      "SELECT 1 FROM t WHERE note = 'a OR b' AND active = 1",
      "SELECT 1 FROM t WHERE note = 'a AND b' AND active = 1",
      "SELECT 1 FROM t WHERE note = 'x IN y' AND a IN (1, 2)",
      'SELECT orders FROM t WHERE orders = 1 AND active = 1',
      "SELECT 1 FROM t WHERE note = 'LIKE is not an operator here' AND a LIKE 'x%'",
      'SELECT 1 FROM t WHERE /* a OR b */ a = 1 AND b = 2',
      'SELECT 1 FROM t WHERE a = 1 -- trailing OR',
      # 17. Subqueries in SELECT list / scalar contexts
      'SELECT a, (SELECT b FROM u WHERE u.id = t.id) FROM t',
      'SELECT a, (SELECT MAX(b) FROM u) FROM t',
      # 18. Multi-flip integration
      "SELECT * FROM users WHERE name IS NULL AND age IN (1, 2) AND status = 'active' " \
      "AND score BETWEEN 0 AND 100 AND email LIKE '%@x.com' " \
      'ORDER BY created_at DESC NULLS LAST',
      'SELECT * FROM t WHERE a IS DISTINCT FROM b AND c NOT BETWEEN 1 AND 5 OR d IS NOT NULL ' \
      'ORDER BY a ASC NULLS FIRST, b DESC',
      'SELECT a FROM t WHERE NOT (a = 1 AND b = 2) AND EXISTS (SELECT 1 FROM u) UNION ALL SELECT b FROM u'
    ].freeze
  end
end
