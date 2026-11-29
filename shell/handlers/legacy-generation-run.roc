app [handle] { pf: platform "./platform/main.roc" }

import pf.Pronto

Input : { context : { items : List({ run : Try(Str, [Missing]) }) }, event : { value : Try(Str, [Missing]) } }

## A confirmed run, `run-<n>` with no leading zero, adopted by a form that holds none.
legacy_run : Input -> Bool
legacy_run = |{ context, event }| {
    holds = match List.first(context.items) {
        Ok({ run: Ok(run) }) => run != ""
        _ => Bool.False
    }
    !holds and is_run(event.value.ok_or(""))
}

is_run : Str -> Bool
is_run = |value| {
    if !Str.starts_with(value, "run-") {
        return Bool.False
    }
    digits = List.drop_first(Str.to_utf8(value), 4)
    match List.first(digits) {
        Ok(first) => first >= '1' and first <= '9' and List.all(digits, |d| d >= '0' and d <= '9')
        Err(_) => Bool.False
    }
}

handle = Pronto.pure(legacy_run)

expect legacy_run({ context: { items: [] }, event: { value: Ok("run-12") } })
expect !legacy_run({ context: { items: [] }, event: { value: Ok("run-012") } })
expect !legacy_run({ context: { items: [] }, event: { value: Ok("run-") } })
expect !legacy_run({ context: { items: [{ run: Ok("run-3") }] }, event: { value: Ok("run-4") } })
