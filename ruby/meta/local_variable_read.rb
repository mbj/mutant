# frozen_string_literal: true

Mutant::Meta::Example.add :send do
  source 'foo = bar; foo()'

  mutation 'foo = nil; foo()'
  mutation 'foo = bar; nil'
  mutation 'foo = bar; foo'
  mutation 'foo = bar'
end

Mutant::Meta::Example.add :ivar do
  source 'foo = bar; @foo'

  mutation 'foo = nil; @foo'
  mutation 'foo = bar; nil'
  mutation 'foo = bar; foo'
  mutation 'foo = bar'
end

Mutant::Meta::Example.add :ivar do
  declare_attribute_reader :baz

  source 'baz = qux; @baz'

  mutation 'baz = nil; @baz'
  mutation 'baz = qux; nil'
  mutation 'baz = qux; baz'
  mutation 'baz = qux; baz()'
  mutation 'baz = qux'
end

Mutant::Meta::Example.add :send do
  source 'foo = bar; foo() + 1'

  mutation 'foo = nil; foo() + 1'
  mutation 'foo = bar; nil'
  mutation 'foo = bar; nil + 1'
  mutation 'foo = bar; foo + 1'
  mutation 'foo = bar; foo() - 1'
  mutation 'foo = bar; foo()'
  mutation 'foo = bar; 1'
  mutation 'foo = bar; foo() + nil'
  mutation 'foo = bar; foo() + 0'
  mutation 'foo = bar; foo() + 2'
  mutation 'foo = bar; foo() + 167'
  mutation 'foo = bar'
end

Mutant::Meta::Example.add :send do
  source 'foo = bar; foo(baz)'

  mutation 'foo = nil; foo(baz)'
  mutation 'foo = bar; nil'
  mutation 'foo = bar; foo()'
  mutation 'foo = bar; baz'
  mutation 'foo = bar; foo(nil)'
  mutation 'foo = bar'
end

Mutant::Meta::Example.add :send do
  source 'foo = bar; baz.foo'

  mutation 'foo = nil; baz.foo'
  mutation 'foo = bar; nil'
  mutation 'foo = bar; baz'
  mutation 'foo = bar; self.foo'
  mutation 'foo = bar'
end
