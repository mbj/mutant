# frozen_string_literal: true

Mutant::Meta::Example.add :send do
  source 'a > b'

  singleton_mutations
  mutation 'a == b'
  mutation 'a.eql?(b)'
  mutation 'a.equal?(b)'
  mutation 'nil > b'
  mutation 'a > nil'
  mutation 'a'
  mutation 'b'
end

Mutant::Meta::Example.add :send do
  source 'A.const_get(:B)'

  singleton_mutations
  mutation 'A::B'
  mutation 'A.const_get'
  mutation 'A'
  mutation ':B'
  mutation 'A.const_get(nil)'
  mutation 'A.const_get(:B__mutant__)'
  mutation 'self.const_get(:B)'
end

Mutant::Meta::Example.add :send do
  source 'A.const_get(:B, false)'

  singleton_mutations
  mutation 'A::B'
  mutation 'A.const_get(:B)'
  mutation 'A.const_get(false)'
  mutation 'A.const_get'
  mutation 'A'
  mutation 'A.const_get(nil, false)'
  mutation 'A.const_get(:B__mutant__, false)'
  mutation 'A.const_get(:B, true)'
  mutation 'self.const_get(:B, false)'
end

Mutant::Meta::Example.add :send do
  source 'A.const_get(bar)'

  singleton_mutations
  mutation 'A.const_get'
  mutation 'A'
  mutation 'bar'
  mutation 'A.const_get(nil)'
  mutation 'self.const_get(bar)'
end

Mutant::Meta::Example.add :send do
  source 'method(bar)'

  singleton_mutations
  mutation 'public_method(bar)'
  mutation 'method'
  mutation 'bar'
  mutation 'method(nil)'
end

Mutant::Meta::Example.add :send do
  source 'a >= b'

  singleton_mutations
  mutation 'a > b'
  mutation 'a == b'
  mutation 'a.eql?(b)'
  mutation 'a.equal?(b)'
  mutation 'nil >= b'
  mutation 'a >= nil'
  mutation 'a'
  mutation 'b'
end

Mutant::Meta::Example.add :send do
  source 'a <= b'

  singleton_mutations
  mutation 'a < b'
  mutation 'a == b'
  mutation 'a.eql?(b)'
  mutation 'a.equal?(b)'
  mutation 'nil <= b'
  mutation 'a <= nil'
  mutation 'a'
  mutation 'b'
end

Mutant::Meta::Example.add :send do
  source 'a < b'

  singleton_mutations
  mutation 'a == b'
  mutation 'a.eql?(b)'
  mutation 'a.equal?(b)'
  mutation 'nil < b'
  mutation 'a < nil'
  mutation 'a'
  mutation 'b'
end

Mutant::Meta::Example.add :send do
  source 'all?'

  singleton_mutations
  mutation 'any?'
  mutation 'none?'
  mutation 'false'
  mutation 'true'
end

Mutant::Meta::Example.add :send do
  source 'any?'

  singleton_mutations
  mutation 'all?'
  mutation 'empty?'
  mutation 'none?'
  mutation 'false'
  mutation 'true'
end

Mutant::Meta::Example.add :send do
  source 'none?'

  singleton_mutations
  mutation 'any?'
  mutation 'all?'
  mutation 'false'
  mutation 'true'
end

Mutant::Meta::Example.add :send do
  source 'reverse_each'

  singleton_mutations
  mutation 'each'
end

Mutant::Meta::Example.add :send do
  source 'reverse_merge'

  singleton_mutations
  mutation 'merge'
end

Mutant::Meta::Example.add :send do
  source 'reverse_map'

  singleton_mutations
  mutation 'map'
  mutation 'each'
end

Mutant::Meta::Example.add :send do
  source 'map'

  singleton_mutations
  mutation 'each'
  mutation 'to_set'
end

Mutant::Meta::Example.add :send, operators: :light do
  source 'map'

  singleton_mutations
  mutation 'each'
end

Mutant::Meta::Example.add :send do
  source 'flat_map'

  singleton_mutations
  mutation 'map'
end

Mutant::Meta::Example.add :send do
  source 'foo.to_s'

  singleton_mutations
  mutation 'foo'
  mutation 'self.to_s'
  mutation 'foo.to_str'
  mutation '""'
end

Mutant::Meta::Example.add :send do
  source 'foo.to_a'

  singleton_mutations
  mutation 'foo'
  mutation 'self.to_a'
  mutation 'foo.to_ary'
  mutation '[]'
end

Mutant::Meta::Example.add :send do
  source 'foo.to_i'

  singleton_mutations
  mutation 'foo'
  mutation 'self.to_i'
  mutation 'foo.to_int'
  mutation 'Integer(foo)'
end

Mutant::Meta::Example.add :send do
  source 'foo.to_h'

  singleton_mutations
  mutation 'foo'
  mutation 'self.to_h'
  mutation 'foo.to_hash'
  mutation '{}'
end

Mutant::Meta::Example.add :send do
  source 'foo.to_ary'

  singleton_mutations
  mutation 'foo'
  mutation 'self.to_ary'
  mutation '[]'
end

Mutant::Meta::Example.add :send do
  source 'foo.to_hash'

  singleton_mutations
  mutation 'foo'
  mutation 'self.to_hash'
  mutation '{}'
end

Mutant::Meta::Example.add :send do
  source 'foo.to_str'

  singleton_mutations
  mutation 'foo'
  mutation 'self.to_str'
  mutation '""'
end

Mutant::Meta::Example.add :send, operators: :full do
  source 'foo == bar'

  singleton_mutations
  mutation 'foo'
  mutation 'bar'
  mutation 'nil == bar'
  mutation 'foo == nil'
  mutation 'foo != bar'
  mutation 'foo.eql?(bar)'
  mutation 'foo.equal?(bar)'
end

Mutant::Meta::Example.add :send, operators: :light do
  source 'foo == bar'

  singleton_mutations
  mutation 'foo'
  mutation 'bar'
  mutation 'nil == bar'
  mutation 'foo == nil'
end

Mutant::Meta::Example.add :send do
  source 'foo.is_a?(bar)'

  singleton_mutations
  mutation 'foo'
  mutation 'bar'
  mutation 'foo.is_a?'
  mutation 'foo.is_a?(nil)'
  mutation 'self.is_a?(bar)'
  mutation 'foo.instance_of?(bar)'
  mutation 'false'
  mutation 'true'
end

Mutant::Meta::Example.add :send do
  source 'foo.kind_of?(bar)'

  singleton_mutations
  mutation 'foo'
  mutation 'bar'
  mutation 'foo.kind_of?'
  mutation 'foo.kind_of?(nil)'
  mutation 'self.kind_of?(bar)'
  mutation 'foo.instance_of?(bar)'
  mutation 'false'
  mutation 'true'
end

Mutant::Meta::Example.add :send do
  source 'foo.gsub(a, b)'

  singleton_mutations
  mutation 'foo'
  mutation 'foo.gsub(a)'
  mutation 'foo.gsub(b)'
  mutation 'foo.gsub'
  mutation 'foo.sub(a, b)'
  mutation 'foo.gsub(a, nil)'
  mutation 'foo.gsub(nil, b)'
  mutation 'self.gsub(a, b)'
end

Mutant::Meta::Example.add :send do
  source 'foo.values_at(a, b)'

  singleton_mutations
  mutation 'foo.fetch_values(a, b)'
  mutation 'foo'
  mutation 'self.values_at(a, b)'
  mutation 'foo.values_at(a)'
  mutation 'foo.values_at(b)'
  mutation 'foo.values_at(nil, b)'
  mutation 'foo.values_at(a, nil)'
  mutation 'foo.values_at'
end

Mutant::Meta::Example.add :send do
  source 'foo.dig(a, b)'

  singleton_mutations
  mutation 'foo.fetch(a).dig(b)'
  mutation 'foo'
  mutation 'self.dig(a, b)'
  mutation 'foo.dig(a)'
  mutation 'foo.dig(b)'
  mutation 'foo.dig(nil, b)'
  mutation 'foo.dig(a, nil)'
  mutation 'foo.dig'
end

Mutant::Meta::Example.add :send do
  source 'foo.dig(a)'

  singleton_mutations
  mutation 'foo.fetch(a)'
  mutation 'foo'
  mutation 'self.dig(a)'
  mutation 'foo.dig(nil)'
  mutation 'foo.dig'
  mutation 'a'
end

Mutant::Meta::Example.add :send do
  source 'foo.dig'

  singleton_mutations
  mutation 'foo'
  mutation 'self.dig'
end

