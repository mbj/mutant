Reading Reports
===============

Mutation output is grouped by selection groups. Each group contains three sections:

1. An identifier for the current group.

   **Format**:

   ```text
   [SUBJECT EXPRESSION]:[SOURCE LOCATION]:[LINENO]
   ```

   **Example**:

   ```text
   Book#add_page:Book#add_page:/home/dev/mutant-examples/lib/book.rb:18
   ```

2. A list of specs that mutant ran to try to kill mutations for the current group.

   **Format**:

   ```text
   - [INTEGRATION]:0:[SPEC LOCATION]:[SPEC DESCRIPTION]
   - [INTEGRATION]:1:[SPEC LOCATION]:[SPEC DESCRIPTION]
   ```

   **Example**:

   ```text
   - rspec:0:./spec/unit/book_spec.rb:9/Book#add_page should return self
   - rspec:1:./spec/unit/book_spec.rb:13/Book#add_page should add page to book
   ```

3. A list of unkilled mutations diffed against the original unparsed source

   **Format**:

   ```text
   [MUTATION TYPE]:[SUBJECT EXPRESSION]:[SOURCE LOCATION]:[SOURCE LINENO]:[IDENTIFIER]
   [DIFF]
   -----------------------
   ```

   - `[MUTATION TYPE]` will be one of the following:
      - `evil` - a mutation of your source was not killed by your tests
      - `neutral` your original source was injected and one or more tests failed
   - `[IDENTIFIER]` - Unique identifier for this mutation

   **Example**:

   ```diff
   evil:Book#add_page:Book#add_page:/home/dev/mutant-examples/lib/book.rb:18:01f69
   @@ -1,6 +1,6 @@
    def add_page(page)
   -  @pages << page
   +  @pages
      @index[page.number] = page
      self
    end
   -----------------------
   evil:Book#add_page:Book#add_page:/home/dev/mutant-examples/lib/book.rb:18:b1ff2
   @@ -1,6 +1,6 @@
    def add_page(page)
   -  @pages << page
   +  self
      @index[page.number] = page
      self
    end
   -----------------------
   ```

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

At this time no machine readable output exists in the opensourced versions of mutant.

## Coverage

The report ends with the number of mutations, and how many of them your tests
killed. Mutant also runs the tests of each subject once against the original
code, as a `neutral` mutation. When they pass, it does not count, as no test
detected anything. When they fail, it counts as alive: mutant cannot tell whether
the tests fail because of a mutation, so the kills of that subject mean nothing.
