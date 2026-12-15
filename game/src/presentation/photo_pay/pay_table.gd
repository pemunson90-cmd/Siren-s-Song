extends RefCounted
# WP-10 [AI-DESIGNED] PHOTO PAY display: text only. The pay itself is not here and
# is not changed: the campaign economy credits no currency per photograph, so what a
# secured photograph pays is the photographic intel the profile stored for it
# (campaign/photo_intel.gd recover()), the camera research that intel cuts
# (PhotoIntel.PROJECTS) and the later chart effects it earns (PhotoIntel.apply_effects).
# REVERT: set `enabled` to false; the debrief and archive lose only these lines.
static var enabled:=true
const TEXT:={
	# WP-109: the head says what the pay is (intel, never scrap or cells) and each row gives its figures: frame quality, intel value, the needed value.
	"head":"• Photos: intel only",
	"record":"%s: %s (%d%%) / %s",
	# Gemini, 12 Dec 2026 (Settings > BALANCE TESTS "PHOTO GRADE BONUS SALVAGE"): the head when the bonus is on.
	"head_bonus":"• Photos: intel, and on a first recovery grade A pays 2 scrap and 1 alloy, grade B 1 scrap",
	"credited":"INTEL %s %d%%",
	"unused":"%s · kept in the archive; it opens no camera research and marks no chart",
	"kept":"%s %d%% · archive already holds %d%% from dive %d",
	"none":"no intel detail on film",
	"cut":"CAMERA RESEARCH · %s cut from %s %d%%",
	"short":"%s needs %s at %d%% (best: %d%%)",
	"chart":"LATER CHARTS · %s marks dive %s",
	"chart_pending":"LATER CHARTS · %s needs more detail in the recovered archive",
	"archive":"PAID · %s",
	"archive_none":"PAID · no intel currently credited to this operation",
}
# Display names for the two chart effects handled outside PhotoIntel.RETURNED_FILM.
const LATER_CHART_EFFECTS:={
	"silt_scour":"LATER CHARTS · Silt Scour opens and marks a passage in Last Boat Out",
	"exhaust_stack":"LATER CHARTS · Exhaust Stack marks a lane that muffles sound in Last Shift",
}
const RECORD_NAME_CHARS:=28
