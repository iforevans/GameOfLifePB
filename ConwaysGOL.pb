; Conway's Game of Life
; https://en.wikipedia.org/wiki/Conway%27s_Game_of_Life

; =========================
; Constants
; =========================
#WINDOW_NUM          = 0
#WINX                = 800
#WINY                = 600
#LEFT_MOUSE_BUTTON   = 1
#CELL_SIZE           = 10
#GRID_SIZE_X         = #WINX / #CELL_SIZE
#GRID_SIZE_Y         = #WINY / #CELL_SIZE
#GRID_DIMENSIONS     = 2
#CELL_BORDER_SIZE    = 2
#LIVE                = 1
#DEAD                = 0
#DELAY               = 200

; Gadget IDs
#GADGET_GRID_CANVAS  = 100   ; Canvas used to display the grid

Global GridCanvasID.i

; =========================
; Draw our current state (Canvas + 2D drawing)
; =========================
Procedure RenderGrid(Array grid.b(#GRID_DIMENSIONS))
  StartDrawing(CanvasOutput(#GADGET_GRID_CANVAS))
    ; Clear background
    Box(0, 0, #WINX, #WINY, #Black)
    
    For x = 0 To #GRID_SIZE_X - 1
      For y = 0 To #GRID_SIZE_Y - 1
        If grid(x, y)
          ; Live cell
          Box(x * #CELL_SIZE, y * #CELL_SIZE, #CELL_SIZE, #CELL_SIZE, #White)
        Else
          ; Dead cell
          Box(x * #CELL_SIZE, y * #CELL_SIZE, #CELL_SIZE, #CELL_SIZE, #Gray)
        EndIf
      Next
    Next
  StopDrawing()
EndProcedure

; =========================
; Create a glider
; =========================
Procedure PopulateGliderGrid(Array grid.b(#GRID_DIMENSIONS))
  grid(40, 30) = #LIVE
  grid(40, 29) = #LIVE
  grid(41, 30) = #LIVE
  grid(41, 28) = #LIVE
  grid(42, 30) = #LIVE
EndProcedure

; =========================
; Populate the grid with random live cells
; =========================
Procedure PopulateRandomGrid(Array grid.b(#GRID_DIMENSIONS))
  For x = 0 To #GRID_SIZE_X - 1
    For y = 0 To #GRID_SIZE_Y - 1
      grid(x, y) = Random(#LIVE, #DEAD)
    Next
  Next  
EndProcedure

; =========================
; Setup display: Window + CanvasGadget
; =========================
Procedure InitDisplay(Array grid.b(#GRID_DIMENSIONS))
  If OpenWindow(#WINDOW_NUM, #PB_Ignore, #PB_Ignore, #WINX, #WINY, "Game of Life", #PB_Window_SystemMenu)
    GridCanvasID = CanvasGadget(#GADGET_GRID_CANVAS, 0, 0, #WINX, #WINY, #PB_Canvas_Keyboard)
    
    If GridCanvasID
      RenderGrid(grid())
      ProcedureReturn #True
    EndIf
  EndIf
  
  ; Something went wrong if we get here
  ProcedureReturn #False
EndProcedure

; =========================
; Evolve grid according to Conway's rules
; =========================
Procedure EvolveGrid(Array grid.b(#GRID_DIMENSIONS))
  Dim newGrid.b(#GRID_SIZE_X-1, #GRID_SIZE_Y-1)
  
  For x = 0 To #GRID_SIZE_X - 1
    For y = 0 To #GRID_SIZE_Y - 1
      ; Calculate neighbor indices using modulo for wrap-around
      left  = (x - 1) % #GRID_SIZE_X
      right = (x + 1) % #GRID_SIZE_X
      above = (y - 1) % #GRID_SIZE_Y
      below = (y + 1) % #GRID_SIZE_Y
      
      ; Correct indices if they go negative (PureBasic doesn't handle negative modulo well)
      If left < 0  : left + #GRID_SIZE_X  : EndIf
      If above < 0 : above + #GRID_SIZE_Y : EndIf
      
      ; Count the number of living neighbors
      numNeighbors = grid(left, above) + grid(x, above) + grid(right, above) + grid(left, y) + 
                     grid(right, y) + grid(left, below) + grid(x, below) + grid(right, below)
      
      ; Set next gen cell based on Conway's Game of Life rules
      currentState = grid(x, y)
      If currentState = #LIVE And (numNeighbors = 2 Or numNeighbors = 3)
        newGrid(x, y) = #LIVE
      ElseIf currentState = #DEAD And numNeighbors = 3
        newGrid(x, y) = #LIVE
      Else
        newGrid(x, y) = #DEAD
      EndIf
    Next
  Next
  
  CopyArray(newGrid(), grid())
EndProcedure

; =========================
; Update display
; =========================
Procedure UpdateDisplay(Array grid.b(#GRID_DIMENSIONS))
  RenderGrid(grid())
EndProcedure

; =========================
; Load Grid (TODO)
; =========================
Procedure LoadGrid(Array grid.b(#GRID_DIMENSIONS))
  standardFile.s = "../"
  pattern.s      = "JSON (*.json)|All files (*.*)|*.*"
  filename.s     = OpenFileRequester("Please choose file to load", "", pattern$, 0)
  
  If filename
    ; TODO: Finish this code
  EndIf
EndProcedure

; =========================
; Save Grid as JSON
; =========================
Procedure SaveGrid(Array grid.b(#GRID_DIMENSIONS))
  standardFile.s = "../"
  pattern.s      = "JSON (*.json)|All files (*.*)|*.*"
  filename.s     = SaveFileRequester("Please choose file to save", "", pattern$, 0)
  
  If filename
    jsonObj = CreateJSON(#PB_Any)
  
    If jsonObj
      InsertJSONArray(JSONValue(jsonObj), grid())
      
      saveData = CreateFile(#PB_Any, filename)
      If saveData
        WriteStringN(saveData, ComposeJSON(jsonObj, #PB_JSON_PrettyPrint))
        CloseFile(saveData)
      Else
        MessageRequester("I/O", "Error: can't open/write the file", 0)
      EndIf
    EndIf
  EndIf
EndProcedure

; =========================
; User Draw Mode – click cells on the canvas to toggle
; =========================
Procedure UserDrawGrid(Array grid.b(#GRID_DIMENSIONS))
  Repeat
    ExamineKeyboard()
    If KeyboardReleased(#PB_Key_Escape)
      Break
    EndIf  
    
    Event = WaitWindowEvent(1)
    
    Select Event
      Case #PB_Event_Gadget
        If EventGadget() = #GADGET_GRID_CANVAS And EventType() = #PB_EventType_LeftButtonDown
          mouseX = GetGadgetAttribute(#GADGET_GRID_CANVAS, #PB_Canvas_MouseX)
          mouseY = GetGadgetAttribute(#GADGET_GRID_CANVAS, #PB_Canvas_MouseY)
          
          ; Inside canvas?
          If mouseX >= 0 And mouseX < #WINX And mouseY >= 0 And mouseY < #WINY
            cellX = mouseX / #CELL_SIZE
            cellY = mouseY / #CELL_SIZE
            
            If cellX >= 0 And cellX < #GRID_SIZE_X And cellY >= 0 And cellY < #GRID_SIZE_Y
              If grid(cellX, cellY)
                grid(cellX, cellY) = #False
              Else
                grid(cellX, cellY) = #True
              EndIf
            EndIf
          EndIf
          
          UpdateDisplay(grid())
        EndIf
        
      Case #PB_Event_CloseWindow
        Break
    EndSelect
    
    ; Keep refreshing in case you want nicer animation while drawing
    UpdateDisplay(grid())
  ForEver
EndProcedure

; =========================
; Show Help
; =========================
Procedure ShowHelp()
  helpStr.s = "'P' - Populate Random Starting Grid" + #CRLF$
  helpStr + "'R' - Run the Simulation" + #CRLF$
  helpStr + "'D' - Drawing Mode" + #CRLF$
  helpStr + "'S' - Save Grid" + #CRLF$
  helpStr + "'L' - Load Grid" + #CRLF$
  helpStr + "'Esc' - Exit any of the above modes" + #CRLF$
  helpStr + "'Esc' - Will also exit the program when not in any of the above Modes"
  
  #HWIN_WIDTH          = 450
  #HWIN_HEIGHT         = 160
  #HWIN_TITLE          = "Help"
  #HWIN_TXT_GADGET_NUM = 0
  #HWIN_BTN_GADGET_NUM = 1
  
  windowNum = OpenWindow(#PB_Any, 0, 0, #HWIN_WIDTH, #HWIN_HEIGHT, #HWIN_TITLE, #PB_Window_SystemMenu | #PB_Window_ScreenCentered)
  
  TextGadget(#HWIN_TXT_GADGET_NUM, 10, 10, #HWIN_WIDTH - 10, #HWIN_HEIGHT - 40, "")
  SetGadgetText(#HWIN_TXT_GADGET_NUM, helpStr)
  
  ButtonGadget(#HWIN_BTN_GADGET_NUM, #HWIN_WIDTH / 2 - 40, #HWIN_HEIGHT - 30, 80, 25, "OK", #PB_Button_Default)
  
  Repeat
    event = WaitWindowEvent(1)
    If event = #PB_Event_Gadget And EventGadget() = #HWIN_BTN_GADGET_NUM
      Break
    EndIf
  Until event = #PB_Event_CloseWindow
  
  CloseWindow(windowNum)
EndProcedure

; =========================
; Run simulation (auto-evolve)
; =========================
Procedure Run(Array grid.b(#GRID_DIMENSIONS))
  Repeat    
    ; Process window events
    Repeat
      event = WaitWindowEvent(1)
      If event = #PB_Event_CloseWindow
        ProcedureReturn
      EndIf
    Until event = 0
    
    EvolveGrid(grid())    
    UpdateDisplay(grid())
    Delay(#DELAY)
   
    ExamineKeyboard()
  Until KeyboardReleased(#PB_Key_Escape)
EndProcedure

; =========================
; Main
; =========================
Procedure Main()
  Dim grid.b(#GRID_SIZE_X - 1, #GRID_SIZE_Y - 1)
  
  ShowHelp()
  
  If InitDisplay(grid())
    If InitKeyboard() And InitMouse()
      Repeat                                
        ExamineKeyboard()
        If KeyboardReleased(#PB_Key_P)
          PopulateRandomGrid(grid())
          UpdateDisplay(grid())
          
        ElseIf KeyboardReleased(#PB_Key_R)
          Run(grid())
          
        ElseIf KeyboardReleased(#PB_Key_D)
          UserDrawGrid(grid())
          
        ElseIf KeyboardReleased(#PB_Key_S)
          SaveGrid(grid())
          
        ElseIf KeyboardReleased(#PB_Key_L)
          LoadGrid(grid())
          
        ElseIf KeyboardReleased(#PB_Key_Escape)
          Break
        EndIf  
        
        UpdateDisplay(grid())
        
        Repeat
          event = WaitWindowEvent(1)
          If event = #PB_Event_CloseWindow
            Break 2
          EndIf
        Until event = 0
      ForEver
    Else
      MessageRequester("Error", "Failed to Initialise Keyboard or Mouse Input", 0)
    EndIf
  Else
    MessageRequester("Error", "Failed to Initialize Display", 0)
  EndIf
EndProcedure

Main()
End

; IDE Options = PureBasic 6.21 - C Backend (MacOS X - arm64)
; CursorPosition = 318
; FirstLine = 286
; Folding = ---
; EnableXP
; DPIAware
; Executable = Users/iforevans/Desktop/GameOfLife.app