// Json: parse a 25 KB JSON document N times into a tree of values, one
// character at a time, and check that each has the expected content.
// A Go translation of Are We Fast Yet's benchmarks/C++/src/json.h (MIT,
// Stefan Marr; its values follow the minimal-json library, MIT, EclipseSource),
// changed to take its number of parses as an argument and to parse the
// document with the parse's number for its request counter, which Faun would
// otherwise parse once, as a constant. The character being read is a byte where AWFY holds a one-character string, and a parse error
// is a panic that Parse recovers and returns, where AWFY throws.
package main

import (
	"fmt"
	"os"
	"strconv"
)

// The document AWFY parses, 25,820 bytes of a RAP web client's protocol.
const rapBenchmarkMinified = "{\"head\":{\"requestCounter\":4},\"operations\":[[\"destroy\",\"w54\"],[" +
	"\"set\",\"w2\",{\"activeControl\":\"w99\"}],[\"set\",\"w21\",{\"customVa" +
	"riant\":\"variant_navigation\"}],[\"set\",\"w28\",{\"customVariant\":\"v" +
	"ariant_selected\"}],[\"set\",\"w53\",{\"children\":[\"w95\"]}],[\"create" +
	"\",\"w95\",\"rwt.widgets.Composite\",{\"parent\":\"w53\",\"style\":[\"NO" +
	"NE\"],\"bounds\":[0,0,1008,586],\"children\":[\"w96\",\"w97\"],\"tabInde" +
	"x\":-1,\"clientArea\":[0,0,1008,586]}],[\"create\",\"w96\",\"rwt.widgets" +
	".Label\",{\"parent\":\"w95\",\"style\":[\"NONE\"],\"bounds\":[10,30,112," +
	"26],\"tabIndex\":-1,\"customVariant\":\"variant_pageHeadline\",\"text\":" +
	"\"TableViewer\"}],[\"create\",\"w97\",\"rwt.widgets.Composite\",{\"paren" +
	"t\":\"w95\",\"style\":[\"NONE\"],\"bounds\":[0,61,1008,525],\"children\"" +
	":[\"w98\",\"w99\",\"w226\",\"w228\"],\"tabIndex\":-1,\"clientArea\":[0,0" +
	",1008,525]}],[\"create\",\"w98\",\"rwt.widgets.Text\",{\"parent\":\"w97" +
	"\",\"style\":[\"LEFT\",\"SINGLE\",\"BORDER\"],\"bounds\":[10,10,988,32]," +
	"\"tabIndex\":22,\"activeKeys\":[\"#13\",\"#27\",\"#40\"]}],[\"listen\"," +
	"\"w98\",{\"KeyDown\":true,\"Modify\":true}],[\"create\",\"w99\",\"rwt.wi" +
	"dgets.Grid\",{\"parent\":\"w97\",\"style\":[\"SINGLE\",\"BORDER\"],\"app" +
	"earance\":\"table\",\"indentionWidth\":0,\"treeColumn\":-1,\"markupEnabl" +
	"ed\":false}],[\"create\",\"w100\",\"rwt.widgets.ScrollBar\",{\"parent\":" +
	"\"w99\",\"style\":[\"HORIZONTAL\"]}],[\"create\",\"w101\",\"rwt.widgets." +
	"ScrollBar\",{\"parent\":\"w99\",\"style\":[\"VERTICAL\"]}],[\"set\",\"w9" +
	"9\",{\"bounds\":[10,52,988,402],\"children\":[],\"tabIndex\":23,\"active" +
	"Keys\":[\"CTRL+#70\",\"CTRL+#78\",\"CTRL+#82\",\"CTRL+#89\",\"CTRL+#83\"" +
	",\"CTRL+#71\",\"CTRL+#69\"],\"cancelKeys\":[\"CTRL+#70\",\"CTRL+#78\",\"" +
	"CTRL+#82\",\"CTRL+#89\",\"CTRL+#83\",\"CTRL+#71\",\"CTRL+#69\"]}],[\"lis" +
	"ten\",\"w99\",{\"MouseDown\":true,\"MouseUp\":true,\"MouseDoubleClick\":" +
	"true,\"KeyDown\":true}],[\"set\",\"w99\",{\"itemCount\":118,\"itemHeight" +
	"\":28,\"itemMetrics\":[[0,0,50,3,0,3,44],[1,50,50,53,0,53,44],[2,100,140" +
	",103,0,103,134],[3,240,180,243,0,243,174],[4,420,50,423,0,423,44],[5,470" +
	",50,473,0,473,44]],\"columnCount\":6,\"headerHeight\":35,\"headerVisible" +
	"\":true,\"linesVisible\":true,\"focusItem\":\"w108\",\"selection\":[\"w1" +
	"08\"]}],[\"listen\",\"w99\",{\"Selection\":true,\"DefaultSelection\":tru" +
	"e}],[\"set\",\"w99\",{\"enableCellToolTip\":true}],[\"listen\",\"w100\"," +
	"{\"Selection\":true}],[\"set\",\"w101\",{\"visibility\":true}],[\"listen" +
	"\",\"w101\",{\"Selection\":true}],[\"create\",\"w102\",\"rwt.widgets.Gri" +
	"dColumn\",{\"parent\":\"w99\",\"text\":\"Nr.\",\"width\":50,\"moveable\"" +
	":true}],[\"listen\",\"w102\",{\"Selection\":true}],[\"create\",\"w103\"," +
	"\"rwt.widgets.GridColumn\",{\"parent\":\"w99\",\"text\":\"Sym.\",\"index" +
	"\":1,\"left\":50,\"width\":50,\"moveable\":true}],[\"listen\",\"w103\",{" +
	"\"Selection\":true}],[\"create\",\"w104\",\"rwt.widgets.GridColumn\",{\"" +
	"parent\":\"w99\",\"text\":\"Name\",\"index\":2,\"left\":100,\"width\":14" +
	"0,\"moveable\":true}],[\"listen\",\"w104\",{\"Selection\":true}],[\"crea" +
	"te\",\"w105\",\"rwt.widgets.GridColumn\",{\"parent\":\"w99\",\"text\":\"" +
	"Series\",\"index\":3,\"left\":240,\"width\":180,\"moveable\":true}],[\"l" +
	"isten\",\"w105\",{\"Selection\":true}],[\"create\",\"w106\",\"rwt.widget" +
	"s.GridColumn\",{\"parent\":\"w99\",\"text\":\"Group\",\"index\":4,\"left" +
	"\":420,\"width\":50,\"moveable\":true}],[\"listen\",\"w106\",{\"Selectio" +
	"n\":true}],[\"create\",\"w107\",\"rwt.widgets.GridColumn\",{\"parent\":" +
	"\"w99\",\"text\":\"Period\",\"index\":5,\"left\":470,\"width\":50,\"move" +
	"able\":true}],[\"listen\",\"w107\",{\"Selection\":true}],[\"create\",\"w" +
	"108\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":0,\"texts\"" +
	":[\"1\",\"H\",\"Hydrogen\",\"Nonmetal\",\"1\",\"1\"],\"cellBackgrounds\"" +
	":[null,null,null,[138,226,52,255],null,null]}],[\"create\",\"w109\",\"rw" +
	"t.widgets.GridItem\",{\"parent\":\"w99\",\"index\":1,\"texts\":[\"2\",\"" +
	"He\",\"Helium\",\"Noble gas\",\"18\",\"1\"],\"cellBackgrounds\":[null,nu" +
	"ll,null,[114,159,207,255],null,null]}],[\"create\",\"w110\",\"rwt.widget" +
	"s.GridItem\",{\"parent\":\"w99\",\"index\":2,\"texts\":[\"3\",\"Li\",\"L" +
	"ithium\",\"Alkali metal\",\"1\",\"2\"],\"cellBackgrounds\":[null,null,nu" +
	"ll,[239,41,41,255],null,null]}],[\"create\",\"w111\",\"rwt.widgets.GridI" +
	"tem\",{\"parent\":\"w99\",\"index\":3,\"texts\":[\"4\",\"Be\",\"Berylliu" +
	"m\",\"Alkaline earth metal\",\"2\",\"2\"],\"cellBackgrounds\":[null,null" +
	",null,[233,185,110,255],null,null]}],[\"create\",\"w112\",\"rwt.widgets." +
	"GridItem\",{\"parent\":\"w99\",\"index\":4,\"texts\":[\"5\",\"B\",\"Boro" +
	"n\",\"Metalloid\",\"13\",\"2\"],\"cellBackgrounds\":[null,null,null,[156" +
	",159,153,255],null,null]}],[\"create\",\"w113\",\"rwt.widgets.GridItem\"" +
	",{\"parent\":\"w99\",\"index\":5,\"texts\":[\"6\",\"C\",\"Carbon\",\"Non" +
	"metal\",\"14\",\"2\"],\"cellBackgrounds\":[null,null,null,[138,226,52,25" +
	"5],null,null]}],[\"create\",\"w114\",\"rwt.widgets.GridItem\",{\"parent" +
	"\":\"w99\",\"index\":6,\"texts\":[\"7\",\"N\",\"Nitrogen\",\"Nonmetal\"," +
	"\"15\",\"2\"],\"cellBackgrounds\":[null,null,null,[138,226,52,255],null," +
	"null]}],[\"create\",\"w115\",\"rwt.widgets.GridItem\",{\"parent\":\"w99" +
	"\",\"index\":7,\"texts\":[\"8\",\"O\",\"Oxygen\",\"Nonmetal\",\"16\",\"2" +
	"\"],\"cellBackgrounds\":[null,null,null,[138,226,52,255],null,null]}],[" +
	"\"create\",\"w116\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index" +
	"\":8,\"texts\":[\"9\",\"F\",\"Fluorine\",\"Halogen\",\"17\",\"2\"],\"cel" +
	"lBackgrounds\":[null,null,null,[252,233,79,255],null,null]}],[\"create\"" +
	",\"w117\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":9,\"tex" +
	"ts\":[\"10\",\"Ne\",\"Neon\",\"Noble gas\",\"18\",\"2\"],\"cellBackgroun" +
	"ds\":[null,null,null,[114,159,207,255],null,null]}],[\"create\",\"w118\"" +
	",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":10,\"texts\":[\"" +
	"11\",\"Na\",\"Sodium\",\"Alkali metal\",\"1\",\"3\"],\"cellBackgrounds\"" +
	":[null,null,null,[239,41,41,255],null,null]}],[\"create\",\"w119\",\"rwt" +
	".widgets.GridItem\",{\"parent\":\"w99\",\"index\":11,\"texts\":[\"12\"," +
	"\"Mg\",\"Magnesium\",\"Alkaline earth metal\",\"2\",\"3\"],\"cellBackgro" +
	"unds\":[null,null,null,[233,185,110,255],null,null]}],[\"create\",\"w120" +
	"\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":12,\"texts\":[" +
	"\"13\",\"Al\",\"Aluminium\",\"Poor metal\",\"13\",\"3\"],\"cellBackgroun" +
	"ds\":[null,null,null,[238,238,236,255],null,null]}],[\"create\",\"w121\"" +
	",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":13,\"texts\":[\"" +
	"14\",\"Si\",\"Silicon\",\"Metalloid\",\"14\",\"3\"],\"cellBackgrounds\":" +
	"[null,null,null,[156,159,153,255],null,null]}],[\"create\",\"w122\",\"rw" +
	"t.widgets.GridItem\",{\"parent\":\"w99\",\"index\":14,\"texts\":[\"15\"," +
	"\"P\",\"Phosphorus\",\"Nonmetal\",\"15\",\"3\"],\"cellBackgrounds\":[nul" +
	"l,null,null,[138,226,52,255],null,null]}],[\"create\",\"w123\",\"rwt.wid" +
	"gets.GridItem\",{\"parent\":\"w99\",\"index\":15,\"texts\":[\"16\",\"S\"" +
	",\"Sulfur\",\"Nonmetal\",\"16\",\"3\"],\"cellBackgrounds\":[null,null,nu" +
	"ll,[138,226,52,255],null,null]}],[\"create\",\"w124\",\"rwt.widgets.Grid" +
	"Item\",{\"parent\":\"w99\",\"index\":16,\"texts\":[\"17\",\"Cl\",\"Chlor" +
	"ine\",\"Halogen\",\"17\",\"3\"],\"cellBackgrounds\":[null,null,null,[252" +
	",233,79,255],null,null]}],[\"create\",\"w125\",\"rwt.widgets.GridItem\"," +
	"{\"parent\":\"w99\",\"index\":17,\"texts\":[\"18\",\"Ar\",\"Argon\",\"No" +
	"ble gas\",\"18\",\"3\"],\"cellBackgrounds\":[null,null,null,[114,159,207" +
	",255],null,null]}],[\"create\",\"w126\",\"rwt.widgets.GridItem\",{\"pare" +
	"nt\":\"w99\",\"index\":18,\"texts\":[\"19\",\"K\",\"Potassium\",\"Alkali" +
	" metal\",\"1\",\"4\"],\"cellBackgrounds\":[null,null,null,[239,41,41,255" +
	"],null,null]}],[\"create\",\"w127\",\"rwt.widgets.GridItem\",{\"parent\"" +
	":\"w99\",\"index\":19,\"texts\":[\"20\",\"Ca\",\"Calcium\",\"Alkaline ea" +
	"rth metal\",\"2\",\"4\"],\"cellBackgrounds\":[null,null,null,[233,185,11" +
	"0,255],null,null]}],[\"create\",\"w128\",\"rwt.widgets.GridItem\",{\"par" +
	"ent\":\"w99\",\"index\":20,\"texts\":[\"21\",\"Sc\",\"Scandium\",\"Trans" +
	"ition metal\",\"3\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175," +
	"62,255],null,null]}],[\"create\",\"w129\",\"rwt.widgets.GridItem\",{\"pa" +
	"rent\":\"w99\",\"index\":21,\"texts\":[\"22\",\"Ti\",\"Titanium\",\"Tran" +
	"sition metal\",\"4\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175" +
	",62,255],null,null]}],[\"create\",\"w130\",\"rwt.widgets.GridItem\",{\"p" +
	"arent\":\"w99\",\"index\":22,\"texts\":[\"23\",\"V\",\"Vanadium\",\"Tran" +
	"sition metal\",\"5\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175" +
	",62,255],null,null]}],[\"create\",\"w131\",\"rwt.widgets.GridItem\",{\"p" +
	"arent\":\"w99\",\"index\":23,\"texts\":[\"24\",\"Cr\",\"Chromium\",\"Tra" +
	"nsition metal\",\"6\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,17" +
	"5,62,255],null,null]}],[\"create\",\"w132\",\"rwt.widgets.GridItem\",{\"" +
	"parent\":\"w99\",\"index\":24,\"texts\":[\"25\",\"Mn\",\"Manganese\",\"T" +
	"ransition metal\",\"7\",\"4\"],\"cellBackgrounds\":[null,null,null,[252," +
	"175,62,255],null,null]}],[\"create\",\"w133\",\"rwt.widgets.GridItem\",{" +
	"\"parent\":\"w99\",\"index\":25,\"texts\":[\"26\",\"Fe\",\"Iron\",\"Tran" +
	"sition metal\",\"8\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175" +
	",62,255],null,null]}],[\"create\",\"w134\",\"rwt.widgets.GridItem\",{\"p" +
	"arent\":\"w99\",\"index\":26,\"texts\":[\"27\",\"Co\",\"Cobalt\",\"Trans" +
	"ition metal\",\"9\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175," +
	"62,255],null,null]}],[\"create\",\"w135\",\"rwt.widgets.GridItem\",{\"pa" +
	"rent\":\"w99\",\"index\":27,\"texts\":[\"28\",\"Ni\",\"Nickel\",\"Transi" +
	"tion metal\",\"10\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175," +
	"62,255],null,null]}],[\"create\",\"w136\",\"rwt.widgets.GridItem\",{\"pa" +
	"rent\":\"w99\",\"index\":28,\"texts\":[\"29\",\"Cu\",\"Copper\",\"Transi" +
	"tion metal\",\"11\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175," +
	"62,255],null,null]}],[\"create\",\"w137\",\"rwt.widgets.GridItem\",{\"pa" +
	"rent\":\"w99\",\"index\":29,\"texts\":[\"30\",\"Zn\",\"Zinc\",\"Transiti" +
	"on metal\",\"12\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175,62" +
	",255],null,null]}],[\"create\",\"w138\",\"rwt.widgets.GridItem\",{\"pare" +
	"nt\":\"w99\",\"index\":30,\"texts\":[\"31\",\"Ga\",\"Gallium\",\"Poor me" +
	"tal\",\"13\",\"4\"],\"cellBackgrounds\":[null,null,null,[238,238,236,255" +
	"],null,null]}],[\"create\",\"w139\",\"rwt.widgets.GridItem\",{\"parent\"" +
	":\"w99\",\"index\":31,\"texts\":[\"32\",\"Ge\",\"Germanium\",\"Metalloid" +
	"\",\"14\",\"4\"],\"cellBackgrounds\":[null,null,null,[156,159,153,255],n" +
	"ull,null]}],[\"create\",\"w140\",\"rwt.widgets.GridItem\",{\"parent\":\"" +
	"w99\",\"index\":32,\"texts\":[\"33\",\"As\",\"Arsenic\",\"Metalloid\",\"" +
	"15\",\"4\"],\"cellBackgrounds\":[null,null,null,[156,159,153,255],null,n" +
	"ull]}],[\"create\",\"w141\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\"" +
	",\"index\":33,\"texts\":[\"34\",\"Se\",\"Selenium\",\"Nonmetal\",\"16\"," +
	"\"4\"],\"cellBackgrounds\":[null,null,null,[138,226,52,255],null,null]}]" +
	",[\"create\",\"w142\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"ind" +
	"ex\":34,\"texts\":[\"35\",\"Br\",\"Bromine\",\"Halogen\",\"17\",\"4\"]," +
	"\"cellBackgrounds\":[null,null,null,[252,233,79,255],null,null]}],[\"cre" +
	"ate\",\"w143\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":35" +
	",\"texts\":[\"36\",\"Kr\",\"Krypton\",\"Noble gas\",\"18\",\"4\"],\"cell" +
	"Backgrounds\":[null,null,null,[114,159,207,255],null,null]}],[\"create\"" +
	",\"w144\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":36,\"te" +
	"xts\":[\"37\",\"Rb\",\"Rubidium\",\"Alkali metal\",\"1\",\"5\"],\"cellBa" +
	"ckgrounds\":[null,null,null,[239,41,41,255],null,null]}],[\"create\",\"w" +
	"145\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":37,\"texts" +
	"\":[\"38\",\"Sr\",\"Strontium\",\"Alkaline earth metal\",\"2\",\"5\"],\"" +
	"cellBackgrounds\":[null,null,null,[233,185,110,255],null,null]}],[\"crea" +
	"te\",\"w146\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":38," +
	"\"texts\":[\"39\",\"Y\",\"Yttrium\",\"Transition metal\",\"3\",\"5\"],\"" +
	"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}],[\"creat" +
	"e\",\"w147\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":39," +
	"\"texts\":[\"40\",\"Zr\",\"Zirconium\",\"Transition metal\",\"4\",\"5\"]" +
	",\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}],[\"cr" +
	"eate\",\"w148\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":4" +
	"0,\"texts\":[\"41\",\"Nb\",\"Niobium\",\"Transition metal\",\"5\",\"5\"]" +
	",\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}],[\"cr" +
	"eate\",\"w149\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":4" +
	"1,\"texts\":[\"42\",\"Mo\",\"Molybdenum\",\"Transition metal\",\"6\",\"5" +
	"\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}],[" +
	"\"create\",\"w150\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index" +
	"\":42,\"texts\":[\"43\",\"Tc\",\"Technetium\",\"Transition metal\",\"7\"" +
	",\"5\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}" +
	"],[\"create\",\"w151\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"in" +
	"dex\":43,\"texts\":[\"44\",\"Ru\",\"Ruthenium\",\"Transition metal\",\"8" +
	"\",\"5\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null" +
	"]}],[\"create\",\"w152\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"" +
	"index\":44,\"texts\":[\"45\",\"Rh\",\"Rhodium\",\"Transition metal\",\"9" +
	"\",\"5\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null" +
	"]}],[\"create\",\"w153\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"" +
	"index\":45,\"texts\":[\"46\",\"Pd\",\"Palladium\",\"Transition metal\"," +
	"\"10\",\"5\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null," +
	"null]}],[\"create\",\"w154\",\"rwt.widgets.GridItem\",{\"parent\":\"w99" +
	"\",\"index\":46,\"texts\":[\"47\",\"Ag\",\"Silver\",\"Transition metal\"" +
	",\"11\",\"5\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null" +
	",null]}],[\"create\",\"w155\",\"rwt.widgets.GridItem\",{\"parent\":\"w99" +
	"\",\"index\":47,\"texts\":[\"48\",\"Cd\",\"Cadmium\",\"Transition metal" +
	"\",\"12\",\"5\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],nu" +
	"ll,null]}],[\"create\",\"w156\",\"rwt.widgets.GridItem\",{\"parent\":\"w" +
	"99\",\"index\":48,\"texts\":[\"49\",\"In\",\"Indium\",\"Poor metal\",\"1" +
	"3\",\"5\"],\"cellBackgrounds\":[null,null,null,[238,238,236,255],null,nu" +
	"ll]}],[\"create\",\"w157\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\"," +
	"\"index\":49,\"texts\":[\"50\",\"Sn\",\"Tin\",\"Poor metal\",\"14\",\"5" +
	"\"],\"cellBackgrounds\":[null,null,null,[238,238,236,255],null,null]}],[" +
	"\"create\",\"w158\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index" +
	"\":50,\"texts\":[\"51\",\"Sb\",\"Antimony\",\"Metalloid\",\"15\",\"5\"]," +
	"\"cellBackgrounds\":[null,null,null,[156,159,153,255],null,null]}],[\"cr" +
	"eate\",\"w159\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":5" +
	"1,\"texts\":[\"52\",\"Te\",\"Tellurium\",\"Metalloid\",\"16\",\"5\"],\"c" +
	"ellBackgrounds\":[null,null,null,[156,159,153,255],null,null]}],[\"creat" +
	"e\",\"w160\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":52," +
	"\"texts\":[\"53\",\"I\",\"Iodine\",\"Halogen\",\"17\",\"5\"],\"cellBackg" +
	"rounds\":[null,null,null,[252,233,79,255],null,null]}],[\"create\",\"w16" +
	"1\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":53,\"texts\":" +
	"[\"54\",\"Xe\",\"Xenon\",\"Noble gas\",\"18\",\"5\"],\"cellBackgrounds\"" +
	":[null,null,null,[114,159,207,255],null,null]}],[\"create\",\"w162\",\"r" +
	"wt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":54,\"texts\":[\"55\"" +
	",\"Cs\",\"Caesium\",\"Alkali metal\",\"1\",\"6\"],\"cellBackgrounds\":[n" +
	"ull,null,null,[239,41,41,255],null,null]}],[\"create\",\"w163\",\"rwt.wi" +
	"dgets.GridItem\",{\"parent\":\"w99\",\"index\":55,\"texts\":[\"56\",\"Ba" +
	"\",\"Barium\",\"Alkaline earth metal\",\"2\",\"6\"],\"cellBackgrounds\":" +
	"[null,null,null,[233,185,110,255],null,null]}],[\"create\",\"w164\",\"rw" +
	"t.widgets.GridItem\",{\"parent\":\"w99\",\"index\":56,\"texts\":[\"57\"," +
	"\"La\",\"Lanthanum\",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[nu" +
	"ll,null,null,[173,127,168,255],null,null]}],[\"create\",\"w165\",\"rwt.w" +
	"idgets.GridItem\",{\"parent\":\"w99\",\"index\":57,\"texts\":[\"58\",\"C" +
	"e\",\"Cerium\",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,nul" +
	"l,null,[173,127,168,255],null,null]}],[\"create\",\"w166\",\"rwt.widgets" +
	".GridItem\",{\"parent\":\"w99\",\"index\":58,\"texts\":[\"59\",\"Pr\",\"" +
	"Praseodymium\",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,nul" +
	"l,null,[173,127,168,255],null,null]}],[\"create\",\"w167\",\"rwt.widgets" +
	".GridItem\",{\"parent\":\"w99\",\"index\":59,\"texts\":[\"60\",\"Nd\",\"" +
	"Neodymium\",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,n" +
	"ull,[173,127,168,255],null,null]}],[\"create\",\"w168\",\"rwt.widgets.Gr" +
	"idItem\",{\"parent\":\"w99\",\"index\":60,\"texts\":[\"61\",\"Pm\",\"Pro" +
	"methium\",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,nul" +
	"l,[173,127,168,255],null,null]}],[\"create\",\"w169\",\"rwt.widgets.Grid" +
	"Item\",{\"parent\":\"w99\",\"index\":61,\"texts\":[\"62\",\"Sm\",\"Samar" +
	"ium\",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,null,[1" +
	"73,127,168,255],null,null]}],[\"create\",\"w170\",\"rwt.widgets.GridItem" +
	"\",{\"parent\":\"w99\",\"index\":62,\"texts\":[\"63\",\"Eu\",\"Europium" +
	"\",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,null,[173," +
	"127,168,255],null,null]}],[\"create\",\"w171\",\"rwt.widgets.GridItem\"," +
	"{\"parent\":\"w99\",\"index\":63,\"texts\":[\"64\",\"Gd\",\"Gadolinium\"" +
	",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,null,[173,12" +
	"7,168,255],null,null]}],[\"create\",\"w172\",\"rwt.widgets.GridItem\",{" +
	"\"parent\":\"w99\",\"index\":64,\"texts\":[\"65\",\"Tb\",\"Terbium\",\"L" +
	"anthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,null,[173,127,16" +
	"8,255],null,null]}],[\"create\",\"w173\",\"rwt.widgets.GridItem\",{\"par" +
	"ent\":\"w99\",\"index\":65,\"texts\":[\"66\",\"Dy\",\"Dysprosium\",\"Lan" +
	"thanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,null,[173,127,168," +
	"255],null,null]}],[\"create\",\"w174\",\"rwt.widgets.GridItem\",{\"paren" +
	"t\":\"w99\",\"index\":66,\"texts\":[\"67\",\"Ho\",\"Holmium\",\"Lanthani" +
	"de\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255]," +
	"null,null]}],[\"create\",\"w175\",\"rwt.widgets.GridItem\",{\"parent\":" +
	"\"w99\",\"index\":67,\"texts\":[\"68\",\"Er\",\"Erbium\",\"Lanthanide\"," +
	"\"3\",\"6\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],null," +
	"null]}],[\"create\",\"w176\",\"rwt.widgets.GridItem\",{\"parent\":\"w99" +
	"\",\"index\":68,\"texts\":[\"69\",\"Tm\",\"Thulium\",\"Lanthanide\",\"3" +
	"\",\"6\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,nul" +
	"l]}],[\"create\",\"w177\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\"," +
	"\"index\":69,\"texts\":[\"70\",\"Yb\",\"Ytterbium\",\"Lanthanide\",\"3\"" +
	",\"6\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,null]" +
	"}],[\"create\",\"w178\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"i" +
	"ndex\":70,\"texts\":[\"71\",\"Lu\",\"Lutetium\",\"Lanthanide\",\"3\",\"6" +
	"\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,null]}],[" +
	"\"create\",\"w179\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index" +
	"\":71,\"texts\":[\"72\",\"Hf\",\"Hafnium\",\"Transition metal\",\"4\",\"" +
	"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}],[" +
	"\"create\",\"w180\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index" +
	"\":72,\"texts\":[\"73\",\"Ta\",\"Tantalum\",\"Transition metal\",\"5\"," +
	"\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}]" +
	",[\"create\",\"w181\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"ind" +
	"ex\":73,\"texts\":[\"74\",\"W\",\"Tungsten\",\"Transition metal\",\"6\"," +
	"\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}]" +
	",[\"create\",\"w182\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"ind" +
	"ex\":74,\"texts\":[\"75\",\"Re\",\"Rhenium\",\"Transition metal\",\"7\"," +
	"\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}]" +
	",[\"create\",\"w183\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"ind" +
	"ex\":75,\"texts\":[\"76\",\"Os\",\"Osmium\",\"Transition metal\",\"8\"," +
	"\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}]" +
	",[\"create\",\"w184\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"ind" +
	"ex\":76,\"texts\":[\"77\",\"Ir\",\"Iridium\",\"Transition metal\",\"9\"," +
	"\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}]" +
	",[\"create\",\"w185\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"ind" +
	"ex\":77,\"texts\":[\"78\",\"Pt\",\"Platinum\",\"Transition metal\",\"10" +
	"\",\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null" +
	"]}],[\"create\",\"w186\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"" +
	"index\":78,\"texts\":[\"79\",\"Au\",\"Gold\",\"Transition metal\",\"11\"" +
	",\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}" +
	"],[\"create\",\"w187\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"in" +
	"dex\":79,\"texts\":[\"80\",\"Hg\",\"Mercury\",\"Transition metal\",\"12" +
	"\",\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null" +
	"]}],[\"create\",\"w188\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"" +
	"index\":80,\"texts\":[\"81\",\"Tl\",\"Thallium\",\"Poor metal\",\"13\"," +
	"\"6\"],\"cellBackgrounds\":[null,null,null,[238,238,236,255],null,null]}" +
	"],[\"create\",\"w189\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"in" +
	"dex\":81,\"texts\":[\"82\",\"Pb\",\"Lead\",\"Poor metal\",\"14\",\"6\"]," +
	"\"cellBackgrounds\":[null,null,null,[238,238,236,255],null,null]}],[\"cr" +
	"eate\",\"w190\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":8" +
	"2,\"texts\":[\"83\",\"Bi\",\"Bismuth\",\"Poor metal\",\"15\",\"6\"],\"ce" +
	"llBackgrounds\":[null,null,null,[238,238,236,255],null,null]}],[\"create" +
	"\",\"w191\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":83,\"" +
	"texts\":[\"84\",\"Po\",\"Polonium\",\"Metalloid\",\"16\",\"6\"],\"cellBa" +
	"ckgrounds\":[null,null,null,[156,159,153,255],null,null]}],[\"create\"," +
	"\"w192\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":84,\"tex" +
	"ts\":[\"85\",\"At\",\"Astatine\",\"Halogen\",\"17\",\"6\"],\"cellBackgro" +
	"unds\":[null,null,null,[252,233,79,255],null,null]}],[\"create\",\"w193" +
	"\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":85,\"texts\":[" +
	"\"86\",\"Rn\",\"Radon\",\"Noble gas\",\"18\",\"6\"],\"cellBackgrounds\":" +
	"[null,null,null,[114,159,207,255],null,null]}],[\"create\",\"w194\",\"rw" +
	"t.widgets.GridItem\",{\"parent\":\"w99\",\"index\":86,\"texts\":[\"87\"," +
	"\"Fr\",\"Francium\",\"Alkali metal\",\"1\",\"7\"],\"cellBackgrounds\":[n" +
	"ull,null,null,[239,41,41,255],null,null]}],[\"create\",\"w195\",\"rwt.wi" +
	"dgets.GridItem\",{\"parent\":\"w99\",\"index\":87,\"texts\":[\"88\",\"Ra" +
	"\",\"Radium\",\"Alkaline earth metal\",\"2\",\"7\"],\"cellBackgrounds\":" +
	"[null,null,null,[233,185,110,255],null,null]}],[\"create\",\"w196\",\"rw" +
	"t.widgets.GridItem\",{\"parent\":\"w99\",\"index\":88,\"texts\":[\"89\"," +
	"\"Ac\",\"Actinium\",\"Actinide\",\"3\",\"7\"],\"cellBackgrounds\":[null," +
	"null,null,[173,127,168,255],null,null]}],[\"create\",\"w197\",\"rwt.widg" +
	"ets.GridItem\",{\"parent\":\"w99\",\"index\":89,\"texts\":[\"90\",\"Th\"" +
	",\"Thorium\",\"Actinide\",\"3\",\"7\"],\"cellBackgrounds\":[null,null,nu" +
	"ll,[173,127,168,255],null,null]}],[\"create\",\"w198\",\"rwt.widgets.Gri" +
	"dItem\",{\"parent\":\"w99\",\"index\":90,\"texts\":[\"91\",\"Pa\",\"Prot" +
	"actinium\",\"Actinide\",\"3\",\"7\"],\"cellBackgrounds\":[null,null,null" +
	",[173,127,168,255],null,null]}],[\"create\",\"w199\",\"rwt.widgets.GridI" +
	"tem\",{\"parent\":\"w99\",\"index\":91,\"texts\":[\"92\",\"U\",\"Uranium" +
	"\",\"Actinide\",\"3\",\"7\"],\"cellBackgrounds\":[null,null,null,[173,12" +
	"7,168,255],null,null]}],[\"create\",\"w200\",\"rwt.widgets.GridItem\",{" +
	"\"parent\":\"w99\",\"index\":92,\"texts\":[\"93\",\"Np\",\"Neptunium\"," +
	"\"Actinide\",\"3\",\"7\"],\"cellBackgrounds\":[null,null,null,[173,127,1" +
	"68,255],null,null]}],[\"create\",\"w201\",\"rwt.widgets.GridItem\",{\"pa" +
	"rent\":\"w99\",\"index\":93,\"texts\":[\"94\",\"Pu\",\"Plutonium\",\"Act" +
	"inide\",\"3\",\"7\"],\"cellBackgrounds\":[null,null,null,[173,127,168,25" +
	"5],null,null]}],[\"create\",\"w202\",\"rwt.widgets.GridItem\",{\"parent" +
	"\":\"w99\",\"index\":94,\"texts\":[\"95\",\"Am\",\"Americium\",\"Actinid" +
	"e\",\"3\",\"7\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],n" +
	"ull,null]}],[\"create\",\"w203\",\"rwt.widgets.GridItem\",{\"parent\":\"" +
	"w99\",\"index\":95,\"texts\":[\"96\",\"Cm\",\"Curium\",\"Actinide\",\"3" +
	"\",\"7\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,nul" +
	"l]}],[\"create\",\"w204\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\"," +
	"\"index\":96,\"texts\":[\"97\",\"Bk\",\"Berkelium\",\"Actinide\",\"3\"," +
	"\"7\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,null]}" +
	"],[\"create\",\"w205\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"in" +
	"dex\":97,\"texts\":[\"98\",\"Cf\",\"Californium\",\"Actinide\",\"3\",\"7" +
	"\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,null]}],[" +
	"\"create\",\"w206\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index" +
	"\":98,\"texts\":[\"99\",\"Es\",\"Einsteinium\",\"Actinide\",\"3\",\"7\"]" +
	",\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,null]}],[\"c" +
	"reate\",\"w207\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":" +
	"99,\"texts\":[\"100\",\"Fm\",\"Fermium\",\"Actinide\",\"3\",\"7\"],\"cel" +
	"lBackgrounds\":[null,null,null,[173,127,168,255],null,null]}],[\"create" +
	"\",\"w208\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":100," +
	"\"texts\":[\"101\",\"Md\",\"Mendelevium\",\"Actinide\",\"3\",\"7\"],\"ce" +
	"llBackgrounds\":[null,null,null,[173,127,168,255],null,null]}],[\"create" +
	"\",\"w209\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":101," +
	"\"texts\":[\"102\",\"No\",\"Nobelium\",\"Actinide\",\"3\",\"7\"],\"cellB" +
	"ackgrounds\":[null,null,null,[173,127,168,255],null,null]}],[\"create\"," +
	"\"w210\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":102,\"te" +
	"xts\":[\"103\",\"Lr\",\"Lawrencium\",\"Actinide\",\"3\",\"7\"],\"cellBac" +
	"kgrounds\":[null,null,null,[173,127,168,255],null,null]}],[\"create\",\"" +
	"w211\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":103,\"text" +
	"s\":[\"104\",\"Rf\",\"Rutherfordium\",\"Transition metal\",\"4\",\"7\"]," +
	"\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}],[\"cre" +
	"ate\",\"w212\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":10" +
	"4,\"texts\":[\"105\",\"Db\",\"Dubnium\",\"Transition metal\",\"5\",\"7\"" +
	"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}],[\"c" +
	"reate\",\"w213\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":" +
	"105,\"texts\":[\"106\",\"Sg\",\"Seaborgium\",\"Transition metal\",\"6\"," +
	"\"7\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}]" +
	",[\"create\",\"w214\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"ind" +
	"ex\":106,\"texts\":[\"107\",\"Bh\",\"Bohrium\",\"Transition metal\",\"7" +
	"\",\"7\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null" +
	"]}],[\"create\",\"w215\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"" +
	"index\":107,\"texts\":[\"108\",\"Hs\",\"Hassium\",\"Transition metal\"," +
	"\"8\",\"7\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,n" +
	"ull]}],[\"create\",\"w216\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\"" +
	",\"index\":108,\"texts\":[\"109\",\"Mt\",\"Meitnerium\",\"Transition met" +
	"al\",\"9\",\"7\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],n" +
	"ull,null]}],[\"create\",\"w217\",\"rwt.widgets.GridItem\",{\"parent\":\"" +
	"w99\",\"index\":109,\"texts\":[\"110\",\"Ds\",\"Darmstadtium\",\"Transit" +
	"ion metal\",\"10\",\"7\"],\"cellBackgrounds\":[null,null,null,[252,175,6" +
	"2,255],null,null]}],[\"create\",\"w218\",\"rwt.widgets.GridItem\",{\"par" +
	"ent\":\"w99\",\"index\":110,\"texts\":[\"111\",\"Rg\",\"Roentgenium\",\"" +
	"Transition metal\",\"11\",\"7\"],\"cellBackgrounds\":[null,null,null,[25" +
	"2,175,62,255],null,null]}],[\"create\",\"w219\",\"rwt.widgets.GridItem\"" +
	",{\"parent\":\"w99\",\"index\":111,\"texts\":[\"112\",\"Uub\",\"Ununbium" +
	"\",\"Transition metal\",\"12\",\"7\"],\"cellBackgrounds\":[null,null,nul" +
	"l,[252,175,62,255],null,null]}],[\"create\",\"w220\",\"rwt.widgets.GridI" +
	"tem\",{\"parent\":\"w99\",\"index\":112,\"texts\":[\"113\",\"Uut\",\"Unu" +
	"ntrium\",\"Poor metal\",\"13\",\"7\"],\"cellBackgrounds\":[null,null,nul" +
	"l,[238,238,236,255],null,null]}],[\"create\",\"w221\",\"rwt.widgets.Grid" +
	"Item\",{\"parent\":\"w99\",\"index\":113,\"texts\":[\"114\",\"Uuq\",\"Un" +
	"unquadium\",\"Poor metal\",\"14\",\"7\"],\"cellBackgrounds\":[null,null," +
	"null,[238,238,236,255],null,null]}],[\"create\",\"w222\",\"rwt.widgets.G" +
	"ridItem\",{\"parent\":\"w99\",\"index\":114,\"texts\":[\"115\",\"Uup\"," +
	"\"Ununpentium\",\"Poor metal\",\"15\",\"7\"],\"cellBackgrounds\":[null,n" +
	"ull,null,[238,238,236,255],null,null]}],[\"create\",\"w223\",\"rwt.widge" +
	"ts.GridItem\",{\"parent\":\"w99\",\"index\":115,\"texts\":[\"116\",\"Uuh" +
	"\",\"Ununhexium\",\"Poor metal\",\"16\",\"7\"],\"cellBackgrounds\":[null" +
	",null,null,[238,238,236,255],null,null]}],[\"create\",\"w224\",\"rwt.wid" +
	"gets.GridItem\",{\"parent\":\"w99\",\"index\":116,\"texts\":[\"117\",\"U" +
	"us\",\"Ununseptium\",\"Halogen\",\"17\",\"7\"],\"cellBackgrounds\":[null" +
	",null,null,[252,233,79,255],null,null]}],[\"create\",\"w225\",\"rwt.widg" +
	"ets.GridItem\",{\"parent\":\"w99\",\"index\":117,\"texts\":[\"118\",\"Uu" +
	"o\",\"Ununoctium\",\"Noble gas\",\"18\",\"7\"],\"cellBackgrounds\":[null" +
	",null,null,[114,159,207,255],null,null]}],[\"create\",\"w226\",\"rwt.wid" +
	"gets.Composite\",{\"parent\":\"w97\",\"style\":[\"BORDER\"],\"bounds\":[" +
	"10,464,988,25],\"children\":[\"w227\"],\"tabIndex\":-1,\"clientArea\":[0" +
	",0,986,23]}],[\"create\",\"w227\",\"rwt.widgets.Label\",{\"parent\":\"w2" +
	"26\",\"style\":[\"NONE\"],\"bounds\":[10,10,966,3],\"tabIndex\":-1,\"tex" +
	"t\":\"Hydrogen (H)\"}],[\"create\",\"w228\",\"rwt.widgets.Label\",{\"par" +
	"ent\":\"w97\",\"style\":[\"WRAP\"],\"bounds\":[10,499,988,16],\"tabIndex" +
	"\":-1,\"foreground\":[150,150,150,255],\"font\":[[\"Verdana\",\"Lucida S" +
	"ans\",\"Arial\",\"Helvetica\",\"sans-serif\"],10,false,false],\"text\":" +
	"\"Shortcuts: [CTRL+F] - Filter | Sort by: [CTRL+R] - Number, [CTRL+Y] - " +
	"Symbol, [CTRL+N] - Name, [CTRL+S] - Series, [CTRL+G] - Group, [CTRL+E] -" +
	" Period\"}],[\"set\",\"w1\",{\"focusControl\":\"w99\"}],[\"call\",\"rwt." +
	"client.BrowserNavigation\",\"addToHistory\",{\"entries\":[[\"tableviewer" +
	"\",\"TableViewer\"]]}]]}"