Mutant::Meta::Example.add :send do
  source 'foo.__send__(bar)'

  singleton_mutations
  mutation 'foo.__send__'
  mutation 'foo.public_send(bar)'
  mutation 'bar'
  mutation 'foo'
  mutation 'self.__send__(bar)'
  mutation 'foo.__send__(nil)'
end

Mutant::Meta::Example.add :send do
  source '__send__(:foo)'

  singleton_mutations
  mutation 'foo'
  mutation '__send__'
  mutation 'public_send(:foo)'
  mutation ':foo'
  mutation '__send__(nil)'
  mutation '__send__(:foo__mutant__)'
end

Mutant::Meta::Example.add :send do
  source 'foo.send(:bar)'

  singleton_mutations
  mutation 'foo.bar'
  mutation 'foo.send'
  mutation 'foo.__send__(:bar)'
  mutation 'foo.public_send(:bar)'
  mutation 'foo'
  mutation ':bar'
  mutation 'self.send(:bar)'
  mutation 'foo.send(nil)'
  mutation 'foo.send(:bar__mutant__)'
end

Mutant::Meta::Example.add :send do
  source 'send'

  singleton_mutations

  mutation '__send__'
  mutation 'public_send'
end

Mutant::Meta::Example.add :send do
  source 'foo.public_send(:bar, 1, two: true, **kwargs, &block)'

  singleton_mutations
  mutation 'foo.public_send(:bar, 1, two: true, **kwargs, &nil)'
  mutation 'foo.bar(1, two: true, **kwargs, &block)'
  mutation 'foo'
  mutation 'self.public_send(:bar, 1, two: true, **kwargs, &block)'
  mutation 'foo.public_send'
  mutation 'foo.public_send(nil, 1, two: true, **kwargs, &block)'
  mutation 'foo.public_send(:bar__mutant__, 1, two: true, **kwargs, &block)'
  mutation 'foo.public_send(1, two: true, **kwargs, &block)'
  mutation 'foo.public_send(:bar, nil, two: true, **kwargs, &block)'
  mutation 'foo.public_send(:bar, 0, two: true, **kwargs, &block)'
  mutation 'foo.public_send(:bar, 2, two: true, **kwargs, &block)'
  mutation 'foo.public_send(:bar, two: true, **kwargs, &block)'
  mutation 'foo.public_send(:bar, 1, two__mutant__: true, **kwargs, &block)'
  mutation 'foo.public_send(:bar, 1, two: false, **kwargs, &block)'
  mutation 'foo.public_send(:bar, 1, **kwargs, &block)'
  mutation 'foo.public_send(:bar, 1, two: true, **nil, &block)'
  mutation 'foo.public_send(:bar, 1, two: true, &block)'
  mutation 'foo.public_send(:bar, 1, &block)'
  mutation 'foo.public_send(:bar, 1, two: true, **kwargs)'

  # overflow boundary probe (int8 zone)
  mutation 'foo.public_send(:bar, 167, two: true, **kwargs, &block)'
end

Mutant::Meta::Example.add :send do
  source 'foo.send(bar)'

  singleton_mutations
  mutation 'foo.send'
  mutation 'foo.public_send(bar)'
  mutation 'foo.__send__(bar)'
  mutation 'bar'
  mutation 'foo'
  mutation 'self.send(bar)'
  mutation 'foo.send(nil)'
end

Mutant::Meta::Example.add :send do
  source 'self.booz = baz'

  singleton_mutations
  mutation 'self'
  mutation 'self.booz = nil'
  mutation 'self.booz'
  mutation 'baz'
end

Mutant::Meta::Example.add :send do
  source 'foo.booz = baz'

  singleton_mutations
  mutation 'foo'
  mutation 'foo.booz = nil'
  mutation 'self.booz = baz'
  mutation 'foo.booz'
  mutation 'baz'
end

Mutant::Meta::Example.add :send do
  source 'foo(*bar)'

  singleton_mutations
  mutation 'foo'
  mutation 'foo(nil)'
  mutation 'foo(bar)'
  mutation 'foo(*nil)'
end

Mutant::Meta::Example.add :send do
  source 'foo(&bar)'

  singleton_mutations
  mutation 'foo'
  mutation 'foo(&nil)'
end

Mutant::Meta::Example.add :send do
  source 'foo'

  singleton_mutations
end

Mutant::Meta::Example.add :send do
  source 'self.foo'

  singleton_mutations
  mutation 'self'
  mutation 'foo'
end

Unparser::Constants::KEYWORDS.each do |keyword|
  Mutant::Meta::Example.add :send do
    source "self.#{keyword}"

    singleton_mutations
    mutation 'self'
  end
end

Mutant::Meta::Example.add :send do
  source 'foo.bar'

  singleton_mutations
  mutation 'foo'
  mutation 'self.bar'
end

Mutant::Meta::Example.add :send do
  source 'self.class.foo'

  singleton_mutations
  mutation 'self.class'
  mutation 'self.foo'
end

Mutant::Meta::Example.add :send do
  source 'foo(nil)'

  singleton_mutations
  mutation 'foo'
end

Mutant::Meta::Example.add :send do
  source 'self.foo(nil)'

  singleton_mutations
  mutation 'self'
  mutation 'self.foo'
  mutation 'foo(nil)'
end

Mutant::Meta::Example.add :send do
  source 'self.fetch(nil)'

  singleton_mutations
  mutation 'self'
  mutation 'self.fetch'
  mutation 'fetch(nil)'
  mutation 'self.key?(nil)'
end

Unparser::Constants::KEYWORDS.each do |keyword|
  Mutant::Meta::Example.add :send do
    source "foo.#{keyword}(nil)"

    singleton_mutations
    mutation "self.#{keyword}(nil)"
    mutation "foo.#{keyword}"
    mutation 'foo'
  end
end

Mutant::Meta::Example.add :send do
  source 'foo(nil, nil)'

  singleton_mutations
  mutation 'foo()'
  mutation 'foo(nil)'
end

Mutant::Meta::Example.add :send do
  source '(left - right) + foo'

  singleton_mutations
  mutation 'foo'
  mutation '(left - right)'
  mutation '(left) + foo'
  mutation '(right) + foo'
  mutation '(left - right) + nil'
  mutation '(left - nil) + foo'
  mutation '(nil - right) + foo'
  mutation '(nil) + foo'
  # Arithmetic operator mutations
  mutation '(left - right) - foo'
  mutation '(left + right) + foo'
end

Mutant::Meta::Example.add :send do
  source 'foo(n..-1)'

  singleton_mutations
  mutation 'foo'
  mutation 'n..-1'
  mutation 'foo(nil)'
  mutation 'foo(n...-1)'
  mutation 'foo(nil..-1)'
  mutation 'foo(n..nil)'
  mutation 'foo(n..0)'
  mutation 'foo(n..1)'
  mutation 'foo(n..-2)'

  # overflow boundary probe (int8 zone)
  mutation 'foo(n..167)'
end

excluded_operators = %i[=~ <= >= < > == === != eql? & | ^ << >> + - * / % **]
(Mutant::AST::Types::BINARY_METHOD_OPERATORS - excluded_operators).each do |operator|
  Mutant::Meta::Example.add :send do
    source "true #{operator} false"

    singleton_mutations
    mutation 'true'
    mutation 'false'
    mutation "false #{operator} false"
    mutation "true  #{operator} true"
  end
end

# Addition operator
Mutant::Meta::Example.add :send do
  source 'a + b'

  singleton_mutations
  mutation 'a'
  mutation 'b'
  mutation 'nil + b'
  mutation 'a + nil'
  mutation 'a - b'
end

# Subtraction operator
Mutant::Meta::Example.add :send do
  source 'a - b'

  singleton_mutations
  mutation 'a'
  mutation 'b'
  mutation 'nil - b'
  mutation 'a - nil'
  mutation 'a + b'
end

# Multiplication operator
Mutant::Meta::Example.add :send do
  source 'a * b'

  singleton_mutations
  mutation 'a'
  mutation 'b'
  mutation 'nil * b'
  mutation 'a * nil'
  mutation 'a / b'
end

# Division operator
Mutant::Meta::Example.add :send do
  source 'a / b'

  singleton_mutations
  mutation 'a'
  mutation 'b'
  mutation 'nil / b'
  mutation 'a / nil'
  mutation 'a * b'
end

# Multiplication by non-identity: DO generate a / 2
# (proves we only skip for identity values 1/-1)
Mutant::Meta::Example.add :send do
  source 'a * 2'

  singleton_mutations
  mutation 'a'
  mutation '2'
  mutation 'nil * 2'
  mutation 'a * nil'
  mutation 'a * 0'
  mutation 'a * 1'
  mutation 'a * 3'
  mutation 'a / 2'

  # overflow boundary probe (int8 zone)
  mutation 'a * 167'
end

