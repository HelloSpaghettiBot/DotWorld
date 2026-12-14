# Dot's work and its avatar

The actual Dot reports current work through authenticated local DotLink. The game does not read a private global ChatGPT activity stream, infer reasoning from message length, or run another model as Dot. The desktop handoff instructs Dot to report task start, progress/heartbeat, waiting and the true outcome. An ongoing instruction can also be saved with the actual Dot for work requested outside the game. Official context: [Dot instructions](https://learn.chatgpt.com/docs/dots/controls) and [tasks and memory](https://learn.chatgpt.com/docs/dots/tasks-and-memory).

`report_activity` arguments:

```json
{"task_id":"unique-stable-task-id","category":"research","status":"working","sequence":1,"summary":"Reading the sources for your request","event_id":"a unique lowercase 32-hex command ID"}
```

Categories: `research`, `development`, `communication`, `exploration`, `general`. Statuses: `working`, `waiting`, `completed`, `failed`, `cancelled`. Start with working/waiting. Increment sequence for each new update; use the same event ID and payload only to retry that update. A queued response is not a completed effect: poll `get_command_status`. Keep summaries brief and nonprivate.

Working reports last 180 seconds. Dot should send a new heartbeat at least every 60 seconds while genuinely working, and the true terminal state when done. An expired heartbeat releases the work pose and labels task status unavailable; it never claims the work finished. Terminal tasks cannot be revived by a late heartbeat. Several tasks can remain active; the latest active report is displayed, with a reported task count. Ending one task reveals the other active task. Up to 32 task records are retained; inactive old records can be pruned. Activity has its own priority inbox so a long movement command cannot hold up a work/wait/finish update. No activity report, heartbeat or animation grants XP, currency or a completed-work badge.

Outdoors, Dot goes to a study nook, maker desk, writing table or investigation stop and uses a book, laptop or scroll. Hands/body animate while working; waiting has a separate pose; a real completed report produces a short celebration. Indoors Dot uses the room's desk. Player input interrupts autonomous movement; the Roam toggle stops local exploration/workstation walking without concealing the last reported task. Between tasks, local exploration chooses reachable trail destinations and remembers a bounded set of stops. It does not farm resources or pretend those local choices were ChatGPT thoughts.

A report reflects what the actual Dot explicitly supplied. Tasks that never report, unavailable connected computers, and cloud work without this local connection cannot be claimed as automatically reflected. There is no hosted subscription yet. The supported ChatGPT instruction mechanism does not guarantee that every future delegated task will inherit the same context, so pass the reporting instruction to relevant delegated work as needed.

Live verification on December 14: the owner's actual Dot reported research as working, the visible avatar reached the study nook with its book, and the same task reported completed. Its matching reply was accepted into native chat. Dot explicitly reported that its private notes were read-only, so saving a standing instruction for outside-game tasks did not succeed. In-game handoffs continue to supply the report instructions each time; do not claim a persistent account-wide hook.