// JsonValue is any JSON value.
type JsonValue interface {
	IsObject() bool
	IsArray() bool
}

type value struct{}

func (value) IsObject() bool { return false }
func (value) IsArray() bool  { return false }

type JsonArray struct {
	value
	values []JsonValue
}

func (a *JsonArray) IsArray() bool { return true }

func (a *JsonArray) Add(v JsonValue) { a.values = append(a.values, v) }

func (a *JsonArray) Size() int { return len(a.values) }

type JsonLiteral struct {
	value
	text string
}

type JsonNumber struct {
	value
	text string
}

type JsonString struct {
	value
	text string
}

// hashIndexTable finds a name's index by a hash of it, as minimal-json
// does: 32 slots, each the index plus one, 0 for empty.
type hashIndexTable [32]int32

func (t *hashIndexTable) add(name string, index int32) {
	slot := hashSlotFor(name)
	if index < 0xff {
		t[slot] = (index + 1) & 0xff
	} else {
		t[slot] = 0
	}
}

func (t *hashIndexTable) get(name string) int32 {
	return (t[hashSlotFor(name)] & 0xff) - 1
}

// Not a proper hash, but sufficient for the benchmark, and very portable.
func hashSlotFor(name string) int32 {
	return int32(len(name)) * 1402589 & 31
}

