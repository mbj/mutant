# frozen_string_literal: true

require_relative 'duel_helper'

# Mutant generates the mutations of every subject before it runs the first one
def mutate(node, config = Mutant::Mutation::Config::DEFAULT)
  Mutant::Mutator::Node.mutate(attribute_readers: Set.new, config:, node:)
end

{
  'a one-line method'  => :empty?,
  'a typical method'   => :line_total,
  'conditionals'       => :shipping,
  'blocks and regexps' => :search,
  'pattern matching'   => :summary,
  'a class method'     => :parse
}.each do |name, method|
  duel "mutate: #{name}" do
    once { @node = invoice_method(method) }
    mutate(@node)
  end
end

duel 'mutate: with ignore patterns' do
  once do
    @node   = invoice_method(:search)
    @config = Mutant::Mutation::Config::DEFAULT.with(
      ignore_patterns: ['send{selector=escape}', 'block{receiver=send{selector=log}}', 'str'].map do |syntax|
        Mutant::AST::Pattern.parse(syntax).from_right
      end
    )
  end
  mutate(@node, @config)
end

# Also turns each mutation into code, and checks that it parses back
duel 'subject: the mutations of a one-line method' do |n|
  subjects = untimed { Array.new(n) { invoice_subject(:empty?) } }
  subjects.each(&:mutations)
end