# Division by non-identity: DO generate a * 2
Mutant::Meta::Example.add :send do
  source 'a / 2'

  singleton_mutations
  mutation 'a'
  mutation '2'
  mutation 'nil / 2'
  mutation 'a / nil'
  mutation 'a / 0'
  mutation 'a / 1'
  mutation 'a / 3'
  mutation 'a * 2'

  # overflow boundary probe (int8 zone)
  mutation 'a / 167'
end

# Addition by 1: still generates a - 1
# (proves * / filtering doesn't affect other operators)
Mutant::Meta::Example.add :send do
  source 'a + 1'

  singleton_mutations
  mutation 'a'
  mutation '1'
  mutation 'nil + 1'
  mutation 'a + nil'
  mutation 'a + 0'
  mutation 'a + 2'
  mutation 'a - 1'

  # overflow boundary probe (int8 zone)
  mutation 'a + 167'
end

# Subtraction by 1: still generates a + 1
Mutant::Meta::Example.add :send do
  source 'a - 1'

  singleton_mutations
  mutation 'a'
  mutation '1'
  mutation 'nil - 1'
  mutation 'a - nil'
  mutation 'a - 0'
  mutation 'a - 2'
  mutation 'a + 1'

  # overflow boundary probe (int8 zone)
  mutation 'a - 167'
end

# Multiplication by 1: skip equivalent a / 1 mutation
# (a * 1 == a / 1, both equal a)
Mutant::Meta::Example.add :send do
  source 'a * 1'

  singleton_mutations
  mutation 'a'
  mutation '1'
  mutation 'nil * 1'
  mutation 'a * nil'
  mutation 'a * 0'
  mutation 'a * 2'
  # NOTE: 'a / 1' is intentionally NOT generated (equivalent mutant)

  # overflow boundary probe (int8 zone)
  mutation 'a * 167'
end

# Division by 1: skip equivalent a * 1 mutation
Mutant::Meta::Example.add :send do
  source 'a / 1'

  singleton_mutations
  mutation 'a'
  mutation '1'
  mutation 'nil / 1'
  mutation 'a / nil'
  mutation 'a / 0'
  mutation 'a / 2'
  # NOTE: 'a * 1' is intentionally NOT generated (equivalent mutant)

  # overflow boundary probe (int8 zone)
  mutation 'a / 167'
end

# Multiplication by -1: skip equivalent a / -1 mutation
# (a * -1 == a / -1, both equal -a)
Mutant::Meta::Example.add :send do
  source 'a * -1'

  singleton_mutations
  mutation 'a'
  mutation '-1'
  mutation 'nil * -1'
  mutation 'a * nil'
  mutation 'a * 0'
  mutation 'a * 1'
  mutation 'a * -2'
  # NOTE: 'a / -1' is intentionally NOT generated (equivalent mutant)

  # overflow boundary probe (int8 zone)
  mutation 'a * 167'
end

# Division by -1: skip equivalent a * -1 mutation
Mutant::Meta::Example.add :send do
  source 'a / -1'

  singleton_mutations
  mutation 'a'
  mutation '-1'
  mutation 'nil / -1'
  mutation 'a / nil'
  mutation 'a / 0'
  mutation 'a / 1'
  mutation 'a / -2'
  # NOTE: 'a * -1' is intentionally NOT generated (equivalent mutant)

  # overflow boundary probe (int8 zone)
  mutation 'a / 167'
end

# Left operand 1: DO generate 1 / a (not equivalent: a vs 1/a)
Mutant::Meta::Example.add :send do
  source '1 * a'

  singleton_mutations
  mutation '1'
  mutation 'a'
  mutation 'nil * a'
  mutation '1 * nil'
  mutation '0 * a'
  mutation '2 * a'
  mutation '1 / a'

  # overflow boundary probe (int8 zone)
  mutation '167 * a'
end

# Left operand 1: DO generate 1 * a (not equivalent)
Mutant::Meta::Example.add :send do
  source '1 / a'

  singleton_mutations
  mutation '1'
  mutation 'a'
  mutation 'nil / a'
  mutation '1 / nil'
  mutation '0 / a'
  mutation '2 / a'
  mutation '1 * a'

  # overflow boundary probe (int8 zone)
  mutation '167 / a'
end

# Float identity: skip equivalent mutations for 1.0
Mutant::Meta::Example.add :send do
  source 'a * 1.0'

  singleton_mutations
  mutation 'a'
  mutation '1.0'
  mutation 'nil * 1.0'
  mutation 'a * nil'
  mutation 'a * 0.0'
  mutation 'a * 0.0./(0.0)'
  mutation 'a * 1.0./(0.0)'
  mutation 'a * -1.0./(0.0)'
  # NOTE: 'a / 1.0' is intentionally NOT generated (equivalent mutant)
end

# Float identity: skip equivalent mutations for -1.0
Mutant::Meta::Example.add :send do
  source 'a * -1.0'

  singleton_mutations
  mutation 'a'
  mutation '-1.0'
  mutation 'nil * -1.0'
  mutation 'a * nil'
  mutation 'a * 0.0'
  mutation 'a * 1.0'
  mutation 'a * 0.0./(0.0)'
  mutation 'a * 1.0./(0.0)'
  mutation 'a * -1.0./(0.0)'
  # NOTE: 'a / -1.0' is intentionally NOT generated (equivalent mutant)
end

# Float non-identity: DO generate a / 2.0 mutation
Mutant::Meta::Example.add :send do
  source 'a * 2.0'

  singleton_mutations
  mutation 'a'
  mutation '2.0'
  mutation 'nil * 2.0'
  mutation 'a * nil'
  mutation 'a * 0.0'
  mutation 'a * 1.0'
  mutation 'a * 0.0./(0.0)'
  mutation 'a * 1.0./(0.0)'
  mutation 'a * -1.0./(0.0)'
  mutation 'a / 2.0'
end

# Float non-identity: DO generate a * 2.0 mutation
Mutant::Meta::Example.add :send do
  source 'a / 2.0'

  singleton_mutations
  mutation 'a'
  mutation '2.0'
  mutation 'nil / 2.0'
  mutation 'a / nil'
  mutation 'a / 0.0'
  mutation 'a / 1.0'
  mutation 'a / 0.0./(0.0)'
  mutation 'a / 1.0./(0.0)'
  mutation 'a / -1.0./(0.0)'
  mutation 'a * 2.0'
end

# Bitwise AND operator
Mutant::Meta::Example.add :send do
  source 'a & b'

  singleton_mutations
  mutation 'a'
  mutation 'b'
  mutation 'nil & b'
  mutation 'a & nil'
  mutation 'a | b'
  mutation 'a ^ b'
end

# Bitwise OR operator
Mutant::Meta::Example.add :send do
  source 'a | b'

  singleton_mutations
  mutation 'a'
  mutation 'b'
  mutation 'nil | b'
  mutation 'a | nil'
  mutation 'a & b'
  mutation 'a ^ b'
end

# Bitwise XOR operator
Mutant::Meta::Example.add :send do
  source 'a ^ b'

  singleton_mutations
  mutation 'a'
  mutation 'b'
  mutation 'nil ^ b'
  mutation 'a ^ nil'
  mutation 'a & b'
  mutation 'a | b'
end

# Left shift operator
Mutant::Meta::Example.add :send do
  source 'a << b'

  singleton_mutations
  mutation 'a'
  mutation 'b'
  mutation 'nil << b'
  mutation 'a << nil'
  mutation 'a >> b'
end

# Right shift operator
Mutant::Meta::Example.add :send do
  source 'a >> b'

  singleton_mutations
  mutation 'a'
  mutation 'b'
  mutation 'nil >> b'
  mutation 'a >> nil'
  mutation 'a << b'
end

# Exponentiation operator
Mutant::Meta::Example.add :send do
  source 'a ** b'

  singleton_mutations
  mutation 'a'
  mutation 'b'
  mutation 'nil ** b'
  mutation 'a ** nil'
  mutation 'a * b'
end

# Modulo operator
Mutant::Meta::Example.add :send do
  source 'a % b'

  singleton_mutations
  mutation 'a'
  mutation 'b'
  mutation 'nil % b'
  mutation 'a % nil'
  mutation 'a / b'
end

Mutant::Meta::Example.add :send do
  source 'a != b'

  singleton_mutations
  mutation 'nil != b'
  mutation 'a'
  mutation 'b'
  mutation 'a != nil'
  mutation 'a == b'
  mutation '!a.eql?(b)'
  mutation '!a.equal?(b)'
end

Mutant::Meta::Example.add :send do
  source '!!foo'

  singleton_mutations
  mutation '!foo'
  mutation 'foo'
end

Mutant::Meta::Example.add :send do
  source '!foo'

  singleton_mutations
  mutation 'foo'
