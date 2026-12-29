# frozen_string_literal: true

require_relative '../../../support/sql_corpus'

RSpec.describe 'Mutant::Plugin::Sql corpus' do
  def malformed_not?(value)
    case value
    when Hash
      bad_not?(value) || value.each_value.any? { |child| malformed_not?(child) }
    when Array
      value.any? { |child| malformed_not?(child) }
    else
      false
    end
  end

  def bad_not?(node)
    bool_expr = node[:bool_expr]
    bool_expr && bool_expr[:boolop].equal?(:NOT_EXPR) && bool_expr[:args].to_a.empty?
  end

  MutantSpec::SqlCorpus::DIVERSE.each do |sql|
    it "mutates #{sql} without a malformed NOT" do
      expect(PgQuery.parse(sql)).to be_a(PgQuery::ParserResult)

      mutations = Mutant::Plugin::Sql::Query.mutate(sql)

      expect(mutations).to be_an_instance_of(Set)
      expect(mutations).not_to include(sql)

      mutations.each do |mutation|
        reparsed = PgQuery.parse(mutation)

        expect(malformed_not?(reparsed.tree.to_h)).to be(false)
      end
    end
  end

  it 'does not mutate implicit ordering or a plain UNION' do
    expect(Mutant::Plugin::Sql::Query.mutate('SELECT 1 FROM t ORDER BY a')).to eql(Set.new)
    expect(Mutant::Plugin::Sql::Query.mutate('SELECT a FROM t UNION SELECT b FROM u')).to eql(Set.new)
  end
end
