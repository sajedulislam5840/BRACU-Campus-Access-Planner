; CSE341 Microprocessors - BRACU Merul Badda - Step-Free Campus Demo
; Emu8086, 16-bit DOS EXE. Click a menu row or press its number key.
; For feature prompts, type the displayed ID or value and press Enter.
; Member 1: F1, F2 and breadth-first search / path reconstruction.
; Member 2: F3, F4 and map data / closure filtering.
; Member 3: F5, F6 and decimal input / output routines.

; Room codes: BRAC University Summer 2026 class schedule, p.32 (CSE341).
; Gates, entrances, links, capacities, bookings and travel times are simulated.
.MODEL SMALL
.STACK 100H

.DATA

NODE_COUNT EQU 10
ROOM_START EQU 6
ROOM_COUNT EQU 4
EDGE_COUNT EQU 12
SLOT_COUNT EQU 8
UNREACHED EQU 0FFH
MINUTES_PER_SEGMENT EQU 3

; Matrix rows and columns are in the same order as NodeNames.
; 0 = no link, FFh = stairs, 1..12 = step-free connection ID.
; Links are bidirectional. The numbered links can be closed by slot.
CampusMap DB  0, 0, 1, 0, 0, 0, 0, 2, 0, 0
          DB  0, 0, 0, 3, 0, 0, 0, 0, 0, 0
          DB  1, 0, 0, 0, 4, 0, 0, 0, 0, 0
          DB  0, 3, 0, 0, 5, 0, 0, 8, 0, 0
          DB  0, 0, 4, 5, 0, 6, 7, 0, 0FFH, 0
          DB  0, 0, 0, 0, 6, 0, 0, 0, 9, 10
          DB  0, 0, 0, 0, 7, 0, 0, 11, 0, 0
          DB  2, 0, 0, 8, 0, 0, 11, 0, 0, 0
          DB  0, 0, 0, 0, 0FFH, 9, 0, 0, 0, 12
          DB  0, 0, 0, 0, 0, 10, 0, 0, 12, 0

; Node indices are zero based internally. Menu IDs are one based.
Name0 DB 'BRACU Gate 1$'
Name1 DB 'BRACU Gate 2$'
Name2 DB '09A Entrance$'
Name3 DB '09H Entrance$'
Name4 DB 'Level 9 Lift$'
Name5 DB 'Level 10 Lift$'
Name6 DB 'Room 09A-02C$'
Name7 DB 'Room 09H-33C$'
Name8 DB 'Room 10A-04C$'
Name9 DB 'Room 10B-15C$'
NodeNames DW OFFSET Name0, OFFSET Name1, OFFSET Name2, OFFSET Name3
          DW OFFSET Name4, OFFSET Name5, OFFSET Name6, OFFSET Name7
          DW OFFSET Name8, OFFSET Name9
EntranceA DB 2, 4
EntranceB DB 3, 5

; Connection descriptions use matrix node indices.
; Type: 0 = corridor, 1 = ramp, 2 = lift.
EdgeFrom DB 0, 0, 1, 2, 3, 4, 4, 3, 5, 5, 6, 8
EdgeTo   DB 2, 7, 3, 4, 4, 5, 6, 7, 8, 9, 7, 9

SlotBits DB 01H, 02H, 04H, 08H, 10H, 20H, 40H, 80H
ClosedSlots DB EDGE_COUNT DUP(0)
ActiveSlotBit DB 0
PreviewEdge DB 0

; Set bits in RoomBusy mean already booked in the corresponding slot.
RoomSeats DW 38, 55, 44, 72
RoomBusy  DB 12H, 24H, 42H, 88H

Distance DB NODE_COUNT DUP(?)
Parent DB NODE_COUNT DUP(?)
Queue DB NODE_COUNT DUP(?)
QueueHead DB ?
QueueTail DB ?
CurrentNode DB ?
; Sparse row index for CampusMap. Only non-stair neighbors, sorted by ID.
NeighborStart DB 0,2,3,5,8,12,15,17,20,22
NeighborEnd DB 2,3,5,8,12,15,17,20,22,24
Neighbors DB 2,7, 3, 0,4, 1,4,7, 2,3,5,6, 4,8,9, 4,7, 0,3,6, 5,9, 5,8
StopNode DB 0FFH
NextDepth DB ?

ReversePath DB NODE_COUNT DUP(?)
BeforeDistance DB ROOM_COUNT DUP(?)

SourceNode DB ?
TargetNode DB ?
StartSlot DB ?
SelectedEdge DB ?
BestEntrance DB ?
RequestedSeats DW ?
AvailableMinutes DW ?
RequiredMinutes DW ?
Candidates DB ROOM_COUNT DUP(?)
BestRoom DW ?
BestDistance DB ?
BestSpare DW ?
AnyPrinted DB ?

; DOS buffered input also reserves space for the terminating carriage return.
InputBuffer DB 32, 0, 33 DUP(0)

MainMenu DB 13,10,'=== BRACU Merul Badda - Step-Free Campus Demo ===',13,10
         DB '1. Student',13,10,'2. Facilities Officer',13,10
         DB '3. Class Coordinator',13,10,'0. Exit',13,10,'$'
StudentMenu DB 13,10,'Student',13,10,'1. Find a Step-Free Route',13,10
            DB '2. Find the Nearest Reachable Entrance',13,10,'0. Back',13,10,'$'
FacilitiesMenu DB 13,10,'Facilities Officer',13,10,'1. Schedule a Connection Closure',13,10
               DB '2. Preview Closure Impact',13,10,'0. Back',13,10,'$'
CoordinatorMenu DB 13,10,'Class Coordinator',13,10
                DB '1. Recommend a Replacement Classroom',13,10
                DB '2. Check a Back-to-Back Room Change',13,10,'0. Back',13,10,'$'

ChoicePrompt DB 'Choice: $'
FromPrompt DB 'Starting location ID: $'
ToPrompt DB 'Destination location ID: $'
GatePrompt DB 'Arrival gate ID: $'
PreviewGatePrompt DB 'Gate to use for this preview: $'
RoomFromPrompt DB 'Current classroom ID: $'
RoomToPrompt DB 'Next classroom ID: $'
BuildingList DB 13,10,'1. Level 9 classroom entrances',13,10,'2. Lift entrances (levels 9 and 10)',13,10,'$'
BuildingPrompt DB 'Access area ID: $'
SlotList DB 'Slots: 1=08-09  2=09-10  3=10-11  4=11-12',13,10
         DB '       5=12-13  6=13-14  7=14-15  8=15-16',13,10,'$'
