# frozen_string_literal: true

RSpec.describe Mutant::Result::Subject do
  let(:object) do
    described_class.new(
      amount_mutations:  coverage_results.length,
      coverage_results:,
      expression_syntax: 'Test::Subject#method',
      identification:    'Test::Subject',
      node:              s(:true),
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
