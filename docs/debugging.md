# Debugging and Utilities

Mutant provides several commands to help debug configuration issues, inspect the environment, and understand mutations.

## Environment Inspection Commands

These commands help verify that mutant is loading and configuring the environment correctly without running full mutation analysis.

### `mutant environment show`

Display the mutant environment configuration without running coverage analysis.

```sh
bundle exec mutant environment show
```

This command:
- Loads the mutant configuration
- Sets up the environment and integration
- Displays the environment summary (similar to what appears at the start of `mutant run`)
- Exits without performing mutation testing

**Use cases:**
- Verify configuration is loading correctly
- Check that subjects are being matched as expected
- Confirm integration is properly configured
- Debug environment setup issues before running tests

**Example output:**
```
Mutant environment:
Usage:           opensource
Integration:     Mutant::Integration::Rspec
Jobs:            8
Includes:        ["lib"]
Requires:        ["my_app"]
Subjects:        42
```

### `mutant environment subject list`

List all subjects that match the configured expressions without running mutations.

```sh
bundle exec mutant environment subject list
```

This command:
- Loads the mutant environment
- Resolves all subject expressions
- Lists each matched subject with its full expression syntax and its number of
  mutations
- Does not run any mutations

**Use cases:**
- Verify subject expressions are matching the intended code
- Debug why certain classes or methods are not being mutated
- Understand which subjects will be tested before running mutation analysis
- Check the scope of a matcher expression

**Example output:**
```
Subjects in environment: 42
Mutations in environment: 1187
28 MyApp::UserService#create
41 MyApp::UserService#update
 3 MyApp::UserService#delete
96 MyApp::OrderProcessor#process
...
```

**Filtering subjects:**

Use subject expressions on the command line to see what they match:

```sh
# See all subjects in a namespace
bundle exec mutant environment subject list MyApp::UserService*

# See subjects for a specific class
bundle exec mutant environment subject list MyApp::UserService

# See all instance methods on a class
bundle exec mutant environment subject list MyApp::UserService#

# See subjects changed since a git reference
bundle exec mutant environment subject list --since main
```

**Counting mutations:**

The count in front of each subject is how many mutations it has. Mutant
generates them to count them, but does not run them. The count is a rough
measure of a subject's complexity, so it can point at methods worth
refactoring. It sorts with `sort -rn`, biggest subjects first:

```sh
# Mutation counts for the subjects changed since main
bundle exec mutant environment subject list --since main

# Mutation count for one subject
bundle exec mutant environment subject list 'MyApp::UserService#create'
```

The counts follow the configured operators and ignore patterns, and leave out
the neutral mutation, so they add up to the mutations a run would kill.

**JSON output:**

For scripts and agents, `--format json` prints the same information as one JSON
object:

```sh
bundle exec mutant environment subject list --format json --since main
```

```json
{"subjects":[{"expression":"MyApp::UserService#create","mutations":28},{"expression":"MyApp::UserService#delete","mutations":3}],"total_mutations":31}
```

### `mutant environment verify`

Run the tests of each subject once against its original code, inserted the way a mutation is.

```sh
bundle exec mutant environment verify
```

Mutant cannot trust the kills of a subject whose tests do not pass on the original code. This command finds these subjects without running any mutations, which helps when setting up mutant on a new code base. It exits nonzero when:

- The tests of a subject fail, abort or time out. They pass in `mutant test`, but not here, when they depend on another test to run first, or on how the code was loaded.
- Mutant fails to generate the mutations of a subject.

It takes the same options as `mutant run`, such as subject expressions and `--since`. Subjects without any selected tests cannot fail, and are counted as `Untested`.

### `mutant environment irb`

Open an IRB session with the mutant environment fully loaded.

```sh
bundle exec mutant environment irb
```

This command:
- Loads the mutant configuration
- Sets up the environment (requires, includes, environment variables)
- Starts an interactive IRB session at the top level
- Provides access to all loaded code for inspection

**Use cases:**
- Debug loading issues interactively
- Inspect constants and classes after mutant environment setup
- Test code snippets in the mutant environment
- Verify that requires and includes are working correctly

**Example session:**
```ruby
bundle exec mutant environment irb
irb(main):001:0> MyApp::UserService
=> MyApp::UserService
irb(main):002:0> MyApp::UserService.instance_methods(false)
=> [:create, :update, :delete]
```

## Debugging Workers

Mutant runs hooks and tests in worker processes, and captures their output. To see that output as it happens, or to stop in a debugger, pass `--debug-worker`:

```sh
bundle exec mutant run --debug-worker 'MyApp::UserService#create'
```

With this flag:
- Output of the worker goes straight to the terminal, including the output of hooks and tests. The report does not repeat it
- `binding.irb` and other debuggers work in hooks, tests and the code under test
- There is a single worker, regardless of `--jobs`, so that only one process uses the terminal
- There is no mutation timeout, so mutations that loop forever do not end
- Mutant does not print its progress

A breakpoint stops once per mutation, so select one subject. `mutant test` supports the flag as well.

## Mutation Inspection

### `mutant util mutation`

Print all mutations that would be generated for a code snippet without running tests.

```sh
# Mutate code from a file
bundle exec mutant util mutation path/to/file.rb

# Mutate inline code
bundle exec mutant util mutation -e 'def foo; true; end'

# Mutate with ignore patterns
bundle exec mutant util mutation -e 'def foo; logger.info("test"); true; end' -i 'send{selector=info}'
```

This command:
- Parses the provided Ruby code
- Generates all mutations
- Prints each mutation as a diff
- Does not require loading the application or running tests

**Use cases:**
- Understand what mutations mutant will generate for specific code
- Learn how mutant mutates different Ruby constructs
- Test ignore patterns before adding them to configuration
- Debug why certain mutations are or aren't being generated
- Educational purposes - see mutation testing in action

**Options:**

- `-e SOURCE` / `--evaluate SOURCE` - Mutate inline code (can be specified multiple times)
- `-i PATTERN` / `--ignore-pattern PATTERN` - Apply AST ignore pattern (can be specified multiple times)
- File arguments - Mutate code from files

**Example output:**

```sh
$ bundle exec mutant util mutation -e 'def foo; true; end'
<cli-source>
-def foo
-  true
-end
+def foo
+  false
+end
-def foo
-  true
-end
+def foo
+  nil
+end
-def foo
-  true
-end
+def foo
+end
```

**Testing ignore patterns:**

Use this command to verify ignore patterns work as expected:

```sh
# Without ignore pattern - mutates the log call
bundle exec mutant util mutation -e 'def process; log.info("Processing"); work; end'

# With ignore pattern - skips mutating the log call
bundle exec mutant util mutation -e 'def process; log.info("Processing"); work; end' -i 'send{selector=info}'
```

See the [AST Pattern documentation](/docs/ast-pattern.md) for details on pattern syntax.

## Debugging Workflows

### Verify Configuration Before Mutation Testing

Recommended workflow when setting up mutant or debugging issues:

```sh
# 1. Verify environment loads correctly
bundle exec mutant environment show

# 2. Check which subjects are matched
bundle exec mutant environment subject list

# 3. Verify tests work with mutant (if needed)
bundle exec mutant test run

# 4. Verify the tests of each subject pass on the original code
bundle exec mutant environment verify

# 5. Run mutation testing
bundle exec mutant run
```

### Debug Subject Matching Issues

If subjects are not being matched as expected:

```sh
# List all subjects to see what's being matched
bundle exec mutant environment subject list

# Try different expressions to narrow down the issue
bundle exec mutant environment subject list MyNamespace*
bundle exec mutant environment subject list MyNamespace::MyClass
bundle exec mutant environment subject list MyNamespace::MyClass#my_method

# Open IRB to inspect constants
bundle exec mutant environment irb
```

### Debug Loading Issues

If the application or tests are not loading correctly:

```sh
# Show environment to see if configuration is recognized
bundle exec mutant environment show

# Open IRB to test requires interactively
bundle exec mutant environment irb
irb(main):001:0> require 'my_app'
irb(main):002:0> MyApp
```

Check configuration:
- Verify `requires` in configuration file
- Verify `includes` paths are correct
- Check `environment_variables` are set appropriately (e.g., `RAILS_ENV: test`)

For Rails projects, a missing `mutant-rails` plugin or eager-load hook is a common cause of empty subject lists — see [Rails Integration](/docs/rails.md).

### Understand Generated Mutations

Before running full mutation testing, preview what mutations will be generated:

```sh
# Extract a method to a file
cat > /tmp/my_method.rb <<'EOF'
def calculate_total(items)
  items.sum(&:price) * 1.1
end
EOF

# See what mutations would be generated
bundle exec mutant util mutation /tmp/my_method.rb
```

### Test Mutation Ignore Patterns

When adding ignore patterns to configuration, test them first:

