// Json: parse a 25 KB JSON document N times into a tree of values, one
// character at a time, and check that each has the expected content.
// A Rust translation of Are We Fast Yet's benchmarks/C++/src/json.h (MIT,
// Stefan Marr; its values follow the minimal-json library, MIT, EclipseSource),
// changed to take its number of parses as an argument and to parse the
// document with the parse's number for its request counter, which Faun would
// otherwise parse once, as a constant. A value is an enum
// where AWFY has a class for each kind, the character being read is a byte
// where AWFY holds a one-character string, and a parse error is a `Result`
// where AWFY throws.

// The document AWFY parses, 25,820 bytes of a RAP web client's protocol.
const RAP_BENCHMARK_MINIFIED: &str = concat!(
    "{\"head\":{\"requestCounter\":4},\"operations\":[[\"destroy\",\"w54\"],[",
    "\"set\",\"w2\",{\"activeControl\":\"w99\"}],[\"set\",\"w21\",{\"customVa",
    "riant\":\"variant_navigation\"}],[\"set\",\"w28\",{\"customVariant\":\"v",
    "ariant_selected\"}],[\"set\",\"w53\",{\"children\":[\"w95\"]}],[\"create",
    "\",\"w95\",\"rwt.widgets.Composite\",{\"parent\":\"w53\",\"style\":[\"NO",
    "NE\"],\"bounds\":[0,0,1008,586],\"children\":[\"w96\",\"w97\"],\"tabInde",
    "x\":-1,\"clientArea\":[0,0,1008,586]}],[\"create\",\"w96\",\"rwt.widgets",
    ".Label\",{\"parent\":\"w95\",\"style\":[\"NONE\"],\"bounds\":[10,30,112,",
    "26],\"tabIndex\":-1,\"customVariant\":\"variant_pageHeadline\",\"text\":",
    "\"TableViewer\"}],[\"create\",\"w97\",\"rwt.widgets.Composite\",{\"paren",
    "t\":\"w95\",\"style\":[\"NONE\"],\"bounds\":[0,61,1008,525],\"children\"",
    ":[\"w98\",\"w99\",\"w226\",\"w228\"],\"tabIndex\":-1,\"clientArea\":[0,0",
    ",1008,525]}],[\"create\",\"w98\",\"rwt.widgets.Text\",{\"parent\":\"w97",
    "\",\"style\":[\"LEFT\",\"SINGLE\",\"BORDER\"],\"bounds\":[10,10,988,32],",
    "\"tabIndex\":22,\"activeKeys\":[\"#13\",\"#27\",\"#40\"]}],[\"listen\",",
    "\"w98\",{\"KeyDown\":true,\"Modify\":true}],[\"create\",\"w99\",\"rwt.wi",
    "dgets.Grid\",{\"parent\":\"w97\",\"style\":[\"SINGLE\",\"BORDER\"],\"app",
    "earance\":\"table\",\"indentionWidth\":0,\"treeColumn\":-1,\"markupEnabl",
    "ed\":false}],[\"create\",\"w100\",\"rwt.widgets.ScrollBar\",{\"parent\":",
    "\"w99\",\"style\":[\"HORIZONTAL\"]}],[\"create\",\"w101\",\"rwt.widgets.",
    "ScrollBar\",{\"parent\":\"w99\",\"style\":[\"VERTICAL\"]}],[\"set\",\"w9",
    "9\",{\"bounds\":[10,52,988,402],\"children\":[],\"tabIndex\":23,\"active",
    "Keys\":[\"CTRL+#70\",\"CTRL+#78\",\"CTRL+#82\",\"CTRL+#89\",\"CTRL+#83\"",
    ",\"CTRL+#71\",\"CTRL+#69\"],\"cancelKeys\":[\"CTRL+#70\",\"CTRL+#78\",\"",
    "CTRL+#82\",\"CTRL+#89\",\"CTRL+#83\",\"CTRL+#71\",\"CTRL+#69\"]}],[\"lis",
    "ten\",\"w99\",{\"MouseDown\":true,\"MouseUp\":true,\"MouseDoubleClick\":",
    "true,\"KeyDown\":true}],[\"set\",\"w99\",{\"itemCount\":118,\"itemHeight",
    "\":28,\"itemMetrics\":[[0,0,50,3,0,3,44],[1,50,50,53,0,53,44],[2,100,140",
    ",103,0,103,134],[3,240,180,243,0,243,174],[4,420,50,423,0,423,44],[5,470",
    ",50,473,0,473,44]],\"columnCount\":6,\"headerHeight\":35,\"headerVisible",
    "\":true,\"linesVisible\":true,\"focusItem\":\"w108\",\"selection\":[\"w1",
    "08\"]}],[\"listen\",\"w99\",{\"Selection\":true,\"DefaultSelection\":tru",
    "e}],[\"set\",\"w99\",{\"enableCellToolTip\":true}],[\"listen\",\"w100\",",
    "{\"Selection\":true}],[\"set\",\"w101\",{\"visibility\":true}],[\"listen",
    "\",\"w101\",{\"Selection\":true}],[\"create\",\"w102\",\"rwt.widgets.Gri",
    "dColumn\",{\"parent\":\"w99\",\"text\":\"Nr.\",\"width\":50,\"moveable\"",
    ":true}],[\"listen\",\"w102\",{\"Selection\":true}],[\"create\",\"w103\",",
    "\"rwt.widgets.GridColumn\",{\"parent\":\"w99\",\"text\":\"Sym.\",\"index",
    "\":1,\"left\":50,\"width\":50,\"moveable\":true}],[\"listen\",\"w103\",{",
    "\"Selection\":true}],[\"create\",\"w104\",\"rwt.widgets.GridColumn\",{\"",
    "parent\":\"w99\",\"text\":\"Name\",\"index\":2,\"left\":100,\"width\":14",
    "0,\"moveable\":true}],[\"listen\",\"w104\",{\"Selection\":true}],[\"crea",
    "te\",\"w105\",\"rwt.widgets.GridColumn\",{\"parent\":\"w99\",\"text\":\"",
    "Series\",\"index\":3,\"left\":240,\"width\":180,\"moveable\":true}],[\"l",
    "isten\",\"w105\",{\"Selection\":true}],[\"create\",\"w106\",\"rwt.widget",
    "s.GridColumn\",{\"parent\":\"w99\",\"text\":\"Group\",\"index\":4,\"left",
    "\":420,\"width\":50,\"moveable\":true}],[\"listen\",\"w106\",{\"Selectio",
    "n\":true}],[\"create\",\"w107\",\"rwt.widgets.GridColumn\",{\"parent\":",
    "\"w99\",\"text\":\"Period\",\"index\":5,\"left\":470,\"width\":50,\"move",
    "able\":true}],[\"listen\",\"w107\",{\"Selection\":true}],[\"create\",\"w",
    "108\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":0,\"texts\"",
    ":[\"1\",\"H\",\"Hydrogen\",\"Nonmetal\",\"1\",\"1\"],\"cellBackgrounds\"",
    ":[null,null,null,[138,226,52,255],null,null]}],[\"create\",\"w109\",\"rw",
    "t.widgets.GridItem\",{\"parent\":\"w99\",\"index\":1,\"texts\":[\"2\",\"",
    "He\",\"Helium\",\"Noble gas\",\"18\",\"1\"],\"cellBackgrounds\":[null,nu",
    "ll,null,[114,159,207,255],null,null]}],[\"create\",\"w110\",\"rwt.widget",
    "s.GridItem\",{\"parent\":\"w99\",\"index\":2,\"texts\":[\"3\",\"Li\",\"L",
    "ithium\",\"Alkali metal\",\"1\",\"2\"],\"cellBackgrounds\":[null,null,nu",
    "ll,[239,41,41,255],null,null]}],[\"create\",\"w111\",\"rwt.widgets.GridI",
    "tem\",{\"parent\":\"w99\",\"index\":3,\"texts\":[\"4\",\"Be\",\"Berylliu",
    "m\",\"Alkaline earth metal\",\"2\",\"2\"],\"cellBackgrounds\":[null,null",
    ",null,[233,185,110,255],null,null]}],[\"create\",\"w112\",\"rwt.widgets.",
    "GridItem\",{\"parent\":\"w99\",\"index\":4,\"texts\":[\"5\",\"B\",\"Boro",
    "n\",\"Metalloid\",\"13\",\"2\"],\"cellBackgrounds\":[null,null,null,[156",
    ",159,153,255],null,null]}],[\"create\",\"w113\",\"rwt.widgets.GridItem\"",
    ",{\"parent\":\"w99\",\"index\":5,\"texts\":[\"6\",\"C\",\"Carbon\",\"Non",
    "metal\",\"14\",\"2\"],\"cellBackgrounds\":[null,null,null,[138,226,52,25",
    "5],null,null]}],[\"create\",\"w114\",\"rwt.widgets.GridItem\",{\"parent",
    "\":\"w99\",\"index\":6,\"texts\":[\"7\",\"N\",\"Nitrogen\",\"Nonmetal\",",
    "\"15\",\"2\"],\"cellBackgrounds\":[null,null,null,[138,226,52,255],null,",
    "null]}],[\"create\",\"w115\",\"rwt.widgets.GridItem\",{\"parent\":\"w99",
    "\",\"index\":7,\"texts\":[\"8\",\"O\",\"Oxygen\",\"Nonmetal\",\"16\",\"2",
    "\"],\"cellBackgrounds\":[null,null,null,[138,226,52,255],null,null]}],[",
    "\"create\",\"w116\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index",
    "\":8,\"texts\":[\"9\",\"F\",\"Fluorine\",\"Halogen\",\"17\",\"2\"],\"cel",
    "lBackgrounds\":[null,null,null,[252,233,79,255],null,null]}],[\"create\"",
    ",\"w117\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":9,\"tex",
    "ts\":[\"10\",\"Ne\",\"Neon\",\"Noble gas\",\"18\",\"2\"],\"cellBackgroun",
    "ds\":[null,null,null,[114,159,207,255],null,null]}],[\"create\",\"w118\"",
    ",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":10,\"texts\":[\"",
    "11\",\"Na\",\"Sodium\",\"Alkali metal\",\"1\",\"3\"],\"cellBackgrounds\"",
    ":[null,null,null,[239,41,41,255],null,null]}],[\"create\",\"w119\",\"rwt",
    ".widgets.GridItem\",{\"parent\":\"w99\",\"index\":11,\"texts\":[\"12\",",
    "\"Mg\",\"Magnesium\",\"Alkaline earth metal\",\"2\",\"3\"],\"cellBackgro",
    "unds\":[null,null,null,[233,185,110,255],null,null]}],[\"create\",\"w120",
    "\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":12,\"texts\":[",
    "\"13\",\"Al\",\"Aluminium\",\"Poor metal\",\"13\",\"3\"],\"cellBackgroun",
    "ds\":[null,null,null,[238,238,236,255],null,null]}],[\"create\",\"w121\"",
    ",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":13,\"texts\":[\"",
    "14\",\"Si\",\"Silicon\",\"Metalloid\",\"14\",\"3\"],\"cellBackgrounds\":",
    "[null,null,null,[156,159,153,255],null,null]}],[\"create\",\"w122\",\"rw",
    "t.widgets.GridItem\",{\"parent\":\"w99\",\"index\":14,\"texts\":[\"15\",",
    "\"P\",\"Phosphorus\",\"Nonmetal\",\"15\",\"3\"],\"cellBackgrounds\":[nul",
    "l,null,null,[138,226,52,255],null,null]}],[\"create\",\"w123\",\"rwt.wid",
    "gets.GridItem\",{\"parent\":\"w99\",\"index\":15,\"texts\":[\"16\",\"S\"",
    ",\"Sulfur\",\"Nonmetal\",\"16\",\"3\"],\"cellBackgrounds\":[null,null,nu",
    "ll,[138,226,52,255],null,null]}],[\"create\",\"w124\",\"rwt.widgets.Grid",
    "Item\",{\"parent\":\"w99\",\"index\":16,\"texts\":[\"17\",\"Cl\",\"Chlor",
    "ine\",\"Halogen\",\"17\",\"3\"],\"cellBackgrounds\":[null,null,null,[252",
    ",233,79,255],null,null]}],[\"create\",\"w125\",\"rwt.widgets.GridItem\",",
    "{\"parent\":\"w99\",\"index\":17,\"texts\":[\"18\",\"Ar\",\"Argon\",\"No",
    "ble gas\",\"18\",\"3\"],\"cellBackgrounds\":[null,null,null,[114,159,207",
    ",255],null,null]}],[\"create\",\"w126\",\"rwt.widgets.GridItem\",{\"pare",
    "nt\":\"w99\",\"index\":18,\"texts\":[\"19\",\"K\",\"Potassium\",\"Alkali",
    " metal\",\"1\",\"4\"],\"cellBackgrounds\":[null,null,null,[239,41,41,255",
    "],null,null]}],[\"create\",\"w127\",\"rwt.widgets.GridItem\",{\"parent\"",
    ":\"w99\",\"index\":19,\"texts\":[\"20\",\"Ca\",\"Calcium\",\"Alkaline ea",
    "rth metal\",\"2\",\"4\"],\"cellBackgrounds\":[null,null,null,[233,185,11",
    "0,255],null,null]}],[\"create\",\"w128\",\"rwt.widgets.GridItem\",{\"par",
    "ent\":\"w99\",\"index\":20,\"texts\":[\"21\",\"Sc\",\"Scandium\",\"Trans",
    "ition metal\",\"3\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175,",
    "62,255],null,null]}],[\"create\",\"w129\",\"rwt.widgets.GridItem\",{\"pa",
    "rent\":\"w99\",\"index\":21,\"texts\":[\"22\",\"Ti\",\"Titanium\",\"Tran",
    "sition metal\",\"4\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175",
    ",62,255],null,null]}],[\"create\",\"w130\",\"rwt.widgets.GridItem\",{\"p",
    "arent\":\"w99\",\"index\":22,\"texts\":[\"23\",\"V\",\"Vanadium\",\"Tran",
    "sition metal\",\"5\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175",
    ",62,255],null,null]}],[\"create\",\"w131\",\"rwt.widgets.GridItem\",{\"p",
    "arent\":\"w99\",\"index\":23,\"texts\":[\"24\",\"Cr\",\"Chromium\",\"Tra",
    "nsition metal\",\"6\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,17",
    "5,62,255],null,null]}],[\"create\",\"w132\",\"rwt.widgets.GridItem\",{\"",
    "parent\":\"w99\",\"index\":24,\"texts\":[\"25\",\"Mn\",\"Manganese\",\"T",
    "ransition metal\",\"7\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,",
    "175,62,255],null,null]}],[\"create\",\"w133\",\"rwt.widgets.GridItem\",{",
    "\"parent\":\"w99\",\"index\":25,\"texts\":[\"26\",\"Fe\",\"Iron\",\"Tran",
    "sition metal\",\"8\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175",
    ",62,255],null,null]}],[\"create\",\"w134\",\"rwt.widgets.GridItem\",{\"p",
    "arent\":\"w99\",\"index\":26,\"texts\":[\"27\",\"Co\",\"Cobalt\",\"Trans",
    "ition metal\",\"9\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175,",
    "62,255],null,null]}],[\"create\",\"w135\",\"rwt.widgets.GridItem\",{\"pa",
    "rent\":\"w99\",\"index\":27,\"texts\":[\"28\",\"Ni\",\"Nickel\",\"Transi",
    "tion metal\",\"10\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175,",
    "62,255],null,null]}],[\"create\",\"w136\",\"rwt.widgets.GridItem\",{\"pa",
    "rent\":\"w99\",\"index\":28,\"texts\":[\"29\",\"Cu\",\"Copper\",\"Transi",
    "tion metal\",\"11\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175,",
    "62,255],null,null]}],[\"create\",\"w137\",\"rwt.widgets.GridItem\",{\"pa",
    "rent\":\"w99\",\"index\":29,\"texts\":[\"30\",\"Zn\",\"Zinc\",\"Transiti",
    "on metal\",\"12\",\"4\"],\"cellBackgrounds\":[null,null,null,[252,175,62",
    ",255],null,null]}],[\"create\",\"w138\",\"rwt.widgets.GridItem\",{\"pare",
    "nt\":\"w99\",\"index\":30,\"texts\":[\"31\",\"Ga\",\"Gallium\",\"Poor me",
    "tal\",\"13\",\"4\"],\"cellBackgrounds\":[null,null,null,[238,238,236,255",
    "],null,null]}],[\"create\",\"w139\",\"rwt.widgets.GridItem\",{\"parent\"",
    ":\"w99\",\"index\":31,\"texts\":[\"32\",\"Ge\",\"Germanium\",\"Metalloid",
    "\",\"14\",\"4\"],\"cellBackgrounds\":[null,null,null,[156,159,153,255],n",
    "ull,null]}],[\"create\",\"w140\",\"rwt.widgets.GridItem\",{\"parent\":\"",
    "w99\",\"index\":32,\"texts\":[\"33\",\"As\",\"Arsenic\",\"Metalloid\",\"",
    "15\",\"4\"],\"cellBackgrounds\":[null,null,null,[156,159,153,255],null,n",
    "ull]}],[\"create\",\"w141\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\"",
    ",\"index\":33,\"texts\":[\"34\",\"Se\",\"Selenium\",\"Nonmetal\",\"16\",",
    "\"4\"],\"cellBackgrounds\":[null,null,null,[138,226,52,255],null,null]}]",
    ",[\"create\",\"w142\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"ind",
    "ex\":34,\"texts\":[\"35\",\"Br\",\"Bromine\",\"Halogen\",\"17\",\"4\"],",
    "\"cellBackgrounds\":[null,null,null,[252,233,79,255],null,null]}],[\"cre",
    "ate\",\"w143\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":35",
    ",\"texts\":[\"36\",\"Kr\",\"Krypton\",\"Noble gas\",\"18\",\"4\"],\"cell",
    "Backgrounds\":[null,null,null,[114,159,207,255],null,null]}],[\"create\"",
    ",\"w144\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":36,\"te",
    "xts\":[\"37\",\"Rb\",\"Rubidium\",\"Alkali metal\",\"1\",\"5\"],\"cellBa",
    "ckgrounds\":[null,null,null,[239,41,41,255],null,null]}],[\"create\",\"w",
    "145\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":37,\"texts",
    "\":[\"38\",\"Sr\",\"Strontium\",\"Alkaline earth metal\",\"2\",\"5\"],\"",
    "cellBackgrounds\":[null,null,null,[233,185,110,255],null,null]}],[\"crea",
    "te\",\"w146\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":38,",
    "\"texts\":[\"39\",\"Y\",\"Yttrium\",\"Transition metal\",\"3\",\"5\"],\"",
    "cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}],[\"creat",
    "e\",\"w147\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":39,",
    "\"texts\":[\"40\",\"Zr\",\"Zirconium\",\"Transition metal\",\"4\",\"5\"]",
    ",\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}],[\"cr",
    "eate\",\"w148\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":4",
    "0,\"texts\":[\"41\",\"Nb\",\"Niobium\",\"Transition metal\",\"5\",\"5\"]",
    ",\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}],[\"cr",
    "eate\",\"w149\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":4",
    "1,\"texts\":[\"42\",\"Mo\",\"Molybdenum\",\"Transition metal\",\"6\",\"5",
    "\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}],[",
    "\"create\",\"w150\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index",
    "\":42,\"texts\":[\"43\",\"Tc\",\"Technetium\",\"Transition metal\",\"7\"",
    ",\"5\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}",
    "],[\"create\",\"w151\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"in",
    "dex\":43,\"texts\":[\"44\",\"Ru\",\"Ruthenium\",\"Transition metal\",\"8",
    "\",\"5\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null",
    "]}],[\"create\",\"w152\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"",
    "index\":44,\"texts\":[\"45\",\"Rh\",\"Rhodium\",\"Transition metal\",\"9",
    "\",\"5\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null",
    "]}],[\"create\",\"w153\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"",
    "index\":45,\"texts\":[\"46\",\"Pd\",\"Palladium\",\"Transition metal\",",
    "\"10\",\"5\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,",
    "null]}],[\"create\",\"w154\",\"rwt.widgets.GridItem\",{\"parent\":\"w99",
    "\",\"index\":46,\"texts\":[\"47\",\"Ag\",\"Silver\",\"Transition metal\"",
    ",\"11\",\"5\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null",
    ",null]}],[\"create\",\"w155\",\"rwt.widgets.GridItem\",{\"parent\":\"w99",
    "\",\"index\":47,\"texts\":[\"48\",\"Cd\",\"Cadmium\",\"Transition metal",
    "\",\"12\",\"5\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],nu",
    "ll,null]}],[\"create\",\"w156\",\"rwt.widgets.GridItem\",{\"parent\":\"w",
    "99\",\"index\":48,\"texts\":[\"49\",\"In\",\"Indium\",\"Poor metal\",\"1",
    "3\",\"5\"],\"cellBackgrounds\":[null,null,null,[238,238,236,255],null,nu",
    "ll]}],[\"create\",\"w157\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",",
    "\"index\":49,\"texts\":[\"50\",\"Sn\",\"Tin\",\"Poor metal\",\"14\",\"5",
    "\"],\"cellBackgrounds\":[null,null,null,[238,238,236,255],null,null]}],[",
    "\"create\",\"w158\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index",
    "\":50,\"texts\":[\"51\",\"Sb\",\"Antimony\",\"Metalloid\",\"15\",\"5\"],",
    "\"cellBackgrounds\":[null,null,null,[156,159,153,255],null,null]}],[\"cr",
    "eate\",\"w159\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":5",
    "1,\"texts\":[\"52\",\"Te\",\"Tellurium\",\"Metalloid\",\"16\",\"5\"],\"c",
    "ellBackgrounds\":[null,null,null,[156,159,153,255],null,null]}],[\"creat",
    "e\",\"w160\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":52,",
    "\"texts\":[\"53\",\"I\",\"Iodine\",\"Halogen\",\"17\",\"5\"],\"cellBackg",
    "rounds\":[null,null,null,[252,233,79,255],null,null]}],[\"create\",\"w16",
    "1\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":53,\"texts\":",
    "[\"54\",\"Xe\",\"Xenon\",\"Noble gas\",\"18\",\"5\"],\"cellBackgrounds\"",
    ":[null,null,null,[114,159,207,255],null,null]}],[\"create\",\"w162\",\"r",
    "wt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":54,\"texts\":[\"55\"",
    ",\"Cs\",\"Caesium\",\"Alkali metal\",\"1\",\"6\"],\"cellBackgrounds\":[n",
    "ull,null,null,[239,41,41,255],null,null]}],[\"create\",\"w163\",\"rwt.wi",
    "dgets.GridItem\",{\"parent\":\"w99\",\"index\":55,\"texts\":[\"56\",\"Ba",
    "\",\"Barium\",\"Alkaline earth metal\",\"2\",\"6\"],\"cellBackgrounds\":",
    "[null,null,null,[233,185,110,255],null,null]}],[\"create\",\"w164\",\"rw",
    "t.widgets.GridItem\",{\"parent\":\"w99\",\"index\":56,\"texts\":[\"57\",",
    "\"La\",\"Lanthanum\",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[nu",
    "ll,null,null,[173,127,168,255],null,null]}],[\"create\",\"w165\",\"rwt.w",
    "idgets.GridItem\",{\"parent\":\"w99\",\"index\":57,\"texts\":[\"58\",\"C",
    "e\",\"Cerium\",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,nul",
    "l,null,[173,127,168,255],null,null]}],[\"create\",\"w166\",\"rwt.widgets",
    ".GridItem\",{\"parent\":\"w99\",\"index\":58,\"texts\":[\"59\",\"Pr\",\"",
    "Praseodymium\",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,nul",
    "l,null,[173,127,168,255],null,null]}],[\"create\",\"w167\",\"rwt.widgets",
    ".GridItem\",{\"parent\":\"w99\",\"index\":59,\"texts\":[\"60\",\"Nd\",\"",
    "Neodymium\",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,n",
    "ull,[173,127,168,255],null,null]}],[\"create\",\"w168\",\"rwt.widgets.Gr",
    "idItem\",{\"parent\":\"w99\",\"index\":60,\"texts\":[\"61\",\"Pm\",\"Pro",
    "methium\",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,nul",
    "l,[173,127,168,255],null,null]}],[\"create\",\"w169\",\"rwt.widgets.Grid",
    "Item\",{\"parent\":\"w99\",\"index\":61,\"texts\":[\"62\",\"Sm\",\"Samar",
    "ium\",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,null,[1",
    "73,127,168,255],null,null]}],[\"create\",\"w170\",\"rwt.widgets.GridItem",
    "\",{\"parent\":\"w99\",\"index\":62,\"texts\":[\"63\",\"Eu\",\"Europium",
    "\",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,null,[173,",
    "127,168,255],null,null]}],[\"create\",\"w171\",\"rwt.widgets.GridItem\",",
    "{\"parent\":\"w99\",\"index\":63,\"texts\":[\"64\",\"Gd\",\"Gadolinium\"",
    ",\"Lanthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,null,[173,12",
    "7,168,255],null,null]}],[\"create\",\"w172\",\"rwt.widgets.GridItem\",{",
    "\"parent\":\"w99\",\"index\":64,\"texts\":[\"65\",\"Tb\",\"Terbium\",\"L",
    "anthanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,null,[173,127,16",
    "8,255],null,null]}],[\"create\",\"w173\",\"rwt.widgets.GridItem\",{\"par",
    "ent\":\"w99\",\"index\":65,\"texts\":[\"66\",\"Dy\",\"Dysprosium\",\"Lan",
    "thanide\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,null,[173,127,168,",
    "255],null,null]}],[\"create\",\"w174\",\"rwt.widgets.GridItem\",{\"paren",
    "t\":\"w99\",\"index\":66,\"texts\":[\"67\",\"Ho\",\"Holmium\",\"Lanthani",
    "de\",\"3\",\"6\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],",
    "null,null]}],[\"create\",\"w175\",\"rwt.widgets.GridItem\",{\"parent\":",
    "\"w99\",\"index\":67,\"texts\":[\"68\",\"Er\",\"Erbium\",\"Lanthanide\",",
    "\"3\",\"6\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,",
    "null]}],[\"create\",\"w176\",\"rwt.widgets.GridItem\",{\"parent\":\"w99",
    "\",\"index\":68,\"texts\":[\"69\",\"Tm\",\"Thulium\",\"Lanthanide\",\"3",
    "\",\"6\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,nul",
    "l]}],[\"create\",\"w177\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",",
    "\"index\":69,\"texts\":[\"70\",\"Yb\",\"Ytterbium\",\"Lanthanide\",\"3\"",
    ",\"6\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,null]",
    "}],[\"create\",\"w178\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"i",
    "ndex\":70,\"texts\":[\"71\",\"Lu\",\"Lutetium\",\"Lanthanide\",\"3\",\"6",
    "\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,null]}],[",
    "\"create\",\"w179\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index",
    "\":71,\"texts\":[\"72\",\"Hf\",\"Hafnium\",\"Transition metal\",\"4\",\"",
    "6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}],[",
    "\"create\",\"w180\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index",
    "\":72,\"texts\":[\"73\",\"Ta\",\"Tantalum\",\"Transition metal\",\"5\",",
    "\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}]",
    ",[\"create\",\"w181\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"ind",
    "ex\":73,\"texts\":[\"74\",\"W\",\"Tungsten\",\"Transition metal\",\"6\",",
    "\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}]",
    ",[\"create\",\"w182\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"ind",
    "ex\":74,\"texts\":[\"75\",\"Re\",\"Rhenium\",\"Transition metal\",\"7\",",
    "\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}]",
    ",[\"create\",\"w183\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"ind",
    "ex\":75,\"texts\":[\"76\",\"Os\",\"Osmium\",\"Transition metal\",\"8\",",
    "\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}]",
    ",[\"create\",\"w184\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"ind",
    "ex\":76,\"texts\":[\"77\",\"Ir\",\"Iridium\",\"Transition metal\",\"9\",",
    "\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}]",
    ",[\"create\",\"w185\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"ind",
    "ex\":77,\"texts\":[\"78\",\"Pt\",\"Platinum\",\"Transition metal\",\"10",
    "\",\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null",
    "]}],[\"create\",\"w186\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"",
    "index\":78,\"texts\":[\"79\",\"Au\",\"Gold\",\"Transition metal\",\"11\"",
    ",\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}",
    "],[\"create\",\"w187\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"in",
    "dex\":79,\"texts\":[\"80\",\"Hg\",\"Mercury\",\"Transition metal\",\"12",
    "\",\"6\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null",
    "]}],[\"create\",\"w188\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"",
    "index\":80,\"texts\":[\"81\",\"Tl\",\"Thallium\",\"Poor metal\",\"13\",",
    "\"6\"],\"cellBackgrounds\":[null,null,null,[238,238,236,255],null,null]}",
    "],[\"create\",\"w189\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"in",
    "dex\":81,\"texts\":[\"82\",\"Pb\",\"Lead\",\"Poor metal\",\"14\",\"6\"],",
    "\"cellBackgrounds\":[null,null,null,[238,238,236,255],null,null]}],[\"cr",
    "eate\",\"w190\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":8",
    "2,\"texts\":[\"83\",\"Bi\",\"Bismuth\",\"Poor metal\",\"15\",\"6\"],\"ce",
    "llBackgrounds\":[null,null,null,[238,238,236,255],null,null]}],[\"create",
    "\",\"w191\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":83,\"",
    "texts\":[\"84\",\"Po\",\"Polonium\",\"Metalloid\",\"16\",\"6\"],\"cellBa",
    "ckgrounds\":[null,null,null,[156,159,153,255],null,null]}],[\"create\",",
    "\"w192\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":84,\"tex",
    "ts\":[\"85\",\"At\",\"Astatine\",\"Halogen\",\"17\",\"6\"],\"cellBackgro",
    "unds\":[null,null,null,[252,233,79,255],null,null]}],[\"create\",\"w193",
    "\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":85,\"texts\":[",
    "\"86\",\"Rn\",\"Radon\",\"Noble gas\",\"18\",\"6\"],\"cellBackgrounds\":",
    "[null,null,null,[114,159,207,255],null,null]}],[\"create\",\"w194\",\"rw",
    "t.widgets.GridItem\",{\"parent\":\"w99\",\"index\":86,\"texts\":[\"87\",",
    "\"Fr\",\"Francium\",\"Alkali metal\",\"1\",\"7\"],\"cellBackgrounds\":[n",
    "ull,null,null,[239,41,41,255],null,null]}],[\"create\",\"w195\",\"rwt.wi",
    "dgets.GridItem\",{\"parent\":\"w99\",\"index\":87,\"texts\":[\"88\",\"Ra",
    "\",\"Radium\",\"Alkaline earth metal\",\"2\",\"7\"],\"cellBackgrounds\":",
    "[null,null,null,[233,185,110,255],null,null]}],[\"create\",\"w196\",\"rw",
    "t.widgets.GridItem\",{\"parent\":\"w99\",\"index\":88,\"texts\":[\"89\",",
    "\"Ac\",\"Actinium\",\"Actinide\",\"3\",\"7\"],\"cellBackgrounds\":[null,",
    "null,null,[173,127,168,255],null,null]}],[\"create\",\"w197\",\"rwt.widg",
    "ets.GridItem\",{\"parent\":\"w99\",\"index\":89,\"texts\":[\"90\",\"Th\"",
    ",\"Thorium\",\"Actinide\",\"3\",\"7\"],\"cellBackgrounds\":[null,null,nu",
    "ll,[173,127,168,255],null,null]}],[\"create\",\"w198\",\"rwt.widgets.Gri",
    "dItem\",{\"parent\":\"w99\",\"index\":90,\"texts\":[\"91\",\"Pa\",\"Prot",
    "actinium\",\"Actinide\",\"3\",\"7\"],\"cellBackgrounds\":[null,null,null",
    ",[173,127,168,255],null,null]}],[\"create\",\"w199\",\"rwt.widgets.GridI",
    "tem\",{\"parent\":\"w99\",\"index\":91,\"texts\":[\"92\",\"U\",\"Uranium",
    "\",\"Actinide\",\"3\",\"7\"],\"cellBackgrounds\":[null,null,null,[173,12",
    "7,168,255],null,null]}],[\"create\",\"w200\",\"rwt.widgets.GridItem\",{",
    "\"parent\":\"w99\",\"index\":92,\"texts\":[\"93\",\"Np\",\"Neptunium\",",
    "\"Actinide\",\"3\",\"7\"],\"cellBackgrounds\":[null,null,null,[173,127,1",
    "68,255],null,null]}],[\"create\",\"w201\",\"rwt.widgets.GridItem\",{\"pa",
    "rent\":\"w99\",\"index\":93,\"texts\":[\"94\",\"Pu\",\"Plutonium\",\"Act",
    "inide\",\"3\",\"7\"],\"cellBackgrounds\":[null,null,null,[173,127,168,25",
    "5],null,null]}],[\"create\",\"w202\",\"rwt.widgets.GridItem\",{\"parent",
    "\":\"w99\",\"index\":94,\"texts\":[\"95\",\"Am\",\"Americium\",\"Actinid",
    "e\",\"3\",\"7\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],n",
    "ull,null]}],[\"create\",\"w203\",\"rwt.widgets.GridItem\",{\"parent\":\"",
    "w99\",\"index\":95,\"texts\":[\"96\",\"Cm\",\"Curium\",\"Actinide\",\"3",
    "\",\"7\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,nul",
    "l]}],[\"create\",\"w204\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",",
    "\"index\":96,\"texts\":[\"97\",\"Bk\",\"Berkelium\",\"Actinide\",\"3\",",
    "\"7\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,null]}",
    "],[\"create\",\"w205\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"in",
    "dex\":97,\"texts\":[\"98\",\"Cf\",\"Californium\",\"Actinide\",\"3\",\"7",
    "\"],\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,null]}],[",
    "\"create\",\"w206\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index",
    "\":98,\"texts\":[\"99\",\"Es\",\"Einsteinium\",\"Actinide\",\"3\",\"7\"]",
    ",\"cellBackgrounds\":[null,null,null,[173,127,168,255],null,null]}],[\"c",
    "reate\",\"w207\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":",
    "99,\"texts\":[\"100\",\"Fm\",\"Fermium\",\"Actinide\",\"3\",\"7\"],\"cel",
    "lBackgrounds\":[null,null,null,[173,127,168,255],null,null]}],[\"create",
    "\",\"w208\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":100,",
    "\"texts\":[\"101\",\"Md\",\"Mendelevium\",\"Actinide\",\"3\",\"7\"],\"ce",
    "llBackgrounds\":[null,null,null,[173,127,168,255],null,null]}],[\"create",
    "\",\"w209\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":101,",
    "\"texts\":[\"102\",\"No\",\"Nobelium\",\"Actinide\",\"3\",\"7\"],\"cellB",
    "ackgrounds\":[null,null,null,[173,127,168,255],null,null]}],[\"create\",",
    "\"w210\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":102,\"te",
    "xts\":[\"103\",\"Lr\",\"Lawrencium\",\"Actinide\",\"3\",\"7\"],\"cellBac",
    "kgrounds\":[null,null,null,[173,127,168,255],null,null]}],[\"create\",\"",
    "w211\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":103,\"text",
    "s\":[\"104\",\"Rf\",\"Rutherfordium\",\"Transition metal\",\"4\",\"7\"],",
    "\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}],[\"cre",
    "ate\",\"w212\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":10",
    "4,\"texts\":[\"105\",\"Db\",\"Dubnium\",\"Transition metal\",\"5\",\"7\"",
    "],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}],[\"c",
    "reate\",\"w213\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"index\":",
    "105,\"texts\":[\"106\",\"Sg\",\"Seaborgium\",\"Transition metal\",\"6\",",
    "\"7\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null]}]",
    ",[\"create\",\"w214\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"ind",
    "ex\":106,\"texts\":[\"107\",\"Bh\",\"Bohrium\",\"Transition metal\",\"7",
    "\",\"7\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,null",
    "]}],[\"create\",\"w215\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\",\"",
    "index\":107,\"texts\":[\"108\",\"Hs\",\"Hassium\",\"Transition metal\",",
    "\"8\",\"7\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],null,n",
    "ull]}],[\"create\",\"w216\",\"rwt.widgets.GridItem\",{\"parent\":\"w99\"",
    ",\"index\":108,\"texts\":[\"109\",\"Mt\",\"Meitnerium\",\"Transition met",
    "al\",\"9\",\"7\"],\"cellBackgrounds\":[null,null,null,[252,175,62,255],n",
    "ull,null]}],[\"create\",\"w217\",\"rwt.widgets.GridItem\",{\"parent\":\"",
    "w99\",\"index\":109,\"texts\":[\"110\",\"Ds\",\"Darmstadtium\",\"Transit",
    "ion metal\",\"10\",\"7\"],\"cellBackgrounds\":[null,null,null,[252,175,6",
    "2,255],null,null]}],[\"create\",\"w218\",\"rwt.widgets.GridItem\",{\"par",
    "ent\":\"w99\",\"index\":110,\"texts\":[\"111\",\"Rg\",\"Roentgenium\",\"",
    "Transition metal\",\"11\",\"7\"],\"cellBackgrounds\":[null,null,null,[25",
    "2,175,62,255],null,null]}],[\"create\",\"w219\",\"rwt.widgets.GridItem\"",
    ",{\"parent\":\"w99\",\"index\":111,\"texts\":[\"112\",\"Uub\",\"Ununbium",
    "\",\"Transition metal\",\"12\",\"7\"],\"cellBackgrounds\":[null,null,nul",
    "l,[252,175,62,255],null,null]}],[\"create\",\"w220\",\"rwt.widgets.GridI",
    "tem\",{\"parent\":\"w99\",\"index\":112,\"texts\":[\"113\",\"Uut\",\"Unu",
    "ntrium\",\"Poor metal\",\"13\",\"7\"],\"cellBackgrounds\":[null,null,nul",
    "l,[238,238,236,255],null,null]}],[\"create\",\"w221\",\"rwt.widgets.Grid",
    "Item\",{\"parent\":\"w99\",\"index\":113,\"texts\":[\"114\",\"Uuq\",\"Un",
    "unquadium\",\"Poor metal\",\"14\",\"7\"],\"cellBackgrounds\":[null,null,",
    "null,[238,238,236,255],null,null]}],[\"create\",\"w222\",\"rwt.widgets.G",
    "ridItem\",{\"parent\":\"w99\",\"index\":114,\"texts\":[\"115\",\"Uup\",",
    "\"Ununpentium\",\"Poor metal\",\"15\",\"7\"],\"cellBackgrounds\":[null,n",
    "ull,null,[238,238,236,255],null,null]}],[\"create\",\"w223\",\"rwt.widge",
    "ts.GridItem\",{\"parent\":\"w99\",\"index\":115,\"texts\":[\"116\",\"Uuh",
    "\",\"Ununhexium\",\"Poor metal\",\"16\",\"7\"],\"cellBackgrounds\":[null",
    ",null,null,[238,238,236,255],null,null]}],[\"create\",\"w224\",\"rwt.wid",
    "gets.GridItem\",{\"parent\":\"w99\",\"index\":116,\"texts\":[\"117\",\"U",
    "us\",\"Ununseptium\",\"Halogen\",\"17\",\"7\"],\"cellBackgrounds\":[null",
    ",null,null,[252,233,79,255],null,null]}],[\"create\",\"w225\",\"rwt.widg",
    "ets.GridItem\",{\"parent\":\"w99\",\"index\":117,\"texts\":[\"118\",\"Uu",
    "o\",\"Ununoctium\",\"Noble gas\",\"18\",\"7\"],\"cellBackgrounds\":[null",
    ",null,null,[114,159,207,255],null,null]}],[\"create\",\"w226\",\"rwt.wid",
    "gets.Composite\",{\"parent\":\"w97\",\"style\":[\"BORDER\"],\"bounds\":[",
    "10,464,988,25],\"children\":[\"w227\"],\"tabIndex\":-1,\"clientArea\":[0",
    ",0,986,23]}],[\"create\",\"w227\",\"rwt.widgets.Label\",{\"parent\":\"w2",
    "26\",\"style\":[\"NONE\"],\"bounds\":[10,10,966,3],\"tabIndex\":-1,\"tex",
    "t\":\"Hydrogen (H)\"}],[\"create\",\"w228\",\"rwt.widgets.Label\",{\"par",
    "ent\":\"w97\",\"style\":[\"WRAP\"],\"bounds\":[10,499,988,16],\"tabIndex",
    "\":-1,\"foreground\":[150,150,150,255],\"font\":[[\"Verdana\",\"Lucida S",
    "ans\",\"Arial\",\"Helvetica\",\"sans-serif\"],10,false,false],\"text\":",
    "\"Shortcuts: [CTRL+F] - Filter | Sort by: [CTRL+R] - Number, [CTRL+Y] - ",
    "Symbol, [CTRL+N] - Name, [CTRL+S] - Series, [CTRL+G] - Group, [CTRL+E] -",
    " Period\"}],[\"set\",\"w1\",{\"focusControl\":\"w99\"}],[\"call\",\"rwt.",
    "client.BrowserNavigation\",\"addToHistory\",{\"entries\":[[\"tableviewer",
    "\",\"TableViewer\"]]}]]}",
);

