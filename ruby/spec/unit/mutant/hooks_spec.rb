# frozen_string_literal: true

RSpec.shared_examples 'frozen hook map' do |transform: nil|
  let(:map) do
    if transform
      apply.public_send(transform).map
    else
      apply.map
    end
  end

  it 'freezes map' do
    expect(map.frozen?).to be(true)
  end

  it 'freezes map values' do
    expect(map.values.all?(&:frozen?)).to be(true)
  end
end

RSpec.shared_context 'unknown hook name' do
  context 'unknown hook name' do
    let(:name) { :unknown_hook }

    it 'raises expected error' do
      expect { apply }.to raise_error(
        Mutant::Hooks::UnknownHook,
        'Unknown hook :unknown_hook'
      )
    end
  end
end

RSpec.describe Mutant::Hooks do
  let(:source) do
    <<~'RUBY'
      hooks.register(:mutation_insert_pre) do |mutation:|
        mutation << [__FILE__, __LINE__]
      end
    RUBY
  end

  describe '.assert_name' do
    def apply
      described_class.assert_name(name)
    end

    context 'on existing name' do
      let(:name) { :mutation_insert_pre }

      it 'returns self' do
        expect(apply).to be(described_class)
      end
    end

    include_context 'unknown hook name'
  end

  describe '.empty' do
    def apply
      described_class.empty
    end

    it 'returns empty hooks' do
      expect(apply).to eql(described_class::Builder.new.to_hooks)
    end

    include_examples 'frozen hook map'
  end

  describe '#merge' do
    def apply
      subject.merge(other)
    end

    let(:yields)  { [] }
    let(:block_a) { ->(_) { yields << :block_a } }
    let(:block_b) { ->(_) { yields << :block_b } }

    subject do
      builder = described_class::Builder.new
      builder.register(:mutation_insert_pre, &block_a)
      builder.to_hooks
    end

    let(:other) do
      builder = described_class::Builder.new
      builder.register(:mutation_insert_pre, &block_b)
      builder.to_hooks
    end

    it 'returns hooks equivalent to merged registration sequence' do
      apply.run(:mutation_insert_pre, foo: nil)

      expect(yields).to eql(%i[block_a block_b])
    end

    include_examples 'frozen hook map'
  end

  describe '#run' do
    let(:name)    { :mutation_insert_pre            }
    let(:payload) { instance_double('Some Payload') }

    subject do
      described_class.empty
    end

    def apply
      subject.run(name, foo: payload)
    end

    include_context 'unknown hook name'

    context 'on valid hook name' do
      context 'without registered hook' do
        it 'returns self' do
          expect(apply).to be(subject)
        end
      end

      context 'on registered hooks' do
        let(:yields) { [] }

        subject do
          builder = described_class::Builder.new

          builder.register(name, &yields.method(:<<))
          builder.register(name, &yields.method(:<<))

          builder.to_hooks
        end

        it 'calls registered block with payload' do
          expect { apply }
            .to change(yields, :to_a)
            .from([])
            .to([{ foo: payload }, { foo: payload }])
        end
      end
    end
  end

  describe '#mutate_node' do
    let(:mutation) { s(:self)                                                         }
    let(:node)     { s(:true)                                                         }
    let(:subject)  { instance_double(Mutant::Subject, identification: 'some-subject') }

    def hooks(*blocks)
      blocks.reduce(described_class::Builder.new) { |builder, block| builder.register(:mutate_node, &block) }.to_hooks
    end

    def apply(*blocks)
      hooks(*blocks).mutate_node(node:, subject:)
    end

    def error(*blocks)
      apply(*blocks)
    rescue described_class::MutateNodeError => error
      error.message
    end

    def message(block, reason)
      <<~MESSAGE
        A `mutate_node` hook failed: #{reason}

        Hook:    #{block.inspect}
        Subject: some-subject
        Node:    s(:true)
      MESSAGE
    end

    it 'returns the mutations of all hooks' do
      expect(apply(->(**) { [mutation] }, ->(**) { [] }, ->(**) { [s(:false)] })).to eql([mutation, s(:false)])
    end

    it 'passes the node and the subject' do
      payloads = []
      apply(->(**payload) { payloads << payload; [] })

      expect(payloads).to eql([{ node:, subject: }])
    end

    it 'fails when a hook returns the node' do
      block = ->(**) { [mutation, s(:true)] }

      expect(error(block)).to eql(message(block, 'it returned the node itself, which is not a mutation'))
    end

    it 'fails when a hook does not return an array' do
      block = ->(**) {}

      expect(error(block)).to eql(message(block, 'it returned nil instead of an array of nodes'))
    end

    it 'fails when a hook returns something else than nodes' do
      block = ->(**) { [mutation, :foo] }

      expect(error(block)).to eql(message(block, 'it returned [s(:self), :foo] instead of an array of nodes'))
    end

    [KeyError, LoadError].each do |exception|
      it "fails when a hook raises a #{exception}" do
        lines = Array.new(21) { |index| "line-#{index}" }
        block = ->(**) { fail exception, 'some-message', lines }

        expect(error(block)).to eql(
          message(block, ["it raised #{exception}: some-message", *lines.first(20)].join("\n"))
        )
      end
    end
  end

  describe '.load_pathname' do
    def apply
      described_class.load_pathname(pathname)
    end

    let(:pathname) do
      instance_double(
        Pathname,
        read: source,
        to_s: 'example.rb'
      )
    end

    it 'allows to capture hooks' do
      payload = []

      apply.run(:mutation_insert_pre, mutation: payload)

      expect(payload).to eql([['example.rb', 2]])
    end

    include_examples 'frozen hook map'
  end

  describe '.load_config' do
    def apply
      described_class.load_config(config:, kernel:)
    end

    let(:config)  { Mutant::Config::DEFAULT.with(hooks: paths, plugins:)                 }
    let(:kernel)  { class_double(Kernel, require: true)                                  }
    let(:paths)   { %w[example-a.rb example-b.rb].map { |name| hook_path(name) }         }
    let(:plugins) { []                                                                   }

    def hook_path(name)
      instance_double(Pathname, read: source, to_s: name)
    end

    def events
      [].tap { |events| apply.from_right.run(:mutation_insert_pre, mutation: events) }
    end

    it 'loads hooks in sequence' do
      expect(events).to eql([['example-a.rb', 2], ['example-b.rb', 2]])
    end

    it 'loads no plugin' do
      apply

      expect(kernel).to_not have_received(:require)
    end

    context 'with plugins' do
      let(:plugins) { %w[foo-bar foo_foo] }

      def plugin(name)
        Module.new do
          define_singleton_method(:register) do |hooks|
            hooks.register(:mutation_insert_pre) { |mutation:| mutation << name }
          end
        end
      end

      before do
        stub_const('Mutant::Plugin::FooBar', plugin('foo-bar'))
        stub_const('Mutant::Plugin::FooFoo', plugin('foo_foo'))
      end

      it 'registers the plugins in sequence, before the hook files' do
        expect(events).to eql(['foo-bar', 'foo_foo', ['example-a.rb', 2], ['example-b.rb', 2]])
      end

      it 'requires the plugins' do
        apply

        expect(kernel).to have_received(:require).with('mutant/plugin/foo-bar').ordered
        expect(kernel).to have_received(:require).with('mutant/plugin/foo_foo').ordered
      end
    end

    context 'when the gem of a plugin is not installed' do
      let(:exception) { LoadError.new('some-load-error') }
      let(:plugins)   { %w[foo]                          }

      before { allow(kernel).to receive(:require).and_raise(exception) }

      it 'returns an error' do
        expect(apply).to eql(left(<<~MESSAGE))
          Unable to load plugin mutant-foo:
          #{exception.inspect}
          You may have to install the gem mutant-foo!
        MESSAGE
      end
    end

    context 'when a plugin does not define its module' do
      let(:plugins) { %w[kernel] }

      it 'returns an error, and does not take a toplevel constant for it' do
        expect(apply.from_left).to match(<<~'MESSAGE'.then { |text| /\A#{text}\z/ })
          Unable to load plugin mutant-kernel:
          #<NameError: .*>
          This is a bug in the plugin you have to report\.
          The plugin is supposed to define Mutant::Plugin::Kernel!
        MESSAGE
      end
    end
  end
end

RSpec.describe Mutant::Hooks::Builder do
  subject { described_class.new }

  let(:block)  { ->(payload) { yields << payload } }
  let(:yields) { []                                }

  describe '#register' do
    def apply
      subject.register(name, &block)
    end

    context 'known hook name' do
      let(:name) { :mutation_insert_pre }

      it 'registers hook' do
        apply.to_hooks.run(name, foo: nil)

        expect(yields).to eql([{ foo: nil }])
      end

      it 'returns self' do
        expect(apply).to be(subject)
      end

      include_examples 'frozen hook map', transform: :to_hooks
    end

    include_context 'unknown hook name'
  end
end
