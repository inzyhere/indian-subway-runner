extends RefCounted
## Original Indian arcade deck collection. 16 original form factors × 13
## original palettes = 208 selectable designs, not copies of reference models.
const DEFAULT_BOARD:="deck_00_00"
const FAMILY_NAMES:Array[String]=["Monsoon","Kite Wing","Deccan Dart","Konkan Glide","Banyan","Rann Cruiser","Neon Rake","Rail Comet","Lotus Arc","Narmada Flow","Himalaya Ridge","City Sprint","Tamarind","Saffron Racer","Ghat Surfer","Bazaar Bolt"]
# Length, width, tip exponent, sidecut, tip lift, asymmetry, graphic motif.
const FORMS:Array[Vector4]=[
	Vector4(1.50,.60,.65,.00), Vector4(1.62,.74,.95,.18),
	Vector4(1.73,.46,1.30,.04), Vector4(1.76,.56,.45,.12),
	Vector4(1.40,.72,1.15,.24), Vector4(1.55,.70,.32,.05),
	Vector4(1.57,.56,.74,.36), Vector4(1.84,.50,.80,.22),
	Vector4(1.43,.76,1.48,.10), Vector4(1.74,.61,.57,.29),
	Vector4(1.64,.66,1.00,.40), Vector4(1.42,.52,.85,.25),
	Vector4(1.66,.69,.42,.19), Vector4(1.79,.48,1.62,.34),
	Vector4(1.49,.68,.56,.43), Vector4(1.62,.55,1.20,.47)]
const PALETTE_NAMES:Array[String]=["Saffron","Jade","Indigo","Rosewood","Turmeric","Rainstorm","Copper","Lotus Pink","Ivory","Teal","Midnight","Ember","Peacock"]
const PALETTES:Array[Color]=[Color("ffae27"),Color("10b981"),Color("4263eb"),Color("9b2948"),Color("e9c749"),Color("6c92b0"),Color("b96d39"),Color("f062a0"),Color("e7e4d3"),Color("008b97"),Color("253b59"),Color("e04d32"),Color("327f71")]
const ACCENTS:Array[Color]=[Color("28daf2"),Color("f8e58c"),Color("ffbf47"),Color("f6d3a7"),Color("38516f"),Color("e6f6ff"),Color("72f2d1"),Color("243b67"),Color("e85c40"),Color("f6e46c"),Color("71f7db"),Color("ffe0a0"),Color("a8ce45")]
const BOARD_COUNT:=208
static func id_at(index:int)->String:
	var i:=posmod(index,BOARD_COUNT)
	return "deck_%02d_%02d"%[i/13,i%13]
static func index_of(id:String)->int:
	if id.length()!=10 or not id.begins_with("deck_"):return -1
	var fields:=id.split("_")
	if fields.size()!=3 or not fields[1].is_valid_int() or not fields[2].is_valid_int():return -1
	var f:=int(fields[1]);var p:=int(fields[2])
	if f<0 or f>=FORMS.size() or p<0 or p>=PALETTES.size():return -1
	var idx:=f*13+p
	return idx if id_at(idx)==id else -1
static func valid(id:String)->bool:
	return index_of(id)>=0
static func row(id:String)->Dictionary:
	var i:=index_of(id)
	if i<0:return {}
	var f:int=i/13;var p:int=i%13
	return {"id":id,"name":FAMILY_NAMES[f]+" · "+PALETTE_NAMES[p],"family":f,"palette":p,"form":FORMS[f],"base":PALETTES[p],"accent":ACCENTS[p],"price":0 if i==0 else 180+f*65+p*15}
static func price(id:String)->int:
	return int(row(id).get("price",-1))
