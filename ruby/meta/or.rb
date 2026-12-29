# frozen_string_literal: true

Mutant::Meta::Example.add :or do
  source 'true or false'

  singleton_mutations
  mutation 'false unless true'
  mutation 'true'
  mutation 'false'
  mutation 'false or false'
  mutation 'true or true'
  mutation 'true and false'
end

Mutant::Meta::Example.add :or do
  source 'a = true or false'

  mutation 'false unless a = true'
  mutation 'a = true'
  mutation 'a = false or false'
  mutation 'a = true or true'
  mutation 'a = true and false'
end

Mutant::Meta::Example.add :or do
  source 'foo(1..) or bar'

  singleton_mutations
  mutation 'bar unless foo(1..)'
  mutation 'foo(1..)'
  mutation 'bar'
  mutation 'nil || bar'
  mutation 'foo(nil) || bar'
  mutation 'foo(2..) || bar'
  mutation 'foo(1..) || nil'
  mutation 'foo(0..) || bar'
  mutation 'foo(nil..) || bar'
  mutation 'foo || bar'
  mutation 'foo(1..) && bar'

  # overflow boundary probe (int8 zone)
  mutation 'foo(167..) || bar'
end

Mutant::Meta::Example.add :or do
  source 'foo(1..2) or bar'

  singleton_mutations
  mutation 'bar unless foo(1..2)'
  mutation 'foo(1...2) or bar'
  mutation 'foo(1..2)'
  mutation '1..2 or bar'
  mutation 'bar'
  mutation 'nil || bar'
  mutation 'foo(nil) || bar'
  mutation 'foo(2..2) || bar'
  mutation 'foo(1..2) || nil'
  mutation 'foo(0..2) || bar'
  mutation 'foo(nil..2) || bar'
  mutation 'foo(1..nil) || bar'
  mutation 'foo(1..3) || bar'
  mutation 'foo(1..1) || bar'
  mutation 'foo(1..0) || bar'
  mutation 'foo || bar'
  mutation 'foo(1..2) && bar'

  # overflow boundary probes (int8 zone)
  mutation 'foo(167..2) || bar'
  mutation 'foo(1..167) || bar'
end

Mutant::Meta::Example.add :or do
  source 'foo(1...) or bar'

  singleton_mutations
  mutation 'bar unless foo(1...)'
  mutation 'foo(1...)'
  mutation 'bar'
  mutation 'nil || bar'
  mutation 'foo(nil) || bar'
  mutation 'foo(2...) || bar'
  mutation 'foo(1...) || nil'
  mutation 'foo(0...) || bar'
  mutation 'foo(nil...) || bar'
  mutation 'foo || bar'
  mutation 'foo(1...) && bar'

  # overflow boundary probe (int8 zone)
  mutation 'foo(167...) || bar'
end

Mutant::Meta::Example.add :or do
  source 'return foo || bar'

  singleton_mutations
  mutation 'foo || bar'
  mutation 'return nil'
  mutation 'return foo'
  mutation 'return bar'
  mutation 'return nil || bar'
  mutation 'return foo || nil'
  mutation 'return foo && bar'
end

Mutant::Meta::Example.add :or do
  source '(foo..) || bar'

  singleton_mutations
  mutation '(foo..)'
  mutation 'bar'
  mutation '(foo..) && bar'
  mutation '(nil) || bar'
  mutation '(nil..) || bar'
  mutation '(foo..) || nil'
end

Mutant::Meta::Example.add :or do
  source '/a/ || foo || bar'

  singleton_mutations
  mutation '/a/ || foo'
  mutation '/a/ || bar'
  mutation 'foo || bar'
  mutation 'bar'
  mutation '/a/ && foo || bar'
  mutation 'nil || bar'
  mutation '// || foo || bar'
  mutation '/nomatch\\A/ || foo || bar'
  mutation '/a/ || nil || bar'
  mutation '/a/ || foo || nil'
  mutation '/a/ || foo and bar'
end

Mutant::Meta::Example.add :or do
  source 'foo || bar || baz'

  singleton_mutations
  mutation 'foo || bar'
  mutation 'baz'
  mutation 'foo || bar and baz'
  mutation 'baz unless foo || bar'
  mutation 'nil || baz'
  mutation 'foo || baz'
  mutation 'bar || baz'
  mutation 'foo && bar || baz'
  mutation 'unless foo; bar; end || baz'
  mutation 'nil || bar || baz'
  mutation 'foo || nil || baz'
  mutation 'foo || bar || nil'
end
