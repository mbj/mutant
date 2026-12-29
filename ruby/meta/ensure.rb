# frozen_string_literal: true

Mutant::Meta::Example.add :ensure do
  source 'begin; rescue; ensure; true; end'

  singleton_mutations
  mutation 'begin; rescue; ensure; false; end'
  mutation 'begin; rescue; end'
  mutation 'begin; begin; rescue; end.tap { true }; end'
end

Mutant::Meta::Example.add :ensure do
  source 'begin; foo; ensure; bar; end'

  singleton_mutations
  mutation 'begin; nil; ensure; bar; end'
  mutation 'begin; foo; ensure; nil; end'
  mutation 'begin; foo; end'
  mutation 'begin; foo.tap { bar }; end'
end

Mutant::Meta::Example.add :ensure do
  source 'begin; foo; ensure; end'

  singleton_mutations
  mutation 'begin; nil; ensure; end'
  mutation 'begin; foo; end'
end

Mutant::Meta::Example.add :ensure do
  source 'begin; ensure; bar; end'

  singleton_mutations
  mutation 'begin; ensure; nil; end'
end

Mutant::Meta::Example.add :ensure do
  source 'begin; foo; bar; ensure; baz; end'

  singleton_mutations
  mutation 'begin; nil; bar; ensure; baz; end'
  mutation 'begin; foo; nil; ensure; baz; end'
  mutation 'begin; foo; ensure; baz; end'
  mutation 'begin; bar; ensure; baz; end'
  mutation 'begin; foo; bar; ensure; nil; end'
  mutation 'begin; foo; bar; end'
  mutation 'begin; (foo; bar).tap { baz }; end'
end

# The variable would only be visible in the block
Mutant::Meta::Example.add :ensure do
  source 'begin; foo; ensure; bar = 1; end'

  singleton_mutations
  mutation 'begin; nil; ensure; bar = 1; end'
  mutation 'begin; foo; ensure; bar = nil; end'
  mutation 'begin; foo; ensure; bar = 0; end'
  mutation 'begin; foo; ensure; bar = 2; end'
  mutation 'begin; foo; ensure; bar = 167; end'
  mutation 'begin; foo; end'
end

# Ruby rejects a receiver without a value
Mutant::Meta::Example.add :ensure do
  source 'begin; return; ensure; bar; end'

  singleton_mutations
  mutation 'begin; nil; ensure; bar; end'
  mutation 'begin; return; ensure; nil; end'
  mutation 'begin; return; end'
end

Mutant::Meta::Example.add :ensure do
  source 'begin; if foo; return; else; break; end; ensure; bar; end'

  singleton_mutations
  mutation 'begin; if foo; return; else; break; end; end'
  mutation 'begin; if foo; return; else; break; end; ensure; nil; end'
  mutation 'begin; nil; ensure; bar; end'
  mutation 'begin; return; ensure; bar; end'
  mutation 'begin; break; ensure; bar; end'
  mutation 'begin; if nil; return; else; break; end; ensure; bar; end'
  mutation 'begin; if true; return; else; break; end; ensure; bar; end'
  mutation 'begin; if false; return; else; break; end; ensure; bar; end'
  mutation 'begin; if foo; break; end; ensure; bar; end'
  mutation 'begin; if foo; return; end; ensure; bar; end'
  mutation 'begin; if foo; else; break; end; ensure; bar; end'
  mutation 'begin; if foo; nil; else; break; end; ensure; bar; end'
  mutation 'begin; if foo; return; else; nil; end; ensure; bar; end'
end

Mutant::Meta::Example.add :ensure do
  source 'begin; if foo; return; end; ensure; bar; end'

  singleton_mutations
  mutation 'begin; if foo; return; end; end'
  mutation 'begin; if foo; return; end; ensure; nil; end'
  mutation 'begin; nil; ensure; bar; end'
  mutation 'begin; return; ensure; bar; end'
  mutation 'begin; if nil; return; end; ensure; bar; end'
  mutation 'begin; if true; return; end; ensure; bar; end'
  mutation 'begin; if false; return; end; ensure; bar; end'
  mutation 'begin; if foo; nil; end; ensure; bar; end'
  mutation 'begin; if foo; return; end.tap { bar }; end'
end

Mutant::Meta::Example.add :ensure do
  source 'begin; (foo; return); ensure; bar; end'

  singleton_mutations
  mutation 'begin; foo; return; end'
  mutation 'begin; foo; return; ensure; nil; end'
  mutation 'begin; foo; nil; ensure; bar; end'
  mutation 'begin; nil; return; ensure; bar; end'
  mutation 'begin; foo; ensure; bar; end'
  mutation 'begin; return; ensure; bar; end'