type JsonObject struct {
	value
	names  []string
	values []JsonValue
	table  hashIndexTable
}

func (o *JsonObject) IsObject() bool { return true }

func (o *JsonObject) Add(name string, v JsonValue) {
	o.table.add(name, int32(len(o.names)))
	o.names = append(o.names, name)
	o.values = append(o.values, v)
}

func (o *JsonObject) Get(name string) JsonValue {
	index := o.table.get(name)
	if index != -1 && o.names[index] == name {
		return o.values[index]
	}
	panic("not yet implemented, not relevant for the benchmark")
}

// ParseError says what the parser expected and where.
type ParseError struct {
	Message      string
	Line, Column int
}

func (e *ParseError) Error() string {
	return fmt.Sprintf("%s at %d:%d", e.Message, e.Line, e.Column)
}

type parser struct {
	input         string
	index         int
	line, column  int
	current       int // the byte at index, or -1 at the end
	captureBuffer []byte
	captureStart  int
}

// Parse reads the JSON document in input.
func Parse(input string) (result JsonValue, err error) {
	p := &parser{input: input, index: -1, line: 1}
	defer func() {
		if r := recover(); r != nil {
			e, ok := r.(*ParseError)
			if !ok {
				panic(r)
			}
			err = e
		}
	}()
	p.read()
	p.skipWhiteSpace()
	result = p.readValue()
	p.skipWhiteSpace()
	if p.current != -1 {
		panic(p.error("Unexpected character"))
	}
	return result, nil
}

