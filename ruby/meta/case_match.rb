# frozen_string_literal: true

Mutant::Meta::Example.add :case_match, :in_pattern do
  source <<~RUBY
    case value
    in left then
      true
    in right then
      true
    else
      false
    end
  RUBY

  mutation <<~RUBY
    case nil
    in left then
      true
    in right then
      true
    else
      false
    end
  RUBY

  mutation <<~RUBY
    case value
    in left then
      false
    in right then
      true
    else
      false
    end
  RUBY

  mutation <<~RUBY
    case value
    in left then
      true
    else
      false
    end
  RUBY

  mutation <<~RUBY
    case value
    in left then
      true
    in right then
      false
    else
      false
    end
  RUBY

  mutation <<~RUBY
    case value
    in left then
      true
    in right then
      true
    else
      true
    end
  RUBY

  mutation <<~RUBY
    case value
    in left then
      true
    in right then
      true
    end
  RUBY

  mutation <<~RUBY
    case value
    in right then
      true
    else
      false
    end
  RUBY
end

Mutant::Meta::Example.add :case_match do
  source 'case foo; in bar; baz; else; T.absurd(foo); end'

  mutation 'case nil; in bar; baz; else; T.absurd(foo); end'
  mutation 'case foo; in bar; nil; else; T.absurd(foo); end'
end
