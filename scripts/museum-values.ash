import <smmMuseumValues.ash>
void main(string arguments) {
 string [int] args=replace_all(create_matcher("^\\s+|\\s+$",arguments),"").split_string("\\s+");
 if (count(args)!=3 || args[0]!="export") abort("Use museum-values export <requested-items.tsv> <new-smm-preview.json>.");
 boolean [item] requested;
 if (!file_to_map(args[1],requested) || count(requested)==0) abort("Cannot read nonempty requested-item map (item, true/false).");
 smmMVExport(requested,args[2]);
}