func (p *parser) readValue() JsonValue {
	switch p.current {
	case 'n':
		return p.readNull()
	case 't':
		return p.readTrue()
	case 'f':
		return p.readFalse()
	case '"':
		return &JsonString{text: p.readStringInternal()}
	case '[':
		return p.readArray()
	case '{':
		return p.readObject()
	case '-', '0', '1', '2', '3', '4', '5', '6', '7', '8', '9':
		return p.readNumber()
	}
	panic(p.expected("value"))
}

func (p *parser) readObject() JsonValue {
	p.read()
	object := &JsonObject{}
	p.skipWhiteSpace()
	if p.readChar('}') {
		return object
	}
	for {
		p.skipWhiteSpace()
		name := p.readName()
		p.skipWhiteSpace()
		if !p.readChar(':') {
			panic(p.expected("':'"))
		}
		p.skipWhiteSpace()
		object.Add(name, p.readValue())
		p.skipWhiteSpace()
		if !p.readChar(',') {
			break
		}
	}
	if !p.readChar('}') {
		panic(p.expected("',' or '}'"))
	}
	return object
}

func (p *parser) readName() string {
	if p.current != '"' {
		panic(p.expected("name"))
	}
	return p.readStringInternal()
}

func (p *parser) readArray() JsonValue {
	p.read()
	array := &JsonArray{}
	p.skipWhiteSpace()
	if p.readChar(']') {
		return array
	}
	for {
		p.skipWhiteSpace()
		array.Add(p.readValue())
		p.skipWhiteSpace()
		if !p.readChar(',') {
			break
		}
	}
	if !p.readChar(']') {
		panic(p.expected("',' or ']'"))
	}
	return array
}

