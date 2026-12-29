# frozen_string_literal: true

Mutant::Meta::Example.add :ivar do
  source '@foo'

  singleton_mutations
end

Mutant::Meta::Example.add :ivar do
  declare_attribute_reader :foo

  source '[@foo, @bar]'

  singleton_mutations
  mutation '[nil, @bar]'
  mutation '[foo, @bar]'
  mutation '[@foo, nil]'
  mutation '[@foo]'
  mutation '[@bar]'
  mutation '[]'
end

Mutant::Meta::Example.add :ivar do
  declare_attribute_reader :foo
  declare_lvar :foo

  source '[@foo]'

  singleton_mutations
  mutation '[]'
  mutation '[nil]'
  mutation '[foo()]'
  mutation '@foo'
end

Mutant::Meta::Example.add :ivar, :send do
  declare_attribute_reader :foo

  source '@foo * bar'

  singleton_mutations
  mutation 'foo * bar'
  mutation 'nil * bar'
  mutation '@foo * nil'
  mutation '@foo / bar'
  mutation '@foo'
  mutation 'bar'
end

# Ruby only parses the name as a method call with an explicit receiver
Mutant::Meta::Example.add :ivar do
  declare_attribute_reader :end

  source '@end'

  singleton_mutations
  mutation 'self.end'
end
