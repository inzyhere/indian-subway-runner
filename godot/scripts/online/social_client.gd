extends Node
## No network access until the game owner configures HTTPS and the player
## taps an action. The app never receives the Facebook access token.
signal changed(message:String)
var origin:=String(ProjectSettings.get_setting("rail/social/origin","")).trim_suffix("/")
var _http:=HTTPRequest.new()
var _route:=""
var _claim:=""
var _session:=""
var code:=""
var standings:Dictionary={}
var backup:Dictionary={}

func _ready()->void:
	add_child(_http)
	_http.timeout=15
	_http.max_redirects=0
	_http.body_size_limit=160*1024
	_http.request_completed.connect(_done)

func enabled()->bool:
	return origin.begins_with("https://") and origin.length()>8 and not "/" in origin.substr(8) and not "@" in origin

func signed_in()->bool:
	return not _session.is_empty()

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
	elif endpoint!="begin" and not signed_in():
		changed.emit("Sign in first.")
		return
	_route=endpoint
	var headers:=PackedStringArray(["Content-Type: application/json"])
	if signed_in(): headers.append("Authorization: Bearer "+_session)
	if _http.request(origin+"/api/"+endpoint,headers,HTTPClient.METHOD_POST,JSON.stringify(data))!=OK:
		_route=""
		changed.emit("Connection failed. Try again.")

func forget()->void:
	_claim=""
	_session=""
	code=""
	standings={}
	backup={}

func _done(result:int,status:int,_headers:PackedStringArray,body:PackedByteArray)->void:
	var endpoint:=_route
	_route=""
	if endpoint in ["logout","delete"] and (status==200 or endpoint=="logout"):
		forget()
		changed.emit("Signed out on this phone." if endpoint=="logout" else "Online account removed.")
		return
	if result!=HTTPRequest.RESULT_SUCCESS or status!=200:
		if status==401: forget()
		var errors:={"401":"Session expired. Sign in again.","403":"Invalid or expired sign-in code.","404":"No matching record.","409":"This backup changed. Download it first.","429":"Too many attempts. Try later.","503":"Facebook is not configured."}
		changed.emit(errors.get(str(status),"Connection failed. Try again."))
		return
	var value:Variant=JSON.parse_string(body.get_string_from_utf8())
	if not value is Dictionary:
		changed.emit("The server returned an invalid reply.")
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
		"confirm":
			if not value.get("session") is String or not value.get("code") is String or value.session.length()<32:
				changed.emit("Incomplete sign-in. Try again.")
				return
			_session=value.session
			_claim=""
			code=value.code
			msg="Signed in for this session."
		"social","request","accept","remove","publish":
			standings=value
			msg="Scores updated" if endpoint=="publish" else "Friends updated"
		"save","load":
			backup=value
			msg="Backup saved" if endpoint=="save" else "Backup downloaded. Review before restoring."
	changed.emit(msg)
