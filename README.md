# BRACU Campus Access Planner

**CSE341 · Microprocessors · BRAC University**  
Intel 8086 assembly · Emu8086 · 16-bit DOS · [Source code](Campus_Access.asm)

Can a student still reach a tenth-floor classroom if the lift closes between classes? This program lets students find step-free routes, facilities officers preview closures, and class coordinators choose reachable rooms. All six features run from a single assembly file.

![A four-segment route from BRACU Gate 1 via 09A Entrance and the two lift nodes to Room 10A-04C](screenshots/f1-route-map.png)

**Reading the map** — The highlighted IDs follow **01 → 03 → 05 → 06 → 09**. The left column pairs each ID with a location. Five locations make four segments.

| Symbol | Meaning |
| --- | --- |
| `*` in cyan | Selected route |
| `x` in red | Scheduled or proposed closure |
| `.` | Step-free connection |
| `:` | Stairs, excluded from route searches |

> **Scope:** The room codes come from BRAC University's [Summer 2026 class schedule, page 32](https://www.bracu.ac.bd/sites/default/files/uploads/2026/06/08/Class%20Schedule%20Summer%202026.pdf#page=32). The graph, gates, entrances, room capacities, bookings and travel times are simulated for a classroom demonstration. The diagram is schematic and should not be used for real campus navigation.