func (p *parser) readNull() JsonValue {
	p.read()
	p.readRequiredChar('u')
	p.readRequiredChar('l')
	p.readRequiredChar('l')
	return &JsonLiteral{text: "null"}
}

func (p *parser) readTrue() JsonValue {
	p.read()
	p.readRequiredChar('r')
	p.readRequiredChar('u')
	p.readRequiredChar('e')
	return &JsonLiteral{text: "true"}
}

func (p *parser) readFalse() JsonValue {
	p.read()
	p.readRequiredChar('a')
	p.readRequiredChar('l')
	p.readRequiredChar('s')
	p.readRequiredChar('e')
	return &JsonLiteral{text: "false"}
}

func (p *parser) readRequiredChar(ch int) {
	if !p.readChar(ch) {
		panic(p.expected("'" + string(rune(ch)) + "'"))
	}
}

func (p *parser) readStringInternal() string {
	p.read()
	p.startCapture()
	for p.current != '"' {
		switch p.current {
		case '\\':
			p.pauseCapture()
			p.readEscape()
			p.startCapture()
		case -1:
			panic(p.expected("'\"'"))
		default:
			p.read()
		}
	}
	s := p.endCapture()
	p.read()
	return s
}

func (p *parser) readEscape() {
	p.read()
	var c byte
	switch p.current {
	case '"', '/', '\\':
		c = byte(p.current)
	case 'b':
		c = '\b'
	case 'f':
		c = '\f'
	case 'n':
		c = '\n'
	case 'r':
		c = '\r'
	case 't':
		c = '\t'
	default:
		panic(p.expected("valid escape sequence"))
	}
	p.captureBuffer = append(p.captureBuffer, c)
	p.read()
}

