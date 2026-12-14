// Json: parse a 25 KB JSON document N times into a tree of values, one
// character at a time, and check that each has the expected content.
// A C translation of Are We Fast Yet's benchmarks/C++/src/json.h (MIT,
// Stefan Marr; its values follow the minimal-json library, MIT, EclipseSource),
// changed to take its number of parses as an argument and to parse the
// document with the parse's number for its request counter, which Faun would
// otherwise parse once, as a constant. The character being read is a byte
// where AWFY holds a one-character string, the literals carry no text, and a
// parse error is reported and ends the program, where AWFY throws.
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// The document AWFY parses, 25,820 bytes of a RAP web client's protocol.
static const char rap_benchmark_minified[] =
    "{\"head\":{\"requestCounter\":4},\"operations\":[[\"destroy\",\"w54\"],["
    "\"set\",\"w2\",{\"activeControl\":\"w99\"}],[\"set\",\"w21\",{\"customVa"
    "riant\":\"variant_navigation\"}],[\"set\",\"w28\",{\"customVariant\":\"v"
    "ariant_selected\"}],[\"set\",\"w53\",{\"children\":[\"w95\"]}],[\"create"
    "\",\"w95\",\"rwt.widgets.Composite\",{\"parent\":\"w53\",\"style\":[\"NO"
    "NE\"],\"bounds\":[0,0,1008,586],\"children\":[\"w96\",\"w97\"],\"tabInde"
    "x\":-1,\"clientArea\":[0,0,1008,586]}],[\"create\",\"w96\",\"rwt.widgets"
    ".Label\",{\"parent\":\"w95\",\"style\":[\"NONE\"],\"bounds\":[10,30,112,"
    "26],\"tabIndex\":-1,\"customVariant\":\"variant_pageHeadline\",\"text\":"
    "\"TableViewer\"}],[\"create\",\"w97\",\"rwt.widgets.Composite\",{\"paren"
    "t\":\"w95\",\"style\":[\"NONE\"],\"bounds\":[0,61,1008,525],\"children\""
    ":[\"w98\",\"w99\",\"w226\",\"w228\"],\"tabIndex\":-1,\"clientArea\":[0,0"
    ",1008,525]}],[\"create\",\"w98\",\"rwt.widgets.Text\",{\"parent\":\"w97"
    "\",\"style\":[\"LEFT\",\"SINGLE\",\"BORDER\"],\"bounds\":[10,10,988,32],"
    "\"tabIndex\":22,\"activeKeys\":[\"#13\",\"#27\",\"#40\"]}],[\"listen\","
    "\"w98\",{\"KeyDown\":true,\"Modify\":true}],[\"create\",\"w99\",\"rwt.wi"
    "dgets.Grid\",{\"parent\":\"w97\",\"style\":[\"SINGLE\",\"BORDER\"],\"app"
    "earance\":\"table\",\"indentionWidth\":0,\"treeColumn\":-1,\"markupEnabl"
    "ed\":false}],[\"create\",\"w100\",\"rwt.widgets.ScrollBar\",{\"parent\":"
    "\"w99\",\"style\":[\"HORIZONTAL\"]}],[\"create\",\"w101\",\"rwt.widgets."
    "ScrollBar\",{\"parent\":\"w99\",\"style\":[\"VERTICAL\"]}],[\"set\",\"w9"
    "9\",{\"bounds\":[10,52,988,402],\"children\":[],\"tabIndex\":23,\"active"
    "Keys\":[\"CTRL+#70\",\"CTRL+#78\",\"CTRL+#82\",\"CTRL+#89\",\"CTRL+#83\""
    ",\"CTRL+#71\",\"CTRL+#69\"],\"cancelKeys\":[\"CTRL+#70\",\"CTRL+#78\",\""
    "CTRL+#82\",\"CTRL+#89\",\"CTRL+#83\",\"CTRL+#71\",\"CTRL+#69\"]}],[\"lis"
    "ten\",\"w99\",{\"MouseDown\":true,\"MouseUp\":true,\"MouseDoubleClick\":"
    "true,\"KeyDown\":true}],[\"set\",\"w99\",{\"itemCount\":118,\"itemHeight"
    "\":28,\"itemMetrics\":[[0,0,50,3,0,3,44],[1,50,50,53,0,53,44],[2,100,140"
    ",103,0,103,134],[3,240,180,243,0,243,174],[4,420,50,423,0,423,44],[5,470"
    ",50,473,0,473,44]],\"columnCount\":6,\"headerHeight\":35,\"headerVisible"
    "\":true,\"linesVisible\":true,\"focusItem\":\"w108\",\"selection\":[\"w1"
    "08\"]}],[\"listen\",\"w99\",{\"Selection\":true,\"DefaultSelection\":tru"
    "e}],[\"set\",\"w99\",{\"enableCellToolTip\":true}],[\"listen\",\"w100\","
    "{\"Selection\":true}],[\"set\",\"w101\",{\"visibility\":true}],[\"listen"
    "\",\"w101\",{\"Selection\":true}],[\"create\",\"w102\",\"rwt.widgets.Gri"
    "dColumn\",{\"parent\":\"w99\",\"text\":\"Nr.\",\"width\":50,\"moveable\""
    ":true}],[\"listen\",\"w102\",{\"Selection\":true}],[\"create\",\"w103\","
    "\"rwt.widgets.GridColumn\",{\"parent\":\"w99\",\"text\":\"Sym.\",\"index"
    "\":1,\"left\":50,\"width\":50,\"moveable\":true}],[\"listen\",\"w103\",{"
    "\"Selection\":true}],[\"create\",\"w104\",\"rwt.widgets.GridColumn\",{\""
    "parent\":\"w99\",\"text\":\"Name\",\"index\":2,\"left\":100,\"width\":14"
    "0,\"moveable\":true}],[\"listen\",\"w104\",{\"Selection\":true}],[\"crea"
    "te\",\"w105\",\"rwt.widgets.GridColumn\",{\"parent\":\"w99\",\"text\":\""
    "Series\",\"index\":3,\"left\":240,\"width\":180,\"moveable\":true}],[\"l"
    "isten\",\"w105\",{\"Selection\":true}],[\"create\",\"w106\",\"rwt.widget"
    "s.GridColumn\",{\"parent\":\"w99\",\"text\":\"Group\",\"index\":4,\"left"
    "\":420,\"width\":50,\"moveable\":true}],[\"listen\",\"w106\",{\"Selectio"
    "n\":true}],[\"create\",\"w107\",\"rwt.widgets.GridColumn\",{\"parent\":"
    "\"w99\",\"text\":\"Period\",\"index\":5,\"left\":470,\"width\":50,\"move"
    "able\":true}],[\"listen\",\"w107\",{\"Selection\":true}],[\"create\",\"w"
    "108\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":0,\"texts\""
    ":[\"1\",\"H\",\"Hydrogen\",\"Nonmetal\",\"1\",\"1\"],\"cellBackgrounds\""
    ":[null,null,null,[138,226,52,255],null,null]}],[\"create\",\"w109\",\"rw"
    "t.widgets.GridItem\",{\"parent\":\"w99\",\"index\":1,\"texts\":[\"2\",\""
    "He\",\"Helium\",\"Noble gas\",\"18\",\"1\"],\"cellBackgrounds\":[null,nu"
    "ll,null,[114,159,207,255],null,null]}],[\"create\",\"w110\",\"rwt.widget"
    "s.GridItem\",{\"parent\":\"w99\",\"index\":2,\"texts\":[\"3\",\"Li\",\"L"
    "ithium\",\"Alkali metal\",\"1\",\"2\"],\"cellBackgrounds\":[null,null,nu"
    "ll,[239,41,41,255],null,null]}],[\"create\",\"w111\",\"rwt.widgets.GridI"
    "tem\",{\"parent\":\"w99\",\"index\":3,\"texts\":[\"4\",\"Be\",\"Berylliu"
    "m\",\"Alkaline earth metal\",\"2\",\"2\"],\"cellBackgrounds\":[null,null"
    ",null,[233,185,110,255],null,null]}],[\"create\",\"w112\",\"rwt.widgets."
    "GridItem\",{\"parent\":\"w99\",\"index\":4,\"texts\":[\"5\",\"B\",\"Boro"
    "n\",\"Metalloid\",\"13\",\"2\"],\"cellBackgrounds\":[null,null,null,[156"
    ",159,153,255],null,null]}],[\"create\",\"w113\",\"rwt.widgets.GridItem\""
    ",{\"parent\":\"w99\",\"index\":5,\"texts\":[\"6\",\"C\",\"Carbon\",\"Non"
    "metal\",\"14\",\"2\"],\"cellBackgrounds\":[null,null,null,[138,226,52,25"
    "5],null,null]}],[\"create\",\"w114\",\"rwt.widgets.GridItem\",{\"parent"
    "\":\"w99\",\"index\":6,\"texts\":[\"7\",\"N\",\"Nitrogen\",\"Nonmetal\","
    "\"15\",\"2\"],\"cellBackgrounds\":[null,null,null,[138,226,52,255],null,"
    "null]}],[\"create\",\"w115\",\"rwt.widgets.GridItem\",{\"parent\":\"w99"
    "\",\"index\":7,\"texts\":[\"8\",\"O\",\"Oxygen\",\"Nonmetal\",\"16\",\"2"
    "\"],\"cellBackgrounds\":[null,null,null,[138,226,52,255],null,null]}],["
    "\"create\",\"w116\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index"
    "\":8,\"texts\":[\"9\",\"F\",\"Fluorine\",\"Halogen\",\"17\",\"2\"],\"cel"
    "lBackgrounds\":[null,null,null,[252,233,79,255],null,null]}],[\"create\""
    ",\"w117\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":9,\"tex"
    "ts\":[\"10\",\"Ne\",\"Neon\",\"Noble gas\",\"18\",\"2\"],\"cellBackgroun"
    "ds\":[null,null,null,[114,159,207,255],null,null]}],[\"create\",\"w118\""
    ",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":10,\"texts\":[\""
    "11\",\"Na\",\"Sodium\",\"Alkali metal\",\"1\",\"3\"],\"cellBackgrounds\""
    ":[null,null,null,[239,41,41,255],null,null]}],[\"create\",\"w119\",\"rwt"
    ".widgets.GridItem\",{\"parent\":\"w99\",\"index\":11,\"texts\":[\"12\","
    "\"Mg\",\"Magnesium\",\"Alkaline earth metal\",\"2\",\"3\"],\"cellBackgro"
    "unds\":[null,null,null,[233,185,110,255],null,null]}],[\"create\",\"w120"
    "\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":12,\"texts\":["
    "\"13\",\"Al\",\"Aluminium\",\"Poor metal\",\"13\",\"3\"],\"cellBackgroun"
    "ds\":[null,null,null,[238,238,236,255],null,null]}],[\"create\",\"w121\""
    ",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":13,\"texts\":[\""
    "14\",\"Si\",\"Silicon\",\"Metalloid\",\"14\",\"3\"],\"cellBackgrounds\":"
    "[null,null,null,[156,159,153,255],null,null]}],[\"create\",\"w122\",\"rw"
    "t.widgets.GridItem\",{\"parent\":\"w99\",\"index\":14,\"texts\":[\"15\","
    "\"P\",\"Phosphorus\",\"Nonmetal\",\"15\",\"3\"],\"cellBackgrounds\":[nul"
    "l,null,null,[138,226,52,255],null,null]}],[\"create\",\"w123\",\"rwt.wid"
    "gets.GridItem\",{\"parent\":\"w99\",\"index\":15,\"texts\":[\"16\",\"S\""
    ",\"Sulfur\",\"Nonmetal\",\"16\",\"3\"],\"cellBackgrounds\":[null,null,nu"
    "ll,[138,226,52,255],null,null]}],[\"create\",\"w124\",\"rwt.widgets.Grid"
    "Item\",{\"parent\":\"w99\",\"index\":16,\"texts\":[\"17\",\"Cl\",\"Chlor"
    "ine\",\"Halogen\",\"17\",\"3\"],\"cellBackgrounds\":[null,null,null,[252"
    ",233,79,255],null,null]}],[\"create\",\"w125\",\"rwt.widgets.GridItem\","
    "{\"parent\":\"w99\",\"index\":17,\"texts\":[\"18\",\"Ar\",\"Argon\",\"No"
    "ble gas\",\"18\",\"3\"],\"cellBackgrounds\":[null,null,null,[114,159,207"
    ",255],null,null]}],[\"create\",\"w126\",\"rwt.widgets.GridItem\",{\"pare"
    "nt\":\"w99\",\"index\":18,\"texts\":[\"19\",\"K\",\"Potassium\",\"Alkali"
    " metal\",\"1\",\"4\"],\"cellBackgrounds\":[null,null,null,[239,41,41,255"
    "],null,null]}],[\"create\",\"w127\",\"rwt.widgets.GridItem\",{\"parent\""
    ":\"w99\",\"index\":19,\"texts\":[\"20\",\"Ca\",\"Calcium\",\"Alkaline ea"
    "rth metal\",\"2\",\"4\"],\"cellBackgrounds\":[null,null,null,[233,185,11"
    "0,255],null,null]}],[\"create\",\"w128\",\"rwt.widgets.GridItem\",{\"par"
    "ent\":\"w99\",\"index\":20,\"texts\":[\"21\",\"Sc\",\"Scandium\",\"Trans"
    "ition metal\",\"3\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175,"
    "62,255],null,null]}],[\"create\",\"w129\",\"rwt.widgets.GridItem\",{\"pa"
    "rent\":\"w99\",\"index\":21,\"texts\":[\"22\",\"Ti\",\"Titanium\",\"Tran"
    "sition metal\",\"4\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175"
    ",62,255],null,null]}],[\"create\",\"w130\",\"rwt.widgets.GridItem\",{\"p"
    "arent\":\"w99\",\"index\":22,\"texts\":[\"23\",\"V\",\"Vanadium\",\"Tran"
    "sition metal\",\"5\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175"
    ",62,255],null,null]}],[\"create\",\"w131\",\"rwt.widgets.GridItem\",{\"p"
    "arent\":\"w99\",\"index\":23,\"texts\":[\"24\",\"Cr\",\"Chromium\",\"Tra"
    "nsition metal\",\"6\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,17"
    "5,62,255],null,null]}],[\"create\",\"w132\",\"rwt.widgets.GridItem\",{\""
    "parent\":\"w99\",\"index\":24,\"texts\":[\"25\",\"Mn\",\"Manganese\",\"T"
    "ransition metal\",\"7\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,"
    "175,62,255],null,null]}],[\"create\",\"w133\",\"rwt.widgets.GridItem\",{"
    "\"parent\":\"w99\",\"index\":25,\"texts\":[\"26\",\"Fe\",\"Iron\",\"Tran"
    "sition metal\",\"8\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175"
    ",62,255],null,null]}],[\"create\",\"w134\",\"rwt.widgets.GridItem\",{\"p"
    "arent\":\"w99\",\"index\":26,\"texts\":[\"27\",\"Co\",\"Cobalt\",\"Trans"
    "ition metal\",\"9\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175,"
    "62,255],null,null]}],[\"create\",\"w135\",\"rwt.widgets.GridItem\",{\"pa"
    "rent\":\"w99\",\"index\":27,\"texts\":[\"28\",\"Ni\",\"Nickel\",\"Transi"
    "tion metal\",\"10\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175,"
    "62,255],null,null]}],[\"create\",\"w136\",\"rwt.widgets.GridItem\",{\"pa"
    "rent\":\"w99\",\"index\":28,\"texts\":[\"29\",\"Cu\",\"Copper\",\"Transi"
    "tion metal\",\"11\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175,"
    "62,255],null,null]}],[\"create\",\"w137\",\"rwt.widgets.GridItem\",{\"pa"
    "rent\":\"w99\",\"index\":29,\"texts\":[\"30\",\"Zn\",\"Zinc\",\"Transiti"
    "on metal\",\"12\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175,62"
    ",255],null,null]}],[\"create\",\"w138\",\"rwt.widgets.GridItem\",{\"pare"
    "nt\":\"w99\",\"index\":30,\"texts\":[\"31\",\"Ga\",\"Gallium\",\"Poor me"
    "tal\",\"13\",\"4\"],\"cellBackgrounds\":[null,null,null,[238,238,236,255"
    "],null,null]}],[\"create\",\"w139\",\"rwt.widgets.GridItem\",{\"parent\""
    ":\"w99\",\"index\":31,\"texts\":[\"32\",\"Ge\",\"Germanium\",\"Metalloid"
    "\",\"14\",\"4\"],\"cellBackgrounds\":[null,null,null,[156,159,153,255],n"
    "ull,null]}],[\"create\",\"w140\",\"rwt.widgets.GridItem\",{\"parent\":\""
    "w99\",\"index\":32,\"texts\":[\"33\",\"As\",\"Arsenic\",\"Metalloid\",\""
    "15\",\"4\"],\"cellBackgrounds\":[null,null,null,[156,159,153,255],null,n"
    "ull]}],[\"create\",\"w141\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\""
    ",\"index\":33,\"texts\":[\"34\",\"Se\",\"Selenium\",\"Nonmetal\",\"16\","
    "\"4\"],\"cellBackgrounds\":[null,null,null,[138,226,52,255],null,null]}]"
    ",[\"create\",\"w142\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"ind"
    "ex\":34,\"texts\":[\"35\",\"Br\",\"Bromine\",\"Halogen\",\"17\",\"4\"],"
    "\"cellBackgrounds\":[null,null,null,[252,233,79,255],null,null]}],[\"cre"
    "ate\",\"w143\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":35"
    ",\"texts\":[\"36\",\"Kr\",\"Krypton\",\"Noble gas\",\"18\",\"4\"],\"cell"
    "Backgrounds\":[null,null,null,[114,159,207,255],null,null]}],[\"create\""
    ",\"w144\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":36,\"te"
    "xts\":[\"37\",\"Rb\",\"Rubidium\",\"Alkali metal\",\"1\",\"5\"],\"cellBa"
    "ckgrounds\":[null,null,null,[239,41,41,255],null,null]}],[\"create\",\"w"
    "145\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":37,\"texts"
    "\":[\"38\",\"Sr\",\"Strontium\",\"Alkaline earth metal\",\"2\",\"5\"],\""
    "cellBackgrounds\":[null,null,null,[233,185,110,255],null,null]}],[\"crea"
    "te\",\"w146\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":38,"
    "\"texts\":[\"39\",\"Y\",\"Yttrium\",\"Transition metal\",\"3\",\"5\"],\""
    "cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}],[\"creat"
    "e\",\"w147\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":39,"
    "\"texts\":[\"40\",\"Zr\",\"Zirconium\",\"Transition metal\",\"4\",\"5\"]"
    ",\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}],[\"cr"
    "eate\",\"w148\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":4"
    "0,\"texts\":[\"41\",\"Nb\",\"Niobium\",\"Transition metal\",\"5\",\"5\"]"
    ",\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}],[\"cr"
    "eate\",\"w149\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":4"
    "1,\"texts\":[\"42\",\"Mo\",\"Molybdenum\",\"Transition metal\",\"6\",\"5"
    "\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}],["
    "\"create\",\"w150\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index"
    "\":42,\"texts\":[\"43\",\"Tc\",\"Technetium\",\"Transition metal\",\"7\""
    ",\"5\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}"
    "],[\"create\",\"w151\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"in"
    "dex\":43,\"texts\":[\"44\",\"Ru\",\"Ruthenium\",\"Transition metal\",\"8"
    "\",\"5\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null"
    "]}],[\"create\",\"w152\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\""
    "index\":44,\"texts\":[\"45\",\"Rh\",\"Rhodium\",\"Transition metal\",\"9"
    "\",\"5\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null"
    "]}],[\"create\",\"w153\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\""
    "index\":45,\"texts\":[\"46\",\"Pd\",\"Palladium\",\"Transition metal\","
    "\"10\",\"5\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,"
    "null]}],[\"create\",\"w154\",\"rwt.widgets.GridItem\",{\"parent\":\"w99"
    "\",\"index\":46,\"texts\":[\"47\",\"Ag\",\"Silver\",\"Transition metal\""
    ",\"11\",\"5\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null"
    ",null]}],[\"create\",\"w155\",\"rwt.widgets.GridItem\",{\"parent\":\"w99"
    "\",\"index\":47,\"texts\":[\"48\",\"Cd\",\"Cadmium\",\"Transition metal"
    "\",\"12\",\"5\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],nu"
    "ll,null]}],[\"create\",\"w156\",\"rwt.widgets.GridItem\",{\"parent\":\"w"
    "99\",\"index\":48,\"texts\":[\"49\",\"In\",\"Indium\",\"Poor metal\",\"1"
    "3\",\"5\"],\"cellBackgrounds\":[null,null,null,[238,238,236,255],null,nu"
    "ll]}],[\"create\",\"w157\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\","
    "\"index\":49,\"texts\":[\"50\",\"Sn\",\"Tin\",\"Poor metal\",\"14\",\"5"
    "\"],\"cellBackgrounds\":[null,null,null,[238,238,236,255],null,null]}],["
    "\"create\",\"w158\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index"
    "\":50,\"texts\":[\"51\",\"Sb\",\"Antimony\",\"Metalloid\",\"15\",\"5\"],"
    "\"cellBackgrounds\":[null,null,null,[156,159,153,255],null,null]}],[\"cr"
    "eate\",\"w159\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":5"
    "1,\"texts\":[\"52\",\"Te\",\"Tellurium\",\"Metalloid\",\"16\",\"5\"],\"c"
    "ellBackgrounds\":[null,null,null,[156,159,153,255],null,null]}],[\"creat"
    "e\",\"w160\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":52,"
    "\"texts\":[\"53\",\"I\",\"Iodine\",\"Halogen\",\"17\",\"5\"],\"cellBackg"
    "rounds\":[null,null,null,[252,233,79,255],null,null]}],[\"create\",\"w16"
    "1\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":53,\"texts\":"
    "[\"54\",\"Xe\",\"Xenon\",\"Noble gas\",\"18\",\"5\"],\"cellBackgrounds\""
    ":[null,null,null,[114,159,207,255],null,null]}],[\"create\",\"w162\",\"r"
    "wt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":54,\"texts\":[\"55\""
    ",\"Cs\",\"Caesium\",\"Alkali metal\",\"1\",\"6\"],\"cellBackgrounds\":[n"
    "ull,null,null,[239,41,41,255],null,null]}],[\"create\",\"w163\",\"rwt.wi"
    "dgets.GridItem\",{\"parent\":\"w99\",\"index\":55,\"texts\":[\"56\",\"Ba"
    "\",\"Barium\",\"Alkaline earth metal\",\"2\",\"6\"],\"cellBackgrounds\":"
    "[null,null,null,[233,185,110,255],null,null]}],[\"create\",\"w164\",\"rw"
    "t.widgets.GridItem\",{\"parent\":\"w99\",\"index\":56,\"texts\":[\"57\","
    "\"La\",\"Lanthanum\",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[nu"
    "ll,null,null,[173,127,168,255],null,null]}],[\"create\",\"w165\",\"rwt.w"
    "idgets.GridItem\",{\"parent\":\"w99\",\"index\":57,\"texts\":[\"58\",\"C"
    "e\",\"Cerium\",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,nul"
    "l,null,[173,127,168,255],null,null]}],[\"create\",\"w166\",\"rwt.widgets"
    ".GridItem\",{\"parent\":\"w99\",\"index\":58,\"texts\":[\"59\",\"Pr\",\""
    "Praseodymium\",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,nul"
    "l,null,[173,127,168,255],null,null]}],[\"create\",\"w167\",\"rwt.widgets"
    ".GridItem\",{\"parent\":\"w99\",\"index\":59,\"texts\":[\"60\",\"Nd\",\""
    "Neodymium\",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,n"
    "ull,[173,127,168,255],null,null]}],[\"create\",\"w168\",\"rwt.widgets.Gr"
    "idItem\",{\"parent\":\"w99\",\"index\":60,\"texts\":[\"61\",\"Pm\",\"Pro"
    "methium\",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,nul"
    "l,[173,127,168,255],null,null]}],[\"create\",\"w169\",\"rwt.widgets.Grid"
    "Item\",{\"parent\":\"w99\",\"index\":61,\"texts\":[\"62\",\"Sm\",\"Samar"
    "ium\",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,null,[1"
    "73,127,168,255],null,null]}],[\"create\",\"w170\",\"rwt.widgets.GridItem"
    "\",{\"parent\":\"w99\",\"index\":62,\"texts\":[\"63\",\"Eu\",\"Europium"
    "\",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,null,[173,"
    "127,168,255],null,null]}],[\"create\",\"w171\",\"rwt.widgets.GridItem\","
    "{\"parent\":\"w99\",\"index\":63,\"texts\":[\"64\",\"Gd\",\"Gadolinium\""
    ",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,null,[173,12"
    "7,168,255],null,null]}],[\"create\",\"w172\",\"rwt.widgets.GridItem\",{"
    "\"parent\":\"w99\",\"index\":64,\"texts\":[\"65\",\"Tb\",\"Terbium\",\"L"
    "anthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,null,[173,127,16"
    "8,255],null,null]}],[\"create\",\"w173\",\"rwt.widgets.GridItem\",{\"par"
    "ent\":\"w99\",\"index\":65,\"texts\":[\"66\",\"Dy\",\"Dysprosium\",\"Lan"
    "thanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,null,[173,127,168,"
    "255],null,null]}],[\"create\",\"w174\",\"rwt.widgets.GridItem\",{\"paren"
    "t\":\"w99\",\"index\":66,\"texts\":[\"67\",\"Ho\",\"Holmium\",\"Lanthani"
    "de\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],"
    "null,null]}],[\"create\",\"w175\",\"rwt.widgets.GridItem\",{\"parent\":"
    "\"w99\",\"index\":67,\"texts\":[\"68\",\"Er\",\"Erbium\",\"Lanthanide\","
    "\"3\",\"6\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,"
    "null]}],[\"create\",\"w176\",\"rwt.widgets.GridItem\",{\"parent\":\"w99"
    "\",\"index\":68,\"texts\":[\"69\",\"Tm\",\"Thulium\",\"Lanthanide\",\"3"
    "\",\"6\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,nul"
    "l]}],[\"create\",\"w177\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\","
    "\"index\":69,\"texts\":[\"70\",\"Yb\",\"Ytterbium\",\"Lanthanide\",\"3\""
    ",\"6\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,null]"
    "}],[\"create\",\"w178\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"i"
    "ndex\":70,\"texts\":[\"71\",\"Lu\",\"Lutetium\",\"Lanthanide\",\"3\",\"6"
    "\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,null]}],["
    "\"create\",\"w179\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index"
    "\":71,\"texts\":[\"72\",\"Hf\",\"Hafnium\",\"Transition metal\",\"4\",\""
    "6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}],["
    "\"create\",\"w180\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index"
    "\":72,\"texts\":[\"73\",\"Ta\",\"Tantalum\",\"Transition metal\",\"5\","
    "\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}]"
    ",[\"create\",\"w181\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"ind"
    "ex\":73,\"texts\":[\"74\",\"W\",\"Tungsten\",\"Transition metal\",\"6\","
    "\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}]"
    ",[\"create\",\"w182\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"ind"
    "ex\":74,\"texts\":[\"75\",\"Re\",\"Rhenium\",\"Transition metal\",\"7\","
    "\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}]"
    ",[\"create\",\"w183\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"ind"
    "ex\":75,\"texts\":[\"76\",\"Os\",\"Osmium\",\"Transition metal\",\"8\","
    "\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}]"
    ",[\"create\",\"w184\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"ind"
    "ex\":76,\"texts\":[\"77\",\"Ir\",\"Iridium\",\"Transition metal\",\"9\","
    "\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}]"
    ",[\"create\",\"w185\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"ind"
    "ex\":77,\"texts\":[\"78\",\"Pt\",\"Platinum\",\"Transition metal\",\"10"
    "\",\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null"
    "]}],[\"create\",\"w186\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\""
    "index\":78,\"texts\":[\"79\",\"Au\",\"Gold\",\"Transition metal\",\"11\""
    ",\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}"
    "],[\"create\",\"w187\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"in"
    "dex\":79,\"texts\":[\"80\",\"Hg\",\"Mercury\",\"Transition metal\",\"12"
    "\",\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null"
    "]}],[\"create\",\"w188\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\""
    "index\":80,\"texts\":[\"81\",\"Tl\",\"Thallium\",\"Poor metal\",\"13\","
    "\"6\"],\"cellBackgrounds\":[null,null,null,[238,238,236,255],null,null]}"
    "],[\"create\",\"w189\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"in"
    "dex\":81,\"texts\":[\"82\",\"Pb\",\"Lead\",\"Poor metal\",\"14\",\"6\"],"
    "\"cellBackgrounds\":[null,null,null,[238,238,236,255],null,null]}],[\"cr"
    "eate\",\"w190\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":8"
    "2,\"texts\":[\"83\",\"Bi\",\"Bismuth\",\"Poor metal\",\"15\",\"6\"],\"ce"
    "llBackgrounds\":[null,null,null,[238,238,236,255],null,null]}],[\"create"
    "\",\"w191\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":83,\""
    "texts\":[\"84\",\"Po\",\"Polonium\",\"Metalloid\",\"16\",\"6\"],\"cellBa"
    "ckgrounds\":[null,null,null,[156,159,153,255],null,null]}],[\"create\","
    "\"w192\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":84,\"tex"
    "ts\":[\"85\",\"At\",\"Astatine\",\"Halogen\",\"17\",\"6\"],\"cellBackgro"
    "unds\":[null,null,null,[252,233,79,255],null,null]}],[\"create\",\"w193"
    "\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":85,\"texts\":["
    "\"86\",\"Rn\",\"Radon\",\"Noble gas\",\"18\",\"6\"],\"cellBackgrounds\":"
    "[null,null,null,[114,159,207,255],null,null]}],[\"create\",\"w194\",\"rw"
    "t.widgets.GridItem\",{\"parent\":\"w99\",\"index\":86,\"texts\":[\"87\","
    "\"Fr\",\"Francium\",\"Alkali metal\",\"1\",\"7\"],\"cellBackgrounds\":[n"
    "ull,null,null,[239,41,41,255],null,null]}],[\"create\",\"w195\",\"rwt.wi"
    "dgets.GridItem\",{\"parent\":\"w99\",\"index\":87,\"texts\":[\"88\",\"Ra"
    "\",\"Radium\",\"Alkaline earth metal\",\"2\",\"7\"],\"cellBackgrounds\":"
    "[null,null,null,[233,185,110,255],null,null]}],[\"create\",\"w196\",\"rw"
    "t.widgets.GridItem\",{\"parent\":\"w99\",\"index\":88,\"texts\":[\"89\","
    "\"Ac\",\"Actinium\",\"Actinide\",\"3\",\"7\"],\"cellBackgrounds\":[null,"
    "null,null,[173,127,168,255],null,null]}],[\"create\",\"w197\",\"rwt.widg"
    "ets.GridItem\",{\"parent\":\"w99\",\"index\":89,\"texts\":[\"90\",\"Th\""
    ",\"Thorium\",\"Actinide\",\"3\",\"7\"],\"cellBackgrounds\":[null,null,nu"
    "ll,[173,127,168,255],null,null]}],[\"create\",\"w198\",\"rwt.widgets.Gri"
    "dItem\",{\"parent\":\"w99\",\"index\":90,\"texts\":[\"91\",\"Pa\",\"Prot"
    "actinium\",\"Actinide\",\"3\",\"7\"],\"cellBackgrounds\":[null,null,null"
    ",[173,127,168,255],null,null]}],[\"create\",\"w199\",\"rwt.widgets.GridI"
    "tem\",{\"parent\":\"w99\",\"index\":91,\"texts\":[\"92\",\"U\",\"Uranium"
    "\",\"Actinide\",\"3\",\"7\"],\"cellBackgrounds\":[null,null,null,[173,12"
    "7,168,255],null,null]}],[\"create\",\"w200\",\"rwt.widgets.GridItem\",{"
    "\"parent\":\"w99\",\"index\":92,\"texts\":[\"93\",\"Np\",\"Neptunium\","
    "\"Actinide\",\"3\",\"7\"],\"cellBackgrounds\":[null,null,null,[173,127,1"
    "68,255],null,null]}],[\"create\",\"w201\",\"rwt.widgets.GridItem\",{\"pa"
    "rent\":\"w99\",\"index\":93,\"texts\":[\"94\",\"Pu\",\"Plutonium\",\"Act"
    "inide\",\"3\",\"7\"],\"cellBackgrounds\":[null,null,null,[173,127,168,25"
    "5],null,null]}],[\"create\",\"w202\",\"rwt.widgets.GridItem\",{\"parent"
    "\":\"w99\",\"index\":94,\"texts\":[\"95\",\"Am\",\"Americium\",\"Actinid"
    "e\",\"3\",\"7\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],n"
    "ull,null]}],[\"create\",\"w203\",\"rwt.widgets.GridItem\",{\"parent\":\""
    "w99\",\"index\":95,\"texts\":[\"96\",\"Cm\",\"Curium\",\"Actinide\",\"3"
    "\",\"7\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,nul"
    "l]}],[\"create\",\"w204\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\","
    "\"index\":96,\"texts\":[\"97\",\"Bk\",\"Berkelium\",\"Actinide\",\"3\","
    "\"7\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,null]}"
    "],[\"create\",\"w205\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"in"
    "dex\":97,\"texts\":[\"98\",\"Cf\",\"Californium\",\"Actinide\",\"3\",\"7"
    "\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,null]}],["
    "\"create\",\"w206\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index"
    "\":98,\"texts\":[\"99\",\"Es\",\"Einsteinium\",\"Actinide\",\"3\",\"7\"]"
    ",\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,null]}],[\"c"
    "reate\",\"w207\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":"
    "99,\"texts\":[\"100\",\"Fm\",\"Fermium\",\"Actinide\",\"3\",\"7\"],\"cel"
    "lBackgrounds\":[null,null,null,[173,127,168,255],null,null]}],[\"create"
    "\",\"w208\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":100,"
    "\"texts\":[\"101\",\"Md\",\"Mendelevium\",\"Actinide\",\"3\",\"7\"],\"ce"
    "llBackgrounds\":[null,null,null,[173,127,168,255],null,null]}],[\"create"
    "\",\"w209\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":101,"
    "\"texts\":[\"102\",\"No\",\"Nobelium\",\"Actinide\",\"3\",\"7\"],\"cellB"
    "ackgrounds\":[null,null,null,[173,127,168,255],null,null]}],[\"create\","
    "\"w210\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":102,\"te"
    "xts\":[\"103\",\"Lr\",\"Lawrencium\",\"Actinide\",\"3\",\"7\"],\"cellBac"
    "kgrounds\":[null,null,null,[173,127,168,255],null,null]}],[\"create\",\""
    "w211\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":103,\"text"
    "s\":[\"104\",\"Rf\",\"Rutherfordium\",\"Transition metal\",\"4\",\"7\"],"
    "\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}],[\"cre"
    "ate\",\"w212\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":10"
    "4,\"texts\":[\"105\",\"Db\",\"Dubnium\",\"Transition metal\",\"5\",\"7\""
    "],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}],[\"c"
    "reate\",\"w213\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":"
    "105,\"texts\":[\"106\",\"Sg\",\"Seaborgium\",\"Transition metal\",\"6\","
    "\"7\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}]"
    ",[\"create\",\"w214\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"ind"
    "ex\":106,\"texts\":[\"107\",\"Bh\",\"Bohrium\",\"Transition metal\",\"7"
    "\",\"7\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null"
    "]}],[\"create\",\"w215\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\""
    "index\":107,\"texts\":[\"108\",\"Hs\",\"Hassium\",\"Transition metal\","
    "\"8\",\"7\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,n"
    "ull]}],[\"create\",\"w216\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\""
    ",\"index\":108,\"texts\":[\"109\",\"Mt\",\"Meitnerium\",\"Transition met"
    "al\",\"9\",\"7\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],n"
    "ull,null]}],[\"create\",\"w217\",\"rwt.widgets.GridItem\",{\"parent\":\""
    "w99\",\"index\":109,\"texts\":[\"110\",\"Ds\",\"Darmstadtium\",\"Transit"
    "ion metal\",\"10\",\"7\"],\"cellBackgrounds\":[null,null,null,[252,175,6"
    "2,255],null,null]}],[\"create\",\"w218\",\"rwt.widgets.GridItem\",{\"par"
    "ent\":\"w99\",\"index\":110,\"texts\":[\"111\",\"Rg\",\"Roentgenium\",\""
    "Transition metal\",\"11\",\"7\"],\"cellBackgrounds\":[null,null,null,[25"
    "2,175,62,255],null,null]}],[\"create\",\"w219\",\"rwt.widgets.GridItem\""
    ",{\"parent\":\"w99\",\"index\":111,\"texts\":[\"112\",\"Uub\",\"Ununbium"
    "\",\"Transition metal\",\"12\",\"7\"],\"cellBackgrounds\":[null,null,nul"
    "l,[252,175,62,255],null,null]}],[\"create\",\"w220\",\"rwt.widgets.GridI"
    "tem\",{\"parent\":\"w99\",\"index\":112,\"texts\":[\"113\",\"Uut\",\"Unu"
    "ntrium\",\"Poor metal\",\"13\",\"7\"],\"cellBackgrounds\":[null,null,nul"
    "l,[238,238,236,255],null,null]}],[\"create\",\"w221\",\"rwt.widgets.Grid"
    "Item\",{\"parent\":\"w99\",\"index\":113,\"texts\":[\"114\",\"Uuq\",\"Un"
    "unquadium\",\"Poor metal\",\"14\",\"7\"],\"cellBackgrounds\":[null,null,"
    "null,[238,238,236,255],null,null]}],[\"create\",\"w222\",\"rwt.widgets.G"
    "ridItem\",{\"parent\":\"w99\",\"index\":114,\"texts\":[\"115\",\"Uup\","
    "\"Ununpentium\",\"Poor metal\",\"15\",\"7\"],\"cellBackgrounds\":[null,n"
    "ull,null,[238,238,236,255],null,null]}],[\"create\",\"w223\",\"rwt.widge"
    "ts.GridItem\",{\"parent\":\"w99\",\"index\":115,\"texts\":[\"116\",\"Uuh"
    "\",\"Ununhexium\",\"Poor metal\",\"16\",\"7\"],\"cellBackgrounds\":[null"
    ",null,null,[238,238,236,255],null,null]}],[\"create\",\"w224\",\"rwt.wid"
    "gets.GridItem\",{\"parent\":\"w99\",\"index\":116,\"texts\":[\"117\",\"U"
    "us\",\"Ununseptium\",\"Halogen\",\"17\",\"7\"],\"cellBackgrounds\":[null"
    ",null,null,[252,233,79,255],null,null]}],[\"create\",\"w225\",\"rwt.widg"
    "ets.GridItem\",{\"parent\":\"w99\",\"index\":117,\"texts\":[\"118\",\"Uu"
    "o\",\"Ununoctium\",\"Noble gas\",\"18\",\"7\"],\"cellBackgrounds\":[null"
    ",null,null,[114,159,207,255],null,null]}],[\"create\",\"w226\",\"rwt.wid"
    "gets.Composite\",{\"parent\":\"w97\",\"style\":[\"BORDER\"],\"bounds\":["
    "10,464,988,25],\"children\":[\"w227\"],\"tabIndex\":-1,\"clientArea\":[0"
    ",0,986,23]}],[\"create\",\"w227\",\"rwt.widgets.Label\",{\"parent\":\"w2"
    "26\",\"style\":[\"NONE\"],\"bounds\":[10,10,966,3],\"tabIndex\":-1,\"tex"
    "t\":\"Hydrogen (H)\"}],[\"create\",\"w228\",\"rwt.widgets.Label\",{\"par"
    "ent\":\"w97\",\"style\":[\"WRAP\"],\"bounds\":[10,499,988,16],\"tabIndex"
    "\":-1,\"foreground\":[150,150,150,255],\"font\":[[\"Verdana\",\"Lucida S"
    "ans\",\"Arial\",\"Helvetica\",\"sans-serif\"],10,false,false],\"text\":"
    "\"Shortcuts: [CTRL+F] - Filter | Sort by: [CTRL+R] - Number, [CTRL+Y] - "
    "Symbol, [CTRL+N] - Name, [CTRL+S] - Series, [CTRL+G] - Group, [CTRL+E] -"
    " Period\"}],[\"set\",\"w1\",{\"focusControl\":\"w99\"}],[\"call\",\"rwt."
    "client.BrowserNavigation\",\"addToHistory\",{\"entries\":[[\"tableviewer"
    "\",\"TableViewer\"]]}]]}";

