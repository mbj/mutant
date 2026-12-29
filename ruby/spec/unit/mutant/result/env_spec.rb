# frozen_string_literal: true

RSpec.describe Mutant::Result::Env do
  let(:object) do
    described_class.new(
      runtime:         instance_double(Float),
      env:,
      subject_results:
    )
  end

  let(:skipped_subjects) { []               }
  let(:subject_results)  { [subject_result] }

  let(:env) do
    instance_double(
      Mutant::Env,
      amount_mutations: 1,
      config:           instance_double(Mutant::Config, fail_fast:),
      integration:,
      selections:,
      skipped_subjects:,
      subjects:         [subject_a, subject_b]
    )
  end

  let(:integration) do
    instance_double(
      Mutant::Integration,
      all_tests: [test_a, test_b]
    )
  end

  let(:subject_result) do
    instance_double(
      Mutant::Result::Subject,
      amount_mutation_results:  results,
      amount_mutations_alive:   results - killed,
      amount_mutations_killed:  killed,
      amount_mutations_pending: 0,
      pending:                  false,
      success?:                 subject_success?
    )
  end

  let(:selections) do
    {
      subject_a: [test_a],
      subject_b: [test_a, test_b, test_c]
    }
  end

  let(:subject_a) do
    instance_double(Mutant::Subject, :a)
  end

  let(:subject_b) do
    instance_double(Mutant::Subject, :b)
  end

  let(:test_a) do
    instance_double(Mutant::Test, :a)
  end

  let(:test_b) do
    instance_double(Mutant::Test, :b)
  end

  let(:test_c) do
    instance_double(Mutant::Test, :c)
  end

  let(:fail_fast)        { false }
  let(:killed)           { 0     }
  let(:results)          { 1     }
  let(:subject_success?) { true }

  describe '#success?' do
    subject { object.success? }

    context 'when all subjects are successful' do
      it { is_expected.to be(true) }
    end

    context 'when a subject is not successful' do
      let(:subject_success?) { false }

      it { is_expected.to be(false) }
    end

    context 'when mutant skipped a subject' do
      let(:skipped_subjects) { [subject_b] }

      it { is_expected.to be(false) }
    end
  end

  describe '#complete?' do
    let(:subject_results) do
      [1, 2].map do |amount|
        instance_double(Mutant::Result::Subject, coverage_results: Array.new(amount) { double('coverage') })
      end
    end

    { 3 => true, 4 => false }.each do |amount, expected|
      it "returns #{expected} with 3 results of #{amount} mutations" do
        allow(env).to receive_messages(mutations: Array.new(amount) { double('mutation') })

        expect(object.complete?).to be(expected)
      end
    end
  end

  describe 'pending subjects', mutant_expression: 'Mutant::Result::Env#coverage' do
    let(:killed)          { 3                                }
    let(:results)         { 4                                }
    let(:subject_results) { [subject_result, pending_result] }

    let(:pending_result) do
      instance_double(
        Mutant::Result::Subject,
        amount_mutation_results:  7,
        amount_mutations_alive:   1,
        amount_mutations_killed:  2,
        amount_mutations_pending: 4,
        pending:                  true
      )
    end

    it 'counts their pending mutations separately' do
      expect(object.amount_mutations_alive).to be(2)
      expect(object.amount_mutations_pending).to be(4)
    end

    it 'counts their results and kills' do
      expect(object.amount_mutation_results).to be(11)
      expect(object.amount_mutations_killed).to be(5)
    end

    it 'counts only their mutations that fail the run towards the coverage' do
      expect(object.coverage).to eql(Rational(3, 5))
    end
  end

  describe '#failed_subject_results' do
    subject { object.failed_subject_results }

    it { is_expected.to eql([]) }
  end

  describe '#coverage' do
    subject { object.coverage }

    context 'when there are no results' do
      let(:results) { 0 }

      it { is_expected.to eql(Rational(1)) }
    end

    context 'when there are no kills' do
      it { is_expected.to eql(Rational(0)) }
    end

    context 'when there are kills' do
      let(:killed)  { 1 }
      let(:results) { 2 }

      it { is_expected.to eql(Rational(1, 2)) }
    end
  end

  describe '#amount_mutations' do
    subject { object.amount_mutations }

    it { is_expected.to eql(1) }
  end

  describe '#stop?' do
    subject { object.stop? }

    context 'without fail fast' do
      context 'on empty subjects' do
        let(:subject_results) { [] }

        it { is_expected.to be(false) }
      end

      context 'on failed subject' do
        let(:subject_success?) { false }

        it { is_expected.to be(false) }
      end

      context 'on successful subject' do
        it { is_expected.to be(false) }
      end
    end

    context 'with fail fast' do
      let(:fail_fast) { true }

      context 'on empty subjects' do
        let(:subject_results) { [] }

        it { is_expected.to be(false) }
      end

      context 'on failed subject' do
        let(:subject_success?) { false }

        it { is_expected.to be(true) }
      end

      context 'on successful subject' do
        it { is_expected.to be(false) }
      end
    end
  end
end