func (p *parser) readNumber() JsonValue {
	p.startCapture()
	p.readChar('-')
	firstDigit := p.current
	if !p.readDigit() {
		panic(p.expected("digit"))
	}
	if firstDigit != '0' {
		for p.readDigit() {
		}
	}
	p.readFraction()
	p.readExponent()
	return &JsonNumber{text: p.endCapture()}
}

func (p *parser) readFraction() bool {
	if !p.readChar('.') {
		return false
	}
	if !p.readDigit() {
		panic(p.expected("digit"))
	}
	for p.readDigit() {
	}
	return true
}

func (p *parser) readExponent() bool {
	if !p.readChar('e') && !p.readChar('E') {
		return false
	}
	if !p.readChar('+') {
		p.readChar('-')
	}
	if !p.readDigit() {
		panic(p.expected("digit"))
	}
	for p.readDigit() {
	}
	return true
}

func (p *parser) readChar(ch int) bool {
	if p.current != ch {
		return false
	}
	p.read()
	return true
}

func (p *parser) readDigit() bool {
	if !p.isDigit() {
		return false
	}
	p.read()
	return true
}

func (p *parser) skipWhiteSpace() {
	for p.isWhiteSpace() {
		p.read()
	}
}

func (p *parser) read() {
	if p.current == '\n' {
		p.line++
		p.column = 0
	}
	p.index++
	if p.index < len(p.input) {
		p.current = int(p.input[p.index])
	} else {
		p.current = -1
	}
}

