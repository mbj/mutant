# frozen_string_literal: true

RSpec.describe Mutant::Plugin::Sql do
  it 'loads by its name' do
    expect(Mutant::Plugin.load(kernel: Kernel, name: 'sql')).to eql(Mutant::Either::Right.new(described_class))
  end
end