end

# The block would have its own implicit parameter
Mutant::Meta::Example.add :ensure do
  source 'it = 1; begin; foo; ensure; bar(it); end'

  mutation 'it = nil; begin; foo; ensure; bar(it); end'
  mutation 'it = 0; begin; foo; ensure; bar(it); end'
  mutation 'it = 2; begin; foo; ensure; bar(it); end'
  mutation 'it = 167; begin; foo; ensure; bar(it); end'
  mutation 'it = 1; nil'
  mutation 'it = 1'
  mutation 'it = 1; begin; nil; ensure; bar(it); end'
  mutation 'it = 1; begin; foo; end'
  mutation 'it = 1; begin; foo; ensure; nil; end'
  mutation 'it = 1; begin; foo; ensure; bar; end'
  mutation 'it = 1; begin; foo; ensure; bar(nil); end'
  mutation 'it = 1; begin; foo; ensure; it; end'
end

Mutant::Meta::Example.add :ensure do
  source 'begin; if foo; bar; else; return; end; ensure; baz; end'

  singleton_mutations
  mutation 'begin; if foo; bar; else; return; end; end'
  mutation 'begin; nil; ensure; baz; end'
  mutation 'begin; if nil; bar; else; return; end; ensure; baz; end'
  mutation 'begin; if true; bar; else; return; end; ensure; baz; end'
  mutation 'begin; if false; bar; else; return; end; ensure; baz; end'
  mutation 'begin; if foo; return; end; ensure; baz; end'
  mutation 'begin; if foo; nil; else; return; end; ensure; baz; end'
  mutation 'begin; bar; ensure; baz; end'
  mutation 'begin; if foo; bar; end; ensure; baz; end'
  mutation 'begin; return; ensure; baz; end'
  mutation 'begin; if foo; bar; else; nil; end; ensure; baz; end'
  mutation 'begin; unless foo; return; end; ensure; baz; end'
  mutation 'begin; if foo; bar; else; return; end; ensure; nil; end'
  mutation 'begin; if foo; bar; else; return; end.tap { baz }; end'
end

Mutant::Meta::Example.add :ensure do
  source 'begin; foo { return }; ensure; bar; end'

  singleton_mutations
  mutation 'begin; foo { return }; end'
  mutation 'begin; nil; ensure; bar; end'
  mutation 'begin; foo; ensure; bar; end'
  mutation 'begin; foo {}; ensure; bar; end'
  mutation 'begin; foo { raise }; ensure; bar; end'
  mutation 'begin; return; ensure; bar; end'
  mutation 'begin; foo { nil }; ensure; bar; end'
  mutation 'begin; foo { return }; ensure; nil; end'
  mutation 'begin; foo { return }.tap { bar }; end'
end

Mutant::Meta::Example.add :ensure do
  source 'foo = 1; begin; bar; ensure; baz(foo); end'

  mutation 'foo = nil; begin; bar; ensure; baz(foo); end'
  mutation 'foo = 0; begin; bar; ensure; baz(foo); end'
  mutation 'foo = 2; begin; bar; ensure; baz(foo); end'
  mutation 'foo = 167; begin; bar; ensure; baz(foo); end'
  mutation 'foo = 1; begin; bar; end'
  mutation 'foo = 1; begin; nil; ensure; baz(foo); end'
  mutation 'foo = 1; begin; bar; ensure; nil; end'
  mutation 'foo = 1; begin; bar; ensure; foo; end'
  mutation 'foo = 1; begin; bar; ensure; baz; end'
  mutation 'foo = 1; begin; bar; ensure; baz(nil); end'
  mutation 'foo = 1; begin; bar.tap { baz(foo) }; end'
  mutation 'foo = 1; nil'
  mutation 'foo = 1'
end

Mutant::Meta::Example.add :ensure do
  source 'it = 1; begin; foo; ensure; it; end'

  mutation 'it = nil; begin; foo; ensure; it; end'
  mutation 'it = 0; begin; foo; ensure; it; end'
  mutation 'it = 2; begin; foo; ensure; it; end'
  mutation 'it = 167; begin; foo; ensure; it; end'
  mutation 'it = 1; begin; foo; end'
  mutation 'it = 1; begin; nil; ensure; it; end'
  mutation 'it = 1; begin; foo; ensure; nil; end'
  mutation 'it = 1; nil'
  mutation 'it = 1'
end