SlotPrompt DB 'Time slot (1-8): $'
StartSlotPrompt DB 'First closed slot (1-8): $'
EndSlotPrompt DB 'Last closed slot (inclusive): $'
EdgePrompt DB 'Connection ID: $'
SizePrompt DB 'Class size (1-65535): $'
MinutesPrompt DB 'Minutes between classes (0-65535): $'

PlacesHeading DB 13,10
    DB 'Locations  /  Enter the number shown',13,10
    DB '1. BRACU Gate 1           2. BRACU Gate 2',13,10
    DB '3. 09A Entrance           4. 09H Entrance',13,10
    DB '5. Level 9 Lift           6. Level 10 Lift',13,10
    DB '7. Room 09A-02C           8. Room 09H-33C',13,10
    DB '9. Room 10A-04C           10. Room 10B-15C',13,10,'$'
GatesHeading DB 13,10
    DB '1. BRACU Gate 1      2. BRACU Gate 2',13,10,'$'
RoomsHeading DB 13,10
    DB '7. Room 09A-02C      8. Room 09H-33C',13,10
    DB '9. Room 10A-04C      10. Room 10B-15C',13,10,'$'
ConnectionsHeading DB 13,10
    DB 'Choose the path by number',13,10
    DB ' 1. Ramp       BRACU Gate 1 to 09A Entrance',13,10
    DB ' 2. Corridor   BRACU Gate 1 to Room 09H-33C',13,10
    DB ' 3. Ramp       BRACU Gate 2 to 09H Entrance',13,10
    DB ' 4. Corridor   09A Entrance to Level 9 Lift',13,10
    DB ' 5. Corridor   09H Entrance to Level 9 Lift',13,10
    DB ' 6. Lift       Level 9 Lift to Level 10 Lift',13,10
    DB ' 7. Corridor   Level 9 Lift to Room 09A-02C',13,10
    DB ' 8. Corridor   09H Entrance to Room 09H-33C',13,10
    DB ' 9. Corridor   Level 10 Lift to Room 10A-04C',13,10
    DB '10. Corridor   Level 10 Lift to Room 10B-15C',13,10
    DB '11. Corridor   Room 09A-02C to Room 09H-33C',13,10
    DB '12. Corridor   Room 10A-04C to Room 10B-15C',13,10,'$'
BadNumber DB 'Enter a whole number from $'
RangeTo DB ' to $'
Period DB '.$'
DotSpace DB '. $'
NewLine DB 13,10,'$'
RouteLabel DB 13,10,'Route: $'
Arrow DB ' -> $'
SegmentLabel DB 'Segments: $'
BestEntranceMsg DB 'Recommended entrance: $'
NoRouteMsg DB 'Destination is unreachable by a step-free route in this slot.',13,10,'$'
NoEntranceMsg DB 'Neither entrance is reachable by a step-free route in this slot.',13,10,'$'
SavedMsg DB 'Closure saved for the selected slots.',13,10,'$'
LostHeading DB 'Rooms that would lose step-free access:',13,10,'$'
LongerHeading DB 'Rooms that would remain reachable by a longer route:',13,10,'$'
NoneMsg DB '  None.',13,10,'$'
IndentText DB '  $'
DistanceOpen DB ' (segments: $'
CloseParen DB ')$'
RankHeading DB 'Eligible rooms, nearest first. Route shown for the first room.',13,10,'$'
SeatsText DB ' seats total, $'
SpareText DB ' spare; $'
SegmentsText DB ' segments$'
NoRoomsMsg DB 'No available, reachable room has enough seats in this slot.',13,10,'$'
TravelMsg DB 'Estimated travel time: $'
MinutesText DB ' minute(s).',13,10,'$'
EnoughMsg DB 'The break is long enough.',13,10,'$'
MoreMsg DB 'Additional break time needed: $'

; Emu8086 text-mode presentation. The route and closure data above are shared
; with the regular DOS output and the browser, which has its own display.
NativeMode DB 0
MousePresent DB 0
MouseLatch DB 0
MenuChoice DW ?
MenuIndex DB ?
NativeRouteCount DB 0
NativePreview DB 0
NativeClosureView DB 0
NativeFrom DB ?
NativeTo DB ?
NativeCell DW ?
NativeColumns DB 45, 75, 55, 64, 64, 75, 55, 45, 69, 75
NativeRows DB 5, 17, 5, 17, 5, 5, 11, 11, 10, 13
NativeIds DB '01$02$03$04$05$06$07$08$09$10$'
NativeShortNames DB '01 BRACU Gate 1$', '02 BRACU Gate 2$', '03 09A Entrance$'
                 DB '04 09H Entrance$', '05 Level 9 Lift$', '06 Level 10 Lift$'
                 DB '07 Room 09A-02C$', '08 Room 09H-33C$', '09 Room 10A-04C$', '10 Room 10B-15C$'
; Base map for results. Only closed links and route links need overlays.
NativeOverview DB '01........03.......05.........06  '
    DB '.                ...', 58, '        ..   '
    DB '.               .  . ', 58, '     .. .   '
    DB '.             ..   .  ', 58, '   .   .   '
    DB '.            .     .   ', 58, ' .    .   '
    DB '.          ..      .    09    .   '
    DB '08........07       .    .     .   '
    DB '.                  .    .     .   '
    DB '.                  .    ......10  '
    DB '.                  .              '
    DB '.                  .              '
    DB '.                  .              '
    DB '...................04.........02  '
    DB '                                  '
