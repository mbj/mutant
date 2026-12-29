# frozen_string_literal: true

# The effect of this private module is done at boot time.
# Hence there is no way to kill the mutations at runtime
# so we have to directly hook into the private moduel via
# reflection to redo a runtime observable interaction with
# it.
#
# Until mutant gets boot time mutation support there is no
# way to to avoid this.
RSpec.describe 'Mutant::Result::ClassMethods' do
  let(:infected_class) do
    Class.new do
      include Mutant::Adamantium, Mutant::Anima.new(:collection)
      extend Mutant::Result.const_get(:ClassMethods)

      sum :length, :collection
      sum :size, :collection, 0.0

      delegate :to_set, :collection
    end
  end

  let(:object) { infected_class.new(collection:) }

  describe '#sum' do
    def apply
      object.length
    end

    subject { apply }

    before do
      # memoization behavior
      expect(collection).to receive(:sum)
        .once
        .and_call_original

      apply
    end

    context 'empty collection' do
      let(:collection) { [] }

      it { is_expected.to be(0) }
    end

    context 'non-empty collection' do
      let(:collection) { [[1], [2, 3]] }

      it { is_expected.to be(3) }
    end
  end

  describe '#sum with an initial value' do
    let(:collection) { [[1], [2, 3]] }

    it 'adds to the initial value' do
      expect(object.size).to eql(3.0)
    end
  end

  describe '#delegate' do
    let(:collection) { [1, 2] }

    subject { object.to_set }

    it { is_expected.to eql(Set.new([1, 2])) }
  end
end
