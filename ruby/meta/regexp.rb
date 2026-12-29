# frozen_string_literal: true

Mutant::Meta::Example.add :regexp do
  source '/foo/'

  singleton_mutations
  regexp_mutations
end

Mutant::Meta::Example.add :regexp do
  source '/#{foo.bar}n/'

  singleton_mutations
  regexp_mutations

  mutation '/#{foo}n/'
  mutation '/#{self.bar}n/'
  mutation '/#{nil}n/'
end

Mutant::Meta::Example.add :regexp do
  source '/#{foo}/'

  singleton_mutations
  regexp_mutations

  mutation '/#{nil}/'
end

Mutant::Meta::Example.add :regexp do
  source '/#{foo}#{nil}/'

  singleton_mutations
  regexp_mutations

  mutation '/#{nil}#{nil}/'
end

Mutant::Meta::Example.add :regexp do
  source '//'

  singleton_mutations

  # match no input
  mutation '/nomatch\A/'
end

Mutant::Meta::Example.add :regexp do
  source 'true if /foo/'

  singleton_mutations
  mutation 'false if /foo/'
  mutation 'true if true'
  mutation 'true if false'
  mutation 'true if nil'
  mutation 'true'

  # match all inputs
  mutation 'true if //'

  # match no input
  mutation 'true if /nomatch\A/'
end

Mutant::Meta::Example.add :regexp do
  source '/(?(1)(foo)(bar))/'

  singleton_mutations
  regexp_mutations

  mutation '/(?(1)(?:foo)(bar))/'
  mutation '/(?(1)(foo)(?:bar))/'
end

Mutant::Meta::Example.add :regexp do
  source <<~'RUBY'
    /(?:
    )/
  RUBY

  singleton_mutations
  regexp_mutations
end

# A comment in an extended regexp is not regexp syntax
Mutant::Meta::Example.add :regexp do
  source <<~'RUBY'
    /
      (?<c>.) # :(
      \d      # \w
    /x
  RUBY

  mutation 'nil'
  mutation '//x'
  mutation '/nomatch\A/x'
  mutation "/\n  (?:.) # :(\n  \\d      # \\w\n/x"
  mutation "/\n  (?<_c>.) # :(\n  \\d      # \\w\n/x"
  mutation "/\n  (?<c>.) # :(\n  \\D      # \\w\n/x"
end

# Without the extended option `#` is a literal
Mutant::Meta::Example.add :regexp do
  source '/a # \d/'

  singleton_mutations
  regexp_mutations

  mutation '/a # \D/'
end

# A regexp that spans multiple lines
Mutant::Meta::Example.add :regexp do
  source <<~'RUBY'
    /a
    a
    \d/
  RUBY

  singleton_mutations
  regexp_mutations

  mutation "/a\na\n\\D/"
end