; Packed BIOS row and column per link, terminated by zero.
Link1Cells DW 1327, 1328, 1329, 1330, 1331, 1332, 1333, 1334, 0
Link2Cells DW 1581, 1837, 2093, 2349, 2605, 0
Link3Cells DW 4426, 4425, 4424, 4423, 4422, 4421, 4420, 4419, 4418, 0
Link4Cells DW 1337, 1338, 1339, 1340, 1341, 1342, 1343, 0
Link5Cells DW 4160, 3904, 3648, 3392, 3136, 2880, 2624, 2368, 2112, 1856, 1600, 0
Link6Cells DW 1346, 1347, 1348, 1349, 1350, 1351, 1352, 1353, 1354, 0
Link7Cells DW 1599, 1598, 1853, 2108, 2107, 2362, 2617, 2616, 0
Link8Cells DW 4415, 4414, 4413, 4412, 4411, 4410, 4409, 4408, 4407, 4406, 4405, 4404, 4403, 4402, 4401, 4400, 4399, 4398, 4397, 4141, 3885, 3629, 3373, 3117, 0
Link9Cells DW 1610, 1865, 1864, 2119, 2374, 0
Link10Cells DW 1611, 1867, 2123, 2379, 2635, 2891, 3147, 0
Link11Cells DW 2870, 2869, 2868, 2867, 2866, 2865, 2864, 2863, 0
Link12Cells DW 2885, 3141, 3397, 3398, 3399, 3400, 3401, 3402, 0
LinkOffsets DW OFFSET Link1Cells, OFFSET Link2Cells, OFFSET Link3Cells, OFFSET Link4Cells, OFFSET Link5Cells, OFFSET Link6Cells, OFFSET Link7Cells, OFFSET Link8Cells, OFFSET Link9Cells, OFFSET Link10Cells, OFFSET Link11Cells, OFFSET Link12Cells
; BIOS menu labels start with their byte count.
NativeBanner DB 34, ' BRACU  |  MERUL BADDA  |  CSE341 '
NativeNote DB 71, 'Demo gates, paths, bookings and seats. BRACU CSE341 rooms, Summer 2026.'
NativeCampus DB 21, 'BRACU MAP (SIMULATED)'
; Native landing page. All lines are exactly 46 cells, centred on 80 columns.
; Role 0 is the home screen. A result returns to the same role.
ActiveRole DB 0
RoleBase DB 0,0,2,4
PageOffsets DW OFFSET HomePage, OFFSET LearnerPage, OFFSET OfficerPage, OFFSET CoordinatorPage
; Only visible rows are clickable. 255 represents blank space.
HitRow DB 255,255,255,255,255,255,255,255,1,255,255,2,255,255,3,255,255,0,255
PortalBrand DB '  BRAC UNIVERSITY                MERUL BADDA  '
PortalTitle DB '  CAMPUS ACCESS PLANNER                       '
PortalIntro DB '  Step-free travel and classroom access       '
PortalMouse DB '  Click a row or press its number.  Esc = 0   '
PortalKeys DB '  Use the number keys.              Esc = 0   '
HomePage DB '  SELECT YOUR ROLE                            '
    DB '  1   Student                              >  '
    DB '  2   Facilities Officer                   >  '
    DB '  3   Class Coordinator                    >  '
    DB '  0   Exit                                    '
LearnerPage DB '  STUDENT                                     '
    DB '  1   Find a step-free route               >  '
    DB '  2   Find the nearest entrance            >  '
    DB '                                              '
    DB '  0   Back to roles                           '
OfficerPage DB '  FACILITIES OFFICER                          '
    DB '  1   Schedule a closure                   >  '
    DB '  2   Preview the impact of a closure      >  '
    DB '                                              '
    DB '  0   Back to roles                           '
CoordinatorPage DB '  CLASS COORDINATOR                           '
    DB '  1   Find a replacement classroom         >  '
    DB '  2   Check time between classes           >  '
    DB '                                              '
    DB '  0   Back to roles                           '
NativeLegendOpen DB 24, '. Step-free     ', 58, ' Stairs'
NativeLegendRoute DB 34, '* Route         x Closed / preview'
NativeRouteHeading DB 14, 'SELECTED ROUTE'
NativeClosureHeading DB 32, 'CONNECTIONS IN THE SELECTED SLOT'
NativeMapContinue DB 20, 'Enter   Back to menu'
NativePauseMap DB 13,10,'M  View map       Enter  Back to menu',13,10,'$'
NativePauseMenu DB 13,10,'Press any key to return to the menu.',13,10,'$'

.CODE
MAIN PROC
    MOV AX, @DATA
    MOV DS, AX
    CALL InitializeNativeDisplay

    CMP NativeMode, 0
    JE MainTextMenu
NativeHome:
    CALL ReadNativeMenu
    CMP AL, 0
    JE MainExit
    CMP AL, 1
    JE RunRoute
    CMP AL, 2
    JE RunEntrance
    CMP AL, 3
    JE RunClosure
    CMP AL, 4
    JE RunPreview
    CMP AL, 5
    JE RunRoom
    CALL CheckRoomChange
    JMP NativeFinish
RunRoute:
    CALL FindRoute
    JMP NativeFinish
RunEntrance:
    CALL FindEntrance
    JMP NativeFinish
RunClosure:
    CALL ScheduleClosure
    JMP NativeFinish
RunPreview:
    CALL PreviewClosure
    JMP NativeFinish
RunRoom:
    CALL RecommendRooms
NativeFinish:
    CALL PauseNativeResult
    JMP NativeHome
MainMenuLoop:
MainTextMenu:
    LEA DX, MainMenu
    CALL PrintString
    LEA DX, ChoicePrompt
    XOR BX, BX
    MOV CX, 3
    CALL ReadRange
MainChoice:
    CMP AX, 0
    JE MainExit
    CMP AX, 1
    JE OpenStudent
    CMP AX, 2
    JE OpenFacilities
    CALL CoordinatorRole
    JMP MainMenuLoop
OpenStudent:
    CALL StudentRole
    JMP MainMenuLoop
OpenFacilities:
    CALL FacilitiesRole
    JMP MainMenuLoop
MainExit:
    MOV AX, 4C00H
    INT 21H
MAIN ENDP

StudentRole PROC
StudentMenuLoop:
    LEA DX, StudentMenu
    CALL ReadRoleChoice
    CMP AX, 0
    JE StudentBack
    CMP AX, 1
    JE StudentRouteChoice
    CALL FindEntrance
    CALL PauseNativeResult
    JMP StudentMenuLoop
StudentRouteChoice:
    CALL FindRoute
    CALL PauseNativeResult
    JMP StudentMenuLoop
StudentBack:
    RET
StudentRole ENDP

FacilitiesRole PROC
FacilitiesMenuLoop:
    LEA DX, FacilitiesMenu
    CALL ReadRoleChoice
    CMP AX, 0
    JE FacilitiesBack
    CMP AX, 1
    JE FacilitiesScheduleChoice
    CALL PreviewClosure
    CALL PauseNativeResult
    JMP FacilitiesMenuLoop
FacilitiesScheduleChoice:
    CALL ScheduleClosure
    CALL PauseNativeResult
    JMP FacilitiesMenuLoop
FacilitiesBack:
    RET
FacilitiesRole ENDP

CoordinatorRole PROC
CoordinatorMenuLoop:
    LEA DX, CoordinatorMenu
    CALL ReadRoleChoice
    CMP AX, 0
    JE CoordinatorBack
    CMP AX, 1
    JE CoordinatorRoomsChoice
    CALL CheckRoomChange
    CALL PauseNativeResult
    JMP CoordinatorMenuLoop
CoordinatorRoomsChoice:
    CALL RecommendRooms
    CALL PauseNativeResult
    JMP CoordinatorMenuLoop
