extends Node
## No network access until the game owner configures HTTPS and the player
## taps an action. The app never receives the Facebook access token.
signal changed(message:String)
signal reply(operation:String,value:Dictionary,error:String)
var origin:=String(ProjectSettings.get_setting("rail/social/origin","")).trim_suffix("/")
var _http:=HTTPRequest.new()
var _route:=""
var _claim:=""
var _session:=""
var _device_session:=false
var code:=""
var standings:Dictionary={}
var backup:Dictionary={}

func _ready()->void:
	add_child(_http)
	_http.timeout=12
	_http.max_redirects=0
	_http.body_size_limit=160*1024
	_http.request_completed.connect(_done)

func enabled()->bool:
	if OS.has_feature("editor") and origin.begins_with("http://127.0.0.1:") and origin.get_slice(":",2).is_valid_int():return true
	return origin.begins_with("https://") and origin.length()>8 and not "/" in origin.substr(8) and not "@" in origin

func signed_in()->bool:
	return not _session.is_empty()

func joining()->bool:
	return _route=="join"

func device()->void:
	if not enabled() or busy() or signed_in():return
	var path:="user://device_"+origin.sha256_text().left(16)+".dat"
	var key:=""
	if FileAccess.file_exists(path):
		key=FileAccess.get_file_as_string(path)
		if key.length()!=64 or not key.is_valid_hex_number():
			changed.emit("Device key unavailable. Sign in with Facebook.")
			return
	else:
		key=Crypto.new().generate_random_bytes(32).hex_encode()
		var f:=FileAccess.open(path,FileAccess.WRITE)
		if not f or not f.store_string(key):
			changed.emit("Could not save device key.")
			return
		f.close()
	send("device",{"key":key})

func pending()->bool:
	return not _claim.is_empty()

func busy()->bool:
	return not _route.is_empty()

func send(endpoint:String, data:Dictionary={})->void:
	if busy(): return
	if not enabled():
		changed.emit("Facebook is unavailable in this build. Guest play is available.")
		return
	if endpoint=="confirm":
		data=data.duplicate()
		data.claim=_claim
	elif endpoint not in ["begin","device"] and not signed_in():
		changed.emit("Sign in first.")
		return
	_route=endpoint
	_http.timeout=4 if endpoint in ["join","race"] else 15
	var headers:=PackedStringArray(["Content-Type: application/json"])
	if signed_in(): headers.append("Authorization: Bearer "+_session)
	if _http.request(origin+"/api/"+endpoint,headers,HTTPClient.METHOD_POST,JSON.stringify(data))!=OK:
		_route=""
		_error(endpoint,"Connection failed. Try again.")

func forget()->void:
	_claim=""
	_session=""
	_device_session=false
	code=""
	standings={}
	backup={}

func _error(op:String,msg:String)->void:
	reply.emit(op,{},msg)
	changed.emit(msg)

func _done(result:int,status:int,_headers:PackedStringArray,body:PackedByteArray)->void:
	var endpoint:=_route
	_route=""
	if endpoint in ["logout","delete"] and (status==200 or endpoint=="logout"):
		var erase_key:=endpoint=="delete" and _device_session
		forget()
		if erase_key:
			DirAccess.remove_absolute("user://device_"+origin.sha256_text().left(16)+".dat")
		reply.emit(endpoint,{},"")
		changed.emit("Signed out on this phone." if endpoint=="logout" else "Online account removed.")
		return
	if result!=HTTPRequest.RESULT_SUCCESS or status!=200:
		if status==401: forget()
		var errors:={"401":"Session expired. Sign in again.","403":"Invalid or expired sign-in code.","404":"No matching record.","409":"This backup changed. Download it first.","429":"Too many attempts. Try later.","503":"Facebook is not configured."}
		if endpoint in ["race","join","board","enroll","notify","purchase","entitlements"]:
			errors["409"]="Event or account status changed. Refresh and try again."
			errors["503"]="Service unavailable."
		_error(endpoint,errors.get(str(status),"Connection failed. Try again."))
		return
	var value:Variant=JSON.parse_string(body.get_string_from_utf8())
	if not value is Dictionary:
		_error(endpoint,"The server returned an invalid reply.")
		return
	var msg:="Done"
	match endpoint:
		"begin":
			if not value.get("claim") is String or not value.get("link") is String or not value.link.begins_with(origin+"/login/"):
				changed.emit("Unable to start sign-in.")
				return
			_claim=value.claim
			if OS.shell_open(value.link)!=OK:
				_claim=""
				msg="Could not open your browser."
			else: msg="Enter the code shown in your browser after sign-in."
		"confirm","device":
			if not value.get("session") is String or not value.get("code") is String or value.session.length()<32:
				changed.emit("Incomplete sign-in. Try again.")
				return
			_device_session=endpoint=="device"
			_session=value.session
			_claim=""
			code=value.code
			msg="Connected on this device." if endpoint=="device" else "Signed in for this session."
		"social","request","accept","remove","publish":
			standings=value
			msg="Scores updated" if endpoint=="publish" else "Friends updated"
		"save","load":
			backup=value
			msg="Backup saved" if endpoint=="save" else "Backup downloaded. Review before restoring."
	reply.emit(endpoint,value,"")
	if endpoint in ["join","race","enroll","board","notify","entitlements","purchase"]:return
	changed.emit(msg)