[Run the program](#run-the-program) · [Feature walkthrough](#feature-walkthrough) · [How routing works](#how-routing-works) · [Test cases](#test-cases)

## Run the program

1. Download [Campus_Access.asm](Campus_Access.asm) or clone this repository.
2. Open the file in **Emu8086**, select **Emulate**, then **Run**. For the demo, set the step delay to **0 ms**.
3. Choose a role, then choose one of its two tasks. Click a menu row or press the corresponding number key.
4. At each input prompt, type a number and press **Enter**. Use **M** when offered to see the map. Press **Enter** to return to the role menu.
5. Use **0** or **Esc** to change roles. At the home screen, either exits the program.

The program needs no external map files or database. Closures stay active while you switch roles. Restart the program to clear the schedule.

![Home screen with Student, Facilities Officer and Class Coordinator roles](screenshots/home.png)

| Role | First choice | Second choice |
| --- | --- | --- |
| 1 · Student | F1 · Find a step-free route | F2 · Find the nearest entrance |
| 2 · Facilities Officer | F3 · Schedule a closure | F4 · Preview a closure |
| 3 · Class Coordinator | F5 · Find a replacement room | F6 · Check time between classes |

**F1–F6 are feature labels.** Use the numbers shown in the menu. For example, to open F5 press **3**, then **1**.

## Feature walkthrough

### F1 · Find a step-free route

**Student → 1** · Start `1` · Destination `9` · Slot `1`

From Gate 1, the route goes through 09A Entrance and the Level 9 and Level 10 lifts to Room 10A-04C. The planner skips the direct staircase from node 05 to 09. Press **M** to see the highlighted map at the top of this README.

![F1 output showing the ordered route and four segments](screenshots/f1-route.png)

### F2 · Find the nearest reachable entrance

**Student → 2** · Start `2` · Access area `1` · Slot `1`

From Gate 2, **09H Entrance** is one segment away. Area 1 compares the 09A and 09H entrances. Area 2 compares the Level 9 and Level 10 lift entrances.

| Recommendation | Highlighted approach |
| --- | --- |
| ![F2 recommends 09H Entrance](screenshots/f2-entrance.png) | ![Gate 2 to 09H Entrance](screenshots/f2-entrance-map.png) |

**Try a detour.** In a fresh run, use F3 to close connection `1` for slots `2` through `4`. Return to F2 and enter `1`, `1`, `3`. Gate 1's direct ramp to 09A is closed. The selected path now runs through the 09H-33C room node to 09H Entrance in two segments.

![The direct ramp is red and the alternative path from Gate 1 through node 08 to 09H Entrance is cyan](screenshots/detour-map.png)

[View the detour's text result](screenshots/detour.png)

### F3 · Schedule a connection closure

**Facilities Officer → 1** · Connection `6` · First slot `2` · Last slot `4`

This closes the lift between levels 9 and 10 for **09:00–12:00**, including both boundary slots. The program rejects unknown connection IDs and reversed ranges.

![The lift closure is saved for slots two through four](screenshots/f3-closure.png)

Switch to Student and repeat F1 from `1` to `9`. In slot `3` the room is unreachable. In slot `5` the four-segment route is available again.

[View the unreachable result](screenshots/unreachable.png)

### F4 · Preview closure impact

**Facilities Officer → 2** · Gate `1` · Connection `6` · Slot `3`

Start with a fresh schedule or run this preview **before** saving F3. The preview compares the current graph with a temporary closure. Both **10A-04C** and **10B-15C** lose step-free access from Gate 1. The red crosses mark the proposed closure between nodes 05 and 06.

![Preview map showing the closed lift between nodes 05 and 06 in red](screenshots/f4-impact-map.png)

| Lift closure · link 6 | Corridor closure · link 2 |
| --- | --- |
| ![Rooms 10A-04C and 10B-15C lose access](screenshots/f4-impact.png) | ![Rooms remain reachable but two routes become longer](screenshots/f4-longer.png) |

Repeat the preview with connection `2`. Room 09H-33C now takes **four segments instead of one**. The preview leaves the saved schedule unchanged.

### F5 · Recommend a replacement classroom

**Class Coordinator → 1** · Class size `36` · Slot `1` · Arrival gate `1`

The planner filters out booked, undersized and unreachable rooms. It ranks the remaining rooms by segment count, then by fewer spare seats. **09H-33C** ranks first with 55 seats, 19 spare seats and a one-segment route. For the two four-segment rooms, 10A-04C ranks above 10B-15C because it leaves fewer empty seats.

| Ranked rooms | Route to the first recommendation |
| --- | --- |
| ![Eligible room list for 36 students](screenshots/f5-room.png) | ![One segment from Gate 1 to 09H-33C](screenshots/f5-room-map.png) |

### F6 · Check a back-to-back room change

**Class Coordinator → 2** · Current room `7` · Next room `9` · Slot `1` · Break `5` minutes

From 09A-02C to 10A-04C, the route covers **three segments**. At three demo minutes per segment, the trip takes nine minutes. A five-minute break is **four minutes short**.

| Travel-time calculation | Room-to-room route |
| --- | --- |
| ![Nine minutes required, four extra minutes needed](screenshots/f6-time.png) | ![Highlighted route from room 07 through the lifts to room 09](screenshots/f6-time-map.png) |

## How routing works

The [assembly source](Campus_Access.asm) stores ten locations in a **10 × 10 adjacency matrix**. Each cell holds `0` for no connection, `FFh` for stairs, or a connection ID from `1` to `12`. A connection ID identifies a link and carries no distance weight. Both directions share the same ID.

1. **Check availability.** Each connection has one byte of closure data. Each bit represents an hourly slot. `IsOpenConnection` tests the active bit and excludes stairs and any temporary preview closure.
2. **Search in layers.** `SearchRoutes` uses breadth-first search with a fixed-size FIFO queue. A neighbor list avoids scanning empty matrix entries. Each newly discovered location gets a distance and a parent.
3. **Choose a destination.** F1 stops when it discovers the requested target. F2 compares the two entrance distances after the search. Equal distances favor the first entrance in the pair.
4. **Reconstruct the path.** `PrintRouteSummary` walks the parent chain backward and prints it in forward order. `NativeDrawMap` highlights those same connections.

A full BFS takes **O(V + E)** time with the neighbor lists and **O(V)** auxiliary space. The adjacency matrix occupies 100 bytes. The model treats rooms as graph nodes, so a route can pass through a room node.

### Source guide

| Area | Procedures |
| --- | --- |
| Student | `FindRoute`, `FindEntrance` |
| Facilities | `ScheduleClosure`, `PreviewClosure` |
| Coordination | `RecommendRooms`, `CheckRoomChange` |
| Shared routing | `SearchRoutes`, `IsOpenConnection`, `PrintRouteSummary` |
| Input and display | `ReadRange`, `ReadUnsigned`, `ReadNativeMenu`, `NativeDrawMap` |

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

**Screen captures** · The screenshots show the 80 × 25 text display from the Emu8086-compiled executable running in a local 8086 test emulator. They include the program's DOS output and BIOS map display. Fonts and spacing may differ in the Emu8086 desktop window.
