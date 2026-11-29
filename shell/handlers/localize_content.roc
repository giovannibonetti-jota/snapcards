app [handle] { pf: platform "./platform/main.roc" }

import pf.Pronto
import pf.Text
import pf.Value

## A field as JavaScript holds it: Err(Missing) is `undefined`.
Slot : Try(Value, [Missing])

## An object being built, with its `undefined` fields still in it: a later
## spread or comparison sees them, and the answer drops them as JSON does.
Obj : List({ key : Str, value : Slot })

localize : Value -> Value
localize = |input| {
    event = Value.field(input, "event").ok_or(Null)
    if Value.truthy(event) and !Value.same(Value.dot(event, "type"), Ok(Text("mutation"))) {
        answer([])
    } else {
        context = Value.field(input, "context").ok_or(Null)
        locale = match first_part(Text.lower(Value.js_string(or_empty(Value.dot(context, "locale"))))) {
            "" => crash "localize_content requires a locale"
            l => l
        }
        rows = Value.dot(context, "rows")
        row_field = |key| match rows { Ok(Null) | Err(Missing) => Err(Missing), Ok(r) => Value.field(r, key) }
        # Cards are as many as the app has, so a screen hands over only the cards it shows, and one
        # that shows none declares no labels for them.
        has_cards = row_field("localized_card").is_ok()
        tables = if has_cards ["card_set", "deck_translation", "localized_deck", "flashcard", "card_translation", "localized_card"] else ["card_set", "deck_translation", "localized_deck"]
        checked = tables.fold(Bool.True, |ok, table|
            match row_field(table) {
                Ok(Many(_)) => ok
                _ => crash "localize_content requires ${table}"
            })
        list = |key| match row_field(key) {
            Ok(Many(items)) => items
            Ok(Null) | Err(Missing) => []
            _ => crash "${key}.filter is not a function"
        }
        mine = |t| Value.same(Value.dot(t, "lang"), Ok(Text(locale)))
        # The deck in the reader's language, a cache whichever reader first read it filled.
        translations = map_of(list("deck_translation").keep_if(mine).map(|t| { key: Value.dot(t, "set_id"), value: t }))
        words = map_of(list("card_translation").keep_if(mine).map(|t| { key: Value.dot(t, "card_id"), value: Value.dot(t, "word").ok_or(Null) }))
        cards = list("flashcard").sort_with(|a, b| order(Value.dot(a, "id"), Value.dot(b, "id")))
        localized_cards = cards.map(|card| {
            front = match lookup(words, Value.dot(card, "id")) {
                Ok(Null) | Err(_) => Value.dot(card, "front")
                Ok(word) => Ok(word)
            }
            [
                { key: "id", value: Value.dot(card, "id") },
                { key: "set_id", value: Value.dot(card, "set_id") },
                { key: "front", value: front },
                { key: "original_front", value: Value.dot(card, "front") },
                { key: "emoji", value: Value.dot(card, "emoji") },
            ]
        })
        decks = list("card_set")
        localized_decks = decks.map(|deck| {
            translated = lookup(translations, Value.dot(deck, "id"))
            nullish_or = |v, fallback| match v { Ok(Null) | Err(Missing) => fallback, _ => v }
            name = match translated {
                Ok(t) => nullish_or(Value.dot(t, "name"), Value.dot(deck, "name"))
                Err(_) => Value.dot(deck, "name")
            }
            category = match translated {
                Ok(t) => Value.dot(t, "category")
                Err(_) => Value.dot(deck, "category")
            }
            [
                { key: "id", value: Value.dot(deck, "id") },
                { key: "name", value: name },
                { key: "original_name", value: Value.dot(deck, "name") },
                { key: "category", value: category },
                { key: "cover_emoji", value: Value.dot(deck, "cover_emoji") },
                { key: "count", value: Value.dot(deck, "count") },
                { key: "locale", value: Value.dot(deck, "locale") },
                { key: "region", value: Value.dot(deck, "region") },
                { key: "owner", value: nullish_or(Value.dot(deck, "owner"), Ok(Text(""))) },
                { key: "number", value: nullish_or(Value.dot(deck, "number"), Ok(Num("0"))) },
            ]
        })
        # A deck that lives on and was not handed over is another screen's: a held screen comes back
        # to its labels.
        handed = cards.map(|c| Value.dot(c, "set_id"))
        living = decks.map(|d| Value.dot(d, "id"))
        held_cards = list("localized_card").keep_if(|row| {
            set_id = Value.dot(row, "set_id")
            List.any(handed, |h| same_key(h, set_id)) or !List.any(living, |l| same_key(l, set_id))
        })
        updates = reconcile("localized_card", localized_cards, held_cards).concat(reconcile("localized_deck", localized_decks, list("localized_deck")))
        if checked answer(updates) else answer([])
    }
}

