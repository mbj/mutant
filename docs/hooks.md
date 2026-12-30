# Hooks

Mutant provides a hooks system that allows to inject custom behavior at critical points in the mutation testing execution pipeline. This is useful for setting up worker-specific resources, instrumenting mutations, or customizing the testing environment.

## Available Hooks

Mutant provides 9 different hook types that fire at various stages of execution:

### Environment Hooks

- **`env_infection_pre`** - Runs before environment infection (loading requires/includes)
  - Payload: `env:` (the `Mutant::Env` object)
- **`env_infection_post`** - Runs after environment infection
  - Payload: `env:` (the `Mutant::Env` object)

### Integration Setup Hooks

- **`setup_integration_pre`** - Runs before test integration setup
  - Payload: None
- **`setup_integration_post`** - Runs after test integration setup
  - Payload: None

### Mutation Hooks

- **`mutate_node`** - Runs for each AST node that mutant mutates
  - Payload: `node:` (the `Parser::AST::Node` object) and `subject:` (the `Mutant::Subject` object whose mutations it generates)
  - Returns: an array of nodes, which mutant adds to its own mutations of the node
- **`mutation_insert_pre`** - Runs before a mutation is inserted into the code
  - Payload: `mutation:` (the `Mutant::Mutation` object)
- **`mutation_insert_post`** - Runs after a mutation is inserted
  - Payload: `mutation:` (the `Mutant::Mutation` object)

### Worker Process Hooks

- **`mutation_worker_process_start`** - Runs when a mutation worker process starts
  - Payload: `index:` (the worker process index number)
- **`test_worker_process_start`** - Runs when a test worker process starts
  - Payload: `index:` (the worker process index number)

## Configuration

Hooks are configured in your mutant configuration file (`.mutant.yml`, `config/mutant.yml`, or `mutant.yml`) by specifying paths to hook files:

```yml
---
hooks:
  - path/to/hooks_file_1.rb
  - path/to/hooks_file_2.rb
```

## Hook File Format

Hook files are Ruby files that register hooks using the `hooks.register` method. Each hook receives a block that will be executed when the hook fires:

```ruby
# Example: Log when mutations are inserted
hooks.register(:mutation_insert_pre) do |mutation:|
  puts "About to insert mutation: #{mutation.identification}"
end

hooks.register(:mutation_insert_post) do |mutation:|
  puts "Inserted mutation: #{mutation.identification}"
end
```

## Plugins

A plugin is a gem that registers hooks. Add the gem to your `Gemfile`, and its name without the
`mutant-` prefix to the configuration file:

```yml
---
plugins:
  - rails # the gem mutant-rails
  - sql   # the gem mutant-sql
```

You do not need a hook file for them. If you have one, its hooks run after the ones of the plugins.

### Writing a Plugin

The gem `mutant-foo` has a file `lib/mutant/plugin/foo.rb`. It defines the module `Mutant::Plugin::Foo`
with a method `register`, which receives the same `hooks` as a hook file:

```ruby
module Mutant
  module Plugin
    module Foo
      def self.register(hooks)
        hooks.register(:mutate_node) { |node:, **| Mutations.call(node) }
      end
    end
  end
end
```

## Common Use Cases

### Rails Application with Database Isolation

Rails projects use these hooks to eager-load the application (so subjects are discoverable) and to give each parallel worker its own database. The full configuration — including the recommended `env_infection_post` eager-load hook and PostgreSQL and SQLite per-worker isolation examples — lives in [Rails Integration](/docs/rails.md).

### Additional Mutations

Use `mutate_node` to add mutations that mutant does not have, such as those for the methods of a framework.
This example mutates `foo` to `foo!`:

```ruby
hooks.register(:mutate_node) do |node:, **|
  case node
  in [:send, receiver, :foo, *arguments]
    [node.updated(nil, [receiver, :foo!, *arguments])]
  else
    []
  end
end
```

The `**` ignores the payload that a hook does not need. The `subject` tells it more about the mutated code,
such as `subject.expression.syntax` (`Foo#bar`), `subject.source_path` and `subject.context.scope.raw` (the
class or module). It is read-only. Do not call `subject.mutations`, as the hook runs to generate them.

Mutant stops with an error if a hook raises, returns the unchanged `node`, or returns something else than an
array of nodes. The error names the hook, the subject and the node.

Mutant does not run the hook for nodes that match `ignore_patterns`. It discards nodes that it cannot
turn into valid Ruby code, without a message, so check that a run has the mutations that you expect.
`mutant util mutation` does not load hooks or plugins.

### Mutation Instrumentation

You can instrument mutations for logging, tracing, or debugging:

```ruby
hooks.register(:mutation_insert_pre) do |mutation:|
  # Log mutation details to a file
  File.open('mutation_log.txt', 'a') do |f|
    f.puts "#{Time.now}: Testing #{mutation.identification}"
  end
end
```

### Custom Test Environment Setup

Use integration hooks to configure your test environment:

```ruby
hooks.register(:setup_integration_pre) do
  # Perform custom setup before test framework is initialized
  load_custom_helpers
  configure_test_environment
end

hooks.register(:setup_integration_post) do
  # Verify test framework is properly configured
  validate_test_configuration
end
```

### Environment Infection Customization

Customize how your application loads:

```ruby
hooks.register(:env_infection_pre) do |env:|
  # Set up special loading requirements
  require 'custom_loader'
end

hooks.register(:env_infection_post) do |env:|
  # Verify environment is properly loaded
  validate_application_state
end
```

## Hook Execution Order

When multiple hooks are registered for the same event:

1. Hooks from files are loaded in the order specified in the configuration
2. Within each file, hooks are registered in the order they appear
3. All hooks for an event execute sequentially in registration order

Example:

```ruby
# In first_hooks.rb
hooks.register(:mutation_insert_pre) do |mutation:|
  puts "First hook"
end

# In second_hooks.rb
hooks.register(:mutation_insert_pre) do |mutation:|
  puts "Second hook"
end
```

With configuration:
```yml
hooks:
  - first_hooks.rb
  - second_hooks.rb
```

Output when mutation is inserted:
```
First hook
Second hook
```

## Implementation Details

- Hooks are implemented in `lib/mutant/hooks.rb`
- The `Mutant::Hooks::Builder` class is used during hook file evaluation
- All hook data structures are immutable (frozen) after creation
- Hook files are evaluated using `binding.eval()` with the builder as context
- Unknown hook names raise `Mutant::Hooks::UnknownHook` error

## Error Handling

Specifying an invalid hook name will raise an error:

```ruby
hooks.register(:invalid_hook_name) do
  # This will raise: Mutant::Hooks::UnknownHook: Unknown hook :invalid_hook_name
end
```

Valid hook names are limited to the 9 hooks listed at the top of this document.

## Notes

- Hook blocks should be idempotent when possible
- Avoid long-running operations in hooks as they will slow down mutation testing
- Worker process hooks run in isolated child processes
- Environment and integration hooks run in the main process
- Mutation hooks run for each mutation being tested
