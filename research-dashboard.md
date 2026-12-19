# Research dashboard
 
Requires the Dataview plugin (enable JavaScript queries in its settings for the last two blocks).
Project notes are found by the `#project` tag in their frontmatter.
 
## Active projects
```dataview
TABLE status, priority, stage, venue, next_action, dateformat(file.mtime, "yyyy-MM-dd") AS "last edited"
FROM #project AND -"Templates"
WHERE status != "published" AND status != "parked"
SORT priority ASC, file.mtime DESC
```
 
## Upcoming milestones
```dataview
TASK
FROM #project
WHERE !completed AND due
GROUP BY file.link
SORT due ASC
```
 
## Stale projects (active, untouched for 14+ days)
```dataview
LIST
FROM #project AND -"Templates"
WHERE status = "active" AND (date(today) - file.mtime).days > 14
SORT file.mtime ASC
```
 
## Recent log entries (all projects)
```dataviewjs
const rows = dv.pages("#project").file.lists
  .where(l => l.d && l.type)
  .sort(l => l.d, "desc")
  .limit(30);
dv.table(["Date", "Project", "Type", "Entry"],
  rows.map(l => [l.d, l.link, l.type, l.text]));
```
 
## Decisions and dead ends (what git doesn't record)
```dataviewjs
const rows = dv.pages('"#project" AND -"Templates"').file.lists
  .where(l => l.d && (l.type == "decision" || l.type == "dead-end"))
  .sort(l => l.d, "desc");
dv.table(["Date", "Project", "Type", "Entry"],
  rows.map(l => [l.d, l.link, l.type, l.text]));
```
 