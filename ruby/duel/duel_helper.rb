# frozen_string_literal: true

# Input that the benchmarks share. It comes from literals, a fixture and the
# unparser, so a change to what mutant generates does not change the input.

INVOICE_PATH = File.expand_path('fixtures/invoice.rb', __dir__)

require INVOICE_PATH

EMPTY_LOG = Mutant::LogCapture::String.new(content: '')

def invoice_source = File.read(INVOICE_PATH)

# The method definitions of the fixture, in the order of the source
def invoice_methods = definitions(Unparser.parse(invoice_source))

def definitions(node)
  return [] unless node.instance_of?(Parser::AST::Node)

  nested = node.children.flat_map { |child| definitions(child) }

  %i[def defs].include?(node.type) ? [node, *nested] : nested
end

def invoice_method(name) = invoice_methods.detect { |node| node.children.include?(name) }

def expression(syntax) = Mutant::Config::DEFAULT.expression_parser.call(syntax).from_right

def env
  Mutant::Env.empty(
    Mutant::WORLD,
    Mutant::Config::DEFAULT.with(mutation: Mutant::Mutation::Config::DEFAULT)
  )
end

def invoice_scope = Mutant::Scope.new(expression: expression('DuelInvoice'), raw: DuelInvoice)

def invoice_context
  Mutant::Context.new(
    constant_scope: Mutant::Context::ConstantScope::Class.new(
      const:      Parser::AST::Node.new(:const, [nil, :DuelInvoice]),
      descendant: Mutant::Context::ConstantScope::None.new
    ),
    scope:          invoice_scope,
    source_path:    Pathname.new(INVOICE_PATH)
  )
end

# A subject of the fixture, without anything memoized
def invoice_subject(name)
  Mutant::Subject::Method::Instance.new(
    config:     Mutant::Subject::Config::DEFAULT,
    context:    invoice_context,
    node:       invoice_method(name),
    visibility: :public
  )
end

# A mutation of `line_total` that returns the number
def line_total_mutation(subject, number)
  source = <<~RUBY
    def line_total(line)
      total = line.price * line.quantity
      total -= total * line.discount / 100 if line.discount
      total.round(#{number})
    end
  RUBY

  Mutant::Mutation::Evil.new(node: Unparser.parse(source), source:, subject:)
end

def test(number, syntax, locations = [])
  Mutant::Test.new(expressions: [expression(syntax)], id: "test #{number}", locations:)
end

# Integration that only knows its tests
def integration(tests) = Struct.new(:available_tests).new(tests)

def test_result(passed) = Mutant::Result::Test.new(job_index: 0, output: EMPTY_LOG, passed:, runtime: 0.25)

# What the runner receives for a mutation. The tests killed three of four.
#
# rubocop:disable Metrics/MethodLength
def mutation_index_result(index)
  Mutant::Result::MutationIndex.new(
    isolation_result: Mutant::Isolation::Result.new(
      exception:      nil,
      log:            EMPTY_LOG,
      process_status: Mutant::Result::ProcessStatus.new(exitstatus: 0),
      timeout:        nil,
      value:          test_result((index % 4).zero?)
    ),
    mutation_index:   index,
    runtime:          0.5
  )
end

def coverage_result(index)
  result = mutation_index_result(index)
  passed = result.isolation_result.value.passed

  Mutant::Result::Coverage.new(
    criteria_result: Mutant::Result::CoverageCriteria.new(process_abort: false, test_result: !passed, timeout: false),
    mutation_result: Mutant::Result::Mutation.new(
      isolation_result:        result.isolation_result,
      mutation_diff:           "@@ -1,3 +1,3 @@\n def foo\n-  1\n+  #{index}\n end\n",
      mutation_identification: "evil:Foo#foo:lib/foo.rb:1:#{index}",
      mutation_node:           nil,
      mutation_source:         "def foo\n  #{index}\nend",
      mutation_type:           'evil',
      runtime:                 result.runtime
    )
  )
end

def subject_result(number, mutations)
  Mutant::Result::Subject.new(
    amount_mutations:  mutations,
    coverage_results:  Array.new(mutations) { |index| coverage_result(index) },
    exactly_pending:   false,
    expression_syntax: "Foo#foo#{number}",
    identification:    "Foo#foo#{number}:lib/foo.rb:1",
    node:              nil,
    pending:           false,
    source:            "def foo\n  1\nend",
    source_path:       'lib/foo.rb',
    tests:             [test(number, 'Foo#foo')]
  )
end
# rubocop:enable Metrics/MethodLength

def env_result(subject_results)
  Mutant::Result::Env.new(env:, runtime: 60.0, subject_results:)
end
