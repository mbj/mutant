# frozen_string_literal: true

RSpec.describe Mutant::TouchedTests do
  let(:changes) { {}                                                             }
  let(:diffs)   { [diff]                                                         }
  let(:file)    { directory.join('foo_spec.rb')                                  }
  let(:world)   { instance_double(Mutant::World, pathname: Pathname)             }

  let(:diff) do
    instance_double(Mutant::Repository::Diff).tap do |diff|
      allow(diff).to receive(:changed_code_lines) { |path| changes.fetch(path, []) }
    end
  end

  let(:object) do
    described_class.new(diffs:, tests:, world:)
  end

  let(:tests) { [test_a, test_b, test_c, test_shared, test_other] }

  let(:test_a)      { mk_test('a', "#{file}[1:1:1]", "#{file}:6", file.to_s)                    }
  let(:test_b)      { mk_test('b', "#{file}:10[B#test_b]", "#{file}:10", file.to_s)             }
  let(:test_c)      { mk_test('c', "#{file}[1:2:1]", "#{file}:17", file.to_s)                   }
  let(:test_shared) { mk_test('shared', "#{file}[1:3:1]", "#{directory}/shared.rb:1", file.to_s) }
  let(:test_other)  { mk_test('other', "#{directory}/other_spec.rb:6", 'Other#test_other') }

  attr_reader :directory

  around do |example|
    Dir.mktmpdir do |path|
      @directory = Pathname.new(path)
      example.run
    end
  end

  before do
    file.write(<<~'RUBY')
      require 'foo'
      RSpec.describe Foo do
        let(:foo) { 1 }

        describe 'a' do
          it 'a' do
            foo
          end
          # comment
          it('b') { foo }

          let(:bar) { 2 }
        end

        describe 'c' do
          def helper = 1
          it 'c' do
            helper
          end
        end
      end
    RUBY
  end

  def mk_test(id, *locations, group_locations: [])
    Mutant::Test.new(expressions: [], group_locations:, id:, locations:)
  end

  describe '#call' do
    def apply(*lines)
      changes[file] = lines

      object.call
    end

    it 'returns no tests without changes' do
      expect(apply).to eql([])
    end

    it 'returns the test with a changed line' do
      expect(apply(7)).to eql([test_a, test_shared])
    end

    it 'returns the test with a removed line' do
      expect(apply(6.5)).to eql([test_a, test_shared])
    end

    it 'returns a test on a single line' do
      expect(apply(10)).to eql([test_b, test_shared])
    end

    context 'when a group runs a test that is defined elsewhere' do
      let(:tests) { [test_a, test_c, test_shared] }

      let(:test_shared) do
        mk_test('shared', "#{directory}/shared.rb:1", file.to_s, group_locations: ["#{file}:15", "#{file}:2"])
      end

      it 'returns the test when the setup of the group changed' do
        expect(apply(16)).to eql([test_c, test_shared])
      end

      it 'returns the test when the setup of an outer group changed' do
        expect(apply(3)).to eql([test_a, test_c, test_shared])
      end

      it 'does not return the test when another group changed' do
        expect(apply(12)).to eql([test_a])
      end

      it 'does not return the test when another test changed' do
        expect(apply(18)).to eql([test_c])
      end
    end

    context 'when the name of a test contains a newline' do
      let(:tests) { [mk_test('b', "#{file}:10[B#test\nb]"), mk_test('c', "C#test\nc")] }

      it 'reads its location' do
        expect(apply(10)).to eql(tests.take(1))
      end
    end

    context 'when the locale does not support the characters of a file' do
      before do
        file.write(file.read.sub('# comment', "é = 'é'"))
        allow(Encoding).to receive_messages(default_external: Encoding::US_ASCII)
      end

      it 'still finds the group of the change' do
        expect(apply(17)).to eql([test_c, test_shared])
      end
    end

    context 'with a leading zero in the line of a test' do
      let(:tests) { [mk_test('b', "#{file}:08")] }

      it 'reads the line as a decimal number' do
        expect(apply(8)).to eql(tests)
      end
    end

    it 'returns every test with a changed line' do
      expect(apply(7, 18)).to eql([test_a, test_c, test_shared])
    end

    it 'returns the tests of the group with a changed setup' do
      expect(apply(12)).to eql([test_a, test_b, test_shared])
    end

    it 'returns the tests of the group with a changed helper method' do
      expect(apply(16)).to eql([test_c, test_shared])
    end

    it 'returns the tests of the group with a removed test' do
      expect(apply(8.5)).to eql([test_a, test_b, test_shared])
    end

    it 'returns the tests of all nested groups' do
      expect(apply(3)).to eql([test_a, test_b, test_c, test_shared])
    end

    it 'returns all tests of the file when the change is outside of any group' do
      expect(apply(1)).to eql([test_a, test_b, test_c, test_shared])
    end

    it 'asks for the changes of a file once' do
      apply(7)

      expect(diff).to have_received(:changed_code_lines).with(file).once
    end

    context 'with locations relative to the working directory' do
      let(:tests) { [mk_test('a', './foo_spec.rb:6', './foo_spec.rb')] }

      it 'returns the test with a changed line' do
        changes[file.realpath] = [7]

        Dir.chdir(directory) { expect(object.call).to eql(tests) }
      end
    end

    it 'returns all tests of a file mutant cannot parse' do
      file.write("foo\n(\n")

      expect(apply(1)).to eql([test_a, test_b, test_c, test_shared])
    end

    context 'with several diffs' do
      let(:diffs) { [diff, other_diff] }

      let(:other_diff) do
        instance_double(Mutant::Repository::Diff).tap do |other|
          allow(other).to receive(:changed_code_lines) { |path| path.eql?(file) ? [17] : [] }
        end
      end

      it 'returns the tests changed in any of them' do
        expect(apply(7)).to eql([test_a, test_c, test_shared])
      end
    end
  end
end
