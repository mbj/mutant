mutant-tldr
===========

Before starting with mutant it's recommended to understand the
[nomenclature](/docs/nomenclature.md).

## Setup

To add mutant to your [tldr](https://github.com/tendersearls/tldr) code base you need to:

1. Add `mutant-tldr` as development dependency to your `Gemfile` or `.gemspec`

   This may look like:

   ```ruby
   # A gemfile
   gem 'mutant-tldr'
   ```

2. Add `require 'mutant/tldr/coverage'` to your test environment (for example to your `test/helper.rb`)

   Example:

   ```ruby
   require 'tldr'
   require 'mutant/tldr/coverage'

   class YourTestBaseClass < TLDR
     # ...
   ```

3. Add `.cover` call sites to your test suite to mark them as eligible for killing mutations in subjects.

   Example:

   ```ruby
   class YourLibrarySomeClassTest < YourTestBaseClass
     cover YourLibrary::SomeClass # tells mutant which subjects this test should cover
     cover 'YourLibrary::SomeClass#some_method' # alternative for more fine-grained control
     # ...
   ```

4. Run mutant against the tldr integration

   First verify tests work with mutant's test runner:
   ```sh
   bundle exec mutant test --include lib --require 'your_library.rb' --integration tldr
   ```

   Then run mutation testing:
   ```sh
   bundle exec mutant run --include lib --require 'your_library.rb' --integration tldr -- 'YourLibrary*'
   ```

   See the [test runner documentation](/docs/test-runner.md) for details on `mutant test`.

## Configuration

Mutant loads the same tests as the `tldr` command. It loads `test/helper.rb`, and
reads options such as `paths`, `helper_paths` and `exclude_names` from the `.tldr.yml`
of your project.

It ignores the options that decide how tldr runs the tests, such as `timeout`,
`parallel`, `fail_fast` and `reporter`, as mutant runs the tests itself. Use the
[mutation timeout](/docs/configuration.md#mutation) of mutant to limit how long the
tests may run.
