# Configuration

There are 3 ways of configuring mutant:

1. In the source code via processing comments.
2. Via the CLI
3. Via a config file.

### Processing Comments

Mutant currently only supports the `mutant:disable` directive that can be added in a
source code comment to ignore a specific subject.

Example:

```ruby
class SomeClass
  # mutant:disable
  def some_method
  end
end
```

The comment also applies when the method is an argument of a macro, or has a Sorbet
signature:

```ruby
class SomeClass
  # mutant:disable
  private def some_method
  end

  # mutant:disable
  sig { void }
  def other_method
  end
end
```

More inline configuration will be made available over time.

### Configuration File

Mutant can be configured with a config file that can be named one of the following: `.mutant.yml`, `config/mutant.yml`, or `mutant.yml`

To load another file instead, for example one that several projects share, pass its path to `--config`:

```sh
bundle exec mutant run --config ../shared/mutant.yml
```

Relative paths, both of the file and in it, start at the directory mutant runs in.

The following options can be configured through the config file:

#### `includes`

The includes key takes a list of strings to add to ruby's `$LOAD_PATH`. This is similar to ruby's `-I` option.

```yml
---
includes:
- lib
```

Additional includes can be added by providing the `-I` or `--include` option to the CLI.

#### `requires`

The requires key takes a list of ruby files to be required. This is how mutant loads your application code.

```yml
---
requires:
- my_app
```

Additional requires can be added by providing the `-r` or `--require` option to the CLI.

#### `environment_variables`

Allows to set environment variables that are loaded just before the target application is
loaded. This is especially useful when dealing with rails that has to be initialized with
`RAILS_ENV=test` to behave correctly under mutation testing.

```yml
---
environment_variables:
  RAILS_ENV: test
```

Additional environment variables can be added by providing the `--env KEY=VALUE` option to the CLI.

For the full Rails setup (eager loading, database isolation), see [Rails Integration](/docs/rails.md).

#### `integration`

