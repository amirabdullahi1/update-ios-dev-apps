-- "Update iOS Dev Apps" helper app.
--
-- `update-ios-dev-apps setup` compiles this into ~/Applications/Update iOS Dev Apps.app,
-- filling in the __PLACEHOLDERS__. The background job opens the app instead of running
-- the command directly, for two reasons:
--   1. macOS only lets an app (not a background shell script) be granted access to
--      protected folders such as Desktop and Documents, where projects often live.
--   2. Notifications posted by the app carry its own name and icon.

set notifyFile to "__NOTIFY__"

-- Opened just to show a notification (from a Terminal run)? Otherwise run an update first.
if not my fileExists(notifyFile) then
	do shell script "UPDATE_UNDER_APP=1 " & quoted form of "__CMD__" & " run >> " & quoted form of "__LOG__" & " 2>&1 || true"
end if

if my fileExists(notifyFile) then
	try
		set msg to paragraphs of (read (POSIX file notifyFile) as «class utf8»)
		do shell script "rm -f " & quoted form of notifyFile
		display notification (item 2 of msg) with title (item 1 of msg)
		delay 1
	end try
end if

on fileExists(p)
	try
		do shell script "test -f " & quoted form of p
		return true
	on error
		return false
	end try
end fileExists
