# frozen_string_literal: true

require 'tmpdir'

require_relative 'duel_helper'

duel 'match: the methods of a class' do
  once do
    @env     = env
    @matcher = Mutant::Matcher::Methods::Instance.new(scope: invoice_scope)
    @matcher.call(@env) # parses the file
  end
  @matcher.call(@env)
end

# Shows work that grows faster than the number of methods
duel 'match: a class with 100 methods' do
  once do
    @env = env

    Dir.mktmpdir do |directory|
      path = File.join(directory, 'duel_large.rb')
      File.write(path, "class DuelLarge\n#{Array.new(100) { |index| "def foo#{index} = #{index}\n" }.join}end\n")
      load(path)

      scope    = Mutant::Scope.new(expression: expression('DuelLarge'), raw: DuelLarge)
      @matcher = Mutant::Matcher::Methods::Instance.new(scope:)
      @matcher.call(@env) # parses the file
    end
  end
  @matcher.call(@env)
end

duel 'parse: a file' do
  once { @source = invoice_source }
  Mutant::Parser.parse(@source)
end

# `--since` compares the methods of both versions of a file
duel 'since: compare the methods of a file' do |n|
  asts = untimed do
    old = Mutant::Parser.parse(invoice_source).from_right
    new = Mutant::Parser.parse(invoice_source.sub('round(2)', 'round(3)')).from_right
    Array.new(n) { [old, new].map { |ast| ast.with(node: ast.node) } }
  end
  asts.each { |old, new| new.same_methods?(old, 21) }
end

duel 'since: the changed lines of a diff' do
  once do
    @diff = Array.new(100) do |index|
      "@@ -#{index * 10} +#{index * 10},2 @@ class Foo\n-  foo(#{index})\n+  # a comment\n+  bar(#{index})\n"
    end.join
  end
  Mutant::Repository::Diff::Ranges.code_lines(@diff)
end