CoordinatorBack:
    RET
CoordinatorRole ENDP

ReadRoleChoice PROC
ReadTextRoleChoice:
    CALL PrintString
    LEA DX, ChoicePrompt
    XOR BX, BX
    MOV CX, 2
    CALL ReadRange
    RET
ReadRoleChoice ENDP

; ---------------------------------------------------------------------------
; Member 1 - F1, F2 and the shared route search.
; ---------------------------------------------------------------------------

FindRoute PROC
    CALL ShowLocations
    LEA DX, FromPrompt
    CALL ReadLocation
    MOV SourceNode, AL
    LEA DX, ToPrompt
    CALL ReadLocation
    MOV TargetNode, AL
    CALL ReadSlot
    MOV AL, TargetNode
    MOV StopNode, AL
    MOV AL, SourceNode
    CALL SearchRoutes
    XOR BX, BX
    MOV BL, TargetNode
    CMP Distance[BX], UNREACHED
    JE RouteUnavailable
    CALL PrintRouteSummary
    RET
RouteUnavailable:
    LEA DX, NoRouteMsg
    CALL PrintString
    RET
FindRoute ENDP

FindEntrance PROC
    CALL ShowLocations
    LEA DX, FromPrompt
    CALL ReadLocation
    MOV SourceNode, AL
    LEA DX, BuildingList
    CALL PrintString
    LEA DX, BuildingPrompt
    MOV BX, 1
    MOV CX, 2
    CALL ReadRange
    DEC AX
    PUSH AX
    CALL ReadSlot
    MOV AL, SourceNode
    CALL SearchRoutes
    POP SI

    XOR BX, BX
    MOV BL, EntranceA[SI]
    MOV BestEntrance, BL
    MOV AL, Distance[BX]
    MOV BL, EntranceB[SI]
    CMP AL, Distance[BX]
    JBE EntranceSelected
    MOV BestEntrance, BL
EntranceSelected:
    MOV BL, BestEntrance
    CMP Distance[BX], UNREACHED
    JE EntranceUnavailable
    MOV TargetNode, BL
    LEA DX, BestEntranceMsg
    CALL PrintString
    MOV AL, TargetNode
    CALL PrintNodeName
    CALL PrintNewLine
    CALL PrintRouteSummary
    RET
EntranceUnavailable:
    LEA DX, NoEntranceMsg
    CALL PrintString
    RET
FindEntrance ENDP

; Input AL = source index. ActiveSlotBit and PreviewEdge select closures.
; Output Distance[] and Parent[]. Each vertex enters the queue at most once.
SearchRoutes PROC
    XOR AH, AH
    PUSH AX
    XOR BX, BX
    MOV CX, NODE_COUNT
SearchClear:
    MOV Distance[BX], UNREACHED
    MOV Parent[BX], UNREACHED
    INC BX
    LOOP SearchClear
    POP BX
    MOV Distance[BX], 0
    CMP BL, StopNode
    JNE StartQueue
    MOV StopNode, 0FFH
    RET
StartQueue:
    MOV Queue[0], BL
    MOV QueueHead, 0
    MOV QueueTail, 1

SearchDequeue:
    XOR BX, BX
    MOV BL, QueueHead
    CMP BL, QueueTail
    JAE SearchDone
    MOV AL, Queue[BX]
    MOV CurrentNode, AL
    INC QueueHead
    XOR AH, AH
    MOV BX, AX
    MOV CL, NeighborEnd[BX]
    MOV DL, NeighborStart[BX]
    XOR DH, DH
    MOV DI, DX
    MOV DL, Distance[BX]
    INC DL
    MOV NextDepth, DL
    MOV DL, NODE_COUNT
    MUL DL
    MOV BX, AX
SearchNeighbor:
    XOR AX, AX
    MOV AL, Neighbors[DI]
    MOV SI, AX
    CMP Distance[SI], UNREACHED
    JNE SearchNextNeighbor
    MOV AL, CampusMap[BX+SI]
    CALL IsOpenConnection
    CMP AL, 0
    JE SearchNextNeighbor
    MOV AL, CurrentNode
    MOV Parent[SI], AL
    MOV AL, NextDepth
    MOV Distance[SI], AL
    MOV AX, SI
    CMP AL, StopNode
    JE SearchDone
    PUSH BX
    XOR BX, BX
    MOV BL, QueueTail
    MOV Queue[BX], AL
    INC QueueTail
    POP BX
SearchNextNeighbor:
    INC DI
    MOV AX, DI
    CMP AL, CL
    JB SearchNeighbor
    JMP SearchDequeue
SearchDone:
    MOV StopNode, 0FFH
    RET
SearchRoutes ENDP

; Follow parents from the target to the source, then display in reverse.
; Call only for a reachable TargetNode.
PrintRouteSummary PROC
    LEA DX, RouteLabel
    CALL PrintString
    XOR BX, BX
    MOV BL, TargetNode
    XOR SI, SI
RouteCollect:
    MOV ReversePath[SI], BL
    INC SI
    MOV BL, Parent[BX]
    CMP BL, UNREACHED
    JNE RouteCollect
    MOV AX, SI
    MOV NativeRouteCount, AL
RoutePrint:
    DEC SI
    MOV AL, ReversePath[SI]
    CALL PrintNodeName
    CMP SI, 0
    JE RoutePrintDistance
    LEA DX, Arrow
    CALL PrintString
    JMP RoutePrint
RoutePrintDistance:
    CALL PrintNewLine
    LEA DX, SegmentLabel
    CALL PrintString
    XOR BX, BX
    MOV BL, TargetNode
    XOR AX, AX
    MOV AL, Distance[BX]
    CALL PrintUnsigned
    CALL PrintNewLine
    RET
PrintRouteSummary ENDP

; ---------------------------------------------------------------------------
; Member 2 - F3, F4 and the closure rules used by all roles.
; ---------------------------------------------------------------------------

; AL is a matrix entry on input and a Boolean on output. Preserves BX.
IsOpenConnection PROC
    CMP AL, 0
    JE ConnectionBlocked
    CMP AL, UNREACHED
    JE ConnectionBlocked
    CMP AL, PreviewEdge
    JE ConnectionBlocked
    PUSH BX
    XOR BX, BX
    MOV BL, AL
    DEC BX
    MOV AL, ClosedSlots[BX]
    POP BX
    TEST AL, ActiveSlotBit
    JNZ ConnectionBlocked
    MOV AL, 1
    RET
ConnectionBlocked:
    XOR AL, AL
    RET
IsOpenConnection ENDP

