// Json: parse a 25 KB JSON document N times into a tree of values, one
// character at a time, and check that each has the expected content.
// A Goose translation of Are We Fast Yet's benchmarks/C++/src/json.h (MIT,
// Stefan Marr; its values follow the minimal-json library, MIT, EclipseSource),
// changed to take its number of parses as an argument and to parse the
// document with the parse's number for its request counter, so that no
// compiler can parse it once, as a constant. A value is an enum where AWFY
// has a class for each kind, the character being read is a byte where AWFY
// holds a one-character string, and a parse error ends the program where
// AWFY throws. A parse's values, the children of each array and object, and
// the bytes of its strings are each one array of the parse's own.
import std;
import os;

// The document AWFY parses, 25,820 bytes of a RAP web client's protocol, a
// line of this text at a time.
let RAP_BENCHMARK_MINIFIED = """
    {"head":{"requestCounter":4},"operations":[["destroy","w54"],["set","w2",{"a
    ctiveControl":"w99"}],["set","w21",{"customVariant":"variant_navigation"}],[
    "set","w28",{"customVariant":"variant_selected"}],["set","w53",{"children":[
    "w95"]}],["create","w95","rwt.widgets.Composite",{"parent":"w53","style":["N
    ONE"],"bounds":[0,0,1008,586],"children":["w96","w97"],"tabIndex":-1,"client
    Area":[0,0,1008,586]}],["create","w96","rwt.widgets.Label",{"parent":"w95","
    style":["NONE"],"bounds":[10,30,112,26],"tabIndex":-1,"customVariant":"varia
    nt_pageHeadline","text":"TableViewer"}],["create","w97","rwt.widgets.Composi
    te",{"parent":"w95","style":["NONE"],"bounds":[0,61,1008,525],"children":["w
    98","w99","w226","w228"],"tabIndex":-1,"clientArea":[0,0,1008,525]}],["creat
    e","w98","rwt.widgets.Text",{"parent":"w97","style":["LEFT","SINGLE","BORDER
    "],"bounds":[10,10,988,32],"tabIndex":22,"activeKeys":["#13","#27","#40"]}],
    ["listen","w98",{"KeyDown":true,"Modify":true}],["create","w99","rwt.widgets
    .Grid",{"parent":"w97","style":["SINGLE","BORDER"],"appearance":"table","ind
    entionWidth":0,"treeColumn":-1,"markupEnabled":false}],["create","w100","rwt
    .widgets.ScrollBar",{"parent":"w99","style":["HORIZONTAL"]}],["create","w101
    ","rwt.widgets.ScrollBar",{"parent":"w99","style":["VERTICAL"]}],["set","w99
    ",{"bounds":[10,52,988,402],"children":[],"tabIndex":23,"activeKeys":["CTRL+
    #70","CTRL+#78","CTRL+#82","CTRL+#89","CTRL+#83","CTRL+#71","CTRL+#69"],"can
    celKeys":["CTRL+#70","CTRL+#78","CTRL+#82","CTRL+#89","CTRL+#83","CTRL+#71",
    "CTRL+#69"]}],["listen","w99",{"MouseDown":true,"MouseUp":true,"MouseDoubleC
    lick":true,"KeyDown":true}],["set","w99",{"itemCount":118,"itemHeight":28,"i
    temMetrics":[[0,0,50,3,0,3,44],[1,50,50,53,0,53,44],[2,100,140,103,0,103,134
    ],[3,240,180,243,0,243,174],[4,420,50,423,0,423,44],[5,470,50,473,0,473,44]]
    ,"columnCount":6,"headerHeight":35,"headerVisible":true,"linesVisible":true,
    "focusItem":"w108","selection":["w108"]}],["listen","w99",{"Selection":true,
    "DefaultSelection":true}],["set","w99",{"enableCellToolTip":true}],["listen"
    ,"w100",{"Selection":true}],["set","w101",{"visibility":true}],["listen","w1
    01",{"Selection":true}],["create","w102","rwt.widgets.GridColumn",{"parent":
    "w99","text":"Nr.","width":50,"moveable":true}],["listen","w102",{"Selection
    ":true}],["create","w103","rwt.widgets.GridColumn",{"parent":"w99","text":"S
    ym.","index":1,"left":50,"width":50,"moveable":true}],["listen","w103",{"Sel
    ection":true}],["create","w104","rwt.widgets.GridColumn",{"parent":"w99","te
    xt":"Name","index":2,"left":100,"width":140,"moveable":true}],["listen","w10
    4",{"Selection":true}],["create","w105","rwt.widgets.GridColumn",{"parent":"
    w99","text":"Series","index":3,"left":240,"width":180,"moveable":true}],["li
    sten","w105",{"Selection":true}],["create","w106","rwt.widgets.GridColumn",{
    "parent":"w99","text":"Group","index":4,"left":420,"width":50,"moveable":tru
    e}],["listen","w106",{"Selection":true}],["create","w107","rwt.widgets.GridC
    olumn",{"parent":"w99","text":"Period","index":5,"left":470,"width":50,"move
    able":true}],["listen","w107",{"Selection":true}],["create","w108","rwt.widg
    ets.GridItem",{"parent":"w99","index":0,"texts":["1","H","Hydrogen","Nonmeta
    l","1","1"],"cellBackgrounds":[null,null,null,[138,226,52,255],null,null]}],
    ["create","w109","rwt.widgets.GridItem",{"parent":"w99","index":1,"texts":["
    2","He","Helium","Noble gas","18","1"],"cellBackgrounds":[null,null,null,[11
    4,159,207,255],null,null]}],["create","w110","rwt.widgets.GridItem",{"parent
    ":"w99","index":2,"texts":["3","Li","Lithium","Alkali metal","1","2"],"cellB
    ackgrounds":[null,null,null,[239,41,41,255],null,null]}],["create","w111","r
    wt.widgets.GridItem",{"parent":"w99","index":3,"texts":["4","Be","Beryllium"
    ,"Alkaline earth metal","2","2"],"cellBackgrounds":[null,null,null,[233,185,
    110,255],null,null]}],["create","w112","rwt.widgets.GridItem",{"parent":"w99
    ","index":4,"texts":["5","B","Boron","Metalloid","13","2"],"cellBackgrounds"
    :[null,null,null,[156,159,153,255],null,null]}],["create","w113","rwt.widget
    s.GridItem",{"parent":"w99","index":5,"texts":["6","C","Carbon","Nonmetal","
    14","2"],"cellBackgrounds":[null,null,null,[138,226,52,255],null,null]}],["c
    reate","w114","rwt.widgets.GridItem",{"parent":"w99","index":6,"texts":["7",
    "N","Nitrogen","Nonmetal","15","2"],"cellBackgrounds":[null,null,null,[138,2
    26,52,255],null,null]}],["create","w115","rwt.widgets.GridItem",{"parent":"w
    99","index":7,"texts":["8","O","Oxygen","Nonmetal","16","2"],"cellBackground
    s":[null,null,null,[138,226,52,255],null,null]}],["create","w116","rwt.widge
    ts.GridItem",{"parent":"w99","index":8,"texts":["9","F","Fluorine","Halogen"
    ,"17","2"],"cellBackgrounds":[null,null,null,[252,233,79,255],null,null]}],[
    "create","w117","rwt.widgets.GridItem",{"parent":"w99","index":9,"texts":["1
    0","Ne","Neon","Noble gas","18","2"],"cellBackgrounds":[null,null,null,[114,
    159,207,255],null,null]}],["create","w118","rwt.widgets.GridItem",{"parent":
    "w99","index":10,"texts":["11","Na","Sodium","Alkali metal","1","3"],"cellBa
    ckgrounds":[null,null,null,[239,41,41,255],null,null]}],["create","w119","rw
    t.widgets.GridItem",{"parent":"w99","index":11,"texts":["12","Mg","Magnesium
    ","Alkaline earth metal","2","3"],"cellBackgrounds":[null,null,null,[233,185
    ,110,255],null,null]}],["create","w120","rwt.widgets.GridItem",{"parent":"w9
    9","index":12,"texts":["13","Al","Aluminium","Poor metal","13","3"],"cellBac
    kgrounds":[null,null,null,[238,238,236,255],null,null]}],["create","w121","r
    wt.widgets.GridItem",{"parent":"w99","index":13,"texts":["14","Si","Silicon"
    ,"Metalloid","14","3"],"cellBackgrounds":[null,null,null,[156,159,153,255],n
    ull,null]}],["create","w122","rwt.widgets.GridItem",{"parent":"w99","index":
    14,"texts":["15","P","Phosphorus","Nonmetal","15","3"],"cellBackgrounds":[nu
    ll,null,null,[138,226,52,255],null,null]}],["create","w123","rwt.widgets.Gri
    dItem",{"parent":"w99","index":15,"texts":["16","S","Sulfur","Nonmetal","16"
    ,"3"],"cellBackgrounds":[null,null,null,[138,226,52,255],null,null]}],["crea
    te","w124","rwt.widgets.GridItem",{"parent":"w99","index":16,"texts":["17","
    Cl","Chlorine","Halogen","17","3"],"cellBackgrounds":[null,null,null,[252,23
    3,79,255],null,null]}],["create","w125","rwt.widgets.GridItem",{"parent":"w9
    9","index":17,"texts":["18","Ar","Argon","Noble gas","18","3"],"cellBackgrou
    nds":[null,null,null,[114,159,207,255],null,null]}],["create","w126","rwt.wi
    dgets.GridItem",{"parent":"w99","index":18,"texts":["19","K","Potassium","Al
    kali metal","1","4"],"cellBackgrounds":[null,null,null,[239,41,41,255],null,
    null]}],["create","w127","rwt.widgets.GridItem",{"parent":"w99","index":19,"
    texts":["20","Ca","Calcium","Alkaline earth metal","2","4"],"cellBackgrounds
    ":[null,null,null,[233,185,110,255],null,null]}],["create","w128","rwt.widge
    ts.GridItem",{"parent":"w99","index":20,"texts":["21","Sc","Scandium","Trans
    ition metal","3","4"],"cellBackgrounds":[null,null,null,[252,175,62,255],nul
    l,null]}],["create","w129","rwt.widgets.GridItem",{"parent":"w99","index":21
    ,"texts":["22","Ti","Titanium","Transition metal","4","4"],"cellBackgrounds"
    :[null,null,null,[252,175,62,255],null,null]}],["create","w130","rwt.widgets
    .GridItem",{"parent":"w99","index":22,"texts":["23","V","Vanadium","Transiti
    on metal","5","4"],"cellBackgrounds":[null,null,null,[252,175,62,255],null,n
    ull]}],["create","w131","rwt.widgets.GridItem",{"parent":"w99","index":23,"t
    exts":["24","Cr","Chromium","Transition metal","6","4"],"cellBackgrounds":[n
    ull,null,null,[252,175,62,255],null,null]}],["create","w132","rwt.widgets.Gr
    idItem",{"parent":"w99","index":24,"texts":["25","Mn","Manganese","Transitio
    n metal","7","4"],"cellBackgrounds":[null,null,null,[252,175,62,255],null,nu
    ll]}],["create","w133","rwt.widgets.GridItem",{"parent":"w99","index":25,"te
    xts":["26","Fe","Iron","Transition metal","8","4"],"cellBackgrounds":[null,n
    ull,null,[252,175,62,255],null,null]}],["create","w134","rwt.widgets.GridIte
    m",{"parent":"w99","index":26,"texts":["27","Co","Cobalt","Transition metal"
    ,"9","4"],"cellBackgrounds":[null,null,null,[252,175,62,255],null,null]}],["
    create","w135","rwt.widgets.GridItem",{"parent":"w99","index":27,"texts":["2
    8","Ni","Nickel","Transition metal","10","4"],"cellBackgrounds":[null,null,n
    ull,[252,175,62,255],null,null]}],["create","w136","rwt.widgets.GridItem",{"
    parent":"w99","index":28,"texts":["29","Cu","Copper","Transition metal","11"
    ,"4"],"cellBackgrounds":[null,null,null,[252,175,62,255],null,null]}],["crea
    te","w137","rwt.widgets.GridItem",{"parent":"w99","index":29,"texts":["30","
    Zn","Zinc","Transition metal","12","4"],"cellBackgrounds":[null,null,null,[2
    52,175,62,255],null,null]}],["create","w138","rwt.widgets.GridItem",{"parent
    ":"w99","index":30,"texts":["31","Ga","Gallium","Poor metal","13","4"],"cell
    Backgrounds":[null,null,null,[238,238,236,255],null,null]}],["create","w139"
    ,"rwt.widgets.GridItem",{"parent":"w99","index":31,"texts":["32","Ge","Germa
    nium","Metalloid","14","4"],"cellBackgrounds":[null,null,null,[156,159,153,2
    55],null,null]}],["create","w140","rwt.widgets.GridItem",{"parent":"w99","in
    dex":32,"texts":["33","As","Arsenic","Metalloid","15","4"],"cellBackgrounds"
    :[null,null,null,[156,159,153,255],null,null]}],["create","w141","rwt.widget
    s.GridItem",{"parent":"w99","index":33,"texts":["34","Se","Selenium","Nonmet
    al","16","4"],"cellBackgrounds":[null,null,null,[138,226,52,255],null,null]}
    ],["create","w142","rwt.widgets.GridItem",{"parent":"w99","index":34,"texts"
    :["35","Br","Bromine","Halogen","17","4"],"cellBackgrounds":[null,null,null,
    [252,233,79,255],null,null]}],["create","w143","rwt.widgets.GridItem",{"pare
    nt":"w99","index":35,"texts":["36","Kr","Krypton","Noble gas","18","4"],"cel
    lBackgrounds":[null,null,null,[114,159,207,255],null,null]}],["create","w144
    ","rwt.widgets.GridItem",{"parent":"w99","index":36,"texts":["37","Rb","Rubi
    dium","Alkali metal","1","5"],"cellBackgrounds":[null,null,null,[239,41,41,2
    55],null,null]}],["create","w145","rwt.widgets.GridItem",{"parent":"w99","in
    dex":37,"texts":["38","Sr","Strontium","Alkaline earth metal","2","5"],"cell
    Backgrounds":[null,null,null,[233,185,110,255],null,null]}],["create","w146"
    ,"rwt.widgets.GridItem",{"parent":"w99","index":38,"texts":["39","Y","Yttriu
    m","Transition metal","3","5"],"cellBackgrounds":[null,null,null,[252,175,62
    ,255],null,null]}],["create","w147","rwt.widgets.GridItem",{"parent":"w99","
    index":39,"texts":["40","Zr","Zirconium","Transition metal","4","5"],"cellBa
    ckgrounds":[null,null,null,[252,175,62,255],null,null]}],["create","w148","r
    wt.widgets.GridItem",{"parent":"w99","index":40,"texts":["41","Nb","Niobium"
    ,"Transition metal","5","5"],"cellBackgrounds":[null,null,null,[252,175,62,2
    55],null,null]}],["create","w149","rwt.widgets.GridItem",{"parent":"w99","in
    dex":41,"texts":["42","Mo","Molybdenum","Transition metal","6","5"],"cellBac
    kgrounds":[null,null,null,[252,175,62,255],null,null]}],["create","w150","rw
    t.widgets.GridItem",{"parent":"w99","index":42,"texts":["43","Tc","Technetiu
    m","Transition metal","7","5"],"cellBackgrounds":[null,null,null,[252,175,62
    ,255],null,null]}],["create","w151","rwt.widgets.GridItem",{"parent":"w99","
    index":43,"texts":["44","Ru","Ruthenium","Transition metal","8","5"],"cellBa
    ckgrounds":[null,null,null,[252,175,62,255],null,null]}],["create","w152","r
    wt.widgets.GridItem",{"parent":"w99","index":44,"texts":["45","Rh","Rhodium"
    ,"Transition metal","9","5"],"cellBackgrounds":[null,null,null,[252,175,62,2
    55],null,null]}],["create","w153","rwt.widgets.GridItem",{"parent":"w99","in
    dex":45,"texts":["46","Pd","Palladium","Transition metal","10","5"],"cellBac
    kgrounds":[null,null,null,[252,175,62,255],null,null]}],["create","w154","rw
    t.widgets.GridItem",{"parent":"w99","index":46,"texts":["47","Ag","Silver","
    Transition metal","11","5"],"cellBackgrounds":[null,null,null,[252,175,62,25
    5],null,null]}],["create","w155","rwt.widgets.GridItem",{"parent":"w99","ind
    ex":47,"texts":["48","Cd","Cadmium","Transition metal","12","5"],"cellBackgr
    ounds":[null,null,null,[252,175,62,255],null,null]}],["create","w156","rwt.w
    idgets.GridItem",{"parent":"w99","index":48,"texts":["49","In","Indium","Poo
    r metal","13","5"],"cellBackgrounds":[null,null,null,[238,238,236,255],null,
    null]}],["create","w157","rwt.widgets.GridItem",{"parent":"w99","index":49,"
    texts":["50","Sn","Tin","Poor metal","14","5"],"cellBackgrounds":[null,null,
    null,[238,238,236,255],null,null]}],["create","w158","rwt.widgets.GridItem",
    {"parent":"w99","index":50,"texts":["51","Sb","Antimony","Metalloid","15","5
    "],"cellBackgrounds":[null,null,null,[156,159,153,255],null,null]}],["create
    ","w159","rwt.widgets.GridItem",{"parent":"w99","index":51,"texts":["52","Te
    ","Tellurium","Metalloid","16","5"],"cellBackgrounds":[null,null,null,[156,1
    59,153,255],null,null]}],["create","w160","rwt.widgets.GridItem",{"parent":"
    w99","index":52,"texts":["53","I","Iodine","Halogen","17","5"],"cellBackgrou
    nds":[null,null,null,[252,233,79,255],null,null]}],["create","w161","rwt.wid
    gets.GridItem",{"parent":"w99","index":53,"texts":["54","Xe","Xenon","Noble g
    as","18","5"],"cellBackgrounds":[null,null,null,[114,159,207,255],null,null]
    }],["create","w162","rwt.widgets.GridItem",{"parent":"w99","index":54,"texts
    ":["55","Cs","Caesium","Alkali metal","1","6"],"cellBackgrounds":[null,null,
    null,[239,41,41,255],null,null]}],["create","w163","rwt.widgets.GridItem",{"
    parent":"w99","index":55,"texts":["56","Ba","Barium","Alkaline earth metal",
    "2","6"],"cellBackgrounds":[null,null,null,[233,185,110,255],null,null]}],["
    create","w164","rwt.widgets.GridItem",{"parent":"w99","index":56,"texts":["5
    7","La","Lanthanum","Lanthanide","3","6"],"cellBackgrounds":[null,null,null,
    [173,127,168,255],null,null]}],["create","w165","rwt.widgets.GridItem",{"par
    ent":"w99","index":57,"texts":["58","Ce","Cerium","Lanthanide","3","6"],"cel
    lBackgrounds":[null,null,null,[173,127,168,255],null,null]}],["create","w166
    ","rwt.widgets.GridItem",{"parent":"w99","index":58,"texts":["59","Pr","Pras
    eodymium","Lanthanide","3","6"],"cellBackgrounds":[null,null,null,[173,127,1
    68,255],null,null]}],["create","w167","rwt.widgets.GridItem",{"parent":"w99"
    ,"index":59,"texts":["60","Nd","Neodymium","Lanthanide","3","6"],"cellBackgr
    ounds":[null,null,null,[173,127,168,255],null,null]}],["create","w168","rwt.
    widgets.GridItem",{"parent":"w99","index":60,"texts":["61","Pm","Promethium"
    ,"Lanthanide","3","6"],"cellBackgrounds":[null,null,null,[173,127,168,255],n
    ull,null]}],["create","w169","rwt.widgets.GridItem",{"parent":"w99","index":
    61,"texts":["62","Sm","Samarium","Lanthanide","3","6"],"cellBackgrounds":[nu
    ll,null,null,[173,127,168,255],null,null]}],["create","w170","rwt.widgets.Gr
    idItem",{"parent":"w99","index":62,"texts":["63","Eu","Europium","Lanthanide
    ","3","6"],"cellBackgrounds":[null,null,null,[173,127,168,255],null,null]}],
    ["create","w171","rwt.widgets.GridItem",{"parent":"w99","index":63,"texts":[
    "64","Gd","Gadolinium","Lanthanide","3","6"],"cellBackgrounds":[null,null,nu
    ll,[173,127,168,255],null,null]}],["create","w172","rwt.widgets.GridItem",{"
    parent":"w99","index":64,"texts":["65","Tb","Terbium","Lanthanide","3","6"],
    "cellBackgrounds":[null,null,null,[173,127,168,255],null,null]}],["create","
    w173","rwt.widgets.GridItem",{"parent":"w99","index":65,"texts":["66","Dy","
    Dysprosium","Lanthanide","3","6"],"cellBackgrounds":[null,null,null,[173,127
    ,168,255],null,null]}],["create","w174","rwt.widgets.GridItem",{"parent":"w9
    9","index":66,"texts":["67","Ho","Holmium","Lanthanide","3","6"],"cellBackgr
    ounds":[null,null,null,[173,127,168,255],null,null]}],["create","w175","rwt.
    widgets.GridItem",{"parent":"w99","index":67,"texts":["68","Er","Erbium","La
    nthanide","3","6"],"cellBackgrounds":[null,null,null,[173,127,168,255],null,
    null]}],["create","w176","rwt.widgets.GridItem",{"parent":"w99","index":68,"
    texts":["69","Tm","Thulium","Lanthanide","3","6"],"cellBackgrounds":[null,nu
    ll,null,[173,127,168,255],null,null]}],["create","w177","rwt.widgets.GridIte
    m",{"parent":"w99","index":69,"texts":["70","Yb","Ytterbium","Lanthanide","3
    ","6"],"cellBackgrounds":[null,null,null,[173,127,168,255],null,null]}],["cr
    eate","w178","rwt.widgets.GridItem",{"parent":"w99","index":70,"texts":["71"
    ,"Lu","Lutetium","Lanthanide","3","6"],"cellBackgrounds":[null,null,null,[17
    3,127,168,255],null,null]}],["create","w179","rwt.widgets.GridItem",{"parent
    ":"w99","index":71,"texts":["72","Hf","Hafnium","Transition metal","4","6"],
    "cellBackgrounds":[null,null,null,[252,175,62,255],null,null]}],["create","w
    180","rwt.widgets.GridItem",{"parent":"w99","index":72,"texts":["73","Ta","T
    antalum","Transition metal","5","6"],"cellBackgrounds":[null,null,null,[252,
    175,62,255],null,null]}],["create","w181","rwt.widgets.GridItem",{"parent":"
    w99","index":73,"texts":["74","W","Tungsten","Transition metal","6","6"],"ce
    llBackgrounds":[null,null,null,[252,175,62,255],null,null]}],["create","w182
    ","rwt.widgets.GridItem",{"parent":"w99","index":74,"texts":["75","Re","Rhen
    ium","Transition metal","7","6"],"cellBackgrounds":[null,null,null,[252,175,
    62,255],null,null]}],["create","w183","rwt.widgets.GridItem",{"parent":"w99"
    ,"index":75,"texts":["76","Os","Osmium","Transition metal","8","6"],"cellBac
    kgrounds":[null,null,null,[252,175,62,255],null,null]}],["create","w184","rw
    t.widgets.GridItem",{"parent":"w99","index":76,"texts":["77","Ir","Iridium",
    "Transition metal","9","6"],"cellBackgrounds":[null,null,null,[252,175,62,25
    5],null,null]}],["create","w185","rwt.widgets.GridItem",{"parent":"w99","ind
    ex":77,"texts":["78","Pt","Platinum","Transition metal","10","6"],"cellBackg
    rounds":[null,null,null,[252,175,62,255],null,null]}],["create","w186","rwt.
    widgets.GridItem",{"parent":"w99","index":78,"texts":["79","Au","Gold","Tran
    sition metal","11","6"],"cellBackgrounds":[null,null,null,[252,175,62,255],n
    ull,null]}],["create","w187","rwt.widgets.GridItem",{"parent":"w99","index":
    79,"texts":["80","Hg","Mercury","Transition metal","12","6"],"cellBackground
    s":[null,null,null,[252,175,62,255],null,null]}],["create","w188","rwt.widge
    ts.GridItem",{"parent":"w99","index":80,"texts":["81","Tl","Thallium","Poor m
    etal","13","6"],"cellBackgrounds":[null,null,null,[238,238,236,255],null,nul
    l]}],["create","w189","rwt.widgets.GridItem",{"parent":"w99","index":81,"tex
    ts":["82","Pb","Lead","Poor metal","14","6"],"cellBackgrounds":[null,null,nu
    ll,[238,238,236,255],null,null]}],["create","w190","rwt.widgets.GridItem",{"
    parent":"w99","index":82,"texts":["83","Bi","Bismuth","Poor metal","15","6"]
    ,"cellBackgrounds":[null,null,null,[238,238,236,255],null,null]}],["create",
    "w191","rwt.widgets.GridItem",{"parent":"w99","index":83,"texts":["84","Po",
    "Polonium","Metalloid","16","6"],"cellBackgrounds":[null,null,null,[156,159,
    153,255],null,null]}],["create","w192","rwt.widgets.GridItem",{"parent":"w99
    ","index":84,"texts":["85","At","Astatine","Halogen","17","6"],"cellBackgrou
    nds":[null,null,null,[252,233,79,255],null,null]}],["create","w193","rwt.wid
    gets.GridItem",{"parent":"w99","index":85,"texts":["86","Rn","Radon","Noble g
    as","18","6"],"cellBackgrounds":[null,null,null,[114,159,207,255],null,null]
    }],["create","w194","rwt.widgets.GridItem",{"parent":"w99","index":86,"texts
    ":["87","Fr","Francium","Alkali metal","1","7"],"cellBackgrounds":[null,null
    ,null,[239,41,41,255],null,null]}],["create","w195","rwt.widgets.GridItem",{
    "parent":"w99","index":87,"texts":["88","Ra","Radium","Alkaline earth metal"
    ,"2","7"],"cellBackgrounds":[null,null,null,[233,185,110,255],null,null]}],[
    "create","w196","rwt.widgets.GridItem",{"parent":"w99","index":88,"texts":["
    89","Ac","Actinium","Actinide","3","7"],"cellBackgrounds":[null,null,null,[1
    73,127,168,255],null,null]}],["create","w197","rwt.widgets.GridItem",{"paren
    t":"w99","index":89,"texts":["90","Th","Thorium","Actinide","3","7"],"cellBa
    ckgrounds":[null,null,null,[173,127,168,255],null,null]}],["create","w198","
    rwt.widgets.GridItem",{"parent":"w99","index":90,"texts":["91","Pa","Protact
    inium","Actinide","3","7"],"cellBackgrounds":[null,null,null,[173,127,168,25
    5],null,null]}],["create","w199","rwt.widgets.GridItem",{"parent":"w99","ind
    ex":91,"texts":["92","U","Uranium","Actinide","3","7"],"cellBackgrounds":[nu
    ll,null,null,[173,127,168,255],null,null]}],["create","w200","rwt.widgets.Gr
    idItem",{"parent":"w99","index":92,"texts":["93","Np","Neptunium","Actinide"
    ,"3","7"],"cellBackgrounds":[null,null,null,[173,127,168,255],null,null]}],[
    "create","w201","rwt.widgets.GridItem",{"parent":"w99","index":93,"texts":["
    94","Pu","Plutonium","Actinide","3","7"],"cellBackgrounds":[null,null,null,[
    173,127,168,255],null,null]}],["create","w202","rwt.widgets.GridItem",{"pare
    nt":"w99","index":94,"texts":["95","Am","Americium","Actinide","3","7"],"cel
    lBackgrounds":[null,null,null,[173,127,168,255],null,null]}],["create","w203
    ","rwt.widgets.GridItem",{"parent":"w99","index":95,"texts":["96","Cm","Curi
    um","Actinide","3","7"],"cellBackgrounds":[null,null,null,[173,127,168,255],
    null,null]}],["create","w204","rwt.widgets.GridItem",{"parent":"w99","index"
    :96,"texts":["97","Bk","Berkelium","Actinide","3","7"],"cellBackgrounds":[nu
    ll,null,null,[173,127,168,255],null,null]}],["create","w205","rwt.widgets.Gr
    idItem",{"parent":"w99","index":97,"texts":["98","Cf","Californium","Actinid
    e","3","7"],"cellBackgrounds":[null,null,null,[173,127,168,255],null,null]}]
    ,["create","w206","rwt.widgets.GridItem",{"parent":"w99","index":98,"texts":
    ["99","Es","Einsteinium","Actinide","3","7"],"cellBackgrounds":[null,null,nu
    ll,[173,127,168,255],null,null]}],["create","w207","rwt.widgets.GridItem",{"
    parent":"w99","index":99,"texts":["100","Fm","Fermium","Actinide","3","7"],"
    cellBackgrounds":[null,null,null,[173,127,168,255],null,null]}],["create","w
    208","rwt.widgets.GridItem",{"parent":"w99","index":100,"texts":["101","Md",
    "Mendelevium","Actinide","3","7"],"cellBackgrounds":[null,null,null,[173,127
    ,168,255],null,null]}],["create","w209","rwt.widgets.GridItem",{"parent":"w9
    9","index":101,"texts":["102","No","Nobelium","Actinide","3","7"],"cellBackg
    rounds":[null,null,null,[173,127,168,255],null,null]}],["create","w210","rwt
    .widgets.GridItem",{"parent":"w99","index":102,"texts":["103","Lr","Lawrenci
    um","Actinide","3","7"],"cellBackgrounds":[null,null,null,[173,127,168,255],
    null,null]}],["create","w211","rwt.widgets.GridItem",{"parent":"w99","index"
    :103,"texts":["104","Rf","Rutherfordium","Transition metal","4","7"],"cellBa
    ckgrounds":[null,null,null,[252,175,62,255],null,null]}],["create","w212","r
    wt.widgets.GridItem",{"parent":"w99","index":104,"texts":["105","Db","Dubniu
    m","Transition metal","5","7"],"cellBackgrounds":[null,null,null,[252,175,62
    ,255],null,null]}],["create","w213","rwt.widgets.GridItem",{"parent":"w99","
    index":105,"texts":["106","Sg","Seaborgium","Transition metal","6","7"],"cel
    lBackgrounds":[null,null,null,[252,175,62,255],null,null]}],["create","w214"
    ,"rwt.widgets.GridItem",{"parent":"w99","index":106,"texts":["107","Bh","Boh
    rium","Transition metal","7","7"],"cellBackgrounds":[null,null,null,[252,175
    ,62,255],null,null]}],["create","w215","rwt.widgets.GridItem",{"parent":"w99
    ","index":107,"texts":["108","Hs","Hassium","Transition metal","8","7"],"cel
    lBackgrounds":[null,null,null,[252,175,62,255],null,null]}],["create","w216"
    ,"rwt.widgets.GridItem",{"parent":"w99","index":108,"texts":["109","Mt","Mei
    tnerium","Transition metal","9","7"],"cellBackgrounds":[null,null,null,[252,
    175,62,255],null,null]}],["create","w217","rwt.widgets.GridItem",{"parent":"
    w99","index":109,"texts":["110","Ds","Darmstadtium","Transition metal","10",
    "7"],"cellBackgrounds":[null,null,null,[252,175,62,255],null,null]}],["creat
    e","w218","rwt.widgets.GridItem",{"parent":"w99","index":110,"texts":["111",
    "Rg","Roentgenium","Transition metal","11","7"],"cellBackgrounds":[null,null
    ,null,[252,175,62,255],null,null]}],["create","w219","rwt.widgets.GridItem",
    {"parent":"w99","index":111,"texts":["112","Uub","Ununbium","Transition meta
    l","12","7"],"cellBackgrounds":[null,null,null,[252,175,62,255],null,null]}]
    ,["create","w220","rwt.widgets.GridItem",{"parent":"w99","index":112,"texts"
    :["113","Uut","Ununtrium","Poor metal","13","7"],"cellBackgrounds":[null,nul
    l,null,[238,238,236,255],null,null]}],["create","w221","rwt.widgets.GridItem
    ",{"parent":"w99","index":113,"texts":["114","Uuq","Ununquadium","Poor metal
    ","14","7"],"cellBackgrounds":[null,null,null,[238,238,236,255],null,null]}]
    ,["create","w222","rwt.widgets.GridItem",{"parent":"w99","index":114,"texts"
    :["115","Uup","Ununpentium","Poor metal","15","7"],"cellBackgrounds":[null,n
    ull,null,[238,238,236,255],null,null]}],["create","w223","rwt.widgets.GridIt
    em",{"parent":"w99","index":115,"texts":["116","Uuh","Ununhexium","Poor meta
    l","16","7"],"cellBackgrounds":[null,null,null,[238,238,236,255],null,null]}
    ],["create","w224","rwt.widgets.GridItem",{"parent":"w99","index":116,"texts
    ":["117","Uus","Ununseptium","Halogen","17","7"],"cellBackgrounds":[null,nul
    l,null,[252,233,79,255],null,null]}],["create","w225","rwt.widgets.GridItem"
    ,{"parent":"w99","index":117,"texts":["118","Uuo","Ununoctium","Noble gas","
    18","7"],"cellBackgrounds":[null,null,null,[114,159,207,255],null,null]}],["
    create","w226","rwt.widgets.Composite",{"parent":"w97","style":["BORDER"],"b
    ounds":[10,464,988,25],"children":["w227"],"tabIndex":-1,"clientArea":[0,0,9
    86,23]}],["create","w227","rwt.widgets.Label",{"parent":"w226","style":["NON
    E"],"bounds":[10,10,966,3],"tabIndex":-1,"text":"Hydrogen (H)"}],["create","
    w228","rwt.widgets.Label",{"parent":"w97","style":["WRAP"],"bounds":[10,499,
    988,16],"tabIndex":-1,"foreground":[150,150,150,255],"font":[["Verdana","Luc
    ida Sans","Arial","Helvetica","sans-serif"],10,false,false],"text":"Shortcut
    s: [CTRL+F] - Filter | Sort by: [CTRL+R] - Number, [CTRL+Y] - Symbol, [CTRL+
    N] - Name, [CTRL+S] - Series, [CTRL+G] - Group, [CTRL+E] - Period"}],["set",
    "w1",{"focusControl":"w99"}],["call","rwt.client.BrowserNavigation","addToHi
    story",{"entries":[["tableviewer","TableViewer"]]}]]}
    """;

