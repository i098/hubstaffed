# Using Hubstaffed

[Install](../setup.md) · [Architecture](architecture.md) · [Get help](../SUPPORT.md)

## Timer

Click the stopwatch to check the project before choosing **Start Timer** or **Stop Timer**.
The number is today’s total for the active project, not the length of the latest session.
Choose **Open Hubstaff** to change the project or task.
**Quit Hubstaffed** closes the companion and its helper, not the official tracker.

## Hubstaff icons

Turn on **Hide Hubstaff’s menu bar timer** to remove the gray timer from the menu bar.
Hubstaffed’s stopwatch stays visible and the official app appears in the Dock.
**Hide Hubstaff from Dock** does the reverse for the official app.
Hubstaff requires at least one icon, so turning on one switch turns the other off.
Turn both switches off to show both official icons.

Hubstaffed waits for tracking to stop before restarting Hubstaff to apply the change.
If the app cannot confirm that it is safe to restart, it leaves the change pending.

## Schedule

Start and end actions are independent and off on first launch.
All times use the Mac’s local calendar.

1. Set **Start time** to **Remind me** for a confirmation, or **Start timer** to resume the selected project automatically.
2. Choose **Stop timer** beside **End time** to stop tracking at the end, even if you started manually.
3. Choose the hours and minutes, then set each offset.
   `0` keeps the exact time.
   With `±60 min`, a 9:00 AM start can fall anywhere from 8:00:00 AM to 10:00:00 AM.
   The start and stop draws are independent, with tighter limits where needed to preserve order.
4. Leave **Weekdays only** on to skip weekends or turn it off for a daily schedule.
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
**Open Log** shows the local helper log.
**Restart** restarts the helper, not Hubstaff.
See [setup](../setup.md#5-install-and-verify) for permissions.