ScheduleClosure PROC
    CALL ReadConnection
    MOV SelectedEdge, AL
    LEA DX, SlotList
    CALL PrintString
    LEA DX, StartSlotPrompt
    MOV BX, 1
    MOV CX, SLOT_COUNT
    CALL ReadRange
    MOV StartSlot, AL
    MOV BX, AX
    LEA DX, EndSlotPrompt
    CALL ReadRange

    MOV CX, AX
    XOR AX, AX
    MOV AL, StartSlot
    MOV SI, AX
    DEC SI
    XOR BX, BX
    MOV BL, SelectedEdge
    DEC BX
ScheduleMark:
    MOV AL, SlotBits[SI]
    OR ClosedSlots[BX], AL
    INC SI
    CMP SI, CX
    JB ScheduleMark
    CMP NativeMode, 0
    JE ScheduleReport
    XOR BX, BX
    MOV BL, StartSlot
    DEC BX
    MOV AL, SlotBits[BX]
    MOV ActiveSlotBit, AL
    MOV NativeClosureView, 1
ScheduleReport:
    LEA DX, SavedMsg
    CALL PrintString
    RET
ScheduleClosure ENDP

PreviewClosure PROC
    LEA DX, PreviewGatePrompt
    CALL ReadGate
    MOV SourceNode, AL
    CALL ReadConnection
    MOV SelectedEdge, AL
    CALL ReadSlot

    MOV AL, SourceNode
    CALL SearchRoutes
    XOR SI, SI
PreviewCopy:
    MOV AL, Distance[SI+ROOM_START]
    MOV BeforeDistance[SI], AL
    INC SI
    CMP SI, ROOM_COUNT
    JB PreviewCopy

    MOV AL, SelectedEdge
    MOV PreviewEdge, AL
    MOV NativePreview, AL
    MOV NativeClosureView, 1
    MOV AL, SourceNode
    CALL SearchRoutes
    MOV PreviewEdge, 0

    LEA DX, LostHeading
    CALL PrintString
    MOV AnyPrinted, 0
    XOR SI, SI
PreviewLostLoop:
    CMP BeforeDistance[SI], UNREACHED
    JE PreviewNextLost
    CMP Distance[SI+ROOM_START], UNREACHED
    JNE PreviewNextLost
    CALL PrintPreviewRoom
    CALL PrintNewLine
PreviewNextLost:
    INC SI
    CMP SI, ROOM_COUNT
    JB PreviewLostLoop
    CALL PrintNoneIfEmpty

    LEA DX, LongerHeading
    CALL PrintString
    MOV AnyPrinted, 0
    XOR SI, SI
PreviewLongerLoop:
    MOV AL, Distance[SI+ROOM_START]
    CMP AL, UNREACHED
    JE PreviewNextLonger
    CMP AL, BeforeDistance[SI]
    JBE PreviewNextLonger
    CALL PrintPreviewRoom
    LEA DX, DistanceOpen
    CALL PrintString
    XOR AX, AX
    MOV AL, BeforeDistance[SI]
    CALL PrintUnsigned
    LEA DX, Arrow
    CALL PrintString
    MOV AL, Distance[SI+ROOM_START]
    XOR AH, AH
    CALL PrintUnsigned
    LEA DX, CloseParen
    CALL PrintString
    CALL PrintNewLine
PreviewNextLonger:
    INC SI
    CMP SI, ROOM_COUNT
    JB PreviewLongerLoop
    CALL PrintNoneIfEmpty
    RET
PreviewClosure ENDP

PrintPreviewRoom PROC
    MOV AnyPrinted, 1
    LEA DX, IndentText
    CALL PrintString
    MOV AX, SI
    ADD AL, ROOM_START
    CALL PrintNodeName
    RET
PrintPreviewRoom ENDP

PrintNoneIfEmpty PROC
    CMP AnyPrinted, 0
    JNE PrintNoneDone
    LEA DX, NoneMsg
    CALL PrintString
PrintNoneDone:
    RET
PrintNoneIfEmpty ENDP

ReadConnection PROC
    LEA DX, ConnectionsHeading
    CALL PrintString
    LEA DX, EdgePrompt
    MOV BX, 1
    MOV CX, EDGE_COUNT
    CALL ReadRange
    RET
ReadConnection ENDP

; ---------------------------------------------------------------------------
; Member 3 - F5, F6 and the shared decimal input and output routines.
; ---------------------------------------------------------------------------

RecommendRooms PROC
    LEA DX, SizePrompt
    MOV BX, 1
    MOV CX, 65535
    CALL ReadRange
    MOV RequestedSeats, AX
    CALL ReadSlot
    LEA DX, GatePrompt
    CALL ReadGate
    CALL SearchRoutes

    XOR SI, SI
    XOR DI, DI
RoomFilter:
    MOV Candidates[SI], 0
    MOV AX, RoomSeats[DI]
    CMP AX, RequestedSeats
    JB RoomFilterNext
    MOV AL, RoomBusy[SI]
    TEST AL, ActiveSlotBit
    JNZ RoomFilterNext
    CMP Distance[SI+ROOM_START], UNREACHED
    JE RoomFilterNext
    MOV Candidates[SI], 1
RoomFilterNext:
    INC SI
    ADD DI, 2
    CMP SI, ROOM_COUNT
    JB RoomFilter

    MOV AnyPrinted, 0
RoomRankStart:
    MOV BestRoom, 0FFFFH
    MOV BestDistance, UNREACHED
    MOV BestSpare, 0FFFFH
    XOR SI, SI
    XOR DI, DI
RoomRankLoop:
    CMP Candidates[SI], 0
    JE RoomRankNext
    MOV DL, Distance[SI+ROOM_START]
    CMP DL, BestDistance
    JA RoomRankNext
    MOV AX, RoomSeats[DI]
    SUB AX, RequestedSeats
    CMP DL, BestDistance
    JB RoomRankUpdate
    CMP AX, BestSpare
    JAE RoomRankNext
RoomRankUpdate:
    MOV BestRoom, SI
    MOV BestDistance, DL
    MOV BestSpare, AX
RoomRankNext:
    INC SI
    ADD DI, 2
    CMP SI, ROOM_COUNT
    JB RoomRankLoop

    CMP BestRoom, 0FFFFH
    JE RoomRankDone
    CMP AnyPrinted, 0
    JNE RoomRankPrint
    MOV AnyPrinted, 1
    MOV AX, BestRoom
    ADD AL, ROOM_START
    MOV TargetNode, AL
    LEA DX, RankHeading
    CALL PrintString
RoomRankPrint:
    CALL PrintRankedRoom
    JMP RoomRankStart