func (p *parser) startCapture() { p.captureStart = p.index }

// captureEnd is the end of the captured text, past its last byte.
func (p *parser) captureEnd() int { return min(p.index, len(p.input)) }

func (p *parser) pauseCapture() {
	p.captureBuffer = append(p.captureBuffer, p.input[p.captureStart:p.captureEnd()]...)
}

func (p *parser) endCapture() string {
	end := p.captureEnd()
	if len(p.captureBuffer) == 0 {
		return p.input[p.captureStart:end]
	}
	p.captureBuffer = append(p.captureBuffer, p.input[p.captureStart:end]...)
	captured := string(p.captureBuffer)
	p.captureBuffer = p.captureBuffer[:0]
	return captured
}

func (p *parser) expected(expected string) *ParseError {
	if p.current == -1 {
		return p.error("Unexpected end of input")
	}
	return p.error("Expected " + expected)
}

func (p *parser) error(message string) *ParseError {
	return &ParseError{message, p.line, p.column - 1}
}

func (p *parser) isWhiteSpace() bool {
	c := p.current
	return c == ' ' || c == '\t' || c == '\n' || c == '\r'
}

func (p *parser) isDigit() bool { return p.current >= '0' && p.current <= '9' }

// operations is how many operations the document has, or -1 if it is not
// what the benchmark expects.
func operations(result JsonValue) int {
	if !result.IsObject() {
		return -1
	}
	object := result.(*JsonObject)
	if !object.Get("head").IsObject() {
		return -1
	}
	if !object.Get("operations").IsArray() {
		return -1
	}
	operations := object.Get("operations").(*JsonArray)
	if operations.Size() != 156 {
		return -1
	}
	return operations.Size()
}

// document is the document with n for its request counter in place of
// AWFY's 4.
func document(n int) string {
	const counterPrefix = "{\"head\":{\"requestCounter\":"
	afterCounter := rapBenchmarkMinified[len(counterPrefix)+1:]
	return counterPrefix + strconv.Itoa(n) + afterCounter
}

func main() {
	parses := 0
	if len(os.Args) > 1 {
		parses, _ = strconv.Atoi(os.Args[1])
	}
	if parses <= 0 {
		fmt.Fprintln(os.Stderr, "usage: json NUMBER-OF-PARSES")
		os.Exit(2)
	}
	count := 0
	for i := 1; i <= parses; i++ {
		result, err := Parse(document(i))
		if err != nil {
			fmt.Println(err)
			os.Exit(1)
		}
		count = operations(result)
		if count < 0 {
			fmt.Println("not the expected content")
			os.Exit(1)
		}
	}
	fmt.Printf("%d parses\n", parses)
	fmt.Printf("%d operations, as expected\n", count)
}
