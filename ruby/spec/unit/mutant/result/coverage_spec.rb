# frozen_string_literal: true

RSpec.describe Mutant::Result::Coverage do
  setup_shared_context

  describe '#evil?' do
    def apply
      mutation_a_coverage_result.evil?
    end

    it 'returns true for an evil mutation' do
      expect(apply).to be(true)
    end

    context 'on a neutral mutation' do
      with(:mutation_a_result) { { mutation_type: 'neutral' } }

      it 'returns false' do
        expect(apply).to be(false)
      end
    end
  end

  describe '#kill?' do
    def apply
      mutation_a_coverage_result.kill?
    end

    context 'on a covered evil mutation' do
      it 'returns true' do
        expect(apply).to be(true)
      end
    end

    context 'on an alive evil mutation' do
      with(:mutation_a_criteria_result) { { test_result: false } }

      it 'returns false' do
        expect(apply).to be(false)
      end
    end

    context 'on a passing neutral mutation' do
      with(:mutation_a_result) { { mutation_type: 'neutral' } }

      it 'returns false' do
        expect(apply).to be(false)
      end
    end
  end
end
