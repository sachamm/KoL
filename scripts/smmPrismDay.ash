import <smmResourcePlanner.ash> // smmGameDate()

// lastKingLiberation is an ascension number, not a date. Only the native
// kingLiberatedScript event can record the day without guessing from it.
boolean smmPrismDay(string day, int ascension, string player, string recorded) {
    if (!create_matcher("^[0-9]{8}$",day).find() || ascension<0 || !create_matcher("^[1-9][0-9]*$",player).find()) return false;
    return recorded==day+":"+ascension+":"+player;
}

boolean smmPrismDay() {
    return smmPrismDay(smmGameDate(),my_ascensions(),my_id(),get_property("smm.prism.epoch"));
}

boolean smmRecordPrismDay() {
    if (my_id().to_int()<1 || !get_property("kingLiberated").to_boolean()
        || get_property("lastKingLiberation").to_int()!=my_ascensions()) return false;
    set_property("smm.prism.epoch",smmGameDate()+":"+my_ascensions()+":"+my_id());
    print("Recorded prism day; Drip preparation and grinding wait until tomorrow.","blue");
    return true;
}
