# frozen_string_literal: true

RSpec.describe Mutant::Bootstrap do
  let(:hooks)                { instance_double(Mutant::Hooks, mutate_node: []) }
  let(:integration)          { instance_double(Mutant::Integration)   }
  let(:integration_result)   { Mutant::Either::Right.new(integration) }
  let(:kernel)               { fake_kernel.new                        }
  let(:load_path)            { instance_double(Array, :load_path)     }
  let(:object_space)         { class_double(ObjectSpace)              }
  let(:start_expressions)    { []                                     }
  let(:subject_expressions)  { []                                     }
  let(:timer)                { instance_double(Mutant::Timer)         }

  let(:config) do
    Mutant::Config::DEFAULT.with(
      environment_variables: { 'foo' => 'bar' },
      includes:              %w[include-a include-b],
      jobs:                  1,
      matcher:               matcher_config,
      reporter:              instance_double(Mutant::Reporter),
      requires:              %w[require-a require-b]
    )
  end

  let(:env_initial) do
    Mutant::Env.empty(world, config).with(hooks:)
  end

  let(:fake_kernel) do
    Class.new do
      def require(_); end
    end
  end

  let(:matcher_config) do
    Mutant::Matcher::Config::DEFAULT.with(
      subjects:          subject_expressions,
      start_expressions:
    )
  end

  let(:coverage_artifact) do
    instance_double(Pathname, 'coverage.json', file?: false, to_s: 'coverage/coverage.json')
  end

  let(:coverage_path) do
    instance_double(Pathname, 'coverage', file?: false, join: coverage_artifact)
  end

  let(:pathname) do
    class_double(Pathname).tap do |double|
      allow(double).to receive(:new) { |value| Pathname.new(value) }
      allow(double).to receive(:new).with('coverage').and_return(coverage_path)
    end
  end

  let(:selector_events) do
    [
      {
        receiver:  world,
        selector:  :record,
        arguments: [:setup_selector],
        reaction:  { yields: [] }
      }
    ]
  end

  let(:world) do
    instance_double(
      Mutant::World,
      environment_variables: {},
      kernel:,
      load_path:,
      object_space:,
      pathname:,
      recorder:              instance_double(Mutant::Segment::Recorder),
      timer:
    )
  end

  shared_examples_for 'bootstrap call' do
    it 'performs IO in expected sequence' do
      verify_events do
        expect(apply).to eql(Mutant::Either::Right.new(expected_env))
      end
    end
  end

  describe '#call with diffs' do
    def apply
      described_class.call(env_initial)
    end

    let(:diff_a)         { instance_double(Mutant::Repository::Diff, verify: right(nil))     }
    let(:diff_b)         { instance_double(Mutant::Repository::Diff, verify: left('error'))  }
    let(:matcher_config) { Mutant::Matcher::Config::DEFAULT.with(diffs: [diff_a, diff_b])    }

    let(:raw_expectations) do
      [
        {
          receiver:  world,
          selector:  :record,
          arguments: [:bootstrap],
          reaction:  { yields: [] }
        }
      ]
    end

    it 'returns the error before loading the environment' do
      verify_events { expect(apply).to eql(left('error')) }
    end
  end

  describe '#call with tests touched since a revision' do
    def apply
      described_class.call(env_initial)
    end

    def subject_names(env) = env.subjects.map { |subject| subject.expression.syntax }

    let(:available_tests)   { [test_command, test_string]                                     }
    let(:object_space)      { class_double(ObjectSpace, each_object: [TestApp::Literal].each) }
    let(:start_expressions) { []                                                              }
    let(:test_command)      { mk_test('TestApp::Literal#command')                             }
    let(:test_string)       { mk_test('TestApp::Literal#string')                              }
    let(:touched_tests)     { []                                                              }

    let(:diff) do
      instance_double(Mutant::Repository::Diff, verify: right(nil)).tap do |diff|
        allow(diff).to receive_messages(touches_path?: true)
        allow(diff).to receive(:touches?) { |_path, lines| lines.cover?(changed_line) }
      end
    end

    let(:changed_line) { 0 }

    let(:matcher_config) do
      Mutant::Matcher::Config::DEFAULT.with(
        diffs:             [diff],
        start_expressions:,
        subjects:          [parse_expression('TestApp::Literal*')]
      )
    end

    def mk_test(syntax)
      Mutant::Test.new(expressions: [parse_expression(syntax)], id: syntax, locations: [])
    end

    before do
      allow(world).to receive(:record).and_yield
      allow(hooks).to receive_messages(run: undefined)
      allow(load_path).to receive_messages(:<< => undefined)
      allow(Mutant::Hooks).to receive_messages(load_config: right(hooks))
      allow(Mutant::Integration).to receive_messages(setup: integration_result)
      allow(integration).to receive_messages(available_tests:)

      allow(Mutant::TouchedTests)
        .to receive(:new)
        .with(diffs: [diff], tests: available_tests, world:)
        .and_return(instance_double(Mutant::TouchedTests, call: touched_tests))
    end

    it 'adds no subjects when no tests were touched' do
      expect(subject_names(apply.from_right)).to eql([])
    end

    context 'when a hook fails for a changed subject' do
      let(:changed_line) { TestApp::Literal.instance_method(:command).source_location.last }

      before { allow(hooks).to receive(:mutate_node).and_raise(Mutant::Hooks::MutateNodeError, 'some-message') }

      it 'returns the error' do
        expect(apply).to eql(left('some-message'))
      end
    end

    context 'when a test was touched' do
      let(:touched_tests) { [test_string] }

      it 'adds the subject of the test, and its mutations' do
        env = apply.from_right

        expect(subject_names(env)).to eql(%w[TestApp::Literal#string])
        expect(env.mutations).to eql(env.subjects.flat_map(&:mutations))
      end

      it 'only selects the tests of subjects that the test names' do
        allow(Mutant::Selector::Expression).to receive(:new).and_call_original
        apply

        expect(Mutant::Selector::Expression).to have_received(:new).exactly(2).times
      end

      it 'records the segment' do
        apply

        expect(world).to have_received(:record).with(:add_subjects_of_touched_tests)
      end

      context 'when the test names several subjects' do
        let(:available_tests) { [test_command, test_both] }
        let(:touched_tests)   { [test_both]               }

        let(:test_both) do
          Mutant::Test.new(
            expressions: %w[TestApp::Literal#float TestApp::Literal#string].map(&method(:parse_expression)),
            id:          'both',
            locations:   []
          )
        end

        it 'adds all of them' do
          expect(subject_names(apply.from_right)).to eql(%w[TestApp::Literal#float TestApp::Literal#string])
        end
      end

      context 'when the test is for the whole class' do
        let(:available_tests) { [test_class, test_command, test_string] }
        let(:test_class)      { mk_test('TestApp::Literal')             }
        let(:touched_tests)   { [test_class]                            }

        it 'adds the subjects without tests of their own' do
          expect(subject_names(apply.from_right)).to eql(
            %w[
              TestApp::Literal.string
              TestApp::Literal#boolean
              TestApp::Literal#float
              TestApp::Literal#symbol
              TestApp::Literal#uncovered_string
            ]
          )
        end
      end

      context 'when another subject changed' do
        let(:changed_line) { TestApp::Literal.instance_method(:command).source_location.last }

        it 'selects both in the order of the source' do
          expect(subject_names(apply.from_right)).to eql(%w[TestApp::Literal#command TestApp::Literal#string])
        end
      end

      context 'when a start subject excludes the subject of the test' do
        let(:start_expressions) { [parse_expression('Foo*')] }

        it 'does not add the subject' do
          expect(subject_names(apply.from_right)).to eql([])
        end
      end

      context 'when the start subject is the subject of the test, and other subjects changed' do
        let(:start_expressions) { [parse_expression('TestApp::Literal#string')] }

        let(:diff) do
          super().tap do |diff|
            allow(diff).to receive(:touches?) { |_path, lines|
 changed.any?(&lines.method(:cover?))
            }
          end
        end

        let(:changed) do
          %i[command uncovered_string].map { |name| TestApp::Literal.instance_method(name).source_location.last }
        end

        it 'only excludes the changed subjects before it' do
          expect(subject_names(apply.from_right)).to eql(%w[TestApp::Literal#string TestApp::Literal#uncovered_string])
        end
      end

      context 'when a hook fails for the subject' do
        before { allow(hooks).to receive(:mutate_node).and_raise(Mutant::Hooks::MutateNodeError, 'some-message') }

        it 'returns the error' do
          expect(apply).to eql(left('some-message'))
        end
      end

      context 'when generating the mutations of the subject raises an exception' do
        before do
          allow(world).to receive_messages(stderr: instance_double(IO, puts: nil))
          allow(Mutant::Mutator::Node).to receive(:mutate).and_raise(KeyError)
        end

        it 'skips the subject' do
          env = apply.from_right

          expect(subject_names(env)).to eql([])
          expect(env.skipped_subjects.map { |subject| subject.expression.syntax }).to eql(%w[TestApp::Literal#string])
        end

        it 'reports the exception once' do
          apply

          expect(world.stderr).to have_received(:puts).once
        end

        it 'only prints the start of a long backtrace' do
          backtrace = Array.new(51) { |index| "frame-#{index}" }

          allow(Mutant::Mutator::Node).to receive(:mutate).and_raise(SystemStackError, 'deep', backtrace)

          apply

          expect(world.stderr).to have_received(:puts).with(end_with("#{backtrace.first(50).join("\n")}\n"))
        end

        [SystemStackError, NotImplementedError].each do |exception|
          it "skips the subject on #{exception}" do
            allow(Mutant::Mutator::Node).to receive(:mutate).and_raise(exception)

            expect(apply.from_right.skipped_subjects.length).to be(1)
          end
        end

        context 'when the subject changed as well' do
          let(:changed_line) { TestApp::Literal.instance_method(:string).source_location.last }

          it 'reports the exception once' do
            apply

            expect(world.stderr).to have_received(:puts).once
          end

          it 'skips the subject' do
            expect(apply.from_right.skipped_subjects.length).to be(1)
          end
        end
      end
    end
  end

  describe 'with a plugin that does not load' do
    before do
      allow(world).to receive(:record).and_yield
      allow(Mutant::Hooks).to receive_messages(load_config: left('some-message'))
    end

    it 'returns the error' do
      env = Mutant::Env.empty(world, config)

      expect(described_class.call(env)).to eql(left('some-message'))
      expect(described_class.call_test(env)).to eql(left('some-message'))
    end
  end

  describe '#call' do
    let(:env_with_scopes) { env_initial }
    let(:match_warnings)  { []          }

    let(:expected_env) do
      env_with_scopes.with(
        integration:,
        selector:    Mutant::Selector::Expression.new(integration:)
      )
    end

    let(:raw_expectations) do
      [
        {
          receiver:  world,
          selector:  :record,
          arguments: [:bootstrap],
          reaction:  { yields: [] }
        },
        {
          receiver:  world,
          selector:  :record,
          arguments: [:load_hooks],
          reaction:  { yields: [] }
        },
        {
          receiver:  Mutant::Hooks,
          selector:  :load_config,
          arguments: [{ config:, kernel: }],
          reaction:  { return: right(hooks) }
        },
        {
          receiver:  world,
          selector:  :record,
          arguments: [:infect],
          reaction:  { yields: [] }
        },
        {
          receiver:  world,
          selector:  :record,
          arguments: [:hooks_env_infection_pre],
          reaction:  { yields: [] }
        },
        {
          receiver:  hooks,
          selector:  :run,
          arguments: [:env_infection_pre, { env: env_initial }]
        },
        {
          receiver:  world,
          selector:  :record,
          arguments: [:require_target],
          reaction:  { yields: [] }
        },
        {
          receiver:  world.environment_variables,
          selector:  :[]=,
          arguments: %w[foo bar]
        },
        {
          receiver:  load_path,
          selector:  :<<,
          arguments: %w[include-a]
        },
        {
          receiver:  load_path,
          selector:  :<<,
          arguments: %w[include-b]
        },
        {
          receiver:  kernel,
          selector:  :require,
          arguments: %w[require-a]
        },
        {
          receiver:  kernel,
          selector:  :require,
          arguments: %w[require-b]
        },
        {
          receiver:  world,
          selector:  :record,
          arguments: [:hooks_env_infection_post],
          reaction:  { yields: [] }
        },
        {
          receiver:  hooks,
          selector:  :run,
          arguments: [:env_infection_post, { env: env_initial }]
        },
        {
          receiver:  world,
          selector:  :record,
          arguments: [:matchable_scopes],
          reaction:  { yields: [] }
        },
        {
          receiver:  object_space,
          selector:  :each_object,
          arguments: [Module],
          reaction:  { return: object_space_modules.each }
        },
        *match_warnings,
        {
          receiver:  world,
          selector:  :record,
          arguments: [:subject_match],
          reaction:  { yields: [] }
        },
        {
          receiver:  world,
          selector:  :record,
          arguments: [:subject_select],
          reaction:  { yields: [] }
        },
        {
          receiver:  world,
          selector:  :record,
          arguments: [:mutation_generate],
          reaction:  { yields: [] }
        },
        {
          receiver:  world,
          selector:  :record,
          arguments: [:setup_integration],
          reaction:  { yields: [] }
        },
        {
          receiver:  hooks,
          selector:  :run,
          arguments: [:setup_integration_pre]
        },
        {
          receiver:  Mutant::Integration,
          selector:  :setup,
          arguments: [env_with_scopes],
          reaction:  { return: integration_result }
        },
        *selector_events,
        {
          receiver:  hooks,
          selector:  :run,
          arguments: [:setup_integration_post]
        }
      ]
    end

    def self.expect_warnings
      let(:match_warnings) do
        [
          {
            receiver:  config.reporter,
            selector:  :warn,
            arguments: [expected_warning],
            reaction:  { return: config.reporter }
          }
        ]
      end
    end

    def apply
      described_class.call(Mutant::Env.empty(world, config))
    end

    context 'when Module#name calls result in exceptions' do
      expect_warnings

      let(:object_space_modules) { [invalid_class] }

      let(:expected_warning) do
        "Object#name from: #{invalid_class} raised an error: " \
          "RuntimeError. #{Mutant::Env::SEMANTICS_MESSAGE}"
      end

      # Not really a class, but does not leak a "wrong" class
      # into later specs.
      let(:invalid_class) do
        Object.new.tap do |object|
          def object.name
            fail
          end
        end
      end

      include_examples 'bootstrap call'
    end

    context 'when Module#name calls return nil' do
      let(:anonymous_class)      { Class.new         }
      let(:object_space_modules) { [anonymous_class] }

      include_examples 'bootstrap call'
    end

    context 'when Module#name does not return a String or nil' do
      expect_warnings

      let(:object_space_modules) { [invalid_class] }

      let(:invalid_class) do
        # intentionally an object to not actually pollute object space
        Object.new.tap do |object|
          def object.name
            Object
          end
        end
      end

      let(:expected_warning) do
        "Object#name from: #{invalid_class} " \
          "returned Object. #{Mutant::Env::SEMANTICS_MESSAGE}"
      end

      include_examples 'bootstrap call'
    end

    context 'when object name cannot be parsed as expression' do
      let(:object_space_modules) { [invalid_class] }

      let(:invalid_class) do
        # intentionally an object to not actually pollute object space
        Object.new.tap do |object|
          def object.name
            'invalid expression'
          end
        end
      end

      include_examples 'bootstrap call'
    end

    context 'when scope matches expression' do
      let(:object_space_modules) do
        [TestApp::Literal, TestApp::Empty]
      end

      let(:subject_expressions) do
        object_space_modules.map(&:name).map(&method(:parse_expression))
      end

      let(:env_with_scopes) do
        env_initial.with(
          matchable_scopes: [
            Mutant::Scope.new(raw: TestApp::Empty,   expression: subject_expressions.last),
            Mutant::Scope.new(raw: TestApp::Literal, expression: subject_expressions.first)
          ]
        )
      end

      let(:scope) do
        Mutant::Scope.new(
          expression: parse_expression('TestApp::Literal'),
          raw:        TestApp::Literal
        )
      end

      let(:expected_subjects) do
        Mutant::Matcher::Scope.new(scope:).call(env_initial)
      end

      let(:expected_env) do
        super().with(
          mutations: expected_subjects.flat_map(&:mutations),
          subjects:  expected_subjects
        )
      end

      context 'without start subjects' do
        include_examples 'bootstrap call'
      end

      context 'when generating the mutations of a subject raises an exception' do
        let(:all_subjects)      { Mutant::Matcher::Scope.new(scope:).call(env_initial) }
        let(:expected_subjects) { all_subjects.drop(1)                                 }
        let(:failing_subject)   { all_subjects.first                                   }
        let(:stderr)            { instance_double(IO, :stderr, puts: nil)              }
        let(:env_with_scopes)   { super().with(skipped_subjects: [failing_subject])    }

        before do
          allow(world).to receive_messages(stderr:)
          expected_env

          allow(Mutant::Mutator::Node).to receive(:mutate).and_wrap_original do |original, **arguments|
            fail KeyError, 'some-message', %w[line-a line-b] if arguments.fetch(:node).eql?(failing_subject.node)

            original.call(**arguments)
          end
        end

        include_examples 'bootstrap call'

        it 'reports the subject and the exception' do
          verify_events { apply }

          expect(stderr).to have_received(:puts).once.with(<<~MESSAGE)
            === Mutation-Generation-Exception ===
            Mutant failed to generate the mutations of a subject, and skips it.
            This is a mutant internal issue. Please report it with the details below.

            Subject: #{failing_subject.identification}

            KeyError: some-message
            line-a
            line-b
          MESSAGE
        end
      end

      context 'when matcher configures a start subject' do
        context 'when the start subject fully excludes all subjects' do
          let(:start_expressions) { [parse_expression('Foo*')] }
          let(:expected_subjects) { []                         }

          include_examples 'bootstrap call'
        end

        context 'when the start subject partially excludes subjects' do
          let(:last_subject) do
            config = Mutant::Config::DEFAULT.with(
              jobs:     1,
              matcher:  Mutant::Matcher::Config::DEFAULT.with(subjects: subject_expressions),
              reporter: instance_double(Mutant::Reporter)
            )

            Mutant::Matcher::Scope
              .new(scope:)
              .call(Mutant::Env.empty(world, config).with(hooks:)).last
          end

          let(:start_expressions) { [last_subject.expression] }

          let(:expected_subjects) do
            [last_subject]
          end

          include_examples 'bootstrap call'
        end
      end
    end

    context 'with context map test selection' do
      let(:contents)      { JSON.dump(document)     }
      let(:root)          { '/project'              }
      let(:test_location) { 'spec/a_spec.rb:10'     }

      let(:object_space_modules) { [] }

      let(:coverage_artifact) do
        instance_double(Pathname, 'coverage.json', file?: true, read: contents, to_s: 'coverage/coverage.json')
      end

      let(:document) do
        {
          'meta'     => { 'schema_version' => '1.3', 'root' => root },
          'contexts' => [test_location],
          'coverage' => { 'lib/subject.rb' => { 'contexts' => { '0' => '1' } } }
        }
      end

      let(:expected_context_map) do
        Mutant::ContextMap.new(
          root:,
          tables: { '/project/lib/subject.rb' => { '/project/spec/a_spec.rb:10' => 1 } }
        )
      end

      let(:available_tests) do
        [Mutant::Test.new(expressions: [], id: 'test-a', locations: [test_location])]
      end

      let(:selector_events) do
        super() + [
          {
            receiver:  world,
            selector:  :parse_json,
            arguments: [contents],
            reaction:  { return: Mutant::Either::Right.new(JSON.parse(contents)) }
          }
        ]
      end

      before do
        allow(integration).to receive(:available_tests).and_return(available_tests)
      end

      let(:context_map_selector) do
        Mutant::Selector::ContextMap.new(
          context_map: expected_context_map,
          fallback:    Mutant::Selector::Expression.new(integration:),
          integration:
        )
      end

      let(:foreign_tests) do
        [Mutant::Test.new(expressions: [], id: 'test-a', locations: ['spec/elsewhere_spec.rb:1'])]
      end

      context 'when the recording names a test of this suite' do
        let(:expected_env) { super().with(selector: context_map_selector) }

        include_examples 'bootstrap call'
      end

      context 'when the recording names no test of this suite' do
        let(:available_tests) { foreign_tests }

        it 'falls back to expression based selection' do
          verify_events do
            expect(apply).to eql(Mutant::Either::Right.new(expected_env))
          end
        end
      end

      context 'when the strategy is named explicitly' do
        let(:config) do
          super().with(selection: Mutant::Config::Selection::DEFAULT.with(strategy: 'context_map'))
        end

        context 'when the recording names a test of this suite' do
          let(:expected_env) { super().with(selector: context_map_selector) }

          include_examples 'bootstrap call'
        end

        context 'when the recording names no test of this suite' do
          let(:available_tests) { foreign_tests }

          let(:raw_expectations) do
            super().reject { |expectation| expectation.fetch(:arguments).eql?([:setup_integration_post]) }
          end

          it 'fails with an explanation' do
            verify_events do
              expect(apply.from_left).to include(
                'The coverage recording names no test that this suite runs',
                'Record it again from the project root'
              )
            end
          end
        end
      end

      context 'when the expression strategy is named explicitly' do
        let(:config) do
          super().with(selection: Mutant::Config::Selection::DEFAULT.with(strategy: 'expression'))
        end

        let(:selector_events) { [] }

        it 'never reads the recording' do
          verify_events do
            expect(apply).to eql(Mutant::Either::Right.new(expected_env))
          end
        end
      end
    end
  end

  describe '#call_test' do
    def apply
      described_class.call_test(env_initial)
    end

    context 'when integration setup fails' do
      let(:integration_result) { Mutant::Either::Left.new('integration setup failed') }

      let(:raw_expectations) do
        [
          {
            receiver:  world,
            selector:  :record,
            arguments: [:bootstrap],
            reaction:  { yields: [] }
          },
          {
            receiver:  world,
            selector:  :record,
            arguments: [:load_hooks],
            reaction:  { yields: [] }
          },
          {
            receiver:  Mutant::Hooks,
            selector:  :load_config,
            arguments: [{ config:, kernel: }],
            reaction:  { return: right(hooks) }
          },
          {
            receiver:  world,
            selector:  :record,
            arguments: [:infect],
            reaction:  { yields: [] }
          },
          {
            receiver:  world,
            selector:  :record,
            arguments: [:hooks_env_infection_pre],
            reaction:  { yields: [] }
          },
          {
            receiver:  hooks,
            selector:  :run,
            arguments: [:env_infection_pre, { env: env_initial }]
          },
          {
            receiver:  world,
            selector:  :record,
            arguments: [:require_target],
            reaction:  { yields: [] }
          },
          {
            receiver:  world.environment_variables,
            selector:  :[]=,
            arguments: %w[foo bar]
          },
          {
            receiver:  load_path,
            selector:  :<<,
            arguments: %w[include-a]
          },
          {
            receiver:  load_path,
            selector:  :<<,
            arguments: %w[include-b]
          },
          {
            receiver:  kernel,
            selector:  :require,
            arguments: %w[require-a]
          },
          {
            receiver:  kernel,
            selector:  :require,
            arguments: %w[require-b]
          },
          {
            receiver:  world,
            selector:  :record,
            arguments: [:hooks_env_infection_post],
            reaction:  { yields: [] }
          },
          {
            receiver:  hooks,
            selector:  :run,
            arguments: [:env_infection_post, { env: env_initial }]
          },
          {
            receiver:  world,
            selector:  :record,
            arguments: [:setup_integration],
            reaction:  { yields: [] }
          },
          {
            receiver:  hooks,
            selector:  :run,
            arguments: [:setup_integration_pre]
          },
          {
            receiver:  Mutant::Integration,
            selector:  :setup,
            arguments: [env_initial],
            reaction:  { return: integration_result }
          }
          # NOTE: setup_selector and setup_integration_post should NOT run on failure
        ]
      end

      it 'does not call setup_integration_post hook' do
        verify_events do
          expect(apply).to eql(Mutant::Either::Left.new('integration setup failed'))
        end
      end
    end

    let(:expected_env) do
      env_initial.with(
        integration:,
        selector:    Mutant::Selector::Expression.new(integration:)
      )
    end

    let(:raw_expectations) do
      [
        {
          receiver:  world,
          selector:  :record,
          arguments: [:bootstrap],
          reaction:  { yields: [] }
        },
        {
          receiver:  world,
          selector:  :record,
          arguments: [:load_hooks],
          reaction:  { yields: [] }
        },
        {
          receiver:  Mutant::Hooks,
          selector:  :load_config,
          arguments: [{ config:, kernel: }],
          reaction:  { return: right(hooks) }
        },
        {
          receiver:  world,
          selector:  :record,
          arguments: [:infect],
          reaction:  { yields: [] }
        },
        {
          receiver:  world,
          selector:  :record,
          arguments: [:hooks_env_infection_pre],
          reaction:  { yields: [] }
        },
        {
          receiver:  hooks,
          selector:  :run,
          arguments: [:env_infection_pre, { env: env_initial }]
        },
        {
          receiver:  world,
          selector:  :record,
          arguments: [:require_target],
          reaction:  { yields: [] }
        },
        {
          receiver:  world.environment_variables,
          selector:  :[]=,
          arguments: %w[foo bar]
        },
        {
          receiver:  load_path,
          selector:  :<<,
          arguments: %w[include-a]
        },
        {
          receiver:  load_path,
          selector:  :<<,
          arguments: %w[include-b]
        },
        {
          receiver:  kernel,
          selector:  :require,
          arguments: %w[require-a]
        },
        {
          receiver:  kernel,
          selector:  :require,
          arguments: %w[require-b]
        },
        {
          receiver:  world,
          selector:  :record,
          arguments: [:hooks_env_infection_post],
          reaction:  { yields: [] }
        },
        {
          receiver:  hooks,
          selector:  :run,
          arguments: [:env_infection_post, { env: env_initial }]
        },
        {
          receiver:  world,
          selector:  :record,
          arguments: [:setup_integration],
          reaction:  { yields: [] }
        },
        {
          receiver:  hooks,
          selector:  :run,
          arguments: [:setup_integration_pre]
        },
        {
          receiver:  Mutant::Integration,
          selector:  :setup,
          arguments: [env_initial],
          reaction:  { return: integration_result }
        },
        *selector_events,
        {
          receiver:  hooks,
          selector:  :run,
          arguments: [:setup_integration_post]
        }
      ]
    end

    include_examples 'bootstrap call'
  end
end
