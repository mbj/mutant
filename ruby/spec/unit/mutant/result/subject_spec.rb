# frozen_string_literal: true

RSpec.describe Mutant::Result::Subject do
  let(:object) do
    described_class.new(
      amount_mutations:  coverage_results.length,
      coverage_results:,
      exactly_pending:   false,
      expression_syntax: 'Test::Subject#method',
      identification:    'Test::Subject',
      node:              s(:true),
      pending:           false,
      source:            'true',
      source_path:       'test.rb',
      tests:             []
    )
  end

  shared_context 'full coverage' do
    let(:coverage_results) do
      [
        instance_double(
          Mutant::Result::Coverage,
          kill?:    true,
          success?: true,
          timeout?: false
        )
      ]
    end
  end

  shared_context 'partial coverage' do
    let(:coverage_results) do
      [
        instance_double(
          Mutant::Result::Coverage,
          kill?:    true,
          success?: true,
          timeout?: false
        ),
        instance_double(
          Mutant::Result::Coverage,
          kill?:    false,
          success?: false,
          timeout?: false
        )
      ]
    end
  end

  shared_context 'no coverage' do
    let(:coverage_results) do
      [
        instance_double(
          Mutant::Result::Coverage,
          kill?:    false,
          success?: false,
          timeout?: false
        )
      ]
    end
  end

  shared_context 'neutral results' do
    let(:coverage_results) do
      [
        instance_double(
          Mutant::Result::Coverage,
          kill?:    false,
          success?: true,
          timeout?: false
        ),
        instance_double(
          Mutant::Result::Coverage,
          kill?:    false,
          success?: false,
          timeout?: false
        )
      ]
    end
  end

  shared_context 'no results' do
    let(:coverage_results) { [] }
  end

  shared_context 'pending subject' do
    setup_shared_context

    def coverage(type:, success:)
      Mutant::Result::Coverage.new(
        criteria_result: Mutant::Result::CoverageCriteria.new(
          process_abort: false,
          test_result:   success,
          timeout:       false
        ),
        mutation_result: mutation_a_result.with(mutation_type: type)
      )
    end

    let(:alive)          { coverage(type: 'evil', success: false) }
    let(:failed_neutral) { coverage(type: 'neutral', success: false) }
    let(:kill)           { coverage(type: 'evil', success: true) }
    let(:neutral)        { coverage(type: 'neutral', success: true) }
    let(:object)         { super().with(amount_mutations: 2, exactly_pending: true, pending: true) }
    let(:results)        { { alive:, failed_neutral:, kill:, neutral: } }

    let(:coverage_results) { names.map(&results.public_method(:fetch)) }
  end

  describe '#unexpectedly_covered?' do
    context 'when the subject is pending' do
      include_context 'pending subject'

      {
        %i[neutral kill alive]       => false,
        %i[neutral kill kill]        => true,
        %i[neutral kill]             => false,
        %i[failed_neutral kill kill] => false,
        %i[failed_neutral alive]     => false
      }.each do |names, expected|
        context "with the results #{names.join(', ')}" do
          let(:names) { names }

          it { expect(object.unexpectedly_covered?).to be(expected) }
        end
      end
    end

    context 'when a pending subject has no mutations' do
      include_context 'pending subject'

      let(:names) { %i[neutral] }

      it 'is false, as there is nothing to cover' do
        expect(object.with(amount_mutations: 0).unexpectedly_covered?).to be(false)
      end
    end

    context 'when only a wildcard matches the pending subject' do
      include_context 'pending subject'

      let(:names)  { %i[neutral kill kill]                }
      let(:object) { super().with(exactly_pending: false) }

      it 'is false, as others that it matches can have alive mutations' do
        expect(object.unexpectedly_covered?).to be(false)
        expect(object.success?).to be(true)
      end
    end

    context 'when the subject is not pending' do
      include_context 'full coverage'

      it { expect(object.unexpectedly_covered?).to be(false) }
    end
  end

  describe '#amount_mutations_alive and pending ones', mutant_expression: %w[
    Mutant::Result::Subject#amount_mutations_alive
    Mutant::Result::Subject#amount_mutations_pending
  ] do
    include_context 'pending subject'

    let(:names) { %i[failed_neutral neutral kill alive alive] }

    context 'when the subject is pending' do
      it 'counts only a failed neutral mutation as alive' do
        expect(object.amount_mutations_alive).to be(1)
        expect(object.amount_mutations_pending).to be(2)
      end
    end

    context 'when the subject is not pending' do
      let(:object) { super().with(exactly_pending: false, pending: false) }

      it 'counts all of them as alive' do
        expect(object.amount_mutations_alive).to be(3)
        expect(object.amount_mutations_pending).to be(0)
      end
    end
  end

  describe '#coverage' do
    subject { object.coverage }

    {
      'full coverage'    => 1r,
      'partial coverage' => 0.5r,
      'no coverage'      => 0r,
      'neutral results'  => 0r,
      'no results'       => 1r
    }.each do |name, expected|
      context(name) do
        include_context(name)
        it { is_expected.to eql(expected) }
      end
    end
  end

  describe '#amount_mutations' do
    subject { object.amount_mutations }

    {
      'full coverage'    => 1,
      'partial coverage' => 2,
      'no coverage'      => 1,
      'no results'       => 0
    }.each do |name, expected|
      context(name) do
        include_context(name)
        it { is_expected.to be(expected) }
      end
    end
  end

  describe '#amount_mutation_results' do
    subject { object.amount_mutation_results }

    {
      'full coverage'    => 1,
      'partial coverage' => 2,
      'no coverage'      => 1,
      'neutral results'  => 1,
      'no results'       => 0
    }.each do |name, expected|
      context(name) do
        include_context(name)
        it { is_expected.to be(expected) }
      end
    end
  end

  describe '#amount_mutations_killed' do
    subject { object.amount_mutations_killed }

    {
      'full coverage'    => 1,
      'partial coverage' => 1,
      'no coverage'      => 0,
      'neutral results'  => 0,
      'no results'       => 0
    }.each do |name, expected|
      context(name) do
        include_context(name)
        it { is_expected.to be(expected) }
      end
    end
  end

  describe '#amount_timeouts' do
    subject { object.amount_timeouts }

    {
      'full coverage'    => 0,
      'partial coverage' => 0,
      'no coverage'      => 0,
      'no results'       => 0
    }.each do |name, expected|
      context(name) do
        include_context(name)
        it { is_expected.to be(expected) }
      end
    end
  end

  describe '#amount_mutations_alive' do
    subject { object.amount_mutations_alive }

    {
      'full coverage'    => 0,
      'partial coverage' => 1,
      'no coverage'      => 1,
      'no results'       => 0
    }.each do |name, expected|
      context(name) do
        include_context(name)
        it { is_expected.to be(expected) }
      end
    end
  end

  describe '#success?' do
    subject { object.success? }

    context 'when the subject is pending' do
      include_context 'pending subject'

      {
        %i[neutral kill alive]       => true,
        %i[neutral kill kill]        => false,
        %i[neutral kill]             => true,
        %i[failed_neutral kill kill] => false,
        %i[failed_neutral alive]     => false
      }.each do |names, expected|
        context "with the results #{names.join(', ')}" do
          let(:names) { names }

          it { expect(object.success?).to be(expected) }
        end
      end
    end

    {
      'full coverage'    => true,
      'partial coverage' => false,
      'no coverage'      => false,
      'no results'       => true
    }.each do |name, expected|
      context(name) do
        include_context(name)
        it { is_expected.to be(expected) }
      end
    end
  end
end
