# frozen_string_literal: true

require_relative 'duel_helper'

# Every test has an expression, and every subject looks for the tests that match it

duel 'expression: parse a method' do
  once { @parser = Mutant::Config::DEFAULT.expression_parser }
  @parser.call('Foo::Bar#baz?')
end

duel 'expression: parse a namespace' do
  once { @parser = Mutant::Config::DEFAULT.expression_parser }
  @parser.call('Foo::Bar*')
end

duel 'expression: match a method' do
  once do
    @namespace = expression('Foo::Bar*')
    @method    = expression('Foo::Bar::Baz#foo')
  end
  @namespace.prefix?(@method)
end

{ 'by method' => 'DuelInvoice#line_total', 'by class' => 'DuelInvoice' }.each do |name, syntax|
  duel "select: #{name}, from 500 tests" do
    once do
      others    = Array.new(500) { |index| test(index, "Foo#{index % 50}#bar") }
      @selector = Mutant::Selector::Expression.new(integration: integration([*others, test(500, syntax)]))
      @subject  = invoice_subject(:line_total)
      @selector.call(@subject)
    end
    @selector.call(@subject)
  end
end

# One of ten tests runs the subject
duel 'select: by coverage, from 500 tests' do
  once do
    tests     = Array.new(500) { |index| test(index, "Foo#{index % 50}#bar", ["spec/foo_spec.rb:#{index}"]) }
    lines     = tests.each_with_index.to_h do |test, index|
      ["/project/#{test.locations.first}", 0b1111 << ((index % 10).zero? ? 18 : 40)]
    end
    tables    = { INVOICE_PATH => lines }
    @selector = Mutant::Selector::ContextMap.new(
      context_map: Mutant::ContextMap.new(root: '/project', tables:),
      fallback:    Mutant::Selector::Null.new,
      integration: integration(tests)
    )
    @subject = invoice_subject(:line_total)
    @selector.call(@subject)
  end
  @selector.call(@subject)
end

duel 'pattern: parse' do
  Mutant::AST::Pattern.parse('block{receiver=send{selector=(log,info) receiver=const{name=Rails}}}')
end

duel 'pattern: search a method' do
  once do
    @pattern = Mutant::AST::Pattern::Deep.new(pattern: Mutant::AST::Pattern.parse('send{selector=log}').from_right)
    @node    = invoice_method(:search)
  end
  @pattern.match?(@node)
end
