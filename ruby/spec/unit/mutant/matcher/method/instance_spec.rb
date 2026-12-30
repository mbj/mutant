# frozen_string_literal: true

RSpec.describe Mutant::Matcher::Method::Instance, '#call' do
  subject { object.call(env) }

  let(:base)          { TestApp::InstanceMethodTests                             }
  let(:method)        { scope.raw.instance_method(method_name)                   }
  let(:method_arity)  { 0                                                        }
  let(:method_name)   { :foo                                                     }
  let(:object)        { described_class.new(scope:, target_method: method) }
  let(:source_path)   { MutantSpec::ROOT.join('test_app/lib/test_app.rb')        }
  let(:type)          { :def                                                     }

  let(:config) do
    Mutant::Config::DEFAULT.with(mutation: Mutant::Mutation::Config::DEFAULT)
  end

  let(:world) do
    instance_double(
      Mutant::World,
      pathname: Pathname
    )
  end

  let(:env) do
    instance_double(
      Mutant::Env,
      config:,
      hooks:  Mutant::Hooks.empty,
      parser: Fixtures::TEST_ENV.parser,
      world:
    )
  end

  def name
    node.children.fetch(0)
  end

  def arguments
    node.children.fetch(1)
  end

  context 'when method is defined inside file that does not end with .rb' do
    let(:scope)           do
      Mutant::Scope.new(
        expression: instance_double(Mutant::Expression),
        raw:        base::WithMemoizer
      )
    end

    let(:source_location) { [file, instance_double(Integer)] }
    let(:file)            { 'example.erb'                    }
    let(:method_owner) { Module.new { def some_method; end } }

    let(:method) do
      instance_double(
        Method,
        name:            :some_method,
        owner:           method_owner,
        source_location:
      )
    end

    let(:expected_warnings) do
      [
        "#{method} does not have a valid source location, unable to emit subject"
      ]
    end

    include_examples 'skipped candidate'
  end

  context 'when method is defined inside of a file removed by a diff filter' do
    let(:config)            { super().with(matcher: super().matcher.with(diffs:)) }
    let(:diff_a)            { instance_double(Mutant::Repository::Diff, :diff_a)        }
    let(:diff_a_touches?)   { false                                                     }
    let(:diff_b)            { instance_double(Mutant::Repository::Diff, :diff_b)        }
    let(:diff_b_touches?)   { false                                                     }
    let(:diffs)             { []                                                        }
    let(:expected_warnings) { []                                                        }
    let(:method_line)       { 13                                                        }
    let(:method_name)       { :bar                                                      }

    let(:scope)             do
      Mutant::Scope.new(
        expression: instance_double(Mutant::Expression),
        raw:        base::WithMemoizer
      )
    end

    before do
      allow(diff_a).to receive(:touches_path?).with(source_path).and_return(diff_a_touches?)
      allow(diff_b).to receive(:touches_path?).with(source_path).and_return(diff_b_touches?)
    end

    context 'on absent diff filter' do
      include_examples 'a method matcher'
    end

    context 'on single diff filter' do
      let(:diffs) { [diff_a] }

      context 'on not touching that diff' do
        include_examples 'skipped candidate'
      end

      context 'on touching that diff' do
        let(:diff_a_touches?) { true }

        include_examples 'a method matcher'
      end
    end

    context 'on multiple diff filter' do
      let(:diffs) { [diff_a, diff_b] }

      context 'on not touching any of the diffs' do
        include_examples 'skipped candidate'
      end

      context 'on touching the first diff' do
        let(:diff_a_touches?) { true }

        include_examples 'a method matcher'
      end

      context 'on touching the last diff' do
        let(:diff_b_touches?) { true }

        include_examples 'a method matcher'
      end

      context 'on touching both diffs' do
        let(:diff_a_touches?) { true }
        let(:diff_b_touches?) { true }

        include_examples 'a method matcher'
      end
    end
  end

  context 'when method is defined inside eval' do
    let(:scope) do
      Mutant::Scope.new(
        expression: instance_double(Mutant::Expression),
        raw:        base::WithMemoizer
      )
    end

    let(:method) { scope.raw.instance_method(:boz) }

    let(:expected_warnings) do
      [
        "#{method} does not have a valid source location, unable to emit subject"
      ]
    end

    include_examples 'skipped candidate'
  end

  context 'when method is defined without source location' do
    let(:scope) do
      Mutant::Scope.new(
        expression: instance_double(Mutant::Expression),
        raw:        Module
      )
    end

    let(:method) { scope.raw.instance_method(:object_id) }

    let(:expected_warnings) do
      [
        "#{method} does not have a valid source location, unable to emit subject"
      ]
    end

    include_examples 'skipped candidate'
  end

  context 'in module eval' do
    let(:scope) do
      Mutant::Scope.new(
        expression: instance_double(Mutant::Expression),
        raw:        base::InModuleEval
      )
    end

    let(:expected_warnings) do
      [
        "#{method} is dynamically defined in a closure, unable to emit subject"
      ]
    end

    include_examples 'skipped candidate'
  end

  context 'in class eval' do
    let(:scope) do
      Mutant::Scope.new(
        expression: instance_double(Mutant::Expression),
        raw:        base::InClassEval
      )
    end

    let(:expected_warnings) do
      [
        "#{method} is dynamically defined in a closure, unable to emit subject"
      ]
    end

    include_examples 'skipped candidate'
  end

  context 'when method is defined once' do
    let(:method_name) { :bar }

    let(:scope)       do
      Mutant::Scope.new(
        expression: instance_double(Mutant::Expression),
        raw:        base::WithMemoizer
      )
    end

    let(:method_line) { 13 }

    it_behaves_like 'a method matcher'

    let(:constant_scope) do
      Mutant::Context::ConstantScope::Module.new(
        const:      s(:const, nil, :TestApp),
        descendant: Mutant::Context::ConstantScope::Module.new(
          const:      s(:const, nil, :InstanceMethodTests),
          descendant: Mutant::Context::ConstantScope::Module.new(
            const:      s(:const, nil, :WithMemoizer),
            descendant: Mutant::Context::ConstantScope::None.new
          )
        )
      )
    end

    let(:context) do
      Mutant::Context.new(
        constant_scope:,
        scope:,
        source_path:    MutantSpec::ROOT.join('test_app', 'lib', 'test_app.rb')
      )
    end

    let(:expected_subjects) do
      [
        Mutant::Subject::Method::Instance.new(
          config:     Mutant::Subject::Config::DEFAULT,
          context:,
          node:       s(:def, :bar, s(:args), nil),
          visibility: expected_visibility
        )
      ]
    end

    %i[public protected private].each do |visibility|
      context 'with %s visibility' % visibility do
        let(:expected_visibility) { visibility }

        before { context.scope.raw.__send__(visibility, method_name) }

        it 'returns expected subjects' do
          expect(subject).to eql(expected_subjects)
        end
      end
    end
  end

  context 'when method is defined once with a memoizer' do
    let(:scope) do
      Mutant::Scope.new(
        expression: instance_double(Mutant::Expression),
        raw:        base::WithMemoizer
      )
    end

    let(:method_line) { 15 }

    it_behaves_like 'a method matcher'
  end

  context 'when method is exposed via module_function' do
    let(:scope) do
      Mutant::Scope.new(
        expression: instance_double(Mutant::Expression),
        raw:        base::WithModuleFunction
      )
    end

    let(:method_line) { 8 }
    let(:source_path) { MutantSpec::ROOT.join('test_app/lib/test_app/module_function.rb') }

    it_behaves_like 'a method matcher'

    it 'returns a module function subject' do
      expect(subject.first).to be_instance_of(Mutant::Subject::Method::Instance::ModuleFunction)
    end

    it 'returns private visibility' do
      expect(subject.first.visibility).to be(:private)
    end
  end

  %i[WithSignedModuleFunction WithSignedMethodAsModuleFunction].each do |name|
    context "when a method with a sorbet signature is exposed via module_function in #{name}" do
      let(:scope) do
        Mutant::Scope.new(
          expression: instance_double(Mutant::Expression),
          raw:        base.const_get(name)
        )
      end

      it 'returns a module function subject' do
        expect(subject.first).to be_instance_of(Mutant::Subject::Method::Instance::ModuleFunction)
      end
    end
  end

  context 'when module_function copy is made private' do
    let(:scope) do
      Mutant::Scope.new(
        expression: instance_double(Mutant::Expression),
        raw:        base::WithPrivateClassMethodModuleFunction
      )
    end

    it 'returns a plain instance subject' do
      expect(subject.first).to be_instance_of(Mutant::Subject::Method::Instance)
    end
  end

  context 'when module extends itself' do
    let(:scope) do
      Mutant::Scope.new(
        expression: instance_double(Mutant::Expression),
        raw:        base::WithExtendSelf
      )
    end

    it 'returns a plain instance subject' do
      expect(subject.first).to be_instance_of(Mutant::Subject::Method::Instance)
    end
  end

  context 'when private method has a separately defined singleton method' do
    let(:scope) do
      Mutant::Scope.new(
        expression: instance_double(Mutant::Expression),
        raw:        base::WithSeparateSingletonMethod
      )
    end

    it 'returns a plain instance subject' do
      expect(subject.first).to be_instance_of(Mutant::Subject::Method::Instance)
    end
  end

  context 'when private method has no singleton method' do
    let(:method_name) { :bar }

    let(:scope) do
      Mutant::Scope.new(
        expression: instance_double(Mutant::Expression),
        raw:        base::WithMemoizer
      )
    end

    before { scope.raw.__send__(:private, method_name) }
    after  { scope.raw.__send__(:public, method_name) }

    it 'returns a plain instance subject' do
      expect(subject.first).to be_instance_of(Mutant::Subject::Method::Instance)
    end
  end

  context 'when method is defined multiple times' do
    context 'on different lines' do
      let(:scope) do
        Mutant::Scope.new(
          expression: instance_double(Mutant::Expression),
          raw:        base::DefinedMultipleTimes::DifferentLines
        )
      end

      let(:method_line)  { 24                                         }
      let(:method_arity) { 1                                          }

      it_behaves_like 'a method matcher'
    end

    context 'on the same line' do
      let(:scope)        do
        Mutant::Scope.new(
          expression: instance_double(Mutant::Expression),
          raw:        base::DefinedMultipleTimes::SameLineSameScope
        )
      end

      let(:method_line)  { 29                                            }
      let(:method_arity) { 1                                             }

      it_behaves_like 'a method matcher'
    end

    context 'on the same line with different scope' do
      let(:scope)        do
        Mutant::Scope.new(
          expression: instance_double(Mutant::Expression),
          raw:        base::DefinedMultipleTimes::SameLineDifferentScope
        )
      end

      let(:method_line)  { 33                                                 }
      let(:method_arity) { 1                                                  }

      it_behaves_like 'a method matcher'
    end
  end

  context 'with sorbet signature' do
    let(:scope)        do
      Mutant::Scope.new(
        expression: instance_double(Mutant::Expression),
        raw:        base::WithSignature
      )
    end

    let(:method_line)  { 116                 }
    let(:method_arity) { 0                   }

    it_behaves_like 'a method matcher'
  end

  context 'on delegate class' do
    let(:scope)        do
      Mutant::Scope.new(
        expression: instance_double(Mutant::Expression),
        raw:        TestApp::DelegateTest
      )
    end

    let(:method_line)  { 134                   }
    let(:method_arity) { 0                     }

    it_behaves_like 'a method matcher'
  end

  context 'on inline disabled method' do
    let(:scope) do
      Mutant::Scope.new(
        expression: instance_double(Mutant::Expression),
        raw:        TestApp::InlineDisabled
      )
    end

    let(:method_line)  { 148                     }
    let(:method_arity) { 0                       }

    it_behaves_like 'a method matcher' do
      it 'returns disabled inline config' do
        expect(mutation_subject.config.inline_disable).to be(true)
      end

      it 'passes the hooks to the mutation config' do
        hooks = Mutant::Hooks::Builder.new.register(:mutate_node, &:itself).to_hooks
        allow(env).to receive_messages(hooks:)

        expect(mutation_subject.config.mutation).to eql(config.mutation.with(hooks:))
      end
    end
  end

  context 'when a public prepended wrapper surrounds a private method' do
    let(:method) { scope.raw.instance_method(method_name).super_method }

    let(:scope) do
      Mutant::Scope.new(
        expression: instance_double(Mutant::Expression),
        raw:        TestApp::PrependedWrapperTests::WithPrivateMethod
      )
    end

    it 'returns the visibility of the method defined on the scope' do
      expect(subject.first.visibility).to be(:private)
    end
  end

  context 'when module_function singleton copy has a prepended wrapper' do
    let(:scope) do
      Mutant::Scope.new(
        expression: instance_double(Mutant::Expression),
        raw:        TestApp::PrependedWrapperTests::WithModuleFunction
      )
    end

    it 'returns a module function subject' do
      expect(subject.first).to be_instance_of(Mutant::Subject::Method::Instance::ModuleFunction)
    end
  end

  context 'when a protected prepended wrapper surrounds a public method' do
    let(:method) { scope.raw.instance_method(method_name).super_method }

    let(:scope) do
      Mutant::Scope.new(
        expression: instance_double(Mutant::Expression),
        raw:        TestApp::PrependedWrapperTests::WithPublicMethod
      )
    end

    it 'returns the visibility of the method defined on the scope' do
      expect(subject.first.visibility).to be(:public)
    end
  end

  context 'when module_function instance copy is public behind a private prepended wrapper' do
    let(:method) { scope.raw.instance_method(method_name).super_method }

    let(:scope) do
      Mutant::Scope.new(
        expression: instance_double(Mutant::Expression),
        raw:        TestApp::PrependedWrapperTests::WithPublicModuleFunction
      )
    end

    it 'returns a plain instance subject' do
      expect(subject.first).to be_instance_of(Mutant::Subject::Method::Instance)
    end
  end

  context 'when module_function singleton copy is private behind a public prepended wrapper' do
    let(:scope) do
      Mutant::Scope.new(
        expression: instance_double(Mutant::Expression),
        raw:        TestApp::PrependedWrapperTests::WithPrivateModuleFunctionCopy
      )
    end

    it 'returns a plain instance subject' do
      expect(subject.first).to be_instance_of(Mutant::Subject::Method::Instance)
    end
  end
end
