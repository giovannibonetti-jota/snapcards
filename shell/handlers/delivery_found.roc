app [handle] { pf: platform "./platform/main.roc" }

import pf.Pronto
import Delivery

Answer : { kind : Str, q : Str, lang : Str, p0 : Str, p1 : Str, p2 : Str, p3 : Str, p4 : Str }

Input : {
    context : {
        rows : {
            delivery_draft : Try(List({ pin_source : Str, pin_q : Str, text : Str, search_q : Str }), [Missing]),
            place_answer : Try(List(Answer), [Missing]),
            place_suggestion : Try(List({ id : Str }), [Missing]),
        },
    },
    event : { type : Str, detail : Try({ kind : Str, q : Str, lang : Str }, [Missing]) },
}

## A search answer becomes the list of places the screen offers; an answer to
## a search the reader has submitted past is dropped. The street at the
## reader's own position, once known, is written into the search box and
## searched near them, as if they had typed it.
found : Input -> { updates : List(Delivery.Update) }
found = |{ context, event }| {
    none = { updates: [] }
    if event.type != "found" {
        return none
    }
    detail = match event.detail {
        Ok(d) => d
        Err(Missing) => crash "delivery_found: a found event carries its detail"
    }
    rows = context.rows
    draft = List.first(rows.delivery_draft.ok_or([]))
    answers = rows.place_answer.ok_or([])
    if detail.kind == "reverse" {
        return match draft {
            Ok(d) if d.pin_source == "gps" and d.pin_q == detail.q and d.text == "" =>
                match List.find_first(answers, |a| a.kind == "reverse" and a.q == detail.q and a.lang == detail.lang) {
                    Ok(here) if here.p0 != "" => {
                        place = Delivery.place_of(here.p0)
                        text = Str.join_with([Delivery.field(place, "line1"), Delivery.field(place, "city")].keep_if(|p| p != ""), ", ")
                        if text == "" {
                            none
                        } else {
                            { updates: [Delivery.patch("delivery_draft", "draft", Delivery.of_pairs([("text", text), ("search_q", "${text}\t${detail.q}")]))] }
                        }
                    }
                    _ => none
                }
            _ => none
        }
    }
    if detail.kind != "search" {
        return none
    }
    match draft {
        Ok(d) if d.search_q == detail.q => {
            answer = match List.find_first(answers, |a| a.kind == "search" and a.q == detail.q and a.lang == detail.lang) {
                Ok(a) => a
                Err(_) => crash "delivery_found: no place_answer row for search \"${detail.q}\""
            }
            places = [answer.p0, answer.p1, answer.p2, answer.p3, answer.p4].keep_if(|p| p != "").map(Delivery.place_of)
            shown = rows.place_suggestion.ok_or([]).map(|s| s.id)
            updates = List.map_with_index(Delivery.search, |id, i|
                match List.get(places, i) {
                    Ok(place) => [Delivery.put("place_suggestion", id, place.insert("q", detail.q))]
                    Err(_) => if List.contains(shown, id) { [Delivery.delete("place_suggestion", id)] } else { [] }
                })
            { updates: List.join(updates) }
        }
        _ => none
    }
}

handle = Pronto.pure(found)
