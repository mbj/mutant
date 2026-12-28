module Project
  class Countdown
    def steps(number)
      return [] if number.zero?

      [number, *steps(number - 1)]
    end
  end

  class Broken
    def value
      1
    end
  end
end
