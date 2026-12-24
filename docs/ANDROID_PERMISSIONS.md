# Android permissions

| Permission | Why |
|---|---|
| POST_NOTIFICATIONS | Show reminders (Android 13+); requested only when the user enables a reminder. |
| RECEIVE_BOOT_COMPLETED | Restore scheduled reminders after reboot. |
| VIBRATE | Notification vibration. |
| ACCESS_COARSE_LOCATION | One-time approximate location for prayer times/Qibla; computed on-device, never uploaded. Optional: a city can be chosen manually. |
| INTERNET | Declared only in debug/profile builds (tooling). The release app does not use the network. |

Not requested: background location, exact alarms (inexact scheduling is used unless the user grants exact alarms in system settings), storage, contacts. `allowBackup` is off.