RoomRankDone:
    CMP AnyPrinted, 0
    JE RoomNoMatch
    CALL PrintRouteSummary
    RET
RoomNoMatch:
    LEA DX, NoRoomsMsg
    CALL PrintString
RoomRankReturn:
    RET
RecommendRooms ENDP

PrintRankedRoom PROC
    MOV SI, BestRoom
    MOV Candidates[SI], 0
    LEA DX, IndentText
    CALL PrintString
    MOV AX, SI
    ADD AL, ROOM_START
    CALL PrintNodeName
    LEA DX, DotSpace
    CALL PrintString
    MOV BX, SI
    SHL BX, 1
    MOV AX, RoomSeats[BX]
    CALL PrintUnsigned
    LEA DX, SeatsText
    CALL PrintString
    MOV AX, BestSpare
    CALL PrintUnsigned
    LEA DX, SpareText
    CALL PrintString
    XOR AX, AX
    MOV AL, BestDistance
    CALL PrintUnsigned
    LEA DX, SegmentsText
    CALL PrintString
    CALL PrintNewLine
    RET
PrintRankedRoom ENDP

CheckRoomChange PROC
    CALL ShowRooms
    LEA DX, RoomFromPrompt
    CALL ReadRoom
    MOV SourceNode, AL
    LEA DX, RoomToPrompt
    CALL ReadRoom
    MOV TargetNode, AL
    CALL ReadSlot
    LEA DX, MinutesPrompt
    XOR BX, BX
    MOV CX, 65535
    CALL ReadRange
    MOV AvailableMinutes, AX

    MOV AL, TargetNode
    MOV StopNode, AL
    MOV AL, SourceNode
    CALL SearchRoutes
    XOR BX, BX
    MOV BL, TargetNode
    MOV AL, Distance[BX]
    CMP AL, UNREACHED
    JE RoomChangeUnreachable
    MOV DL, MINUTES_PER_SEGMENT
    MUL DL
    MOV RequiredMinutes, AX
    CALL PrintRouteSummary

    LEA DX, TravelMsg
    CALL PrintString
    MOV AX, RequiredMinutes
    CALL PrintUnsigned
    LEA DX, MinutesText
    CALL PrintString
    MOV AX, RequiredMinutes
    CMP AX, AvailableMinutes
    JBE RoomChangeEnough
    SUB AX, AvailableMinutes
    LEA DX, MoreMsg
    CALL PrintString
    CALL PrintUnsigned
    LEA DX, MinutesText
    CALL PrintString
    RET
RoomChangeEnough:
    LEA DX, EnoughMsg
    CALL PrintString
    RET
RoomChangeUnreachable:
    LEA DX, NoRouteMsg
    CALL PrintString
    RET
CheckRoomChange ENDP

; DX = prompt, BX = inclusive minimum, CX = inclusive maximum.
; Returns AX and preserves BX, CX, DX.
ReadRange PROC
ReadRangeRetry:
    CALL PrintString
    CALL ReadUnsigned
    JC ReadRangeInvalid
    CMP AX, BX
    JB ReadRangeInvalid
    CMP AX, CX
    JA ReadRangeInvalid
    RET
ReadRangeInvalid:
    PUSH DX
    LEA DX, BadNumber
    CALL PrintString
    MOV AX, BX
    CALL PrintUnsigned
    LEA DX, RangeTo
    CALL PrintString
    MOV AX, CX
    CALL PrintUnsigned
    LEA DX, Period
    CALL PrintString
    CALL PrintNewLine
    POP DX
    JMP ReadRangeRetry
ReadRange ENDP

; Read one line of decimal digits. CF indicates invalid input or overflow.
ReadUnsigned PROC
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    MOV InputBuffer[1], 0
    LEA DX, InputBuffer
    MOV AH, 0AH
    INT 21H
    CALL PrintNewLine

    XOR AX, AX
    XOR CX, CX
    MOV CL, InputBuffer[1]
    CMP CL, 1
    JB UnsignedInvalid
    CMP CL, 5
    JA UnsignedInvalid
    LEA SI, InputBuffer
    ADD SI, 2
    MOV BX, 10
UnsignedReadDigit:
    XOR DX, DX
    MOV DL, [SI]
    CMP DL, '0'
    JB UnsignedInvalid
    CMP DL, '9'
    JA UnsignedInvalid
    SUB DL, '0'
    MOV DI, DX
    MUL BX
    CMP DX, 0
    JNE UnsignedInvalid
    ADD AX, DI
    JC UnsignedInvalid
    INC SI
    LOOP UnsignedReadDigit
    CLC
    JMP UnsignedReadDone
UnsignedInvalid:
    STC
UnsignedReadDone:
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    RET
ReadUnsigned ENDP

; ---------------------------------------------------------------------------
; Native Emu8086 presentation. Mouse and video support are display routines.
; The same feature procedures continue to work through the DOS menus.
; ---------------------------------------------------------------------------

InitializeNativeDisplay PROC
    ; BIOS data area 0040:004A is the active screen width. A console-only
    ; host leaves this zero and runs the original DOS menus.
    MOV AX, 0040H
    MOV ES, AX
    MOV BX, 004AH
    MOV AX, ES:[BX]
    CMP AX, 0
    JE NativeInitDone
    MOV NativeMode, 1
    MOV AX, 0003H
    INT 10H
    XOR AX, AX
    INT 33H
    CMP AX, 0FFFFH
    JNE NativeInitDone
    MOV MousePresent, 1
NativeInitDone:
    RET
InitializeNativeDisplay ENDP

NativeClearScreen PROC
    ; Reset the entire text screen including wide emulator windows.
    MOV AX, 0003H
    INT 10H
    MOV AX, @DATA
    MOV ES, AX
    RET
NativeClearScreen ENDP

; BIOS positions characters using row and column, independent of row width.
NativePlotCell PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH BP
    MOV BL, AH
    XOR BH, BH
    LEA BP, NativeCell
    MOV CX, 1
    MOV AX, 1300H
    INT 10H
    POP BP
    POP DX
    POP CX
    POP BX
    POP AX
    RET
NativePlotCell ENDP

; SI points to a counted label, BL is colour, DH/DL is row/column.
NativeDrawString PROC
    PUSH CX
    PUSH SI
    XOR CX, CX
    MOV CL, [SI]
    INC SI
    CALL NativeWrite
    POP SI
    POP CX
    RET
NativeDrawString ENDP

NativeWrite PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH BP
    MOV BP, SI
    XOR BH, BH
    MOV AX, 1300H
    INT 10H
    POP BP
    POP DX
    POP CX
    POP BX
    POP AX
    RET
NativeWrite ENDP

