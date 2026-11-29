app [handle] { pf: platform "./platform/main.roc" }

import pf.Pronto

## A chart's arrow for what a control holds, as typed: trimmed, ASCII case folded.
value_is : { event : { value : Try(Str, [Missing]) }, params : { value : Str } } -> Bool
value_is = |{ event, params }| Str.with_ascii_lowercased(Str.trim(event.value.ok_or(""))) == params.value

handle = Pronto.pure(value_is)

expect value_is({ event: { value: Ok(" Author:Me ") }, params: { value: "author:me" } })
expect !value_is({ event: { value: Err(Missing) }, params: { value: "author:me" } })