// A growable array of `T`, as AWFY's som/vector.h: ten slots, then doubled.
#define VECTOR(Name, T)                                                     \
    typedef struct {                                                        \
        T *items;                                                           \
        size_t size, capacity;                                              \
    } Name;                                                                 \
    static void Name##_append(Name *v, T item) {                            \
        if (v->size == v->capacity) {                                       \
            v->capacity = v->capacity == 0 ? 10 : v->capacity * 2;          \
            v->items = realloc(v->items, v->capacity * sizeof(T));          \
        }                                                                   \
        v->items[v->size++] = item;                                         \
    }

typedef struct JsonValue JsonValue;

VECTOR(Values, JsonValue *)
VECTOR(Names, char *)

// The index of each name by a hash of it, as minimal-json keeps one: 32
// slots, each the index plus one, 0 for empty.
typedef struct {
    int32_t slots[32];
} HashIndexTable;

// Not a proper hash, but sufficient for the benchmark, and very portable.
static int32_t hash_slot_for(const char *name) {
    int32_t hash = (int32_t)strlen(name) * 1402589;
    return hash & 31;
}

static void table_add(HashIndexTable *table, const char *name, int32_t index) {
    int32_t slot = hash_slot_for(name);
    table->slots[slot] = index < 0xff ? (index + 1) & 0xff : 0;
}

