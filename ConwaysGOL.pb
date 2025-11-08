; Conway's Game of Life — CanvasGadget + 2D Drawing (Retina-safe, no sprites)

#WINDOW_NUM        = 0
#WINX              = 800
#WINY              = 600
#CELL_SIZE         = 10
#GRID_SIZE_X       = #WINX / #CELL_SIZE   ; 80
#GRID_SIZE_Y       = #WINY / #CELL_SIZE   ; 60
#GRID_DIMENSIONS   = 2
#DELAY             = 200
#LIVE              = 1
#DEAD              = 0

; Gadget / Menu IDs
#GADGET_GRID_CANVAS  = 100
#MENU_POPULATE       = 2001
#MENU_RUN            = 2002
#MENU_DRAW           = 2003
#MENU_SAVE           = 2004
#MENU_LOAD           = 2005
#MENU_QUIT           = 2006

Global GridCanvasID.i
Global Running.i = #False         ; simulation running state

; drawing / scaling globals
Global gCellSize.f
Global gScaleX.f = 1.0
Global gScaleY.f = 1.0
Global gBoardW.f, gBoardH.f
Global gOffsetX.f, gOffsetY.f

; ---------- Rendering ----------
Procedure RenderGrid(Array grid.b(#GRID_DIMENSIONS))
  Protected wPoints.i = GadgetWidth(#GADGET_GRID_CANVAS)
  Protected hPoints.i = GadgetHeight(#GADGET_GRID_CANVAS)
  If wPoints <= 0 Or hPoints <= 0
    ProcedureReturn
  EndIf
  
  StartDrawing(CanvasOutput(#GADGET_GRID_CANVAS))
    ; Real pixel size of the drawing surface (Retina aware)
    Protected wPix.i = OutputWidth()
    Protected hPix.i = OutputHeight()
    
    ; logical-to-pixel scale (for mouse mapping later)
    gScaleX = wPix / wPoints
    gScaleY = hPix / hPoints
    
    ; Compute a square cell size that fits the pixel area
    Protected cw.f = wPix / #GRID_SIZE_X
    Protected ch.f = hPix / #GRID_SIZE_Y
    If cw < ch
      gCellSize = cw
    Else
      gCellSize = ch
    EndIf
    If gCellSize <= 0
      StopDrawing()
      ProcedureReturn
    EndIf
    
    ; Board size in pixels & centering offsets (all in pixel coords)
    gBoardW = gCellSize * #GRID_SIZE_X
    gBoardH = gCellSize * #GRID_SIZE_Y
    gOffsetX = (wPix - gBoardW) / 2
    gOffsetY = (hPix - gBoardH) / 2
    
    ; Clear whole pixel surface
    Box(0, 0, wPix, hPix, #White)
    
    ; Draw cells in pixel space
    For x = 0 To #GRID_SIZE_X - 1
      For y = 0 To #GRID_SIZE_Y - 1
        Protected px.f = gOffsetX + x * gCellSize
        Protected py.f = gOffsetY + y * gCellSize
        
        If grid(x, y)
          Box(px, py, gCellSize, gCellSize, $FFFFFF) ; live cell
        Else
          Box(px, py, gCellSize, gCellSize, $404040) ; dead cell
        EndIf
      Next
    Next
  StopDrawing()
EndProcedure

; ---------- Logic ----------
Procedure PopulateRandomGrid(Array grid.b(#GRID_DIMENSIONS))
  For x = 0 To #GRID_SIZE_X - 1
    For y = 0 To #GRID_SIZE_Y - 1
      grid(x, y) = Random(#LIVE, #DEAD)
    Next
  Next  
EndProcedure

Procedure PopulateGliderGrid(Array grid.b(#GRID_DIMENSIONS))
  grid(40, 30) = #LIVE
  grid(40, 29) = #LIVE
  grid(41, 30) = #LIVE
  grid(41, 28) = #LIVE
  grid(42, 30) = #LIVE
EndProcedure

Procedure EvolveGrid(Array grid.b(#GRID_DIMENSIONS))
  Dim newGrid.b(#GRID_SIZE_X-1, #GRID_SIZE_Y-1)
  For x = 0 To #GRID_SIZE_X - 1
    For y = 0 To #GRID_SIZE_Y - 1
      left  = (x - 1) % #GRID_SIZE_X
      right = (x + 1) % #GRID_SIZE_X
      above = (y - 1) % #GRID_SIZE_Y
      below = (y + 1) % #GRID_SIZE_Y
      If left < 0  : left + #GRID_SIZE_X  : EndIf
      If above < 0 : above + #GRID_SIZE_Y : EndIf
      
      numNeighbors = grid(left, above) + grid(x, above) + grid(right, above) + grid(left, y) + 
                     grid(right, y) + grid(left, below) + grid(x, below) + grid(right, below)
      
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

; ---------- I/O ----------
Procedure SaveGrid(Array grid.b(#GRID_DIMENSIONS))
  pattern.s  = "JSON (*.json)|*.json|All files (*.*)|*.*"
  filename.s = SaveFileRequester("Save grid as…", "grid.json", pattern.s, 0)
  If filename
    jsonObj = CreateJSON(#PB_Any)
    If jsonObj
      InsertJSONArray(JSONValue(jsonObj), grid())
      fh = CreateFile(#PB_Any, filename)
      If fh
        WriteStringN(fh, ComposeJSON(jsonObj, #PB_JSON_PrettyPrint))
        CloseFile(fh)
      Else
        MessageRequester("I/O", "Error: can't open/write the file")
      EndIf
      FreeJSON(jsonObj)
    EndIf
  EndIf
EndProcedure

Procedure LoadGrid(Array grid.b(#GRID_DIMENSIONS))
  pattern.s  = "JSON (*.json)|*.json|All files (*.*)|*.*"
  filename.s = OpenFileRequester("Load grid…", "", pattern.s, 0)
  
  If filename
    jsonObj = LoadJSON(#PB_Any, filename)
    
    If jsonObj
      value = JSONValue(jsonObj)
      If JSONType(value) = #PB_JSON_Array
        ExtractJSONArray(value, grid())
      Else
        MessageRequester("I/O", "JSON file does not contain an array.", 0)
      EndIf
      FreeJSON(jsonObj)
    Else
      MessageRequester("I/O", "Couldn't parse JSON.", 0)
    EndIf
  EndIf
EndProcedure

; ---------- UI ----------
Procedure ShowHelp()
  helpStr.s = "'P' - Populate Random Starting Grid" + #CRLF$ +
              "'R' - Run / Stop the Simulation"      + #CRLF$ +
              "'D' - Drawing Mode (click cells)"     + #CRLF$ +
              "'S' - Save Grid"                      + #CRLF$ +
              "'L' - Load Grid"                      + #CRLF$ +
              "'Esc' - Quit"
  MessageRequester("Help", helpStr)
EndProcedure

; Map mouse position (in gadget coords) to cell indices using same math as RenderGrid
Procedure ToggleCellAtMouse(Array grid.b(#GRID_DIMENSIONS), mx.i, my.i)
  If gCellSize <= 0
    ProcedureReturn
  EndIf
  
  ; convert gadget coords (points) -> pixel coords using stored scale
  Protected mxPix.f = mx * gScaleX
  Protected myPix.f = my * gScaleY
  
  Protected fx.f = mxPix - gOffsetX
  Protected fy.f = myPix - gOffsetY
  
  If fx < 0 Or fy < 0 Or fx >= gBoardW Or fy >= gBoardH
    ProcedureReturn   ; clicked outside the board
  EndIf
  
  cellX = Int(fx / gCellSize)
  cellY = Int(fy / gCellSize)
  
  If cellX >= 0 And cellX < #GRID_SIZE_X And cellY >= 0 And cellY < #GRID_SIZE_Y
    grid(cellX, cellY) ! 1
  EndIf
EndProcedure

; Drawing mode using canvas events only
Procedure UserDrawGrid(Array grid.b(#GRID_DIMENSIONS))
  Protected done.i = #False
  
  While Not done
    Select WaitWindowEvent(10)
      Case #PB_Event_CloseWindow
        End
        
      Case #PB_Event_Menu
        Select EventMenu()
          Case #MENU_QUIT : End
        EndSelect
        
      Case #PB_Event_Gadget
        If EventGadget() = #GADGET_GRID_CANVAS
          Select EventType()
            Case #PB_EventType_LeftButtonDown, #PB_EventType_LeftButtonUp, #PB_EventType_MouseMove
              If GetGadgetAttribute(#GADGET_GRID_CANVAS, #PB_Canvas_Buttons) & #PB_Canvas_LeftButton
                mx = GetGadgetAttribute(#GADGET_GRID_CANVAS, #PB_Canvas_MouseX)
                my = GetGadgetAttribute(#GADGET_GRID_CANVAS, #PB_Canvas_MouseY)
                ToggleCellAtMouse(grid(), mx, my)
                RenderGrid(grid())
              EndIf
            Case #PB_EventType_KeyDown
              key = GetGadgetAttribute(#GADGET_GRID_CANVAS, #PB_Canvas_Key)
              If key = #PB_Shortcut_Escape
                done = #True
              EndIf
          EndSelect
        EndIf
    EndSelect
  Wend
EndProcedure

Procedure InitUI()
  CreateMenu(0, WindowID(#WINDOW_NUM))
  MenuTitle("Game")
  MenuItem(#MENU_POPULATE, "Populate Random (P)")
  MenuItem(#MENU_RUN,      "Run/Stop (R)")
  MenuItem(#MENU_DRAW,     "Draw Mode (D)")
  MenuItem(#MENU_SAVE,     "Save (S)")
  MenuItem(#MENU_LOAD,     "Load (L)")
  MenuBar()
  MenuItem(#MENU_QUIT,     "Quit (Esc)")
  
  AddKeyboardShortcut(#WINDOW_NUM, #PB_Shortcut_P,      #MENU_POPULATE)
  AddKeyboardShortcut(#WINDOW_NUM, #PB_Shortcut_R,      #MENU_RUN)
  AddKeyboardShortcut(#WINDOW_NUM, #PB_Shortcut_D,      #MENU_DRAW)
  AddKeyboardShortcut(#WINDOW_NUM, #PB_Shortcut_S,      #MENU_SAVE)
  AddKeyboardShortcut(#WINDOW_NUM, #PB_Shortcut_L,      #MENU_LOAD)
  AddKeyboardShortcut(#WINDOW_NUM, #PB_Shortcut_Escape, #MENU_QUIT)
EndProcedure

; ---------- App ----------
Procedure Main()
  Dim grid.b(#GRID_SIZE_X - 1, #GRID_SIZE_Y - 1)
  
  If OpenWindow(#WINDOW_NUM, #PB_Ignore, #PB_Ignore, #WINX, #WINY, "Game of Life (Canvas)", #PB_Window_SystemMenu | #PB_Window_SizeGadget)
    
    ; Create canvas sized to the client area
    GridCanvasID = CanvasGadget(#GADGET_GRID_CANVAS, 0, 0, WindowWidth(#WINDOW_NUM), WindowHeight(#WINDOW_NUM), #PB_Canvas_Keyboard)
    If Not GridCanvasID
      MessageRequester("Error", "Couldn't create canvas gadget.")
      End
    EndIf
    
    InitUI()
    ShowHelp()
    RenderGrid(grid())
    
    Protected quit.i = #False
    Protected lastTick.q = ElapsedMilliseconds()
    
    While Not quit
      Select WaitWindowEvent(10)
        Case #PB_Event_CloseWindow
          quit = #True
          
        Case #PB_Event_SizeWindow
          ; Stretch canvas to always fill the window
          ResizeGadget(#GADGET_GRID_CANVAS, 0, 0, WindowWidth(#WINDOW_NUM), WindowHeight(#WINDOW_NUM))
          RenderGrid(grid())
          
        Case #PB_Event_Menu
          Select EventMenu()
            Case #MENU_POPULATE
              PopulateRandomGrid(grid())
              RenderGrid(grid())
            Case #MENU_RUN
              Running ! 1   ; toggle
            Case #MENU_DRAW
              UserDrawGrid(grid())
              RenderGrid(grid())
            Case #MENU_SAVE
              SaveGrid(grid())
            Case #MENU_LOAD
              LoadGrid(grid())
              RenderGrid(grid())
            Case #MENU_QUIT
              quit = #True
          EndSelect
          
        Case #PB_Event_Gadget
          If EventGadget() = #GADGET_GRID_CANVAS
            Select EventType()
              Case #PB_EventType_LeftButtonDown
                mx = GetGadgetAttribute(#GADGET_GRID_CANVAS, #PB_Canvas_MouseX)
                my = GetGadgetAttribute(#GADGET_GRID_CANVAS, #PB_Canvas_MouseY)
                ToggleCellAtMouse(grid(), mx, my)
                RenderGrid(grid())
                
              Case #PB_EventType_KeyDown
                key = GetGadgetAttribute(#GADGET_GRID_CANVAS, #PB_Canvas_Key)
                Select key
                  Case #PB_Shortcut_P
                    PopulateRandomGrid(grid())
                    RenderGrid(grid())
                  Case #PB_Shortcut_R
                    Running ! 1
                  Case #PB_Shortcut_D
                    UserDrawGrid(grid())
                    RenderGrid(grid())
                  Case #PB_Shortcut_S
                    SaveGrid(grid())
                  Case #PB_Shortcut_L
                    LoadGrid(grid())
                    RenderGrid(grid())
                  Case #PB_Shortcut_Escape
                    quit = #True
                EndSelect
            EndSelect
          EndIf
      EndSelect
      
      ; Simulation step (independent of events)
      now.q = ElapsedMilliseconds()
      If Running And (now - lastTick >= #DELAY)
        EvolveGrid(grid())
        RenderGrid(grid())
        lastTick = now
      EndIf
    Wend
  Else
    MessageRequester("Error", "Couldn't open window.")
  EndIf
EndProcedure

Main()
End

; IDE Options = PureBasic 6.21 - C Backend (MacOS X - arm64)
; CursorPosition = 358
; FirstLine = 326
; Folding = --
; EnableXP
; DPIAware