# Without parentheses, the block would belong to the last part of the body
Mutant::Meta::Example.add :ensure do
  source 'begin; @foo = bar; ensure; baz; end'

  singleton_mutations
  mutation 'begin; @foo = nil; ensure; baz; end'
  mutation 'begin; @foo = bar; ensure; nil; end'
  mutation 'begin; @foo = bar; end'
  mutation 'begin; (@foo = bar).tap { baz }; end'
end

Mutant::Meta::Example.add :ensure do
  source 'begin; foo.bar = baz; ensure; qux; end'

  singleton_mutations
  mutation 'begin; nil; ensure; qux; end'
  mutation 'begin; foo; ensure; qux; end'
  mutation 'begin; foo.bar; ensure; qux; end'
  mutation 'begin; foo.bar = nil; ensure; qux; end'
  mutation 'begin; self.bar = baz; ensure; qux; end'
  mutation 'begin; baz; ensure; qux; end'
  mutation 'begin; foo.bar = baz; ensure; nil; end'
  mutation 'begin; foo.bar = baz; end'
  mutation 'begin; (foo.bar = baz).tap { qux }; end'
end

# Variables of a block in the cleanup are not visible outside of it
Mutant::Meta::Example.add :ensure do
  source 'begin; foo; ensure; bar { |baz| baz }; end'

  singleton_mutations
  mutation 'begin; nil; ensure; bar { |baz| baz }; end'
  mutation 'begin; foo; ensure; nil; end'
  mutation 'begin; foo; ensure; bar; end'
  mutation 'begin; foo; ensure; bar { |baz| }; end'
  mutation 'begin; foo; ensure; bar { |baz| raise }; end'
  mutation 'begin; foo; ensure; bar { |baz| nil }; end'
  mutation 'begin; foo; end'
  mutation 'begin; foo.tap { bar { |baz| baz } }; end'
end

Mutant::Meta::Example.add :ensure do
  source 'begin; foo; ensure; def bar; baz = 1; end; end'

  singleton_mutations
  mutation 'begin; nil; ensure; def bar; baz = 1; end; end'
  mutation 'begin; foo; ensure; def bar; raise; end; end'
  mutation 'begin; foo; ensure; def bar; super; end; end'
  mutation 'begin; foo; ensure; def bar; end; end'
  mutation 'begin; foo; ensure; def bar; baz = nil; end; end'
  mutation 'begin; foo; ensure; def bar; baz = 0; end; end'
  mutation 'begin; foo; ensure; def bar; baz = 2; end; end'
  mutation 'begin; foo; ensure; def bar; baz = 167; end; end'
  mutation 'begin; foo; end'
  mutation 'begin; foo.tap { def bar; baz = 1; end }; end'
end

Mutant::Meta::Example.add :ensure do
  source 'begin; foo => bar; ensure; baz; end'

  singleton_mutations
  mutation 'begin; foo => bar; end'
  mutation 'begin; nil => bar; ensure; baz; end'
  mutation 'begin; foo => bar; ensure; nil; end'
end

Mutant::Meta::Example.add :ensure do
  source 'begin; foo&.bar = baz; ensure; qux; end'

  singleton_mutations
  mutation 'begin; nil; ensure; qux; end'
  mutation 'begin; foo; ensure; qux; end'
  mutation 'begin; baz; ensure; qux; end'
  mutation 'begin; self&.bar = baz; ensure; qux; end'
  mutation 'begin; foo&.bar = nil; ensure; qux; end'
  mutation 'begin; foo&.bar; ensure; qux; end'
  mutation 'begin; foo.bar = baz; ensure; qux; end'
  mutation 'begin; foo&.bar = baz; ensure; nil; end'
  mutation 'begin; foo&.bar = baz; end'
  mutation 'begin; (foo&.bar = baz).tap { qux }; end'
end

Mutant::Meta::Example.add :ensure do
  source 'begin; foo; ensure; (bar = baz).each { qux }; end'

  singleton_mutations
  mutation 'begin; nil; ensure; (bar = baz).each { qux }; end'
  mutation 'begin; foo; ensure; nil; end'
  mutation 'begin; foo; ensure; qux; end'
  mutation 'begin; foo; ensure; (bar = baz); end'
  mutation 'begin; foo; ensure; (bar = baz).each; end'
  mutation 'begin; foo; ensure; (bar = baz).each.qux; end'
  mutation 'begin; foo; ensure; (bar = baz).each {}; end'
  mutation 'begin; foo; ensure; (bar = baz).each { nil }; end'
  mutation 'begin; foo; ensure; (bar = baz).each { raise }; end'
  mutation 'begin; foo; ensure; (bar = nil).each { qux }; end'
  mutation 'begin; foo; ensure; self.each { qux }; end'
  mutation 'begin; foo; end'
end
