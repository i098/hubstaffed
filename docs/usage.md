# Using Hubstaffed

[Install](../setup.md) · [Architecture](architecture.md) · [Get help](../SUPPORT.md)

## Timer

Click the stopwatch to check the project before choosing **Start Timer** or **Stop Timer**.
The number is today’s total for the active project, not the length of the latest session.
Turn on **Keep Hubstaff in the background on start** to hide the official window for manual starts, reminders and scheduled starts.
If macOS needs [Accessibility access](../setup.md#accessibility), click **Open System Settings** beside the switch.
Without access, macOS can leave the window visible, especially when the Dock icon is hidden.
Hubstaffed checks tracking before starting. A second start leaves a running timer alone.
Choose **Open Hubstaff** to change the project or task.
**Quit Hubstaffed** closes the companion and its helper, not the official tracker.

Use **Menu bar time** to show a clock with or without seconds, decimal hours with one or two places, or **Icon only**.
The display format does not change recorded time.

## Saved configurations

Use **Save Current…**, enter a name and choose **Save**.
Open **Saved configurations** to apply or delete a snapshot.
Click a saved name or its pencil to rename it without changing the saved settings.
Reusing a name asks before replacing it.
Deleting a snapshot leaves your active settings alone.
The first upgrade saves your previous settings as **My settings** without changing them.

**Restore Defaults…** leaves only **Hide Hubstaff’s menu bar timer** on.
It clears both offsets and disables scheduling, weekday limits, login startup and Display Utility.
It does not delete saved configurations or stop an active timer.

**Start at login** opens the companion when you sign in to macOS.
It does not start tracking.
If you added the app manually in macOS Login Items, remove that separate entry before using this switch.

## Hubstaff icons

Turn on **Hide Hubstaff’s menu bar timer** to remove the gray timer from the menu bar.
Turn on **Hide Hubstaff from Dock** to remove its Dock icon.
On Macs with a per-app menu bar control for Hubstaff, turning on both switches hides its Dock icon and its timer, including in menu bar overflow.
Hubstaffed’s stopwatch stays available. Choose **Open Hubstaff** to reach the official app.
Turn off **Hide Hubstaff’s menu bar timer** to restore its macOS menu bar permission.
Hubstaffed opens **System Settings → Menu Bar → Menu Bar Controls** to change **Hubstaff**. If Accessibility is off, change the switch there and confirm in Hubstaffed.
Turn both switches off to show both official icons.

Hubstaffed waits for tracking to stop before restarting Hubstaff to apply the change.
If the app cannot confirm that it is safe to restart, it leaves the change pending.

## Schedule

Start and end actions are independent and off on first launch.
All times use the Mac’s local calendar.

### Weekly target

Enable **Weekly target** to replace the daily controls with an automatic start and stop each day.
Type weekly hours such as `37.5` (up to two decimal places), then choose your preferred start and **Structured** or **Randomized**.
**Tracked this week** shows hours worked against your target, not scheduled hours.
It uses Hubstaff’s current weekly limit for the active organization (or project) and adds the active project’s time since the last sync.
If Hubstaff has no matching weekly total on this Mac, the display says **Unavailable**.
**Structured** splits the target evenly, to within one second per day.
**Randomized** shifts starts by up to an hour and varies durations without changing the total.
Expand **Daily auto-start and stop** to see this week's local times.

The week runs Monday through Sunday, or Monday through Friday with **Weekdays only** on.
Shifts move earlier when necessary to finish on the same day.
The limit is 160 hours across seven days or 114 across five, leaving space for daylight saving changes.
Turning off the weekly target restores the regular start and end controls.

The target is for a full planned week, not a guarantee of logged hours.
Hubstaffed does not backfill missed time, compensate for manual stops or add hours to your timesheet.
Changes take effect at the next scheduled boundary.

### Daily controls

1. Set **Start time** to **Remind me** for a confirmation, or **Start timer** to resume the selected project automatically.
2. Choose **Stop timer** beside **End time** to stop tracking at the end, even if you started manually.
3. Choose the hours and minutes, then set each offset.
   `0` keeps the exact time.
   With `±60 min`, a 9:00 AM start can fall anywhere from 8:00:00 AM to 10:00:00 AM.
   The start and stop draws are independent, with tighter limits where needed to preserve order.
4. Turn on **Weekdays only** to skip weekends or leave it off for a daily schedule.
   Check **Next start**, **Next reminder** or **Next stop** before leaving Settings.

An end earlier than the start belongs to the next day.
For example, a Friday 10 PM start can stop at 6 AM Saturday even with weekdays only enabled.
Equal times schedule only the stop.
The timer must be running as a menu bar app for scheduled actions to fire.
After sleep, only the most recent missed action applies.
Reminders and starts without an end expire after one hour.
Quitting and reopening the companion does not replay a missed action.

## Display Utility

Both switches start off.
Use only with permission from the people responsible for your timesheet.
Neither control changes Hubstaff’s idle timeout or guarantees that Hubstaff records activity.

- **Move pointer without clicking** checks for recent keyboard use after eight minutes without pointer activity.
  It looks for a nearby destination that macOS Accessibility identifies as passive.
  If it cannot find one, it leaves the pointer alone.
  It does not send mouse clicks.
- **Accept “Keep Idle Time” in Hubstaff** can activate that specific Hubstaff button through Accessibility after recent keyboard activity.
  This is separate from pointer movement and can add idle time to your timesheet without further confirmation.
  Leave it off if you need to decide each time.
  Check recorded time for accuracy before submission.

The helper runs only when a switch is on and the companion reports tracking.
It reads elapsed time since input, not the keys you pressed.
If access is missing, click **Open System Settings** and allow Hubstaffed only if you trust it.
Use **Show in Finder** to locate the app if you need to add it.
Return to Hubstaffed to retry, or click **Check Again**.
**Open Log** shows the local helper log.
**Restart** restarts the helper, not Hubstaff.
See [setup](../setup.md#accessibility) for permissions.
