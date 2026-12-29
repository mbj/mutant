# frozen_string_literal: true

Mutant::Meta::Example.add :numblock do
  source 'foo(false) { _1.to_s }'

  singleton_mutations
  mutation 'foo(true) { _1.to_s }'
  mutation 'foo { _1.to_s }'
  mutation 'foo(false) { _1 }'
  mutation 'foo(false) { _1.to_str }'
end

Mutant::Meta::Example.add :numblock do
  source 'foo { _1 && _2 }'

  singleton_mutations
  mutation 'foo { _1 }'
  mutation 'foo { _2 }'
  mutation 'foo { _1 || _2 }'
  mutation 'foo { nil && _2 }'
  mutation 'foo { _1 && nil }'
end

Mutant::Meta::Example.add :numblock do
  source 'foo { bar(_2, 1) }'

  singleton_mutations
  mutation 'foo { bar(_2) }'
  mutation 'foo { bar(_2, nil) }'
  mutation 'foo { bar(_2, 0) }'
  mutation 'foo { bar(_2, 2) }'
  mutation 'foo { bar(_2, 167) }'
end

Mutant::Meta::Example.add :numblock do
  source 'foo { _1; def bar = baz { _2 } }'

  singleton_mutations
  mutation 'foo { _1 }'
  mutation 'foo { _1; def bar; end }'
  mutation 'foo { _1; def bar; raise; end }'
  mutation 'foo { _1; def bar; super; end }'
  mutation 'foo { _1; def bar; nil; end }'
end

Mutant::Meta::Example.add :numblock do
  source 'foo { _1; def self.bar = baz { _2 } }'

  singleton_mutations
  mutation 'foo { _1 }'
  mutation 'foo { _1; def self.bar; end }'
  mutation 'foo { _1; def self.bar; raise; end }'
  mutation 'foo { _1; def self.bar; super; end }'
  mutation 'foo { _1; def self.bar; nil; end }'
end

Mutant::Meta::Example.add :numblock do
  source 'foo { def _1.bar = 1 }'

  singleton_mutations
  mutation 'foo { def _1.bar; end }'
  mutation 'foo { def _1.bar; raise; end }'
  mutation 'foo { def _1.bar; super; end }'
  mutation 'foo { def _1.bar; nil; end }'
  mutation 'foo { def _1.bar; 0; end }'
  mutation 'foo { def _1.bar; 2; end }'
  mutation 'foo { def _1.bar; 167; end }'
end

Mutant::Meta::Example.add :numblock do
  source 'foo { bar = [_2, _1]; bar }'

  singleton_mutations
  mutation 'foo { bar = [_2, _1] }'
  mutation 'foo { bar = [_2, _1]; nil }'
  mutation 'foo { bar = [_1]; bar }'
  mutation 'foo { bar = [_2]; bar }'
  mutation 'foo { bar = [nil, _1]; bar }'
  mutation 'foo { bar = [_2, nil]; bar }'
end

Mutant::Meta::Example.add :numblock do
  source 'foo { _1; def bar(a = baz { _2 }); end }'

  singleton_mutations
  mutation 'foo { _1 }'
  mutation 'foo { _1; def bar(a); end }'
  mutation 'foo { _1; def bar(a = nil); end }'
  mutation 'foo { _1; def bar(a = baz { _2 }); a = baz { _2 }; end }'
  mutation 'foo { _1; def bar(a = baz { _2 }); raise; end }'
  mutation 'foo { _1; def bar(a = baz { _2 }); super; end }'
end

# Method with arguments - tests that the block is part of the parent chain
Mutant::Meta::Example.add :numblock, :def, :zsuper do
  source 'def foo(a); bar { _1; super }; end'

  mutation 'def foo(a); raise; end'
  mutation 'def foo(a); super; end'
  mutation 'def foo(a); end'
  mutation 'def foo(a); nil; end'
  mutation 'def foo(a); bar { _1 }; end'
  mutation 'def foo(a); bar { _1; nil }; end'
  mutation 'def foo(a); bar { _1; super() }; end'
end

# The argument would refer to a parameter of the removed block
Mutant::Meta::Example.add :numblock do
  source 'foo.any? { _1 == _2 }'

  singleton_mutations
  mutation 'foo { _1 == _2 }'
  mutation 'foo.all? { _1 == _2 }'
  mutation 'foo.empty? { _1 == _2 }'
  mutation 'foo.none? { _1 == _2 }'
  mutation 'self.any? { _1 == _2 }'
  mutation 'foo.any? { _1 }'
  mutation 'foo.any? { _2 }'
  mutation 'foo.any? { nil == _2 }'
  mutation 'foo.any? { _1 == nil }'
  mutation 'foo.any? { _1 != _2 }'
  mutation 'foo.any? { _1.eql?(_2) }'
  mutation 'foo.any? { _1.equal?(_2) }'
end

# The parameters of a nested block in another scope do not count
Mutant::Meta::Example.add :numblock do
  source 'foo { bar(_1); class Baz < qux; quux { _2 }; end }'

  singleton_mutations
  mutation 'foo { _1; class Baz < qux; quux { _2 }; end }'
  mutation 'foo { bar(_1); class Baz < qux; nil; end }'
  mutation 'foo { bar(_1) }'
end

Mutant::Meta::Example.add :numblock do
  source 'foo { bar(_1); module Baz; qux { _2 }; end }'

  singleton_mutations
  mutation 'foo { _1; module Baz; qux { _2 }; end }'
  mutation 'foo { bar(_1); module Baz; nil; end }'
  mutation 'foo { bar(_1) }'
end

Mutant::Meta::Example.add :numblock do
  source 'foo { bar(_1); class << baz; qux { _2 }; end }'

  singleton_mutations
  mutation 'foo { _1; class << baz; qux { _2 }; end }'
  mutation 'foo { bar(_1); class << baz; nil; end }'
  mutation 'foo { bar(_1) }'
end

Mutant::Meta::Example.add :numblock do
  source 'foo { class Bar < _1; baz { _2 }; end }'

  singleton_mutations
  mutation 'foo { class Bar < _1; nil; end }'
end

Mutant::Meta::Example.add :numblock do
  source 'foo { class << _1; baz { _2 }; end }'

  singleton_mutations
  mutation 'foo { class << _1; nil; end }'
end
