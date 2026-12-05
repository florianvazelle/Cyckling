extends RefCounted

const ROOT := "user://test/tour"


func test_steps(t) -> void:
	t.check(FirstRunTour.next("", false, true) == "account", "the tour starts with who's riding")
	t.check(FirstRunTour.next("account", false, true) == "devices", "no trainer: devices")
	t.check(FirstRunTour.next("account", true, true) == "ftp", "trainer known: straight to the FTP")
	t.check(FirstRunTour.next("account", true, false) == "", "trainer and FTP set: done after the rider")
	t.check(FirstRunTour.next("devices", false, true) == "ftp", "after devices, the default FTP")
	t.check(FirstRunTour.next("devices", false, false) == "", "after devices, FTP set: done")
	t.check(FirstRunTour.next("ftp", false, true) == "", "the FTP step ends it")
	t.check(FirstRunTour.progress("devices") == "Step 2 of 3", "progress text: %s" % FirstRunTour.progress("devices"))


## A fresh install starts untoured, finishing persists, and a profiles.json from before the tour reads toured.
func test_toured_flag(t) -> void:
	t.clean(ROOT)
	var p := RiderProfile.new()
	p.root = ROOT
	p.load_profiles()
	t.check(not p.toured, "fresh install: tour not done")
	p.finish_tour()
	var q := RiderProfile.new()
	q.root = ROOT
	q.load_profiles()
	t.check(q.toured, "finished tour is remembered")
	JsonFile.write(ROOT + "/profiles.json", {"active": "", "profiles": [{"id": "", "name": "Rider"}]})
	q.load_profiles()
	t.check(q.toured, "profiles saved before the tour existed: no tour")
	p.free()
	q.free()
