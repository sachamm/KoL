// Finite-turn recipes only. Generated from the same revision as the test jar.
record SmmCraftMeta {
	string method;
	string flags;
	string inputs;
	int baseYield;
	boolean sx3;
};
record SmmCraftYield {
	int baseYield;
	boolean sx3;
};
record SmmCraftRow {
	string method;
	string flags;
	string inputs;
};

SmmCraftMeta [item] smmCraftRecipes;

boolean smmCraftLoad() {
	if (count(smmCraftRecipes) == 574) return true;
	SmmCraftRow [int] rows;
	SmmCraftYield [int] yields;
	if (!file_to_map("smmCraftRecipes.txt", rows) || !file_to_map("smmCraftYields.txt", yields)
		|| count(rows) != 574 || count(yields) != 574) return false;
	SmmCraftMeta [item] loaded;
	foreach id, row in rows {
		item it = to_item(id);
		if (it == $item[none] || yields[id].baseYield < 1 || row.inputs == ""
			|| yields[id].sx3 != row.flags.contains_text("SX3")) return false;
		loaded[it] = new SmmCraftMeta(row.method, row.flags, row.inputs, yields[id].baseYield, yields[id].sx3);
	}
	smmCraftRecipes = loaded;
	return true;
}

int smmDFCExpectedYield(SmmCraftMeta meta, class cls) {
	return meta.sx3 && cls == $class[Sauceror] ? 3 : meta.baseYield;
}

int [item] smmCraftInputs(item product) {
	int [item] inputs;
	if (!smmCraftLoad() || !(smmCraftRecipes contains product)) return inputs;
	foreach i, pair in split_string(smmCraftRecipes[product].inputs, ",") {
		string [int] fields = split_string(pair, ":");
		item ing = to_item(fields[0].to_int());
		if (count(fields) != 2 || ing == $item[none] || fields[1].to_int() < 1) {
			clear(inputs);
			return inputs;
		}
		inputs[ing] += fields[1].to_int();
	}
	return inputs;
}

// ConcoctionDatabase.getIngredients may substitute either member at dispatch.
item smmCraftAlternative(item ing) {
	int [int] pairs = {41:81, 106:107, 347:1334, 596:2451};
	foreach a, b in pairs {
		if (ing.to_int() == a) return to_item(b);
		if (ing.to_int() == b) return to_item(a);
	}
	return $item[none];
}
