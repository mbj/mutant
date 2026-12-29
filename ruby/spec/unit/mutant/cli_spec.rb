# frozen_string_literal: true

RSpec.describe Mutant::CLI do

  describe '.parse', mutant_expression: 'Mutant::CLI::Command*' do
    let(:events)                 { []                                        }
    let(:expected_print_profile) { false                                     }
    let(:expected_zombie)        { false                                     }
    let(:kernel)                 { class_double(Kernel)                      }
    let(:stderr)                 { instance_double(IO, :stderr, tty?: false) }
    let(:stdout)                 { instance_double(IO, :stdout, tty?: false) }
    let(:timer)                  { instance_double(Mutant::Timer)            }

    let(:world) do
      instance_double(
        Mutant::World,
        kernel:,
        recorder: instance_double(Mutant::Segment::Recorder),
        stderr:,
        json:     JSON,
        stdout:,
        timer:
      )
    end

    let(:load_config_config) do
      expected_cli_config.with(
        mutation: Mutant::Mutation::Config::DEFAULT.merge(expected_cli_config.mutation),
        usage:    Mutant::Usage::Opensource.new
      )
    end

    let(:load_config_result) do
      Mutant::Either::Right.new(load_config_config)
    end

    def apply
      described_class.parse(
        arguments: Marshal.load(Marshal.dump(arguments)),
        world:
      )
    end

    before do
      allow(stderr)
        .to receive(:puts) { |message| events << [:stderr, :puts, message] }

      allow(stderr)
        .to receive(:write) { |message| events << [:stderr, :write, message] }

      allow(stdout)
        .to receive(:puts) { |message| events << [:stdout, :puts, message] }

      allow(stdout)
        .to receive(:write) { |message| events << [:stdout, :write, message] }
    end

    shared_examples 'CLI run' do
      it 'performs expected events' do
        apply.from_right.call

        expect(events).to eql(expected_events)
      end

      it 'exits with expected value' do
        expect(apply.from_right.call).to be(expected_exit)
      end

      it 'sets expected print_profile flag' do
        expect(apply.from_right.print_profile?).to be(expected_print_profile)
      end

      it 'sets expected zombie flag' do
        expect(apply.from_right.zombie?).to be(expected_zombie)
      end

      context 'with loaded config not exactly equal cli config' do
        let(:load_config_config) { super().with(jobs: 10) }

        it 'uses the modified config for bootstrappin' do
          apply.from_right.call

          expect(events).to eql(expected_events)
        end
      end
    end

    @tests = []

    @test_klass =
      Class.new do
        include Unparser::Anima.new(
          :arguments,
          :expected_events,
          :expected_exit,
          :expected_print_profile,
          :expected_zombie
        )
      end

    def self.make
      @tests << @test_klass.new(yield)
    end

    # rubocop:disable Metrics/MethodLength
    def self.main_body
      <<~MESSAGE.strip
        usage: mutant <run|test|environment|session|util> [options]

        Summary: mutation testing engine main command

        mutant version: #{Mutant::VERSION}

        Global Options:

                --help                       Print help
                --version                    Print mutants version
                --profile                    Profile mutant execution
                --zombie                     Run mutant zombified

        Available subcommands:

        run         - Run code analysis
        test        - Run tests
        environment - Environment subcommands
        session     - Session history subcommands
        util        - Utility subcommands
      MESSAGE
    end
    # rubocop:enable Metrics/MethodLength

    context 'empty arguments' do
      message = <<~MESSAGE
        mutant: Missing required subcommand!

        #{main_body}
      MESSAGE

      let(:arguments) { [] }

      it 'returns expected message' do
        expect(apply).to eql(left(message))
      end
    end

    context 'unknown subcommand' do
      message = <<~MESSAGE
        mutant: Cannot find subcommand "unknown-subcommand"

        #{main_body}
      MESSAGE

      let(:arguments) { %w[unknown-subcommand] }

      it 'returns expected message' do
        expect(apply).to eql(left(message))
      end
    end

    context 'unknown subcommand' do
      message = <<~MESSAGE
        mutant: invalid option: --unknown-option

        #{main_body}
      MESSAGE

      let(:arguments) { %w[--unknown-option foo] }

      it 'returns expected message' do
        expect(apply).to eql(left(message))
      end
    end

    make do
      message = "#{main_body}\n"

      {
        arguments:              %w[--help],
        expected_events:        [[:stdout, :puts, message]],
        expected_exit:          true,
        expected_print_profile: false,
        expected_zombie:        false
      }
    end

    make do
      message = "#{main_body}\n"

      {
        arguments:              %w[--zombie --help],
        expected_events:        [[:stdout, :puts, message]],
        expected_exit:          true,
        expected_print_profile: false,
        expected_zombie:        true
      }
    end

    make do
      {
        arguments:              %w[--version],
        expected_events:        [[:stdout, :puts, "mutant-#{Mutant::VERSION}"]],
        expected_exit:          true,
        expected_print_profile: false,
        expected_zombie:        false
      }
    end

    context 'missing required subcommand' do
      message = <<~MESSAGE
        mutant environment: Missing required subcommand!

        usage: mutant environment <subject|show|irb|test|verify> [options]

        Summary: Environment subcommands

        mutant version: #{Mutant::VERSION}

        Global Options:

                --help                       Print help
                --version                    Print mutants version
                --profile                    Profile mutant execution
                --zombie                     Run mutant zombified

        Available subcommands:

        subject - Subject subcommands
        show    - Display environment without coverage analysis
        irb     - Run irb with mutant environment loaded
        test    - test subcommands
        verify  - Run the tests of each subject on the original code
      MESSAGE

      let(:arguments) { %w[environment] }

      it 'returns expected message' do
        expect(apply).to eql(left(message))
      end
    end

    make do
      message = <<~MESSAGE
        usage: mutant environment irb [options]

        Summary: Run irb with mutant environment loaded

        mutant version: #{Mutant::VERSION}

        Global Options:

                --help                       Print help
                --version                    Print mutants version
                --profile                    Profile mutant execution
                --zombie                     Run mutant zombified


        Environment:
            -c, --config PATH                Load the configuration from PATH
            -I, --include DIRECTORY          Add DIRECTORY to $LOAD_PATH
            -r, --require NAME               Require file with NAME
                --env KEY=VALUE              Set environment variable


        Runner:
                --[no-]fail-fast             Fail fast
            -j, --jobs NUMBER                Number of kill jobs. Defaults to number of processors.
            -t, --mutation-timeout NUMBER    Per mutation analysis timeout
                --debug-worker               Run a single worker with access to the terminal, to debug it


        Integration:
                --use INTEGRATION            deprecated alias for --integration
                --integration NAME           Use test integration with NAME
                --integration-argument ARGUMENT
                                             Pass ARGUMENT to integration


        Matcher:
                --ignore-subject EXPRESSION  Ignore subjects that match EXPRESSION as prefix
                --pending-subject EXPRESSION Expect alive mutations in subjects that match EXPRESSION as prefix
                --start-subject EXPRESSION   Start mutation testing at a specific subject
                --since REVISION             Only select subjects changed since REVISION


        Selection:
                --selection STRATEGY         Select tests via STRATEGY: auto|expression|context_map
                --selection-path PATH        Read the coverage report from PATH


        Reporting:
                --print-warnings             Print warnings


        Usage:
                --usage USAGE_TYPE           License usage: opensource|commercial
      MESSAGE

      {
        arguments:              %w[environment irb --help],
        expected_events:        [[:stdout, :puts, message]],
        expected_exit:          true,
        expected_print_profile: false,
        expected_zombie:        false
      }
    end

    make do
      message = <<~MESSAGE
        usage: mutant run [options]

        Summary: Run code analysis

        mutant version: #{Mutant::VERSION}

        Global Options:

                --help                       Print help
                --version                    Print mutants version
                --profile                    Profile mutant execution
                --zombie                     Run mutant zombified


        Environment:
            -c, --config PATH                Load the configuration from PATH
            -I, --include DIRECTORY          Add DIRECTORY to $LOAD_PATH
            -r, --require NAME               Require file with NAME
                --env KEY=VALUE              Set environment variable


        Runner:
                --[no-]fail-fast             Fail fast
            -j, --jobs NUMBER                Number of kill jobs. Defaults to number of processors.
            -t, --mutation-timeout NUMBER    Per mutation analysis timeout
                --debug-worker               Run a single worker with access to the terminal, to debug it


        Integration:
                --use INTEGRATION            deprecated alias for --integration
                --integration NAME           Use test integration with NAME
                --integration-argument ARGUMENT
                                             Pass ARGUMENT to integration


        Matcher:
                --ignore-subject EXPRESSION  Ignore subjects that match EXPRESSION as prefix
                --pending-subject EXPRESSION Expect alive mutations in subjects that match EXPRESSION as prefix
                --start-subject EXPRESSION   Start mutation testing at a specific subject
                --since REVISION             Only select subjects changed since REVISION


        Selection:
                --selection STRATEGY         Select tests via STRATEGY: auto|expression|context_map
                --selection-path PATH        Read the coverage report from PATH


        Reporting:
                --print-warnings             Print warnings


        Usage:
                --usage USAGE_TYPE           License usage: opensource|commercial
      MESSAGE

      {
        arguments:              %w[run --help],
        expected_events:        [[:stdout, :puts, message]],
        expected_exit:          true,
        expected_print_profile: false,
        expected_zombie:        false
      }
    end

    make do
      message = <<~MESSAGE
        usage: mutant run [options]

        Summary: Run code analysis

        mutant version: #{Mutant::VERSION}

        Global Options:

                --help                       Print help
                --version                    Print mutants version
                --profile                    Profile mutant execution
                --zombie                     Run mutant zombified


        Environment:
            -c, --config PATH                Load the configuration from PATH
            -I, --include DIRECTORY          Add DIRECTORY to $LOAD_PATH
            -r, --require NAME               Require file with NAME
                --env KEY=VALUE              Set environment variable


        Runner:
                --[no-]fail-fast             Fail fast
            -j, --jobs NUMBER                Number of kill jobs. Defaults to number of processors.
            -t, --mutation-timeout NUMBER    Per mutation analysis timeout
                --debug-worker               Run a single worker with access to the terminal, to debug it


        Integration:
                --use INTEGRATION            deprecated alias for --integration
                --integration NAME           Use test integration with NAME
                --integration-argument ARGUMENT
                                             Pass ARGUMENT to integration


        Matcher:
                --ignore-subject EXPRESSION  Ignore subjects that match EXPRESSION as prefix
                --pending-subject EXPRESSION Expect alive mutations in subjects that match EXPRESSION as prefix
                --start-subject EXPRESSION   Start mutation testing at a specific subject
                --since REVISION             Only select subjects changed since REVISION


        Selection:
                --selection STRATEGY         Select tests via STRATEGY: auto|expression|context_map
                --selection-path PATH        Read the coverage report from PATH


        Reporting:
                --print-warnings             Print warnings


        Usage:
                --usage USAGE_TYPE           License usage: opensource|commercial
      MESSAGE

      {
        arguments:              %w[--profile run --help],
        expected_events:        [[:stdout, :puts, message]],
        expected_exit:          true,
        expected_print_profile: true,
        expected_zombie:        false
      }
    end

    make do
      message = <<~MESSAGE
        usage: mutant run [options]

        Summary: Run code analysis

        mutant version: #{Mutant::VERSION}

        Global Options:

                --help                       Print help
                --version                    Print mutants version
                --profile                    Profile mutant execution
                --zombie                     Run mutant zombified


        Environment:
            -c, --config PATH                Load the configuration from PATH
            -I, --include DIRECTORY          Add DIRECTORY to $LOAD_PATH
            -r, --require NAME               Require file with NAME
                --env KEY=VALUE              Set environment variable


        Runner:
                --[no-]fail-fast             Fail fast
            -j, --jobs NUMBER                Number of kill jobs. Defaults to number of processors.
            -t, --mutation-timeout NUMBER    Per mutation analysis timeout
                --debug-worker               Run a single worker with access to the terminal, to debug it


        Integration:
                --use INTEGRATION            deprecated alias for --integration
                --integration NAME           Use test integration with NAME
                --integration-argument ARGUMENT
                                             Pass ARGUMENT to integration


        Matcher:
                --ignore-subject EXPRESSION  Ignore subjects that match EXPRESSION as prefix
                --pending-subject EXPRESSION Expect alive mutations in subjects that match EXPRESSION as prefix
                --start-subject EXPRESSION   Start mutation testing at a specific subject
                --since REVISION             Only select subjects changed since REVISION


        Selection:
                --selection STRATEGY         Select tests via STRATEGY: auto|expression|context_map
                --selection-path PATH        Read the coverage report from PATH


        Reporting:
                --print-warnings             Print warnings


        Usage:
                --usage USAGE_TYPE           License usage: opensource|commercial
      MESSAGE

      {
        arguments:              %w[--zombie run --help],
        expected_events:        [[:stdout, :puts, message]],
        expected_exit:          true,
        expected_print_profile: false,
        expected_zombie:        true
      }
    end

    make do
      message = <<~MESSAGE
        usage: mutant util <mutation> [options]

        Summary: Utility subcommands

        mutant version: #{Mutant::VERSION}

        Global Options:

                --help                       Print help
                --version                    Print mutants version
                --profile                    Profile mutant execution
                --zombie                     Run mutant zombified

        Available subcommands:

        mutation - Print mutations of a code snippet
      MESSAGE

      {
        arguments:              %w[util --help],
        expected_events:        [[:stdout, :puts, message]],
        expected_exit:          true,
        expected_print_profile: false,
        expected_zombie:        false
      }
    end

    make do
      message = <<~MESSAGE
        usage: mutant util mutation [options]

        Summary: Print mutations of a code snippet

        mutant version: #{Mutant::VERSION}

        Global Options:

                --help                       Print help
                --version                    Print mutants version
                --profile                    Profile mutant execution
                --zombie                     Run mutant zombified


            -e, --evaluate SOURCE
            -i, --ignore-pattern AST_PATTERN
      MESSAGE

      {
        arguments:              %w[util mutation --help],
        expected_events:        [[:stdout, :puts, message]],
        expected_exit:          true,
        expected_print_profile: false,
        expected_zombie:        false
      }
    end

    make do
      message = <<~'MESSAGE'
        @@ -1 +1 @@
        -true
        +false
      MESSAGE

      {
        arguments:              %w[util mutation -e true],
        expected_events:        [
          [:stdout, :puts, '<cli-source>'],
          [:stdout, :write, message]
        ],
        expected_exit:          true,
        expected_print_profile: false,
        expected_zombie:        false
      }
    end

    make do
      message = <<~'MESSAGE'
        @@ -1 +1 @@
        -@foo
        +nil
      MESSAGE

      {
        arguments:              %w[util mutation -e @foo],
        expected_events:        [
          [:stdout, :puts, '<cli-source>'],
          [:stdout, :write, message]
        ],
        expected_exit:          true,
        expected_print_profile: false,
        expected_zombie:        false
      }
    end

    make do
      {
        arguments:              %w[util mutation -e true -i true],
        expected_events:        [
          [:stdout, :puts, '<cli-source>']
        ],
        expected_exit:          true,
        expected_print_profile: false,
        expected_zombie:        false
      }
    end

    make do
      {
        arguments:              %w[util mutation -e true -i foo],
        expected_events:        [
          [:stderr, :puts, <<~'MESSAGE'.strip]
            Expected valid node type got: foo
            foo
            ^^^
          MESSAGE
        ],
        expected_exit:          false,
        expected_print_profile: false,
        expected_zombie:        false
      }
    end

    make do
      message = <<~'MESSAGE'
        @@ -1 +1 @@
        -true
        +false
      MESSAGE

      {
        arguments:              %w[util mutation test_app/simple.rb],
        expected_events:        [
          [:stdout, :puts, 'file:test_app/simple.rb'],
          [:stdout, :write, message]
        ],
        expected_exit:          true,
        expected_print_profile: false,
        expected_zombie:        false
      }
    end

    make do
      message = <<~MESSAGE
        usage: mutant environment <subject|show|irb|test|verify> [options]

        Summary: Environment subcommands

        mutant version: #{Mutant::VERSION}

        Global Options:

                --help                       Print help
                --version                    Print mutants version
                --profile                    Profile mutant execution
                --zombie                     Run mutant zombified

        Available subcommands:

        subject - Subject subcommands
        show    - Display environment without coverage analysis
        irb     - Run irb with mutant environment loaded
        test    - test subcommands
        verify  - Run the tests of each subject on the original code
      MESSAGE

      {
        arguments:              %w[environment --help],
        expected_events:        [[:stdout, :puts, message]],
        expected_exit:          true,
        expected_print_profile: false,
        expected_zombie:        false
      }
    end

    context 'pathname with null bytes' do
      let(:arguments) { %w[util mutation] + ["\0"] }

      # Ruby 4.0 changed the error message from "pathname" to "path name"
      let(:expected_message) do
        if RUBY_VERSION >= '4.0'
          'path name contains null byte'
        else
          'pathname contains null byte'
        end
      end

      it 'returns expected message' do
        expect(apply).to eql(left(expected_message))
      end
    end

    context 'cannot open ruby file' do
      let(:arguments) { %w[util mutation does-not-exist.rb] }

      it 'returns expected message' do
        expect(apply).to eql(left('Cannot read file: No such file or directory @ rb_sysopen - does-not-exist.rb'))
      end
    end

    @tests.each do |example|
      context example.arguments.inspect do
        example.to_h.each do |key, value|
          let(key) { value }
        end

        include_examples 'CLI run'
      end
    end

    shared_context 'environment' do
      let(:arguments)            { %w[run]                                              }
      let(:bootstrap_result)     { right(env)                                           }
      let(:env_result)           { instance_double(Mutant::Result::Env, complete?: true, success?: true) }
      let(:expected_exit)        { true                                                 }
      let(:runner_result)        { right(env_result)                                    }
      let(:subjects)             { [subject_a]                                          }

      let(:test_a) { instance_double(Mutant::Test, identification: 'test-a') }
      let(:test_b) { instance_double(Mutant::Test, identification: 'test-b') }
      let(:test_c) { instance_double(Mutant::Test, identification: 'test-c') }

      let(:available_tests) { [test_a, test_b] }

      let(:bootstrap_config) do
        load_config_result.from_right
      end

      let(:expected_config_path) { nil }

      let(:expected_cli_config) do
        Mutant::Config::EMPTY
      end

      let(:env) do
        config = bootstrap_config.with(
          jobs:     nil,
          reporter: Mutant::Reporter::CLI.build(stdout)
        )

        Mutant::Env.empty(world, config)
          .with(
            integration: instance_double(
              Mutant::Integration,
              all_tests:       [test_a, test_b, test_c],
              available_tests:
            ),
            subjects:
          )
      end

      let(:scope) do
        Mutant::Scope.new(
          expression: instance_double(Mutant::Expression),
          raw:        Object
        )
      end

      let(:constant_scope) do
        Mutant::Context::ConstantScope::None.new
      end

      let(:subject_a) do
        Mutant::Subject::Method::Instance.new(
          config:     Mutant::Subject::Config::DEFAULT,
          context:    Mutant::Context.new(constant_scope:, scope:, source_path: 'subject.rb'),
          node:       s(:def, :send, s(:args), nil),
          visibility: :public
        )
      end

      before do
        allow(Mutant::Config).to receive(:load) do |**attributes|
          events << [:load_config, attributes]
          load_config_result
        end

        allow(world).to receive(:record) do |name, &block|
          events << [:record, name]
          block.call
        end

        allow(Mutant::Bootstrap).to receive(:call) do |env|
          events << [:bootstrap, env]
          bootstrap_result
        end

        allow(Mutant::Bootstrap).to receive(:call_test) do |env|
          events << [:test_bootstrap, env]
          bootstrap_result
        end

        allow(Mutant::Mutation::Runner).to receive(:call) do |env|
          events << [:runner, env]
          runner_result
        end

        allow(Mutant::Verification).to receive(:call) do |env|
          events << [:verification, env]
          runner_result
        end

        allow(Mutant::Test::Runner).to receive(:call) do |env|
          events << [:test_runner, env]
          runner_result
        end

        allow(kernel).to receive(:sleep) do |time|
          events << [:sleep, time]
          time
        end

        allow(stdout).to receive(:write) do |message|
          events << [:write, message]
          nil
        end
      end
    end

    context 'util mutation invalid round trip, all failures' do
      include_context 'environment'

      let(:arguments) { %w[util mutation -e true -e true] }

      let(:expected_exit) { false }

      let(:expected_events) do
        [
          [
            :stdout,
            :puts,
            '<cli-source>'
          ],
          [
            :stdout,
            :puts,
            '<generation-error-report>'

          ],
          [
            :stdout,
            :puts,
            '<cli-source>'
          ],
          [
            :stdout,
            :puts,
            '<generation-error-report>'

          ],
          [
            :stderr,
            :puts,
            'Invalid mutation detected!'
          ]
        ]
      end

      before do
        # rubocop:disable Lint/UnusedBlockArgument
        allow(Mutant::Mutation::Evil).to receive(:from_node) do |subject:, node:|
          {
            s(:false) => left(
              instance_double(
                Mutant::Mutation::GenerationError,
                report: '<generation-error-report>'
              )
            )
          }.fetch(node)
        end
      end

      include_examples 'CLI run'
    end

    context 'util mutation opn invalid round trip, some failures' do
      include_context 'environment'

      let(:arguments) { %w[util mutation -e 1 -e true] }

      let(:expected_exit) { false }

      let(:expected_events) do
        [
          [
            :stdout,
            :puts,
            '<cli-source>'
          ],
          [
            :stdout,
            :puts,
            '<generation-error-report>'
          ],
          [
            :write,
            <<~'MESSAGE'
              @@ -1 +1 @@
              -1
              +0
            MESSAGE
          ],
          [
            :write,
            <<~'MESSAGE'
              @@ -1 +1 @@
              -1
              +2
            MESSAGE
          ],
          [
            :write,
            <<~'MESSAGE'
              @@ -1 +1 @@
              -1
              +167
            MESSAGE
          ],
          [
            :stdout,
            :puts,
            '<cli-source>'
          ],
          [
            :write,
            <<~'MESSAGE'
              @@ -1 +1 @@
              -true
              +false
            MESSAGE
          ],
          [
            :stderr,
            :puts,
            'Invalid mutation detected!'
          ]
        ]
      end

      before do
        allow(Mutant::Mutation::Evil).to receive(:from_node) do |subject:, node:|
          {
            s(:false)    => right(
              Mutant::Mutation::Evil.new(
                node:    s(:false),
                source:  'false',
                subject: subject
              )
            ),
            s(:int, 0)   => right(
              Mutant::Mutation::Evil.new(
                node:    s(:int, 0),
                source:  '0',
                subject: subject
              )
            ),
            s(:int, 2)   => right(
              Mutant::Mutation::Evil.new(
                node:    s(:int, 0),
                source:  '2',
                subject: subject
              )
            ),
            s(:int, 167) => right(
              Mutant::Mutation::Evil.new(
                node:    s(:int, 167),
                source:  '167',
                subject: subject
              )
            ),
            s(:nil)      => left(
              instance_double(
                Mutant::Mutation::GenerationError,
                report: '<generation-error-report>'
              )
            )
          }.fetch(node)
        end
      end

      include_examples 'CLI run'
    end

    context 'environment irb' do
      include_context 'environment'

      before do
        allow(TOPLEVEL_BINDING).to receive(:irb) do
          events << :irb_execution
        end
      end

      let(:arguments) { %w[environment irb] }

      context 'without additional arguments' do
        let(:expected_exit) { true }

        let(:expected_events) do
          [
            %i[
              record
              config
            ],
            [
              :load_config,
              { cli_config: expected_cli_config, path: expected_config_path, world: }
            ],
            [
              :bootstrap,
              Mutant::Env.empty(world, bootstrap_config)
            ],
            :irb_execution
          ]
        end

        include_examples 'CLI run'
      end
    end

    shared_examples 'with config path' do
      context 'with --config option' do
        let(:arguments)            { super() + %w[--config shared/mutant.yml] }
        let(:expected_config_path) { 'shared/mutant.yml'                      }

        include_examples 'CLI run'
      end
    end

    shared_examples 'with additional test arguments' do
      context 'with additioanl arguments' do
        let(:arguments) { super() << 'spec/unit' }

        let(:expected_cli_config) do
          config = super()

          config.with(integration: config.integration.with(arguments: %w[spec/unit]))
        end

        include_examples 'CLI run'
      end
    end

    context 'environment verify' do
      include_context 'environment'

      let(:arguments)     { %w[environment verify]                                               }
      let(:expected_exit) { true                                                                 }
      let(:runner_result) { right(instance_double(Mutant::Verification::Result, complete?: true, success?: true)) }

      let(:expected_events) do
        [
          %i[
            record
            config
          ],
          [
            :bootstrap,
            Mutant::Env.empty(world, bootstrap_config)
          ],
          [
            :verification,
            env
          ]
        ]
      end

      before { allow(Mutant::Config).to receive_messages(load: load_config_result) }

      include_examples 'CLI run'

      context 'when the verification stopped early' do
        let(:expected_exit) { false }

        let(:runner_result) do
          right(instance_double(Mutant::Verification::Result, complete?: false, success?: true))
        end

        let(:expected_events) do
          [*super(), [:stderr, :puts, 'Stopped before all mutations ran, exiting nonzero!']]
        end

        include_examples 'CLI run'
      end

      context 'when the verification fails' do
        let(:expected_exit) { false                                                                 }
        let(:runner_result) { right(instance_double(Mutant::Verification::Result, success?: false)) }

        let(:expected_events) do
          [*super(), [:stderr, :puts, 'Verification failed, exiting nonzero!']]
        end

        include_examples 'CLI run'
      end
    end

    context 'environment test list' do
      include_context 'environment'

      let(:arguments) { %w[environment test list] }

      let(:expected_events) do
        [
          %i[
            record
            config
          ],
          [
            :load_config,
            { cli_config: expected_cli_config, path: expected_config_path, world: }
          ],
          [
            :test_bootstrap,
            Mutant::Env.empty(world, bootstrap_config)
          ],
          [
            :stdout,
            :puts,
            'All tests in environment: 3'
          ],
          [
            :stdout,
            :puts,
            'test-a'
          ],
          [
            :stdout,
            :puts,
            'test-b'
          ],
          [
            :stdout,
            :puts,
            'test-c'
          ]
        ]
      end

      context 'without additional arguments' do
        let(:expected_exit) { true }

        include_examples 'CLI run'
      end

      include_examples 'with additional test arguments'
      include_examples 'with config path'
    end

    context 'environment test unselected' do
      include_context 'environment'

      let(:arguments) { %w[environment test unselected CLISubject] }

      let(:available_tests) { [test_a, test_b, test_c] }
      let(:selected_tests)  { [test_b]                 }

      let(:test_a) do
        instance_double(
          Mutant::Test,
          expressions:    [parse_expression('Foo#bar'), parse_expression('Foo#baz')],
          identification: 'test-a'
        )
      end

      let(:test_c) do
        instance_double(Mutant::Test, expressions: [parse_expression('Foo')], identification: 'test-c')
      end

      let(:env) do
        Mutant::Env.empty(world, bootstrap_config).with(
          integration: instance_double(Mutant::Integration, available_tests:),
          selector:    instance_double(Mutant::Selector, call: selected_tests),
          subjects:
        )
      end

      let(:expected_cli_config) do
        Mutant::Config::EMPTY.with(
          matcher: Mutant::Matcher::Config::DEFAULT.with(subjects: [parse_expression('CLISubject')])
        )
      end

      let(:bootstrap_events) do
        [
          %i[
            record
            config
          ],
          [
            :load_config,
            { cli_config: expected_cli_config, path: nil, world: }
          ],
          [
            :bootstrap,
            Mutant::Env.empty(world, bootstrap_config)
          ]
        ]
      end

      let(:expected_events) do
        [*bootstrap_events, *expected_lines.map { |line| [:stdout, :puts, line] }]
      end

      context 'with tests that no subject selects' do
        let(:expected_lines) do
          ['Unselected tests in environment: 2 of 3', 'test-a (Foo#bar, Foo#baz)', 'test-c (Foo)']
        end

        include_examples 'CLI run'
      end

      context 'with only selected tests' do
        let(:expected_lines) { ['Unselected tests in environment: 0 of 3'] }
        let(:selected_tests) { available_tests                             }

        include_examples 'CLI run'
      end

      context 'without subjects' do
        let(:expected_exit) { false }
        let(:subjects)      { []    }

        let(:expected_events) do
          [*bootstrap_events, [:stderr, :puts, Mutant::CLI::Command::Environment::Run::NO_SUBJECTS_MESSAGE]]
        end

        include_examples 'CLI run'
      end
    end

    context 'environment test run' do
      include_context 'environment'

      let(:arguments) { %w[environment test run] }

      let(:expected_events) do
        [
          %i[
            record
            config
          ],
          [
            :load_config,
            { cli_config: expected_cli_config, path: expected_config_path, world: }
          ],
          [
            :test_bootstrap,
            Mutant::Env.empty(world, bootstrap_config)
          ],
          [
            :test_runner,
            env
          ]
        ]
      end

      context 'without additional arguments' do
        let(:expected_exit) { true }

        context 'when tests fail' do
          let(:env_result)    { instance_double(Mutant::Result::Env, success?: false) }
          let(:expected_exit) { false }

          let(:expected_events) do
            super() << [
              :stderr,
              :puts,
              'Test failures, exiting nonzero!'
            ]
          end

          include_examples 'CLI run'
        end

        context 'when tests succeed' do
          include_examples 'CLI run'
        end

        context 'when the run stopped early' do
          let(:env_result)    { instance_double(Mutant::Result::Env, complete?: false, success?: true) }
          let(:expected_exit) { false }

          let(:expected_events) do
            [*super(), [:stderr, :puts, 'Stopped before all tests ran, exiting nonzero!']]
          end

          include_examples 'CLI run'
        end
      end

      include_examples 'with additional test arguments'
      include_examples 'with config path'
    end

    context 'test' do
      include_context 'environment'

      let(:expected_exit) { true }

      let(:expected_events) do
        [
          %i[record config],
          [:load_config, { cli_config: expected_cli_config, path: expected_config_path, world: }],
          [:test_bootstrap, Mutant::Env.empty(world, bootstrap_config)],
          [:test_runner, env]
        ]
      end

      [%w[test], %w[test run]].each do |command|
        context "called as #{command.join(' ')}" do
          let(:arguments) { [*command, '--jobs', '2', 'test/models'] }

          let(:expected_cli_config) do
            super().with(integration: super().integration.with(arguments: %w[test/models]), jobs: 2)
          end

          include_examples 'CLI run'
        end
      end
    end

    context 'environment subject list --print-warnings' do
      include_context 'environment'

      let(:arguments) { %w[environment subject list --print-warnings] }

      let(:expected_exit) { true }

      let(:expected_events) do
        [
          %i[
            record
            config
          ],
          [
            :load_config,
            {
              cli_config: expected_cli_config.with(
                reporter: expected_cli_config.reporter.with(print_warnings: true)
              ),
              path:       expected_config_path,
              world:
            }
          ],
          [
            :bootstrap,
            Mutant::Env.empty(world, bootstrap_config)
          ],
          [
            :stdout,
            :puts,
            'Subjects in environment: 1'
          ],
          [
            :stdout,
            :puts,
            'Mutations in environment: 2'
          ],
          [
            :stdout,
            :puts,
            '2 Object#send'
          ]
        ]
      end

      include_examples 'CLI run'
    end

    context 'environment subject list' do
      include_context 'environment'

      let(:arguments) { %w[environment subject list] }

      context 'without additional arguments' do
        let(:expected_exit) { true }

        let(:expected_events) do
          [
            %i[
              record
              config
            ],
            [
              :load_config,
              { cli_config: expected_cli_config, path: expected_config_path, world: }
            ],
            [
              :bootstrap,
              Mutant::Env.empty(world, bootstrap_config)
            ],
            [
              :stdout,
              :puts,
              'Subjects in environment: 1'
            ],
            [
              :stdout,
              :puts,
              'Mutations in environment: 2'
            ],
            [
              :stdout,
              :puts,
              '2 Object#send'
            ]
          ]
        end

        include_examples 'CLI run'
      end
    end

    context 'environment subject list --help' do
      message = <<~MESSAGE
        usage: mutant environment subject list [options]

        Summary: List subjects

        mutant version: #{Mutant::VERSION}

        Global Options:

                --help                       Print help
                --version                    Print mutants version
                --profile                    Profile mutant execution
                --zombie                     Run mutant zombified


        Environment:
            -c, --config PATH                Load the configuration from PATH
            -I, --include DIRECTORY          Add DIRECTORY to $LOAD_PATH
            -r, --require NAME               Require file with NAME
                --env KEY=VALUE              Set environment variable


        Runner:
                --[no-]fail-fast             Fail fast
            -j, --jobs NUMBER                Number of kill jobs. Defaults to number of processors.
            -t, --mutation-timeout NUMBER    Per mutation analysis timeout
                --debug-worker               Run a single worker with access to the terminal, to debug it


        Integration:
                --use INTEGRATION            deprecated alias for --integration
                --integration NAME           Use test integration with NAME
                --integration-argument ARGUMENT
                                             Pass ARGUMENT to integration


        Matcher:
                --ignore-subject EXPRESSION  Ignore subjects that match EXPRESSION as prefix
                --pending-subject EXPRESSION Expect alive mutations in subjects that match EXPRESSION as prefix
                --start-subject EXPRESSION   Start mutation testing at a specific subject
                --since REVISION             Only select subjects changed since REVISION


        Selection:
                --selection STRATEGY         Select tests via STRATEGY: auto|expression|context_map
                --selection-path PATH        Read the coverage report from PATH


        Reporting:
                --print-warnings             Print warnings


        Usage:
                --usage USAGE_TYPE           License usage: opensource|commercial


        List:
                --format FORMAT              Output format: text|json
      MESSAGE

      let(:arguments)       { %w[environment subject list --help] }
      let(:expected_events) { [[:stdout, :puts, message]]          }
      let(:expected_exit)   { true                                 }

      include_examples 'CLI run'
    end

    context 'environment subject list with several subjects' do
      include_context 'environment'

      let(:subjects) { [subject_a, subject_b, subject_a] }

      let(:subject_b) do
        Mutant::Subject::Method::Instance.new(
          config:     Mutant::Subject::Config::DEFAULT,
          context:    Mutant::Context.new(constant_scope:, scope:, source_path: 'subject.rb'),
          node:       s(:def, :foo, s(:args), s(:send, s(:int, 1), :+, s(:int, 2))),
          visibility: :public
        )
      end

      let(:expected_exit) { true }

      let(:bootstrap_events) do
        [
          %i[
            record
            config
          ],
          [
            :load_config,
            { cli_config: expected_cli_config, path: expected_config_path, world: }
          ],
          [
            :bootstrap,
            Mutant::Env.empty(world, bootstrap_config)
          ]
        ]
      end

      text_output = [
        'Subjects in environment: 3',
        'Mutations in environment: 20',
        ' 2 Object#send',
        '16 Object#foo',
        ' 2 Object#send'
      ]

      json_output = JSON.generate(
        'subjects'        => [
          { 'expression' => 'Object#send', 'mutations' => 2  },
          { 'expression' => 'Object#foo',  'mutations' => 16 },
          { 'expression' => 'Object#send', 'mutations' => 2  }
        ],
        'total_mutations' => 20
      )

      {
        %w[]              => text_output,
        %w[--format text] => text_output,
        %w[--format json] => [json_output],
        %w[--format j]    => [json_output]
      }.each do |format_arguments, output|
        context "with #{format_arguments.inspect}" do
          let(:arguments) { ['environment', 'subject', 'list', *format_arguments] }

          let(:expected_events) do
            [
              *bootstrap_events,
              *output.map { |line| [:stdout, :puts, line] }
            ]
          end

          include_examples 'CLI run'
        end
      end

      context 'with an unknown format' do
        let(:arguments) { %w[environment subject list --format yaml] }

        it 'returns expected error' do
          expect(apply.from_left.lines.first)
            .to eql("mutant environment subject list: invalid argument: --format yaml\n")
        end
      end
    end

    context 'environment show' do
      include_context 'environment'

      let(:arguments) { %w[environment show] }

      let(:expected_message) do
         <<~'MESSAGE'
           Mutant environment:
           Usage:           opensource
           Matcher:         #<Mutant::Matcher::Config empty>
           Integration:     null
           Jobs:            auto
           Includes:        []
           Requires:        []
           Operators:       light
           MutationTimeout: 5
           Selection:       null
           Subjects:        1
           All-Tests:       3
           Available-Tests: 2
           Selected-Tests:  0
           Tests/Subject:   0.00 avg
           Mutations:       0
         MESSAGE
      end

      context 'without additional arguments' do
        let(:expected_exit) { true }

        let(:expected_events) do
          [
            %i[
              record
              config
            ],
            [
              :load_config,
              { cli_config: expected_cli_config, path: expected_config_path, world: }
            ],
            [
              :bootstrap,
              Mutant::Env.empty(world, bootstrap_config)
            ],
            [
              :write,
              expected_message
            ]
          ]
        end

        include_examples 'CLI run'
      end
    end

    context 'run' do
      include_context 'environment'

      let(:expected_events) do
        [
          %i[
            record
            config
          ],
          [
            :load_config,
            { cli_config: expected_cli_config, path: expected_config_path, world: }
          ],
          [
            :bootstrap,
            Mutant::Env.empty(world, bootstrap_config)
          ],
          [
            :runner,
            env
          ]
        ]
      end

      context 'on runner fail' do
        let(:expected_exit) { false                  }
        let(:runner_result) { left('runner failure') }

        let(:expected_events) do
          [
            *super(),
            [
              :stderr,
              :puts,
              'runner failure'
            ]
          ]
        end

        include_examples 'CLI run'
      end

      context 'on runner success with an incomplete result' do
        let(:env_result)    { instance_double(Mutant::Result::Env, complete?: false, success?: true) }
        let(:expected_exit) { false                                                                  }
        let(:runner_result) { right(env_result)                                                      }

        let(:expected_events) do
          [*super(), [:stderr, :puts, 'Stopped before all mutations ran, exiting nonzero!']]
        end

        include_examples 'CLI run'
      end

      context 'on runner success with unsuccessful result' do
        context 'on alive mutations' do
          let(:expected_exit) { false             }
          let(:runner_result) { right(env_result) }

          let(:unexpectedly_covered) { [false, true] }

          let(:env_result) do
            instance_double(
              Mutant::Result::Env,
              failed_subject_results: unexpectedly_covered.map do |covered|
                instance_double(Mutant::Result::Subject, unexpectedly_covered?: covered)
              end,
              success?:               false
            )
          end

          let(:expected_message) { 'Uncovered mutations detected, exiting nonzero!' }

          let(:expected_events) do
            [
              *super(),
              [
                :stderr,
                :puts,
                expected_message
              ]
            ]
          end

          include_examples 'CLI run'

          context 'when the tests cover all failed subjects, as they are pending' do
            let(:expected_message)     { 'Fully covered pending subjects detected, exiting nonzero!' }
            let(:unexpectedly_covered) { [true, true]                                                }

            include_examples 'CLI run'
          end

          context 'when no subject failed, as mutant skipped some' do
            let(:expected_message)     { 'Skipped subjects detected, exiting nonzero!' }
            let(:unexpectedly_covered) { []                                            }

            include_examples 'CLI run'
          end
        end

        context 'on not having found tests' do
          let(:available_tests) { [] }

          let(:expected_events) do
            [
              *super()[..-2],
              [
                :stderr,
                :puts,
                Mutant::CLI::Command::Environment::Run::NO_TESTS_MESSAGE
              ]
            ]
          end

          let(:expected_exit) { false }

          include_examples 'CLI run'
        end
      end

      context 'on not having found subjects' do
        let(:subjects) { [] }

        context 'without a diff' do
          let(:expected_exit) { false }

          let(:expected_events) do
            [
              *super()[..-2],
              [
                :stderr,
                :puts,
                Mutant::CLI::Command::Environment::Run::NO_SUBJECTS_MESSAGE
              ]
            ]
          end

          include_examples 'CLI run'
        end

        context 'when mutant skipped the subjects' do
          let(:env) { super().with(skipped_subjects: [instance_double(Mutant::Subject)]) }

          include_examples 'CLI run'
        end

        context 'with a diff' do
          let(:load_config_result) do
            super().fmap do |config|
              config.with(
                matcher: config.matcher.with(
                  diffs: [instance_double(Mutant::Repository::Diff)]
                )
              )
            end
          end

          include_examples 'CLI run'
        end
      end

      context 'with valid subject expression' do
        let(:arguments) { super() + ['CLISubject'] }

        let(:expected_cli_config) do
          super().with(
            matcher: super().matcher.with(
              subjects: expected_bootstrap_subjects
            )
          )
        end

        let(:expected_bootstrap_subjects) { [parse_expression('CLISubject')] }

        include_examples 'CLI run'
      end

      context 'on invalid --usage' do
        let(:arguments) { %w[run --usage invalid] }

        it 'returns expected error' do
          expect(apply).to eql(left(<<~"MESSAGE"))
            mutant run: invalid argument: --usage invalid

            usage: mutant run [options]

            Summary: Run code analysis

            mutant version: #{Mutant::VERSION}

            Global Options:

                    --help                       Print help
                    --version                    Print mutants version
                    --profile                    Profile mutant execution
                    --zombie                     Run mutant zombified


            Environment:
                -c, --config PATH                Load the configuration from PATH
                -I, --include DIRECTORY          Add DIRECTORY to $LOAD_PATH
                -r, --require NAME               Require file with NAME
                    --env KEY=VALUE              Set environment variable


            Runner:
                    --[no-]fail-fast             Fail fast
                -j, --jobs NUMBER                Number of kill jobs. Defaults to number of processors.
                -t, --mutation-timeout NUMBER    Per mutation analysis timeout
                    --debug-worker               Run a single worker with access to the terminal, to debug it


            Integration:
                    --use INTEGRATION            deprecated alias for --integration
                    --integration NAME           Use test integration with NAME
                    --integration-argument ARGUMENT
                                                 Pass ARGUMENT to integration


            Matcher:
                    --ignore-subject EXPRESSION  Ignore subjects that match EXPRESSION as prefix
                    --pending-subject EXPRESSION Expect alive mutations in subjects that match EXPRESSION as prefix
                    --start-subject EXPRESSION   Start mutation testing at a specific subject
                    --since REVISION             Only select subjects changed since REVISION


            Selection:
                    --selection STRATEGY         Select tests via STRATEGY: auto|expression|context_map
                    --selection-path PATH        Read the coverage report from PATH


            Reporting:
                    --print-warnings             Print warnings


            Usage:
                    --usage USAGE_TYPE           License usage: opensource|commercial
          MESSAGE
        end
      end

      context 'on invalid --selection' do
        let(:arguments) { %w[run --selection invalid] }

        it 'returns expected error' do
          expect(apply).to eql(left(<<~"MESSAGE"))
            mutant run: invalid argument: --selection invalid

            usage: mutant run [options]

            Summary: Run code analysis

            mutant version: #{Mutant::VERSION}

            Global Options:

                    --help                       Print help
                    --version                    Print mutants version
                    --profile                    Profile mutant execution
                    --zombie                     Run mutant zombified


            Environment:
                -c, --config PATH                Load the configuration from PATH
                -I, --include DIRECTORY          Add DIRECTORY to $LOAD_PATH
                -r, --require NAME               Require file with NAME
                    --env KEY=VALUE              Set environment variable


            Runner:
                    --[no-]fail-fast             Fail fast
                -j, --jobs NUMBER                Number of kill jobs. Defaults to number of processors.
                -t, --mutation-timeout NUMBER    Per mutation analysis timeout
                    --debug-worker               Run a single worker with access to the terminal, to debug it


            Integration:
                    --use INTEGRATION            deprecated alias for --integration
                    --integration NAME           Use test integration with NAME
                    --integration-argument ARGUMENT
                                                 Pass ARGUMENT to integration


            Matcher:
                    --ignore-subject EXPRESSION  Ignore subjects that match EXPRESSION as prefix
                    --pending-subject EXPRESSION Expect alive mutations in subjects that match EXPRESSION as prefix
                    --start-subject EXPRESSION   Start mutation testing at a specific subject
                    --since REVISION             Only select subjects changed since REVISION


            Selection:
                    --selection STRATEGY         Select tests via STRATEGY: auto|expression|context_map
                    --selection-path PATH        Read the coverage report from PATH


            Reporting:
                    --print-warnings             Print warnings


            Usage:
                    --usage USAGE_TYPE           License usage: opensource|commercial
          MESSAGE
        end
      end

      context 'on --debug-worker' do
        let(:arguments) { %w[run --debug-worker] }

        let(:expected_cli_config) { super().with(debug_worker: true) }

        include_examples 'CLI run'
      end

      context 'on --selection' do
        let(:arguments) { %w[run --selection context_map] }

        let(:expected_cli_config) do
          super().with(selection: Mutant::Config::Selection::DEFAULT.with(strategy: 'context_map'))
        end

        include_examples 'CLI run'
      end

      context 'on --selection-path' do
        let(:arguments) { %w[run --selection-path tmp/coverage] }

        let(:expected_cli_config) do
          super().with(selection: Mutant::Config::Selection::DEFAULT.with(path: 'tmp/coverage'))
        end

        include_examples 'CLI run'
      end

      context 'on --usage commercial' do
        let(:arguments) { %w[run --usage opensource] }

        let(:expected_cli_config) do
          super().with(usage: Mutant::Usage::Opensource.new)
        end

        include_examples 'CLI run'
      end

      context 'on absent --usage' do
        let(:arguments)     { %w[run] }
        let(:expected_exit) { false   }

        let(:load_config_config) do
          expected_cli_config.with(
            mutation: Mutant::Mutation::Config::DEFAULT.merge(expected_cli_config.mutation),
            usage:    Mutant::Usage::Unknown.new
          )
        end

        let(:expected_events) do
          [
            %i[
              record
              config
            ],
            [
              :load_config,
              { cli_config: expected_cli_config, path: expected_config_path, world: }
            ],
            [
              :bootstrap,
              Mutant::Env.empty(world, bootstrap_config)
            ],
            [
              :stderr,
              :puts,
              Mutant::Usage::Unknown::MESSAGE
            ]
          ]
        end

        include_examples 'CLI run'
      end

      context 'with valid start-subject expression' do
        let(:arguments) do
          super() + ['--start-subject', 'Foo#bar', '--start-subject', 'Foo#baz']
        end

        let(:expected_cli_config) do
          super().with(
            matcher: super().matcher.with(
              start_expressions: %w[Foo#bar Foo#baz].map(&method(:parse_expression))
            )
          )
        end

        include_examples 'CLI run'
      end

      context 'with valid pending-subject expression' do
        let(:arguments) do
          super() + ['--pending-subject', 'Foo#bar', '--pending-subject', 'Foo#baz']
        end

        let(:expected_cli_config) do
          super().with(
            matcher: super().matcher.with(
              pending: %w[Foo#bar Foo#baz].map(&method(:parse_expression))
            )
          )
        end

        include_examples 'CLI run'
      end

      context 'with valid ignore-subject expression' do
        let(:arguments) do
          super() + ['--ignore-subject', 'Foo#bar', '--ignore-subject', 'Foo#baz']
        end

        let(:expected_cli_config) do
          super().with(
            matcher: super().matcher.with(
              ignore: %w[Foo#bar Foo#baz].map(&method(:parse_expression))
            )
          )
        end

        include_examples 'CLI run'
      end

      context 'with --include option' do
        let(:arguments) do
          super() + %w[
            --include include-cli-a
            --include include-cli-b
          ]
        end

        let(:expected_cli_config) do
          super().with(
            includes: %w[
              include-cli-a
              include-cli-b
            ]
          )
        end

        include_examples 'CLI run'
      end

      context 'with --config option' do
        let(:arguments)            { super() + %w[--config shared/mutant.yml] }
        let(:expected_config_path) { 'shared/mutant.yml'                      }

        include_examples 'CLI run'
      end

      context 'with -c option' do
        let(:arguments)            { super() + %w[-c shared/mutant.yml] }
        let(:expected_config_path) { 'shared/mutant.yml'                }

        include_examples 'CLI run'
      end

      context 'with --require option' do
        let(:arguments) { super() + %w[--require require-cli] }

        let(:expected_cli_config) do
          super().with(
            requires: %w[require-cli]
          )
        end

        include_examples 'CLI run'
      end

      context 'with --env option' do
        let(:arguments) { super() + %W[--env #{argument}] }

        context 'on valid env syntax' do
          let(:argument) { 'foo=bar' }

          let(:expected_cli_config) do
            super().with(environment_variables: { 'foo' => 'bar' })
          end

          include_examples 'CLI run'
        end

        context 'on invalid env syntax' do
          let(:argument) { 'foobar' }

          it 'raises expected error' do
            expect { apply }.to raise_error(RuntimeError, 'Invalid env variable: "foobar"')
          end
        end
      end

      context 'with --jobs option' do
        let(:arguments)           { super() + %w[--jobs 12] }
        let(:expected_cli_config) { super().with(jobs: 12)  }

        include_examples 'CLI run'
      end

      context 'with --mutation-timeout option' do
        let(:arguments) { super() + %w[--mutation-timeout 10] }

        let(:expected_cli_config) do
          super().with(mutation: super().mutation.with(timeout: 10.0))
        end

        include_examples 'CLI run'
      end

      context 'with --fail-fast option' do
        let(:arguments)           { super() + %w[--fail-fast]     }
        let(:expected_cli_config) { super().with(fail_fast: true) }

        include_examples 'CLI run'
      end

      context 'with --no-fail-fast option' do
        let(:arguments)           { super() + %w[--no-fail-fast]   }
        let(:expected_cli_config) { super().with(fail_fast: false) }

        include_examples 'CLI run'
      end

      context 'with --use option' do
        let(:arguments) { super() + ['--use', 'cli-integration'] }

        let(:expected_cli_config) do
          super().with(integration: super().integration.with(name: 'cli-integration'))
        end

        include_examples 'CLI run'
      end

      context 'with --integration option' do
        let(:arguments) { super() + ['--integration', 'cli-integration'] }

        let(:expected_cli_config) do
          super().with(integration: super().integration.with(name: 'cli-integration'))
        end

        include_examples 'CLI run'
      end

      context 'with --integration-argument option' do
        let(:arguments) do
          super() + %w[
            --integration-argument cli-integration-argument-a
            --integration-argument cli-integration-argument-b
          ]
        end

        let(:expected_cli_config) do
          super().with(
            integration: super().integration.with(
              arguments: %w[
                cli-integration-argument-a
                cli-integration-argument-b
              ]
            )
          )
        end

        include_examples 'CLI run'
      end

      context 'with --since option' do
        let(:arguments) { super() + ['--since', 'reference'] }

        let(:expected_cli_config) do
          diff = Mutant::Repository::Diff.new(to: 'reference', world:)

          super().with(matcher: super().matcher.with(diffs: [diff]))
        end

        include_examples 'CLI run'
      end
    end
  end
end
