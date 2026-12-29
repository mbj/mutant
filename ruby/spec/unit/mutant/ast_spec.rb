# frozen_string_literal: true

RSpec.describe Mutant::AST do
  let(:object) { described_class.new(comment_associations: [], node:) }

  describe '#enclosing_lines' do
    let(:source) do
      <<~'RUBY'
        foo

        class Foo
          bar do
            def baz
              foo(
                1
              )
            end
          end

          def self.qux; end
        end

        module Bar
          foo { 1 }
        end
      RUBY
    end

    {
      1   => [],
      2.5 => [],
      3   => [3..13],
      4   => [4..10, 3..13],
      5   => [5..9, 4..10, 3..13],
      7   => [5..9, 4..10, 3..13],
      9.5 => [4..10, 3..13],
      11  => [3..13],
      12  => [12..12, 3..13],
      16  => [16..16, 15..17]
    }.each do |line, expected|
      it "returns the lines of the definitions and blocks around line #{line}, innermost first" do
        ast = Mutant::Parser.parse(source).from_right

        expect(ast.enclosing_lines(line)).to eql(expected)
      end
    end
  end

  describe '#on_line' do
    def apply(line)
      object.on_line(line)
    end

    let(:node) do
      Unparser.parse(<<~RUBY)

        def foo
          begin
            1; 2
          end
        end
      RUBY
    end

    context 'unpopulated line' do
      it 'returns empty view' do
        expect(apply(1)).to eql([])
      end
    end

    context 'line populated with one node' do
      it 'returns expected view' do
        expect(apply(2)).to eql(
          [
            described_class::View.new(node:, stack: [])
          ]
        )
      end
    end

    context 'line populated with more than one' do
      it 'returns expected view' do
        expect(apply(4)).to eql(
          [
            described_class::View.new(node: s(:int, 1), stack: [node, node.children.fetch(2)]),
            described_class::View.new(node: s(:int, 2), stack: [node, node.children.fetch(2)])
          ]
        )
      end
    end
  end

  describe '#method_lines' do
    def apply(line)
      ast.method_lines(line)
    end

    let(:ast) do
      Mutant::Parser.new.call(instance_double(Pathname, expand_path: 'path', read: <<~'RUBY'))
        foo
        class Bar
          sig { void }
          # comment
          def a; end

          sig do
            void
          end
          private memoize(
            def self.b
              baz
            end
          )

          attr_reader(
            :c
          )
          included do
            def d; end
          end
          foo(def e; end, def f; end)
          sig { void }
        end
      RUBY
    end

    it 'returns the lines of methods for the lines their comments can precede' do
      expect([3, 5, 7, 10, 11, 20].to_h { |line| [line, apply(line)] }).to eql(
        3  => [5],
        5  => [5],
        7  => [11],
        10 => [11],
        11 => [11],
        20 => [20]
      )
    end

    it 'returns the lines of all methods that are arguments of the same macro' do
      expect(apply(22)).to eql([22, 22])
    end

    it 'returns the line itself for any other line' do
      lines = [1, 2, 4, 6, 8, 12, 16, 17, 19, 23, 99]

      expect(lines.map(&method(:apply))).to eql(lines.map { |line| [line] })
    end

    it 'does not build the lines again' do
      expect(apply(3)).to be(apply(3))
    end
  end

  describe '#endless_method_end' do
    {
      "class A; def a = 1\nend\n"                    => 1.5,
      "def a = 1\n"                                  => 1.5,
      "def self.a = b\n  .c\n"                       => 2.5,
      "def a = b(<<~X, <<~Y).c\n x\nX\n y\nY\n"      => 5.5,
      "def a = [\n  <<~X\n    x\n  X\n].b\n\n"       => 5.5,
      "private def a = (); def b = c(\n  <<~X\nX\n)" => 4.5,
      "def a\nend\n"                                 => nil,
      "a\n"                                          => nil
    }.each do |source, expected|
      it "returns #{expected.inspect} for #{source.inspect}" do
        expect(Mutant::Parser.parse(source).from_right.endless_method_end(1)).to eql(expected)
      end
    end
  end

  describe '#same_methods?' do
    def parse(source)
      Mutant::Parser.parse(source).from_right
    end

    def apply(old, new, line: new.lines.index { |text| text.include?('def ') }.succ)
      parse(new).same_methods?(parse(old), line)
    end

    {
      'the same source'                   => ["def a = 1\n", "def a = 1\n"],
      'other whitespace and comments'     => ["def a\n  b(1,2) # x\nend\n", "def a\n\n  # y\n  b(1, 2)\nend\n"],
      'another literal of the same value' => ["def a = 'b'\n", "def a = \"b\"\n"],
      'another place in the file'         => ["def a = 1\ndef b = 2\n", "def b = 2\ndef a = 1\n"],
      'the same class'                    => ["class A\n  def b = 1\nend\n", "\nclass A < B\n  def b = 1\nend\n"],
      'the same singleton class'          => ["class << self\n  def b = 1\nend\n", "class << self\n  def b =  1\nend"],
      'the same receiver'                 => ["def self.a = 1\n", "def self.a() = 1\n"],
      'another macro on lines of its own' => ["foo(\n  def a = 1\n)\n", "bar(\n  def a = 1\n)\n"],
      'another macro ending below it'     => ["foo(def a = 1\n)\n", "bar(def a = 1\n)\n"],
      'another macro starting above it'   => ["foo(\n  def a = 1)\n", "bar(\n  def a = 1)\n"],
      'the same macro'                    => ["private def a = 1\n", "private  def a = 1\n"],
      'the same macros'                   => ["foo bar def a = 1\n", "foo(bar(def a = 1))\n"],
      'the same directive'                => ["# mutant:disable\ndef a = 1\n", "# mutant:disable - b\ndef a = 1\n"],
      'the same redefinition'             => ["def a = 1\ndef a = 2\n", "def a =  1\ndef a = 2\n"],
      'a moved singleton method'          => ["def self.a = 1\ndef self.b = 2\n", "def self.b = 2\ndef self.a = 1\n"]
    }.each do |name, (old, new)|
      it "returns true for #{name}" do
        expect(apply(old, new)).to be(true)
      end
    end

    {
      'another body'                    => ["def a = 1\n", "def a = 2\n"],
      'another number type'             => ["def a = 1\n", "def a = 1.0\n"],
      'another name'                    => ["def b = 1\n", "def a = 1\n"],
      'another parameter'               => ["def a(b) = 1\n", "def a(c) = 1\n"],
      'another class'                   => ["class A\n  def b = 1\nend\n", "class C\n  def b = 1\nend\n"],
      'a module instead of a class'     => ["class A\n  def b = 1\nend\n", "module A\n  def b = 1\nend\n"],
      'another outer module'            => %w[A D].map { |name| "module #{name}\nclass B\ndef c = 1\nend\nend\n" },
      'another singleton class'         => ["class << a\n  def b = 1\nend\n", "class << c\n  def b = 1\nend\n"],
      'a singleton method'              => ["def a = 1\n", "def self.a = 1\n"],
      'another macro'                   => ["private def a = 1\n", "public def a = 1\n"],
      'another outer macro'             => ["foo baz def a = 1\n", "bar baz def a = 1\n"],
      'a removed macro'                 => ["private def a = 1\n", "def a = 1\n"],
      'another condition'               => ["def a = 1 if b\n", "def a = 1 if c\n"],
      'a removed directive'             => ["# mutant:disable\ndef a = 1\n", "# foo\ndef a = 1\n"],
      'another order of redefinitions'  => ["def a = 1\ndef a = 2\n", "def a = 2\ndef a = 1\n"],
      'an added redefinition'           => ["def a = 1\n", "def a = 1\ndef a = 1\n"],
      'another method on the same line' => ["def a = 1; def b = 1\n", "def a = 1; def b = 2\n"],
      'another method on a shared line' => ["def a = 1; def b = 1\nc\n", "def a = 1; def b = 2\nc\n"],
      'a reordered overload'            => ["def a(b) = 1\ndef a = 2\n", "def a = 2\ndef a(b) = 1\n"],
      'another macro on a long method'  => ["foo def a\n  1\nend\n", "bar def a\n  1\nend\n"]
    }.each do |name, (old, new)|
      it "returns false for #{name}" do
        expect(apply(old, new)).to be(false)
      end
    end

    it 'returns false for a line without a method' do
      expect(apply("a\ndef b = 1\n", "a\ndef b = 1\n", line: 1)).to be(false)
    end
  end

  describe '#comments' do
    def apply
      ast  = Mutant::Parser.new.call(instance_double(Pathname, expand_path: 'path', read: source))
      line = source.lines.index { |text| text.include?('def ') }.succ
      view = ast.on_line(line).reverse.detect { |view| %i[def defs].include?(view.node.type) }

      ast.comments(view).map(&:text)
    end

    {
      'a plain method'                 => <<~'RUBY',
        # expected
        def foo; end
      RUBY
      'a singleton method'             => <<~'RUBY',
        # expected
        private_class_method def self.foo; end
      RUBY
      'a macro'                        => <<~'RUBY',
        # expected
        private def foo; end
      RUBY
      'a macro with a receiver'        => <<~'RUBY',
        # expected
        Foo.memoize def foo; end
      RUBY
      'nested macros'                  => <<~'RUBY',
        # expected
        private memoize def foo; end
      RUBY
      'a signature'                    => <<~'RUBY',
        # expected
        sig { void }
        def foo; end
      RUBY
      'a signature with arguments'     => <<~'RUBY',
        # expected
        sig(:final) { void }
        def foo; end
      RUBY
      'a signature with a receiver'    => <<~'RUBY',
        # expected
        T::Sig::WithoutRuntime.sig { void }
        def foo; end
      RUBY
      'a signature and a macro'        => <<~'RUBY',
        # expected
        sig { void }
        private def foo; end
      RUBY
      'a signature and nested macros'  => <<~'RUBY',
        # expected
        sig { void }
        private memoize def foo; end
      RUBY
      'a signature after an equal one' => <<~'RUBY'
        # other
        sig { void }
        attr_reader :bar

        # expected
        sig { void }
        def foo; end
      RUBY
    }.each do |name, source|
      context "before #{name}" do
        let(:source) { source }

        it 'returns the comments' do
          expect(apply).to eql(['# expected'])
        end
      end
    end

    context 'before both a signature and its method' do
      let(:source) do
        <<~'RUBY'
          # signature
          sig { void }
          # method
          def foo; end
        RUBY
      end

      it 'returns the comments of both' do
        expect(apply).to match_array(['# method', '# signature'])
      end
    end

    {
      'without comments'                          => <<~'RUBY',
        def foo; end
      RUBY
      'before a macro call that does not wrap it' => <<~'RUBY',
        # other
        attr_reader :bar
        def foo; end
      RUBY
      'before a block that is not a signature'    => <<~'RUBY',
        # other
        included { void }
        def foo; end
      RUBY
      'before a block of a super call'            => <<~'RUBY',
        # other
        super { void }
        def foo; end
      RUBY
      'before a block that defines it'            => <<~'RUBY',
        # other
        included do
          def foo; end
        end
      RUBY
      'before a class with only a method'         => <<~'RUBY',
        # other
        class Foo
          def foo; end
        end
      RUBY
      'before a signature of another method'      => <<~'RUBY'
        # other
        sig { void }
        attr_reader :bar
        def foo; end
      RUBY
    }.each do |name, source|
      context name do
        let(:source) { source }

        it 'returns no comments' do
          expect(apply).to eql([])
        end
      end
    end
  end
end