// The index of each name by a hash of it, as minimal-json keeps one: 32
// slots, each the index plus one, 0 for empty.
#[derive(Default)]
struct HashIndexTable {
    slots: [i32; 32],
}

impl HashIndexTable {
    fn add(&mut self, name: &str, index: i32) {
        let slot = Self::hash_slot_for(name);
        self.slots[slot] = if index < 0xff { (index + 1) & 0xff } else { 0 };
    }

    fn get(&self, name: &str) -> i32 {
        (self.slots[Self::hash_slot_for(name)] & 0xff) - 1
    }

    // Not a proper hash, but sufficient for the benchmark, and very portable.
    fn hash_slot_for(name: &str) -> usize {
        let hash = (name.len() as i32).wrapping_mul(1402589);
        (hash & 31) as usize
    }
}

#[derive(Default)]
struct JsonObject {
    names: Vec<String>,
    values: Vec<JsonValue>,
    table: HashIndexTable,
}

impl JsonObject {
    fn add(&mut self, name: String, value: JsonValue) {
        self.table.add(&name, self.names.len() as i32);
        self.names.push(name);
        self.values.push(value);
    }

    fn get(&self, name: &str) -> &JsonValue {
        let index = self.table.get(name);
        if index != -1 && self.names[index as usize] == name {
            return &self.values[index as usize];
        }
        unimplemented!("not relevant for the benchmark")
    }
}

