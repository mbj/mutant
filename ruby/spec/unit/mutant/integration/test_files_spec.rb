# frozen_string_literal: true

RSpec.describe Mutant::Integration::TestFiles do
  let(:kernel) { class_double(Kernel, require: true)                             }
  let(:world)  { instance_double(Mutant::World, kernel:, pathname: Pathname)     }

  let(:object) do
    described_class.new(arguments:, default_pattern: './test/**/{test_*,*_test}.rb', world:)
  end

  let(:files) do
    %w[
      checks/deep/test_c.rb
      checks/helper.rb
      checks/vendor/gem/d_test.rb
      test/a_test.rb
      test/test_b.rb
      test/vendor/gem/e_test.rb
    ]
  end

  let(:required) { [] }

  around do |example|
    Dir.mktmpdir do |directory|
      Dir.chdir(directory) { example.run }
    end
  end

  before do
    files.each do |file|
      path = Pathname.new(file)
      path.dirname.mkpath
      path.write('')
    end

    allow(kernel).to receive(:require) { |path| required << path }
  end

  describe '#load' do
    def apply = object.load

    def absolute(*paths) = paths.map { |path| File.join(Dir.pwd, path) }

    context 'without arguments' do
      let(:arguments) { [] }

      it 'requires the files of the default pattern, except vendored ones' do
        apply

        expect(required).to eql(absolute('test/a_test.rb', 'test/test_b.rb'))
      end

      context 'when there are no test files' do
        let(:files) { [] }

        it 'requires nothing' do
          apply

          expect(required).to eql([])
        end
      end
    end

    context 'with a directory' do
      let(:arguments) { %w[checks] }

      it 'requires the test files below it, except vendored ones' do
        apply

        expect(required).to eql(absolute('checks/deep/test_c.rb'))
      end
    end

    context 'with a file, and a pattern' do
      let(:arguments) { %w[checks/helper.rb test/*_test.rb] }

      it 'requires all of them' do
        apply

        expect(required).to eql(absolute('checks/helper.rb', 'test/a_test.rb'))
      end
    end

    context 'with a vendored file' do
      let(:arguments) { %w[checks/vendor/gem/d_test.rb] }

      it 'requires it' do
        apply

        expect(required).to eql(absolute('checks/vendor/gem/d_test.rb'))
      end
    end

    context 'with a pattern that matches directories' do
      let(:arguments) { %w[check*] }

      it 'requires the test files below them' do
        apply

        expect(required).to eql(absolute('checks/deep/test_c.rb'))
      end
    end

    context 'with an argument that matches no files' do
      let(:arguments) { %w[test missing] }

      it 'raises an error before it requires any files' do
        expect { apply }.to raise_error(
          described_class::Error,
          'No test files found for the integration argument: missing'
        )

        expect(required).to eql([])
      end
    end
  end
end
