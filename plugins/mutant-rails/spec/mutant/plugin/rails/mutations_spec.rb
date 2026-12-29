# frozen_string_literal: true

RSpec.describe Mutant::Plugin::Rails::Mutations do
  def mutations(source, hooks = self.hooks)
    Mutant::Mutator::Node
      .mutate(
        attribute_readers: Set.new,
        config:            Mutant::Mutation::Config::DEFAULT.with(hooks:),
        node:              Unparser.parse(source)
      )
      .map { |node| Unparser.unparse(node) }
  end

  def hooks = Mutant::Hooks::Builder.new.tap(&Mutant::Plugin::Rails.public_method(:register)).to_hooks

  {
    'User.create(a: 1)'            => 'User.create!(a: 1)',
    'User.create_or_find_by(a: 1)' => 'User.create_or_find_by!(a: 1)',
    'user.destroy'                 => 'user.destroy!',
    'User.find_by(a: 1)'           => 'User.find_by!(a: 1)',
    'User.find_or_create_by(a: 1)' => 'User.find_or_create_by!(a: 1)',
    'a.reverse_merge(b)'           => 'a.merge(b)',
    'save'                         => 'save!',
    'user&.update(a: 1)'           => 'user&.update!(a: 1)',
    'users.each(&:save)'           => 'users.each(&:save!)',
    'User.create(a: 1) { |user|
}'                                 => 'User.create!(a: 1) { |user|
}'
  }.each do |source, mutation|
    it "mutates `#{source.lines.first.chomp}`" do
      expect(mutations(source)).to include(mutation)
    end
  end

  it 'leaves other methods alone' do
    %w[save! foo.bar foo(&:bar) foo(&bar)].each do |source|
      expect(described_class.call(Unparser.parse(source))).to eql([])
    end
  end
end