answer : List(Value) -> Value
answer = |updates| Fields([{ key: "updates", value: Many(updates) }])

## `String(x || "")`'s argument.
or_empty : Slot -> Value
or_empty = |v| match v { Ok(x) if Value.truthy(x) => x, _ => Text("") }

## `.replace(/_/g, "-").split("-")[0]`
first_part : Str -> Str
first_part = |s| Str.from_utf8_lossy(List.split_if(Str.to_utf8(s), |b| b == '_' or b == '-').first().ok_or([]))

## A Map's SameValueZero: what `===` says, NaN never reaching a cell.
same_key : Slot, Slot -> Bool
same_key = |a, b| Value.same(a, b)

## `new Map(pairs)`: a later pair for a key replaces its value where it stood.
map_of : List({ key : Slot, value : v }) -> List({ key : Slot, value : v })
map_of = |pairs| pairs.fold([], |m, p|
    match List.find_first_index(m, |e| same_key(e.key, p.key)) {
        Ok(i) => List.set(m, i, p).ok_or(m)
        Err(_) => m.append(p)
    })

lookup : List({ key : Slot, value : v }), Slot -> Try(v, [NotFound])
lookup = |m, key| List.find_first(m, |e| same_key(e.key, key)).map_ok(|e| e.value)

## `a < b ? -1 : a > b ? 1 : 0` for ids: strings in UTF-16 order, numbers by
## value; any other pair is unordered, as JavaScript compares it through NaN.
order : Slot, Slot -> [Before, Same, After]
order = |a, b|
    match (a, b) {
        (Ok(Text(x)), Ok(Text(y))) => Text.compare(x, y)
        (Ok(Num(x)), Ok(Num(y))) => {
            fx = F64.from_str(x).ok_or(0)
            fy = F64.from_str(y).ok_or(0)
            if fx < fy Before else if fx > fy After else Same
        }
        _ => Same
    }

## The puts and deletes that turn `held` rows into `desired` ones.
reconcile : Str, List(Obj), List(Value) -> List(Value)
reconcile = |entity, desired, held| {
    start = map_of(held.map(|row| { key: Value.dot(row, "id"), value: row }))
    walked = desired.fold({ existing: start, out: [] }, |acc, value| {
        id = field_of(value, "id")
        current = lookup(acc.existing, id)
        existing = acc.existing.drop_if(|e| same_key(e.key, id))
        unchanged = match current {
            Ok(row) if Value.truthy(row) => List.all(value, |f| Value.same(Value.field(row, f.key), f.value))
            _ => Bool.False
        }
        if unchanged {
            { existing, out: acc.out }
        } else {
            row = value.drop_if(|f| f.key == "id")
            { existing, out: acc.out.append(fields([{ key: "op", value: Ok(Text("put")) }, { key: "entity", value: Ok(Text(entity)) }, { key: "id", value: id }, { key: "row", value: Ok(fields(row)) }])) }
        }
    })
    walked.out.concat(walked.existing.map(|e| fields([{ key: "op", value: Ok(Text("delete")) }, { key: "entity", value: Ok(Text(entity)) }, { key: "id", value: e.key }])))
}

field_of : Obj, Str -> Slot
field_of = |obj, key| List.find_first(obj, |f| f.key == key).map_ok(|f| f.value).ok_or(Err(Missing))

## An object as JSON writes it: an `undefined` field is no field.
fields : Obj -> Value
fields = |obj| Fields(obj.keep_oks(|f| f.value.map_ok(|v| { key: f.key, value: v })))

handle = Pronto.pure(localize)
