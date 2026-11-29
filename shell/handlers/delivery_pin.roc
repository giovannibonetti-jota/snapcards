app [handle] { pf: platform "./platform/main.roc" }

import pf.Pronto
import Delivery

Draft : {
    pin_source : Try(Str, [Missing]),
    near : Try(Str, [Missing]),
    search_q : Try(Str, [Missing]),
    text : Try(Str, [Missing]),
    pin_stale : Try(Str, [Missing]),
}

Input : {
    context : {
        rows : {
            delivery_draft : Try(List(Draft), [Missing]),
            place_answer : Try(List({ kind : Str, q : Str, p0 : Str }), [Missing]),
        },
    },
    event : { type : Str, detail : Try({ latitude : Str, longitude : Str, source : Str }, [Missing]) },
}

empty : Dict(Str, Str)
empty = Delivery.of_pairs([
    ("step", "search"), ("text", ""), ("search_q", ""), ("pin_latitude", ""), ("pin_longitude", ""), ("pin_source", ""), ("pin_q", ""), ("near", ""),
    ("recipient", ""), ("line1", ""), ("line2", ""), ("city", ""), ("region", ""), ("postal_code", ""), ("country", ""), ("address_q", ""), ("instructions", ""),
    ("pin_stale", "false"), ("line2_stale", ""), ("line2_ghost", ""), ("search_stale", ""),
])

when : Bool, List((Str, Str)) -> List((Str, Str))
when = |yes, pairs| if yes { pairs } else { [] }

## The reader's position or the dropped pin becomes the pin; the position is
## also kept as `near`, which searches prefer until the reader turns it off
## with an empty pin, which takes a pin that was it away too.
pin : Input -> { updates : List(Delivery.Update) }
pin = |{ context, event }| {
    none = { updates: [] }
    if event.type != "pin" {
        return none
    }
    detail = match event.detail {
        Ok(d) => d
        Err(Missing) => crash "delivery_pin: a pin event carries its detail"
    }
    drafts = context.rows.delivery_draft.ok_or([])
    draft = List.first(drafts)
    if detail.source == "" {
        return match draft {
            Err(_) => none
            Ok(d) => {
                stale = Try.is_ok(d.pin_stale)
                unpinned = when(d.pin_source == Ok("gps"), [("pin_latitude", ""), ("pin_longitude", ""), ("pin_source", ""), ("pin_q", "")].concat(when(stale, [("pin_stale", "true")])))
                near = d.near.ok_or("")
                search_q = d.search_q.ok_or("")
                gps_text = if near != "" and Str.ends_with(search_q, "\t${near}") { Str.drop_suffix(search_q, "\t${near}") } else { "" }
                erased = when(gps_text != "" and d.text == Ok(gps_text), [("text", ""), ("search_q", ""), ("step", "details")])
                { updates: [Delivery.patch("delivery_draft", "draft", Delivery.of_pairs([("near", "")].concat(unpinned).concat(erased)))] }
            }
        }
    }
    pin_q = "${detail.latitude},${detail.longitude}"
    gps = detail.source == "gps"
    had_text = match draft {
        Ok(d) => d.text.ok_or("") != ""
        Err(_) => Bool.False
    }
    known = if gps { List.find_first(context.rows.place_answer.ok_or([]), |a| a.kind == "reverse" and a.q == pin_q and a.p0 != "") } else { Err(NotFound) }
    text = match known {
        Ok(a) => {
            place = Delivery.place_of(a.p0)
            Str.join_with([Delivery.field(place, "line1"), Delivery.field(place, "city")].keep_if(|p| p != ""), ", ")
        }
        Err(_) => ""
    }
    stale = match draft {
        Ok(d) => Try.is_ok(d.pin_stale)
        Err(_) => Bool.False
    }
    row = Delivery.of_pairs(
        [("pin_latitude", detail.latitude), ("pin_longitude", detail.longitude), ("pin_source", detail.source), ("pin_q", pin_q), ("step", "details")]
            .concat(when(stale, [("pin_stale", "false")]))
            .concat(when(gps, [("near", pin_q)]))
            .concat(if text != "" { [("text", text), ("search_q", "${text}\t${pin_q}")] } else { when(gps and had_text, [("text", "")]) }),
    )
    # "Use my location" may be the reader's first act: then the pin starts the draft.
    if List.is_empty(drafts) {
        { updates: [Delivery.put("delivery_draft", "draft", Delivery.merge(empty, row))] }
    } else {
        { updates: [Delivery.patch("delivery_draft", "draft", row)] }
    }
}

handle = Pronto.pure(pin)