end

# Unary minus (negation removal)
Mutant::Meta::Example.add :send do
  source '-foo'

  singleton_mutations
  mutation 'foo'
end

# Unary plus (removal)
Mutant::Meta::Example.add :send do
  source '+foo'

  singleton_mutations
  mutation 'foo'
end

Mutant::Meta::Example.add :send do
  source '!foo&.!'

  singleton_mutations
  mutation 'foo&.!'
  mutation '!foo'
  mutation '!!foo'
end

Mutant::Meta::Example.add :send do
  source 'custom.proc { }'

  singleton_mutations
  mutation 'custom.proc'
  mutation 'custom'             # receiver promotion
  mutation 'custom { }'
  mutation 'self.proc { }'
  mutation 'custom.proc { raise }'
end

Mutant::Meta::Example.add :send do
  source 'proc { }'

  singleton_mutations
  mutation 'proc'
  mutation 'proc { raise }'
  mutation 'lambda { }'
end

Mutant::Meta::Example.add :send do
  source 'Proc.new { }'

  singleton_mutations
  mutation 'Proc.new'
  mutation 'Proc'               # receiver promotion
  mutation 'self.new { }'
  mutation 'Proc.new { raise }'
  mutation 'lambda { }'
end

Mutant::Meta::Example.add :send do
  source 'a =~ //'

  singleton_mutations
  mutation 'a'
  mutation 'nil =~ //'
  mutation '//'
  mutation 'a =~ /nomatch\A/'
  mutation 'a.match?(//)'
end

Mutant::Meta::Example.add :send do
  source '//.match(a)'

  singleton_mutations
  mutation 'a'
  mutation 'self.match(a)'
  mutation '//.match'
  mutation '//.match(nil)'
  mutation '//'
  mutation '/nomatch\A/.match(a)'
  mutation '//.match?(a)'
end

Mutant::Meta::Example.add :send do
  source 'foo(bar { nil; nil })'

  singleton_mutations
  mutation 'bar { nil; nil }'
  mutation 'foo'
  mutation 'foo(bar { nil })'
  mutation 'foo(bar { raise })'
  mutation 'foo(bar {})'
  mutation 'foo(bar)'
  mutation 'foo(nil)'
end

Mutant::Meta::Example.add :send do
  source 'Array(a)'

  singleton_mutations
  mutation 'a'
  mutation 'Array()'
  mutation 'Array(nil)'
  mutation '[a]'
end

Mutant::Meta::Example.add :send do
  source 'Kernel.Array(a)'

  singleton_mutations
  mutation 'a'
  mutation 'Kernel'
  mutation 'self.Array(a)'
  mutation 'Kernel.Array'
  mutation 'Kernel.Array(nil)'
  mutation '[a]'
end

Mutant::Meta::Example.add :send do
  source 'foo.Array(a)'

  singleton_mutations
  mutation 'a'
  mutation 'self.Array(a)'
  mutation 'foo'
  mutation 'foo.Array'
  mutation 'foo.Array(nil)'
end

Mutant::Meta::Example.add :send do
  source 'foo(a: nil)'

  singleton_mutations

  mutation 'foo'
  mutation 'foo(a__mutant__: nil)'
end

Mutant::Meta::Example.add :send do
  source 'a === b'

  singleton_mutations

  mutation 'a'
  mutation 'b'
  mutation 'nil === b'
  mutation 'a === nil'
  mutation 'a.is_a?(b)'
end

Mutant::Meta::Example.add :send do
  source 'a.match?(/\Afoo/)'

  singleton_mutations

  mutation 'a'
  mutation 'a.match?'
  mutation '/\Afoo/'
  mutation 'self.match?(/\Afoo/)'
  mutation 'a.match?(//)'
  mutation 'a.match?(/nomatch\A/)'
  mutation "a.start_with?('foo')"
  mutation 'false'
  mutation 'true'
end

Mutant::Meta::Example.add :send do
  source 'a.match?(/\Afoo#{}/)'

  singleton_mutations

  mutation 'a'
  mutation 'a.match?'
  mutation 'a.match?(//)'
  mutation 'a.match?(/nomatch\A/)'
  mutation '/\Afoo#{}/'
  mutation 'self.match?(/\Afoo#{}/)'
  mutation 'false'
  mutation 'true'
end

Mutant::Meta::Example.add :send do
  source 'match(/\A\d/)'

  singleton_mutations

  mutation 'match'
  mutation '/\A\d/'
  mutation 'match?(/\A\d/)'
  mutation 'match(/\A\D/)'
  mutation 'match(//)'
  mutation 'match(/nomatch\A/)'
end

Mutant::Meta::Example.add :send do
  source 'a =~ /\Afoo/'

  singleton_mutations

  mutation 'a'
  mutation 'nil =~ /\Afoo/'
  mutation '/\Afoo/'
  mutation 'a =~ //'
  mutation 'a =~ /nomatch\A/'
  mutation 'a.match?(/\Afoo/)'
end

Mutant::Meta::Example.add :send do
  source 'match?(/\Afoo/, 1)'

  singleton_mutations

  mutation 'match?(/\Afoo/)'
  mutation 'match?(1)'
  mutation 'match?(/\Afoo/, nil)'
  mutation 'match?(/\Afoo/, 0)'
  mutation 'match?(/\Afoo/, 2)'
  mutation 'match?'
  mutation 'match?(//, 1)'
  mutation 'match?(/nomatch\A/, 1)'
  mutation 'false'
  mutation 'true'

  # overflow boundary probe (int8 zone)
  mutation 'match?(/\Afoo/, 167)'
end

Mutant::Meta::Example.add :send do
  source 'foo(/\Abar/)'

  singleton_mutations

  mutation 'foo'
  mutation '/\Abar/'
  mutation 'foo(//)'
  mutation 'foo(/nomatch\A/)'
end

Mutant::Meta::Example.add :send do
  source 'a.match(/foo\z/)'

  singleton_mutations

  mutation 'a.match?(/foo\z/)'
  mutation 'a.match'
  mutation 'a'
  mutation '/foo\z/'
  mutation 'a.match(//)'
  mutation 'a.match(/nomatch\A/)'
  mutation 'self.match(/foo\z/)'
  mutation "a.end_with?('foo')"
end

Mutant::Meta::Example.add :send do
  source <<~'RUBY'
    a.match?(/(?:
    )/)
  RUBY

  singleton_mutations

  mutation 'a'

  mutation <<~'RUBY'
    /(?:
    )/
  RUBY

  mutation <<~'RUBY'
    self.match?(/(?:
    )/)
  RUBY

  mutation <<~'RUBY'
    a.match?
  RUBY

  mutation 'false'
  mutation 'true'
  mutation 'a.match?(//)'
  mutation 'a.match?(/nomatch\A/)'
end

Mutant::Meta::Example.add :send do
  source 'nil.to_f'

  mutation 'nil'
  mutation 'nil.to_i'
end

Mutant::Meta::Example.add :send do
  source 'a.reduce(:+)'

  singleton_mutations

  mutation 'a'
  mutation 'self.reduce(:+)'
  mutation 'a.reduce'
  mutation 'a.reduce(nil)'
  mutation 'a.reduce(:"+__mutant__")'
  mutation ':+'
  mutation 'a.sum'
end

Mutant::Meta::Example.add :send do
  source 'a.reduce(INITIAL, &:+)'

  singleton_mutations

  mutation 'a'
  mutation 'a.reduce'
  mutation 'a.reduce(nil, &:+)'
  mutation 'a.reduce(INITIAL, &nil)'
  mutation 'a.reduce(INITIAL)'
  mutation 'a.reduce(&:+)'
  mutation 'self.reduce(INITIAL, &:+)'
  mutation 'a.reduce(INITIAL, &:"+__mutant__")'
  mutation 'a.sum(INITIAL)'
  # Arithmetic operator mutations for block_pass symbol
  mutation 'a.reduce(INITIAL, &:-)'
end

Mutant::Meta::Example.add :send do
  source 'reduce(:*)'

  singleton_mutations

  mutation 'reduce'
  mutation ':*'
  mutation 'reduce(nil)'
  mutation 'reduce(:"*__mutant__")'
end

Mutant::Meta::Example.add :send do
  source 'foo(:+)'

  singleton_mutations

  mutation 'foo'
  mutation ':+'
  mutation 'foo(nil)'
  mutation 'foo(:"+__mutant__")'
end

Mutant::Meta::Example.add :send, operators: :light do
  source 'first'

  singleton_mutations
end

Mutant::Meta::Example.add :send, operators: :light do
  source 'last'

  singleton_mutations
end

Mutant::Meta::Example.add :send, operators: :full do
  source 'first'

  singleton_mutations

  mutation 'last'
