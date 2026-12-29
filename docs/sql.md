# SQL Mutations

The `mutant-sql` plugin mutates SQL in heredocs tagged `SQL`, with a [hook](/docs/hooks.md):

```ruby
User.find_by_sql(<<~SQL)
  SELECT * FROM users WHERE deleted_at IS NULL ORDER BY created_at DESC
SQL
```

## Setup

Add `gem 'mutant-sql', require: false` to the `Gemfile`, and list the plugin in the configuration file:

```yml
plugins:
  - sql
```

## Mutations

| Original | Mutation |
|---|---|
| `a AND b` | `a OR b` |
| `a OR b` | `a AND b` |
| `a IS NULL` | `a IS NOT NULL` |
| `a IS NOT NULL` | `a IS NULL` |
| `a IN (1, 2)` | `a NOT IN (1, 2)` |
| `a NOT IN (1, 2)` | `a IN (1, 2)` |
| `EXISTS (...)` | `NOT EXISTS (...)` |
| `NOT EXISTS (...)` | `EXISTS (...)` |
| `ORDER BY a ASC` | `ORDER BY a DESC` |
| `ORDER BY a DESC` | `ORDER BY a ASC` |

## Limits

[pg_query](https://github.com/pganalyze/pg_query) reads the queries with the parser of PostgreSQL. A
heredoc gets no SQL mutations if it interpolates Ruby, or if it is not valid PostgreSQL. The plugin
also omits a mutation if pg_query cannot turn it back into the same query. It drops the parentheses of
`(a AND b) IS NULL`, for example.