static int32_t table_get(const HashIndexTable *table, const char *name) {
    return (table->slots[hash_slot_for(name)] & 0xff) - 1;
}

typedef struct {
    Names names;
    Values values;
    HashIndexTable table;
} JsonObject;

typedef enum { OBJECT, ARRAY, NUMBER, STRING, JSON_NULL, JSON_TRUE, JSON_FALSE } Kind;

struct JsonValue {
    Kind kind;
    union {
        JsonObject object;
        Values array;
        char *text; // a number's or a string's
    };
};

static JsonValue *new_value(Kind kind) {
    JsonValue *value = calloc(1, sizeof *value);
    value->kind = kind;
    return value;
}

static void free_value(JsonValue *value) {
    switch (value->kind) {
    case OBJECT:
        for (size_t i = 0; i < value->object.names.size; i++) {
            free(value->object.names.items[i]);
            free_value(value->object.values.items[i]);
        }
        free(value->object.names.items);
        free(value->object.values.items);
        break;
    case ARRAY:
        for (size_t i = 0; i < value->array.size; i++) free_value(value->array.items[i]);
        free(value->array.items);
        break;
    case NUMBER:
    case STRING:
        free(value->text);
        break;
    default:
        break;
    }
    free(value);
}

static void object_add(JsonObject *object, char *name, JsonValue *value) {
    table_add(&object->table, name, (int32_t)object->names.size);
    Names_append(&object->names, name);
    Values_append(&object->values, value);
}