#[allow(dead_code)]
enum JsonValue {
    Object(JsonObject),
    Array(Vec<JsonValue>),
    Number(String),
    String(String),
    Null,
    True,
    False,
}

#[derive(Debug)]
struct ParseError {
    message: String,
    line: i32,
    column: i32,
}

struct Parser<'a> {
    input: &'a [u8],
    index: usize,
    line: i32,
    column: i32,
    current: Option<u8>,
    capture_buffer: Vec<u8>,
    capture_start: usize,
}

type Parsed<T> = Result<T, ParseError>;

impl<'a> Parser<'a> {
    fn new(input: &'a str) -> Self {
        Parser {
            input: input.as_bytes(),
            index: usize::MAX,
            line: 1,
            column: 0,
            current: None,
            capture_buffer: Vec::new(),
            capture_start: 0,
        }
    }

    fn parse(mut self) -> Parsed<JsonValue> {
        self.read();
        self.skip_white_space();
        let result = self.read_value()?;
        self.skip_white_space();
        if self.current.is_some() {
            return Err(self.error("Unexpected character"));
        }
        Ok(result)
    }

    fn read_value(&mut self) -> Parsed<JsonValue> {
        match self.current {
            Some(b'n') => self.read_null(),
            Some(b't') => self.read_true(),
            Some(b'f') => self.read_false(),
            Some(b'"') => Ok(JsonValue::String(self.read_string_internal()?)),
            Some(b'[') => self.read_array(),
            Some(b'{') => self.read_object(),
            Some(b'-' | b'0'..=b'9') => self.read_number(),
            _ => Err(self.expected("value")),
        }
    }

