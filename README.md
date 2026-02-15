# Warframe Tab Notifier (Windows)

**Warframe Tab Notifier** is a small Windows utility that watches Warframe’s `EE.log` file and plays a sound when a **new private chat tab (whisper)** is created in-game.

It’s useful if you:
- are doing something else with Warframe in the background
- trade frequently
- want an audible notification when someone messages you

This app does **not** read message contents and does **not** interact with Warframe directly. It only monitors the game’s log file for new chat tab creation.

---

## 📥 Download

You do **not** need to build this yourself.

➡️ **Download the latest Windows installer (`.exe`) from the GitHub Releases page:**

**Releases → Assets → `Setup_Warframe Tab Notifier_<version>.exe`**

(You’ve already uploaded this — this text assumes the standard GitHub Releases workflow.)

---

## 🖥 Requirements

- Windows 10 or 11
- Warframe (PC)
- No additional dependencies

---

## 🚀 Installation

1. Download the `.exe` from **Releases** to the right in GitHub
2. Run the installer
3. Launch **Warframe Tab Notifier** from the Start Menu or desktop shortcut

> Windows SmartScreen may warn because this is an unsigned utility.  
> Click **More info → Run anyway**.

---

## 🧠 How It Works

Warframe writes certain UI events (including **new private chat tabs**) to a file called `EE.log`.

This app:
- monitors that file
- detects `ChatRedux::AddTab` entries
- plays a sound when a new whisper tab appears
- shows the detected log line and the time it was picked up

⚠️ **Important limitation**  
Warframe buffers its log output and typically flushes it every ~30–60 seconds.  
Notifications are **not instant**, but they are reliable.

---

## 🧪 Usage

1. **Start Warframe**
2. Launch **Warframe Tab Notifier**
3. Confirm the `EE.log` path (default is correct for most users):
4. Click **Start**
5. Leave the app running

When someone sends you a **new whisper**:
- you’ll hear a sound
- the event will appear in the list with a timestamp

---

## 🔊 Sound

- A short notification sound plays when a new tab is detected
- Sound is local only (no Windows notifications, no Discord integration)

---

## 🔒 Privacy & Safety

- No network access
- No telemetry
- No message contents are read or stored
- No Warframe memory or process interaction

The app only reads text appended to `EE.log`.

---

## 🛠 Troubleshooting

**No sound?**
- Check your Windows volume mixer
- Make sure the app isn’t muted
- Confirm your default audio device

**Nothing is detected?**
- Make sure Warframe is running
- Make sure the log path is correct for EE.log
- Click **Stop**, then **Start** again after relaunching Warframe

**Delay before notification?**
- This is expected due to Warframe’s log buffering

---

## 💻 For Developers

This app is written in **Flutter (Windows desktop)**.

- Log file is tailed using `RandomAccessFile`
- Detection is based on: ChatRedux::AddTab: Adding tab with channel name: F<username>
- Sound playback via `audioplayers`

PRs and forks welcome.

---

## 📄 License

BSD-3-Clause