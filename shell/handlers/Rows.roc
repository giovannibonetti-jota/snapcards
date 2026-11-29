# Emitted by pronto from shell/shell.json (docs/roc.md); do not edit.
Rows := [].{
    BrowserDraft : { id : Str, topic : Str, locale : Str, status : Str, w0 : Str, w1 : Str, w2 : Str, w3 : Str, w4 : Str, set_id : Str, run : Str }
    CardArt : { id : Str, card_id : Str, set_id : Str, run : Str, level : I32, position : I32, status : Str, detail : Str, description : Str, redraws : I32 }
    CardDelete : { id : Str, state : Str }
    CardSet : { id : Str, name : Str, category : Str, locale : Str, region : Str, count : I32, cover_emoji : Str, details : Str, device : Str, owner : Try(Str, [Missing]), audience_key : Str, audience : Str, number : I32 }
    CardTranslation : { id : Str, card_id : Str, set_id : Str, lang : Str, word : Str }
    DeckLevel : { id : Str, set_id : Str, level : I32, run : Str, total : I32, drawn : I32, failed : I32, unknown : I32, pending : I32, status : Str }
    DeckProgress : { id : Str, run : Str, status : Str }
    DeckStats : { deck_id : Str, favorite_count : I32, counted_txid : I64, cover : Str }
    DeckTranslation : { id : Str, set_id : Str, lang : Str, name : Str, category : Str }
    DeliveryChoice : { id : Str, source : Str, label : Str }
    DeliveryDraft : { id : Str, step : Str, text : Str, search_q : Str, address_q : Str, pin_latitude : Str, pin_longitude : Str, pin_source : Str, pin_q : Str, near : Try(Str, [Missing]), recipient : Str, phone : Try(Str, [Missing]), phone_country : Try(Str, [Missing]), email : Try(Str, [Missing]), line1 : Str, line2 : Str, district : Try(Str, [Missing]), city : Str, region : Str, postal_code : Str, country : Str, instructions : Str, pin_stale : Try(Str, [Missing]), line2_stale : Try(Str, [Missing]), line2_ghost : Try(Str, [Missing]), search_stale : Try(Str, [Missing]), order_id : Try(Str, [Missing]), tax_id : Try(Str, [Missing]) }
    Device : { id : Str, key : Str, theme : Str }
    Favorite : { id : Str, user_id : Str, deck_id : Str, created_at : Str, deleted_at : Try(Str, [Missing]) }
    FavoriteCount : { id : Str, user_id : Str, deck_id : Str, mine_counted : I32, total_at_read : I32, as_of_txid : Try(I64, [Missing]) }
    Flashcard : { id : Str, set_id : Str, front : Str, back : Str, hint : Str, difficulty : Str, emoji : Str, color : Str, description : Str, redraw : Str, owner : Try(Str, [Missing]) }
    GenerationAsk : { id : Str, set_id : Str, run : Str, input : Str, created_at : Str }
    GenerationDraft : { id : Str, topic : Str, category : Str, locale : Str, region : Str, card_count : I32, status : Str, set_id : Str, details : Str }
    GenerationForm : { id : Str, topic : Str, category : Str, locale : Str, region : Str, card_count : I32, status : Str, set_id : Str, details : Str, words : Str, next : I32, audience_key : Str, audience : Str, run : Str }
    LocalizedCard : { id : Str, set_id : Str, front : Str, original_front : Str, emoji : Str }
    LocalizedDeck : { id : Str, name : Str, original_name : Str, category : Str, cover_emoji : Str, count : I32, locale : Str, region : Str, owner : Str, number : I32 }
    Me : { id : Str }
    NextPicture : { id : Str, back : Str }
    PlaceAnswer : { id : Str, kind : Str, q : Str, lang : Str, p0 : Str, p1 : Str, p2 : Str, p3 : Str, p4 : Str }
    PlaceSuggestion : { id : Str, label : Str, line1 : Str, city : Str, region : Str, postal_code : Str, country : Str, latitude : Str, longitude : Str, district : Try(Str, [Missing]), q : Str }
    PlaySession : { id : Str, set_id : Str, card_index : I32, flipped : Str, mastered : I32, total : I32, status : Str, front : Str, back : Str, hint : Str, emoji : Str, card_id : Str, original_front : Str, translation_failed_topic : Str, library_query : Str, finished : Str }
    PrintConfig : { id : Str, set_id : Str, paper : Str, card_size : Str, layout : Str, cut_lines : Str, orientation : Str, vendor : Str, stock : Str }
}