    fn read_object(&mut self) -> Parsed<JsonValue> {
        self.read();
        let mut object = JsonObject::default();
        self.skip_white_space();
        if self.read_char(b'}') {
            return Ok(JsonValue::Object(object));
        }
        loop {
            self.skip_white_space();
            let name = self.read_name()?;
            self.skip_white_space();
            if !self.read_char(b':') {
                return Err(self.expected("':'"));
            }
            self.skip_white_space();
            let value = self.read_value()?;
            object.add(name, value);
            self.skip_white_space();
            if !self.read_char(b',') {
                break;
            }
        }
        if !self.read_char(b'}') {
            return Err(self.expected("',' or '}'"));
        }
        Ok(JsonValue::Object(object))
    }

    fn read_name(&mut self) -> Parsed<String> {
        if self.current != Some(b'"') {
            return Err(self.expected("name"));
        }
        self.read_string_internal()
    }

    fn read_array(&mut self) -> Parsed<JsonValue> {
        self.read();
        let mut array = Vec::new();
        self.skip_white_space();
        if self.read_char(b']') {
            return Ok(JsonValue::Array(array));
        }
        loop {
            self.skip_white_space();
            array.push(self.read_value()?);
            self.skip_white_space();
            if !self.read_char(b',') {
                break;
            }
        }
        if !self.read_char(b']') {
            return Err(self.expected("',' or ']'"));
        }
        Ok(JsonValue::Array(array))
    }