end

Mutant::Meta::Example.add :send, operators: :full do
  source 'last'

  singleton_mutations

  mutation 'first'
end

%w[detect find].each do |selector|
  Mutant::Meta::Example.add :send do
    source selector

    singleton_mutations

    mutation 'first'
    mutation 'last'
  end

  Mutant::Meta::Example.add :send do
    source "#{selector}(&:block)"

    singleton_mutations

    mutation "#{selector}(&:block__mutant__)"
    mutation "#{selector}(&nil)"
    mutation 'first(&:block)'
    mutation 'last(&:block)'
    mutation selector
  end
end

{
  'max'    => 'min',
  'max_by' => 'min_by',
  'min'    => 'max',
  'min_by' => 'max_by'
}.each do |selector, counterpart|
  Mutant::Meta::Example.add :send do
    source selector

    singleton_mutations

    mutation 'first'
    mutation 'last'
    mutation counterpart
  end

  Mutant::Meta::Example.add :send do
    source "#{selector}(&:block)"

    singleton_mutations

    mutation "#{selector}(&:block__mutant__)"
    mutation "#{selector}(&nil)"
    mutation 'first(&:block)'
    mutation 'last(&:block)'
    mutation "#{counterpart}(&:block)"
    mutation selector
  end
end

# Keyword argument removal mutations - tests that explicit values aren't just relying on defaults
Mutant::Meta::Example.add :send do
  source 'foo(bar: 1, baz: 2)'

  singleton_mutations

  # Key mutations
  mutation 'foo(bar__mutant__: 1, baz: 2)'
  mutation 'foo(bar: 1, baz__mutant__: 2)'

  # Value mutations
  mutation 'foo(bar: nil, baz: 2)'
  mutation 'foo(bar: 0, baz: 2)'
  mutation 'foo(bar: 2, baz: 2)'
  mutation 'foo(bar: 1, baz: nil)'
  mutation 'foo(bar: 1, baz: 0)'
  mutation 'foo(bar: 1, baz: 1)'
  mutation 'foo(bar: 1, baz: 3)'

  # Keyword argument removal - tests defaults are properly handled
  mutation 'foo(baz: 2)'
  mutation 'foo(bar: 1)'

  # Remove all keyword arguments
  mutation 'foo'

  # overflow boundary probes (int8 zone)
  mutation 'foo(bar: 167, baz: 2)'
  mutation 'foo(bar: 1, baz: 167)'
end

# Bang to non-bang mutations - simple sends without blocks
Mutant::Meta::Example.add :send do
  source 'array.sort!'

  singleton_mutations
  mutation 'array.sort'
  mutation 'array'
  mutation 'self.sort!'
end

Mutant::Meta::Example.add :send do
  source 'array.reverse!'

  singleton_mutations
  mutation 'array.reverse'
  mutation 'array'
  mutation 'self.reverse!'
end

Mutant::Meta::Example.add :send do
  source 'array.flatten!'

  singleton_mutations
  mutation 'array.flatten'
  mutation 'array'
  mutation 'self.flatten!'
end

Mutant::Meta::Example.add :send do
  source 'array.compact!'

  singleton_mutations
  mutation 'array.compact'
  mutation 'array'
  mutation 'self.compact!'
end

Mutant::Meta::Example.add :send do
  source 'array.uniq!'

  singleton_mutations
  mutation 'array.uniq'
  mutation 'array'
  mutation 'self.uniq!'
end

Mutant::Meta::Example.add :send do
  source 'array.shuffle!'

  singleton_mutations
  mutation 'array.shuffle'
  mutation 'array'
  mutation 'self.shuffle!'
end

Mutant::Meta::Example.add :send do
  source 'str.strip!'

  singleton_mutations
  mutation 'str.strip'
  mutation 'str'
  mutation 'self.strip!'
end

Mutant::Meta::Example.add :send do
  source 'str.chomp!'

  singleton_mutations
  mutation 'str.chomp'
  mutation 'str'
  mutation 'self.chomp!'
end

Mutant::Meta::Example.add :send do
  source 'str.upcase!'

  singleton_mutations
  mutation 'str.upcase'
  mutation 'str'
  mutation 'self.upcase!'
end

Mutant::Meta::Example.add :send do
  source 'str.downcase!'

  singleton_mutations
  mutation 'str.downcase'
  mutation 'str'
  mutation 'self.downcase!'
end

Mutant::Meta::Example.add :send do
  source 'hash.merge!(other)'

  singleton_mutations
  mutation 'hash.merge(other)'
  mutation 'hash.merge!'
  mutation 'hash.merge!(nil)'
  mutation 'other'
  mutation 'hash'
  mutation 'self.merge!(other)'
end

# Bang to non-bang mutations with arguments
Mutant::Meta::Example.add :send do
  source 'str.gsub!(pattern, replacement)'

  singleton_mutations
  mutation 'str.gsub(pattern, replacement)'
  mutation 'str.gsub!(pattern)'
  mutation 'str.gsub!(replacement)'
  mutation 'str.gsub!'
  mutation 'str.gsub!(nil, replacement)'
  mutation 'str.gsub!(pattern, nil)'
  mutation 'str'
  mutation 'self.gsub!(pattern, replacement)'
end

Mutant::Meta::Example.add :send do
  source 'str.sub!(pattern, replacement)'

  singleton_mutations
  mutation 'str.sub(pattern, replacement)'
  mutation 'str.sub!(pattern)'
  mutation 'str.sub!(replacement)'
  mutation 'str.sub!'
  mutation 'str.sub!(nil, replacement)'
  mutation 'str.sub!(pattern, nil)'
  mutation 'str'
  mutation 'self.sub!(pattern, replacement)'
end

# take <-> drop orthogonal swap mutations
Mutant::Meta::Example.add :send do
  source 'foo.take(n)'

  singleton_mutations
  mutation 'foo.drop(n)'
  mutation 'foo.take'
  mutation 'foo.take(nil)'
  mutation 'foo'
  mutation 'n'
  mutation 'self.take(n)'
end

Mutant::Meta::Example.add :send do
  source 'foo.drop(n)'

  singleton_mutations
  mutation 'foo.take(n)'
  mutation 'foo.drop'
  mutation 'foo.drop(nil)'
  mutation 'foo'
  mutation 'n'
  mutation 'self.drop(n)'
end

# positive? <-> negative? orthogonal swap mutations
Mutant::Meta::Example.add :send do
  source 'foo.positive?'

  singleton_mutations
  mutation 'foo.negative?'
  mutation 'foo'
  mutation 'self.positive?'
  mutation 'false'
  mutation 'true'
end

Mutant::Meta::Example.add :send do
  source 'foo.negative?'

  singleton_mutations
  mutation 'foo.positive?'
  mutation 'foo'
  mutation 'self.negative?'
  mutation 'false'
  mutation 'true'
end

# even? <-> odd? orthogonal swap mutations
Mutant::Meta::Example.add :send do
  source 'foo.even?'

  singleton_mutations
  mutation 'foo.odd?'
  mutation 'foo'
  mutation 'self.even?'
  mutation 'false'
  mutation 'true'
end

Mutant::Meta::Example.add :send do
  source 'foo.odd?'

  singleton_mutations
  mutation 'foo.even?'
  mutation 'foo'
  mutation 'self.odd?'
  mutation 'false'
  mutation 'true'
end

# keys <-> values orthogonal swap mutations
Mutant::Meta::Example.add :send do
  source 'foo.keys'

  singleton_mutations
  mutation 'foo.values'
  mutation 'foo'
  mutation 'self.keys'
end

Mutant::Meta::Example.add :send do
  source 'foo.values'

  singleton_mutations
  mutation 'foo.keys'
  mutation 'foo'
  mutation 'self.values'
end

# select/filter <-> reject orthogonal swap mutations
Mutant::Meta::Example.add :send do
  source 'foo.select(&:bar)'

  singleton_mutations
  mutation 'foo.reject(&:bar)'
  mutation 'foo.select(&:bar__mutant__)'
  mutation 'foo.select(&nil)'
  mutation 'foo.select'
  mutation 'foo'
  mutation 'self.select(&:bar)'
end

Mutant::Meta::Example.add :send do
  source 'foo.filter(&:bar)'

  singleton_mutations
  mutation 'foo.reject(&:bar)'
  mutation 'foo.filter(&:bar__mutant__)'
  mutation 'foo.filter(&nil)'
  mutation 'foo.filter'
  mutation 'foo'
  mutation 'self.filter(&:bar)'
end