NativeDrawFrame PROC
    CALL NativeClearScreen
    MOV AH, 01H
    MOV CX, 2000H
    INT 10H
    LEA SI, NativeBanner
    MOV DX, 0202H
    MOV BL, 1FH
    CALL NativeDrawString
    LEA SI, NativeCampus
    MOV DX, 022DH
    MOV BL, 0FH
    CALL NativeDrawString
    LEA SI, NativeLegendOpen
    MOV DX, 142DH
    MOV BL, 07H
    CALL NativeDrawString
    LEA SI, NativeLegendRoute
    MOV DX, 152DH
    CALL NativeDrawString
    LEA SI, NativeNote
    MOV DX, 1702H
    MOV BL, 07H
    CALL NativeDrawString
    RET
NativeDrawFrame ENDP

; Draw the frame only once while changing roles. BIOS function 13h uses
; ES:BP, CX characters, BL colour and DH/DL position on display page 0.
ReadNativeMenu PROC
    CALL NativeClearScreen
    MOV AH, 01H
    MOV CX, 2000H
    INT 10H
    MOV CX, 46
    LEA BP, PortalBrand
    MOV DX, 0111H
    MOV BX, 003FH
    MOV AX, 1300H
    INT 10H
    LEA BP, PortalTitle
    MOV DH, 3
    MOV BL, 0FH
    MOV AX, 1300H
    INT 10H
    LEA BP, PortalIntro
    MOV DH, 4
    MOV BL, 07H
    MOV AX, 1300H
    INT 10H
    LEA BP, PortalKeys
    CMP MousePresent, 0
    JE PortalHint
    LEA BP, PortalMouse
PortalHint:
    MOV DH, 21
    MOV AX, 1300H
    INT 10H
PortalPanel:
    XOR BX, BX
    MOV BL, ActiveRole
    SHL BX, 1
    MOV BP, PageOffsets[BX]
    MOV CX, 46
    MOV DX, 0611H
    MOV BX, 000BH
    MOV AX, 1300H
    INT 10H
    ADD BP, 46
    MOV DH, 8
    MOV BL, 1FH
    MOV AX, 1300H
    INT 10H
    ADD BP, 46
    MOV DH, 11
    MOV AX, 1300H
    INT 10H
    ADD BP, 46
    MOV DH, 14
    CMP ActiveRole, 0
    JE PortalThird
    MOV BL, 07H
PortalThird:
    MOV AX, 1300H
    INT 10H
    ADD BP, 46
    MOV DH, 17
    MOV BL, 07H
    MOV AX, 1300H
    INT 10H
    CMP MousePresent, 0
    JE NativeMenuPoll
    MOV AX, 1
    INT 33H
NativeMenuPoll:
    MOV AH, 01H
    INT 16H
    JZ NativeMenuCheckMouse
    XOR AH, AH
    INT 16H
    CMP AL, 27
    JNE PortalNumber
    MOV AL, '0'
PortalNumber:
    SUB AL, '0'
    CMP AL, 4
    JB NativeMenuPicked
NativeMenuCheckMouse:
    CMP MousePresent, 0
    JE NativeMenuPoll
    MOV AX, 3
    INT 33H
    TEST BL, 1
    JNZ NativeMouseDown
    MOV MouseLatch, 0
    JMP NativeMenuPoll
NativeMouseDown:
    CMP MouseLatch, 0
    JNE NativeMenuPoll
    MOV MouseLatch, 1
    ; DOS mouse coordinates use an 8 by 8 coordinate grid in text mode.
    CMP CX, 136
    JB NativeMenuPoll
    CMP CX, 504
    JAE NativeMenuPoll
    SHR DX, 1
    SHR DX, 1
    SHR DX, 1
    CMP DX, 19
    JAE NativeMenuPoll
    MOV SI, DX
    MOV AL, HitRow[SI]
    CMP AL, 4
    JAE NativeMenuPoll
NativeMenuPicked:
    CMP ActiveRole, 0
    JE PortalAccept
    CMP AL, 3
    JE NativeMenuPoll
PortalAccept:
    XOR AH, AH
    MOV MenuChoice, AX
    CMP MousePresent, 0
    JE PortalDispatch
    MOV AX, 2
    INT 33H
PortalDispatch:
    MOV AX, MenuChoice
    XOR BX, BX
    MOV BL, ActiveRole
    CMP BL, 0
    JNE PortalTask
    CMP AL, 0
    JE NativeMenuLeave
    MOV ActiveRole, AL
    JMP PortalPanel
PortalTask:
    CMP AL, 0
    JNE PortalSelected
    MOV ActiveRole, 0
    JMP PortalPanel
PortalSelected:
    ; Local choices 1 and 2 map to the original six feature IDs.
    ADD AL, RoleBase[BX]
    MOV MenuChoice, AX
NativeMenuLeave:
    MOV NativeRouteCount, 0
    MOV NativePreview, 0
    MOV NativeClosureView, 0
    CALL NativeClearScreen
    MOV AX, MenuChoice
    RET
ReadNativeMenu ENDP

PauseNativeResult PROC
    CMP NativeMode, 0
    JNE NativeResultVisible
    RET
NativeResultVisible:
    LEA DX, NativePauseMenu
    CMP NativeRouteCount, 0
    JNE NativePromptForMap
    CMP NativeClosureView, 0
    JE NativePauseText
NativePromptForMap:
    LEA DX, NativePauseMap
NativePauseText:
    CALL PrintString
    XOR AH, AH
    INT 16H
    CMP AL, 'm'
    JE NativeWantMap
    CMP AL, 'M'
    JE NativeWantMap
    CMP AL, ' '
    JNE NativeResultDone
NativeWantMap:
    CMP NativeRouteCount, 0
    JNE NativeResultMap
    CMP NativeClosureView, 0
    JE NativeResultDone
NativeResultMap:
    CALL NativeDrawFrame
    CALL NativeDrawMap
    LEA SI, NativeClosureHeading
    CMP NativeRouteCount, 0
    JE NativeResultHeading
    LEA SI, NativeRouteHeading
NativeResultHeading:
    MOV DX, 0402H
    MOV BL, 0FH
    CALL NativeDrawString
    CALL NativeDrawLocationList
    LEA SI, NativeMapContinue
    MOV DX, 1502H
    MOV BL, 07H
    CALL NativeDrawString
    XOR AH, AH
    INT 16H
NativeResultDone:
    RET
PauseNativeResult ENDP

NativeDrawLocationList PROC
    LEA SI, NativeShortNames
    MOV DX, 0602H
    MOV MenuIndex, 0
