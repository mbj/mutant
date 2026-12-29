# frozen_string_literal: true

require_relative '../../ruby/lib/mutant/version'

Gem::Specification.new do |gem|
  gem.name        = 'mutant-sql'
  gem.version     = Mutant::VERSION.dup
  gem.authors     = ['Markus Schirp', 'Birame Sene']
  gem.email       = %w[mbj@schirp-dso.com]
  gem.description = 'SQL plugin for mutant'
  gem.summary     = gem.description
  gem.homepage    = 'https://github.com/mbj/mutant'
  gem.license     = 'Nonstandard'

  gem.require_paths    = %w[lib]
  gem.files            = Dir.glob('lib/**/*', base: __dir__)
  gem.extra_rdoc_files = %w[LICENSE]

  gem.metadata['rubygems_mfa_required'] = 'true'

  gem.required_ruby_version = '>= 3.3'

  gem.add_dependency('mutant', "= #{gem.version}")
  gem.add_dependency('pg_query', '~> 6.2')
end