Mutant::Meta::Example.add :send do
  source 'foo.reject(&:bar)'

  singleton_mutations
  mutation 'foo.select(&:bar)'
  mutation 'foo.reject(&:bar__mutant__)'
  mutation 'foo.reject(&nil)'
  mutation 'foo.reject'
  mutation 'foo'
  mutation 'self.reject(&:bar)'
end

# push/append <-> unshift/prepend orthogonal swap mutations
Mutant::Meta::Example.add :send do
  source 'foo.push(bar)'

  singleton_mutations
  mutation 'foo.unshift(bar)'
  mutation 'foo.push'
  mutation 'foo.push(nil)'
  mutation 'foo'
  mutation 'bar'
  mutation 'self.push(bar)'
end

Mutant::Meta::Example.add :send do
  source 'foo.unshift(bar)'

  singleton_mutations
  mutation 'foo.push(bar)'
  mutation 'foo.unshift'
  mutation 'foo.unshift(nil)'
  mutation 'foo'
  mutation 'bar'
  mutation 'self.unshift(bar)'
end

Mutant::Meta::Example.add :send do
  source 'foo.append(bar)'

  singleton_mutations
  mutation 'foo.prepend(bar)'
  mutation 'foo.append'
  mutation 'foo.append(nil)'
  mutation 'foo'
  mutation 'bar'
  mutation 'self.append(bar)'
end

Mutant::Meta::Example.add :send do
  source 'foo.prepend(bar)'

  singleton_mutations
  mutation 'foo.append(bar)'
  mutation 'foo.prepend'
  mutation 'foo.prepend(nil)'
  mutation 'foo'
  mutation 'bar'
  mutation 'self.prepend(bar)'
end

# zero? -> nonzero? orthogonal swap mutation
Mutant::Meta::Example.add :send do
  source 'foo.zero?'

  singleton_mutations
  mutation 'foo.nonzero?'
  mutation 'foo'
  mutation 'self.zero?'
  mutation 'false'
  mutation 'true'
end

# count -> size/length semantic reduction mutations
Mutant::Meta::Example.add :send do
  source 'foo.count'

  singleton_mutations
  mutation 'foo.size'
  mutation 'foo.length'
  mutation 'foo'
  mutation 'self.count'
end

Mutant::Meta::Example.add :send do
  source 'foo.count(bar)'

  singleton_mutations
  mutation 'foo.size(bar)'
  mutation 'foo.length(bar)'
  mutation 'foo.count'
  mutation 'foo.count(nil)'
  mutation 'foo'
  mutation 'bar'
  mutation 'self.count(bar)'
end

# each_with_object -> each semantic reduction mutation
Mutant::Meta::Example.add :send do
  source 'foo.each_with_object(bar)'

  singleton_mutations
  mutation 'foo.each(bar)'
  mutation 'foo.each_with_object'
  mutation 'foo.each_with_object(nil)'
  mutation 'foo'
  mutation 'bar'
  mutation 'self.each_with_object(bar)'
end

# collect -> each semantic reduction mutation (mirrors map -> each)
Mutant::Meta::Example.add :send do
  source 'foo.collect(&:bar)'

  singleton_mutations
  mutation 'foo.each(&:bar)'
  mutation 'foo.collect(&:bar__mutant__)'
  mutation 'foo.collect(&nil)'
  mutation 'foo.collect'
  mutation 'foo'
  mutation 'self.collect(&:bar)'
end

# each_with_index -> each semantic reduction mutation
Mutant::Meta::Example.add :send do
  source 'foo.each_with_index'

  singleton_mutations
  mutation 'foo.each'
  mutation 'foo'
  mutation 'self.each_with_index'
end

# each_cons -> each semantic reduction mutation
Mutant::Meta::Example.add :send do
  source 'foo.each_cons(n)'

  singleton_mutations
  mutation 'foo.each(n)'
  mutation 'foo.each_cons'
  mutation 'foo.each_cons(nil)'
  mutation 'foo'
  mutation 'n'
  mutation 'self.each_cons(n)'
end

# each_slice -> each semantic reduction mutation
Mutant::Meta::Example.add :send do
  source 'foo.each_slice(n)'

  singleton_mutations
  mutation 'foo.each(n)'
  mutation 'foo.each_slice'
  mutation 'foo.each_slice(nil)'
  mutation 'foo'
  mutation 'n'
  mutation 'self.each_slice(n)'
end

# sample -> first/last semantic reduction mutation
Mutant::Meta::Example.add :send do
  source 'foo.sample'

  singleton_mutations
  mutation 'foo.first'
  mutation 'foo.last'
  mutation 'foo'
  mutation 'self.sample'
end

# sort_by -> sort semantic reduction mutation (drop custom comparator)
Mutant::Meta::Example.add :send do
  source 'foo.sort_by(&:bar)'

  singleton_mutations
  mutation 'foo.sort(&:bar)'
  mutation 'foo.sort_by(&:bar__mutant__)'
  mutation 'foo.sort_by(&nil)'
  mutation 'foo.sort_by'
  mutation 'foo'
  mutation 'self.sort_by(&:bar)'
end

# start_with? <-> end_with? orthogonal swap mutations
Mutant::Meta::Example.add :send do
  source 'foo.start_with?(bar)'

  singleton_mutations
  mutation 'foo.end_with?(bar)'
  mutation 'foo.start_with?'
  mutation 'foo.start_with?(nil)'
  mutation 'foo'
  mutation 'bar'
  mutation 'self.start_with?(bar)'
  mutation 'false'
  mutation 'true'
end

Mutant::Meta::Example.add :send do
  source 'foo.end_with?(bar)'

  singleton_mutations
  mutation 'foo.start_with?(bar)'
  mutation 'foo.end_with?'
  mutation 'foo.end_with?(nil)'
  mutation 'foo'
  mutation 'bar'
  mutation 'self.end_with?(bar)'
  mutation 'false'
  mutation 'true'
end

# upcase <-> downcase orthogonal swap mutations
Mutant::Meta::Example.add :send do
  source 'foo.upcase'

  singleton_mutations
  mutation 'foo.downcase'
  mutation 'foo'
  mutation 'self.upcase'
end

Mutant::Meta::Example.add :send do
  source 'foo.downcase'

  singleton_mutations
  mutation 'foo.upcase'
  mutation 'foo'
  mutation 'self.downcase'
end

# floor <-> ceil orthogonal swap mutations
Mutant::Meta::Example.add :send do
  source 'foo.floor'

  singleton_mutations
  mutation 'foo.ceil'
  mutation 'foo'
  mutation 'self.floor'
end

Mutant::Meta::Example.add :send do
  source 'foo.ceil'

  singleton_mutations
  mutation 'foo.floor'
  mutation 'foo'
  mutation 'self.ceil'
end

# transform_keys <-> transform_values orthogonal swap mutations
Mutant::Meta::Example.add :send do
  source 'foo.transform_keys(&:bar)'

  singleton_mutations
  mutation 'foo.transform_values(&:bar)'
  mutation 'foo.transform_keys(&:bar__mutant__)'
  mutation 'foo.transform_keys(&nil)'
  mutation 'foo.transform_keys'
  mutation 'foo'
  mutation 'self.transform_keys(&:bar)'
end

Mutant::Meta::Example.add :send do
  source 'foo.transform_values(&:bar)'

  singleton_mutations
  mutation 'foo.transform_keys(&:bar)'
  mutation 'foo.transform_values(&:bar__mutant__)'
  mutation 'foo.transform_values(&nil)'
  mutation 'foo.transform_values'
  mutation 'foo'
  mutation 'self.transform_values(&:bar)'
end

# strip -> lstrip/rstrip semantic reduction mutations
Mutant::Meta::Example.add :send do
  source 'foo.strip'

  singleton_mutations
  mutation 'foo.lstrip'
  mutation 'foo.rstrip'
  mutation 'foo'
  mutation 'self.strip'
end

# to_f -> to_i semantic reduction mutation (loses fractional precision)
Mutant::Meta::Example.add :send do
  source 'foo.to_f'

  singleton_mutations
  mutation 'foo.to_i'
  mutation 'foo'
  mutation 'self.to_f'
end

# filter_map -> map semantic reduction mutation (removes nil-filtering)
Mutant::Meta::Example.add :send do
  source 'foo.filter_map(&:bar)'

  singleton_mutations
  mutation 'foo.map(&:bar)'
  mutation 'foo.filter_map(&:bar__mutant__)'
  mutation 'foo.filter_map(&nil)'
  mutation 'foo.filter_map'
  mutation 'foo'
  mutation 'self.filter_map(&:bar)'
end

# delete_if -> reject semantic reduction mutation (in-place to non-mutating)
Mutant::Meta::Example.add :send do
  source 'foo.delete_if(&:bar)'

  singleton_mutations
  mutation 'foo.reject(&:bar)'
  mutation 'foo.delete_if(&:bar__mutant__)'
  mutation 'foo.delete_if(&nil)'
  mutation 'foo.delete_if'
  mutation 'foo'
  mutation 'self.delete_if(&:bar)'
