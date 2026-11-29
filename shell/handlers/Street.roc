import pf.Text
import pf.Value

## What delivery_accept and delivery_address_q read in a street line: its
## house number, and the street without it. Each function answers as the
## regular expression its comment quotes, read as code points (`\d` and
## `[a-z]` ASCII, `\s` JavaScript's white space).
Street := [].{
    is_digit : U32 -> Bool
    is_digit = |c| c >= '0' and c <= '9'

    is_letter : U32 -> Bool
    is_letter = |c| (c >= 'a' and c <= 'z') or (c >= 'A' and c <= 'Z')

    is_word : U32 -> Bool
    is_word = |c| Street.is_digit(c) or Street.is_letter(c) or c == '_'

    ## The run of `keep` from `i`.
    run : List(U32), U64, (U32 -> Bool) -> U64
    run = |cps, i, keep|
        match List.get(cps, i) {
            Ok(c) if keep(c) => Street.run(cps, i + 1, keep)
            _ => i
        }

    ## Where /^\d{1,5}[a-z]?/i then a space can start at `i`: the index of that
    ## space, or Err.
    numbered : List(U32), U64 -> Try(U64, [NoNumber])
    numbered = |cps, i| {
        end = Street.run(cps, i, Street.is_digit)
        n = end - i
        if n < 1 or n > 5 {
            Err(NoNumber)
        } else {
            match List.get(cps, end) {
                Ok(c) if Text.is_space(c) => Ok(end)
                Ok(c) if Street.is_letter(c) =>
                    match List.get(cps, end + 1) {
                        Ok(d) if Text.is_space(d) => Ok(end + 1)
                        _ => Err(NoNumber)
                    }
                _ => Err(NoNumber)
            }
        }
    }

    ## /^\d{1,5}[a-z]?$/i, HOUSE_NUMBER.
    is_house_number : Str -> Bool
    is_house_number = |s| {
        cps = Text.code_points(s)
        end = Street.run(cps, 0, Street.is_digit)
        len = List.len(cps)
        end >= 1 and end <= 5 and (len == end or (len == end + 1 and List.get(cps, end).map_ok(Street.is_letter).ok_or(Bool.False)))
    }

    ## Whether the tail from `i` to the end is a separator, `,\s*` or `\s+`,
    ## then a tail that `tail` accepts.
    separated : List(U32), U64, (List(U32) -> Bool) -> Bool
    separated = |cps, i, tail|
        match List.get(cps, i) {
            Ok(',') => tail(List.drop_first(cps, Street.run(cps, i + 1, Text.is_space)))
            Ok(c) if Text.is_space(c) => tail(List.drop_first(cps, Street.run(cps, i, Text.is_space)))
            _ => Bool.False
        }

    ## `\d{1,5}[...]*$`: a digit, then only what `more` keeps.
    numeral_tail : (U32 -> Bool) -> (List(U32) -> Bool)
    numeral_tail = |more| |t| match List.first(t) {
        Ok(c) if Street.is_digit(c) => List.all(t, more)
        _ => Bool.False
    }

    ## The first index from which `separated(cps, i, tail)` holds.
    first_separated : List(U32), U64, (List(U32) -> Bool) -> Try(U64, [NotFound])
    first_separated = |cps, i, tail|
        if i >= List.len(cps) { Err(NotFound) } else if Street.separated(cps, i, tail) { Ok(i) } else { Street.first_separated(cps, i + 1, tail) }

    ## /\bs\/n\b/i
    has_sn : List(U32) -> Bool
    has_sn = |cps| List.fold_with_index(cps, Bool.False, |found, c, i| found or (
        (c == 's' or c == 'S')
        and List.get(cps, i + 1) == Ok('/')
        and (List.get(cps, i + 2) == Ok('n') or List.get(cps, i + 2) == Ok('N'))
        and (i == 0 or !Street.is_word(List.get(cps, i - 1).ok_or(' ')))
        and !Street.is_word(List.get(cps, i + 3).ok_or(' '))
    ))

    ## hasHouseNumber: s/n anywhere, a number before the street, or after it.
    has_house_number : Try(Value, [Missing]) -> Bool
    has_house_number = |street| {
        s = match street {
            Ok(Null) | Err(Missing) => ""
            _ => Value.text(street, "trim")
        }
        cps = Text.code_points(Text.trim(s))
        if cps == [] {
            Bool.False
        } else {
            leading = match Street.numbered(cps, 0) {
                Ok(space) => List.any(List.drop_first(cps, space), |c| !Text.is_space(c))
                Err(NoNumber) => Bool.False
            }
            trailing = |t| Street.numeral_tail(|c| Street.is_digit(c) or Street.is_letter(c) or c == '/' or c == '-')(t)
            Street.has_sn(cps) or leading or Street.first_separated(cps, 0, trailing).is_ok()
        }
    }

    ## baseStreet: lowercased, spaces collapsed, without a leading or trailing
    ## house number or a trailing comma.
    base : Try(Value, [Missing]) -> Str
    base = |value| {
        lowered = Text.code_points(Text.lower(Text.trim(Value.string_or_empty(value))))
        collapsed = lowered.fold({ out: [], space: Bool.False }, |acc, c|
            if Text.is_space(c) { if acc.space acc else { out: acc.out.append(' '), space: Bool.True } } else { out: acc.out.append(c), space: Bool.False }).out
        # /^\d{1,5}[a-z]?\s+/i
        unnumbered = match Street.numbered(collapsed, 0) {
            Ok(space) => List.drop_first(collapsed, Street.run(collapsed, space, Text.is_space))
            Err(NoNumber) => collapsed
        }
        # /(?:,\s*|\s+)(?:s\/n|\d{1,5}[a-z0-9/-]*)$/i
        tail = |t| t == ['s', '/', 'n'] or t == ['s', '/', 'N'] or t == ['S', '/', 'n'] or t == ['S', '/', 'N'] or Street.numeral_tail(|c| Street.is_digit(c) or Street.is_letter(c) or c == '/' or c == '-')(t)
        untailed = match Street.first_separated(unnumbered, 0, tail) {
            Ok(i) => List.take_first(unnumbered, i)
            Err(NotFound) => unnumbered
        }
        # /,\s*$/
        uncommaed = match Street.first_separated(untailed, 0, |t| List.all(t, Text.is_space)) {
            Ok(i) if List.get(untailed, i) == Ok(',') => List.take_first(untailed, i)
            _ => untailed
        }
        Text.trim(Text.from_code_points(uncommaed))
    }

    ## sameStreet: the same base, or one a prefix of the other once both are
    ## at least 4 UTF-16 units long.
    same : Try(Value, [Missing]), Try(Value, [Missing]) -> Bool
    same = |a, b| {
        ba = Street.base(a)
        bb = Street.base(b)
        if ba == "" or bb == "" {
            Bool.False
        } else {
            ba == bb or (Text.units(ba).min(Text.units(bb)) >= 4 and (Str.starts_with(ba, bb) or Str.starts_with(bb, ba)))
        }
    }

    ## tokens: folded, lowercased, split on runs of white space, commas and
    ## periods.
    tokens : Str -> List(Str)
    tokens = |s| {
        cps = Text.code_points(Text.lower(Text.fold(s)))
        split = cps.fold({ words: [], word: [] }, |acc, c|
            if Text.is_space(c) or c == ',' or c == '.' { { words: acc.words.append(acc.word), word: [] } } else { { words: acc.words, word: acc.word.append(c) } })
        split.words.append(split.word).keep_if(|w| w != []).map(Text.from_code_points)
    }
}
