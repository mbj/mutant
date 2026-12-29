# frozen_string_literal: true

RSpec.describe(
  Mutant::Matcher::Method.const_get(:Evaluator),
  '#source_location',
  mutant_expression: 'Mutant::Matcher::Method'
) do
  subject { object.__send__(:source_location) }

  let(:object) { Class.new(described_class).new(scope: nil, target_method:, env:) }
  let(:env)    { nil }
  let(:target_method) { owner.instance_method(:foo).super_method }
  let(:receiver) { owner.new }

  let(:owner) do
    Class.new do
      extend T::Sig

      sig { returns(Integer) }
      def foo
        42
      end
    end
  end

  let(:wrapper) do
    Module.new do
      def foo
        @foo ||= super
      end
    end
  end

  before do
    owner.prepend(wrapper)
  end

  it 'resolves the implementation behind a signed prepended method' do
    expect(subject.first).to eql(__FILE__)
  end

  it 'keeps the prepended wrapper installed' do
    subject

    expect(owner.instance_method(:foo).owner).to be(wrapper)
    expect(receiver.foo).to be(42)
  end

  context 'when the signature has already been resolved' do
    before { receiver.foo }

    it 'resolves the implementation' do
      expect(subject.first).to eql(__FILE__)
    end
  end

  context 'with multiple prepended wrappers' do
    let(:target_method) { owner.instance_method(:foo).super_method.super_method }

    before do
      receiver.foo
      owner.prepend(Module.new do
        def foo
          super + 1
        end
      end)
    end

    it 'finds the signature registered on an inner wrapper' do
      expect(subject.first).to eql(__FILE__)
    end
  end

  context 'with a signed singleton method' do
    let(:owner) { receiver.singleton_class }

    let(:receiver) do
      Class.new do
        extend T::Sig

        sig { returns(Integer) }
        def self.foo
          42
        end
      end
    end

    it 'resolves the singleton implementation' do
      expect(subject.first).to eql(__FILE__)
    end
  end

  context 'when the wrapper has a signature too' do
    let(:wrapper) do
      Module.new do
        extend T::Sig

        sig { returns(Integer) }
        def foo
          super + 1
        end
      end
    end

    let(:implementation) { [__FILE__, __LINE__ + 7] }

    let(:owner) do
      Class.new do
        extend T::Sig

        sig { returns(Integer) }
        def foo
          42
        end
      end
    end

    it 'resolves the implementation' do
      expect(subject).to eql(implementation)
    end

    it 'resolves the implementation each time' do
      object.__send__(:source_location)

      expect(subject).to eql(implementation)
    end

    context 'when the signatures have already been resolved' do
      before { receiver.foo }

      it 'resolves the implementation' do
        expect(subject).to eql(implementation)
      end
    end
  end

  context 'without a wrapper, when the signature has already been resolved' do
    let(:target_method)  { owner.instance_method(:foo) }
    let(:implementation) { [__FILE__, __LINE__ + 7] }

    let(:owner) do
      Class.new do
        extend T::Sig

        sig { returns(Integer) }
        def foo
          42
        end
      end
    end

    let(:wrapper) { Module.new }

    before { receiver.foo }

    it 'resolves the implementation' do
      expect(subject).to eql(implementation)
    end
  end

  context 'when the method has an alias' do
    let(:target_method) { owner.instance_method(:foo) }
    let(:wrapper)       { Module.new                  }

    before { owner.alias_method(:bar, :foo) }

    it 'still allows to call the alias' do
      expect(subject.first).to eql(__FILE__)
      expect(receiver.bar).to be(42)
    end

    it 'does not search for the original of the alias' do
      object = Class.new(described_class).new(scope: nil, target_method: owner.instance_method(:bar), env: nil)

      expect(object.__send__(:source_location)).to eql(owner.instance_method(:bar).source_location)
    end
  end

  context 'when another class with the same method shares the wrapper' do
    let(:env) do
      instance_double(Mutant::Env, world: instance_double(Mutant::World, object_space: ObjectSpace))
    end

    let(:other) do
      Class.new do
        extend T::Sig

        sig { returns(Integer) }
        def foo
          43
        end

        sig { returns(Integer) }
        def bar
          44
        end
      end
    end

    let(:lines) { { owner => 20, other => __LINE__ - 11 } }

    before do
      other.prepend(wrapper)
      other.new.bar
      [other.new, receiver].each(&:foo)
    end

    def location(target_method)
      Class.new(described_class).new(scope: nil, target_method:, env:).__send__(:source_location)
    end

    it 'resolves the implementation of each class' do
      lines.each do |klass, line|
        expect(location(klass.instance_method(:foo).super_method)).to eql([__FILE__, line])
      end
    end

    it 'does not resolve the wrapper to an implementation' do
      method = wrapper.instance_method(:foo)

      expect(location(method)).to eql(method.source_location)
    end

    it 'resolves nothing when there are several candidates' do
      signature = T::Private::Methods.signature_for_method(wrapper.instance_method(:foo)).dup
      original  = other.instance_method(:foo).super_method

      signatures = [signature.method, Class.new { def foo; end }.instance_method(:foo)].map do |method|
        instance_double(T::Private::Methods::Signature, method:, method_name: :foo, owner: other)
      end

      allow(env.world).to receive_messages(object_space: class_double(ObjectSpace, each_object: signatures))

      expect(location(original)).to be(nil)
    end
  end

  context 'when only the wrapper has a signature' do
    let(:owner) do
      Class.new do
        def foo
          42
        end
      end
    end

    let(:wrapper) do
      Module.new do
        extend T::Sig

        sig { returns(Integer) }
        def foo
          super + 1
        end
      end
    end

    it 'does not use the wrapper implementation as the subject' do
      expect(subject).to eql(target_method.source_location)
    end
  end
end
