# frozen_string_literal: true

Mutant::Meta::Example.add :block do
  source 'foo.all? { |bar| bar == baz }'

  singleton_mutations
  mutation 'foo.all?'
  mutation 'foo'
  mutation 'foo { |bar| bar == baz }'
  mutation 'foo.any? { |bar| bar == baz }'
  mutation 'foo.none? { |bar| bar == baz }'
  mutation 'self.all? { |bar| bar == baz }'
  mutation 'foo.all?(baz)'
  mutation 'foo.all? { |bar| }'
  mutation 'foo.all? { |bar| raise }'
  mutation 'foo.all? { |bar| nil }'
  mutation 'foo.all? { |bar| bar }'
  mutation 'foo.all? { |bar| nil == baz }'
  mutation 'foo.all? { |bar| bar != baz }'
  mutation 'foo.all? { |bar| bar.eql?(baz) }'
  mutation 'foo.all? { |bar| bar.equal?(baz) }'
  mutation 'foo.all? { |bar| baz }'
  mutation 'foo.all? { |bar| bar == nil }'
end

Mutant::Meta::Example.add :block do
  source 'foo&.any? { |bar| baz == bar }'

  singleton_mutations
  mutation 'foo&.any?'
  mutation 'foo { |bar| baz == bar }'
  mutation 'foo.any? { |bar| baz == bar }'
  mutation 'foo&.any?(baz)'
  mutation 'foo&.any? { |bar| }'
  mutation 'foo&.any? { |bar| raise }'
  mutation 'foo&.any? { |bar| nil }'
  mutation 'foo&.any? { |bar| baz }'
  mutation 'foo&.any? { |bar| nil == bar }'
  mutation 'foo&.any? { |bar| baz != bar }'
  mutation 'foo&.any? { |bar| baz.eql?(bar) }'
  mutation 'foo&.any? { |bar| baz.equal?(bar) }'
  mutation 'foo&.any? { |bar| bar }'
  mutation 'foo&.any? { |bar| baz == nil }'
end

Mutant::Meta::Example.add :numblock do
  source 'none? { _1 == baz }'

  singleton_mutations
  mutation 'any? { _1 == baz }'
  mutation 'all? { _1 == baz }'
  mutation 'none?(baz)'
  mutation 'none? { _1 }'
  mutation 'none? { _1 != baz }'
  mutation 'none? { _1.eql?(baz) }'
  mutation 'none? { _1.equal?(baz) }'
  mutation 'none? { _1 == nil }'
end

if RUBY_VERSION > '3.4.0'
  Mutant::Meta::Example.add :itblock do
    source 'foo.one? { it == baz }'

    singleton_mutations
    mutation 'foo { it == baz }'
    mutation 'self.one? { it == baz }'
    mutation 'foo.one?(baz)'
    mutation 'foo.one? { it }'
    mutation 'foo.one? { it != baz }'
    mutation 'foo.one? { it.eql?(baz) }'
    mutation 'foo.one? { it.equal?(baz) }'
    mutation 'foo.one? { it == nil }'
  end
end

Mutant::Meta::Example.add :block do
  source 'foo.all? { |bar| bar == bar.baz }'

  singleton_mutations
  mutation 'foo.all?'
  mutation 'foo'
  mutation 'foo { |bar| bar == bar.baz }'
  mutation 'foo.any? { |bar| bar == bar.baz }'
  mutation 'foo.none? { |bar| bar == bar.baz }'
  mutation 'self.all? { |bar| bar == bar.baz }'
  mutation 'foo.all? { |bar| }'
  mutation 'foo.all? { |bar| raise }'
  mutation 'foo.all? { |bar| nil }'
  mutation 'foo.all? { |bar| bar }'
  mutation 'foo.all? { |bar| nil == bar.baz }'
  mutation 'foo.all? { |bar| bar != bar.baz }'
  mutation 'foo.all? { |bar| bar.eql?(bar.baz) }'
  mutation 'foo.all? { |bar| bar.equal?(bar.baz) }'
  mutation 'foo.all? { |bar| bar.baz }'
  mutation 'foo.all? { |bar| bar == nil }'
  mutation 'foo.all? { |bar| bar == bar }'
  mutation 'foo.all? { |bar| bar == self.baz }'
end

Mutant::Meta::Example.add :block do
  source 'foo.all? { |bar, baz| bar == baz }'

  singleton_mutations
  mutation 'foo.all?'
  mutation 'foo'
  mutation 'foo { |bar, baz| bar == baz }'
  mutation 'foo.any? { |bar, baz| bar == baz }'
  mutation 'foo.none? { |bar, baz| bar == baz }'
  mutation 'self.all? { |bar, baz| bar == baz }'
  mutation 'foo.all? { |bar, baz| }'
  mutation 'foo.all? { |bar, baz| raise }'
  mutation 'foo.all? { |bar, baz| nil }'
  mutation 'foo.all? { |bar, baz| bar }'
  mutation 'foo.all? { |bar, baz| nil == baz }'
  mutation 'foo.all? { |bar, baz| bar != baz }'
  mutation 'foo.all? { |bar, baz| bar.eql?(baz) }'
  mutation 'foo.all? { |bar, baz| bar.equal?(baz) }'
  mutation 'foo.all? { |bar, baz| baz }'
  mutation 'foo.all? { |bar, baz| bar == nil }'
