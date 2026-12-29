Reading Reports
===============

`mutant run` prints a report of the alive mutations, grouped by subject. It shows
the first alive mutation of each subject:

```text
Book#add_page:/home/dev/mutant-examples/lib/book.rb:18
tests: 2, runtime: 0.62s, killtime: 0.28s
evil:Book#add_page:/home/dev/mutant-examples/lib/book.rb:18:710fd
-----------------------
@@ -1,5 +1,5 @@
 def add_page(page)
-  @pages << page
+  @pages << nil
   @index[page.number] = page
   self
 end
-----------------------
(4 more alive mutation(s), use `mutant session subject Book#add_page` to see all details)
```

1. The first line identifies the subject:

   ```text
   [SUBJECT EXPRESSION]:[SOURCE PATH]:[SOURCE LINENO]
   ```

2. The second line has the number of tests that mutant selected for the subject, and
   the time it took to run them against its mutations.

3. Each mutation starts with a line that identifies it, followed by a diff against
   the original unparsed source:

   ```text
   [MUTATION TYPE]:[SUBJECT EXPRESSION]:[SOURCE PATH]:[SOURCE LINENO]:[IDENTIFIER]
   ```

   - `[MUTATION TYPE]` will be one of the following:
      - `evil` - a mutation of your source was not killed by your tests
      - `neutral` - your original source was injected and one or more tests failed
   - `[IDENTIFIER]` - Unique identifier for this mutation

## All alive mutations

Mutant records the full results of each run, so you can read them without running
it again:

```bash
# List all subjects with their alive and total mutation counts
mutant session subject

# Show all alive mutations of one subject, and the tests selected for it
mutant session subject 'Book#add_page'

# Show all alive mutations of all subjects
mutant session show
```

See [Session History](/README.md#session-history) for how to read earlier runs.

## Subjects without tests

Mutant does not run the mutations of a subject when it selected no tests for it,
as nothing could kill them. They count as alive, and the report lists these
subjects on their own, without diffs:

```text
Book#remove_page:/home/dev/mutant-examples/lib/book.rb:24 (7 mutations)
```

Add tests for the subject, or see [Test Selection](/docs/test-selection.md) if you
expected mutant to select existing ones. `mutant session subject 'Book#remove_page'`
prints the mutations.

See [What is an Alive Mutation?](/README.md#what-is-an-alive-mutation) for how to act on each
surviving mutation in the report.

For machine readable results, read the JSON files that mutant writes to
`.mutant/results/`. They are gzip compressed, and the
[Session JSON Schema](/docs/session-json-schema.yml) describes their format.

## Coverage

The report ends with the number of mutations, and how many of them your tests
killed. Mutant also runs the tests of each subject once against the original
code, as a `neutral` mutation. When they pass, it does not count, as no test
detected anything. When they fail, it counts as alive: mutant cannot tell whether
the tests fail because of a mutation, so the kills of that subject mean nothing.

Tests that time out or abort on the original code fail too, even though a timeout
covers a mutation by default. The report ends with a list of all these subjects:

```text
The tests of these subjects do not pass on the original code. Mutant cannot trust
the kills of their mutations:
Book#print:/home/dev/mutant-examples/lib/book.rb:31 (ran into the timeout of 5 seconds)
```

Fix these first. For a timeout, speed up the tests or increase the
[mutation timeout](/docs/configuration.md#mutation).
