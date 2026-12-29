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
      define_singleton_method(:[], &categories.public_method(:fetch))
      define_singleton_method(:warn) { |message, category: nil| log << [message, category] }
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
          define_singleton_method(:[]) { |_category| true }
          define_singleton_method(:warn) { |message| log << message }
        end
      end

      it 'does not pass the category' do
        apply

        warning.warn('message', category: :deprecated)

        expect(object.messages).to eql(%w[message])
        expect(events).to eql(%w[message])
      end
    end
  end
end
