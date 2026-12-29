# frozen_string_literal: true

RSpec.describe Mutant::Plugin::Rails do
  let(:hooks) { Mutant::Hooks::Builder.new.tap(&described_class.public_method(:register)).to_hooks }

  it 'loads by its name' do
    expect(Mutant::Plugin.load(kernel: Kernel, name: 'rails')).to eql(Mutant::Either::Right.new(described_class))
  end

  it 'does not hide Rails from the hook files of a project' do
    rails = stub_const('Rails', Module.new)
    hooks = Mutant::Hooks.load_pathname(instance_double(Pathname, read: <<~'RUBY', to_s: 'hooks.rb'))
      hooks.register(:env_infection_post) { |env:| env << Rails }
    RUBY
    constants = []
    hooks.run(:env_infection_post, env: constants)

    expect(constants).to eql([rails])
  end

  describe 'before mutant loads the application' do
    around do |example|
      original = ENV.to_h
      example.run
      ENV.replace(original)
    end

    def environment
      hooks.run(:env_infection_pre, env: nil)

      ENV.values_at('RAILS_ENV', 'PGGSSENCMODE')
    end

    before do
      ENV['RAILS_ENV'] = 'development'
      ENV.delete('PGGSSENCMODE')
    end

    it 'selects the test environment' do
      expect(environment.first).to eql('test')
    end

    it 'disables Kerberos on macOS only' do
      stub_const('RUBY_PLATFORM', 'arm64-darwin27')
      expect(environment.last).to eql('disable')

      ENV.delete('PGGSSENCMODE')
      stub_const('RUBY_PLATFORM', 'x86_64-linux')
      expect(environment.last).to be(nil)
    end

    it 'keeps the Kerberos setting of the user' do
      ENV['PGGSSENCMODE'] = 'require'

      expect(environment.last).to eql('require')
    end
  end
end