end

Mutant::Meta::Example.add :block do
  source 'foo.all? { |bar| bar.eql?(baz) }'

  singleton_mutations
  mutation 'foo.all?'
  mutation 'foo'
  mutation 'foo { |bar| bar.eql?(baz) }'
  mutation 'foo.any? { |bar| bar.eql?(baz) }'
  mutation 'foo.none? { |bar| bar.eql?(baz) }'
  mutation 'self.all? { |bar| bar.eql?(baz) }'
  mutation 'foo.all? { |bar| }'
  mutation 'foo.all? { |bar| raise }'
  mutation 'foo.all? { |bar| nil }'
  mutation 'foo.all? { |bar| bar }'
  mutation 'foo.all? { |bar| true }'
  mutation 'foo.all? { |bar| false }'
  mutation 'foo.all? { |bar| baz }'
  mutation 'foo.all? { |bar| self.eql?(baz) }'
  mutation 'foo.all? { |bar| bar.eql? }'
  mutation 'foo.all? { |bar| bar.eql?(nil) }'
end

Mutant::Meta::Example.add :block do
  source 'foo.all?(baz) { |bar| bar == baz }'

  singleton_mutations
  mutation 'foo.all?(baz)'
  mutation 'foo'
  mutation 'foo { |bar| bar == baz }'
  mutation 'foo.any?(baz) { |bar| bar == baz }'
  mutation 'foo.none?(baz) { |bar| bar == baz }'
  mutation 'baz { |bar| bar == baz }'
  mutation 'self.all?(baz) { |bar| bar == baz }'
  mutation 'foo.all? { |bar| bar == baz }'
  mutation 'foo.all?(nil) { |bar| bar == baz }'
  mutation 'foo.all?(baz) { |bar| }'
  mutation 'foo.all?(baz) { |bar| raise }'
  mutation 'foo.all?(baz) { |bar| nil }'
  mutation 'foo.all?(baz) { |bar| bar }'
  mutation 'foo.all?(baz) { |bar| nil == baz }'
  mutation 'foo.all?(baz) { |bar| bar != baz }'
  mutation 'foo.all?(baz) { |bar| bar.eql?(baz) }'
  mutation 'foo.all?(baz) { |bar| bar.equal?(baz) }'
  mutation 'foo.all?(baz) { |bar| baz }'
  mutation 'foo.all?(baz) { |bar| bar == nil }'
end

Mutant::Meta::Example.add :block do
  source 'foo.select { |bar| bar == baz }'

  singleton_mutations
  mutation 'foo.select'
  mutation 'foo'
  mutation 'foo { |bar| bar == baz }'
  mutation 'foo.reject { |bar| bar == baz }'
  mutation 'self.select { |bar| bar == baz }'
  mutation 'foo.select { |bar| }'
  mutation 'foo.select { |bar| raise }'
  mutation 'foo.select { |bar| nil }'
  mutation 'foo.select { |bar| bar }'
  mutation 'foo.select { |bar| nil == baz }'
  mutation 'foo.select { |bar| bar != baz }'
  mutation 'foo.select { |bar| bar.eql?(baz) }'
  mutation 'foo.select { |bar| bar.equal?(baz) }'
  mutation 'foo.select { |bar| baz }'
  mutation 'foo.select { |bar| bar == nil }'
end

Mutant::Meta::Example.add :block do
  source 'foo.all? { |bar| baz == qux }'

  singleton_mutations
  mutation 'foo.all?'
  mutation 'foo'
  mutation 'foo { |bar| baz == qux }'
  mutation 'foo.any? { |bar| baz == qux }'
  mutation 'foo.none? { |bar| baz == qux }'
  mutation 'self.all? { |bar| baz == qux }'
  mutation 'foo.all? { |bar| }'
  mutation 'foo.all? { |bar| raise }'
  mutation 'foo.all? { |bar| nil }'
  mutation 'foo.all? { |bar| baz }'
  mutation 'foo.all? { |bar| nil == qux }'
  mutation 'foo.all? { |bar| baz != qux }'
  mutation 'foo.all? { |bar| baz.eql?(qux) }'
  mutation 'foo.all? { |bar| baz.equal?(qux) }'
  mutation 'foo.all? { |bar| qux }'
  mutation 'foo.all? { |bar| baz == nil }'
end

