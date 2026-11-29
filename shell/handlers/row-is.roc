app [handle] { pf: platform "./platform/main.roc" }

import pf.Pronto
import pf.Value

## Whether the first item's columns hold the params' values, each read as
## JavaScript's `String(column ?? "")`.
row_is : { context : { items : List(Value) }, params : Value } -> Bool
row_is = |{ context, params }| {
    row = List.first(context.items).ok_or(Value.Null)
    match params {
        Fields(wanted) => List.all(wanted, |{ key, value }| value == Text(text_of(Value.get(row, key))))
        _ => Bool.True
    }
}

text_of : Value -> Str
text_of = |v| match v { Null => "", _ => Value.js_string(v) }

handle = Pronto.pure(row_is)

expect row_is({ context: { items: [Fields([{ key: "run", value: Text("") }])] }, params: Fields([{ key: "run", value: Text("") }]) })
expect row_is({ context: { items: [] }, params: Fields([{ key: "finished", value: Text("yes") }]) }) == Bool.False