```sh
# Test pattern matches what you expect
bundle exec mutant util mutation -e 'log.debug("foo")' -i 'send{selector=debug}'

# Verify it doesn't ignore too much
bundle exec mutant util mutation -e 'log.debug("foo"); calculate()' -i 'send{selector=debug}'
```

## Performance Profiling

### `--profile` Flag

The `--profile` flag enables execution profiling to help identify performance bottlenecks in mutant runs.

```sh
bundle exec mutant run --profile
```

This flag:
- Records timing information for each phase of execution
- Prints a hierarchical breakdown of where time is spent
- Helps differentiate mutant overhead from application loading time
- Useful for optimizing slow mutation testing runs

**Output format:**

The profile output shows timing information in the format:
```
LEFT_COLUMN: (RIGHT_COLUMN) INDENTATION operation_name
```

Where:
- **Left column**: Time elapsed since mutant started (in seconds)
- **Right column**: Duration this specific step took (in seconds)
- **Indentation**: Shows hierarchical nesting of operations
- **Operation name**: Description of what executed

**Example output:**

```
0.0000: (5.6510s)  executable
0.0008: (5.6501s)    library
0.0008: (0.2878s)      require_dependencies
0.2887: (0.0664s)      require_mutant_lib
0.3554: (0.0015s)      cli_parse
0.3569: (1.9687s)      zombify
2.3256: (3.3253s)      execute
2.3258: (0.0032s)        config
2.3290: (0.9045s)        bootstrap
2.3290: (0.0000s)          load_hooks
2.3291: (0.3361s)          infect
2.3291: (0.0000s)            hooks_env_infection_pre
2.3291: (0.3360s)            require_target
2.6651: (0.0000s)            hooks_env_infection_post
2.6652: (0.3361s)          infect
2.6652: (0.0586s)          matchable_scopes
2.7239: (0.0033s)          subject_match
2.7272: (0.0761s)          mutation_generate
2.8034: (0.4302s)          setup_integration
3.2335: (0.9045s)        bootstrap
3.5233: (2.1266s)        analysis
5.6500: (0.0008s)        report
5.6509: (3.3253s)      execute
5.6510: (5.6501s)    library
5.6510: (5.6510s)  executable
```

For example, the line `0.2887: (0.0664s)      require_mutant_lib` means:
- At 0.29 seconds after start, mutant finished loading its own library
- This step took 0.066 seconds to complete

**Reading the profile:**

- `require_dependencies` (0.38s) - Loading Ruby dependencies
- `zombify` (2.01s) - Mutant's code transformation (only in `--zombie` mode)
- `infect` / `require_target` (0.36s) - Loading the application code
- `setup_integration` (0.45s) - Setting up RSpec/Minitest
- `analysis` (2.23s) - Running mutations and tests

**Use cases:**

1. **Slow application loading**: If `require_target` is slow, optimize requires or use lazy loading
2. **Slow integration setup**: If `setup_integration` is slow, check test helper performance
3. **Slow mutation generation**: If `mutation_generate` is slow, consider reducing scope
4. **Overall performance**: Compare bootstrap time vs analysis time to understand overhead

**Notes:**

- The output format is not guaranteed to be stable across versions
- Primarily useful for performance investigation and optimization
- Added in v0.11.17

## Command Line Options

### Common Options

All environment commands support the standard mutant configuration options:

```sh
# Use specific configuration file
bundle exec mutant environment show --config custom.yml

# Override integration
bundle exec mutant environment show --integration rspec

# Add requires
bundle exec mutant environment show --require my_app

# Add includes
bundle exec mutant environment show --include lib

# Enable performance profiling
bundle exec mutant run --profile
```

## Troubleshooting Tips

### "No subjects found"

```sh
# Check what the configuration is matching
bundle exec mutant environment subject list

# Try broader expressions
bundle exec mutant environment subject list YourNamespace*

# Verify code is loaded
bundle exec mutant environment irb
```

### "Cannot load integration"

```sh
# Verify environment loads
bundle exec mutant environment show

# Check requires in configuration
# Ensure test framework gem is in Gemfile
```

### "Subjects matched but mutations fail"

```sh
# First verify tests work without mutations
bundle exec mutant test run

# Check a specific subject's mutations
bundle exec mutant util mutation -e 'def your_method; ...; end'
```

## See Also

- [Configuration](/docs/configuration.md) - Configuration file options
- [AST Pattern](/docs/ast-pattern.md) - Ignore pattern syntax
- [Test Runner](/docs/test-runner.md) - Running tests without mutations
- [Nomenclature](/docs/nomenclature.md) - Understanding mutant terminology