Mutant::Meta::Example.add :block do
  source 'foo.all? { |bar; baz| bar == baz }'

  singleton_mutations
  mutation 'foo.all?'
  mutation 'foo'
  mutation 'foo { |bar; baz| bar == baz }'
  mutation 'foo.any? { |bar; baz| bar == baz }'
  mutation 'foo.none? { |bar; baz| bar == baz }'
  mutation 'self.all? { |bar; baz| bar == baz }'
  mutation 'foo.all? { |bar; baz| }'
  mutation 'foo.all? { |bar; baz| raise }'
  mutation 'foo.all? { |bar; baz| nil }'
  mutation 'foo.all? { |bar; baz| bar }'
  mutation 'foo.all? { |bar; baz| nil == baz }'
  mutation 'foo.all? { |bar; baz| bar != baz }'
  mutation 'foo.all? { |bar; baz| bar.eql?(baz) }'
  mutation 'foo.all? { |bar; baz| bar.equal?(baz) }'
  mutation 'foo.all? { |bar; baz| baz }'
  mutation 'foo.all? { |bar; baz| bar == nil }'
end

Mutant::Meta::Example.add :block do
  source 'foo.all? { |*bar| bar == baz }'

  singleton_mutations
  mutation 'foo.all?'
  mutation 'foo'
  mutation 'foo { |*bar| bar == baz }'
  mutation 'foo.any? { |*bar| bar == baz }'
  mutation 'foo.none? { |*bar| bar == baz }'
  mutation 'self.all? { |*bar| bar == baz }'
  mutation 'foo.all? { |*bar| }'
  mutation 'foo.all? { |*bar| raise }'
  mutation 'foo.all? { |*bar| nil }'
  mutation 'foo.all? { |*bar| bar }'
  mutation 'foo.all? { |*bar| nil == baz }'
  mutation 'foo.all? { |*bar| bar != baz }'
  mutation 'foo.all? { |*bar| bar.eql?(baz) }'
  mutation 'foo.all? { |*bar| bar.equal?(baz) }'
  mutation 'foo.all? { |*bar| baz }'
  mutation 'foo.all? { |*bar| bar == nil }'
end

Mutant::Meta::Example.add :block do
  source 'foo.all? { bar == baz }'

  singleton_mutations
  mutation 'foo.all?'
  mutation 'foo'
  mutation 'foo { bar == baz }'
  mutation 'foo.any? { bar == baz }'
  mutation 'foo.none? { bar == baz }'
  mutation 'self.all? { bar == baz }'
  mutation 'foo.all? { }'
  mutation 'foo.all? { raise }'
  mutation 'bar == baz'
  mutation 'foo.all? { nil }'
  mutation 'foo.all? { bar }'
  mutation 'foo.all? { nil == baz }'
  mutation 'foo.all? { bar != baz }'
  mutation 'foo.all? { bar.eql?(baz) }'
  mutation 'foo.all? { bar.equal?(baz) }'
  mutation 'foo.all? { baz }'
  mutation 'foo.all? { bar == nil }'
  mutation 'foo.all? == baz'
end

Mutant::Meta::Example.add :block do
  source 'foo.all? { |bar| bar == baz.qux }'

  singleton_mutations
  mutation 'foo.all?'
  mutation 'foo'
  mutation 'foo { |bar| bar == baz.qux }'
  mutation 'foo.any? { |bar| bar == baz.qux }'
  mutation 'foo.none? { |bar| bar == baz.qux }'
  mutation 'self.all? { |bar| bar == baz.qux }'
  mutation 'foo.all?(baz.qux)'
  mutation 'foo.all? { |bar| }'
  mutation 'foo.all? { |bar| raise }'
  mutation 'foo.all? { |bar| nil }'
  mutation 'foo.all? { |bar| bar }'
  mutation 'foo.all? { |bar| nil == baz.qux }'
  mutation 'foo.all? { |bar| bar != baz.qux }'
  mutation 'foo.all? { |bar| bar.eql?(baz.qux) }'
  mutation 'foo.all? { |bar| bar.equal?(baz.qux) }'
  mutation 'foo.all? { |bar| baz.qux }'
  mutation 'foo.all? { |bar| bar == nil }'
  mutation 'foo.all? { |bar| bar == baz }'
  mutation 'foo.all? { |bar| bar == self.qux }'
end

Mutant::Meta::Example.add :block do
  source 'foo.all? { |bar| bar&.==(baz) }'

  singleton_mutations
  mutation 'foo.all?'
  mutation 'foo'
  mutation 'foo { |bar| bar&.==(baz) }'
  mutation 'foo.any? { |bar| bar&.==(baz) }'
  mutation 'foo.none? { |bar| bar&.==(baz) }'
  mutation 'self.all? { |bar| bar&.==(baz) }'
  mutation 'foo.all? { |bar| }'
  mutation 'foo.all? { |bar| raise }'
  mutation 'foo.all? { |bar| nil }'
  mutation 'foo.all? { |bar| bar }'
  mutation 'foo.all? { |bar| nil&.==(baz) }'
  mutation 'foo.all? { |bar| bar&.!=(baz) }'
  mutation 'foo.all? { |bar| bar&.eql?(baz) }'
  mutation 'foo.all? { |bar| bar&.equal?(baz) }'
  mutation 'foo.all? { |bar| baz }'
  mutation 'foo.all? { |bar| bar&.==(nil) }'
  mutation 'foo.all? { |bar| bar == baz }'
end