end

# keep_if -> select semantic reduction mutation (in-place to non-mutating)
Mutant::Meta::Example.add :send do
  source 'foo.keep_if(&:bar)'

  singleton_mutations
  mutation 'foo.select(&:bar)'
  mutation 'foo.keep_if(&:bar__mutant__)'
  mutation 'foo.keep_if(&nil)'
  mutation 'foo.keep_if'
  mutation 'foo'
  mutation 'self.keep_if(&:bar)'
end

# collect_concat -> collect semantic reduction mutation (removes flattening)
Mutant::Meta::Example.add :send do
  source 'foo.collect_concat(&:bar)'

  singleton_mutations
  mutation 'foo.collect(&:bar)'
  mutation 'foo.collect_concat(&:bar__mutant__)'
  mutation 'foo.collect_concat(&nil)'
  mutation 'foo.collect_concat'
  mutation 'foo'
  mutation 'self.collect_concat(&:bar)'
end

# chunk -> each semantic reduction mutation (removes chunking logic)
Mutant::Meta::Example.add :send do
  source 'foo.chunk(&:bar)'

  singleton_mutations
  mutation 'foo.each(&:bar)'
  mutation 'foo.chunk(&:bar__mutant__)'
  mutation 'foo.chunk(&nil)'
  mutation 'foo.chunk'
  mutation 'foo'
  mutation 'self.chunk(&:bar)'
end

# chunk_while -> each semantic reduction mutation (removes chunk-while grouping)
Mutant::Meta::Example.add :send do
  source 'foo.chunk_while(&:bar)'

  singleton_mutations
  mutation 'foo.each(&:bar)'
  mutation 'foo.chunk_while(&:bar__mutant__)'
  mutation 'foo.chunk_while(&nil)'
  mutation 'foo.chunk_while'
  mutation 'foo'
  mutation 'self.chunk_while(&:bar)'
end

# slice_after -> each semantic reduction mutation (removes slicing logic)
Mutant::Meta::Example.add :send do
  source 'foo.slice_after(bar)'

  singleton_mutations
  mutation 'foo.each(bar)'
  mutation 'foo.slice_after'
  mutation 'foo.slice_after(nil)'
  mutation 'foo'
  mutation 'bar'
  mutation 'self.slice_after(bar)'
end

# slice_before -> each semantic reduction mutation (removes slicing logic)
Mutant::Meta::Example.add :send do
  source 'foo.slice_before(bar)'

  singleton_mutations
  mutation 'foo.each(bar)'
  mutation 'foo.slice_before'
  mutation 'foo.slice_before(nil)'
  mutation 'foo'
  mutation 'bar'
  mutation 'self.slice_before(bar)'
end

# slice_when -> each semantic reduction mutation (removes slicing logic)
Mutant::Meta::Example.add :send do
  source 'foo.slice_when(&:bar)'

  singleton_mutations
  mutation 'foo.each(&:bar)'
  mutation 'foo.slice_when(&:bar__mutant__)'
  mutation 'foo.slice_when(&nil)'
  mutation 'foo.slice_when'
  mutation 'foo'
  mutation 'self.slice_when(&:bar)'
end

# pop <-> shift orthogonal swap mutations
Mutant::Meta::Example.add :send do
  source 'foo.pop'

  singleton_mutations
  mutation 'foo.shift'
  mutation 'foo'
  mutation 'self.pop'
end

Mutant::Meta::Example.add :send do
  source 'foo.shift'

  singleton_mutations
  mutation 'foo.pop'
  mutation 'foo'
  mutation 'self.shift'
end

# each_key <-> each_value orthogonal swap mutations
Mutant::Meta::Example.add :send do
  source 'foo.each_key'

  singleton_mutations
  mutation 'foo.each_value'
  mutation 'foo'
  mutation 'self.each_key'
end

Mutant::Meta::Example.add :send do
  source 'foo.each_value'

  singleton_mutations
  mutation 'foo.each_key'
  mutation 'foo'
  mutation 'self.each_value'
end

# assoc <-> rassoc orthogonal swap mutations
Mutant::Meta::Example.add :send do
  source 'foo.assoc(bar)'

  singleton_mutations
  mutation 'foo.rassoc(bar)'
  mutation 'foo.assoc'
  mutation 'foo.assoc(nil)'
  mutation 'foo'
  mutation 'bar'
  mutation 'self.assoc(bar)'
end

Mutant::Meta::Example.add :send do
  source 'foo.rassoc(bar)'

  singleton_mutations
  mutation 'foo.assoc(bar)'
  mutation 'foo.rassoc'
  mutation 'foo.rassoc(nil)'
  mutation 'foo'
  mutation 'bar'
  mutation 'self.rassoc(bar)'
end

# succ <-> pred orthogonal swap mutations
Mutant::Meta::Example.add :send do
  source 'foo.succ'

  singleton_mutations
  mutation 'foo.pred'
  mutation 'foo'
  mutation 'self.succ'
end

Mutant::Meta::Example.add :send do
  source 'foo.pred'

  singleton_mutations
  mutation 'foo.succ'
  mutation 'foo'
  mutation 'self.pred'
end

# chars <-> bytes orthogonal swap mutations
Mutant::Meta::Example.add :send do
  source 'foo.chars'

  singleton_mutations
  mutation 'foo.bytes'
  mutation 'foo'
  mutation 'self.chars'
end

Mutant::Meta::Example.add :send do
  source 'foo.bytes'

  singleton_mutations
  mutation 'foo.chars'
  mutation 'foo'
  mutation 'self.bytes'
end

# empty? <-> any? orthogonal swap mutations
Mutant::Meta::Example.add :send do
  source 'foo.empty?'

  singleton_mutations
  mutation 'foo.any?'
  mutation 'foo'
  mutation 'self.empty?'
  mutation 'false'
  mutation 'true'
end

# grep <-> grep_v orthogonal swap mutations
Mutant::Meta::Example.add :send do
  source 'foo.grep(bar)'

  singleton_mutations
  mutation 'foo.grep_v(bar)'
  mutation 'foo.grep'
  mutation 'foo.grep(nil)'
  mutation 'foo'
  mutation 'bar'
  mutation 'self.grep(bar)'
end

Mutant::Meta::Example.add :send do
  source 'foo.grep_v(bar)'

  singleton_mutations
  mutation 'foo.grep(bar)'
  mutation 'foo.grep_v'
  mutation 'foo.grep_v(nil)'
  mutation 'foo'
  mutation 'bar'
  mutation 'self.grep_v(bar)'
end

Mutant::Meta::Example.add :send do
  source 'foo(self.bar => baz)'

  singleton_mutations
  mutation 'foo'
  mutation 'foo(bar => baz)'
  mutation 'foo(self.bar => nil)'
end

Mutant::Meta::Example.add :send do
  source 'foo(nil => bar)'

  singleton_mutations
  mutation 'foo'
  mutation 'foo(nil => nil)'
end

Mutant::Meta::Example.add :send do
  source 'foo(**self.bar)'

  singleton_mutations
  mutation 'foo'
  mutation 'foo(**nil)'
  mutation 'foo(**bar)'
  mutation 'foo(**self)'
  mutation 'foo(self.bar)'
end

Mutant::Meta::Example.add :send do
  source 'foo(**(bar || baz))'

  singleton_mutations
  mutation 'foo'
  mutation 'foo(**(nil))'
  mutation 'foo(**(bar))'
  mutation 'foo(**(baz))'
  mutation 'foo(**(bar && baz))'
  mutation 'foo(**(unless bar; baz; end))'
  mutation 'foo(**(nil || baz))'
  mutation 'foo(**(bar || nil))'
  mutation 'foo(bar || baz)'
end

Mutant::Meta::Example.add :send do
  source 'foo(a, **bar)'

  singleton_mutations
  mutation 'foo'
  mutation 'foo(a)'
  mutation 'foo(**bar)'
  mutation 'foo(nil, **bar)'
  mutation 'foo(a, **nil)'
  mutation 'foo(a, bar)'
end

Mutant::Meta::Example.add :send do
  source 'foo(**bar, **baz)'

  singleton_mutations
  mutation 'foo'
  mutation 'foo(**bar)'
  mutation 'foo(**baz)'
  mutation 'foo(**nil, **baz)'
  mutation 'foo(**bar, **nil)'
end