    fn read_null(&mut self) -> Parsed<JsonValue> {
        self.read();
        self.read_required_char(b'u')?;
        self.read_required_char(b'l')?;
        self.read_required_char(b'l')?;
        Ok(JsonValue::Null)
    }

    fn read_true(&mut self) -> Parsed<JsonValue> {
        self.read();
        self.read_required_char(b'r')?;
        self.read_required_char(b'u')?;
        self.read_required_char(b'e')?;
        Ok(JsonValue::True)
    }

    fn read_false(&mut self) -> Parsed<JsonValue> {
        self.read();
        self.read_required_char(b'a')?;
        self.read_required_char(b'l')?;
        self.read_required_char(b's')?;
        self.read_required_char(b'e')?;
        Ok(JsonValue::False)
    }

    fn read_required_char(&mut self, ch: u8) -> Parsed<()> {
        if !self.read_char(ch) {
            return Err(self.expected(&format!("'{}'", ch as char)));
        }
        Ok(())
    }

    fn read_string_internal(&mut self) -> Parsed<String> {
        self.read();
        self.start_capture();
        loop {
            match self.current {
                Some(b'"') => break,
                Some(b'\\') => {
                    self.pause_capture();
                    self.read_escape()?;
                    self.start_capture();
                }
                Some(_) => self.read(),
                None => return Err(self.expected("'\"'")),
            }
        }
        let string = self.end_capture();
        self.read();
        Ok(string)
    }