static JsonValue *object_get(const JsonObject *object, const char *name) {
    int32_t index = table_get(&object->table, name);
    if (index != -1 && strcmp(name, object->names.items[index]) == 0) {
        return object->values.items[index];
    }
    fprintf(stderr, "not yet implemented, not relevant for the benchmark\n");
    exit(1);
}

// --- the parser ---------------------------------------------------------------

typedef struct {
    const char *input;
    size_t length;
    size_t index;
    int32_t line, column;
    int current; // the byte at `index`, or -1 at the end
    char *capture;
    size_t capture_length, capture_room;
    size_t capture_start;
} Parser;

static void read(Parser *p) {
    if (p->current == '\n') {
        p->line += 1;
        p->column = 0;
    }
    p->index += 1;
    p->current = p->index < p->length ? (unsigned char)p->input[p->index] : -1;
}

static _Noreturn void expected(Parser *p, const char *what) {
    if (p->current == -1) {
        fprintf(stderr, "Unexpected end of input at %d:%d\n", p->line, p->column - 1);
    } else {
        fprintf(stderr, "Expected %s at %d:%d\n", what, p->line, p->column - 1);
    }
    exit(1);
}

static bool read_char(Parser *p, int ch) {
    if (p->current != ch) return false;
    read(p);
    return true;
}