Mutant::Meta::Example.add :send do
  source 'Date.parse(foo)'

  singleton_mutations
  mutation 'Date.jd(foo)'
  mutation 'Date.civil(foo)'
  mutation 'Date.strptime(foo)'
  mutation 'Date.iso8601(foo)'
  mutation 'Date.rfc3339(foo)'
  mutation 'Date.xmlschema(foo)'
  mutation 'Date.rfc2822(foo)'
  mutation 'Date.rfc822(foo)'
  mutation 'Date.httpdate(foo)'
  mutation 'Date.jisx0301(foo)'
  mutation 'Date.parse'
  mutation 'Date.parse(nil)'
  mutation 'self.parse(foo)'
  mutation 'Date'
  mutation 'foo'
end

Mutant::Meta::Example.add :send do
  source 'Integer(foo)'

  singleton_mutations
  mutation 'Integer()'
  mutation 'foo'
  mutation 'Integer(nil)'
  mutation 'Integer(foo, 8)'
  mutation 'Integer(foo, 10)'
  mutation 'Integer(foo, 16)'
end

Mutant::Meta::Example.add :send do
  source 'Integer(foo, exception: bar)'

  singleton_mutations
  mutation 'Integer()'
  mutation 'Integer(foo)'
  mutation 'Integer(exception: bar)'
  mutation 'Integer(nil, exception: bar)'
  mutation 'Integer(foo, exception: nil)'
  mutation 'Integer(foo, exception__mutant__: bar)'
  mutation 'Integer(foo, 8, exception: bar)'
  mutation 'Integer(foo, 10, exception: bar)'
  mutation 'Integer(foo, 16, exception: bar)'
end

Mutant::Meta::Example.add :send do
  source 'Integer(foo, 10)'

  singleton_mutations
  mutation 'Integer()'
  mutation 'Integer(10)'
  mutation 'Integer(nil, 10)'
  mutation 'Integer(foo, 1)'
  mutation 'Integer(foo, 9)'
  mutation 'Integer(foo, 11)'
  mutation 'Integer(foo, 167)'
end

Mutant::Meta::Example.add :send do
  source 'Integer(foo, bar)'

  singleton_mutations
  mutation 'Integer()'
  mutation 'Integer(foo)'
  mutation 'Integer(bar)'
  mutation 'Integer(nil, bar)'
  mutation 'Integer(foo, nil)'
end

Mutant::Meta::Example.add :send do
  source 'foo.Integer(bar)'

  singleton_mutations
  mutation 'foo'
  mutation 'foo.Integer'
  mutation 'self.Integer(bar)'
  mutation 'foo.Integer(nil)'
  mutation 'bar'
end

Mutant::Meta::Example.add :send do
  source 'Integer(*foo)'

  singleton_mutations
  mutation 'Integer()'
  mutation 'Integer(nil)'
  mutation 'Integer(foo)'
  mutation 'Integer(*nil)'
end

Mutant::Meta::Example.add :send do
  source 'foo.one?'

  singleton_mutations
  mutation 'foo'
  mutation 'self.one?'
  mutation 'true'
  mutation 'false'
  mutation 'foo.length.equal?(1)'
end

Mutant::Meta::Example.add :send do
  source 'foo.one?(bar)'

  singleton_mutations
  mutation 'foo'
  mutation 'self.one?(bar)'
  mutation 'foo.one?'
  mutation 'foo.one?(nil)'
  mutation 'bar'
  mutation 'true'
  mutation 'false'
end

Mutant::Meta::Example.add :block do
  source 'foo.one? { bar }'

  singleton_mutations
  mutation 'foo'
  mutation 'foo.one?'
  mutation 'self.one? { bar }'
  mutation 'foo { bar }'
  mutation 'foo.one? {}'
  mutation 'foo.one? { nil }'
  mutation 'foo.one? { raise }'
  mutation 'bar'
  mutation 'foo.one?.bar'
end

%w[tr tr_s].each do |selector|
  Mutant::Meta::Example.add :send do
    source "foo.#{selector}('a', '')"

    singleton_mutations
    mutation 'foo'
    mutation "foo.#{selector}"
    mutation "foo.#{selector}('a')"
    mutation "foo.#{selector}('')"
    mutation "foo.#{selector}('', '')"
    mutation "foo.#{selector}(nil, '')"
    mutation "foo.#{selector}('a', nil)"
    mutation "self.#{selector}('a', '')"
    mutation "foo.delete('a')"
  end
end

{ 'tr!' => 'tr', 'tr_s!' => 'tr_s' }.each do |selector, replacement|
  Mutant::Meta::Example.add :send do
    source "foo.#{selector}('a', '')"

    singleton_mutations
    mutation 'foo'
    mutation "foo.#{selector}"
    mutation "foo.#{replacement}('a', '')"
    mutation "foo.#{selector}('a')"
    mutation "foo.#{selector}('')"
    mutation "foo.#{selector}('', '')"
    mutation "foo.#{selector}(nil, '')"
    mutation "foo.#{selector}('a', nil)"
    mutation "self.#{selector}('a', '')"
    mutation "foo.delete!('a')"
  end
end

Mutant::Meta::Example.add :send do
  source 'Integer()'

  singleton_mutations
end

Mutant::Meta::Example.add :send do
  source 'Integer(5)'

  singleton_mutations
  mutation 'Integer(5, 8)'
  mutation 'Integer(5, 10)'
  mutation 'Integer(5, 16)'
  mutation '5'
  mutation 'Integer()'
  mutation 'Integer(nil)'
  mutation 'Integer(0)'
  mutation 'Integer(1)'
  mutation 'Integer(6)'
  mutation 'Integer(4)'
  mutation 'Integer(167)'
end

Mutant::Meta::Example.add :send do
  source 'Kernel.Integer(foo)'

  singleton_mutations
  mutation 'Kernel'
  mutation 'Kernel.Integer(foo, 8)'
  mutation 'Kernel.Integer(foo, 10)'
  mutation 'Kernel.Integer(foo, 16)'
  mutation 'foo'
  mutation 'self.Integer(foo)'
  mutation 'Kernel.Integer'
  mutation 'Kernel.Integer(nil)'
end

Mutant::Meta::Example.add :send do
  source 'Integer(foo, 10, exception: bar)'

  singleton_mutations
  mutation 'Integer()'
  mutation 'Integer(nil, 10, exception: bar)'
  mutation 'Integer(10, exception: bar)'
  mutation 'Integer(foo, 1, exception: bar)'
  mutation 'Integer(foo, 11, exception: bar)'
  mutation 'Integer(foo, 9, exception: bar)'
  mutation 'Integer(foo, 167, exception: bar)'
  mutation 'Integer(foo, 10, exception__mutant__: bar)'
  mutation 'Integer(foo, 10, exception: nil)'
  mutation 'Integer(foo, 10)'
end

Mutant::Meta::Example.add :send do
  source "foo.tr('a', 'b')"

  singleton_mutations
  mutation 'foo'
  mutation "self.tr('a', 'b')"
  mutation 'foo.tr'
  mutation "foo.tr(nil, 'b')"
  mutation "foo.tr('', 'b')"
  mutation "foo.tr('b')"
  mutation "foo.tr('a', nil)"
  mutation "foo.tr('a', '')"
  mutation "foo.tr('a')"
end

Mutant::Meta::Example.add :send do
  source "foo.bar('a', '')"

  singleton_mutations
  mutation 'foo'
  mutation "self.bar('a', '')"
  mutation 'foo.bar'
  mutation "foo.bar(nil, '')"
  mutation "foo.bar('', '')"
  mutation "foo.bar('')"
  mutation "foo.bar('a', nil)"
  mutation "foo.bar('a')"
end

Mutant::Meta::Example.add :send do
  source 'foo.one?.bar'

  singleton_mutations
  mutation 'foo.one?'
  mutation 'self.bar'
  mutation 'foo.bar'
  mutation 'foo.length.equal?(1).bar'
  mutation 'true.bar'
  mutation 'false.bar'
  mutation 'self.one?.bar'
end

Mutant::Meta::Example.add :def do
  source 'def foo(bar); baz(**bar); end'

  mutation 'def foo(bar); raise; end'
  mutation 'def foo(bar); super; end'
  mutation 'def foo(bar); end'
  mutation 'def foo(bar); nil; end'
  mutation 'def foo(bar); baz; end'
  mutation 'def foo(bar); baz(**nil); end'
  mutation 'def foo(bar); baz(bar); end'
end

Mutant::Meta::Example.add :send do
  source 'foo(**(bar; baz))'

  singleton_mutations
  mutation 'foo'
  mutation 'foo(**(nil; baz))'
  mutation 'foo(**baz)'
  mutation 'foo(**(bar; nil))'
  mutation 'foo(**bar)'
end

Mutant::Meta::Example.add :send do
  source 'foo(**())'

  singleton_mutations
  mutation 'foo'
end
