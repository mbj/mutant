# frozen_string_literal: true

# A class with typical methods, which the benchmarks match and mutate. It is part
# of the input, so a change to it changes what they measure.
class DuelInvoice
  Line = Struct.new(:name, :price, :quantity, :discount)

  attr_reader :lines, :currency

  def initialize(lines, currency: 'EUR', country: nil)
    @lines    = lines
    @currency = currency
    @country  = country
  end

  def empty? = lines.empty?

  # Total of a line, after its discount
  def line_total(line)
    total = line.price * line.quantity
    total -= total * line.discount / 100 if line.discount
    total.round(2)
  end

  def subtotal
    lines.map { |line| line_total(line) }.sum
  end

  def shipping(express: false)
    return 0 if subtotal > 100 && !express

    case @country
    when 'DE', 'AT' then express ? 9.5 : 4.5
    when nil then fail ArgumentError, 'country missing'
    else
      express ? 25 : 12
    end
  end

  # Looks up the lines whose name matches
  def search(query, limit: 10)
    pattern = /\A#{Regexp.escape(query)}\s*(\d+)?\z/i

    lines.each_with_object([]) do |line, found|
      break found if found.length >= limit

      match = pattern.match(line.name) or next
      found << { line: line, number: match[1]&.to_i, exact: line.name == query }
    end
  end

  def self.parse(input)
    rows = input.each_line.reject { |row| row.start_with?('#') }

    new(rows.map do |row|
      name, price, quantity, discount = row.chomp.split(';')
      Line.new(name, Float(price), Integer(quantity || 1), discount&.to_f)
    end)
  rescue ArgumentError, TypeError => e
    warn("invalid invoice: #{e.message}")
    nil
  end

private

  def summary(format = :text)
    case { format: format, count: lines.length }
    in { format: :text, count: 0 } then 'nothing'
    in { format: :text, count: Integer => count } then "#{count} lines, #{subtotal} #{currency}"
    in { format: :json, count: } then { count:, subtotal: subtotal }.to_s
    end
  end
end