Configures the [integration](/docs/nomenclature.md#integration) to use, via the `name` key.

If your tests are written in [RSpec](https://rspec.info/), this should be set to `rspec`.
If your tests are written in [minitest](https://github.com/seattlerb/minitest), this should be set to `minitest`.
If your tests are written in [test-unit](https://github.com/test-unit/test-unit), this should be set to `test-unit`.
If your tests are written in [tldr](https://github.com/tendersearls/tldr), this should be set to `tldr`.

```yml
---
integration:
  name: rspec
  # Optional per integration arguments. For rspec, they proxy through to its native CLI processor.
  # For minitest and test-unit, they are the test files to load, see below.
  # The tldr integration ignores them.
  # Note that when set this *OVERWRITES* the hardcoded defaults mutant provides. So should you
  # provide your own arguments, for rspec you *need* to specify the `spec` directory at a minimum.
  # Mutant is not compatible with many rspec options, take care you do not violate mutants invariants.
  # During CLI executions you can manually add new integration arguments via `--integration-argument`,
  # you have to specify it once per argument, so: `--integration-argument seed --integration-argument 0`
  # would execute rspec with the `--seed 0` flag.
  # Below shows an example configuring rspec to use a static seed from the config file.
  arguments:
  - --fail-fast # rspec integration default, keep this when specifying manual options!
  - --seed # option
  - '0' # option value, needs to be a string.
  - spec # rspec integration default, tell rspec integration where to find specs
```

For `minitest` and `test-unit`, the arguments are the test files to load. Each one is a file,
a pattern, or a directory, where mutant loads the files named `test_*.rb` or `*_test.rb`:

```yml
---
integration:
  name: minitest
  arguments:
  - test/models
  - packs/*/test/**/*_test.rb
```

Without arguments, mutant loads these files from `test`, and from `minitest` or `test_unit`.

The integration can be overridden by providing the `--integration` option to the CLI.

#### `fail_fast`

When `fail_fast` is enabled, mutant will stop as soon as it encounters an alive mutation. This can be helpful for incremental workflows where you want to see the output of a failed mutation immediately. Valid values are `true` and `false`.

```yml
---
fail_fast: true
```

The fail-fast behavior can also be enabled via the `--fail-fast` CLI flag:

```sh
bundle exec mutant run --fail-fast
```

The `--no-fail-fast` CLI flag disables it, also when the configuration file enables it.

**Use cases:**
- Incremental development: Get immediate feedback on the first uncovered mutation
- CI pipelines: Fail fast to save build time when mutations are found
- Debugging: Focus on one mutation at a time
- Code review: Quickly identify if new code has mutation coverage issues

##### Continue a run with `--start-subject`

A run always visits the subjects in the same order. `--start-subject EXPRESSION` skips all
subjects before the first one that matches the expression, and runs that one and all that
follow. Use it to continue a long run that stopped halfway, without running the subjects that
already passed again:

```sh
# Stops at an alive mutation of Foo::Bar#baz
bundle exec mutant run --fail-fast 'Foo*'

# After adding the missing test, continue from there
bundle exec mutant run --fail-fast --start-subject 'Foo::Bar#baz' 'Foo*'
```

Subjects come in the order of the subject expressions, and sorted by class or module within each of
them. To see the exact order, or what is left from a certain subject on, list them:

```sh
bundle exec mutant environment subject list --start-subject 'Foo::Bar#baz' 'Foo*'
```

A few details to keep in mind:

* `--start-subject` does not select subjects itself. The start has to be one of the subjects that
  the run selects anyway, also after `--since` and `ignore`. If no selected subject matches, none
  are left, and the run fails. With `--since`, it passes without testing anything.
* An expression such as `Foo::Bar*` starts at the first subject in that namespace. With several
  `--start-subject` flags, the run starts at the first subject that matches any of them.
* The reported coverage only includes the subjects that ran. Finish with a run without the flag, as
  a new test or a change to the code can also affect the subjects before the start.
* It is only available as a CLI flag, not in the configuration file, and has to come before the
  subject expressions.

#### `matcher`

Allows to set subject matchers in the configuration file.

```yml
matcher:
  # Subject expressions to find subjects for mutation testing.
  # Multiple entries are allowed and matches from each expression
  # are unioned.
  #
  # Subject expressions can also be specified on the command line. Example:
  # `bundle exec mutant run YourSubject`
  #
  # Note that expressions from the command line replace the subjects
  # configured in the config file!
  subjects:
  - Your::App::Namespace # select all subjects on a specific constant
  - Your::App::Namespace* # select all subjects on a specific constant, recursively
  - Your::App::Namespace#some_method # select a specific instance method
  - Your::App::Namespace.some_method # select a specific class method
  - Your::App::Namespace# # select all instance methods on a specific constant
  - Your::App::Namespace. # select all class methods on a specific constant
  - descendants:ApplicationController # select all descendands of application controller (and itself)
  - source:lib/**/*.rb # select all subjects that are defined in toplevel constants (modules and classes), recursively
  # Expressions of subjects to ignore during mutation testing.
  # Multiple entries are allowed and matches from each expression
  # are unioned.
  #
  # Subject ignores can also be specified on the command line, via `--ignore-subject`. Example:
  # `bundle exec mutant run --ignore-subject YourSubject#some_method`
  #
  # Note that subject ignores from the command line are added to the subject ignores
  # configured on the command line!
  #
  # Also matcher ignores generally should be used for entire namespaces, and individual
  # methods be disabled directly in source code via `mutant:disable` directives.
  ignore:
  - Your::App::Namespace::Dirty # ignore all subjects on a specific constant
  - Your::App::Namespace::Dirty* # ignore all subjects on a specific constant, recursively
  - Your::App::Namespace::Dirty#some_method # ignore a specific instance method
  - Your::App::Namespace::Dirty#some_method # ignore a specific class method
  # Expressions of subjects that are expected to have alive mutations.
  #
  # Mutant runs the mutations of pending subjects, but their alive mutations do not
  # fail the run, and do not count towards the coverage. The run fails once the
  # tests kill all mutations of a subject that has its own expression here, such as
  # `Foo#bar`, so that you can remove it. This does not apply to expressions that can
  # match several subjects, such as `Foo*`, as the others can have alive mutations.
  #
  # Pending subjects can also be specified on the command line, via `--pending-subject`.
  # Mutant adds these to the ones from the config file. `ignore` takes precedence.
  pending:
  - Your::App::Namespace::Legacy* # expect alive mutations on a specific constant, recursively
```

If you specify match expressions on the command line they overwrite all expressions
in the config file.

Also note that a subject can only be matched once. So `Foo*` and `Foo::Bar*` expressions
would not match duplicate subjects.

#### `jobs`

Specify how many processes mutant uses to kill mutations. Defaults to the number of processors on your system.

```yml
---
jobs: 8
```

The number of jobs can be configured through multiple methods with the following precedence (highest to lowest):

1. CLI option: `-j` or `--jobs`
2. Environment variable: `MUTANT_JOBS`
3. Configuration file: `jobs:` in YAML
4. Default: number of processors on your system

For example, to set jobs via environment variable:

```sh
MUTANT_JOBS=4 bundle exec mutant run
```

See mutant's configuration file, [mutant.yml](/mutant.yml), for a complete example.

#### `mutation`

Configuration of the mutations generator.

```yml
mutation:
  # Control the maximum time per mutation spend on analysis.
  # Unit is in fractional seconds.
  #
  # Defaults to 5 seconds. Set a large value for tests that take longer.
  timeout: 1.0
  # Add ignore AST patterns that skip mutation generation
  # This is useful to not emit mutations for log statements etc
  ignore_patterns:
  - send{selector=log}
  # Select full mutation operators by default mutant only applies the light set
  # The light set leaves out replacements that often survive without a real gap in
  # the tests: those of `==`, `eql?`, `first` and `last`, and `map` to `to_set`
  # At this moment there is no CLI equivalent for this setting.
  operators: full # or `light`
```

Please consult the [AST-Pattern documentation](/docs/ast-pattern.md) for details of AST pattern
matching.

The toplevel key `mutation_timeout` is a deprecated alias for the `timeout` key under `mutation`.

Use `timeout` setting under `coverage_criteria` in the config file to control
if timeouts are allowed to cover mutations.

#### `coverage_criteria`

A configuration file only setting to control which criteria apply to determine mutation coverage.

Timeouts and process aborts only ever cover mutations. When the tests time out or
abort on the original code, mutant reports a failure whatever these settings are, as
the tests would also time out or abort on every mutation.

```yml
---
coverage_criteria:
  # Control the timeout criteria, defaults to `true`:
  # * `true` - mutant will consider timeouts as covering mutations.
  # * `false` mutant will ignore timeouts when determining mutation coverage.
  timeout: false
  # Control the process status abort criteria, defaults to `false`:
  # * `true` - mutant will consider unexpected process aborts (example segfaults)
  #   as covering the mutation that caused this behavior.  This includes bugs in the test
  #   framework not producing a test result. Use with care.
  # * `false` - mutant will ignore unexpected process aborts when determining coverage.
  process_abort: false
  # Control the test result criteria, # defaults to `true`
  # * `true` mutant will consider failing tests covering mutations.
  # * `false` mutant will ignore test results when determining mutation coverage.
  # Hint: You probably do not want to touch the default.
  test_result: true
  # Control if Ruby warnings fail the tests, defaults to `false`:
  # * `true` - a test run that emits a Ruby warning fails. This covers mutations that
  #   cause a warning, for example by calling a deprecated method. Mutant does not even
  #   run the tests when inserting the mutation already causes one. As with other failing
  #   tests, mutant reports subjects whose original code causes a warning.
  # * `false` - mutant will ignore Ruby warnings when determining mutation coverage.
  # Warnings of Ruby and of `Kernel#warn` count. Run mutant with `RUBYOPT=-w` for verbose
  # ones, and `RUBYOPT=-W:deprecated` for deprecations. Warnings do not count if a test
  # captures them, as with `output.to_stderr` in RSpec, if an override of `Warning.warn`,
  # as with `Warning.extend`, does not pass them on, or if another process emits them.
  # They do count if a module you prepend to `Warning` filters them, or if a test captures
  # the output of all processes, as with `output.to_stderr_from_any_process`.
  warning: false
```

At this point there is no CLI equivalent for these settings.

#### `selection`

Controls how mutant picks the tests to run against a subject's mutations.

```yml
---
selection:
  # Selection strategy, defaults to `auto`:
  # * `auto` - use the coverage recording when there is a usable one, and the
  #   expressions otherwise.
  # * `expression` - select tests whose expression the subject's expression prefixes.
  # * `context_map` - select tests a per test coverage recording says executed the
  #   subject's source lines, and fail the run when the recording cannot be used.
  strategy: auto
  # Directory holding the coverage report, defaults to `coverage`.
  # Not read under the `expression` strategy.
  path: coverage
```

The CLI equivalents are `--selection STRATEGY` and `--selection-path PATH`.

The `context_map` strategy reads the per test data simplecov 1.2.0 and newer add
to `coverage.json` when `track_tests` is enabled. See
[Test Selection](/docs/test-selection.md) for how to produce one and what the
strategy costs.

#### `hooks`

Allows to specify Ruby files that register hooks for injecting custom behavior at various points in the mutation testing execution pipeline.

```yml
---
hooks:
  - path/to/hooks_file_1.rb
  - path/to/hooks_file_2.rb
```

For complete documentation on available hooks and usage examples, see the [Hooks documentation](/docs/hooks.md).

#### `plugins`

Names of the plugins to load. A plugin is a gem that registers hooks, so you do not need a hook file for it.
The name `rails` stands for the gem `mutant-rails`, which has to be in your `Gemfile`.

```yml
---
plugins:
  - rails
  - sql
```

To write your own, see [Plugins](/docs/hooks.md#plugins).