NativeListNext:
    XOR BX, BX
    MOV BL, MenuIndex
    CALL NativeNodeColour
    XOR CX, CX
    PUSH SI
NativeListFindEnd:
    INC CX
    INC SI
    CMP BYTE PTR [SI-1], '$'
    JNE NativeListFindEnd
    POP SI
    DEC CX
    CALL NativeWrite
    ADD SI, CX
    INC SI
    INC DH
    INC MenuIndex
    CMP MenuIndex, NODE_COUNT
    JB NativeListNext
    RET
NativeDrawLocationList ENDP

; BL = node index, returns BL = text colour. Preserve other registers.
NativeNodeColour PROC
    PUSH CX
    PUSH DI
    XOR CX, CX
    MOV CL, NativeRouteCount
    CMP CX, 0
    JE NativeNodePlain
    XOR DI, DI
NativeNodeCheckRoute:
    CMP BL, ReversePath[DI]
    JE NativeNodeHighlighted
    INC DI
    LOOP NativeNodeCheckRoute
NativeNodePlain:
    MOV BL, 0FH
    JMP NativeNodeColourDone
NativeNodeHighlighted:
    MOV BL, 1BH
NativeNodeColourDone:
    POP DI
    POP CX
    RET
NativeNodeColour ENDP

NativeDrawMap PROC
    LEA SI, NativeOverview
    MOV DX, 052DH
    MOV CX, 34
    MOV BL, 07H
NativeOverviewRow:
    CALL NativeWrite
    ADD SI, 34
    INC DH
    CMP DH, 19
    JB NativeOverviewRow

    XOR SI, SI
NativeCheckLink:
    MOV AX, SI
    INC AL
    CMP AL, NativePreview
    JE NativeMapClosed
    CALL IsOpenConnection
    CMP AL, 0
    JNE NativeNextLink
NativeMapClosed:
    MOV AL, EdgeFrom[SI]
    MOV NativeFrom, AL
    MOV AL, EdgeTo[SI]
    MOV NativeTo, AL
    MOV NativeCell, 0C78H
    CALL NativeDrawEdge
NativeNextLink:
    INC SI
    CMP SI, EDGE_COUNT
    JB NativeCheckLink

    XOR SI, SI
    MOV AL, NativeRouteCount
    CMP AL, 2
    JB NativeMapNodes
    DEC AL
NativeMapPath:
    PUSH AX
    MOV AL, ReversePath[SI]
    MOV NativeFrom, AL
    MOV AL, ReversePath[SI+1]
    MOV NativeTo, AL
    MOV NativeCell, 0B2AH
    CALL NativeDrawEdge
    POP AX
    INC SI
    DEC AL
    JNZ NativeMapPath
NativeMapNodes:
    MOV MenuIndex, 0
NativeMapNode:
    XOR BX, BX
    MOV BL, MenuIndex
    MOV DH, NativeRows[BX]
    MOV DL, NativeColumns[BX]
    MOV SI, BX
    SHL SI, 1
    ADD SI, BX
    LEA AX, NativeIds
    ADD SI, AX
    CALL NativeNodeColour
    MOV CX, 2
    CALL NativeWrite
    INC MenuIndex
    CMP MenuIndex, NODE_COUNT
    JB NativeMapNode
    RET
NativeDrawMap ENDP

; Always paint the same cells, regardless of direction of travel.
NativeDrawEdge PROC
    PUSH SI
    MOV AL, NativeFrom
    MOV BL, NODE_COUNT
    MUL BL
    XOR BX, BX
    MOV BL, NativeTo
    ADD BX, AX
    MOV AL, CampusMap[BX]
    XOR AH, AH
    DEC AX
    MOV BX, AX
    SHL BX, 1
    MOV SI, LinkOffsets[BX]
    MOV AX, NativeCell
PaintLink:
    MOV DX, [SI]
    CMP DX, 0
    JE PaintedLink
    CALL NativePlotCell
    ADD SI, 2
    JMP PaintLink
PaintedLink:
    POP SI
    RET
NativeDrawEdge ENDP

; Print any unsigned 16-bit AX, including zero. Preserve the input registers.
PrintUnsigned PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    XOR CX, CX
    MOV BX, 10
UnsignedSplit:
    XOR DX, DX
    DIV BX
    PUSH DX
    INC CX
    CMP AX, 0
    JNE UnsignedSplit
UnsignedWrite:
    POP DX
    ADD DL, '0'
    PUSH CX
    MOV AH, 02H
    INT 21H
    POP CX
    LOOP UnsignedWrite
    POP DX
    POP CX
    POP BX
    POP AX
    RET
PrintUnsigned ENDP

; ---------------------------------------------------------------------------
; Shared menu and display helpers.
; ---------------------------------------------------------------------------

; Returns the one-based slot in AX and updates ActiveSlotBit.
ReadSlot PROC
    LEA DX, SlotList
    CALL PrintString
    LEA DX, SlotPrompt
    MOV BX, 1
    MOV CX, SLOT_COUNT
    CALL ReadRange
    MOV BX, AX
    DEC BX
    MOV DL, SlotBits[BX]
    MOV ActiveSlotBit, DL
    RET
ReadSlot ENDP

ReadLocation PROC
    MOV BX, 1
    MOV CX, NODE_COUNT
    CALL ReadRange
    DEC AX
    RET
ReadLocation ENDP

ReadGate PROC
    PUSH DX
    LEA DX, GatesHeading
    CALL PrintString
    POP DX
    MOV BX, 1
    MOV CX, 2
    CALL ReadRange
    DEC AX
    RET
ReadGate ENDP

ReadRoom PROC
    MOV BX, ROOM_START+1
    MOV CX, NODE_COUNT
    CALL ReadRange
    DEC AX
    RET
ReadRoom ENDP

ShowLocations PROC
    LEA DX, PlacesHeading
    CALL PrintString
    RET
ShowLocations ENDP

ShowRooms PROC
    LEA DX, RoomsHeading
    CALL PrintString
    RET
ShowRooms ENDP

; AL = zero-based node index. Preserves AX, BX, CX, DX, SI and DI.
PrintNodeName PROC
    PUSH BX
    PUSH DX
    XOR BX, BX
    MOV BL, AL
    SHL BX, 1
    MOV DX, NodeNames[BX]
    CALL PrintString
    POP DX
    POP BX
    RET
PrintNodeName ENDP

PrintNewLine PROC
    PUSH DX
    LEA DX, NewLine
    CALL PrintString
    POP DX
    RET
PrintNewLine ENDP

PrintString PROC
    PUSH AX
    MOV AH, 09H
    INT 21H
    POP AX
    RET
PrintString ENDP

    END MAIN