    fn read_escape(&mut self) -> Parsed<()> {
        self.read();
        let c = match self.current {
            Some(c @ (b'"' | b'/' | b'\\')) => c,
            Some(b'b') => b'\x08',
            Some(b'f') => b'\x0c',
            Some(b'n') => b'\n',
            Some(b'r') => b'\r',
            Some(b't') => b'\t',
            _ => return Err(self.expected("valid escape sequence")),
        };
        self.capture_buffer.push(c);
        self.read();
        Ok(())
    }

    fn read_number(&mut self) -> Parsed<JsonValue> {
        self.start_capture();
        self.read_char(b'-');
        let first_digit = self.current;
        if !self.read_digit() {
            return Err(self.expected("digit"));
        }
        if first_digit != Some(b'0') {
            while self.read_digit() {}
        }
        self.read_fraction()?;
        self.read_exponent()?;
        Ok(JsonValue::Number(self.end_capture()))
    }

    fn read_fraction(&mut self) -> Parsed<bool> {
        if !self.read_char(b'.') {
            return Ok(false);
        }
        if !self.read_digit() {
            return Err(self.expected("digit"));
        }
        while self.read_digit() {}
        Ok(true)
    }

    fn read_exponent(&mut self) -> Parsed<bool> {
        if !self.read_char(b'e') && !self.read_char(b'E') {
            return Ok(false);
        }
        if !self.read_char(b'+') {
            self.read_char(b'-');
        }
        if !self.read_digit() {
            return Err(self.expected("digit"));
        }
        while self.read_digit() {}
        Ok(true)
    }

