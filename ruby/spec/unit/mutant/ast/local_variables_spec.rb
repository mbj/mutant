# frozen_string_literal: true

RSpec.describe Mutant::AST::LocalVariables do
  # Names of the local variables visible at each call of a method named `here`
  def visible(source)
    root    = Unparser.parse(source)
    object  = described_class.new(root)
    markers = []

    visit = lambda do |node|
      markers << node if node.eql?(s(:send, nil, :here))
      node.children.grep(Parser::AST::Node).each(&visit)
    end
    visit.call(root)

    markers.map { |marker| %i[a b c d].select { |name| object.include?(marker, name) } }
  end

  {
    'nothing before the assignment'      => ['here; a = 1',                             [[]]],
    'the assigned variable after it'     => ['a = 1; here',                             [%i[a]]],
    'a variable that is assigned twice'  => ['a = 1; a = 2; here',                      [%i[a]]],
    'nothing in its own value'           => ['a = here; here',                          [[], %i[a]]],
    'nothing in the value of `||=`'      => ['a ||= here; here',                        [[], %i[a]]],
    'nothing in the value of `&&=`'      => ['a &&= here; here',                        [[], %i[a]]],
    'nothing in the value of `+=`'       => ['a += here; here',                         [[], %i[a]]],
    'nothing in the values of a masgn'   => ['a, (b, *c) = here; here',                 [[], %i[a b c]]],
    'assignments in arguments'           => ['foo(a = 1, here); here',                  [%i[a], %i[a]]],
    'assignments in conditions'          => ['if a = 1; here; else; here; end; here',   [%i[a], %i[a], %i[a]]],
    'assignments in branches'            => ['if foo; a = 1; else; here; end; here',    [%i[a], %i[a]]],
    'the body of a loop before its test' => ['begin; here; end while a = 1',            [[]]],
    'the test of a loop after its body'  => ['begin; a = 1; end until here',            [%i[a]]],
    'the exception of a rescue'          => ['begin; here; rescue => a; here; end',     [[], %i[a]]],
    'pattern matches'                    => ['case foo; in [a, *b] then here; end',     [%i[a b]]],
    'arguments of a method'              => ['def foo(a, b = here, *c, d:); here; end', [%i[a], %i[a b c d]]],
    'nothing outside of a method'        => ['a = 1; def foo(b); here; end; here',      [%i[b], %i[a]]],
    'nothing outside of a class'         => ['a = 1; class Foo; b = 1; here; end',      [%i[b]]],
    'outer variables in a block'         => ['a = 1; foo { |b| c = 1; here }; here',    [%i[a b c], %i[a]]],
    'destructured block arguments'       => ['foo { |(a, b), c| here }',                [%i[a b c]]],
    'assignments in the call of a block' => ['foo(a = 1) { here }; here',               [%i[a], %i[a]]]
  }.each do |description, (source, expected)|
    it "sees #{description}" do
      expect(visible(source)).to eql(expected)
    end
  end

  describe '#include?' do
    let(:object) { described_class.new(root) }
    let(:root)   { Unparser.parse('a = 1; here') }

    it 'is true for a visible variable' do
      expect(object.include?(root.children.last, :a)).to be(true)
    end

    it 'is false for another name' do
      expect(object.include?(root.children.last, :b)).to be(false)
    end

    it 'is false for nodes that are not part of the tree' do
      expect(object.include?(s(:send, nil, :here), :a)).to be(false)
    end
  end
end
