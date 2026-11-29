app [handle] { pf: platform "./platform/main.roc" }

import pf.Pronto

Input : {
    context : { items : List({ card_count : Try(I64, [Missing]) }) },
    event : { value : Try(Str, [Missing]) },
    params : { delta : I64 },
}

## The card count the stepper's arrow or the typed number asks for, held to
## the deck sizes the form makes (create_set floors at 1 and caps at 20). An
## arrow steps the row's count by its delta; a typed value stands on its own,
## and one that is no number keeps the count.
count_step : Input -> I64
count_step = |{ context, event, params }| {
    held = match List.first(context.items) {
        Ok({ card_count: Ok(n) }) => n
        _ => 5
    }
    asked = if params.delta == 0 {
        match event.value {
            Ok(text) => typed(text)
            Err(Missing) => Err(Missing)
        }
    } else {
        Ok(held + params.delta)
    }
    match asked {
        Ok(n) => n.max(1).min(20)
        Err(_) => held
    }
}

typed : Str -> Try(I64, [BadNumStr, OutOfRange])
typed = |text| Dec.round_to_i64_try(Dec.from_str(Str.trim(text))?)

handle = Pronto.pure(count_step)

expect count_step({ context: { items: [] }, event: { value: Err(Missing) }, params: { delta: 1 } }) == 6
