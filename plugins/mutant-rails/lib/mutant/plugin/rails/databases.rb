# frozen_string_literal: true

require 'digest'
require 'fileutils'

module Mutant
  module Plugin
    module Rails
      # Gives each worker its own copy of the test databases
      module Databases
        UNSUPPORTED = <<~MESSAGE
          mutant-rails cannot isolate %<adapter>s databases, so all workers share %<database>s.
          Use `jobs: 1`, or register hooks that isolate them.
        MESSAGE

        # Workers fork from this process, and must not share its connections
        #
        # Mutant does not show why a worker process died, so this also finds the
        # databases that the workers would fail to copy.
        def self.prepare
          pools.each(&:disconnect!)

          configs.each do |config|
            case config.adapter
            when 'postgresql', 'postgis' then Postgresql.verify(config)
            when 'sqlite3'               then Sqlite.original(config)
            else warn(UNSUPPORTED % { adapter: config.adapter, database: config.database })
            end
          end
        end

        def self.isolate(index)
          pools.each(&:disconnect!)

          suffix    = "_mutant_worker_#{index}"
          originals = configs.map(&:database)

          configs.group_by(&method(:identity)).each_value do |same_database|
            copy = copy(same_database.first, suffix, originals) or next

            same_database.each { |config| config._database = copy }
          end
        end

        def self.pools
          return [] unless defined?(::ActiveRecord::Base)

          ::ActiveRecord::Base.connection_handler.connection_pool_list(:all)
        end
        private_class_method :pools

        def self.configs = pools.map(&:db_config).uniq
        private_class_method :configs

        def self.identity(config)
          [config.adapter, config.database, *config.configuration_hash.values_at(:host, :port)]
        end
        private_class_method :identity

        def self.copy(config, suffix, originals)
          case config.adapter
          when 'postgresql', 'postgis' then Postgresql.copy(config, suffix, originals)
          when 'sqlite3'               then Sqlite.copy(config, suffix)
          end
        end
        private_class_method :copy

        # Copies databases on the server
        module Postgresql
          # The server cuts off longer names, which would turn the name of the copy into the original
          MAXIMUM_NAME_BYTES = 63

          COPYABLE = <<~SQL
            SELECT rolsuper OR (rolcreatedb AND (datistemplate OR pg_has_role(datdba, 'MEMBER')))
            FROM pg_roles, pg_database
            WHERE rolname = current_user AND datname = $1::name
          SQL

          def self.verify(config)
            database = config.database
            copyable = connect(config.configuration_hash) do |connection|
              connection.exec_params(COPYABLE, [database]).values.flatten.first
            end

            fail "Missing database #{database}, run bin/rails db:test:prepare first" unless copyable
            fail "The PostgreSQL user has no permission to copy the database #{database}" if copyable.eql?('f')
          end

          def self.copy(config, suffix, originals)
            copy = name(config.database, suffix)
            fail "The copy of #{config.database} would replace #{copy}" if originals.include?(copy)

            connect(config.configuration_hash) do |connection|
              quoted = connection.quote_ident(copy)

              connection.exec("DROP DATABASE IF EXISTS #{quoted}")
              connection.exec("CREATE DATABASE #{quoted} TEMPLATE #{connection.quote_ident(config.database)}")
            end

            copy
          end

          def self.name(database, suffix)
            name = "#{database}#{suffix}"
            return name if name.bytesize <= MAXIMUM_NAME_BYTES

            "mutant_#{Digest::SHA256.hexdigest(database)[...32]}#{suffix}"
          end
          private_class_method :name

          def self.connect(settings)
            connection = ::PG.connect(
              host:     settings[:host],
              port:     settings[:port],
              user:     settings[:username],
              password: settings[:password],
              dbname:   'postgres'
            )

            yield connection
          ensure
            connection&.close
          end
          private_class_method :connect
        end

        # Copies database files
        module Sqlite
          UNSUPPORTED = 'mutant-rails cannot copy the SQLite database %p, use the path of a file'

          def self.original(config)
            database = config.database
            fail UNSUPPORTED % [database] if database.empty? || database.start_with?(':memory:', 'file:')

            path = ::Rails.root.join(database)
            fail "Missing #{path}, run bin/rails db:test:prepare first" unless path.file?

            path
          end

          def self.copy(config, suffix)
            original = original(config)
            digest   = Digest::SHA256.hexdigest(original.to_s)[...8]
            copy     = ::Rails.root.join('tmp/mutant', "#{original.basename('.*')}_#{digest}#{suffix}.sqlite3").to_s

            FileUtils.mkpath(File.dirname(copy))
            FileUtils.rm_f(['', '-wal', '-shm'].map { |extension| "#{copy}#{extension}" })

            # Other than a copy of the file, this includes the write-ahead log
            ::SQLite3::Database.new(original.to_s) { |database| database.execute('VACUUM INTO ?', [copy]) }

            copy
          end
        end
      end
    end
  end
end
