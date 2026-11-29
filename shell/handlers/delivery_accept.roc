app [handle] { pf: platform "./platform/main.roc" }

import pf.Pronto
import pf.Text
import pf.Value
import Street

## delivery_accept — the reader applies one offer, and only what it names moves.
##
## A search suggestion places the pin, fills the postal fields it knows, and
## completes the search box minimally to the first structured component plus any
## prefix needed to disambiguate it from the other suggestions (including any
## house number the reader typed); the pin's offer fills the postal fields; the
## postal fields' offer moves the pin. The recipient, unit line and instructions
## are the reader's own words. Each application is kept as a delivery_choice
## row, a0 the oldest, which the order carries as provenance.

## A field as JavaScript holds it: Err(Missing) is `undefined`.
Slot : Try(Value, [Missing])

## An object being built, with its `undefined` fields still in it.
Obj : List({ key : Str, value : Slot })

kept_ids : List(Str)
kept_ids = ["a0", "a1", "a2", "a3", "a4", "a5", "a6", "a7"]

number_first : List(Str)
number_first = ["US", "CA", "GB", "IE", "AU", "NZ", "FR", "IN", "SG", "IL"]

street_comma_number : List(Str)
street_comma_number = ["BR", "PT", "ES", "IT", "AR", "CL", "CO", "UY", "PY", "MX"]

accept : Value -> Value
accept = |input| {
    event = Value.field(input, "event").ok_or(Null)
    if !Value.same(Value.dot(event, "type"), Ok(Text("click"))) {
        answer([])
    } else {
        id = Value.dot(event, "id")
        rows = Value.dot(Value.field(input, "context").ok_or(Null), "rows").ok_or(Null)
        list = |key| match Value.dot(rows, key) {
            Ok(Many(items)) => items
            Ok(Null) | Err(Missing) => []
            _ => crash "${key} is not iterable"
        }
        suggestions = list("place_suggestion")
        offer_found = List.find_first(suggestions, |s| Value.same(Value.dot(s, "id"), id))
        draft_found = List.first(list("delivery_draft"))
        match (offer_found, draft_found) {
            (Ok(offer), Ok(draft)) if Value.truthy(offer) and Value.truthy(draft) => applied(offer, draft, id, suggestions, list("delivery_choice"))
            _ => answer([])
        }
    }
}