static void read_required_char(Parser *p, int ch) {
    if (!read_char(p, ch)) {
        char what[4] = {'\'', (char)ch, '\'', 0};
        expected(p, what);
    }
}

static bool is_digit(Parser *p) { return p->current >= '0' && p->current <= '9'; }

static bool is_white_space(Parser *p) {
    return p->current == ' ' || p->current == '\t' || p->current == '\n' || p->current == '\r';
}

static bool read_digit(Parser *p) {
    if (!is_digit(p)) return false;
    read(p);
    return true;
}

static void skip_white_space(Parser *p) {
    while (is_white_space(p)) read(p);
}

static void add_to_capture(Parser *p, const char *bytes, size_t n) {
    if (p->capture_length + n > p->capture_room) {
        p->capture_room = (p->capture_length + n) * 2;
        p->capture = realloc(p->capture, p->capture_room);
    }
    memcpy(p->capture + p->capture_length, bytes, n);
    p->capture_length += n;
}

static void start_capture(Parser *p) { p->capture_start = p->index; }

// The end of the captured text, past its last byte.
static size_t capture_end(Parser *p) { return p->index < p->length ? p->index : p->length; }

static void pause_capture(Parser *p) {
    size_t end = capture_end(p);
    add_to_capture(p, p->input + p->capture_start, end - p->capture_start);
}

