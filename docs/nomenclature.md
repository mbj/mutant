Nomenclature
============

The following explains several nouns you may experience in mutant's documentation.
It's a good idea to familiarize yourself before moving on.

## AST

Acronym for [Abstract Syntax Tree](https://en.wikipedia.org/wiki/Abstract_syntax_tree)
and the level of abstraction mutant operates on. See also [AST Pattern Matching](/docs/ast-pattern.md)
for the pattern language used in ignore patterns.

## Subject

An addressable piece of code to be targeted for mutation testing.

Mutant currently supports the following subjects:

* Instance methods
* Singleton (class) methods

Other subjects (constants, class bodies for DSLs, ...) are possible but aren't
implemented in the OSS version.

## Mutation operator

A transformation applied to the AST of a subject. Mutant knows the following high level operator
classes:

* [Semantic Reduction](/docs/mutations.md#semantic-reductions): the mutation does less than the
  original code, or accepts less.
* [Orthogonal Replacement](/docs/mutations.md#orthogonal-replacements): the mutation does something
  else instead.
* Noop: the original code, to check that the tests pass without a mutation.

See [Mutations](/docs/mutations.md) for the kinds of mutations in each class, and how to respond to
them. An exhaustive list can be found in the
[meta](https://github.com/mbj/mutant/tree/main/ruby/meta) subdirectory of the source.

## Mutation

The result of applying a mutation operator to the AST of a subject. A mutation represents a
hypothesis that ideally gets falsified by the tests.

## Alive Mutation

A mutation that was not killed by the test suite. See [What is an Alive Mutation?](/README.md#what-is-an-alive-mutation)
for how to act on alive mutations.

## Insertion

The process of inserting a mutation into the runtime environment.
Mutant currently supports insertion via dynamically created monkeypatches.

Other insertion strategies (such as "boot time") are possible but aren't implemented
in the OSS version.

## Isolation

The attempt to isolate the (side) effects of killing a mutation via an integration
to prevent a mutation leaking into adjacent concurrent, or future mutations.

Examples of sources for leaks are

* Global variable writes
* Thread local writes
* DB State
* File system

Natively, mutant offers fork isolation. This works for any state within the executing
Ruby process. For all state reachable via IO, it's the test author's responsibility to
provide proper isolation.

## Integration

The method used to determine if a specific inserted mutation is covered by tests.

Currently mutant supports integrations for:

* [mutant-rspec](/docs/mutant-rspec.md) for [rspec](https://rspec.info)
* [mutant-minitest](/docs/mutant-minitest.md) for [minitest](https://github.com/seattlerb/minitest)
* [mutant-test-unit](/docs/mutant-test-unit.md) for [test-unit](https://github.com/test-unit/test-unit)
* [mutant-tldr](/docs/mutant-tldr.md) for [tldr](https://github.com/tendersearls/tldr)

## Report

Mutant currently provides two different reporters:

* Progress (printed during mutation testing).
* Summary (printed at the end of a finished analysis run)

A reporter producing a machine readable report does not exist in the OSS version
at the time of writing this documentation.
