# frozen_string_literal: true

require 'sqlite3'
require 'tmpdir'

RSpec.describe Mutant::Plugin::Rails::Databases do
  around do |example|
    Dir.mktmpdir do |directory|
      @root = Pathname.new(directory)
      example.run
    end
  end

  let(:config_class) do
    Struct.new(:adapter, :database, :configuration_hash, keyword_init: true) do
      def _database=(name)
        self.database = name
      end
    end
  end

  let(:pools) { configs.map { |config| double('pool', db_config: config, disconnect!: nil) } }

  before do
    stub_const('Rails', double('Rails', root: @root))
    stub_const(
      'ActiveRecord::Base',
      double('Base', connection_handler: double('handler', connection_pool_list: pools))
    )
  end

  def config(adapter, database, **settings)
    config_class.new(adapter:, database:, configuration_hash: settings)
  end

  def create(path, value)
    @root.join(path).dirname.mkpath

    SQLite3::Database.new(@root.join(path).to_s) do |database|
      database.execute('CREATE TABLE items (name TEXT)')
      database.execute('INSERT INTO items VALUES (?)', [value])
    end
  end

  def items(path)
    SQLite3::Database.new(path) { |database| return database.execute('SELECT name FROM items').flatten }
  end

  describe 'with SQLite' do
    let(:configs) { [config('sqlite3', 'storage/test.sqlite3')] }

    before { create('storage/test.sqlite3', 'original') }

    it 'gives each worker a copy' do
      described_class.isolate(3)

      expect(configs.first.database).to match(%r{/tmp/mutant/test_\h{8}_mutant_worker_3\.sqlite3\z})
      expect(items(configs.first.database)).to eql(%w[original])
    end

    it 'copies what is only in the write-ahead log' do
      writer = SQLite3::Database.new(@root.join('storage/test.sqlite3').to_s)
      writer.execute('PRAGMA journal_mode = WAL')
      writer.execute("INSERT INTO items VALUES ('logged')")

      described_class.isolate(0)

      expect(items(configs.first.database)).to eql(%w[original logged])
    ensure
      writer.close
    end

    it 'replaces the copy of an earlier run with its write-ahead log' do
      described_class.isolate(0)
      copy = configs.first.database
      configs.first.database = 'storage/test.sqlite3'
      %w[-wal -shm].each { |suffix| File.write("#{copy}#{suffix}", 'stale') }

      described_class.isolate(0)

      expect(Dir.children(File.dirname(copy))).to eql([File.basename(copy)])
      expect(items(copy)).to eql(%w[original])
    end

    context 'and two files with the same name' do
      let(:configs) { [config('sqlite3', 'a/test.sqlite3'), config('sqlite3', 'b/test.sqlite3')] }

      it 'does not mix them up' do
        create('a/test.sqlite3', 'a')
        create('b/test.sqlite3', 'b')

        described_class.isolate(0)

        expect(configs.flat_map { |config| items(config.database) }).to eql(%w[a b])
      end
    end

    context 'and a missing file' do
      let(:configs) { [config('sqlite3', 'missing.sqlite3')] }

      it 'fails before the workers start' do
        expect { described_class.prepare }
          .to raise_error("Missing #{@root.join('missing.sqlite3')}, run bin/rails db:test:prepare first")
      end
    end

    [':memory:', 'file::memory:?cache=shared', ''].each do |database|
      context "and the in-memory database #{database.inspect}" do
        let(:configs) { [config('sqlite3', database)] }

        it 'fails before the workers start' do
          expect { described_class.prepare }
            .to raise_error("mutant-rails cannot copy the SQLite database #{database.inspect}, use the path of a file")
        end
      end
    end
  end

  describe 'with PostgreSQL' do
    let(:configs)    { [config('postgresql', name, host: 'localhost', port: 5432)] }
    let(:connection) { double('connection', close: nil) }
    let(:name)       { 'app_test' }
    let(:statements) { [] }

    before do
      stub_const('PG', double('PG', connect: connection))
      allow(connection).to receive(:quote_ident) { |identifier| identifier.byteslice(0, 63).inspect }
      allow(connection).to receive(:exec) { |statement| statements << statement }
    end

    it 'gives each worker a copy' do
      described_class.isolate(3)

      expect(configs.first.database).to eql('app_test_mutant_worker_3')
      expect(statements).to eql(
        [
          'DROP DATABASE IF EXISTS "app_test_mutant_worker_3"',
          'CREATE DATABASE "app_test_mutant_worker_3" TEMPLATE "app_test"'
        ]
      )
    end

    {
      [['t']] => nil,
      [['f']] => 'The PostgreSQL user has no permission to copy the database app_test',
      []      => 'Missing database app_test, run bin/rails db:test:prepare first'
    }.each do |values, message|
      it "verifies that the workers can copy it, for #{values}" do
        allow(connection).to receive(:exec_params).with(/current_user/, [name]).and_return(double('result', values:))

        expect { described_class.prepare }.to(message ? raise_error(message) : output('').to_stderr)
      end
    end

    context 'and a name that leaves no space for the suffix' do
      let(:name) { 'é' * 31 }

      it 'does not drop the original' do
        copies = [0, 12].map do |index|
          configs.first.database = name
          described_class.isolate(index)
          configs.first.database
        end

        expect(copies).to match([/\Amutant_\h{32}_mutant_worker_0\z/, /\Amutant_\h{32}_mutant_worker_12\z/])
        expect(statements).not_to include(%(DROP DATABASE IF EXISTS "#{name}"))
      end
    end

    context 'and a database that has the name of a copy' do
      let(:configs) { %w[app app_mutant_worker_0].map { |name| config('postgresql', name) } }

      it 'fails without dropping it' do
        expect { described_class.isolate(0) }.to raise_error('The copy of app would replace app_mutant_worker_0')
        expect(statements).to eql([])
      end
    end

    context 'and connections to the same database' do
      let(:configs) { Array.new(2) { |port| config('postgresql', name, port:, role: port) } }

      it 'copies it on each server' do
        described_class.isolate(0)

        expect(statements.length).to be(4)
      end

      it 'copies it once for each server' do
        configs.each { |config| config.configuration_hash = { port: 1, username: config.configuration_hash } }
        described_class.isolate(0)

        expect(statements.length).to be(2)
        expect(configs.map(&:database).uniq).to eql(%w[app_test_mutant_worker_0])
      end
    end
  end

  describe 'with another database' do
    let(:configs) { [config('mysql2', 'app_test')] }

    it 'warns, and shares it' do
      expect { described_class.prepare }.to output(/cannot isolate mysql2 databases/).to_stderr
      expect { described_class.isolate(0) }.not_to change(configs.first, :database)
    end
  end
end