// Part of the parse's text: a string's or a number's bytes.
struct Text { start: i64, len: i64 }

enum JsonValue {
    // An object's names and values are runs of the parse's arrays of them,
    // with the index of each name by a hash of it, as minimal-json keeps one:
    // 32 slots, each the index plus one, 0 for empty.
    Object { names: i64, values: i64, count: i64, table: u8[32] },
    Array { values: i64, count: i64 },
    Number { text: Text },
    String { text: Text },
    Null,
    True,
    False,
}

// Not a proper hash, but sufficient for the benchmark, and very portable.
fn hash_slot_for(name: Text) -> i64 { (name.len * 1402589) & 31 }

fn table_add(table: u8[32]&, name: Text, index: i64) {
    table[hash_slot_for(name)] = if index < 0xff { ((index + 1) & 0xff) as u8 } else { 0 };
}

fn table_get(table: u8[32], name: Text) -> i64 { (table[hash_slot_for(name)] as i64) - 1 }

// How many operations the document has, if it is what the benchmark
// expects, or -1 if it is not.
fn parse_operations(input: u8[:]) -> i64 {
    var values: JsonValue[>..] = [];
    var children: i64[>..] = [];
    var names: Text[>..] = [];
    var text: u8[>..] = [];
    // The children and names of the arrays and objects being read, above
    // those of the ones they are inside.
    var child_stack: i64[>..<] = [];
    var name_stack: Text[>..<] = [];

    var index = -1;
    var line = 1;
    var column = 0;
    var current: i64 = 0;   // the byte at `index`, or -1 at the end
    var capture_start = 0;

    fn read() {
        if current == '\n' {
            line += 1;
            column = 0;
        }
        index += 1;
        current = if index < input.len { input[index] } else { -1 };
    }

    fn expected(what: const u8[:]) {
        if current == -1 { write_stderr(str("Unexpected end of input at ", line, ":", column - 1, "\n")); }
        else { write_stderr(str("Expected ", what, " at ", line, ":", column - 1, "\n")); }
        exit(1);
    }

    fn read_char(ch: u8) -> bool {
        if current != ch { return false; }
        read();
        return true;
    }

    fn read_required_char(ch: u8) {
        if !read_char(ch) {
            var what: u8[>..] = [];
            what.push('\'');
            what.push(ch);
            what.push('\'');
            expected(what);
        }
    }

    fn is_digit() -> bool { current >= '0' && current <= '9' }

    fn is_white_space() -> bool { current == ' ' || current == '\t' || current == '\n' || current == '\r' }

    fn read_digit() -> bool {
        if !is_digit() { return false; }
        read();
        return true;
    }

    fn skip_white_space() { while is_white_space() { read(); } }

    // A string or number is captured straight into the parse's text.
    fn start_capture() { capture_start = index; }

    fn pause_capture() { text.append(input[capture_start..min(index, input.len)]); }

    fn end_capture(start: i64) -> Text {
        pause_capture();
        return Text { start: start, len: text.len - start };
    }

    fn read_escape() {
        read();
        let c: u8 = match current {
            '"', '/', '\\' => current as u8,
            'b' => 8,
            'f' => 12,
            'n' => '\n',
            'r' => '\r',
            't' => '\t',
            _ => { expected("valid escape sequence"); 0 },
        };
        text.push(c);
        read();
    }

    fn read_string_internal() -> Text {
        read();
        let start = text.len;
        start_capture();
        while current != '"' {
            if current == '\\' {
                pause_capture();
                read_escape();
                start_capture();
            } else if current == -1 {
                expected("'\"'");
            } else {
                read();
            }
        }
        let string = end_capture(start);
        read();
        return string;
    }

    fn read_name() -> Text {
        if current != '"' { expected("name"); }
        return read_string_internal();
    }

    fn read_fraction() {
        if !read_char('.') { return; }
        if !read_digit() { expected("digit"); }
        while read_digit() {}
    }

    fn read_exponent() {
        if !read_char('e') && !read_char('E') { return; }
        if !read_char('+') { read_char('-'); }
        if !read_digit() { expected("digit"); }
        while read_digit() {}
    }

    fn read_number() -> i64 {
        let start = text.len;
        start_capture();
        read_char('-');
        let first_digit = current;
        if !read_digit() { expected("digit"); }
        if first_digit != '0' { while read_digit() {} }
        read_fraction();
        read_exponent();
        values.push(JsonValue.Number { text: end_capture(start) });
        return values.len - 1;
    }

    fn read_literal(word: const u8[:], value: JsonValue) -> i64 {
        read();
        for c in word[1..] { read_required_char(c); }
        values.push(value);
        return values.len - 1;
    }

    recursive fn read_object() -> i64 {
        read();
        let child_mark = child_stack.len;
        let name_mark = name_stack.len;
        var table: u8[32] = [0; 32];
        skip_white_space();
        if !read_char('}') {
            loop {
                skip_white_space();
                let name = read_name();
                skip_white_space();
                if !read_char(':') { expected("':'"); }
                skip_white_space();
                table_add(table, name, name_stack.len - name_mark);
                name_stack.push(name);
                child_stack.push(read_value());
                skip_white_space();
                if !read_char(',') { break; }
            }
            if !read_char('}') { expected("',' or '}'"); }
        }
        let first_name = names.len;
        let first_value = children.len;
        names.append(name_stack[name_mark..]);
        children.append(child_stack[child_mark..]);
        name_stack.resize(name_mark);
        child_stack.resize(child_mark);
        values.push(JsonValue.Object {
            names: first_name, values: first_value, count: names.len - first_name, table: table,
        });
        return values.len - 1;
    }

    recursive fn read_array() -> i64 {
        read();
        let mark = child_stack.len;
        skip_white_space();
        if !read_char(']') {
            loop {
                skip_white_space();
                child_stack.push(read_value());
                skip_white_space();
                if !read_char(',') { break; }
            }
            if !read_char(']') { expected("',' or ']'"); }
        }
        let first = children.len;
        children.append(child_stack[mark..]);
        child_stack.resize(mark);
        values.push(JsonValue.Array { values: first, count: children.len - first });
        return values.len - 1;
    }

    recursive fn read_value() -> i64 {
        match current {
            'n' => read_literal("null", JsonValue.Null),
            't' => read_literal("true", JsonValue.True),
            'f' => read_literal("false", JsonValue.False),
            '"' => {
                let string = read_string_internal();
                values.push(JsonValue.String { text: string });
                values.len - 1
            },
            '[' => read_array(),
            '{' => read_object(),
            '-', '0', '1', '2', '3', '4', '5', '6', '7', '8', '9' => read_number(),
            _ => { expected("value"); 0 },
        }
    }

    // The member of an object named `name`, which must be there.
    fn object_get(object: i64, name: const u8[:]) -> JsonValue {
        match values[object] {
            Object o => {
                let at = table_get(o.table, Text { start: 0, len: name.len });
                if at != -1 {
                    let found = names[o.names + at];
                    if text[found.start..found.start + found.len] == name { return values[children[o.values + at]]; }
                }
            },
            _ => {},
        }
        write_stderr("not yet implemented, not relevant for the benchmark\n");
        exit(1);
    }

    read();
    skip_white_space();
    let result = read_value();
    skip_white_space();
    if current != -1 {
        write_stderr("Unexpected character\n");
        exit(1);
    }

    match values[result] { Object o => {}, _ => { return -1; } }
    match object_get(result, "head") { Object o => {}, _ => { return -1; } }
    match object_get(result, "operations") {
        Array a => { return if a.count == 156 { a.count } else { -1 }; },
        _ => { return -1; },
    }
}

// The document with `n` for its request counter in place of AWFY's 4.
fn document(out: u8[>..]&, rap: u8[:], n: i64) {
    let counter_prefix = "{\"head\":{\"requestCounter\":";
    out.clear();
    format(out, counter_prefix, n, rap[counter_prefix.len + 1..]);
}

fn main() {
    let parses, ok = parse_int(args()[1]);
    guard ok else { abort("usage: json PARSES"); }
    var rap: u8[>..] = [];
    each_split(RAP_BENCHMARK_MINIFIED, '\n') { rap.append(it); };
    var text: u8[>..] = [];
    var count = 0;
    for i in 1..parses + 1 {
        document(text, rap, i);
        count = parse_operations(text);
        if count < 0 {
            print("not the expected content");
            exit(1);
        }
    }
    print(parses, " parses");
    print(count, " operations, as expected");
}