static char *end_capture(Parser *p) {
    size_t end = capture_end(p);
    char *captured;
    if (p->capture_length == 0) {
        size_t n = end - p->capture_start;
        captured = malloc(n + 1);
        memcpy(captured, p->input + p->capture_start, n);
        captured[n] = 0;
    } else {
        add_to_capture(p, p->input + p->capture_start, end - p->capture_start);
        captured = malloc(p->capture_length + 1);
        memcpy(captured, p->capture, p->capture_length);
        captured[p->capture_length] = 0;
        p->capture_length = 0;
    }
    return captured;
}

static void read_escape(Parser *p) {
    read(p);
    char c;
    switch (p->current) {
    case '"':
    case '/':
    case '\\': c = (char)p->current; break;
    case 'b': c = '\b'; break;
    case 'f': c = '\f'; break;
    case 'n': c = '\n'; break;
    case 'r': c = '\r'; break;
    case 't': c = '\t'; break;
    default: expected(p, "valid escape sequence");
    }
    add_to_capture(p, &c, 1);
    read(p);
}

static char *read_string_internal(Parser *p) {
    read(p);
    start_capture(p);
    while (p->current != '"') {
        if (p->current == '\\') {
            pause_capture(p);
            read_escape(p);
            start_capture(p);
        } else if (p->current == -1) {
            expected(p, "'\"'");
        } else {
            read(p);
        }
    }
    char *string = end_capture(p);
    read(p);
    return string;
}

