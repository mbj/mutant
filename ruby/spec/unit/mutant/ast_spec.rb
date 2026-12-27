# frozen_string_literal: true

RSpec.describe Mutant::AST do
  let(:object) { described_class.new(comment_associations: [], node:) }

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

  describe '#signed_line' do
    def apply(line)
      Mutant::Parser
        .new
        .call(instance_double(Pathname, expand_path: 'path', read: source))
        .signed_line(line)
    end

    context 'on several statements' do
      let(:source) do
        <<~'RUBY'
          sig { void }
          # comment
          def foo; end

          sig do
            void
          end
          private def bar; end
          foo { void }
          baz
          sig { void }
        RUBY
      end

      it 'returns the line of the statement after a signature' do
        expect([1, 5].map(&method(:apply))).to eql([3, 8])
      end

      it 'returns the line itself for any other line' do
        lines = [2, 3, 4, 6, 8, 9, 10, 12]

        expect(lines.map(&method(:apply))).to eql(lines)
      end

      it 'returns the line itself for a signature without a statement after it' do
        expect(apply(11)).to be(11)
      end
    end

    context 'on several signatures on the same line' do
      let(:source) { "sig { void }; sig { void }\ndef foo; end\n" }

      it 'returns the line of the statement after the first one' do
        expect(apply(1)).to be(1)
      end
    end

    context 'on a signature in a class' do
      let(:source) do
        <<~'RUBY'
          foo
          class Bar
            sig { void }
            def baz; end
          end
        RUBY
      end

      it 'returns the line of the statement after the signature' do
        expect(apply(3)).to be(4)
      end
    end

    context 'on a signature that is the only statement' do
      let(:source) { "\nsig { void }\n" }

      it 'returns the line itself' do
        expect(apply(2)).to be(2)
      end
    end

    context 'on a signature that is an argument' do
      let(:source) { "\nfoo(sig { void },\n  bar)\n" }

      it 'returns the line itself' do
        expect(apply(2)).to be(2)
      end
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
