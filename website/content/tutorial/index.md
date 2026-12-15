<!-- Updated from the supplied Roc 0.1.0 tutorial draft on 2026-11-29. Prose and code retained; release wording, links, contents, and unfinished-section markers adapted for the website. -->

# Tutorial

Welcome to Roc!

This tutorial will teach you how to build Roc applications. Along the way, you'll learn how to write tests, use the REPL, and more!

If you get stuck, friendly people will be happy to help if you open a topic in [#beginners](https://roc.zulipchat.com/#narrow/channel/231634-beginners/) on our [group chat](https://roc.zulipchat.com/) and ask for assistance!

<details class="tutorial-contents">
<summary>On this page</summary>

- [Installation](#installation)
- [REPL](#the-repl)
- [Building an application](#building-an-application)
- [Records](#records)
- [Tags](#tags)
- [Lists](#lists)
- [Method calling](#method-calling)
- [The pipe operator `|>`](#the-pipe-operator)
- [More on Lists](#more-on-lists)
- [Error handling](#error-handling)
- [Loops and folds](#for-and-fold)
- [Types](#types)
- [Nominal types](#nominal-types)
- [Type modules](#modules)
- [How to make and import packages](#packages)
- [Importing files](#importing-files)
- [Side effects](#side-effects)
- [Platforms](#platforms)
- [Crashing and debugging](#crashing)
- [Other useful commands](#useful-commands)
- [Additional resources](#additional-resources)

</details>

## Installation {#installation}

Before you start, please follow the [installation instructions](/install/). This tutorial targets Roc 0.1.0.

## REPL {#the-repl}

Let's start by getting acquainted with Roc's [_Read-Eval-Print-Loop_](https://en.wikipedia.org/wiki/Read%E2%80%93eval%E2%80%93print_loop), or **REPL** for short.

Just open a terminal and enter `roc repl`:

```sh
roc repl
```

This allows you to play with Roc without creating a file.

### Hello, World! {#hello-world}

Try typing this in the REPL and pressing Enter:

<!-- roc-tutorial: {"id":"repl-hello","mode":"repl","stdout":"\"Hello, World!\"\n"} -->
```roc
"Hello, World!"
```

The REPL should cheerfully display the following:

```text
"Hello, World!"
```

Congratulations! You've just written your first Roc code.

### Naming things {#naming-things}

When you entered the _expression_ `"Hello, World!"`, the REPL printed it back out.

You can assign specific names to expressions. Try entering these lines:

<!-- roc-tutorial: {"id":"repl-names","mode":"repl","stdout":"assigned `greeting`\nassigned `audience`\n"} -->
```roc
greeting = "Hi"
audience = "World"
```

From now until you exit the REPL, you can refer to either `greeting` or `audience` by those names! We'll use these later on in the tutorial.

### Comments {#comments}

Whenever you write `#` (except inside a string) it means that the rest of the line is a comment, and will not affect the
running program. For example, the following code contains two comments:

<!-- roc-tutorial: {"id":"comments","mode":"fragment"} -->
```roc
# Diameter of the Earth
diameter = 12756 # kilometers
```

Roc does not have multiline comment syntax (but most editors have a keyboard shortcut such as Ctrl-/ to comment out the selected code).

### Doc comments {#doc-comments}

Comments that begin with `##` are "doc comments" which will be included in generated documentation, produced with the command `roc docs`. They can include code blocks by adding five spaces after `##`.

<!-- roc-tutorial: {"id":"doc-comments","mode":"fragment"} -->
```roc
## This is a comment for documentation, and includes a code block.
##
##     x = 2
##     y = x + 1
```

Like other comments, doc comments do not affect the running program.

### Arithmetic {#arithmetic}

Now let's try using an _operator_, specifically the `+` operator. Enter this:

<!-- roc-tutorial: {"id":"repl-arithmetic","mode":"repl","stdout":"2.0\n"} -->
```roc
1 + 1
```

According to the REPL, one plus one equals two. Sounds right!

Roc will respect [order of operations](https://en.wikipedia.org/wiki/Order_of_operations) when using multiple arithmetic operators like `+` and `-`, but you can use parentheses to specify exactly how they should be grouped, for example:

<!-- roc-tutorial: {"id":"repl-arithmetic2","mode":"repl","stdout":"-1.0\n"} -->
```roc
1 + 2 * (3 - 4)
```

### Calling functions {#calling-functions}

Now let's try calling a function:

<!-- roc-tutorial: {"id":"repl-functions","mode":"repl","stdout":"\"Hi there.\"\n"} -->
```roc
Str.concat("Hi ", "there.")
```

Here we're calling the builtin `Str.concat` function and passing it two arguments: the string `"Hi "` and the string `"there."`. This _concatenates_ the two strings together (that is, it puts one after the other) and returns the resulting combined string of `"Hi there."`.

The `Str.concat` function has a dot in its name. In `Str.concat`, `Str` is the string type, and `concat` is a function associated with that type.

### String interpolation {#string-interpolation}

An alternative syntax for `Str.concat` is _string interpolation_, which looks like this:

<!-- roc-tutorial: {"id":"repl-interpolation","mode":"repl","stdout":"assigned `greeting`\nassigned `audience`\n\"Hi there, World.\"\n","setup":"greeting = \"Hi\"\naudience = \"World\"\n"} -->
```roc
"${greeting} there, ${audience}."
```

> Note: There are many other ways to put strings together! Check out the [documentation](/docs/stable/Str/) for the `Str` type for more.

You can put entire single-line expressions inside the `${...}` in string interpolation. For example:

<!-- roc-tutorial: {"id":"repl-interpolation2","mode":"repl","stdout":"\"Two plus three is: 5\"\n"} -->
```roc
"Two plus three is: ${U8.to_str(2 + 3)}"
```

In an ordinary string interpolation, each interpolated expression must also produce a string; Roc does not automatically convert other types. For this reason, we cannot just write `${2 + 3}` because `2 + 3` is a number, not a string; we have to convert this number to a string, which is what the `U8.to_str` builtin function does.

`U8` is a builtin type that represents 8-bit unsigned integers, with values ranging from 0 to 255. Since `U8.to_str` expects a `U8` as input, Roc knows that the argument `2 + 3` must be a `U8`, and it infers that `2` and `3` are both `U8` integers as well. Roc can infer the type of almost everything in your code, so you don't have to write many type annotations. Let's see which integer types are available.

### Integers {#integers}

Here are the different integer types that Roc supports:

| Range                                                                                                             | Type   |
| ----------------------------------------------------------------------------------------------------------------- | ------ |
| `-128` <br> `127`                                                                                                 | `I8`   |
| `0` <br> `255`                                                                                                    | `U8`   |
| `-32_768` <br> `32_767`                                                                                           | `I16`  |
| `0` <br> `65_535`                                                                                                 | `U16`  |
| `-2_147_483_648` <br> `2_147_483_647`                                                                             | `I32`  |
| `0` <br>`4_294_967_295` (over 4 billion)                                                                          | `U32`  |
| `-9_223_372_036_854_775_808` <br> `9_223_372_036_854_775_807`                                                     | `I64`  |
| `0` <br>`18_446_744_073_709_551_615` (over 18 quintillion)                                                        | `U64`  |
| `-170_141_183_460_469_231_731_687_303_715_884_105_728` <br> `170_141_183_460_469_231_731_687_303_715_884_105_727` | `I128` |
| `0` <br>`340_282_366_920_938_463_463_374_607_431_768_211_455` (over 340 undecillion)                              | `U128` |

The `I` in `I8`, `I16`, etc., stands for **I**nteger: as you can see, these types include both negative and positive integers. The `U` in `U8`, `U16`, etc., stands for **U**nsigned: these types exclude negative integers. The number next to `I` or `U` indicates the number of bits. For example, a `U8` value has 8 bits, which explains why there are 256 possible values (from 0 to 255). Indeed, 2⁸ = 256.

When you write `42`, how does Roc know which type to use? Well, it will do its best to infer the type from the context. For example, if you use `42` as an index in a list, Roc will know that this is `U64`, since indexing in Roc expects `U64` integers. And if you pass `42` to a function that explicitly requires a `U8` (we will see how later), then Roc will know it's a `U8`. However, sometimes there just isn't enough information for Roc to guess what you mean. In this case, Roc will default to the `Dec` type, which we will discuss shortly. If you really want a `U8` instead, you have to be explicit.

The first option to specify that you want a `U8` integer is to append `.U8` to the integer:

<!-- roc-tutorial: {"id":"integer-type-suffix","mode":"fragment"} -->
```roc
answer = 42.U8
```

The second option is to use a type annotation, like this:

<!-- roc-tutorial: {"id":"integer-type-annotation","mode":"fragment"} -->
```roc
answer : U8
answer = 42
```

We will discuss type annotations in more detail later in this tutorial.

### Integer literals {#number-literals}

Integer literals can be written in [hexadecimal](https://en.wikipedia.org/wiki/Hexadecimal) form by prefixing with `0x` followed by hexadecimal characters (`a` - `f` in addition to `0` - `9`). For example, writing `0xfe` or `0xFE` is the same as writing `254`.

Similarly, the prefix `0b` specifies [binary](https://en.wikipedia.org/wiki/Binary_number) integers. Writing `0b00011010` is the same as writing `26`.

And the prefix `0o` specifies [octal](https://en.wikipedia.org/wiki/Octal) integers. Writing `0o761` is the same as writing `497` (= 7×8² + 6×8 + 1).

Lastly, a character between single quotes is interpreted as the corresponding [Unicode codepoint](https://en.wikipedia.org/wiki/Code_point) value. For example, writing `'A'` is the same as writing 0x41 or 65, and writing the Rock emoji `'🤘'` is the same as writing 0x1F918 or 129304 (because 0x41 and 0x1F918 are the values assigned to these characters by the Unicode standard).

Try entering these values in the REPL:

<!-- roc-tutorial: {"id":"number-literals","mode":"fragment"} -->
```roc
1_000_000.U64 # 1000000
0xFE.U8 # 254
0b0001_1010.U16 # 26
0o761.U16 # 497
'🤘'.U64 # 129304
```

> Note: Underscores in integer literals are ignored, so they can be used to make the integer easier to read.

### Fractions {#fractions}

Roc also has three fractional types:

- `F32`, a 32-bit [floating-point number](https://en.wikipedia.org/wiki/IEEE_754)
- `F64`, a 64-bit [floating-point number](https://en.wikipedia.org/wiki/IEEE_754)
- `Dec`, a 128-bit decimal [fixed-point number](https://en.wikipedia.org/wiki/Fixed-point_arithmetic)

These are different from integers, they can represent numbers with fractional components, such as 1.5 and -0.123.

`Dec` is the best default choice for representing [base-10 decimal numbers](https://en.wikipedia.org/wiki/Decimal) like [currency](https://en.wikipedia.org/wiki/Currency), because it is base-10 under the hood. In contrast, `F64` and `F32` are [base-2](https://en.wikipedia.org/wiki/Binary_number) under the hood, which can lead to decimal precision loss even when doing addition and subtraction. For example, try entering the following expressions in the REPL:

<!-- roc-tutorial: {"id":"floating-point-error","mode":"fragment"} -->
```roc
0.1.F64 + 0.2.F64 # 0.30000000000000004
0.1 + 0.2 # 0.3
```

When using `F64`, the sum is not exactly equal to 0.3, whereas when using `Dec` (the default), 0.1 + 0.2 returns precisely 0.3.

> Note: While `Dec` never loses precision with addition or subtraction, it can lose precision with other operations. For example, calculating 1/3 returns 0.333333333333333333 (with eighteen 3s instead of an infinity), and calculating (1/3)*3 returns 0.999999999999999999 instead of 1.0.

`F32` and `F64` have direct hardware support on common processors today. There is no hardware support for fixed-point decimals, so under the hood, a `Dec` is an `I128`; operations on it perform [base-10 fixed-point arithmetic](https://en.wikipedia.org/wiki/Fixed-point_arithmetic) with 18 digits after the decimal point.

There are some use cases where `F64` and `F32` can be better choices than `Dec` despite their precision drawbacks. For example, in graphical applications they can be a better choice for representing coordinates because they take up less memory, various relevant calculations run faster, and decimal precision loss isn't as big a concern when dealing with screen coordinates as it is when dealing with something like currency.

Let's step back for a second: you have installed Roc, used the REPL, learned about strings, numbers, and functions. Now let's move out of the REPL (enter `:q`) and create our first Roc application!

## Building an application {#building-an-application}

<span id="the-main-function"></span>

Make a file named `main.roc` and put this in it:

<!-- roc-tutorial: {"id":"first-app","mode":"run","stdout":"Hi there, from inside a Roc app. 🎉\n"} -->
```roc
main! = |_args| {
    echo!("Hi there, from inside a Roc app. 🎉\n")
    Ok({})
}
```

Try running this with:

```sh
roc main.roc
```

You should see this:

```text
Hi there, from inside a Roc app. 🎉
```

Congratulations, you've written your first Roc application! We'll explain this code later, but let's play around a bit first.

### Definitions {#defs}

<span id="constants"></span>

Try modifying the program like this:

<!-- roc-tutorial: {"id":"definitions","mode":"run","stdout":"There are 5 animals.\n"} -->
```roc
birds = 3
iguanas = 2
total_str = U8.to_str(birds + iguanas)

main! = |_args| {
    echo!("There are ${total_str} animals.\n")
    Ok({})
}
```

Now run `roc main.roc` again (or just `roc` since the default program name is `main.roc`).

You should see this:

```text
There are 5 animals.
```

`main.roc` now has four definitions (_defs_ for short): `birds`, `iguanas`, `total_str`, and `main!`.

A definition names an expression.

- The first two defs assign the names `birds` and `iguanas` to the expressions `3` and `2`.
- The next def assigns the name `total_str` to the expression `U8.to_str(birds + iguanas)`.
- Finally, the last def assigns the name `main!` to the function `|_args| { ... }` (in Roc, functions are values like any other).

Once we have a def, we can use its name in other expressions. For example, the `total_str` expression refers to `birds` and `iguanas`, and `echo!("There are ${total_str} animals.\n")` refers to `total_str`.

You can name a def using any combination of letters and numbers, but they have to start with a lowercase letter.

Note: Defs are constant; they can't be reassigned. We'd get a `duplicate definition` warning if we wrote these two defs in the same scope:

<!-- roc-tutorial: {"id":"shadowing","mode":"fragment"} -->
```roc
birds = 3
birds = 2
```

We will see later how to create a variable that can be reassigned, but for now, let's stick to constants.

### Defining functions {#defining-functions}

So far we've called builtin functions like `U8.to_str`, `Str.concat`, and `echo!`, and we've defined the entry-point function `main!`. Now let's define a function of our own.

<!-- roc-tutorial: {"id":"defining-functions","mode":"run","stdout":"There are 5 animals.\n"} -->
```roc
birds = 3
iguanas = 2
total_str = add_and_stringify(birds, iguanas)

main! = |_args| {
    echo!("There are ${total_str} animals.\n")
    Ok({})
}

add_and_stringify = |num1, num2| { U8.to_str(num1 + num2) }
```

This new `add_and_stringify` function we've defined accepts two numbers, adds them, calls `U8.to_str` on the result, and returns that.

The `|num1, num2|` syntax defines a function's arguments, and the expression after that is the body of the function: `{ U8.to_str(num1 + num2) }`.

When a function is called, the body gets evaluated, and the last expression is automatically returned (you could use `return`, but it's not needed here). When a function body contains a single expression, the curly braces are optional. For example, we could have defined the `add_and_stringify` function like this:

<!-- roc-tutorial: {"id":"defining-functions-optional-braces","mode":"fragment"} -->
```roc
add_and_stringify = |num1, num2| U8.to_str(num1 + num2)
```

Now's a good time to try writing your own functions. Try creating a function (for example a function that computes the square of its input), then call it in the `main!` function and display the output using `echo!`.

> Note: The `Str.inspect` function converts any value to a `Str` so you can easily inspect it. For example: `echo!("${Str.inspect(iguanas)}\n")`. You can also use a `dbg` statement like `dbg iguanas` (more on this later).

### `if` expressions {#if-expressions}

<span id="if-else"></span>

Let's modify this function to return an empty string if the numbers add to zero.

<!-- roc-tutorial: {"id":"if","mode":"fragment"} -->
```roc
add_and_stringify = |num1, num2| {
    sum = num1 + num2

    if sum == 0 {
        ""
    } else {
        U8.to_str(sum)
    }
}
```

We did two things here:

- We introduced a _local def_ named `sum`, and set it equal to `num1 + num2`. Because we defined `sum` inside `add_and_stringify`, it's _local_ to that scope and can't be accessed outside that function.
- We added an `if`/`else` conditional to return either `""` or `U8.to_str(sum)` depending on whether `sum` equals zero.

> Note: You can combine conditions with `and` and `or`, and negate them with `!`, for example: `if foo == 1 and !(bar < 5 or bar > 10) ...`.


Because `if`/`else` is an expression which evaluates to a value, and since a value can only have one type, both branches must have the same type. For example, if the first branch evaluates to a string, then the second branch must also evaluate to a string.

Note that Roc ignores newlines, so the `if`/`else` expression could be written on a single line. Moreover, since both branches contain a single expression, the curly braces can be removed:

<!-- roc-tutorial: {"id":"if2","mode":"fragment"} -->
```roc
add_and_stringify = |num1, num2| {
    sum = num1 + num2
    if (sum == 0) "" else U8.to_str(sum)
}
```

> Note: For a one-line `if`/`else` expression, the condition is usually placed between parentheses, for readability.

### `else if` expressions {#else-if}

We can combine `if` and `else` to get `else if`, like so:

<!-- roc-tutorial: {"id":"else-if","mode":"fragment"} -->
```roc
add_and_stringify = |num1, num2| {
    sum = num1 + num2

    if sum == 0 {
        ""
    } else if sum < 0 {
        "negative"
    } else {
        U8.to_str(sum)
    }
}
```

Note that `else if` is not a separate language keyword! It's just an `if`/`else` expression where the `else` branch contains another `if`/`else` expression. The following code is equivalent (but less common):

<!-- roc-tutorial: {"id":"else-if2","mode":"fragment"} -->
```roc
add_and_stringify = |num1, num2| {
    sum = num1 + num2

    if sum == 0 {
        ""
    } else {
        if sum < 0 {
            "negative"
        } else {
            U8.to_str(sum)
        }
    }
}
```

## Records {#records}

<span id="conditionals-and-collections"></span>

Currently our `add_and_stringify` function takes two arguments. We can instead make it take one argument like so:

<!-- roc-tutorial: {"id":"records","mode":"fragment"} -->
```roc
total = add_and_stringify({ birds: 5, iguanas: 7 })

add_and_stringify = |counts| U8.to_str(counts.birds + counts.iguanas)
```

The function now takes a _record_, which is a group of named values. Records are not [objects](https://en.wikipedia.org/wiki/Object_\(computer_science\)); they don't have methods or inheritance, they just store information.

The expression `{ birds: 5, iguanas: 7 }` defines a record with two _fields_ (the `birds` field and the `iguanas` field) and then assigns the number `5` to the `birds` field and the number `7` to the `iguanas` field. Order doesn't matter with record fields; we could have also specified `iguanas` first and `birds` second, and Roc would consider it the exact same record.

When we write `counts.birds`, it accesses the `birds` field of the `counts` record, and when we write `counts.iguanas` it accesses the `iguanas` field.

When we use [`==`](/docs/stable/langref/operators/#comparison-operators) on records, it compares all the fields in both records with `==`, and only considers the two records equal if all of their fields are equal. If one record has more fields than the other, or if the types associated with a given field are different between one field and the other, the Roc compiler will give an error at build time.

> **Note:** Some other languages have a concept of "identity equality" that's separate from the "structural equality" we just described. Roc does not have a concept of identity equality; this is the only way equality works!

### Accepting extra fields {#accepting-extra-fields}

The `add_and_stringify` function will accept any record with at least the fields `birds` and `iguanas`, but it will also accept records with more fields. For example:

<!-- roc-tutorial: {"id":"extra-fields","mode":"fragment"} -->
```roc
total = add_and_stringify({ birds: 5, iguanas: 7 })

total_with_note = add_and_stringify({ birds: 4, iguanas: 3, note: "Whee!" })

add_and_stringify = |counts| U8.to_str(counts.birds + counts.iguanas)
```

In this example, the `note` field is unused by the `add_and_stringify` function.

This works because `add_and_stringify` only uses `counts.birds` and `counts.iguanas`. If we were to use `counts.note` inside `add_and_stringify`, then we would get an error because `total` is calling `add_and_stringify` passing a record that doesn't have a `note` field.

### Record shorthand {#record-shorthand}

Sometimes we assign a def to a field that happens to have the same name—for example, `{ birds: birds, iguanas: iguanas }`.
In these cases, we can shorten it to writing the name of the def alone—for example, `{ birds, iguanas }`. We can do this with as many fields as we like; here are several different ways to define the same record:

<!-- roc-tutorial: {"id":"record-shorthand","mode":"fragment"} -->
```roc
x = 1
y = 2
rec1 = { x: x, y: y }
rec2 = { x, y }
rec3 = { x: x, y }
rec4 = { x, y: y }
```

For a single-field record, write either `{ birds: birds }` or `{ birds, }` with a comma. Without the comma, `{ birds }` is not a record: it's a block that evaluates to `birds`.

### Record destructuring {#record-destructuring}

We can use _destructuring_ to avoid naming a record in a function argument, instead giving names to its individual fields:

<!-- roc-tutorial: {"id":"record-destructuring","mode":"fragment"} -->
```roc
add_and_stringify = |{ birds, iguanas }| U8.to_str(birds + iguanas)
```

Here, we've _destructured_ the record to create a `birds` def that's assigned to the record's `birds` field, and an `iguanas` def that's assigned to the record's `iguanas` field. A record pattern without `..` lists exactly the fields it matches, so this function would not accept the record passed to `add_and_stringify` in the `total_with_note` definition. Add `..` to allow records with additional fields:

<!-- roc-tutorial: {"id":"record-destructuring2","mode":"fragment"} -->
```roc
add_and_stringify = |{ birds, iguanas, .. }| U8.to_str(birds + iguanas)
```

We can also customize the names if we like:

<!-- roc-tutorial: {"id":"record-rest","mode":"fragment"} -->
```roc
add_and_stringify = |{ birds, iguanas: lizards, .. }| U8.to_str(birds + lizards)
```

In this version, we created a `lizards` def that's assigned to the record's `iguanas` field. (We could also do something similar with the `birds` field if we like.)

Finally, destructuring can be used in defs too:

<!-- roc-tutorial: {"id":"defs-destructuring","mode":"fragment"} -->
```roc
{ x, y } = { x: 5, y: 10 }
```

### Making records from other records {#making-records-from-other-records}

So far we've only constructed records from scratch, by specifying all of their fields. We can also construct new records by using another record to use as a starting point, and then specifying only the fields we want to be different. For example, here are two ways to get the same record:

<!-- roc-tutorial: {"id":"record-update","mode":"fragment"} -->
```roc
original = { birds: 5, zebras: 2, iguanas: 7, goats: 1 }

from_scratch = { birds: 4, zebras: 2, iguanas: 3, goats: 1 }
from_original = { ..original, birds: 4, iguanas: 3 }
```

The `from_scratch` and `from_original` records are equal, although they're defined in different ways.

- `from_scratch` was built using the same record syntax we've been using up to this point.
- `from_original` was created using the contents of `original` as defaults for fields that it didn't specify after `..original`.

A record update can only replace fields that the original record already has, and each new value must have the same type as the value it replaces. This means `{ ..original, dolphins: 8 }` is an error, because `original` has no `dolphins` field. To make a record with additional fields, write out all of its fields:

<!-- roc-tutorial: {"id":"record-add","mode":"fragment"} -->
```roc
from_original_more = {
    birds: 4,
    zebras: original.zebras,
    iguanas: 3,
    goats: original.goats,
    dolphins: 8,
}
```

Lastly, you can combine `..` and destructuring to copy a record except for some fields:

<!-- roc-tutorial: {"id":"record-add-2","mode":"fragment"} -->
```roc
{ birds, zebras: _, ..from_original_less } = original
```

The `from_original_less` record is a copy of the `original` record, but without the `birds` and `zebras` fields. The value of the `birds` field is assigned to a new def named `birds`, while the value of the `zebras` field is simply ignored (that's what the underscore `_` means here).

### Tuples {#tuples}

Like records, tuples are fixed-length and can't be iterated over. Also, they can contain values of different types. The difference is that in a record, fields are labeled (and their position doesn't matter), whereas in a tuple, each field is specified by its position, starting at 0.

<!-- roc-tutorial: {"id":"tuples","mode":"fragment"} -->
```roc
bart = ("Simpson", 10, "Krusty Burger")

name = bart.0 # "Simpson"
age = bart.1 # 10
favorite_food = bart.2 # "Krusty Burger"
```

Another way to access the tuple's fields is to use destructuring (similar to [record destructuring](#record-destructuring)):

<!-- roc-tutorial: {"id":"tuple-destructuring","mode":"fragment"} -->
```roc
(name, age, favorite_food) = bart
```

We can ignore any field while destructuring by using an underscore:

<!-- roc-tutorial: {"id":"tuple-ignore-field","mode":"fragment"} -->
```roc
(name, _, favorite_food) = bart
```

<details>
    <summary>Pronouncing Tuple</summary>
    By the way, there are two common ways to pronounce "tuple"—one sounds like "two-pull" and the other rhymes with "supple"—and although no clear consensus has emerged in the programming world, people seem generally accepting when others pronounce it differently than they do.
</details>

## Tags {#tags}

Sometimes we want to represent the fact that something can have one of several values.

<!-- roc-tutorial: {"id":"tags","mode":"fragment"} -->
```roc
stoplight_color = |signal| {
    if signal > 100 {
        Red
    } else if signal > 0 {
        Yellow
    } else {
        Green
    }
}
```

Here, `stoplight_color` can return one of three values: `Red`, `Yellow`, or `Green`. The capitalization is very important! If these were lowercase (`red`, `yellow`, `green`), then they would refer to defs. However, because they are capitalized, they instead refer to _tags_.

A tag is a literal value just like a number or a string. Similarly to how you can write the number `42` or the string `"forty-two"` without defining them first, you can also write the tag `FortyTwo` without defining it first. Also, similarly to how `42 == 42` and `"forty-two" == "forty-two"`, it's also the case that `FortyTwo == FortyTwo`.

### Pattern matching {#pattern-matching}

Let's say we wanted to turn `stoplight_color` from a `Red`, `Green`, or `Yellow` tag into a string. Here's one way we could do that:

<!-- roc-tutorial: {"id":"tags-to-strings","mode":"fragment"} -->
```roc
stoplight_str = |color| {
    if color == Red {
        "red"
    } else if color == Green {
        "green"
    } else {
        "yellow"
    }
}
```

We can express this logic more concisely using `match` instead of `if`/`else`:

<!-- roc-tutorial: {"id":"match-tags","mode":"fragment"} -->
```roc
stoplight_str = |color| {
    match color {
        Red => "red"
        Green => "green"
        Yellow => "yellow"
    }
}
```

### Exhaustiveness {#exhaustiveness}

Besides being more concise, there are other advantages to using `match`:

1.  We don't have to specify an `else` branch, so the code can be more self-documenting about exactly what all the options are.
2.  We get more compiler help. If we try deleting any of these branches, we'll get a compile-time error saying that we forgot to cover a case that could come up. For example, if we delete the `Green =>` branch, the compiler will say that the call `stoplight_str(color)` has an incompatible argument, assuming `color` was returned by `stoplight_color`. Roc knows this because `Green` is one of the possible colors returned by the `stoplight_color` function.

We can still have the equivalent of an `else` branch in our `match` if we like. Instead of writing `else`, we write `_ =>` like so:

<!-- roc-tutorial: {"id":"match-default","mode":"fragment"} -->
```roc
stoplight_str = |color| {
    match color {
        Red => "red"
        _ => "green or yellow"
    }
}
```

This lets us more concisely handle multiple cases. However, it has the downside that if we add a new case - for example, if we introduce the possibility of `color` being `Orange`, the compiler can no longer tell us we forgot to handle that possibility in our `match`. After all, we are handling it—just maybe not in the way we'd decide to if the compiler had drawn our attention to it!

We can make this `match` _exhaustive_ (that is, covering all possibilities) without using `_ =>` by using `|` to specify multiple matching conditions for the same branch:

<!-- roc-tutorial: {"id":"or-patterns","mode":"fragment"} -->
```roc
stoplight_str = |color| {
    match color {
        Red => "red"
        Green | Yellow => "green or yellow"
    }
}
```

You can read `Green | Yellow` as "either `Green` or `Yellow`". By writing it this way, if we introduce the possibility that `color` can be `Orange`, we'll get a compiler error telling us we forgot to cover that case in this `match`, and then we can handle it however we think is best.

We can also combine `if` and `match` to make branches more specific:

<!-- roc-tutorial: {"id":"if-match-mix","mode":"fragment"} -->
```roc
stoplight_str = |color, contrast| {
    match color {
        Red => "red"
        Green | Yellow if contrast > 75 => "green or yellow, very high contrast"
        Green | Yellow if contrast > 50 => "green or yellow, high contrast"
        Green | Yellow => "green or yellow"
    }
}
```

This is equivalent to the following function:

<!-- roc-tutorial: {"id":"if-match-mix-2","mode":"fragment"} -->
```roc
stoplight_str = |color, contrast| {
    match color {
        Red => "red"
        Green | Yellow => {
            if contrast > 75 {
                "green or yellow, very high contrast"
            } else if contrast > 50 {
                "green or yellow, high contrast"
            } else {
                "green or yellow"
            }
        }
    }
}
```

Either style can be a reasonable choice depending on the circumstances.

### Tags with payloads {#tags-with-payloads}

<span id="pattern-matching-on-tags"></span>

Tags can have _payloads_—that is, values inside them. For example:

<!-- roc-tutorial: {"id":"payloads","mode":"fragment"} -->
```roc
stoplight_color = |signal| {
    if signal > 100 {
        Red
    } else if signal > 0 {
        Yellow
    } else if signal == 0 {
        Green
    } else {
        Custom("some other color")
    }
}

stoplight_str = |color| {
    match color {
        Red => "red"
        Green | Yellow => "green or yellow"
        Custom(description) => description
    }
}
```

This makes two changes to our earlier `stoplight_color` / `stoplight_str` example:

1. Sometimes the `stoplight_color` function can return a `Custom` tag, containing the string `"some other color"` as its payload.
2. We added a `Custom` tag in our `match` expression, with a payload which we named `description` (we are deconstructing the `Custom` tag). Because we did this, we are able to refer to `description` in the body of the branch (that is, the part after the `=>`) just like a def or a function argument.

Any tag can be given a payload like this. A payload doesn't have to be a string; we could also have said (for example) `Custom({ r: 40, g: 60, b: 80 })` to specify an RGB color instead of a string. Then in our `match` expression, we could have written `Custom(record) =>` and then after the `=>` we would have used `record.r`, `record.g`, and `record.b` to access the 40, 60, 80 values. We could also have written `Custom({ r, g, b }) =>` to destructure the record, and then accessed these `r`, `g`, and `b` defs after the `=>` instead.

A tag can also have a payload with more than one value. Instead of `Custom({ r: 40, g: 60, b: 80 })` we could write `Custom(40, 60, 80)`. If we did that, then instead of destructuring a record with `Custom({ r, g, b }) =>` inside a `match` expression, we would write `Custom(r, g, b) =>` to destructure the values directly out of the payload.

We refer to whatever comes before a `=>` in a `match` expression as a pattern—so for example, in the `Custom(description) => description` branch, `Custom(description)` would be a pattern. In programming, using patterns in branching conditionals like `match` is known as [pattern matching](https://en.wikipedia.org/wiki/Pattern_matching). You may hear people say things like "let's pattern match on `Custom` here" as a way to suggest making a `match` branch that begins with something like `Custom(description) =>`.

### Booleans {#booleans}

Comparison operators (e.g., `signal > 100`) return `True` or `False`. In many programming languages, `True` and `False` are special language keywords that refer to the two [boolean](https://en.wikipedia.org/wiki/Boolean_data_type) values. In Roc, booleans do not get special keywords; instead, they are just regular tags, which is why they are capitalized. Note that they are also available as `Bool.True` and `Bool.False`.

As an example of why tags are encouraged for data modeling, in many languages it would be common to write a record like `{ name: "Richard", is_admin: True }`, but in Roc it would be preferable to write something like `{ name: "Richard", role: Admin }`. At first, the `role` field might only ever be set to `Admin` or `Normal`, but because the data has been modeled using tags instead of booleans, it's much easier to add other alternatives in the future, like `Guest` or `Moderator` - some of which might also want payloads.

## Lists {#lists}

Another thing we can do in Roc is to make a _list_ of values. Here's an example:

<!-- roc-tutorial: {"id":"lists","mode":"fragment"} -->
```roc
names = ["Sam", "Lee", "Ari"]
```

This is a list with three elements in it, all strings. We can add a fourth element using `List.append(names, "Jess")` like so:

<!-- roc-tutorial: {"id":"lists-append","mode":"fragment"} -->
```roc
other_names = List.append(names, "Jess")
```

This returns a **new** list with `"Jess"` after `"Ari"`; it doesn't modify the original list at all. All values in Roc (including lists, but also records, strings, numbers, and so on) are immutable, meaning whenever we want to "change" them, we want to instead pass them to a function which returns some variation of what was passed in.

You can get the length of the list by calling `List.len(names)`. Before we learn more about lists, let's look at alternative ways to call functions.

## Method calling {#method-calling}

A convenient shorthand for `List.len(names)` is `names.len()`. These expressions are equivalent. When you call `names.len()`, Roc's type inference knows that the type of `names` is `List`, so it translates that `names.len()` call into `List.len(names)` at compile time: the value on the left of the dot is passed as the first argument to the function. This syntax is called a _method call_ because it resembles method calls in object oriented languages, but in Roc it's really just a nice way of calling a function, nothing more.

> Note: `names.len()` is *not* the same as `names.len`. The former is a method call, while the latter refers to the `len` field of the `names` record (in this case it will cause a compilation error since `names` is a `List`, not a record).

Earlier in this tutorial, we could have used the method syntax in a few places. For example, we could have written `"Hi ".concat("there.")` instead of `Str.concat("Hi ", "there.")`, or `names.append("Jess")` instead of `List.append(names, "Jess")`.

The method call syntax is particularly nice when chaining function calls. For example, compare the following expressions:

<!-- roc-tutorial: {"id":"method-chain","mode":"fragment"} -->
```roc
abc1 = Str.concat(Str.concat("A", "B"), "C")
abc2 = "A".concat("B").concat("C")
```

The second expression is both shorter and clearer, because the call order matches the order of execution and the arguments are close to the corresponding function name.

What about the expression `U8.to_str(2 + 3)` that we encountered earlier? Well, if we replaced it with `(2 + 3).to_str()`, we would actually get a slightly different result: we would get `"5.0"` instead of `"5"`. This is because Roc wouldn't have enough information to know exactly what type of number we want, so it would default to the `Dec` type (which stands for *decimal*). A `Dec` is a 128-bit fixed-precision type which supports decimal values like 3.14159265 or -0.2. In summary, the method syntax is elegant and concise, as long as you make sure that the compiler has enough information to infer the type you want (more about types and type inference later).

## The pipe operator `|>` {#the-pipe-operator}

Consider this code:

<!-- roc-tutorial: {"id":"pipe","mode":"fragment"} -->
```roc
num = U64.from_str(Str.concat("12", "34"))
```

It concatenates the strings `"12"` and `"34"`, resulting in `"1234"`, then it parses this string into a `U64` (a 64-bit unsigned integer), wrapped inside an `Ok` tag (if there was a parsing error, it would return `Err(BadNumStr)`; more about error handling later). Can we rewrite this code into a nice chain of method calls? Well, only partly: we can replace `Str.concat("12", "34")` with `"12".concat("34")` because `"12"` is a `Str`, which has an associated `concat` function. However, if we wrote `"12".concat("34").from_str()` , we would get a `missing method` error because `"1234"` is a `Str`, which does not have an associated `from_str` function. Luckily, Roc provides a way to chain any function we want using the pipe operator `|>`:

<!-- roc-tutorial: {"id":"pipe-inline","mode":"fragment"} -->
```roc
num = "12".concat("34") |> U64.from_str
```

Such a chain of pipe calls and/or method calls is called a *pipe chain*. When a pipe chain is long, it's best to split it across multiple lines, like this:

<!-- roc-tutorial: {"id":"pipe-multiline","mode":"fragment"} -->
```roc
num = "12"
    .concat("34")
    |> U64.from_str
```

> Note: `|> U64.from_str` is equivalent to `|> U64.from_str()`, but the former is preferred.

> Note: Watch out for operator priority when mixing method calls and pipe calls on the same line: `x |> f(2) .g()` (with a space before `.g()`) is equivalent to `(x |> f(2)).g()`, but `x |> f(2).g()` (without any space before `.g()`) is equivalent to `x |> (f(2).g())`. To avoid confusion, it's best to split pipe chains across multiple lines when mixing method calls and pipe calls.

What if you want to chain operators like `+` or `*`? You can't just write `|> +2` or `|> *4`, but you do have three other options, as this code example shows:

<!-- roc-tutorial: {"id":"pipe-operators","mode":"fragment"} -->
```roc
add_two = |x| x + 2

# The following pipe chain computes (3 + 2) * 4 / 5
result = 3
    |> add_two # 3 + 2 = 5
    .times(4) # 5 * 4 = 20
    |> (|n| n / 5) # 20 / 5 = 4
```

- The first option is to create a function like `add_two` that performs the operation we want, then call that function in the pipe chain.
- The second option is to call the builtin method that corresponds to the operator we want to use. Most of Roc's operators are syntax sugar for method calls, for example `x * 4` is syntax sugar for `x.times(4)`. Here's the full list of [operators and their corresponding methods](/docs/stable/langref/operators/).
- The third option is to define a function on the spot, without naming it. Such an unnamed function is called an *anonymous function*. In this example, it's `|n| n / 5` which divides its input by 5. When you use an anonymous function in a pipe chain, make sure to surround it with parentheses. In general a named function is easier to read.

Now that you know about method calls, pipe chains, and anonymous functions, let's use that knowledge and learn more about lists.

## More on Lists {#more-on-lists}

### `List.map` {#list-map}

A common way to transform one list into another is to use `List.map`. Here's an example of how to use it:

<!-- roc-tutorial: {"id":"map","mode":"repl","stdout":"assigned `double`\nassigned `doubled`\n"} -->
```roc
double = |num| num * 2
doubled = List.map([1, 2, 3], double)
```

`List.map` takes two arguments:

1. An input list
2. A function that will be called on each element of that list

It then returns a list which it creates by calling the given function on each element in the input list. In this example, `List.map` calls the function `double` on each element in `[1, 2, 3]` to get a new list of `[2, 4, 6]`.

We can make the code more concise by switching to the method call syntax and using an anonymous function:

<!-- roc-tutorial: {"id":"map-anonymous","mode":"repl","stdout":"assigned `doubled`\n"} -->
```roc
doubled = [1, 2, 3].map(|num| num * 2)
```

### List element type compatibility {#list-element-type-compatibility}

Every element in a Roc list has to share the same type. For example, we can have a list of strings like `["Sam", "Lee", "Ari"]`, or a list of numbers like `[1, 2, 3, 4, 5]` but we can't have a list which mixes strings and numbers like `["Sam", 1, "Lee", 2, 3]`, that would be a compile-time error.

This example deliberately has a type mismatch:

<!-- roc-tutorial: {"id":"invalid-list","mode":"error","diagnostic":"TYPE MISMATCH"} -->
```roc
mixed = ["Sam", 1, "Lee", -2]
```

If we tried to give `List.map` a function that didn't work on the elements in the list, then we'd get an error at compile time. Here's a valid, and then an invalid example:

<!-- roc-tutorial: {"id":"map-negative","mode":"fragment"} -->
```roc
[-1, 2, 3, -4].map(I8.is_negative) # [True, False, False, True]
```

Note: `I8` is an 8-bit signed integer type, with values ranging from -128 to 127. The builtin `I8.is_negative` function is self-explanatory.

<!-- roc-tutorial: {"id":"map-invalid","mode":"error","diagnostic":"TYPE MISMATCH"} -->
```roc
negative = ["A", "B", "C"].map(I8.is_negative)
```

Because `I8.is_negative` works on `I8` values and not strings, calling `List.map` with `I8.is_negative` and a list of numbers works, but doing the same with a list of strings doesn't work.

Ensuring that all elements in a list share a type eliminates entire categories of problems. For example, it means that whenever you use `List.append` to add elements to a list, as long as you don't have any compile-time errors, you won't get any runtime errors from calling `List.map` afterwards, no matter what you appended to the list! More generally, it's safe to assume that unless you run out of memory, `List.map` will run successfully unless you got a compile-time error about an incompatibility (like `I8.is_negative` on a list of strings).

### Lists that hold elements of different types {#lists-that-hold-elements-of-different-types}

We can use tags with payloads to make a list that contains a mixture of different types. For example:

<!-- roc-tutorial: {"id":"tagged-list","mode":"fragment"} -->
```roc
mixed_with_tags = [StrElem("Sam"), NumElem(1), StrElem("Lee"), NumElem(-2)]

selected = mixed_with_tags.map(|elem| match elem {
    NumElem(num) => num.is_negative()
    StrElem(str) => str.starts_with("S")
})
# selected == [True, False, False, True]
```

This works because we aren't trying to call a numeric comparison on each element. Instead, we're using a `match` to tell when we've got a string or a number, and then using either a numeric comparison or `Str.starts_with` depending on which type we have.

We could take this as far as we like, adding more different tags (e.g. `BoolElem(True)`) and then adding more branches to the `match` to handle them appropriately.

### `List.any` and `List.all` {#list-any-and-list-all}

There are several functions that work like `List.map`: they walk through each element of a list and do something with it. Another is `List.any`, which returns `True` if calling the given function on the elements of the list returns `True` at least once:

<!-- roc-tutorial: {"id":"any-all","mode":"fragment"} -->
```roc
[1, 2, 3].any(I8.is_odd) # True because at least one item is odd

[1, 2, 3].any(I8.is_negative) # False because none of the items are negative
```

There's also `List.all` which only returns `True` if all the elements in the list pass the test:

<!-- roc-tutorial: {"id":"all","mode":"fragment"} -->
```roc
[1, 2, 3].all(I8.is_odd) # False because some items are not odd

[1, 2, 3].all(I8.is_positive) # True because all items are positive
```

### Removing elements from a list {#removing-elements-from-a-list}

You can also drop elements from a list. One way is `List.drop_at` - for example:

<!-- roc-tutorial: {"id":"drop-at","mode":"fragment"} -->
```roc
names = ["Sam", "Lee", "Ari"]
less_names = names.drop_at(1) # ["Sam", "Ari"]
```

Remember that the `names` list is not modified: lists are immutable.

Another way is to use `List.keep_if`, which passes each of the list's elements to the given function, and then keeps them only if that function returns `True`.

<!-- roc-tutorial: {"id":"filter","mode":"fragment"} -->
```roc
numbers = [1, 2, 3, 4, 5]
only_even = numbers.keep_if(I8.is_even) # [2, 4]
```

There's also `List.drop_if`, which does the opposite:

<!-- roc-tutorial: {"id":"drop-if","mode":"fragment"} -->
```roc
only_odd = numbers.drop_if(I8.is_even) # [1, 3, 5]
```

### Getting an individual element from a list {#getting-an-individual-element-from-a-list}

Another thing we can do with a list is to get an individual element out of it. `List.get` is a common way to do this; it takes a list and an index, and then returns the element at that index... if there is one. But what if there isn't?

<!-- roc-tutorial: {"id":"get","mode":"fragment"} -->
```roc
elem1 = ["a", "b", "c"].get(1)
elem9 = ["a", "b", "c"].get(9)
```

The answer is that `.get(1)` returns `Ok("b")` and `.get(9)` returns `Err(OutOfBounds)`. They both return tags! This is done so that the caller becomes responsible for handling the possibility that the index is outside the bounds of that particular list. Here's how calling `List.get` can look in practice:

<!-- roc-tutorial: {"id":"get2","mode":"fragment"} -->
```roc
match ["a", "b", "c"].get(index) {
    Ok(str) => "I got this string: ${str}"
    Err(OutOfBounds) => "That index was out of bounds, sorry!"
}
```

There's also `List.first`, which always gets the first element, and `List.last` which always gets the last. They return `Err(ListWasEmpty)` instead of `Err(OutOfBounds)`, because the only way they can fail is if you pass them an empty list!

### Pattern matching on lists {#pattern-matching-on-lists}

You can also pattern match on lists, like so:

<!-- roc-tutorial: {"id":"list-patterns","mode":"fragment"} -->
```roc
match_result = match my_list {
    [] => 0 # the list is empty
    [Foo, ..] => 1 # it starts with a Foo tag
    [Bar, _] => 2 # it contains a Bar tag plus any other element
    [Baz, Qux, ..] => 3 # it starts with Baz and Qux
    [Baz, Bar, Foo] => 4 # it has exactly 3 elements: Baz, Bar, and Foo
    [Baz, a, ..] => 5 # its first element is Baz, and its second we name `a`
    [Ok(a), ..] => 6 # it starts with an Ok containing a payload named `a`
    [.., Foo] => 7 # it ends with a Foo tag
    [A, B, .., C, D] => 8 # it has certain elements at the beginning and end
    [head, .. as tail] => 9 # destructure a list into a first element (head) and the rest (tail)
}
```

Here's how this works:
- The underscores mean "any value here". You can put underscores anywhere in any pattern, including for the entire pattern (it will match anything so it should be at the end).
- Each list pattern can only have one `..`, which is known as the "rest pattern" because it's where the _rest_ of the list goes.
- The first pattern to match is the one that is selected. For example, if `my_list` is equal to `[Baz, Bar, Foo]`, then `match_result` will be equal to 4, even though three later branches also match (5, 7, and 9).

Pattern matching on lists can be both more concise and more efficient (at runtime) than calling `List.get` multiple times, since each call to `List.get` requires a separate conditional to handle the different results they return.

See the [Pattern matching](#pattern-matching) section which shows different ways to do pattern matching in Roc using tags, strings, and numbers.

## Error handling {#error-handling}

<span id="try-methods"></span>

<span id="try"></span>

The `List` functions such as `List.get`, `List.first`, and `List.last` demonstrate a common pattern in Roc: operations that can fail return either an `Ok` tag with the answer (if successful), or an `Err` tag with another tag describing what went wrong (if unsuccessful). In fact, it's such a common pattern that there's a builtin type called `Try` which represents these two alternatives. Here are some examples of `Try` functions:

<!-- roc-tutorial: {"id":"handle-get","mode":"fragment"} -->
```roc
["a", "b", "c"].get(9).ok_or("")
# returns "" because that's the default we said to use if List.get returned an Err

["a", "b", "c"].get(1).is_ok()
# returns `True` because `List.get` returned an `Ok` tag. (The payload gets ignored.)

["a", "b", "c"].get(1).is_err()
# returns `False` because `List.get` did not return an `Err` tag.

[1, 2, 3].get(1).map_ok(|num| num * 10)
# returns Ok(20) because .get(1) returned Ok(2), and the payload was multiplied by 10

[1, 2, 3].get(9).map_ok(|num| num * 10)
# returns Err(OutOfBounds) because .get(9) returned Err(OutOfBounds) and .map_ok didn't touch it
```

It's common to have to chain multiple function calls where each call can return an error.
For example, let's write a function that takes a list and an index represented as a string, and returns the element at that index:

<!-- roc-tutorial: {"id":"chain-error-handling","mode":"fragment"} -->
```roc
get_with_index_str = |list, index_str| {
    match U64.from_str(index_str) {
        Ok(index) => list.get(index)
        Err(BadNumStr) => Err(InvalidIndexString)
    }
}

result1 = get_with_index_str(["a", "b", "c"], "1") # Ok("b")
result2 = get_with_index_str(["a", "b", "c"], "9") # Err(OutOfBounds)
result3 = get_with_index_str(["a", "b", "c"], "bad") # Err(InvalidIndexString)
```

The `get_with_index_str` function calls `U64.from_str` to parse the given string to a `U64`: that's a 64-bit unsigned integer, and it's the type Roc expects for indexing. If parsing succeeds, then the function returns an `Ok` with the parsed integer as the payload, otherwise it returns `Err(BadNumStr)`. We then use a `match` expression to handle both cases: in case parsing succeeds, we use the parsed index to get the corresponding element in the given list; in case it fails, we return `Err(InvalidIndexString)`.

### Syntax Sugar for Error Handling: `??` {#syntax-sugar-error-handling}

<span id="underscore-patterns"></span>

Since error handling is so common, Roc offers some syntax sugar to make the code more concise and readable.

Firstly, `x ?? y` is equivalent to `x.ok_or(y)`. For example:

<!-- roc-tutorial: {"id":"fallback","mode":"fragment"} -->
```roc
["a", "b", "c"].get(9) ?? "" # ""
["a", "b", "c"].get(1) ?? "" # "b"
```

If we wanted to write our own `ok_or` function, with the same behavior as `Try.ok_or`, we could implement it like this:

<!-- roc-tutorial: {"id":"underscore-pattern","mode":"fragment"} -->
```roc
ok_or = |result, fallback| match result {
    Ok(value) => value
    Err(_) => fallback
}

ok_or(["a", "b", "c"].get(1), "") # "b"
ok_or(["a", "b", "c"].get(9), "") # ""
```

Our `ok_or` function returns the value inside the `Ok` tag, or else the provided fallback value if the `result` was an `Err` tag instead of `Ok`. The underscore `_` in `Err(_)` means that we simply ignore the error's payload.

### The try operator `?` {#syntax-sugar-error-handling2}

<span id="the--postfix-operator"></span>

The second syntax sugar Roc offers for error handling is the `?` postfix operator, named the "try operator". It checks whether the given `Try` value is `Ok` or `Err`:

- if it's an `Ok` tag, then it simply unwraps the payload.
- if it's an `Err` tag, then it returns that tag from the current function (for this reason, the `?` operator can only be used inside a function).

For example, let's rewrite the `get_with_index_str` function using the `?` operator:

<!-- roc-tutorial: {"id":"chain-error-handling-with-try-operator","mode":"fragment"} -->
```roc
get_with_index_str = |list, index_str| {
    index = U64.from_str(index_str)?
    list.get(index)
}
```

That's much nicer, isn't it? It's equivalent to the following code:

<!-- roc-tutorial: {"id":"chain-error-handling-with-try-operator-2","mode":"fragment"} -->
```roc
get_with_index_str = |list, index_str| {
    index = match U64.from_str(index_str) {
        Ok(payload) => payload
        Err(BadNumStr) => { return Err(BadNumStr) }
    }
    list.get(index)
}
```

In fact, we can make it even more concise (although it's arguably a bit harder to read in this case):

<!-- roc-tutorial: {"id":"chain-error-handling-with-try-operator-3","mode":"fragment"} -->
```roc
get_with_index_str = |list, index_str| list.get(U64.from_str(index_str)?)
```

But wait, there's a little problem! Our earlier implementation returned `Err(InvalidIndexString)` when parsing failed, whereas our new implementation returns `Err(BadNumStr)`, which is a bit less informative. Luckily, the `?` operator supports a slightly different syntax which lets us map the error to any error we want:

<!-- roc-tutorial: {"id":"chain-error-handling-with-try-operator-map","mode":"fragment"} -->
```roc
get_with_index_str = |list, index_str| {
    index = U64.from_str(index_str) ? |_err| InvalidIndexString
    list.get(index)
}
```

> The space before the `?` is important: it tells Roc that before returning the error, it must first map it using the given function. In short, the two versions of the try operator are `x?` (which returns errors directly) and `x ? f` (which maps errors using the function `f` before returning them).

Alternatively, we could map the error using the `Try.map_err` function:

<!-- roc-tutorial: {"id":"chain-error-handling-with-try-operator-map2","mode":"fragment"} -->
```roc
get_with_index_str = |list, index_str| {
    index = U64.from_str(index_str).map_err(|_err| InvalidIndexString)?
    list.get(index)
}
```

Thanks to the try operator, your code can focus on the "happy path" (where nothing fails) and simply bubble up to the caller any error that might occur (optionally mapping it to a more informative error if needed). Your error handling code can be neatly separated, and you can rest assured that you won't forget to handle any errors, since the compiler will let you know. See these [code examples](/examples/#error-handling) for more details on error handling.

All in all, Roc recognizes that handling errors is important - and makes working with them as values as painless as possible.

Now let's talk about how to iterate over a list.

## Loops and folds {#for-and-fold}

<span id="walking-the-elements-in-a-list"></span>

We've now seen a few different ways you can transform lists. Sometimes, though, there's nothing that quite does what you want, and you might find yourself calling `List.get` repeatedly to retrieve every element in the list and use it to build up the new value you want. That approach can work, but it has a few downsides:

- Each `List.get` call returns a `Try` that must be dealt with, even though you plan to use every element in the list anyway
- There's a runtime performance overhead associated with each of these `Try`, which you won't find in other "look at every element in the list" operations like `List.keep_if`.
- It's more verbose than the alternative ways to traverse a list, which we will discuss now

Roc supports two programming styles to iterate through a list:

- A functional style using `List.fold`
- An imperative style using `for` or `while` loops

Sometimes code is easier to understand in one style, and sometimes it's easier in the other.

To see both styles, let's write a function called `digits_to_num` which takes a list of digits and returns the number they represent.

### `for` style {#for-style}

Here's an imperative-style implementation of `digits_to_num`, using a `for` loop and reassignable variables:

<!-- roc-tutorial: {"id":"for","mode":"fragment"} -->
```roc
digits_to_num = |digits| {
    var $num = 0
    for digit in digits {
        $num = ($num * 10) + digit
    }
    $num
}

digits_to_num([1, 2, 3]) # 123
digits_to_num([4, 2]) # 42
digits_to_num([]) # 0
```

Unlike a _constant_, a variable like `$num` can be reassigned. Variables must be declared using the `var` keyword, and their name must begin with `$` to easily distinguish them from constants.

This means any time you see something beginning with `$`, you know it might be reassigned somewhere (such as in a `for` loop), whereas if you don't see the `$`, there's no need to think about that possibility.

Note that vars can only be reassigned inside the function where they were declared. You can still reason easily about your program's state since mutability remains strictly local, but you can also express some algorithms more naturally using variables (especially if you come from an imperative programming language).

### `fold` style {#fold-style}

You can also implement `digits_to_num` in a functional style using `List.fold`:

<!-- roc-tutorial: {"id":"fold","mode":"fragment"} -->
```roc
digits_to_num = |digits| digits.fold(0, |num, digit| (num * 10) + digit)
```

> Note: Other languages give this operation different names, such as `walk`, `reduce`, `accumulate`, `aggregate`, `compress`, and `inject`.

Here's how this works:
- The first argument of `List.fold` is the list we want to iterate over (since we're using the method call syntax, the first argument is `digits`).
- The function maintains a state and updates it at each iteration as it goes through every element in the list. The second argument to `List.fold` is the initial state (in this example, the initial state is 0).
- As it goes through each element in the list, `List.fold` passes the current state and the current element to the given function (the third argument), and the function returns the next state.
- After `List.fold` has gone through all of the elements, it simply returns the final state.

> Note: A helpful way to remember the argument order for `List.fold` is that its arguments follow the same pattern as what we've seen with `List.map`, `List.any`, `List.keep_if`, and `List.drop_if`: the first argument is a list, and the last argument is a function. The difference here is that `List.fold` has one more argument than those other functions; the only place it could go while preserving that pattern is in the middle!

When you come from an imperative programming background, `List.fold` takes a bit of getting used to, but it's often much more concise and elegant than a `for` loop, as this `digits_to_num` example clearly shows.

The state doesn't have to be a simple integer, it can be anything you want. For example, here's a function that separates the even and odd numbers in a list, using a record as the state:

<!-- roc-tutorial: {"id":"fold-record","mode":"fragment"} -->
```roc
separate = |numbers| numbers.fold({ evens: [], odds: [] }, |state, elem| {
    if U64.is_even(elem) {
        { ..state, evens: state.evens.append(elem) }
    } else {
        { ..state, odds: state.odds.append(elem) }
    }
})

separate([1, 2, 3, 4, 5]) # { evens: [2, 4], odds: [1, 3, 5] }
```

In this example, we walk over the list `[1, 2, 3, 4, 5]` and add each element to either the `evens` or `odds` field of a `state` record: `{ evens, odds }`. By the end, that record has a list of all the even numbers in the list and a list of all the odd numbers.

Here are the arguments the function will receive, and what it will return, as `List.fold` walks over the list `[1, 2, 3, 4, 5]`:

| State                             | Element | Return Value                         |
| --------------------------------- | ------- | ------------------------------------ |
| `{ evens: [], odds: [] }`         | `1`     | `{ evens: [], odds: [1] }`           |
| `{ evens: [], odds: [1] }`        | `2`     | `{ evens: [2], odds: [1] }`          |
| `{ evens: [2], odds: [1] }`       | `3`     | `{ evens: [2], odds: [1, 3] }`       |
| `{ evens: [2], odds: [1, 3] }`    | `4`     | `{ evens: [2, 4], odds: [1, 3] }`    |
| `{ evens: [2, 4], odds: [1, 3] }` | `5`     | `{ evens: [2, 4], odds: [1, 3, 5] }` |

`List.fold` returns the final state: `{ evens: [2, 4], odds: [1, 3, 5] }`. (If the list was empty, the function would never get called and `List.fold` would return the initial state.)

There are a lot of things you can do with `List.fold`! For example, try implementing `List.map`, `List.keep_if`, or `List.drop_if` using `List.fold`, it's a good way to get the hang of it.

> In some cases, you will want to stop iterating when some condition is met. For example, if you try to implement `List.any`, you will want to stop as soon as you encounter `True`. You can do this using `List.fold_until` (give it a try!). Search for `List.fold` in the [docs](/docs/stable/) for other `fold` variants such as `List.fold_try` or `List.fold_with_index`.

### `while` loops {#while}

Roc also supports `while` loops. A `while` loop repeats as long as its condition is `True`. For example, the following function computes the sum 1 + 2 + 3 + ... until the total exceeds the given limit:

<!-- roc-tutorial: {"id":"while","mode":"fragment"} -->
```roc
first_sum_over = |limit| {
    var $total = 0
    var $n = 1
    while $total <= limit {
        $total = $total + $n
        $n = $n + 1
    }
    $total
}

first_sum_over(30) # 36.0 == 1 + 2 + 3 + 4 + 5 + 6 + 7 + 8
```

You can exit early from a `while` loop (or indeed a `for` loop) using the `break` keyword. For example:

<!-- roc-tutorial: {"id":"while2","mode":"fragment"} -->
```roc
first_sum_over = |limit| {
    var $total = 0
    var $n = 1
    while True {
        $total = $total + $n
        if ($total > limit) break
        $n = $n + 1
    }
    $total
}
```

This is not identical to the previous version: the loop runs at least once (so `first_sum_over(-1)` equals 1.0 instead of 0.0), and `$n` is not incremented during the last iteration (but this has a negligible effect on performance in this case).

> Note: The `continue` keyword is planned to be supported in a future version of Roc: it will skip to the next iteration.

### Ranges {#ranges}

Roc supports ranges like `1..=10` (from 1 to 10, inclusive) and `1..<10` (from 1 to 10, where 1 is included but 10 is excluded).

You can iterate over a range using a `for` loop, for example:

<!-- roc-tutorial: {"id":"ranges","mode":"fragment"} -->
```roc
sum_to_ten = {
    var $total = 0
    for number in 1..=10 {
        $total = $total + number
    }
    $total
}

sum_to_ten # 55.0
```

You can also use ranges with a functional style. For this, you must first convert it to an `Iter` (iterator) by calling `.iter()`, then use one of the `Iter` methods such as `Iter.fold`:

<!-- roc-tutorial: {"id":"ranges-2","mode":"fragment"} -->
```roc
sum_to_ten = (1..=10).iter().fold(0, |sum, elem| sum + elem)
```

With that, you have all the tools you need to iterate over just about anything!

## Types {#types}

Sometimes you may want to document the type of a definition. For example, you might write:

<!-- roc-tutorial: {"id":"types-comments","mode":"fragment"} -->
```roc
## Takes a first_name string and a last_name string, and returns a string
full_name = |first_name, last_name| {
    "${first_name} ${last_name}"
}
```

Comments can be valuable documentation, but they can also get out of date and become misleading. If someone changes this function and forgets to update the comment, it will no longer be accurate.

### Type annotations {#type-annotations}

Here's another way to document this function's type, which doesn't have that problem:

<!-- roc-tutorial: {"id":"types-annotation","mode":"fragment"} -->
```roc
full_name : Str, Str -> Str
full_name = |first_name, last_name| {
    "${first_name} ${last_name}"
}
```

The `full_name :` line is a type annotation. It's a strictly optional piece of metadata we can add above a def to describe its type. Unlike a comment, the Roc compiler will check type annotations for accuracy. If the annotation ever doesn't fit with the implementation, we'll get a compile-time error.

The annotation `full_name : Str, Str -> Str` says "`full_name` is a function that takes two strings as arguments and returns a string."

We can give type annotations to any value, not just functions. For example:

<!-- roc-tutorial: {"id":"types-annotation-values","mode":"fragment"} -->
```roc
first_name : Str
first_name = "Amy"

last_name : Str
last_name = "Lee"
```

These annotations say that both `first_name` and `last_name` have the type `Str`.

We can annotate records similarly. For example, we could move `first_name` and `last_name` into a record like so:

<!-- roc-tutorial: {"id":"types-annotation-records","mode":"fragment"} -->
```roc
amy : { first_name : Str, last_name : Str }
amy = { first_name: "Amy", last_name: "Lee" }

jen : { first_name : Str, last_name : Str }
jen = { first_name: "Jen", last_name: "Majura" }
```

### Type aliases {#type-aliases}

When we have a recurring record type annotation, it can be nice to give it its own name. We do this like so:

<!-- roc-tutorial: {"id":"type-aliases","mode":"fragment"} -->
```roc
Musician : { first_name : Str, last_name : Str }

amy : Musician
amy = { first_name: "Amy", last_name: "Lee" }

simone : Musician
simone = { first_name: "Simone", last_name: "Simons" }
```

Here, `Musician` is a _type alias_. A type alias is like a def, except it gives a name to a type instead of to a value. You can read `Musician : { first_name : Str, last_name : Str }` as "`Musician` is the type `{ first_name : Str, last_name : Str }`."

### Type parameters {#type-parameters}

<span id="parameterized-types"></span>

Annotations for lists must specify what type the list's elements have:

<!-- roc-tutorial: {"id":"type-parameters","mode":"fragment"} -->
```roc
names : List(Str)
names = ["Amy", "Simone", "Tarja"]
```

You can read `List(Str)` as "a list of strings." Here, `Str` is a type parameter that tells us what type of `List` we're dealing with. `List` is a parameterized type, which means it's a type that requires a type parameter. There's no way to give something a type of `List` without a type parameter. You have to specify what type of list it is, such as `List(Str)` or `List(Bool)` or `List({ first_name : Str, last_name : Str })` (or equivalently `List(Musician)`).

A parameterized type can have more than one parameter. For example, `Try` is a parameterized type with two type parameters. The first one is the `Ok` type and the second one is the `Err` type:

<!-- roc-tutorial: {"id":"type-parameters-try","mode":"fragment"} -->
```roc
parsed : Try(I64, [BadNumStr])
parsed = I64.from_str("42")
```

In this example, the `Ok` payload is an `I64` (a 64-bit signed integer), while the `Err` payload is a *tag union* that only accepts the `BadNumStr` tag (we will discuss tag unions later).

### Wildcard type (`_`) {#wildcard-type}

There are some functions that work on any list, regardless of its type parameter. For example, `List.is_empty` has this type:

<!-- roc-tutorial: {"id":"wildcard-type","mode":"fragment"} -->
```roc
is_empty : List(_) -> Bool
```

The `_` means that we are not specifying the type: it could be anything at all.

So you can call `List.is_empty(["I am a List(Str)"])` as well as `List.is_empty([True])`, and they will both work fine.

The wildcard type also comes up with empty lists. Suppose we have one function that takes a `List(Str)` and another function that takes a `List(Bool)`. We might reasonably expect to be able to pass an empty list (that is, `[]`) to either of these functions, and we can! This is because a `[]` value has the type `List(_)`. It is a "list with a wildcard type parameter", or a "list whose element type could be anything."

### Type variables {#type-variables}

Now consider the `List.rev` function, which takes a list and returns a reversed copy. Just like `List.is_empty`, it works on any type of list, but it always returns a list of the exact same type. How would you annotate this function? This is where _type variables_ come in handy:

<!-- roc-tutorial: {"id":"type-variables","mode":"fragment"} -->
```roc
rev : List(elem) -> List(elem)
```

Here, `elem` is a _type variable_. A type variable connects two or more types in the same annotation. So you can read `List(elem) -> List(elem)` as "takes a list and returns a list that has **the same element type**."

You can choose any name you like for a type variable, but it has to be lowercase. (You may have noticed all the types we've used until now are uppercase; that is no accident! Lowercase types are always type variables, so all other named types have to be uppercase.)

### Tag union types {#tag-union-types}

<span id="structural-types"></span>

We can also annotate types that include tags:

<!-- roc-tutorial: {"id":"union-types","mode":"fragment"} -->
```roc
color_from_str : Str -> [Red, Green, Yellow]
color_from_str = |string| match string {
    "red" => Red
    "green" => Green
    _ => Yellow
}
```

You can read the type `[Red, Green, Yellow]` as "a tag union of the tags `Red`, `Green`, and `Yellow`."

## Nominal types {#nominal-types}

So far we have used only builtin types like `Str`, `List`, or `U8`, as well as type aliases like `Musician`, but Roc also lets you define brand new types (not just type aliases), called _nominal types_. A nominal type is composed of two parts: the type's data, and the functions associated with that type. For example, here's a type that represents rational numbers:

<!-- roc-tutorial: {"id":"rational-definition","mode":"fragment"} -->
```roc
Rational := { numerator : I64, denominator : I64 }.{
    times : Rational, Rational -> Rational
    times = |r1, r2| {
        numerator = r1.numerator * r2.numerator
        denominator = r1.denominator * r2.denominator
        { numerator, denominator }
    }

    is_integer : Rational -> Bool
    is_integer = |r| r.denominator == 1

    is_eq : _
}
```

The syntax is `<TypeName> := <type>.{ <functions> }`, or just `<TypeName> := <type>` if there are no associated functions. In this example, `Rational` values are defined as records of type `{ numerator : I64, denominator : I64 }`, and the type has three associated functions: `times` (operator `*`), `is_integer`, and `is_eq` (operator `==`). We implemented `times` and `is_integer` manually, but for `is_eq`, we asked Roc to generate the default implementation (that's what `is_eq : _` does): the default `is_eq` implementation just checks that the two given `Rational` values have identical underlying records.

> Note: This example has a few flaws that you can try to fix: 1/2, 2/4, and -1/-2 are all equal, and 4/2 is an integer, but the `Rational` type currently gets this wrong.

We can now use the `Rational` type normally, for example:

<!-- roc-tutorial: {"id":"rational-multiplication","mode":"fragment"} -->
```roc
r1 : Rational
r1 = { numerator: 1, denominator: 2}

r2 : Rational
r2 = { numerator: 4, denominator: 5}

product = r1 * r2 # calls r1.times(r2), equivalent to Rational.times(r1, r2)
```

The record fields are accessible, so you can write `r1.numerator` or `r1.denominator` to get their values.

Lastly, while type aliases cannot be recursive, nominal types can, for example:

<!-- roc-tutorial: {"id":"recursive-tree","mode":"fragment"} -->
```roc
Tree := { children : List(Tree) }
```

### Opaque types {#opaque-types}

Users of the `Rational` type have full access to its underlying record, so nothing prevents them from creating a `Rational` value with a `denominator` equal to zero:

<!-- roc-tutorial: {"id":"rational-zero-denominator","mode":"fragment"} -->
```roc
r : Rational
r = { numerator: 1, denominator: 0 }
```

That's bad because a rational with a denominator equal to zero is mathematically undefined. To prevent this, you can make the `Rational` type *opaque* by replacing `:=` with `::` in the type definition and providing at least one function to create `Rational` values (often named `create` or `from_*`):

<!-- roc-tutorial: {"id":"opaque-rational","mode":"fragment"} -->
```roc
Rational :: { numerator : I64, denominator : I64 }.{
    create : I64, I64 -> Try(Rational, [DenominatorWasZero])
    create = |numerator, denominator| {
        if denominator == 0 {
            Err(DenominatorWasZero)
        } else {
            Ok({ numerator, denominator })
        }
    }
    ... # the rest is the same as before: define times, is_integer, and is_eq
}
```

Opaque types offer a few benefits:

- Outside its defining scope, the only way an opaque type like `Rational` can be created is by calling one of its associated functions, such as `create`, so unless one of these functions has a bug, you can be certain that all `Rational` values you ever run into have a non-zero denominator. This is called an *invariant*.
- The check (non-zero denominator) only needs to be done once. For example, you could create an opaque `NonEmptyList` type from a `List` after you've checked it. Now functions that you pass this `NonEmptyList` to do not need to handle the empty list case.
- If a type is opaque you can modify its internal structure and be certain that no dependencies need to be updated.

> Note: Since the `Rational` type is now opaque, the `numerator` and `denominator` fields are no longer visible outside of the scope where the type is defined. If you want to expose them, you must add at least one function that returns them (e.g., a `to_record` function that returns `{ numerator, denominator }` is a common solution, but you can also define one function per field if you prefer).

A nominal type (whether opaque or not) can be based on any type, it doesn't have to be a record. For example, here's an opaque type based on a `Str`:

<!-- roc-tutorial: {"id":"opaque-username","mode":"fragment"} -->
```roc
Username :: Str.{
    from_str : Str -> Username
    from_str = |str| Username.(str)

    to_str : Username -> Str
    to_str = |Username.(str)| str
}

Username.from_str("Sam").to_str() # "Sam"
```

The `from_str` function turns a string into a `Username` by calling `Username.(str)` on that string. The `to_str` function turns a `Username` back into a string by pattern matching `Username.(str)` to unwrap the string from the `Username` opaque type.

Now the `Username` opaque type can be used anywhere in type annotations. However, the only place where the `Username.(...)` syntax can be used to wrap or unwrap `Username` values is in the same scope where `Username` itself was defined; trying to use it outside that scope will give an error.

That's it! You can now create types to your heart's content. But don't put everything in one big file: it's usually preferable to structure your code into separate modules. Let's see how.

## Type modules {#modules}

The `Rational` type we defined earlier would typically live in its own file, called a *type module*. It must have the same name as the type, with the `.roc` extension: `Rational.roc`. You can then import this type from any other `.roc` file very simply:

<!-- roc-tutorial: {"id":"import-type-module","mode":"fragment"} -->
```roc
import Rational

is_whole = Rational.is_integer({ numerator: 2, denominator: 3 })
```

Roc finds the `Rational.roc` file and makes the `Rational` type available inside the current module, including all of its associated functions. However, if the `Rational.roc` module contains other types or defs, they are only visible inside the `Rational.roc` module.

You can also expose anything defined inside the `Rational` type, to avoid having to prefix everything with the type name. For example:

<!-- roc-tutorial: {"id":"import-type-module-exposing","mode":"fragment"} -->
```roc
import Rational exposing [is_integer]

is_whole = is_integer({ numerator: 2, denominator: 3 })
```

The `Rational.roc` type module may also contain any number of defs, functions, and types, but only the `Rational` type and its contents will be available outside of the module. This is useful when you want to hide implementation details. For example, the following `Rational.roc` type module defines and uses a `simplify_fraction` function which converts a fraction like 8/6 into 4/3, but this function is _not_ visible to any code outside of this type module:

<!-- roc-tutorial: {"id":"typical-type-module","mode":"fragment"} -->
```roc
Rational :: { numerator : I64, denominator : I64 }.{
	create : I64, I64 -> Try(Rational, [DenominatorWasZero])
	create = |numerator, denominator| {
		if denominator == 0 {
			Err(DenominatorWasZero)
		} else {
			Ok(simplify_fraction({ numerator, denominator }))
		}
	}
	... # times, is_integer, to_record, is_eq
}

simplify_fraction : Rational -> Rational
simplify_fraction = |r| { ... }
```

> Note: Since the `simplify_fraction` is in the scope where the `Rational` type is defined, it can directly access the `numerator` and `denominator` fields without having to convert the `Rational` to a record.

Great, you now know how to build a type module!

Now let's see how you can package multiple type modules and share them across your projects.

## How to make and import packages {#packages}

A package in Roc is a collection of modules that can be shared between projects. It contains a special _package module_ (usually named `main.roc`) containing a header that lists which type modules the package exposes, along with the package's own dependencies (if any). For example, the following package module exposes the `Rational` and `Complex` type modules (defined in `Rational.roc` and `Complex.roc` respectively), and it declares that the package itself depends on the `unicode` package, which is available at the given URL:

<!-- roc-tutorial: {"id":"package","mode":"fragment"} -->
```roc
package [
    Rational,
    Complex,
] {
    unicode: "https://github.com/roc-lang/unicode/releases/download/4.4.0/9qGDBYdjWTJFMhauxdUMpWHDQuzRd4E4E2dtBDHNffnS.tar.zst",
}
```

> Note: You can find `unicode` and many other Roc packages on [Roc Awesome](https://lukewilliamboswell.github.io/roc-awesome/).

Notice that the `unicode` package URL contains the package's version (4.4.0 in this example), as well as a hash of the package itself. Whenever our package is used, the compiler will automatically download the `unicode` package (unless it's already cached), and for your security it will ensure that the hash in the URL matches the hash of the downloaded package.

To distribute this package, run the following command in your terminal, in the same directory as `main.roc`:

```bash
roc bundle main.roc
```

This will bundle all the type modules for the types listed in `main.roc` into a new file named `<hash>.tar.zst` (where `<hash>` is the package's hash, such as `3mkSijmaYYGXbT6EvDAXyV4Y9YzYncztbWNDfRSr3z3e`). You can then distribute this package (e.g., by creating a GitHub release).

To use this package in another Roc project, your app's main `.roc` file, which is called the _app module_, must start with a header such as this one:

<!-- roc-tutorial: {"id":"app-module","mode":"fragment"} -->
```roc
app [] {
	my_math: "https://<path to your package>/3mkSijmaYYGXbT6EvDAXyV4Y9YzYncztbWNDfRSr3z3e.tar.zst",
}

import my_math.Rational

main! = |args| {
    ...
}
```

The identifier `my_math` can be any identifier you want: it only serves to reference this package inside your project whenever you want to import one of its type modules. For example, you can now import the `Rational` type using `import my_math.Rational` in any of your project's modules.

If your project requires other packages, simply add them to the app header. For example, let's import the `Grapheme` type from the `unicode` package:

<!-- roc-tutorial: {"id":"many-packages","mode":"fragment"} -->
```roc
app [] {
	my_math: "https://<path to your package>/3mkSijmaYYGXbT6EvDAXyV4Y9YzYncztbWNDfRSr3z3e.tar.zst",
    unicode: "https://github.com/roc-lang/unicode/releases/download/4.4.0/9qGDBYdjWTJFMhauxdUMpWHDQuzRd4E4E2dtBDHNffnS.tar.zst",
}

import my_math.Rational
import unicode.Grapheme

main! = |args| {
    ...
}
```

> Note: You might wonder why the app header isn't in a separate configuration file, such as `roc.toml` or `roc.ini`, like in most other languages: making it part of the app module makes it easy to write and deploy single-file apps easily, even if they have package dependencies.

## Importing files {#importing-files}

The `import` keyword can also be used to import a file's contents as a `Str`. Try saving a text file as `foo.txt` next to your Roc file, then write:

<!-- roc-tutorial: {"id":"import-text-file","mode":"fragment"} -->
```roc
import "foo.txt" as my_foo : Str
```

The contents are embedded at compile time: it's as if you had written `my_foo = "..."` with the content of the file. This means that the file isn't needed when the program runs.

> Note: Use `List(U8)` instead of `Str` to import binary data.

So far, our programs have only performed computations and printed strings. That's good, but what if you want to do more things, like read a file at runtime or access the network? For this, we must discuss _side effects_ and _platforms_.

## Side effects {#side-effects}

A side effect is anything a function does other than computing its return value from its arguments. Common examples include:

- Reading or writing files
- Printing to the terminal
- Sending or receiving network requests
- Reading the current time
- Generating random numbers
- Reading or changing any state that lives outside the function

A function without side effects always returns the same answer when given the same arguments: it is called a _pure function_. That's not true of a function that reads the current time or a random number, and it's not true of a function whose return value depends on the contents of a file (which could change between calls). In Roc, such functions are called _effectful_, and their name should end with an exclamation mark `!` (you will get a warning otherwise). A pure function can never call an effectful function, but an effectful function may call both pure and effectful functions.

> Note: There's a common pattern in functional programming where you organize your code so that most functions are pure—that's your _functional core_—and the effectful functions are just a thin outer layer—called the _imperative shell_. This requires a bit of care when designing your app, but it greatly simplifies reasoning about your code, testing, reproducing, reusing components, or swapping out effect systems, and it makes many performance optimizations possible.

So far, we have encountered just two effectful functions: `echo!` and `main!`:
- `echo!` prints to the screen—this is a side-effect.
- `main!` is the entry point of your program (although not always, as we will see shortly). It's effectful because it usually calls effectful functions—the program wouldn't be very useful if it had no side effect at all.

Type annotations for effectful functions use `=>` instead of `->`. For example, the type annotation for the `echo!` function is:

<!-- roc-tutorial: {"id":"effectful-type-annotation-echo","mode":"fragment"} -->
```roc
echo! : Str => {}
```

This function takes a `Str`, prints it, and returns an empty record.

> Note: When a function returns an empty record, you don't need to assign the result to any name: we're only calling the function for its effects, not for its return value.

What about the `main!` function? Well, it looks like this:

<!-- roc-tutorial: {"id":"effectful-type-annotation","mode":"fragment"} -->
```roc
main! : List(Str) => Try(_, [Exit(I8)])
```

- The thick arrow `=>` indicates that it's effectful. This is confirmed by the `!` in the name.
- It takes a `List(Str)` as input. Upon startup, Roc passes the command line arguments to `main!` via this list. For example, if you run `roc main.roc hello world`, then Roc passes the list `["hello", "world"]` to `main!`.
- The function returns a `Try`: if everything goes well, `main!` should return an `Ok` tag containing any payload; if it encounters an error, it should return an `Err` tag containing an `Exit` tag, itself containing a signed 8-bit integer. When the program exits, Roc returns this integer to the operating system.

> Note: If the `main!` function returns an `Err` with a different payload, Roc will print it and exit with error code 1.

You might be wondering what effectful functions are available? Well, this depends on the platform.

## Platforms {#platforms}

Roc is unique in the way it cleanly separates the program's logic from its side-effects. Every Roc program has two parts:

- The app: this is the Roc code you write or import. It contains all of your app's logic.
- The platform: this is where side-effects are actually implemented. It also handles memory management, the interaction with the operating system, and other low-level tasks. It is typically implemented in a systems language such as Rust, C, C++, Zig, or Go.

So far, we have been using the default platform, called the _echo platform_: as its name suggests, it only implements the `echo!` function. It also specifies the entry point of the program as the `main!` function (as we saw in the previous section).

The echo platform is mostly useful for code examples and small scripts. In most cases, you will want to use another platform, such as one of the open source platforms built by the Roc team and the community, or a custom platform of your own.

For example, if you want to build a command-line program, you will probably want to use the `basic-cli` platform. For this, you must specify the platform's URL in the app header:

<!-- roc-tutorial: {"id":"app-header-basic-cli","mode":"fragment"} -->
```roc
app [main!] {
	cli: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
}
```

- Just like package URLs, the platform URL contains the version and the hash that Roc verifies.
- The `platform` keyword tells Roc that this is a platform, not a package.
- The identifier `cli` lets you refer to the platform to import its types (just like a package identifier). You can choose any other identifier if you want (e.g., `pf` is quite common).
- The list just after the `app` keyword specifies the things provided by the app to the platform. In this case, it's the `main!` function. Other platforms may require other things, such as multiple entry points (e.g., `init!`, `respond!`, and `shutdown!` for the `basic-webserver` platform).

The following Roc program uses the `basic-cli` platform to read a file and print its first line. The file name must be passed as the first command line argument:

<!-- roc-tutorial: {"id":"read-file-first-line","mode":"check"} -->
```roc
app [main!] {
	cli: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
}

import cli.Stdout
import cli.File
import cli.Path

main! = |args| {
	filename = args.first()?
	reader = File.open_reader!(Path.from_os_str(filename))?
	file_first_line_str = reader.read_line!()?
	Stdout.line!("First line in file:\n${file_first_line_str}")?
    Ok({})
}
```

Let's go through this code:

- The app header specifies that we want to use the `basic-cli` platform.
- We then import three types from the `cli` platform: `Stdout`, `File`, and `Path`.
- Next, we define the `main!` function. When the program is started, the platform does some preliminary setup, then it calls the `main!` function, passing it the command line arguments (just like the echo platform).
- We get the file name from the arguments. If `args.first()` returns an error, the [try operator](#syntax-sugar-error-handling2) `?` returns it directly (so the program prints the error and exits with code 1).
- Next, we create a `Path` value from the given filename, and we pass it to `File.open_reader!`: this is an effectful function implemented by the `basic-cli` platform. As its name suggests, it opens the file and returns a `Reader` that can be used to read the file. Again, if an error occurs, we just return it.
- Then we use the reader to read one line: `reader.read_line!` is another effectful function provided by the platform.
- Next, we print the line to the [standard output](https://en.wikipedia.org/wiki/Standard_streams#Standard_output_%28stdout%29) using the `Stdout.line!` function. This effectful function is similar to `echo!`, but it adds a line feed `\n` at the end. Note that its return type is `Try({}, [Interrupted, StdoutErr(IOErr)])` (not `{}`), because printing to the standard output may fail in OS-specific ways. In this example, any error is just returned directly. Alternatively, we could write `_ = Stdout.line!(...)` to ignore the function's output, but this would also ignore errors, which is usually a bad idea.
- Finally, we return `Ok({})` to indicate a successful run.

> Note: The `basic-cli` platform requires a slightly different `main!` function than the echo platform. Its type annotation is: `List(OsStr) => Try({}, [Exit(I32), Interrupted])`. Operating systems do not guarantee that command-line arguments (or file paths) are valid Unicode, which is why the platform uses `OsStr`, to support non-Unicode cases. The echo platform is meant for simple cases, it doesn't try to handle edge cases: in particular, it replaces any non-Unicode characters in the arguments with �.

Platforms have several benefits:

- They cleanly separate effects from the main application logic, in the spirit of the functional core, imperative-shell software architecture pattern mentioned earlier.
- They allow the platform developer to provide a coherent experience for the app developer, tailored for a particular use case, such as developing a CLI app, a web server app (e.g., using the `basic-webserver` platform), a 2D game (e.g., using `roc-ray`), a native app (e.g., `roc-native-windows`, `roc-native-macos`, or `roc-native-android`), and more!
- Performance and memory management can be optimized for the given use case. For example, a web server platform can use a [memory arena](https://en.wikipedia.org/wiki/Region-based_memory_management) for all the values allocated when handling a given request, and the whole arena can be released after processing the request, without having to worry about individual deallocations.

> Note: A Roc app always has exactly one platform. See [this FAQ](https://www.roc-lang.org/faq#multiple-platforms) for more details on this design choice. If you want to learn how to build your own platform, check out the [langref](https://www.roc-lang.org/docs/stable/langref/platforms/) and these platform templates for [Rust](https://github.com/lukewilliamboswell/roc-platform-template-rust), [Zig](https://github.com/lukewilliamboswell/roc-platform-template-zig), and [Go](https://github.com/lukewilliamboswell/roc-platform-template-go).

Before we finish this tutorial, let's learn about crashing, debugging, and finally testing.

## Crashing and debugging {#crashing}

<span id="crash-statements"></span>

Ideally, Roc programs would never crash. However, there are some situations where they may. For example:

1.  When doing normal integer arithmetic (e.g. `x + y`) that [overflows](https://en.wikipedia.org/wiki/Integer_overflow).
2.  When the system runs out of memory.
3.  When a variable-length collection (like a `List` or `Str`) gets too long to be representable in the operating system's address space. (A 64-bit operating system's address space can represent several [exabytes](https://en.wikipedia.org/wiki/Byte#Multiple-byte_units) of data, so this case should not come up often.)

Crashes in Roc are not like [try/catch exceptions](https://en.wikipedia.org/wiki/Exception_handling) found in some other programming languages. There is no way to "catch" a crash. It immediately ends the program, and what happens next is defined by the [platform](/docs/stable/langref/platforms/). For example, a command-line interface platform might exit with a nonzero [exit code](https://en.wikipedia.org/wiki/Exit_status), whereas a web server platform might have the current request respond with a [HTTP 500 error](https://en.wikipedia.org/wiki/List_of_HTTP_status_codes#500).

### Debugging with `dbg` {#dbg}

<span id="dbg-statements"></span>

[Print debugging](https://en.wikipedia.org/wiki/Debugging#Techniques) is the most common debugging technique in the history of programming, and Roc has a `dbg` keyword to facilitate it. Here's an example of how to use `dbg`:

<!-- roc-tutorial: {"id":"debug","mode":"fragment"} -->
```roc
pluralize = |singular, plural, count| {
    dbg count

    if count == 1 {
        singular
    } else {
        plural
    }
}

pluralize("bird", "birds", 2) # "birds"
```

`dbg` works inside pure functions too. Its output may appear during compile-time evaluation or at runtime. Use it to investigate your program; use platform functions like `echo!` for output that's part of the application's behavior.

### Crashing for TODOs {#crashing-for-todos}

Another use for `crash` is as a TODO marker when you're in the middle of building something:

<!-- roc-tutorial: {"id":"crash-placeholder","mode":"fragment"} -->
```roc
calculate_score = |x, y| {
    if x > y {
        x * 2
    } else {
        crash "TODO handle the x <= y case"
    }
}

calculate_score(2, 1) # 4
```

This lets you do things like write tests for the non-`crash` branch, and then come back and finish the other branch later.

### Crashing for error handling {#crashing-for-error-handling}

`crash` is not for error handling.

The reason Roc has a `crash` keyword is for scenarios where it's expected that no error will ever happen (like in unreachable branches), or where graceful error handling is infeasible (like running out of memory).

Errors that are recoverable should be represented using normal Roc types (like [Try](/docs/stable/Try/)) and then handled without crashing. For example, by having the application report that something went wrong, and then continue running from there.

### Testing {#testing}

<span id="expect-statements"></span><span id="inline-expects"></span><span id="expect"></span>

`expect` is Roc's lightweight testing keyword. You can put a boolean expression after it, and if that expression
evaluates to `True`, the test will pass, and if it evaluates to `False`, the test will fail. When you run `roc test`,
it runs all the top-level `expect`s in your files, as well as all the files they `import`, unless they belong to downloaded packages (more on importing modules shortly).

For example, put `expect 1 + 1 == 2` in a file named `main.roc` and run `roc test main.roc`. A file run with `roc test` does not need a `main!` function.

If you put an `expect` statement *inside* a function instead of at the top-level, then when you run the program with `roc` or `roc test`, whenever it encounters this `expect` statement (possibly multiple times), a warning will be displayed if the condition is `False`. However, this will not interrupt execution. Once the program exits, an error code will be returned if any `expect` failed. This feature is only meant for development, not for production, and in fact `expect` statements are stripped out during production builds (with `roc build`), or when running `roc` or `roc test` with `--opt=speed`.

## Other useful commands {#useful-commands}

`roc fmt` formats your source code according to standard Roc style. By design, `roc fmt` has no configuration options at all.

You can format a single file, for example `roc fmt main.roc`, or all of the `.roc` files inside a directory (recursively), for example `roc fmt my_package`.

`roc check` checks the code without running the application.

`roc build` creates an executable that you can run without Roc:

```sh
roc build main.roc
./main
```

On Windows, run `.\main.exe` instead.

## Additional resources {#additional-resources}

You've completed the tutorial, well done!

For more, check out:

- [Roc's standard library and language documentation](/docs/stable/)
- [Examples](/examples/), including [dictionaries](/examples/BasicDict/README.html) (key-value pairs) and [sets](/examples/Sets/README.html) (unique values)
- [Language reference](/docs/stable/langref/)
- [The source code for all builtin functions](https://github.com/roc-lang/roc/blob/main/src/build/roc/Builtin.roc)
- [A single file demonstrating Roc syntax](/examples/AllSyntax/README.html)
- [The Exercism.org Roc track](https://exercism.org/tracks/roc/)

For more advanced topics, see the language reference sections on [iterators](/docs/stable/langref/iterators/), [record builders](/docs/stable/langref/records/), [static dispatch](/docs/stable/langref/static-dispatch/), and [compile-time evaluation](/docs/stable/langref/compile-time/).