static JsonValue *read_value(Parser *p);

static char *read_name(Parser *p) {
    if (p->current != '"') expected(p, "name");
    return read_string_internal(p);
}

static JsonValue *read_object(Parser *p) {
    read(p);
    JsonValue *object = new_value(OBJECT);
    skip_white_space(p);
    if (read_char(p, '}')) return object;
    do {
        skip_white_space(p);
        char *name = read_name(p);
        skip_white_space(p);
        if (!read_char(p, ':')) expected(p, "':'");
        skip_white_space(p);
        object_add(&object->object, name, read_value(p));
        skip_white_space(p);
    } while (read_char(p, ','));
    if (!read_char(p, '}')) expected(p, "',' or '}'");
    return object;
}

static JsonValue *read_array(Parser *p) {
    read(p);
    JsonValue *array = new_value(ARRAY);
    skip_white_space(p);
    if (read_char(p, ']')) return array;
    do {
        skip_white_space(p);
        Values_append(&array->array, read_value(p));
        skip_white_space(p);
    } while (read_char(p, ','));
    if (!read_char(p, ']')) expected(p, "',' or ']'");
    return array;
}

static JsonValue *read_null(Parser *p) {
    read(p);
    read_required_char(p, 'u');
    read_required_char(p, 'l');
    read_required_char(p, 'l');
    return new_value(JSON_NULL);
}

