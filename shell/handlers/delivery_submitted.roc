app [handle] { pf: platform "./platform/main.roc" }

import pf.Pronto

## The free text, as the question the reader submits; with their position on,
## the question carries it after a tab, and shell/units/geocoder ranks the
## places near it first.
submitted : { context : { items : List({ text : Str, near : Try(Str, [Missing]) }) } } -> Str
submitted = |{ context }| {
    draft = match List.first(context.items) {
        Ok(d) => d
        Err(_) => crash "delivery_submitted: no draft"
    }
    match draft.near {
        Ok(near) if near != "" => "${draft.text}\t${near}"
        _ => draft.text
    }
}

handle = Pronto.pure(submitted)

expect submitted({ context: { items: [{ text: "rua augusta", near: Ok("") }] } }) == "rua augusta"
expect submitted({ context: { items: [{ text: "rua augusta", near: Ok("1,2") }] } }) == "rua augusta\t1,2"
