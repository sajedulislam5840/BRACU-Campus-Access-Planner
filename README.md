<div align="center">

**BRAC UNIVERSITY &nbsp; / &nbsp; CSE341 &nbsp; / &nbsp; MICROPROCESSORS**

# BRACU Campus Access Planner

Find a step-free route, preview a lift closure and choose a reachable classroom.

![Intel 8086](https://img.shields.io/badge/Intel-8086-155E75?style=flat-square) ![Assembly](https://img.shields.io/badge/Assembly-16--bit_DOS-0F766E?style=flat-square) ![Emu8086](https://img.shields.io/badge/Emulator-Emu8086-334155?style=flat-square) ![Breadth-first search](https://img.shields.io/badge/Algorithm-BFS-1D4ED8?style=flat-square)

**[Quick start](#quick-start)** &nbsp; · &nbsp; **[Lift closure demo](#the-lift-closure-demo)** &nbsp; · &nbsp; **[Six features](#feature-gallery)** &nbsp; · &nbsp; **[Inside the code](#inside-the-code)** &nbsp; · &nbsp; **[Test cases](#test-cases)**

[![Highlighted four-segment path from BRACU Gate 1 through 09A Entrance and both lift nodes to room 10A-04C](screenshots/f1-route-map.png)](screenshots/f1-route-map.png)

**01** Gate 1 &nbsp; → &nbsp; **03** 09A Entrance &nbsp; → &nbsp; **05** Level 9 Lift &nbsp; → &nbsp; **06** Level 10 Lift &nbsp; → &nbsp; **09** Room 10A-04C

</div>

| `*` Selected path | `x` Closed or previewed | `.` Open connection | `:` Stairs |
| :---: | :---: | :---: | :---: |

> [!NOTE]
> This is a classroom simulation of BRAC University's Merul Badda campus. Room codes follow the [Summer 2026 class schedule, p. 32](https://www.bracu.ac.bd/sites/default/files/uploads/2026/06/08/Class%20Schedule%20Summer%202026.pdf#page=32). Routes, capacities, bookings and travel times are illustrative. Use official campus guidance for real trips.

## Quick start

1. Open [**Campus_Access.asm**](Campus_Access.asm) in **Emu8086**. The program runs from this single file.
2. Select **Emulate → Run**. Set the step delay to **0 ms** for a faster demo.
3. Click a role, then a task. You can also press the numbers shown on screen. Enter each numeric answer separately.

| Home screen | Your first route |
| :---: | :---: |
| [![Role selection in the 80 by 25 text display](screenshots/home.png)](screenshots/home.png) | [![Gate 1 to 10A-04C in four segments](screenshots/f1-route.png)](screenshots/f1-route.png) |

| Control | Action |
| --- | --- |
| Click or number key | Select a role or task |
| **Enter** | Submit a value or leave a result |
| **M** | View the map when offered |
| **0** or **Esc** | Change roles, or exit from the home screen |

## The lift closure demo

**Can a student reach 10A-04C if the lift closes at 09:00?** Run these steps in order. Stay in the same session so the schedule carries across roles.

| Step | Role → task | Inputs in order | What changes |
| :---: | --- | --- | --- |
| 01 | Student → 1 | `1, 9, 3` | Gate 1 to 10A-04C takes four segments. |
| 02 | Facilities Officer → 2 | `1, 6, 3` | A preview shows two rooms losing access. Nothing is saved yet. |
| 03 | Facilities Officer → 1 | `6, 2, 4` | Link 6 closes for slots 2–4, from 09:00 to 12:00. |
| 04 | Student → 1 | `1, 9, 3` | At 10:00 the destination is unreachable. |
| 05 | Student → 1 | `1, 9, 5` | At 12:00 the original route is available again. |

| Before · four segments | Preview · link 06 closed |
| :---: | :---: |
| [![Cyan path between floors](screenshots/f1-route-map.png)](screenshots/f1-route-map.png) | [![Red crosses mark the proposed closure between nodes 05 and 06](screenshots/f4-impact-map.png)](screenshots/f4-impact-map.png) |

> [!TIP]
> Press **M** after the preview. The red crosses mark the lift between nodes **05** and **06**. The staircase still connects the floors, but the planner excludes it from every step-free search.

## Feature gallery

The labels F1–F6 identify the project requirements. Each role has its own **1** and **2** menu choices. Click any screenshot to enlarge it.

### Student

#### F1 · Find a step-free route

**Start 1 · Destination 9 · Slot 1** — The [route shown above](#bracu-campus-access-planner) uses two lift nodes to avoid the staircase. The search minimizes the number of segments. If no step-free path exists, the result says so.

#### F2 · Find the nearest reachable entrance

**Start 2 · Area 1 · Slot 1** — Gate 2 is one segment from **09H Entrance**. Area 1 compares the 09A and 09H entrances. Area 2 compares the two lift entrances.

| Recommendation | Selected entrance |
| :---: | :---: |
| [![09H Entrance wins from Gate 2](screenshots/f2-entrance.png)](screenshots/f2-entrance.png) | [![Highlighted connection from Gate 2 to 09H](screenshots/f2-entrance-map.png)](screenshots/f2-entrance-map.png) |

<details>
<summary><strong>Explore a detour when the main ramp closes</strong></summary>

Start a fresh run. In Facilities Officer → 1, enter `1, 2, 4`. Then use Student → 2 with `1, 1, 3`. The direct ramp from Gate 1 to 09A is closed. The planner selects **09H Entrance** via node 08 in two segments.

[![Closed ramp in red and two-segment alternative in cyan](screenshots/detour-map.png)](screenshots/detour-map.png)

[Read the route output](screenshots/detour.png)

</details>

### Facilities Officer

#### F3 · Schedule a closure

**Connection 6 · First slot 2 · Last slot 4** — Both boundary slots count. The program rejects unknown links and reversed ranges. Restarting the program clears the saved closures.

| Schedule saved | Student search during the closure |
| :---: | :---: |
| [![Closure saved for slots 2 through 4](screenshots/f3-closure.png)](screenshots/f3-closure.png) | [![10A-04C is unreachable in slot 3](screenshots/unreachable.png)](screenshots/unreachable.png) |

#### F4 · Preview classroom impact

**Gate 1 · Connection 6 · Slot 3** — On a fresh schedule, closing the lift cuts off **10A-04C** and **10B-15C**. Previewing corridor 2 instead keeps all classrooms reachable, but the trip to 09H-33C grows from one to four segments.

| Link 6 · lost access | Link 2 · longer routes |
| :---: | :---: |
| [![Two classrooms lose access](screenshots/f4-impact.png)](screenshots/f4-impact.png) | [![Two classrooms require longer routes](screenshots/f4-longer.png)](screenshots/f4-longer.png) |

### Class Coordinator

#### F5 · Recommend a replacement classroom

**36 students · Slot 1 · Gate 1** — The planner checks availability, capacity and reachability. **09H-33C** ranks first with 19 spare seats and a one-segment trip. When routes tie, fewer spare seats win.

| Ranked classrooms | Route to the first choice |
| :---: | :---: |
| [![Classrooms ranked by distance and spare seats](screenshots/f5-room.png)](screenshots/f5-room.png) | [![Gate 1 to room 09H-33C](screenshots/f5-room-map.png)](screenshots/f5-room-map.png) |

#### F6 · Check time between classes

**Room 7 → Room 9 · Slot 1 · 5 minutes available** — Three segments at three minutes each take nine minutes. A five-minute break is **four minutes short**.

| Break calculation | Room-to-room route |
| :---: | :---: |
| [![Nine minutes required and four extra minutes needed](screenshots/f6-time.png)](screenshots/f6-time.png) | [![09A-02C to 10A-04C via both lifts](screenshots/f6-time-map.png)](screenshots/f6-time-map.png) |

## Inside the code

| 10 locations | 12 step-free links | 8 hourly slots | 100-byte matrix |
| :---: | :---: | :---: | :---: |

The planner stores the campus as a **10 × 10 adjacency matrix**. Each byte identifies a connection. A value of `0` means no link and `FFh` means stairs. Both directions share a link ID. A room can also serve as an intermediate node in this model.

| Stage | Assembly procedure | What it does |
| --- | --- | --- |
| Filter | [`IsOpenConnection`](Campus_Access.asm#L605-L625) | Tests the selected slot bit against a link's closure mask and checks the preview link. |
| Search | [`SearchRoutes`](Campus_Access.asm#L487-L560) | Uses a FIFO queue and neighbor lists to discover nodes in increasing segment count. |
| Reconstruct | [`PrintRouteSummary`](Campus_Access.asm#L564-L598) | Follows parent indices from the target back to the source, then prints the path in forward order. |
| Display | [`NativeDrawMap`](Campus_Access.asm#L1388-L1457) | Highlights the route and marks closures on the text-mode map. |

A full breadth-first search takes **O(V + E)** time and **O(V)** extra space. F1 stops when it discovers the target. F2 compares both candidates after the search and favors the first candidate on a tie.

<details>
<summary><strong>Jump to the six feature procedures</strong></summary>

| Role | Choice 1 | Choice 2 |
| --- | --- | --- |
| Student | [`FindRoute`](Campus_Access.asm#L416-L439) | [`FindEntrance`](Campus_Access.asm#L441-L483) |
| Facilities Officer | [`ScheduleClosure`](Campus_Access.asm#L627-L667) | [`PreviewClosure`](Campus_Access.asm#L669-L742) |
| Class Coordinator | [`RecommendRooms`](Campus_Access.asm#L777-L859) | [`CheckRoomChange`](Campus_Access.asm#L890-L943) |

</details>

## Test cases

Use a fresh schedule unless a closure is specified. Slots 1–8 are consecutive one-hour intervals from 08:00 to 16:00.

| Feature | Inputs in prompt order | Expected result |
| --- | --- | --- |
| F1 | `9, 9, 1` | Same location, zero segments |
| F1 | `5, 9, 1` | Two segments via the lift, avoiding stairs |
| F2 | `9, 2, 1` | Level 10 Lift, one segment |
| F3 | `6, 4, 2` | Reject the last slot and ask again |
| F4 | `1, 6, 3`, then F1 `1, 9, 3` | Preview shows two lost rooms. F1 still finds four segments. |
| F5 | `73, 1, 1` | No room meets the seat requirement |
| F6 | `7, 9, 1, 9` | The break is exactly long enough |

---

<sub>Screen captures show the 80 × 25 text display of the Emu8086-compiled executable running in a local 8086 test emulator. Fonts and spacing may differ in the desktop application.</sub>

[Back to top ↑](#bracu-campus-access-planner)