    fn read_char(&mut self, ch: u8) -> bool {
        if self.current != Some(ch) {
            return false;
        }
        self.read();
        true
    }

    fn read_digit(&mut self) -> bool {
        if !self.is_digit() {
            return false;
        }
        self.read();
        true
    }

    fn skip_white_space(&mut self) {
        while self.is_white_space() {
            self.read();
        }
    }

    fn read(&mut self) {
        if self.current == Some(b'\n') {
            self.line += 1;
            self.column = 0;
        }
        self.index = self.index.wrapping_add(1);
        self.current = self.input.get(self.index).copied();
    }

    fn start_capture(&mut self) {
        self.capture_start = self.index;
    }

    // The end of the captured text, past its last byte.
    fn capture_end(&self) -> usize {
        self.index.min(self.input.len())
    }

    fn pause_capture(&mut self) {
        let end = self.capture_end();
        self.capture_buffer
            .extend_from_slice(&self.input[self.capture_start..end]);
    }

    fn end_capture(&mut self) -> String {
        let end = self.capture_end();
        let captured = if self.capture_buffer.is_empty() {
            self.input[self.capture_start..end].to_vec()
        } else {
            self.capture_buffer
                .extend_from_slice(&self.input[self.capture_start..end]);
            std::mem::take(&mut self.capture_buffer)
        };
        String::from_utf8(captured).expect("the input is text")
    }

