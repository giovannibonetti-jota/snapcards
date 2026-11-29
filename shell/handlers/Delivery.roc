## What the delivery handlers share: a place column read back into its fields,
## and the updates a handler answers with.
Delivery := [].{
    Row : Dict(Str, Str)

    Update : { op : Str, entity : Str, id : Str, row : Try(Dict(Str, Str), [Missing]) }

    fields : List(Str)
    fields = ["label", "line1", "city", "region", "postal_code", "country", "latitude", "longitude", "district"]

    search : List(Str)
    search = ["s0", "s1", "s2", "s3", "s4"]

    ## A place column is its fields joined by tabs (shell/units/geocoder), so a
    ## short or empty column reads as empty fields.
    place_of : Str -> Dict(Str, Str)
    place_of = |column| {
        cells = Str.split_on(column, "\t")
        empty : Dict(Str, Str)
        empty = Dict.empty()
        List.fold_with_index(Delivery.fields, empty, |acc, f, i| acc.insert(f, List.get(cells, i).ok_or("")))
    }

    field : Dict(Str, Str), Str -> Str
    field = |r, name| Dict.get(r, name).ok_or("")

    ## `b`'s entries over `a`'s: a key `a` holds keeps its place, as a spread does.
    merge : Dict(Str, Str), Dict(Str, Str) -> Dict(Str, Str)
    merge = |a, b| List.fold(Dict.to_list(b), a, |acc, (k, v)| acc.insert(k, v))

    of_pairs : List((Str, Str)) -> Dict(Str, Str)
    of_pairs = |pairs| {
        empty : Dict(Str, Str)
        empty = Dict.empty()
        List.fold(pairs, empty, |d, (k, v)| d.insert(k, v))
    }

    put : Str, Str, Dict(Str, Str) -> { op : Str, entity : Str, id : Str, row : Try(Dict(Str, Str), [Missing]) }
    put = |entity, id, r| { op: "put", entity, id, row: Ok(r) }

    patch : Str, Str, Dict(Str, Str) -> { op : Str, entity : Str, id : Str, row : Try(Dict(Str, Str), [Missing]) }
    patch = |entity, id, r| { op: "patch", entity, id, row: Ok(r) }

    delete : Str, Str -> { op : Str, entity : Str, id : Str, row : Try(Dict(Str, Str), [Missing]) }
    delete = |entity, id| { op: "delete", entity, id, row: Err(Missing) }
}
