# taremo

**taremo** (**Ta**sk **Re**minder **Mo**tivator) reminds you of tasks at the right moment and
motivates you with points to do them on time. You complete a task by scanning a QR code that you
put up where the task happens, for example next to the dishwasher or the medicine cabinet, or by
typing a task code, which someone else can do after checking that the task was done.

- Runs on **Android 11 and later** and **iOS and iPadOS 15 and later**.
- Languages: **English** and **Nederlands** (Dutch). If your phone uses any other language, taremo
  uses English.
- Everything works **fully offline**: no account, no internet, and no data ever leaves your phone.

---

## Getting started

1. Open taremo. The first time, the task list is empty.
2. Go to **Settings → Tasks** and tap **Add**.
3. Enter a **name**, choose the [task type](#task-types) and enter its **code**, and choose when the
   task should happen.
4. For a QR code task: make a QR code that contains exactly that code word with any QR code generator (see
   [QR codes](#qr-codes)), print it and put it up where you do the task.
5. Allow **notifications** (and on Android **alarms & reminders**) when the app asks.
6. When the alarm goes off, do the task and **scan the QR code** (or type the **task code**) to
   complete it.

---

## The task list

The home screen shows your tasks in the order in which they are due:

- **To do now**: tasks that you can complete now are at the top and are highlighted. **Due by**
  shows until when, if the task can be [too late](#when-is-a-task-too-late).
- Then come the upcoming tasks with their time ("Today 18:00", "Tomorrow 08:00").
- A 🔁 icon means the task repeats. **+3** means you can earn 3 points with it, and a small clock
  means you only earn them within a time limit.

Once you have earned points, the total is shown at the top. If a score ladder is set up, you also
see the next step, for example:

> **9 points** · next step: Silver (10)

Tap it to see the whole score ladder.

## Completing a task

How you complete a task depends on its type (the icon in front of the task).

**QR code**
- **Tap the task** in the list and scan the QR code that belongs to that task.
- Tap **Scan** (the round button on Android, top right on iOS) and scan any task QR code. taremo
  finds the matching task itself.

**Task code**
- **Tap the task** in the list and type the task code. Someone else can do this for you, for example
  a parent who checks that the task was done. The code is hidden while typing; tap the eye to see it.

You can complete a task from its scheduled time onwards. You immediately see whether you earned
points.

If **Type code instead of scanning** is switched on in Settings, the scanner also has an
**Enter code** button, so you can type the QR code's code word instead, for when the QR code is not at hand.
This is off by default. It is not the same as a task code.

If a task is **not due yet** or **too late**, your attempt is recorded in the history, but otherwise ignored: the task is not completed and no points are
awarded.

## Alarms

At the scheduled time, an alarm goes off and a notification shows the name of the task. Tap the
notification or **Complete** to open the task right away.

If **Repeat alarm** is on for the task, the alarm goes off again: by default **3 more times**,
every 5 minutes. You choose the interval (1–15 minutes) and the number of times (1–5) per task. The
repeats stop as soon as you complete the task, and there are no repeats after the task is too
late.

Alarms also work when the app is not open and after your phone has restarted.

**Tips for reliable alarms**
- **Android**: allow *Alarms & reminders* and *Full-screen notifications*. If your phone uses
  aggressive battery saving (common on Xiaomi, Huawei, OnePlus and Samsung), turn it off for taremo.
  Settings → Permissions helps you with this.
- **iOS**: allow notifications and *Time Sensitive Notifications*. Note: when your iPhone is on
  silent, you will not hear the alarm sound (you will feel the vibration). Open taremo now and then:
  iOS only lets apps schedule a limited number of notifications in advance, and taremo tops them up
  every time you open the app.

---

## Settings

| Item | Password required?* | What it does |
|------|:-------------------:|--------------|
| Language | No | System, Nederlands or English. |
| Appearance | No | System, Light or Dark. By default, taremo follows your phone. On iOS you can also change it in the Settings app, under *taremo*. |
| Tasks | Yes | Add, edit and delete tasks. |
| Score ladder | Yes | Add, edit and delete steps. |
| Make backup | Yes | Saves your tasks and score ladder to a file you choose. See [Backup](#backup). |
| Restore backup | Yes | Replaces your tasks and score ladder with those in a backup file. |
| Reset points | Yes | Sets your points total back to 0. |
| Clear history | Yes | Deletes all entries in the history. |
| Security | Yes | Set, change or remove the password. |
| Type code instead of scanning | Yes | Off by default. When on, the scanner has an **Enter code** button to type the code word. |
| Permissions | No | Check whether notifications, alarms and the camera are allowed. |
| About | No | Version, developer, license and third-party software. |

\* Only when a password has been set.

### Setting up a task

| Field | Required | Explanation |
|-------|:--------:|-------------|
| Name | Yes | What you need to do, for example "Water the plants". |
| Description | No | Extra explanation; it is also shown in the notification. |
| Task type | Yes | How the task is completed, see [Task types](#task-types). |
| Code word or phrase | Yes, for a QR code | The text in the QR code. Must be unique per task. One word or one sentence, matched exactly: capitals and spaces inside the code count (spaces at the start or end are ignored). Use **Scan QR code** to take the text over from an existing QR code without typing errors, or **Generate** for a random code. |
| Task code | Yes, for a task code | The word, number or sentence that has to be typed. Several tasks may have the same code. Use **Generate** for six random digits. |
| Schedule | Yes | See below. |
| Points | No | How many points the task is worth. |
| Within … minutes | No | Only award points if you complete the task within this many minutes after its scheduled time. |
| Repeat alarm | No | Repeat the alarm; choose **Every** (interval) and **Times** (how often). Default: 3 times, every 5 minutes. |
| Too late after | Yes | After how much time the task can no longer be completed, or **Never**. Default: 1 hour. See [below](#when-is-a-task-too-late). |
| Active | — | Temporarily turn a task off without deleting it. |

**Schedule**
- **Once**: a date and time.
- **Daily**: one or more times a day (e.g. 08:00, 13:00 and 20:00).
- **Interval**: for example every hour between 08:00 and 20:00.
- **Weekly**: on selected days, at one or more times.
- **Monthly**: on selected days of the month. If you choose the 31st, that day is skipped in months
  with fewer days.
- **Advanced**: for those who know crontab, a cron expression (`minute hour day month weekday`).
  taremo immediately shows the next upcoming times.

You can also set a start and end date.

### Task types

- **QR code**: you scan a QR code that you put up where the task happens.
- **Task code**: you type a code. You can keep the code to yourself and type it on someone else's
  phone once you have seen that the task is done.

### When is a task too late?

You choose this per task with **Too late after**, counted from the scheduled time. A task that is too
late can no longer be completed and is **not done** in the history.

- The default is **1 hour**.
- If the alarm repeats, the time cannot be shorter than the last reminder. When the last reminder is
  later than an hour, taremo picks the first longer time.
- With **Never** it does not matter when you do the task, as long as it is after the scheduled time.
- A repeating task is always closed when its next scheduled time arrives; then the next one counts.

The time limit for points (**Within … minutes**) is separate: after it you earn no points, but you can
still complete the task until it is too late.

### QR codes

taremo does not create QR codes itself. The QR code of a QR code task simply contains its code word as plain
text, so you can make it with any QR code generator: an app, a website, or a label printer. Enter
the code word exactly as it is in the task (capitals and spaces inside the code count). If you change the code word,
make and print a new QR code.

You can also do it the other way round: tap **Scan QR code** in the task and scan a QR code you already
have. taremo takes over its text exactly. A QR code with more than one line of text cannot be used.

### Score ladder

A score ladder consists of steps. Each step has a **number of points** (each number can only be used
once), a **name** and a **short description**. Steps are always shown from low to high.

*Example:* steps Bronze (5 points), Silver (10) and Gold (15). You completed three tasks for 3, 2
and 4 points. The top of the list then shows: **9 points · next step: Silver (10)**.

### Password

A password locks the management features, so that, for example, a child can complete tasks but
cannot change tasks or points. After you enter it, management stays unlocked until you leave
Settings or the app goes to the background.

> ⚠️ **Forgot your password?** Because everything is stored only on your phone, it cannot be
> recovered. The only solution is to clear the app's data or reinstall the app. You will lose all
> tasks, points and history.

## Backup

**Settings → Make backup** saves your tasks and score ladder to a file. Your phone asks where: for
example in Files or iCloud Drive (iPhone) or in Downloads or Google Drive (Android). Points,
history, settings and the password are not part of the backup.

**Settings → Restore backup** lets you pick such a file. taremo first checks the whole file and
shows how many tasks and ladder steps it contains; after you confirm, it **replaces** your tasks
and score ladder. Your points and history stay. If the file is not a valid backup, nothing
changes.

Use it to move your tasks to a new phone, or to set up the same tasks on a second phone.

## History

The history icon on the home screen shows, per day, which tasks were **completed** and which were
**missed**, with the scheduled time, the actual time and the points earned. You can filter on All,
Completed and Missed.

## Privacy

taremo does not need internet access and does not collect any data. Everything is stored only on
your phone. The camera is only used to scan QR codes, and images are never stored. On Android,
taremo does not even request permission to access the internet.

Read the full privacy policy in [taremo-privacy-policy.md](taremo-privacy-policy.md).

## About

The version and build number of your app are shown under **Settings → About**.

Developed by **Mark Feenstra**: taremo -a-t- notmi -d-o-t- nl

Licensed under the **BSD 3-Clause License**, see [LICENSE.txt](LICENSE.txt). The licenses of
third-party software are listed in the app under **Settings → About → Third party dependencies**.
