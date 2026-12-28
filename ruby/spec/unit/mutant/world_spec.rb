# frozen_string_literal: true

RSpec.describe Mutant::World do
  subject do
    Mutant::WORLD
  end

  describe '#inspect' do
    def apply
      subject.inspect
    end

    it 'returns expected value' do
      expect(apply).to eql('#<Mutant::World>')
    end

    it 'is frozen' do
      expect(apply.frozen?).to be(true)
    end

    it 'is idempotent' do
      expect(apply).to be(apply)
    end
  end

  describe '#record' do
    subject do
      super().with(
        recorder:
      )
    end

    def apply
      subject.record(name, &block)
    end

    let(:block)  { -> { result }           }
    let(:name)   { :test_name              }
    let(:result) { instance_double(Object) }

    let(:recorder) do
      instance_double(Mutant::Segment::Recorder)
    end

    before do
      allow(recorder).to receive(:record) do |observed_name, &block|
        expect(observed_name).to be(name)
        block.call
      end
    end

    it 'records segment' do
      expect(apply).to be(result)
    end
  end

  describe '#capture_command' do
    def apply
      subject.capture_command(command)
    end

    let(:open3)   { class_double(Open3)              }
    let(:stdout)  { instance_double(String, :stdout) }
    let(:stderr)  { instance_double(String, :stderr) }
    let(:subject) { super().with(open3:) }
    let(:command) { %w[foo bar baz] }

    let(:command_status) do
      described_class::CommandStatus.new(
        process_status:,
        stderr:,
        stdout:
      )
    end

    let(:process_status) do
      instance_double(
        Process::Status,
        success?: success?
      )
    end

    before do
      allow(open3).to receive(:capture3)
        .with(*command, binmode: true)
        .and_return([stdout, stderr, process_status])
    end

    context 'when process exists successful' do
      let(:success?) { true }

      it 'returns stdout' do
        expect(apply).to eql(right(command_status))
      end
    end

    context 'when process exists unsuccessful' do
      let(:success?) { false }

      it 'returns stdout' do
        expect(apply).to eql(Mutant::Either::Left.new(command_status))
      end
    end

    context 'when the command is not installed' do
      let(:command)  { %w[mutant-missing-command --version] }
      let(:open3)    { Open3                                }
      let(:success?) { false                                }

      before { allow(open3).to receive(:capture3).and_call_original }

      it 'returns an error that names the command' do
        expect(apply).to eql(
          left(
            described_class::CommandStatus.new(
              process_status: nil,
              stderr:         "mutant-missing-command: command not found\n",
              stdout:         ''
            )
          )
        )
      end
    end
  end

  describe '#deadline' do
    def apply
      subject.deadline(allowed_time)
    end

    context 'on nil' do
      let(:allowed_time) { nil }

      it 'returns infinite deadline' do
        expect(apply).to eql(Mutant::Timer::Deadline::None.new)
      end
    end

    context 'on float' do
      let(:allowed_time) { 0.1 }

      it 'returns infinite deadline' do
        expect(apply).to eql(
          Mutant::Timer::Deadline.new(
            timer:        subject.timer,
            allowed_time:
          )
        )
      end
    end
  end

  describe '#try_const_get' do
    def apply
      subject.try_const_get(const_name)
    end

    context 'on known const name' do
      let(:const_name) { 'Mutant' }

      it 'returns nil' do
        expect(apply).to be(Mutant)
      end
    end

    context 'on unknown const name' do
      let(:const_name) { 'TestApp::Unknown' }

      it 'returns nil' do
        expect(apply).to be(nil)
      end
    end
  end

  describe '#process_warmup' do
    let(:process) { double(Process) }

    subject { super().with(process:) }

    def apply
      subject.process_warmup
    end

    before do
      allow(process).to receive_messages(
        respond_to?: respond_to?,
        warmup:      process
      )
    end

    context 'when process supports warmup' do
      let(:respond_to?) { true }

      it 'performs warmup' do
        apply

        expect(process).to have_received(:respond_to?).with(:warmup).ordered
        expect(process).to have_received(:warmup).ordered
      end
    end

    context 'when process supports warmup' do
      let(:respond_to?) { false }

      it 'performs warmup' do
        apply

        expect(process).to have_received(:respond_to?).with(:warmup)
        expect(process).to_not have_received(:warmup)
      end
    end
  end

  describe '#parse_json' do
    let(:recorder) { instance_double(Mutant::Segment::Recorder) }
    let(:recorded_names) { [] }

    subject { super().with(json: JSON, recorder:) }

    before do
      allow(recorder).to receive(:record) do |name, &block|
        recorded_names << name
        block.call
      end
    end

    def apply
      subject.parse_json(input)
    end

    context 'with valid JSON' do
      let(:input) { '{"key":"value"}' }

      it 'returns parsed hash' do
        expect(apply).to eql(right('key' => 'value'))
      end

      it 'records with :json_parse segment name' do
        apply
        expect(recorded_names).to eql([:json_parse])
      end
    end

    context 'with invalid JSON' do
      let(:input) { 'not json' }

      it 'returns left with error' do
        expect(apply).to be_a(Mutant::Either::Left)
      end

      it 'records with :json_parse segment name' do
        apply
        expect(recorded_names).to eql([:json_parse])
      end
    end
  end
end