    fn expected(&self, expected: &str) -> ParseError {
        if self.current.is_none() {
            return self.error("Unexpected end of input");
        }
        self.error(&format!("Expected {expected}"))
    }

    fn error(&self, message: &str) -> ParseError {
        ParseError {
            message: message.to_string(),
            line: self.line,
            column: self.column - 1,
        }
    }

    fn is_white_space(&self) -> bool {
        matches!(self.current, Some(b' ' | b'\t' | b'\n' | b'\r'))
    }

    fn is_digit(&self) -> bool {
        matches!(self.current, Some(b'0'..=b'9'))
    }
}

// How many operations the document has, if it is what the benchmark expects.
fn operations(result: &JsonValue) -> Option<usize> {
    let JsonValue::Object(object) = result else {
        return None;
    };
    let JsonValue::Object(_) = object.get("head") else {
        return None;
    };
    let JsonValue::Array(operations) = object.get("operations") else {
        return None;
    };
    (operations.len() == 156).then_some(operations.len())
}

// The document with `n` for its request counter in place of AWFY's 4.
fn document(n: u64) -> String {
    const COUNTER_PREFIX: &str = "{\"head\":{\"requestCounter\":";
    let after_counter = &RAP_BENCHMARK_MINIFIED[COUNTER_PREFIX.len() + 1..];
    format!("{COUNTER_PREFIX}{n}{after_counter}")
}

fn main() {
    let parses: u64 = match std::env::args().nth(1).and_then(|a| a.parse().ok()) {
        Some(n) if n > 0 => n,
        _ => {
            eprintln!("usage: json NUMBER-OF-PARSES");
            std::process::exit(2);
        }
    };
    let mut count = 0;
    for i in 1..=parses {
        let text = document(i);
        match Parser::new(&text).parse() {
            Ok(result) => match operations(&result) {
                Some(n) => count = n,
                None => {
                    println!("not the expected content");
                    std::process::exit(1);
                }
            },
            Err(e) => {
                println!("{} at {}:{}", e.message, e.line, e.column);
                std::process::exit(1);
            }
        }
    }
    println!("{parses} parses");
    println!("{count} operations, as expected");
}
