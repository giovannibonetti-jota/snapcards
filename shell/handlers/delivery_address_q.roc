app [handle] { pf: platform "./platform/main.roc" }

import pf.Pronto
import pf.Text
import pf.Value
import Street

## delivery_address_q — the postal fields as one question, taken when a field
## is committed (its change), never while the reader types: Nominatim's policy
## forbids asking as-you-type. `params.field` is the field that changed, read
## from the event since the row may not hold it yet; `params.what` projects
## street-change staleness onto `line2`, `line2_stale`, and `line2_ghost`.
address_q : Value -> Value
address_q = |input| {
    context = Value.field(input, "context") |> or_null
    # `context.items[0] ?? {}`
    prev = match Value.dot(context, "items") {
        Ok(Many(items)) => match List.first(items) { Ok(Null) | Err(_) => Fields([]), Ok(v) => v }
        Ok(Null) | Err(Missing) => crash "Cannot read properties of undefined (reading '0')"
        Ok(_) => Fields([])
    }
    params = Value.field(input, "params") |> or_null
    event = Value.field(input, "event") |> or_null
    value = Value.field(event, "value")
    what = match params { Null => Err(Missing), _ => Value.field(params, "what") }
    earlier = |key| match Value.field(prev, key) {
        Ok(Null) | Err(Missing) => Text("")
        Ok(v) => v
    }
    if what == Ok(Text("order_id")) {
        if value.is_ok() Text(Value.string_of(value)) else earlier("order_id")
    } else if what == Ok(Text("line2_ghost_from_line2")) {
        v = Text.trim(Value.string_or_empty(value))
        if v != "" Text(v) else earlier("line2_ghost")
    } else if what == Ok(Text("line2")) or what == Ok(Text("line2_stale")) or what == Ok(Text("line2_ghost")) {
        prev_line1 = Text.trim(Value.string_or_empty(Value.field(prev, "line1")))
        next_line1 = Text.trim(Value.string_or_empty(value))
        prev_line2 = Text.trim(Value.string_or_empty(Value.field(prev, "line2")))
        changed = prev_line1 != "" and next_line1 != "" and !Street.same(Ok(Text(prev_line1)), Ok(Text(next_line1))) and prev_line2 != ""
        if what == Ok(Text("line2")) {
            if changed Text("") else earlier("line2")
        } else if what == Ok(Text("line2_stale")) {
            if changed Text("true") else earlier("line2_stale")
        } else {
            if changed Text(prev_line2) else earlier("line2_ghost")
        }
    } else {
        field = match params { Null => Err(Missing), _ => Value.field(params, "field") }
        row = match field {
            Ok(f) if Value.truthy(f) => Value.set(prev, Value.js_string(f), or_null(Value.dot(event, "value")))
            _ => prev
        }
        Text(Str.join_with(["line1", "district", "postal_code", "city", "region", "country"].keep_oks(|k| Value.field(row, k)).keep_if(Value.truthy).map(Value.js_string), " "))
    }
}

or_null : Try(Value, [Missing]) -> Value
or_null = |v| v.ok_or(Null)

handle = Pronto.pure(address_q)
