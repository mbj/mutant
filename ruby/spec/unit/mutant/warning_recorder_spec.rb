# frozen_string_literal: true

RSpec.describe Mutant::WarningRecorder do
  let(:enabled) { { deprecated: true, experimental: false } }
  let(:events)  { []                                        }
  let(:object)  { described_class.new(stderr:, warning:)    }
  let(:stderr)  { $stderr                                   }

  let(:warning) do
    categories = enabled
    log        = events

    Module.new do
      extend self

      define_singleton_method(:[], &categories.public_method(:fetch))
      define_method(:warn) { |message, category: nil| log << [message, category] }
    end
  end

  describe '#messages' do
    it 'is empty without any warnings' do
      expect(object.messages).to eql([])
    end
  end

  describe '#install' do
    def apply
      object.install
    end

    it 'returns self' do
      expect(apply).to be(object)
    end

    it 'records warnings, and still emits them' do
      apply

      warning.warn('message-a')
      warning.warn('message-b', category: nil)

      expect(object.messages).to eql(%w[message-a message-b])
      expect(events).to eql([['message-a', nil], ['message-b', nil]])
    end

    it 'only records warnings of enabled categories' do
      apply

      warning.warn('message-a', category: :deprecated)
      warning.warn('message-b', category: :experimental)

      expect(object.messages).to eql(%w[message-a])
      expect(events).to eql([['message-a', :deprecated], ['message-b', :experimental]])
    end

    context 'when a test captures the standard error stream' do
      let(:stderr) { instance_double(IO) }

      it 'emits warnings without recording them' do
        apply

        warning.warn('message')

        expect(object.messages).to eql([])
        expect(events).to eql([['message', nil]])
      end
    end

    context 'when the original method does not support categories' do
      let(:warning) do
        log = events

        Module.new do
          extend self

          define_singleton_method(:[]) { |_category| true }
          define_method(:warn) { |message| log << message }
        end
      end

      it 'does not pass the category' do
        apply

        warning.warn('message', category: :deprecated)

        expect(object.messages).to eql(%w[message])
        expect(events).to eql(%w[message])
      end
    end

    context 'when the project overrides the method' do
      let(:filter) do
        Module.new do
          def warn(message) = message.start_with?('known') ? nil : super
        end
      end

      def warn_twice
        warning.warn('known')
        warning.warn('new')
      end

      it 'records only the warnings that the project does not filter out' do
        warning.extend(filter)
        apply
        warn_twice

        expect(object.messages).to eql(%w[new])
        expect(events).to eql([['new', nil]])
      end

      it 'does not disable an override that a test installs later' do
        apply
        warning.extend(filter)
        warn_twice

        expect(object.messages).to eql(%w[new])
        expect(events).to eql([['new', nil]])
      end
    end

    context 'with the module of Ruby' do
      let(:source) do
        <<~'RUBY'
          recorder = Mutant::WarningRecorder.new(stderr: $stderr, warning: Warning).install
          warn('a')
          Warning.extend(Module.new { def warn(message, **) = message.start_with?('b') ? nil : super })
          warn('b')
          eval('def c; end; def c; end', binding, 'c.rb', 1)
          print(recorder.messages.join)
        RUBY
      end

      it 'records warnings of the application and of Ruby' do
        stdout, stderr, _status = Open3.capture3(
          RbConfig.ruby, '-w', *$LOAD_PATH.flat_map { |path| ['-I', path.to_s] }, '-rmutant', '-e', source
        )

        expect(stdout).to start_with("a\nc.rb:1: warning: method redefined")
        expect(stdout).not_to include("b\n")
        expect(stderr).to include("a\n", 'c.rb:1: warning: method redefined')
      end
    end
  end
end
