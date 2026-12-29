# frozen_string_literal: true

class User < ApplicationRecord
  validates :age, numericality: { greater_than_or_equal_to: 0 }

  def adult?
    age >= 18
  end

  def change_age(age)
    update(age:)
  end
end