applied : Value, Value, Slot, List(Value), List(Value) -> Value
applied = |offer, draft, id, suggestions, choices_held| {
    at = |key| Value.dot(offer, key)
    from_search = Str.starts_with(Value.text(id, "startsWith"), "s")
    country = [at("country"), Value.dot(draft, "country")].keep_oks(|v| v).find_first(Value.truthy).ok_or(Text(""))
    num = if from_search typed_number(Value.dot(draft, "text"), at("line1"), country) else ""
    line1 = if num != "" Ok(Text(format_line1(Value.text(at("line1"), "slice"), num, country))) else at("line1")
    completed = if from_search completed_text(offer, line1, suggestions) else ""
    # The postal fields just changed, so the question about the old ones is
    # withdrawn: its answer would be offered against fields it no longer describes.
    # Changing from one street to another also clears an apartment from the old street.
    new_street =
        if !Value.same(Value.dot(draft, "line1"), Ok(Text(""))) and !Value.same(line1, Ok(Text(""))) and !Street.same(Value.dot(draft, "line1"), line1) and !Value.same(Value.dot(draft, "line2"), Ok(Text(""))) {
            stale = if Value.contains(draft, "line2_stale") [{ key: "line2_stale", value: Ok(Text("true")) }, { key: "line2_ghost", value: Value.dot(draft, "line2") }] else []
            [{ key: "line2", value: Ok(Text("")) }].concat(stale)
        } else {
            []
        }
    fresh_pin = if Value.contains(draft, "pin_stale") [{ key: "pin_stale", value: Ok(Text("false")) }] else []
    fresh_search = if from_search and Value.contains(draft, "search_stale") [{ key: "search_stale", value: Ok(Text("")) }] else []
    pin = pin_at(offer)
    row =
        if Value.same(id, Ok(Text("address"))) {
            spread(pin, fresh_pin)
        } else {
            text = if completed != "" [{ key: "text", value: Ok(Text(completed)) }] else []
            moved = if Value.same(id, Ok(Text("pin"))) [] else spread(pin, fresh_pin)
            [postal(offer, line1), new_street, fresh_search, text, [{ key: "address_q", value: Ok(Text("")) }], moved].fold([], spread)
        }
    # Stable by construction: each id's choices in the order they came.
    kept = kept_ids.join_map(|k| choices_held.keep_if(|c| Value.same(Value.dot(c, "id"), Ok(Text(k)))))
        .map(|c| [{ key: "source", value: Value.dot(c, "source") }, { key: "label", value: Value.dot(c, "label") }])
    source = if Value.same(id, Ok(Text("pin"))) "pin" else "search"
    all_choices = kept.append([{ key: "source", value: Ok(Text(source)) }, { key: "label", value: Ok(Text(Text.slice(Value.text(at("label"), "slice"), 300))) }])
    choices = List.drop_first(all_choices, List.len(all_choices) - List.len(all_choices).min(List.len(kept_ids)))
    # A search list stays, out of sight until the search has focus again, so
    # the search button on the same words shows it back; an applied reconciling
    # offer goes.
    cleared = if from_search [] else [fields([{ key: "op", value: Ok(Text("delete")) }, { key: "entity", value: Ok(Text("place_suggestion")) }, { key: "id", value: id }])]
    patch = fields([
        { key: "op", value: Ok(Text("patch")) },
        { key: "entity", value: Ok(Text("delivery_draft")) },
        { key: "id", value: Ok(Text("draft")) },
        { key: "row", value: Ok(fields(spread(row, [{ key: "step", value: Ok(Text("details")) }]))) },
    ])
    puts = List.map2(choices, kept_ids, |c, k|
        fields([{ key: "op", value: Ok(Text("put")) }, { key: "entity", value: Ok(Text("delivery_choice")) }, { key: "id", value: Ok(Text(k)) }, { key: "row", value: Ok(fields(c)) }]))
    answer([patch].concat(puts).concat(cleared))
}

is_one_of : Value, List(Str) -> Bool
is_one_of = |value, names| match value {
    Text(t) => List.contains(names, t)
    _ => Bool.False
}

## formatLine1, for a street and a number neither empty.
format_line1 : Str, Str, Value -> Str
format_line1 = |street, number, country| {
    joined =
        if is_one_of(country, number_first) {
            "${number} ${street}"
        } else if is_one_of(country, street_comma_number) {
            "${street}, ${number}"
        } else {
            "${street} ${number}"
        }
    Text.slice(joined, 200)
}

## typedNumber: the house number the reader typed beside the street's name,
## or failing that the last one the street does not itself hold.
typed_number : Slot, Slot, Value -> Str
typed_number = |words, street, country| {
    truthy = |v| match v { Ok(x) => Value.truthy(x), Err(Missing) => Bool.False }
    if !truthy(words) or !truthy(street) or Street.has_house_number(street) {
        ""
    } else {
        typed = Street.tokens(Value.text(words, "normalize"))
        name = Street.tokens(Value.text(street, "normalize"))
        first = is_one_of(country, number_first)
        beside =
            match (first, List.first(name), List.last(name)) {
                (Bool.True, Ok(n), _) =>
                    match List.find_first_index(typed, |t| t == n) {
                        Ok(i) if i > 0 => List.get(typed, i - 1)
                        _ => Err(OutOfBounds)
                    }
                (Bool.False, _, Ok(n)) =>
                    match List.find_last_index(typed, |t| t == n) {
                        Ok(i) => List.get(typed, i + 1)
                        _ => Err(OutOfBounds)
                    }
                _ => Err(OutOfBounds)
            }
        match beside {
            Ok(next) if Street.is_house_number(next) => Str.with_ascii_uppercased(next)
            _ if name == [] => ""
            _ =>
                match List.last(typed.keep_if(|t| Street.is_house_number(t) and !List.contains(name, t))) {
                    Ok(extra) => Str.with_ascii_uppercased(extra)
                    Err(_) => ""
                }
        }
    }
}

