app [handle] { pf: platform "./platform/main.roc" }

import pf.Pronto

## Whether a keydown carried the key this arrow answers to.
is_key : { event : { key : Try(Str, [Missing]) }, params : { key : Str } } -> Bool
is_key = |{ event, params }| event.key == Ok(params.key)

handle = Pronto.pure(is_key)

expect is_key({ event: { key: Ok("Enter") }, params: { key: "Enter" } })
expect !is_key({ event: { key: Err(Missing) }, params: { key: "Enter" } })
