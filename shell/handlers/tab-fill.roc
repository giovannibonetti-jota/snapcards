app [handle] { pf: platform "./platform/main.roc" }

import pf.Pronto

Input : {
    event : { key : Try(Str, [Missing]), modified : Try(Bool, [Missing]), value : Try(Str, [Missing]) },
    params : { key : Str, value : Str },
}

## An unmodified press of the arrow's key on a field holding the arrow's value.
tab_fill : Input -> Bool
tab_fill = |{ event, params }|
    event.key == Ok(params.key) and !event.modified.ok_or(Bool.False) and Str.trim(event.value.ok_or("")) == params.value

handle = Pronto.pure(tab_fill)

expect tab_fill({ event: { key: Ok("Tab"), modified: Err(Missing), value: Ok(" ") }, params: { key: "Tab", value: "" } })
expect !tab_fill({ event: { key: Ok("Tab"), modified: Ok(Bool.True), value: Ok("") }, params: { key: "Tab", value: "" } })