## partsOf: the address's components, trimmed and without a case-blind repeat.
parts_of : Value, Slot -> List(Str)
parts_of = |s, line1| {
    trimmed = |v| match v { Ok(Null) | Err(Missing) => "", _ => Text.trim(Value.text(v, "trim")) }
    label = match Value.dot(s, "label") { Ok(Null) | Err(Missing) => "", l => Value.text(l, "split") }
    named = [line1, Value.dot(s, "district"), Value.dot(s, "city"), Value.dot(s, "region"), Value.dot(s, "postal_code"), Value.dot(s, "country")].map(trimmed)
    segments = Str.split_on(label, ",").map(|seg| Text.trim(seg))
    pushed = named.concat(segments).fold({ seen: [], out: [] }, |acc, t| {
        k = Text.lower(t)
        if t != "" and !List.contains(acc.seen, k) { seen: acc.seen.append(k), out: acc.out.append(t) } else acc
    })
    pushed.out
}

## completedText: the offer's first component, and as many more as tell it
## from the other suggestions.
completed_text : Value, Slot, List(Value) -> Str
completed_text = |offer, line1, suggestions| {
    mine = parts_of(offer, match line1 { Ok(Null) | Err(Missing) => Value.dot(offer, "line1"), _ => line1 })
    if mine == [] {
        ""
    } else {
        offer_id = Value.dot(offer, "id")
        others = suggestions
            .keep_if(|s| Str.starts_with(Value.text(Value.dot(s, "id"), "startsWith"), "s") and !Value.same(Value.dot(s, "id"), offer_id))
            .map(|s| parts_of(s, Value.dot(s, "line1")))
        k = prefix_len(mine.map(Text.lower), others.map(|o| o.map(Text.lower)), 1)
        Text.slice(Str.join_with(List.take_first(mine, k), ", "), 2000)
    }
}

prefix_len : List(Str), List(List(Str)), U64 -> U64
prefix_len = |mine, others, k|
    if k < List.len(mine) and List.any(others, |o| List.len(o) >= k and List.take_first(o, k) == List.take_first(mine, k)) {
        prefix_len(mine, others, k + 1)
    } else {
        k
    }

pin_at : Value -> Obj
pin_at = |s| {
    lat = Value.dot(s, "latitude")
    lng = Value.dot(s, "longitude")
    [
        { key: "pin_latitude", value: lat },
        { key: "pin_longitude", value: lng },
        { key: "pin_source", value: Ok(Text("search")) },
        { key: "pin_q", value: Ok(Text("${Value.string_of(lat)},${Value.string_of(lng)}")) },
    ]
}

## postal: what the offer states of the postal fields, and its district
## named or not, since the bairro is the street's.
postal : Value, Slot -> Obj
postal = |offer, line1| {
    stated = [{ key: "line1", value: line1 }].concat(["city", "region", "postal_code", "country"].map(|f| { key: f, value: Value.dot(offer, f) }))
    stated.keep_if(|f| !Value.same(f.value, Ok(Text("")))).append({ key: "district", value: Value.dot(offer, "district") })
}

## `{ ...a, ...b }`: a field already there keeps its place.
spread : Obj, Obj -> Obj
spread = |a, b| b.fold(a, |obj, f|
    match List.find_first_index(obj, |g| g.key == f.key) {
        Ok(i) => List.set(obj, i, f).ok_or(obj)
        Err(_) => obj.append(f)
    })

answer : List(Value) -> Value
answer = |updates| Fields([{ key: "updates", value: Many(updates) }])

## An object as JSON writes it: an `undefined` field is no field.
fields : Obj -> Value
fields = |obj| Fields(obj.keep_oks(|f| f.value.map_ok(|v| { key: f.key, value: v })))

handle = Pronto.pure(accept)
