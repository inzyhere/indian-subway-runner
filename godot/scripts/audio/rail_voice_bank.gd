extends RefCounted
## Research-supplied fictional script bank. No runtime network/TTS, no use of
## uncleared speech: captions only until an actual recorded asset has both
## commercial rights and native review verified in its manifest.
const ROOT="res://assets/audio/v20/"
const EXPANSION_ROOT="res://assets/audio/v21/"
var _loaded:=false
var _entries:Dictionary={}
var _routes:Dictionary={}
func prepare()->void:
	if _loaded:return
	_loaded=true
	for base in [ROOT,EXPANSION_ROOT]:
		if FileAccess.file_exists(base+"voice_manifest.json"):
			var doc=JSON.parse_string(FileAccess.get_file_as_string(base+"voice_manifest.json"))
			if doc is Dictionary:
				for section in ["pdf_cues","character_story_cues","regional_cues"]:
					for item in doc.get(section,[]):
						if item is Dictionary and item.get("cue_id") is String and not _entries.has(item.cue_id):
							_entries[item.cue_id]=item
		if FileAccess.file_exists(base+"route_cues.json"):
			var doc=JSON.parse_string(FileAccess.get_file_as_string(base+"route_cues.json"))
			if doc is Dictionary:_routes.merge(doc,false)
func cue(id:String)->Dictionary:
	prepare()
	var row:Dictionary=_entries.get(id,{})
	# Explicit hold (e.g. Mizo review) suppresses both speech and draft caption.
	if row.is_empty() or "hold" in String(row.get("status","")).to_lower():return {}
	return row
func contextual(route:String,index:int)->Dictionary:
	prepare()
	var ids:Array=_routes.get(route,[])
	if ids.is_empty():return {}
	return cue(String(ids[posmod(index,ids.size())]))
func approved_audio(row:Dictionary)->AudioStream:
	var path=row.get("audio_path")
	if not path is String or not path.begins_with("res://assets/audio/"):return null
	if row.get("commercial_rights_verified",false)!=true or row.get("native_review")!="approved":return null
	return load(path) as AudioStream if ResourceLoader.exists(path,"AudioStream") else null
func caption(row:Dictionary,language:String)->String:
	if language=="off":return ""
	if language=="hindi" and String(row.get("language_code",""))=="hi":return String(row.get("text",""))
	return String(row.get("meaning",""))
