# frozen_string_literal: true

RSpec.describe User do
  def adult?(age)
    User.find(User.create!(age:).id).adult?
  end

  it 'is not an adult below 18' do
    expect(adult?(17)).to be(false)
  end

  it 'is an adult above 18' do
    expect(adult?(21)).to be(true)
  end

  it 'changes the age' do
    user = User.create!(age: 17)

    expect(user.change_age(18)).to be(true)
    expect(user.reload.age).to be(18)
  end

  if defined?(Mutant::CLI)
    it 'uses the database of its worker' do
      expect(User.connection_db_config.database).to match(/_mutant_worker_\d/)
    end
  end

  # The verify run first expects mutations to survive without these examples
  if ENV['WITH_COVERING_SPEC']
    it 'is an adult exactly at 18' do
      expect(adult?(18)).to be(true)
    end

    it 'returns false for an invalid age' do
      expect(User.create!(age: 17).change_age(-1)).to be(false)
    end
  end
end