static JsonValue *read_true(Parser *p) {
    read(p);
    read_required_char(p, 'r');
    read_required_char(p, 'u');
    read_required_char(p, 'e');
    return new_value(JSON_TRUE);
}

static JsonValue *read_false(Parser *p) {
    read(p);
    read_required_char(p, 'a');
    read_required_char(p, 'l');
    read_required_char(p, 's');
    read_required_char(p, 'e');
    return new_value(JSON_FALSE);
}

static void read_fraction(Parser *p) {
    if (!read_char(p, '.')) return;
    if (!read_digit(p)) expected(p, "digit");
    while (read_digit(p)) {
    }
}

static void read_exponent(Parser *p) {
    if (!read_char(p, 'e') && !read_char(p, 'E')) return;
    if (!read_char(p, '+')) read_char(p, '-');
    if (!read_digit(p)) expected(p, "digit");
    while (read_digit(p)) {
    }
}

static JsonValue *read_number(Parser *p) {
    start_capture(p);
    read_char(p, '-');
    int first_digit = p->current;
    if (!read_digit(p)) expected(p, "digit");
    if (first_digit != '0') {
        while (read_digit(p)) {
        }
    }
    read_fraction(p);
    read_exponent(p);
    JsonValue *number = new_value(NUMBER);
    number->text = end_capture(p);
    return number;
}

static JsonValue *read_value(Parser *p) {
    switch (p->current) {
    case 'n': return read_null(p);
    case 't': return read_true(p);
    case 'f': return read_false(p);
    case '"': {
        JsonValue *string = new_value(STRING);
        string->text = read_string_internal(p);
        return string;
    }
    case '[': return read_array(p);
    case '{': return read_object(p);
    case '-':
    case '0':
    case '1':
    case '2':
    case '3':
    case '4':
    case '5':
    case '6':
    case '7':
    case '8':
    case '9': return read_number(p);
    default: expected(p, "value");
    }
}

static JsonValue *parse(const char *input, size_t length) {
    Parser p = {.input = input, .length = length, .index = SIZE_MAX, .line = 1, .current = 0};
    read(&p);
    skip_white_space(&p);
    JsonValue *result = read_value(&p);
    skip_white_space(&p);
    if (p.current != -1) {
        fprintf(stderr, "Unexpected character\n");
        exit(1);
    }
    free(p.capture);
    return result;
}

// How many operations the document has, if it is what the benchmark
// expects, or -1 if it is not.
static long operations(const JsonValue *result) {
    if (result->kind != OBJECT) return -1;
    if (object_get(&result->object, "head")->kind != OBJECT) return -1;
    const JsonValue *operations = object_get(&result->object, "operations");
    if (operations->kind != ARRAY) return -1;
    return operations->array.size == 156 ? (long)operations->array.size : -1;
}

// The document with `n` for its request counter in place of AWFY's 4.
static size_t document(char *text, long n) {
    static const char counter_prefix[] = "{\"head\":{\"requestCounter\":";
    const char *after_counter = rap_benchmark_minified + sizeof counter_prefix;
    int length = sprintf(text, "%s%ld", counter_prefix, n);
    strcpy(text + length, after_counter);
    return length + strlen(after_counter);
}

int main(int argc, char **argv) {
    char *end;
    long parses = argc > 1 ? strtol(argv[1], &end, 10) : 0;
    if (parses <= 0 || *end != '\0') {
        fprintf(stderr, "usage: json NUMBER-OF-PARSES\n");
        return 2;
    }
    char *text = malloc(sizeof rap_benchmark_minified + 32);
    long count = 0;
    for (long i = 1; i <= parses; i++) {
        size_t length = document(text, i);
        JsonValue *result = parse(text, length);
        count = operations(result);
        free_value(result);
        if (count < 0) {
            printf("not the expected content\n");
            return 1;
        }
    }
    free(text);
    printf("%ld parses\n", parses);
    printf("%ld operations, as expected\n", count);
    return 0;
}
