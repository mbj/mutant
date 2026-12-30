# frozen_string_literal: true

RSpec.describe Mutant::Config do
  describe '#merge' do
    def apply
      original.merge(other)
    end

    def expect_value(value)
      expect(apply).to eql(original.with(key => value))
    end

    let(:original) do
      Mutant::Config::DEFAULT.with(key => original_value)
    end

    let(:other) do
      Mutant::Config::DEFAULT.with(key => other_value)
    end

    shared_examples 'overwrite value' do
      it 'sets value to other value' do
        expect(apply.public_send(key)).to be(other_value)
      end
    end

    shared_examples 'array concat' do
      let(:other_value)    { %w[foo] }
      let(:original_value) { %w[bar] }

      it 'adds other and orignial' do
        expect_value(original_value + other_value)
      end
    end

    shared_examples 'descendant merge' do
      before do
        allow(original_value).to receive_messages(merge: result_value)
      end

      it 'returns descendant result value' do
        expect(apply.public_send(key)).to be(result_value)
      end

      it 'merges descendants' do
        apply

        expect(original_value).to have_received(:merge).with(other_value)
      end
    end

    context 'merging jobs' do
      let(:key)            { :jobs }
      let(:original_value) { 2     }
      let(:other_value)    { 3     }

      include_examples 'maybe value merge'
    end

    context 'merging environment variables' do
      let(:key)            { :environment_variables                         }
      let(:original_value) { { 'KEY_A' => 'VALUE_A', 'KEY_B' => 'VALUE_B' } }
      let(:other_value)    { { 'KEY_A' => 'VALUE_X', 'KEY_C' => 'VALUE_C' } }

      it 'merges with preference for other' do
        expect_value(
          'KEY_A' => 'VALUE_X',
          'KEY_B' => 'VALUE_B',
          'KEY_C' => 'VALUE_C'
        )
      end
    end

    context 'merging usage' do
      let(:key) { :usage }

      context 'when merging into unknown' do
        let(:original_value) { Mutant::Usage::Unknown.new    }
        let(:other_value)    { Mutant::Usage::Commercial.new }

        it 'merges with preference for other' do
          expect_value(other_value)
        end
      end

      context 'when merging into commercial' do
        let(:original_value) { Mutant::Usage::Commercial.new }
        let(:other_value)    { Mutant::Usage::Unknown.new    }

        it 'merges with preference for other' do
          expect_value(original_value)
        end
      end

      context 'when merging into opensource' do
        let(:original_value) { Mutant::Usage::Opensource.new }
        let(:other_value)    { Mutant::Usage::Unknown.new    }

        it 'merges with preference for other' do
          expect_value(original_value)
        end
      end
    end

    context 'merging integration' do
      let(:key) { :integration }

      let(:original_value) do
        instance_double(Mutant::Integration::Config, 'original')
      end

      let(:other_value) do
        instance_double(Mutant::Integration::Config, 'other')
      end

      let(:result_value) do
        instance_double(Mutant::Integration::Config, 'result')
      end

      include_examples 'descendant merge'
    end

    context 'merging expression_parser' do
      let(:key) { :expression_parser }

      let(:original_value) do
        instance_double(Mutant::Expression::Parser, 'config')
      end

      let(:other_value) do
        instance_double(Mutant::Expression::Parser, 'other')
      end

      include_examples 'overwrite value'
    end

    context 'merging isolation' do
      let(:key)            { :isolation                                   }
      let(:original_value) { instance_double(Mutant::Isolation, 'config') }
      let(:other_value)    { instance_double(Mutant::Isolation, 'other')  }

      include_examples 'overwrite value'
    end

    context 'merging reporter' do
      let(:key)            { :isolation                                  }
      let(:original_value) { instance_double(Mutant::Reporter, 'config') }
      let(:other_value)    { instance_double(Mutant::Reporter, 'other')  }

      include_examples 'overwrite value'
    end

    context 'merging mutation config' do
      let(:key)            { :mutation                                            }
      let(:original_value) { Mutant::Mutation::Config::DEFAULT.with(timeout: 1.0) }
      let(:other_value)    { Mutant::Mutation::Config::DEFAULT.with(timeout: 2.0) }
      let(:result_value)   { Mutant::Mutation::Config::DEFAULT.with(timeout: 2.0) }

      include_examples 'descendant merge'
    end

    context 'merging debug worker' do
      let(:key) { :debug_worker }

      [[false, false, false], [true, false, true], [false, true, true]].each do |original, other, expected|
        context "when original is #{original} and other is #{other}" do
          let(:original_value) { original }
          let(:other_value)    { other    }

          it { expect(apply.debug_worker).to be(expected) }
        end
      end
    end

    context 'merging fail fast' do
      let(:key) { :fail_fast }

      [true, false].each do |value|
        context "when original is #{value}" do
          let(:original_value) { value }

          context 'when other value is set' do
            let(:other_value) { !value }

            it 'uses the other value' do
              expect_value(other_value)
            end
          end

          context 'when other value is not set' do
            let(:other_value) { nil }

            it 'keeps the original value' do
              expect_value(original_value)
            end
          end
        end
      end
    end

    context 'merging includes' do
      let(:key) { :includes }

      include_examples 'array concat'
    end

    context 'merging hooks' do
      let(:key) { :hooks }

      include_examples 'array concat'
    end

    context 'merging plugins' do
      let(:key) { :plugins }

      include_examples 'array concat'
    end

    context 'merging requires' do
      let(:key) { :requires }

      include_examples 'array concat'
    end

    context 'merging matcher' do
      let(:key)            { :matcher                                            }
      let(:original_value) { instance_double(Mutant::Matcher::Config, :original) }
      let(:other_value)    { instance_double(Mutant::Matcher::Config, :other)    }
      let(:result_value)   { instance_double(Mutant::Matcher::Config, :result)   }

      include_examples 'descendant merge'
    end

    context 'merging selection' do
      let(:key) { :selection }

      let(:original_value) do
        instance_double(Mutant::Config::Selection, 'config')
      end

      let(:other_value) do
        instance_double(Mutant::Config::Selection, 'other')
      end

      let(:result_value) do
        instance_double(Mutant::Config::Selection, 'result')
      end

      include_examples 'descendant merge'
    end

    context 'merging coverage criteria' do
      let(:key) { :coverage_criteria }

      let(:original_value) do
        instance_double(Mutant::Config::CoverageCriteria, 'config')
      end

      let(:other_value) do
        instance_double(Mutant::Config::CoverageCriteria, 'other')
      end

      let(:result_value) do
        instance_double(Mutant::Config::CoverageCriteria, 'result')
      end

      include_examples 'descendant merge'
    end
  end

  describe '.load' do
    def apply
      described_class.load(cli_config:, path:, world:)
    end

    let(:cli_config)            { Mutant::Config::DEFAULT                }
    let(:environment_variables) { {}                                     }
    let(:nprocessors)           { 12 }
    let(:path)                  { nil }

    let(:world) do
      instance_double(Mutant::World, environment_variables:, pathname:)
    end

    let(:pathname) do
      paths = paths()
      Class.new do
        define_singleton_method(:new, &paths.public_method(:fetch))
      end
    end

    let(:config_mutant_yml) do
      instance_double(Pathname, 'config/mutant.yml', readable?: false)
    end

    let(:dot_mutant_yml) do
      instance_double(Pathname, '.mutant.yml', readable?: false)
    end

    let(:mutant_yml) do
      instance_double(Pathname, 'mutant.yml', readable?: false)
    end

    let(:paths) do
      {
        '.mutant.yml'       => dot_mutant_yml,
        'config/mutant.yml' => config_mutant_yml,
        'mutant.yml'        => mutant_yml
      }
    end

    before do
      allow(Pathname).to receive(:new, &paths.public_method(:fetch))
      allow(Etc).to receive_messages(nprocessors:)
    end

    context 'when no path is readable' do
      it 'returns cli config expanded' do
        expect(apply).to eql(
          Mutant::Either::Right.new(
            cli_config.with(
              jobs:     nprocessors,
              mutation: Mutant::Mutation::Config::DEFAULT
            )
          )
        )
      end

      context 'when debugging the worker' do
        let(:cli_config) { Mutant::Config::DEFAULT.with(debug_worker: true, jobs: 8) }

        it 'leaves the terminal and unlimited time to a single worker' do
          expect(apply).to eql(
            Mutant::Either::Right.new(
              cli_config.with(
                isolation: cli_config.isolation.with(capture_output: false),
                jobs:      1,
                mutation:  Mutant::Mutation::Config::DEFAULT.with(timeout: nil),
                reporter:  cli_config.reporter.with(print_progress: false)
              )
            )
          )
        end
      end

      [0, -1].each do |jobs|
        context "with #{jobs} jobs" do
          let(:cli_config) { Mutant::Config::DEFAULT.with(jobs:) }

          it 'returns an error' do
            expect(apply).to eql(left("The number of jobs has to be at least 1, but is #{jobs}"))
          end
        end
      end

      context 'with MUTANT_JOBS environment variable' do
        context 'with valid integer value' do
          let(:environment_variables) { { 'MUTANT_JOBS' => '4' } }

          it 'uses environment variable value for jobs' do
            expect(apply).to eql(
              Mutant::Either::Right.new(
                cli_config.with(
                  jobs:     4,
                  mutation: Mutant::Mutation::Config::DEFAULT
                )
              )
            )
          end
        end

        context 'with octal-looking value' do
          let(:environment_variables) { { 'MUTANT_JOBS' => '010' } }

          it 'parses as base-10, not octal' do
            expect(apply).to eql(
              Mutant::Either::Right.new(
                cli_config.with(
                  jobs:     10,
                  mutation: Mutant::Mutation::Config::DEFAULT
                )
              )
            )
          end
        end

        context 'with hex-looking value' do
          let(:environment_variables) { { 'MUTANT_JOBS' => '0x10' } }

          it 'rejects hex notation' do
            expect(apply.from_left).to eql(
              'MUTANT_JOBS environment variable has invalid value: "0x10" - invalid value for Integer(): "0x10"'
            )
          end
        end

        context 'with invalid value' do
          let(:environment_variables) { { 'MUTANT_JOBS' => 'invalid' } }

          it 'returns error with expected message' do
            expect(apply.from_left).to eql(
              'MUTANT_JOBS environment variable has invalid value: "invalid" - invalid value for Integer(): "invalid"'
            )
          end
        end

        context 'with empty string value' do
          let(:environment_variables) { { 'MUTANT_JOBS' => '' } }

          it 'returns error with expected message' do
            expect(apply.from_left).to eql(
              'MUTANT_JOBS environment variable has invalid value: "" - invalid value for Integer(): ""'
            )
          end
        end

        context 'with CLI override' do
          let(:environment_variables) { { 'MUTANT_JOBS' => '4' } }
          let(:cli_config)            { Mutant::Config::DEFAULT.with(jobs: 8) }

          it 'CLI config takes precedence over environment variable' do
            expect(apply).to eql(
              Mutant::Either::Right.new(
                cli_config.with(
                  jobs:     8,
                  mutation: Mutant::Mutation::Config::DEFAULT
                )
              )
            )
          end
        end
      end
    end

    context 'when more than one path is readable' do
      before do
        [config_mutant_yml, mutant_yml].each do |path|
          allow(path).to receive_messages(readable?: true)
        end
      end

      let(:expected_message) do
        <<~MESSAGE
          Found more than one candidate for use as implicit config file: #{config_mutant_yml}, #{mutant_yml}
        MESSAGE
      end

      it 'returns expected failure' do
        expect(apply).to eql(Mutant::Either::Left.new(expected_message))
      end
    end

    context 'with an explicit path' do
      let(:path) { 'shared/mutant.yml' }

      let(:shared_mutant_yml) do
        instance_double(Pathname, 'shared/mutant.yml', read: "plugins: [rails]\nrequires: [shared]",
                                                       to_s: 'shared/mutant.yml')
      end

      let(:paths) { super().merge('shared/mutant.yml' => shared_mutant_yml) }

      before do
        [config_mutant_yml, mutant_yml].each do |implicit|
          allow(implicit).to receive_messages(readable?: true)
        end
      end

      it 'loads the file instead of the implicit ones' do
        expect(apply).to eql(
          Mutant::Either::Right.new(
            cli_config.with(
              jobs:     nprocessors,
              mutation: Mutant::Mutation::Config::DEFAULT,
              plugins:  %w[rails],
              requires: %w[shared]
            )
          )
        )
      end

      context 'when the file does not exist' do
        before do
          allow(shared_mutant_yml).to receive(:read).and_raise(Errno::ENOENT, 'shared/mutant.yml')
        end

        it 'returns expected error' do
          expect(apply.from_left).to eql(
            'shared/mutant.yml/Mutant::Transform::Sequence/0/Mutant::Transform::Exception: ' \
            'No such file or directory - shared/mutant.yml'
          )
        end
      end
    end

    context 'with one readable path' do
      let(:path_contents) do
        <<~'YAML'
          ---
          integration:
            name: rspec
        YAML
      end

      before do
        allow(mutant_yml).to receive_messages(
          read:      path_contents,
          readable?: true,
          to_s:      'mutant.yml'
        )
      end

      context 'when file can be read' do
        context 'when yaml contents can be transformed' do
          it 'returns expected config' do
            expect(apply).to eql(
              Mutant::Either::Right.new(
                cli_config.with(
                  integration: Mutant::Integration::Config::DEFAULT.with(name: 'rspec'),
                  jobs:        nprocessors,
                  mutation:    Mutant::Mutation::Config::DEFAULT
                )
              )
            )
          end

          context 'with file values that MUTANT_JOBS and the CLI do not set' do
            let(:cli_config)            { Mutant::Config::EMPTY     }
            let(:environment_variables) { { 'MUTANT_JOBS' => '4' } }

            let(:path_contents) do
              <<~'YAML'
                ---
                coverage_criteria:
                  process_abort: true
                fail_fast: true
              YAML
            end

            it 'preserves the file values' do
              expect(apply).to eql(
                Mutant::Either::Right.new(
                  Mutant::Config::DEFAULT.with(
                    coverage_criteria: Mutant::Config::CoverageCriteria::DEFAULT.with(process_abort: true),
                    fail_fast:         true,
                    jobs:              4,
                    mutation:          Mutant::Mutation::Config::DEFAULT
                  )
                )
              )
            end
          end

          context 'with file fail_fast and no MUTANT_JOBS' do
            let(:cli_config)    { Mutant::Config::EMPTY }
            let(:path_contents) { 'fail_fast: true'     }

            it 'preserves the file value' do
              expect(apply.from_right.fail_fast).to be(true)
            end

            context 'when the CLI disables it' do
              let(:cli_config) { super().with(fail_fast: false) }

              it 'uses the CLI value' do
                expect(apply.from_right.fail_fast).to be(false)
              end
            end
          end

          context 'with file coverage_criteria and no MUTANT_JOBS' do
            let(:path_contents) do
              <<~'YAML'
                ---
                integration:
                  name: rspec
                coverage_criteria:
                  timeout: false
              YAML
            end

            let(:cli_config) do
              Mutant::Config::DEFAULT.with(
                coverage_criteria: Mutant::Config::CoverageCriteria::EMPTY
              )
            end

            it 'preserves file coverage_criteria through env config merge' do
              expect(apply.from_right.coverage_criteria).to eql(
                Mutant::Config::CoverageCriteria::DEFAULT.with(timeout: false)
              )
            end
          end

          context 'with MUTANT_JOBS environment variable and file config jobs' do
            let(:path_contents) do
              <<~'YAML'
                ---
                integration:
                  name: rspec
                jobs: 2
              YAML
            end

            let(:environment_variables) { { 'MUTANT_JOBS' => '4' } }

            it 'environment variable takes precedence over file config' do
              expect(apply).to eql(
                Mutant::Either::Right.new(
                  cli_config.with(
                    integration: Mutant::Integration::Config::DEFAULT.with(name: 'rspec'),
                    jobs:        4,
                    mutation:    Mutant::Mutation::Config::DEFAULT
                  )
                )
              )
            end
          end
        end

        context 'when yaml is invalid' do
          let(:path_contents) do
            <<~'YAML'
              ---
              : true
            YAML
          end

          # rubocop:disable Layout/LineLength
          let(:expected_message) do
            'mutant.yml/Mutant::Transform::Sequence/1/Mutant::Transform::Exception: (<unknown>): did not find expected key while parsing a block mapping at line 2 column 1'
          end
          # rubocop:enable Layout/LineLength

          it 'returns expected error' do
            expect(apply).to eql(Mutant::Either::Left.new(expected_message))
          end
        end

        context 'when yaml contents cannot be transformed' do
          let(:path_contents) do
            <<~'YAML'
              ---
              integration: true
            YAML
          end

          # rubocop:disable Layout/LineLength
          let(:expected_message) do
            'mutant.yml/Mutant::Transform::Sequence/4/Mutant::Transform::Hash/["integration"]/Mutant::Transform::Sequence/0/Hash: Expected: Hash but got: TrueClass'
          end
          # rubocop:enable Layout/LineLength

          it 'returns expected error' do
            expect(apply).to eql(Mutant::Either::Left.new(expected_message))
          end
        end
      end

      context 'when file cannot be read' do
        before do
          allow(mutant_yml).to receive(:read).and_raise(SystemCallError, 'some error')
        end

        let(:expected_message) do
          'mutant.yml/Mutant::Transform::Sequence/0/Mutant::Transform::Exception: unknown error - some error'
        end

        it 'returns expected error' do
          expect(apply).to eql(Mutant::Either::Left.new(expected_message))
        end
      end

      context 'deprecated integration toplevel string key' do
        let(:path_contents) do
          <<~'YAML'
            ---
            integration: rspec
          YAML
        end

        before do
          allow(cli_config.reporter).to receive_messages(warn: cli_config.reporter)
        end

        it 'renders expected warning' do
          apply

          expect(cli_config.reporter).to have_received(:warn).with(<<~'MESSAGE')
            Deprecated configuration toplevel string key `integration` found.

            This key will be removed in the next major version.
            Instead place your integration configuration under the `integration.name` key
            like this:

            ```
            # mutant.yml
            integration:
              name: your_integration # typically rspec or minitest
            ```
          MESSAGE
        end

        it 'returns expected config' do
          expect(apply.from_right.integration).to eql(Mutant::Integration::Config::DEFAULT.with(name: 'rspec'))
        end
      end

      context 'deprecated mutation_timeout toplevel key' do
        let(:path_contents) do
          <<~'YAML'
            ---
            mutation_timeout: 10.0
          YAML
        end

        before do
          allow(cli_config.reporter).to receive_messages(warn: cli_config.reporter)
        end

        it 'renders expected warning' do
          apply

          expect(cli_config.reporter).to have_received(:warn).with(<<~'MESSAGE')
            Deprecated configuration toplevel key `mutation_timeout` found.

            This key will be removed in the next major version.
            Instead place your mutation timeout configuration under the `mutation` key
            like this:

            ```
            # mutant.yml
            mutation:
              timeout: 10.0 # float here.
            ```
          MESSAGE
        end

        context 'when cli does not overwrite' do
          it 'returns expected config' do
            expect(apply.from_right.mutation).to eql(
              Mutant::Config::DEFAULT.with(
                mutation: Mutant::Mutation::Config::DEFAULT.with(timeout: 10.0)
              ).mutation
            )
          end
        end

        context 'when cli does not overwrites' do
          let(:cli_config) { super().with(mutation: super().mutation.with(timeout: 1.0)) }

          it 'returns expected config' do
            expect(apply.from_right.mutation).to eql(
              Mutant::Config::DEFAULT.with(
                mutation: Mutant::Mutation::Config::DEFAULT.with(timeout: 1.0)
              ).mutation
            )
          end
        end
      end
    end
  end

  describe '.parse_environment_variables' do
    def apply
      described_class.parse_environment_variables(input)
    end

    context 'on non string keys' do
      let(:input) { { 1 => 'foo' } }

      it 'returns expected value' do
        expect(apply).to eql(left('Non string keys: [1]'))
      end
    end

    context 'on malformed string keys' do
      let(:input) { { 'foo=' => 'foo' } }

      it 'returns expected value' do
        expect(apply).to eql(left('Invalid keys: ["foo="]'))
      end
    end

    context 'non string values' do
      let(:input) { { 'foo' => 1 } }

      it 'returns expected value' do
        expect(apply).to eql(left('Non string values: [1]'))
      end
    end

    context 'valid input' do
      let(:input) { { 'foo' => 'bar' } }

      it 'returns expected value' do
        expect(apply).to eql(right('foo' => 'bar'))
      end
    end
  end
end
