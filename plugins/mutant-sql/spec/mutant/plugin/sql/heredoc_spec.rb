# frozen_string_literal: true

RSpec.describe Mutant::Plugin::Sql::Heredoc do
  def mutations(source, hooks = self.hooks)
    Mutant::Mutator::Node
      .mutate(
        attribute_readers: Set.new,
        config:            Mutant::Mutation::Config::DEFAULT.with(hooks:),
        node:              Unparser.parse(source)
      )
      .map { |node| Unparser.unparse(node) }
  end

  def hooks = Mutant::Hooks::Builder.new.tap(&Mutant::Plugin::Sql.public_method(:register)).to_hooks

  def added(source)
    mutations(source) - mutations(source, Mutant::Hooks.empty)
  end

  it 'mutates a heredoc of one line' do
    expect(added("<<~SQL\n  SELECT 1 FROM a WHERE b AND c\nSQL\n")).to eql(['"SELECT 1 FROM a WHERE b OR c"'])
  end

  it 'mutates a heredoc of several lines' do
    expect(added("<<~SQL\n  SELECT 1 FROM a\n  WHERE b AND c\nSQL\n"))
      .to eql(['""', '"SELECT 1 FROM a WHERE b OR c"'])
  end

  it 'mutates the argument of a call' do
    expect(added("find_by_sql(<<-'sql'.squish)\n  SELECT 1 FROM a ORDER BY b DESC\nsql\n"))
      .to eql(['find_by_sql("SELECT 1 FROM a ORDER BY b ASC".squish)'])
  end

  it 'ignores other heredocs, strings and interpolation' do
    query = 'SELECT 1 FROM a WHERE b AND c'

    expect(added("<<~HTML\n  #{query}\nHTML\n")).to eql([])
    expect(added("<<~SQLITE\n  #{query}\nSQLITE\n")).to eql([])
    expect(added(query.inspect)).to eql([])
    expect(added("<<~SQL\n  #{query}\n  AND \#{d}\nSQL\n")).to eql([])
  end
end
