app [handle] { pf: platform "./platform/main.roc" }

import pf.Pronto
import pf.Value

## The first item as JSON.stringify writes it; no item is no answer.
generation_input : { context : { items : List(Value) } } -> Value
generation_input = |{ context }|
    match List.first(context.items) {
        Ok(row) => Text(Value.json(row))
        Err(ListWasEmpty) => Null
    }

handle = Pronto.pure(generation_input)
