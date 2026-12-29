# frozen_string_literal: true

Mutant::Meta::Example.add :if do
  source 'if condition; true; else false; end'

  singleton_mutations

  # mutation of condition
  mutation 'if nil;        true; else false; end'
  mutation 'if true;       true; else false; end'
  mutation 'if false;      true; else false; end'

  # Deleted else branch
  mutation 'if condition; true end'

  # Promote if branch
  mutation 'true'

  # Promote else branch
  mutation 'false'

  # Deleted if branch resulting in unless rendering
  mutation 'unless condition; false; end'

  # Deleted if branch with promoting else branch to if branch
  mutation 'if condition; false end'

  # mutation of if body
  mutation 'if condition; false; else false; end'

  # mutation of else body
  mutation 'if condition; true;  else true;  end'
end

Mutant::Meta::Example.add :if do
  source 'if condition; true; end'

  singleton_mutations
  mutation 'if condition;  false; end'
  mutation 'if true;       true;  end'
  mutation 'if false;      true;  end'
  mutation 'if nil;        true;  end'
  mutation 'true'
end

Mutant::Meta::Example.add :if do
  source 'unless condition; true; end'

  singleton_mutations
  mutation 'unless nil;        true;  end'
  mutation 'unless true;       true;  end'
  mutation 'unless false;      true;  end'
  mutation 'unless condition;  false; end'
  mutation 'if     condition;  true;  end'
  mutation 'true'
end

Mutant::Meta::Example.add :if do
  source 'true if /foo/'

  singleton_mutations
  mutation 'false if /foo/'
  mutation 'true if //'
  mutation 'true if true'
  mutation 'true if false'
  mutation 'true if nil'
  mutation 'true if /nomatch\A/'
  mutation 'true'
end

Mutant::Meta::Example.add :if do
  source <<~RUBY
    return true ? true : false
  RUBY

  singleton_mutations
  mutation 'return false'
  mutation 'return true'
  mutation 'return false ? true : false'
  mutation 'return true ? false : false'
  mutation 'return true ? true : true'
  mutation 'return nil'
  mutation 'if true; true; else; false; end'
end

%w[T ::T].each do |sorbet|
  Mutant::Meta::Example.add :if do
    source "if foo?; bar; else; #{sorbet}.absurd(baz); end"

    singleton_mutations
    mutation "if nil; bar; else; #{sorbet}.absurd(baz); end"
    mutation "if false; bar; else; #{sorbet}.absurd(baz); end"
    mutation "if foo?; #{sorbet}.absurd(baz); end"
    mutation "if foo?; nil; else; #{sorbet}.absurd(baz); end"
    mutation "if foo?; else; #{sorbet}.absurd(baz); end"
    mutation "#{sorbet}.absurd(baz)"
  end
end

Mutant::Meta::Example.add :if do
  source 'if foo; bar; else; baz.absurd(qux); end'

  singleton_mutations
  mutation 'if nil; bar; else; baz.absurd(qux); end'
  mutation 'if true; bar; else; baz.absurd(qux); end'
  mutation 'if false; bar; else; baz.absurd(qux); end'
  mutation 'if foo; baz.absurd(qux); end'
  mutation 'if foo; nil; else; baz.absurd(qux); end'
  mutation 'bar'
  mutation 'if foo; bar; end'
  mutation 'baz.absurd(qux)'
  mutation 'if foo; bar; else; nil; end'
  mutation 'if foo; bar; else; baz; end'
  mutation 'if foo; bar; else; qux; end'
  mutation 'if foo; bar; else; self.absurd(qux); end'
  mutation 'if foo; bar; else; baz.absurd; end'
  mutation 'if foo; bar; else; baz.absurd(nil); end'
  mutation 'unless foo; baz.absurd(qux); end'
end

Mutant::Meta::Example.add :if do
  source 'if foo; bar; else; T.baz(qux); end'

  singleton_mutations
  mutation 'if nil; bar; else; T.baz(qux); end'
  mutation 'if true; bar; else; T.baz(qux); end'
  mutation 'if false; bar; else; T.baz(qux); end'
  mutation 'if foo; T.baz(qux); end'
  mutation 'if foo; nil; else; T.baz(qux); end'
  mutation 'bar'
  mutation 'if foo; bar; end'
  mutation 'T.baz(qux)'
  mutation 'if foo; bar; else; nil; end'
  mutation 'if foo; bar; else; T; end'
  mutation 'if foo; bar; else; qux; end'
  mutation 'if foo; bar; else; self.baz(qux); end'
  mutation 'if foo; bar; else; T.baz; end'
  mutation 'if foo; bar; else; T.baz(nil); end'
  mutation 'unless foo; T.baz(qux); end'
end
