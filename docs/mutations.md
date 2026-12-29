Mutations
=========

Each mutation is a question about your code. An alive mutation means that your tests
do not answer it. This page explains the kinds of mutations mutant generates, what each
one asks, and how to respond.

There are always [two ways to respond](/README.md#what-is-an-alive-mutation): keep the
mutated code, or add the missing test. Which one is more likely depends on the class of the
mutation:

* A [semantic reduction](#semantic-reductions) does less than the original code, or accepts
  less. It asks: **can this code be simpler?** When the answer is yes, keep the mutated code.
* An [orthogonal replacement](#orthogonal-replacements) does something else instead. It
  asks: **would you notice if this was wrong?** The mutated code is rarely what you want, so
  add a test.

The examples below are not exhaustive. To see every mutation of a piece of code, run:

```sh
mutant util mutation -e 'def adult? = age >= 18'
```

## Where to start

When a subject has many alive mutations, look at the ones of the whole method first.
Mutant replaces the method body with `raise`, with `super`, and with nothing:

```diff
 def total(items)
-  items.sum
+  raise
 end
```

If the `raise` is alive, no selected test calls the method and notices the exception. All
other mutations of the method are then alive for the same reason, so write a first test
instead of reading them. The same goes for the `raise` in the body of a block.

If you do have tests for the method, mutant may not have selected them. See
[Test Selection](/docs/test-selection.md).

## Semantic reductions

### Removed statement

```diff
-log(item)
 save(item)
```

*Does this statement have to be here?* Either nothing depends on the statement and you can
delete it, or its effect is not tested. Assert on the effect: here, that something was logged.

### Removed call

```diff
-name.to_s
+name
```

```diff
-users.sort_by(&:age).reverse
+users.sort_by(&:age)
```

*Does this call change anything?* With the first diff alive, all tests pass a string already.
Remove the conversion, or add a test with a value that needs it. With the second one alive, the
tests likely have a single user, or do not check the order.

### Removed or empty argument

```diff
-find(id, scope)
+find(id)
```

```diff
-find(id, scope)
+find(id, nil)
```

*Does this argument matter?* Drop it if the default is good enough. Otherwise add a test with a
result that depends on it.

### Fixed condition

```diff
-return cached if cached?
+return cached if true
 load
```

```diff
-admin? || owner?
+admin?
```

*Do both outcomes occur?* The first diff is alive when no test reaches `load`, and the second
one when no test has an owner that is not an admin. Add the missing case, or remove the
condition when that case cannot happen.

### Stricter method

| Original        | Mutation                     | What the original also accepts                       |
| --------------- | ---------------------------- | ---------------------------------------------------- |
| `hash[key]`     | `hash.fetch(key)`            | A missing key                                        |
| `a >= b`        | `a > b`, `a == b`            | The boundary, or the values beyond it                |
| `a == b`        | `a.eql?(b)`, `a.equal?(b)`   | Values of another type, or another object            |
| `a.is_a?(B)`    | `a.instance_of?(B)`          | Instances of subclasses                              |
| `a.to_s`        | `a.to_str`                   | Objects that are not strings                         |
| `a.to_i`        | `a.to_int`                   | Objects that are not integers, such as `"1"`         |
| `a&.b`          | `a.b`                        | `nil`                                                |
| `a.map { b }`   | `a.each { b }`               | A use of the returned values                         |
| `a.gsub(b, c)`  | `a.sub(b, c)`                | More than one match                                  |

*Do you need to accept this much?* If the stricter method fits, use it: it states what the code
expects, and fails early when that is wrong. Otherwise add a test for the value only the
original accepts, such as `age == 18` for `age >= 18`.

### Simpler signature

```diff
-def greet(name = 'you')
+def greet(name)
   puts(name)
 end
```

*Does anybody leave this out?* Remove the default, or add a test that relies on it.

### Removed error handling

```diff
 def items(input)
   parse(input)
-rescue ParseError
-  []
 end
```

*Can this error happen?* Add a test that causes the error, or remove the `rescue`. The same
goes for `ensure`: test that the cleanup runs, also when the body raises.

### Shorter way to say the same

```diff
-self.name
+name
```

```diff
-::Config::Loader
+Config::Loader
```

*Is the longer form needed?* These are usually safe to keep as they are more direct, and the
result is the same. In a class with `attr_reader :name`, mutant also mutates `@name` to `name`.

## Orthogonal replacements

### Other value

```diff
-retries(3)
+retries(4)
```

```diff
-status(:open)
+status(:open__mutant__)
```

*Does a test depend on this exact value?* Mutant replaces `true` with `false`, integers with
their neighbours, `0`, `1` and an arbitrary other number, and strings with an empty one. A test
that repeats the value detects the change, but one that shows its effect is better: that the
fourth attempt does not happen.

### Opposite method

```diff
-price + tax
+price - tax
```

```diff
-users.select(&:active?)
+users.reject(&:active?)
```

*Do the tests check the result, or only that the code runs?* Test with values for which the two
differ. Zero is a bad choice for `tax`, and so is an empty list of users.

### Swapped logic

```diff
-admin? || owner?
+admin? && owner?
```

*Do the tests tell the combinations apart?* Add cases in which exactly one side is true.

## Mutations you cannot kill

Sometimes the mutated code behaves the same as the original, but you still prefer the original,
for example because it is faster or easier to read. First check if a different way to write the
code avoids the mutation. If not, exclude it:

* To skip a method, disable it [inline](/docs/configuration.md#processing-comments), or add it to
  [`ignore`](/docs/configuration.md#matcher).
* To skip certain code everywhere, such as log statements, use
  [`ignore_patterns`](/docs/configuration.md#mutation).

Orthogonal replacements cause most of these cases, because mutant tries them without knowing what
the code is for.

The default `light` operators leave out replacements that are often noise, such as `==` with
`eql?` or `first` with `last`. Set [`operators: full`](/docs/configuration.md#mutation) to
include them.
