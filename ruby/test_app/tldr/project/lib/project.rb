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

  class Exiting
    def value
      exit
    end
  end

  class Redefining
    def value
      Class.new { 2.times { eval('def foo; end') } }

      1
    end
  end
end
