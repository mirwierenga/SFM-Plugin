VERSION 5.00
Begin VB.Form Form1 
   ClientHeight    =   2730
   ClientLeft      =   315
   ClientTop       =   660
   ClientWidth     =   6390
   LinkTopic       =   "Form1"
   ScaleHeight     =   2730
   ScaleMode       =   0  'User
   ScaleWidth      =   6124.933
   Begin VB.ListBox List1 
      Appearance      =   0  'Flat
      BeginProperty Font 
         Name            =   "Courier New"
         Size            =   9.75
         Charset         =   0
         Weight          =   400
         Underline       =   0   'False
         Italic          =   0   'False
         Strikethrough   =   0   'False
      EndProperty
      Height          =   990
      Left            =   2280
      TabIndex        =   4
      Top             =   120
      Width           =   3615
   End
   Begin VB.FileListBox ShedSelect 
      Appearance      =   0  'Flat
      Height          =   1005
      Left            =   240
      Pattern         =   "*.shp"
      TabIndex        =   3
      Top             =   120
      Width           =   1815
   End
   Begin VB.ListBox List66 
      Appearance      =   0  'Flat
      Enabled         =   0   'False
      Height          =   810
      Left            =   2280
      Sorted          =   -1  'True
      TabIndex        =   2
      Top             =   1320
      Width           =   3615
   End
   Begin VB.CommandButton ExitApp 
      BackColor       =   &H00C0FFC0&
      Caption         =   "Close"
      Height          =   735
      Left            =   1200
      Style           =   1  'Graphical
      TabIndex        =   1
      Top             =   1320
      Width           =   855
   End
   Begin VB.CommandButton RunALL 
      BackColor       =   &H00C0FFC0&
      Caption         =   "Run"
      Height          =   735
      Left            =   240
      MaskColor       =   &H00E0E0E0&
      Style           =   1  'Graphical
      TabIndex        =   0
      Top             =   1320
      Width           =   855
   End
End
Attribute VB_Name = "Form1"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = False
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = False

Option Explicit

Public Sub Form_Load()

  Randomize Timer:   StartTime = Timer:   LastTime = Timer

' v201  GRNL testing ... variable results with differing buffers
' v202  MGLY testing
' v203  Buffers / center
' v204  Added tnode tx ty to the 2pt shape file
' v205  xxyy
' v206  Fix for new NODE bins
' v207  tba ... very ugly code .. needs a v208 deep clean



'  Dim sCommandLine() As String
'  sCommandLine = Split(Command$)
'  ii = sCommandLine(0)
  
  ii = "WOLF"
  ii = "SKON"
  ii = "MUSK"
  ii = "CARP"
  
  fileBase = ii

  'Albers Center
  startX = -126#:   startY = 54#
  Call Albers(startX, startY)
  
  version = "v208"
    
  workspace = "C:\Albers10k2m\SFM_" + fileBase

  workspaceBASE = workspace + "\0_Base\"
  workspaceMAIN = workspace + "\1_Main\"
  workspaceROOT = "C:\Albers10k2m\"
  workspaceSHED = "C:\Albers10k2m\FWA_Watersheds\"
    
  hectares = 400
  r3# = 3# ^ 0.5
  radiusO = ((hectares * 2#) / (3# * (r3#))) ^ 0.5 '62.0403239401
  radiusI = radiusO / 2# * r3#
  yheight = radiusO / 2#
  yheight2 = (radiusO + yheight)
  xWidth2 = radiusO * r3# '107.456993182285
  
   Open "C:\Albers10k2m\required\hexcalcs6.csv" For Input As #222
   For i = 1 To 6
      Input #222, hexPTS(i).HexID, hexPTS(i).RuleX, hexPTS(i).RuleY, hexPTS(i).ptX, hexPTS(i).ptY
      hexPTS(i).offX = hexPTS(i).ptX / 12 * radiusI
      hexPTS(i).offY = hexPTS(i).ptY / 8 * radiusO
   Next
   Close #222
  
   masterLEN = Len(masterHEX)
   masterCEN = Len(masterCOR)

   logFILE = workspaceBASE + "_" + fileBase + "_Log.csv"
    
    Open logFILE For Append As #177
    Print #177, ""
    Close #177
    
   Call UpdateLog("Boundary for: " + ii)

 '  lengthXYZ = Len(NodesXYZ)
 '  totalcells = FileLen(workspaceBASE + "00_" + fileBase + "_NodesXYZ.bin") / lengthXYZ
 '  Call UpdateLog("... totalCELLs = " + Format(totalcells, "0"))
  
  
   Close #1:   lengthXYZ = Len(NodesXYZ):  Open workspaceBASE + "00_" + fileBase + "_NodesXYZ.bin" For Random As #1 Len = lengthXYZ
   Close #2:   lengthFT = Len(NodesFT):    Open workspaceBASE + "00_" + fileBase + "_NodesFT.bin" For Random As #2 Len = lengthFT
   Close #3:   lengthADJ = Len(NodesADJ):  Open workspaceBASE + "00_" + fileBase + "_NodesADJ.bin" For Random As #3 Len = lengthADJ
   Close #4:   lengthAAT = Len(NodesAAT):  Open workspaceBASE + "00_" + fileBase + "_NodesAAT.bin" For Random As #4 Len = lengthAAT

   totalcells = FileLen(workspaceBASE + "00_" + fileBase + "_NodesXYZ.bin") / lengthXYZ
   Call UpdateLog("... totalCELLs = " + Format(totalcells, "0"))


  Call z_Load_Boundaries
  
  Call z_ProcessPath
  
  Call z_FillInside      ' corridor =1 assist >0 ring > 0
  
  Call MakeDOM           ' Creates full DomList pts
                         ' Get #1, nodeSET(i), NodesXYZ  / Get #2, nodeSET(i), NodesFT / Get #4, nodeSET(i), NodesAAT
                         
  '' Call Create2ptShape(1) ' creates 2ptx shape of the orignal DOM list

  Call FindConflicts  ' write to _Circ_conf
  
  Call ProcessConf  ' iterate through conflicts > write to DOMlist2

  Call ProcessFinish

  Call Create2ptShape(2)
       
   Close #333
   
   f3 = workspaceBASE + "03_" + fileBase + "_masterCOR.bin": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f3) Then fso.deleteFile (f3)
   f3 = workspaceBASE + "03_" + fileBase + "_masterCOR2.bin": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f3) Then fso.deleteFile (f3)
   f3 = workspaceBASE + "03_" + fileBase + "_boundary.csv": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f3) Then fso.deleteFile (f3)
   f3 = workspaceBASE + "03_" + fileBase + "_cell_list.csv": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f3) Then fso.deleteFile (f3)

   f6 = workspaceBASE + "05_" + fileBase + "_FLO4.bin": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f6) Then fso.deleteFile (f6)
   f6 = workspaceBASE + "05_" + fileBase + "_FLOring.bin": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f6) Then fso.deleteFile (f6)
   f6 = workspaceBASE + "05_" + fileBase + "_Circ_Rings.csv": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f6) Then fso.deleteFile (f6)
   f6 = workspaceBASE + "05_" + fileBase + "_DOMlist2.csv": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f6) Then fso.deleteFile (f6)
   f6 = workspaceBASE + "05_" + fileBase + "_DOMlist.csv": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f6) Then fso.deleteFile (f6)
   f6 = workspaceBASE + "05_" + fileBase + "_Circ_FT.csv": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f6) Then fso.deleteFile (f6)

   f6 = workspaceBASE + "05_" + fileBase + "_Circ_ALL.csv": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f6) Then fso.deleteFile (f6)
   f6 = workspaceBASE + "05_" + fileBase + "_Circ_FTable.csv": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f6) Then fso.deleteFile (f6)
   f6 = workspaceBASE + "05_" + fileBase + "_Circ_XY.csv": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f6) Then fso.deleteFile (f6)
   f6 = workspaceBASE + "05_" + fileBase + "_Circ_conf.csv": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f6) Then fso.deleteFile (f6)
   f6 = workspaceBASE + "05_" + fileBase + "_targetList.csv": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f6) Then fso.deleteFile (f6)
   f6 = workspaceBASE + "03_" + fileBase + "_COR2ALL.csv.csv": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f6) Then fso.deleteFile (f6)
  
   Call ExitApp_Click

End Sub



Public Sub ProcessFinish()

Close #111
Close #333


 Open workspaceBASE + "05_" + fileBase + "_Circ_fTABLE.csv" For Output As #111
Print #111, "NodeID, x, y, dom"

  Open workspaceBASE + "05_" + fileBase + "_Circ_FT.csv" For Output As #333
Print #333, "NodeID, tNODE"

  Open workspaceBASE + "05_" + fileBase + "_Circ_XY.csv" For Output As #99
Print #99, "NodeID, tNODE"


'' need to be dynamic size
For i = 1 To 12000000


    If DOMxy(i).NodeID_From <> 0 Then
    
    
 
'MsgBox DOMxy(i).NodeID_From
'MsgBox DOMxy(DOMxy(i).NodeID_to).NodeID_From

'MsgBox DOMxy(i).NodeID_to
'MsgBox DOMxy(DOMxy(i).NodeID_to).NodeID_From

   
  
    If (DOMxy(i).NodeID_From = DOMxy(DOMxy(DOMxy(i).NodeID_to).NodeID_From).NodeID_to) And _
       (DOMxy(i).NodeID_to = DOMxy(DOMxy(i).NodeID_to).NodeID_From) Then
     

        If DOMxy(DOMxy(i).NodeID_to).exclude = 1 Then
            DOMxy(i).exclude = 0
        Else
            DOMxy(i).exclude = 1
        End If
        
        
        '#99 Circ_XY.csv
        
        If DOMxy(i).exclude = 1 Then
         
         Print #99, Format(DOMxy(i).NodeID_From, "00000000"); ", "; _
                    Format(fNODExy(DOMxy(i).NodeID_From).sX, "0.00"); ", "; Format(fNODExy(DOMxy(i).NodeID_From).sY, "0.00")
        
        End If
        
    End If
  End If
Next i

'**************************************************************
'**************************************************************
' Create FROM-TO list and xy points file

  ' print a from table...
  '#111 _Circ_fTABLE.csv
  
  For i = 1 To 12000000
       If fNODExy(i).nodeID <> 0 Then Print #111, Format(fNODExy(i).nodeID, "00000000"); ", "; _
                                                  Format(fNODExy(i).sX, "0.00"); ", "; Format(fNODExy(i).sY, "0.00"); ", "; Format(fNODExy(i).dom, "0")
  Next i

  utmxMin = 99999999
  utmxMax = 0
  utmyMin = 99999999
  utmyMax = 0
  totalNODES = 0
   
   
  totalNODES = 0
  
 ' #333 _Circ_FT.csv
 
  For i = 1 To 12000000
     If fNODExy(DOMxy(i).NodeID_to).sX <> 0 Then
       
       If DOMxy(i).NodeID_From <> 0 And DOMxy(i).exclude <> 1 Then
     
          Print #333, Format(DOMxy(i).NodeID_From, "00000000"); ", "; _
                      Format(fNODExy(DOMxy(i).NodeID_From).sX, "0.00"); ", "; Format(fNODExy(DOMxy(i).NodeID_From).sY, "0.00"); ", "; _
                      Format(DOMxy(i).NodeID_to, "00000000"); ", "; _
                      Format(fNODExy(DOMxy(i).NodeID_to).sX, "0.00"); ", "; Format(fNODExy(DOMxy(i).NodeID_to).sY, "0.00")
       
        
       
       
          totalNODES = totalNODES + 1
          If fNODExy(DOMxy(i).NodeID_From).sX > utmxMax Then utmxMax = fNODExy(DOMxy(i).NodeID_From).sX
          If fNODExy(DOMxy(i).NodeID_From).sY > utmyMax Then utmyMax = fNODExy(DOMxy(i).NodeID_From).sY
          If fNODExy(DOMxy(i).NodeID_From).sX < utmxMin Then utmxMin = fNODExy(DOMxy(i).NodeID_From).sX
          If fNODExy(DOMxy(i).NodeID_From).sY < utmyMin Then utmyMin = fNODExy(DOMxy(i).NodeID_From).sY
       End If
    
    End If
       
  Next i
  Close #333



Close #2:   Close #27: Close #22: Close #6: Close #88
Close #77:  Close #4:  Close #5
Close #111: Close #99



End Sub


Public Sub ProcessConf()


   Call UpdateLog("... process conflicts ...")
    Open workspaceBASE + "05_" + fileBase + "_DOMlist2.csv" For Output As #88
    Print #88, "NodeID, x, y, Node_To, tx, ty, newDOM"

'*******************************
'*******************************
' Read conflicts into conflicts array (conflictArray)

'conflictID , FromNode, RingA, sX, sY, sZ, domA, tNode, RingB, tX, tY, tZ, domB
'0001, 0500570, A, 1329137.2500, 760079.1250, 1129.0000, 201,   0625654, B, 1329134.0000, 760085.3000, 1129.1710, 212
'0002, 0501039, A, 1329219.6250, 760110.1250, 1128.4750, 206,   0501038, B, 1329212.0000, 760110.1000, 1128.7380, 207
   
    
    Open workspaceBASE + "05_" + fileBase + "_Circ_conf.csv" For Input As #55
    'Open workspaceBASE + "05_" + fileBase + "_Circ_conf61.csv" For Input As #55
    
     j = 0
     Line Input #55, tempLINE
  
     Do Until EOF(55)
       j = j + 1
       Input #55, conflict(j).conflictID, _
                 conflict(j).NodeID_From, conflict(j).ringA, conflict(j).sX, conflict(j).sY, conflict(j).sZ, conflict(j).DomA, _
                 conflict(j).tNode, conflict(j).ringB, conflict(j).tX, conflict(j).tY, conflict(j).tZ, conflict(j).DomB
       '', conflict(j).n1, conflict(j).n2, conflict(j).n3, conflict(j).n4, conflict(j).n5, conflict(j).n6
     Loop
     
     Close #55

     totalCONFLICTS = j
     Call UpdateLog("... total conflicts ..." + Format(totalCONFLICTS, "0"))

'*******************************
'*******************************
' Make A ring

 f6 = workspaceBASE + "05_" + fileBase + "_FLOring.bin": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f6) Then fso.deleteFile (f6)
 LENmasterFLO = Len(FLO)
 Open workspaceBASE + "05_" + fileBase + "_FLOring.bin" For Random As #22 Len = LENmasterFLO

  Open workspaceBASE + "05_" + fileBase + "_Circ_ALL.csv" For Output As #77
  Print #77, "ConID, Ring, NodeID, x, y, z, Node_To, dom, n1, n2, n3, n4, n5, n6"


 For jjj = 1 To totalCONFLICTS Step 1
 

    Erase CircID()
    CircID(1).ring = "A"
    CircID(1).NodeID_From = conflict(jjj).NodeID_From
    
    FLO.NodeID_From = conflict(jjj).NodeID_From
    FLO.ring = 1: FLO.keep = 1
    
    FLO.sX = conflict(jjj).sX
    FLO.sY = conflict(jjj).sY
    FLO.sZ = conflict(jjj).sZ
    FLO.domsec = conflict(jjj).DomA
    
    Get #3, conflict(jjj).NodeID_From, NodesADJ
    
    FLO.n1 = NodesADJ.n1: FLO.n2 = NodesADJ.n2: FLO.n3 = NodesADJ.n3: FLO.n4 = NodesADJ.n4: FLO.n5 = NodesADJ.n5: FLO.n6 = NodesADJ.n6
    
    Put #22, conflict(jjj).NodeID_From, FLO
    
    floTEMP(FLO.NodeID_From) = FLO.NodeID_From

    CircID(2).ring = "A"
    CircID(2).NodeID_From = conflict(jjj).tNode
    
    FLO.NodeID_From = conflict(jjj).tNode: FLO.ring = 1:   FLO.keep = 1
    FLO.sX = conflict(jjj).tX: FLO.sY = conflict(jjj).tY: FLO.sZ = conflict(jjj).tZ: FLO.domsec = conflict(jjj).DomB
    
    Get #3, conflict(jjj).tNode, NodesADJ
    FLO.n1 = NodesADJ.n1: FLO.n2 = NodesADJ.n2: FLO.n3 = NodesADJ.n3: FLO.n4 = NodesADJ.n4: FLO.n5 = NodesADJ.n5: FLO.n6 = NodesADJ.n6
    
    Put #22, conflict(jjj).tNode, FLO
    
    floTEMP(FLO.NodeID_From) = FLO.NodeID_From

    counter = 3
   
'*******************************
'*******************************
' Make K ring

For jj = 1 To 2
          If floTEMP(CircID(jj).NodeID_From) <> 0 Then
    Get #22, floTEMP(CircID(jj).NodeID_From), FLO
    
     nn1 = FLO.n1: nn2 = FLO.n2: nn3 = FLO.n3: nn4 = FLO.n4: nn5 = FLO.n5: nn6 = FLO.n6
     Call popK(nn1)
     Call popK(nn2)
     Call popK(nn3)
     Call popK(nn4)
     Call popK(nn5)
     Call popK(nn6)
   End If

Next jj

   For jj = 3 To 10
       CircID(jj).ring = "K"
       floTEMP(CircID(jj).NodeID_From) = CircID(jj).NodeID_From
    Next jj

   Close #6
   
   
'   Open workspaceBASE + "05_" + fileBase + "_Circ_Rings.csv" For Output As #6
'   Print #6, "Ring, NodeID, x, y, z, Node_To, dom, n1, n2, n3, n4, n5, n6, e1, e2, e3, e4, e5, e6"


   For i = 1 To 10

       iD = CircID(i).NodeID_From
       
   If iD = 0 Then GoTo SkipConflict
      
       If iD <> 0 Then Get #22, iD, FLO
       
       If iD <> 0 Then Get #1, iD, NodesXYZ
       If iD <> 0 Then Get #4, iD, NodesAAT

       If NodesXYZ.dom = 202 Then FLO.NodeID_to = FLO.n1
       If NodesXYZ.dom = 207 Then FLO.NodeID_to = FLO.n2
       If NodesXYZ.dom = 212 Then FLO.NodeID_to = FLO.n3
       If NodesXYZ.dom = 211 Then FLO.NodeID_to = FLO.n4
       If NodesXYZ.dom = 206 Then FLO.NodeID_to = FLO.n5
       If NodesXYZ.dom = 201 Then FLO.NodeID_to = FLO.n6
  
       'MsgBox NodesAAT.dom
       
  
       nn1 = FLO.n1:   nn2 = FLO.n2:   nn3 = FLO.n3:  nn4 = FLO.n4:  nn5 = FLO.n5:   nn6 = FLO.n6
       Put #22, iD, FLO
       
       ' 77 Cir_ALL is for QC
       If iD <> 0 Then
        Print #77, Format(jjj, "00000"); ", "; FLO.ring; ", "; Format(iD, "00000000"); ", "; Format(NodesXYZ.cx, "00.00"); ", "; _
                    Format(NodesXYZ.cy, "00.00"); ", "; Format(NodesXYZ.ave100, "00.00"); ", "; Format(FLO.NodeID_to, "00000000"); ", "; Format(NodesXYZ.dom, "000"); ", "; _
                    Format(FLO.n1, "00000000"); ", "; Format(FLO.n2, "00000000"); ", "; Format(FLO.n3, "00000000"); ", "; _
                    Format(FLO.n4, "00000000"); ", "; Format(FLO.n5, "00000000"); ", "; Format(FLO.n6, "00000000")
       End If
         
       
       Circ2(i).ring = FLO.ring
       Circ2(i).NodeID_From = iD
       Circ2(i).sX = NodesXYZ.cx
       Circ2(i).sY = NodesXYZ.cy
       Circ2(i).sZ = NodesXYZ.ave100
       Circ2(i).NodeID_to = FLO.NodeID_to
       Circ2(i).domsec = NodesXYZ.dom
       Circ2(i).n1 = FLO.n1
       Circ2(i).n2 = FLO.n2
       Circ2(i).n3 = FLO.n3
       Circ2(i).n4 = FLO.n4
       Circ2(i).n5 = FLO.n5
       Circ2(i).n6 = FLO.n6
 
     '  Print #6, FLO.ring; ", "; Format(iD, "00000000"); ", "; Format(NodesXYZ.cx, "00.00"); ", "; _
     '  Format(NodesXYZ.cy, "00.00"); ", "; Format(NodesXYZ.ave100, "00.00"); ", "; Format(FLO.NodeID_to, "00000000"); ", "; Format(NodesXYZ.dom, "000"); ", "; _
     '  Format(FLO.n1, "00000000"); ", "; Format(FLO.n2, "00000000"); ", "; Format(FLO.n3, "00000000"); ", "; _
     '  Format(FLO.n4, "00000000"); ", "; Format(FLO.n5, "00000000"); ", "; Format(FLO.n6, "00000000")  '; ", ";
        
      ' Get #1, nn1, NodesXYZ :' Print #6, Format(NodesXYZ.ave100, "00.00"); ", ";
       
      ' Get #1, nn2, NodesXYZ

SkipEdge:

Next i

'Close #6

''' evaluate

'read in the circ_rings file into Flo array 44 records
'Open workspaceBASE + "05_" + fileBase + "_Circ_Rings.csv" For Input As #6
'Line Input #6, tempLINE

'For i = 1 To 10 ' L 24 'M 44
'  Input #6, Circ2(i).ring, Circ2(i).NodeID_From, Circ2(i).sX, Circ2(i).sY, Circ2(i).sZ, Circ2(i).NodeID_to, Circ2(i).domsec, _
'            Circ2(i).n1, Circ2(i).n2, Circ2(i).n3, Circ2(i).n4, Circ2(i).n5, Circ2(i).n6  ', _
'           ' Circ2(i).e1, Circ2(i).e2, Circ2(i).e3, Circ2(i).e4, Circ2(i).e5, Circ2(i).e6
'Next i


' if n1 .. n6 = 99999999 then do not process

For j = 3 To 10

      If (Circ2(j).NodeID_to = Circ2(1).NodeID_From) Or (Circ2(j).NodeID_to = Circ2(2).NodeID_From) Then
        '  MsgBox "Inside " + Format(Circ2(j).NodeID_From, "00000000")
      Else
         '  MsgBox "outside " + Format(Circ2(j).NodeID_From, "00000000")
           solution = 1
           List1.AddItem Format(10000 - Circ2(j).sZ, "000000.0000") + ", " + Format((Circ2(j).NodeID_From), "00000000")
      End If
Next j

   Lastrecord = List1.List(List1.ListCount - 1)
   currentEval = Val(Mid$(Lastrecord, 14, 8))
   CellVol = Val(Mid$(Lastrecord, 1, 11)) + 10000

If solution = 1 And currentEval > 0 Then
   
   Get #22, currentEval, FLO
   FLO.keep = 1
   Put #22, currentEval, FLO
   
 ' Get #33, currentEval, FLO4bin
   
     Get #1, currentEval, NodesXYZ
     
   
' MsgBox currentEval
' MsgBox NodesXYZ.cX
' MsgBox NodesXYZ.sX

 
       nn1 = FLO.n1
       nn2 = FLO.n2
       nn3 = FLO.n3
       nn4 = FLO.n4
       nn5 = FLO.n5
       nn6 = FLO.n6
 
    If Circ2(1).NodeID_From = nn1 Or Circ2(1).NodeID_From = nn2 Or Circ2(1).NodeID_From = nn3 Or Circ2(1).NodeID_From = nn4 Or Circ2(1).NodeID_From = nn5 Or Circ2(1).NodeID_From = nn6 Then
       target = 1
       sourceNode = Circ2(1).NodeID_From
       Else
       target = 2
       sourceNode = Circ2(2).NodeID_From
    End If
   
   Get #22, sourceNode, FLO
   If FLO.n1 = currentEval Then FLO.domsec = 202
   If FLO.n2 = currentEval Then FLO.domsec = 207
   If FLO.n3 = currentEval Then FLO.domsec = 212
   If FLO.n4 = currentEval Then FLO.domsec = 211
   If FLO.n5 = currentEval Then FLO.domsec = 206
   If FLO.n6 = currentEval Then FLO.domsec = 201
   
'' find new XY based on DOM
   
    Select Case FLO.domsec
       
       Case Is = 201
           Circ2(target).sX = Circ2(target).sX + hexPTS(6).offX
           Circ2(target).sY = Circ2(target).sY + hexPTS(6).offY
       
       Case Is = 202
           Circ2(target).sX = Circ2(target).sX + hexPTS(1).offX
           Circ2(target).sY = Circ2(target).sY + hexPTS(1).offY
           
       Case Is = 206
           Circ2(target).sX = Circ2(target).sX + hexPTS(5).offX
           Circ2(target).sY = Circ2(target).sY + hexPTS(5).offY
       
       Case Is = 207
           Circ2(target).sX = Circ2(target).sX + hexPTS(2).offX
           Circ2(target).sY = Circ2(target).sY + hexPTS(2).offY
           
       Case Is = 211
           Circ2(target).sX = Circ2(target).sX + hexPTS(4).offX
           Circ2(target).sY = Circ2(target).sY + hexPTS(4).offY
         
         Case Is = 212
           Circ2(target).sX = Circ2(target).sX + hexPTS(3).offX
           Circ2(target).sY = Circ2(target).sY + hexPTS(3).offY
           
       End Select
   
   If Circ2(1).NodeID_From = nn1 Or Circ2(1).NodeID_From = nn2 Or Circ2(1).NodeID_From = nn3 Or _
      Circ2(1).NodeID_From = nn4 Or Circ2(1).NodeID_From = nn5 Or Circ2(1).NodeID_From = nn6 Then
  
        Print #88, Format(Circ2(1).NodeID_From, "00000000"); ", "; Format(Circ2(1).sX, "00.00"); ", "; Format(Circ2(1).sY, "00.00"); ", "; _
                   Format(currentEval, "00000000"); ", "; Format(NodesXYZ.sX, "0000.000"); ", "; Format(NodesXYZ.sY, "0000.000"); ", ";
         
        sourceNode = Circ2(1).NodeID_From
        
        fNODExy(Circ2(1).NodeID_From).nodeID = Circ2(1).NodeID_From
        fNODExy(Circ2(1).NodeID_From).sX = Circ2(1).sX
        fNODExy(Circ2(1).NodeID_From).sY = Circ2(1).sY
        fNODExy(Circ2(1).NodeID_From).dom = Format(FLO.domsec, "000")
        
        DOMxy(Circ2(1).NodeID_From).NodeID_From = Circ2(1).NodeID_From
        DOMxy(Circ2(1).NodeID_From).NodeID_to = currentEval
        
        DOMxy(Circ2(2).NodeID_From).NodeID_From = Circ2(2).NodeID_From
        DOMxy(Circ2(2).NodeID_From).NodeID_to = Circ2(1).NodeID_From
 
        'Print #88, Format(Circ2(1).NodeID_From, "00000000"); ", "; Format(Circ2(1).sX, "00.00"); ", "; Format(Circ2(1).sY, "00.00"); ", "; _
        'Format(currentEval, "00000000"); ", "; Format(NodesXYZ.sX, "0000.000"); ", "; Format(NodesXYZ.sY, "0000.000"); ", ";
 
    Else
        
        Print #88, Format(Circ2(2).NodeID_From, "00000000"); ", "; Format(Circ2(2).sX, "00.00"); ", "; Format(Circ2(2).sY, "00.00"); ", "; _
        Format(currentEval, "00000000"); ", "; Format(NodesXYZ.sX, "0000.000"); ", "; Format(NodesXYZ.sY, "0000.000"); ", ";
       
        sourceNode = Circ2(2).NodeID_From
        
        fNODExy(Circ2(2).NodeID_From).nodeID = Circ2(2).NodeID_From
        fNODExy(Circ2(2).NodeID_From).sX = Circ2(2).sX
        fNODExy(Circ2(2).NodeID_From).sY = Circ2(2).sY
        fNODExy(Circ2(2).NodeID_From).dom = Format(FLO.domsec, "000")
        
        DOMxy(Circ2(2).NodeID_From).NodeID_From = Circ2(2).NodeID_From
        DOMxy(Circ2(2).NodeID_From).NodeID_to = currentEval
        
        DOMxy(Circ2(1).NodeID_From).NodeID_From = Circ2(1).NodeID_From
        DOMxy(Circ2(1).NodeID_From).NodeID_to = Circ2(2).NodeID_From
        
         
   End If
   
   Print #88, Format(FLO.domsec, "000")
   

End If


SkipConflict:


   solution = 0
   List1.Clear
   Erase Circ2() '
  
   

'Print #88, Format(conflict(jjj).NodeID_From, "0")

Next jjj

Close #77  ' conf_circ
Close #88  ' domlist2
End Sub

    
   Public Sub popK(iD)


     Get #22, iD, FLO
     
        If FLO.keep = 0 Then
           
           FLO.ring = 2
           FLO.keep = 1
           FLO.NodeID_From = iD
           
           Get #3, iD, NodesADJ
           FLO.n1 = NodesADJ.n1
           FLO.n2 = NodesADJ.n2
           FLO.n3 = NodesADJ.n3
           FLO.n4 = NodesADJ.n4
           FLO.n5 = NodesADJ.n5
           FLO.n6 = NodesADJ.n6
           
          ' floTEMP(ID) = ID
           Put #22, iD, FLO

           CircID(counter).ring = "K"
           CircID(counter).NodeID_From = iD
           counter = counter + 1


        End If

  End Sub
Public Sub FindConflicts()

   Call UpdateLog("... process circulars concflicts ...")
   
   Close #1:   lengthXYZ = Len(NodesXYZ):  Open workspaceBASE + "00_" + fileBase + "_NodesXYZ.bin" For Random As #1 Len = lengthXYZ
   Close #2:   lengthFT = Len(NodesFT):    Open workspaceBASE + "00_" + fileBase + "_NodesFT.bin" For Random As #2 Len = lengthFT
   Close #3:   lengthADJ = Len(NodesADJ):  Open workspaceBASE + "00_" + fileBase + "_NodesADJ.bin" For Random As #3 Len = lengthADJ
   Close #4:   lengthAAT = Len(NodesAAT):  Open workspaceBASE + "00_" + fileBase + "_NodesAAT.bin" For Random As #4 Len = lengthAAT

'Read in DOMlist 2pt to flo4 masterFLO As masterFLOW
 
' f6 = workspaceBASE + "05_" + fileBase + "_FLO4.bin": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f6) Then fso.deleteFile (f6) '
' LENmasterFLO = Len(FLO4bin)
' Open workspaceBASE + "05_" + fileBase + "_FLO4.bin" For Random As #33 Len = LENmasterFLO

' Put #2, 10000000, FLO4bin


' LENmasterHEX = Len(masterHEX)
' Open workspaceBASE + "00_" + fileBase + "_MasterHex.bin" For Random As #11 Len = LENmasterHEX



'  Open workspaceBASE + "05_" + fileBase + "_Circ_fTABLE.csv" For Output As #111
'Print #111, "NodeID, x, y, dom"

'  Open workspaceBASE + "05_" + fileBase + "_Circ_FT.csv" For Output As #333
'Print #333, "NodeID, tNODE"

'  Open workspaceBASE + "05_" + fileBase + "_Circ_XY.csv" For Output As #99
'Print #99, "NodeID, tNODE"


'**************************************************************
'**************************************************************
' read in _DOMlist.csv into FLO4bin array


   totalcells = FileLen(workspaceBASE + "00_" + fileBase + "_NodesXYZ.bin") / lengthXYZ
   Call UpdateLog("... ReadDOM Recs = " + Format(totalcells, "0"))

   '' QC on the nodesFT file ...
   '' i = 0
   '' Open workspaceBASE + "05_" + fileBase + "_FTpairs.csv" For Output As #44 ' pairs
   ''    For i = 1 To totalcells
   ''    Get #2, i, NodesFT
   ''    If NodesFT.nodeTO <> 99999999 Then
   ''                 Print #44, Format(NodesFT.nodeID, "00000000"); ", "; Format(NodesFT.nodeTO, "00000000")
   ''    End If
   '' Next i
   '' Close
   '' End


   '' read the DOM list into FLOW()
   '' These are just the subset of From Nodes within the corridor

  '' Open workspaceBASE + "05_" + fileBase + "_DOMlistX.csv" For Input As #222
   Open workspaceBASE + "05_" + fileBase + "_DOMlist.csv" For Input As #222
       j = 0
      Line Input #222, tempACC
 
      Do Until EOF(222)
        j = j + 1
        Input #222, FLOW(j), xx, yy, zz, dom, nodeID, tX, tY, tZ, nn1, nn2, nn3, nn4, nn5, nn6

       fNODExy(FLOW(j)).nodeID = FLOW(j)
       fNODExy(FLOW(j)).sX = xx
       fNODExy(FLOW(j)).sY = yy
       fNODExy(FLOW(j)).dom = 999
       
       tNODExy(nodeID).nodeID = nodeID
       tNODExy(nodeID).sX = tX
       tNODExy(nodeID).sY = tY
       tNODExy(nodeID).dom = 999
       
       DOMxy(FLOW(j)).NodeID_From = FLOW(j)
       DOMxy(FLOW(j)).NodeID_to = nodeID
      
 

 
      Loop
     
      Close #222
  
      totalLAST = j
      i = 0
      j = 0
      conflictID = 1
      Call UpdateLog("... ReadDOM Flow = " + Format(totalLAST, "0"))

     
'*******************************
'*******************************
' Find node conflicts

  Open workspaceBASE + "05_" + fileBase + "_Circ_conf.csv" For Output As #40 ' pairs
  ''Print #40, "ConflictID, FromNode, ring, sX, sY, sZ, DomOLD, n1, n2, n3, n4, n5, n6"
  Print #40, "ConflictID, FromNode, RingA, sX, sY, sZ, domA, tNode, RingB, tx, ty, tz, domB"

  For i = 1 To totalLAST
   ' MsgBox FLOW(i)

     Get #1, FLOW(i), NodesXYZ
     Get #2, FLOW(i), NodesFT
     Get #3, FLOW(i), NodesADJ
     Get #4, FLOW(i), NodesAAT
   '  Get #5, FLOW(i), NodesTEMP
       
     fnodeA = NodesFT.nodeID
     tnodeA = NodesFT.nodeTO
     
     Get #2, tnodeA, NodesFT
     
     If NodesFT.nodeID = tnodeA And NodesFT.nodeTO = fnodeA Then
     
              sX = NodesXYZ.sX
              sY = NodesXYZ.sY
              sZ = NodesXYZ.ave100
     
              Get #1, tnodeA, NodesXYZ
     
              If sZ < NodesXYZ.ave100 Then

                Print #40, Format(conflictID, "0000"); ", "; _
                           Format(fnodeA, "0000000"); ", A, "; _
                           Format(sX, "0000.0000"); ", "; Format(sY, "00.0000"); ", "; Format(sZ, "0000.0000"); ", "; Format(NodesXYZ.dom, "000"); ",   ";
                         
                Get #4, tnodeA, NodesAAT
                Print #40, Format(tnodeA, "0000000"); ", B, "; _
                           Format(NodesXYZ.sX, "0000.0000"); ", "; Format(NodesXYZ.sY, "0000.0000"); ", "; Format(NodesXYZ.ave100, "0000.0000"); ", "; Format(NodesXYZ.dom, "000")
              
                conflictID = conflictID + 1
              
              End If
     End If

  Next i


  Close #40

End Sub


Public Sub PrintBINs()

  Call UpdateLog("Printing ...")
  
  Close #1: lengthXYZ = Len(NodesXYZ): Open workspaceBASE + "00_" + fileBase + "_NodesXYZ.bin" For Random As #1 Len = lengthXYZ
  Close #2: lengthFT = Len(NodesFT):   Open workspaceBASE + "00_" + fileBase + "_NodesFT.bin" For Random As #2 Len = lengthFT
  Close #3: lengthADJ = Len(NodesADJ): Open workspaceBASE + "00_" + fileBase + "_NodesADJ.bin" For Random As #3 Len = lengthADJ
  Close #4: lengthAAT = Len(NodesAAT): Open workspaceBASE + "00_" + fileBase + "_NodesAAT.bin" For Random As #4 Len = lengthAAT
             
             totalcells = FileLen(workspaceBASE + "00_" + fileBase + "_NodesXYZ.bin") / lengthXYZ

   Open workspaceBASE + "03_" + fileBase + "_AAT.csv" For Output As #200
  Print #200, "NodeID, Hex15, cX, cY, sX, sY, ave100, assist, ring, corridor, dom , tragetTN" '', T0Node, n1, n2, n3, n4, n5, n6"

  For i = 1 To totalcells 'Step 20

     Get #1, i, NodesXYZ
     'Get #2, i, NodesFT
     'Get #3, i, NodesADJ
     Get #4, i, NodesAAT
     
     
     If NodesAAT.ring > 0 Then
     
        Print #200, Format(NodesXYZ.nodeID, "00000000"); ", "; NodesAAT.hexID16; ", "; _
                          Format(NodesXYZ.cx, "0.00"); ", "; Format(NodesXYZ.cy, "0.00"); ", "; _
                          Format(NodesXYZ.sX, "0.00"); ", "; Format(NodesXYZ.sY, "0.00"); ", "; _
                          Format(NodesXYZ.ave100, "0000.0000"); ", "; Format(NodesAAT.assist, "0000"); ", "; _
                          Format(NodesAAT.ring, "000"); ", "; Format(NodesAAT.corridor, "0"); ", "; _
                          Format(NodesXYZ.dom, "0000"); ", "; Format(NodesAAT.TargetTN, "000000000")

      End If
      
      
  Next i
  
Close #200



  
  
End Sub

Public Sub z_ProcessPath()

Call UpdateLog("ProcessPath... process boundary path start ...")
 
   Close #1:   lengthXYZ = Len(NodesXYZ):  Open workspaceBASE + "00_" + fileBase + "_NodesXYZ.bin" For Random As #1 Len = lengthXYZ
   Close #2:   lengthFT = Len(NodesFT):    Open workspaceBASE + "00_" + fileBase + "_NodesFT.bin" For Random As #2 Len = lengthFT
   Close #3:   lengthADJ = Len(NodesADJ):  Open workspaceBASE + "00_" + fileBase + "_NodesADJ.bin" For Random As #3 Len = lengthADJ
   Close #4:   lengthAAT = Len(NodesAAT):  Open workspaceBASE + "00_" + fileBase + "_NodesAAT.bin" For Random As #4 Len = lengthAAT
 
   totalLAST = FileLen(workspaceBASE + "00_" + fileBase + "_NodesXYZ.bin") / lengthXYZ
 
   Close #400
   Close #200
    
   utmxMin = 99999999:   utmxMax = 0:   utmyMin = 99999999:   utmyMax = 0

   Open workspaceBASE + "03_" + fileBase + "_masterCOR.bin" For Random As #333 Len = masterCEN '
   masterBYTES = FileLen(workspaceBASE + "00_" + fileBase + "_masterHEX.bin")

'    Open workspaceBASE + "00_" + fileBase + "_masterHEX.bin" For Random As #400 Len = masterLEN
 '   totalLAST = masterBYTES / masterLEN
    
    i = 0
    Erase river()
    
'' ***********************************************************
'' Read the cell list back inot the river array
'' This file is every 10th vertex
'' Cells better these points get found in this subroutine
    
    
   Open workspaceBASE + "03_" + fileBase + "_Cell_List.csv" For Input As #200
   Line Input #200, tempACC
    
   Do Until EOF(200)
       i = i + 1
       Input #200, river(i).assistID, river(i).vertexID, river(i).HexID, river(i).hexID16x, river(i).pointx, river(i).pointy
   Loop
   Close #200
    
   totalRIVER = i
    
   For i = 1 To totalRIVER - 1
 
     If river(i).assistID = river(i + 1).assistID Then
        ' all the same river
     Else
        GoTo startNewRiver
     End If
   
     assistID = river(i).vertexID
     sourceID = river(i).HexID
     targetID = river(i + 1).HexID
    
     sourceX = river(i).pointx
     sourceY = river(i).pointy
     targetX = river(i + 1).pointx
     targetY = river(i + 1).pointy
                            
     Get #1, targetID, NodesXYZ
              foundX = NodesXYZ.cx
              foundY = NodesXYZ.cy
                     
     If river(i).pointx > utmxMax Then utmxMax = river(i).pointx
     If river(i).pointy > utmyMax Then utmyMax = river(i).pointy
     If river(i).pointx < utmxMin Then utmxMin = river(i).pointx
     If river(i).pointy < utmyMin Then utmyMin = river(i).pointy
    
     dist = 9999
     lowestDIST = 9999
     prevID = 9999999
    
     Call findBack(sourceID)
    
startNewRiver:

   Next i

   totalRIVER = totalRIVER + 1
   river(totalRIVER).pointx = river(1).pointx
   river(totalRIVER).pointy = river(1).pointy


finished:

Close #30
Close #40
Close #50
Close #250  ' all_c

Call UpdateLog("... process boundary paths end ...")
 

End Sub
Private Sub findBack(start)

     lowestDIST = 999999
     startID = start
                 
     Get #1, start, NodesXYZ
     Get #3, start, NodesADJ
     
             startX = NodesXYZ.cx
             startY = NodesXYZ.cy
              path1 = NodesADJ.n1
              
             If path1 <> 99999999 And path1 <> 0 Then
                Get #1, path1, NodesXYZ
                path1x = NodesXYZ.cx
                path1y = NodesXYZ.cy
             End If
             

     Get #3, start, NodesADJ
             path2 = NodesADJ.n2
             If path2 <> 99999999 And path2 <> 0 Then
                Get #1, path2, NodesXYZ
                path2x = NodesXYZ.cx
                path2y = NodesXYZ.cy
             End If


     Get #3, start, NodesADJ
             path3 = NodesADJ.n3
             If path3 <> 99999999 And path3 <> 0 Then
                Get #1, path3, NodesXYZ
                path3x = NodesXYZ.cx
                path3y = NodesXYZ.cy
             End If
             

     Get #3, start, NodesADJ
             path4 = NodesADJ.n4
             If path4 <> 99999999 And path4 <> 0 Then
                Get #1, path4, NodesXYZ
                path4x = NodesXYZ.cx
                path4y = NodesXYZ.cy
             End If
 

     Get #3, start, NodesADJ
             path5 = NodesADJ.n5
             If path5 <> 99999999 And path5 <> 0 Then
                Get #1, path5, NodesXYZ
                path5x = NodesXYZ.cx
                path5y = NodesXYZ.cy
             End If
 

     Get #3, start, NodesADJ
             path6 = NodesADJ.n6
             If path6 <> 99999999 And path6 <> 0 Then
                Get #1, path6, NodesXYZ
                path6x = NodesXYZ.cx
                path6y = NodesXYZ.cy
             End If



     If assistID > 0 Then
     
        Get #1, start, NodesXYZ
        Get #3, start, NodesADJ
        Get #4, start, NodesAAT
        
         NodesAAT.assist = assistID
        
         masterCOR.hexID16x = NodesAAT.hexID16
      masterCOR.NodeID_From = start
            masterCOR.demX = NodesXYZ.cx
            masterCOR.demY = NodesXYZ.cy
           masterCOR.ave100 = NodesXYZ.ave100
               masterCOR.n1 = NodesADJ.n1
               masterCOR.n2 = NodesADJ.n2
               masterCOR.n3 = NodesADJ.n3
               masterCOR.n4 = NodesADJ.n4
               masterCOR.n5 = NodesADJ.n5
               masterCOR.n6 = NodesADJ.n6
         masterCOR.assistID = assistID
           masterCOR.status = 0
           masterCOR.Inside = 0
        Put #333, start, masterCOR
    
    
         totalHEX = totalHEX + 1
        Put #4, start, NodesAAT

     End If
     

 If path1 <> 99999999 And path1 <> prevID Then
     dist = getAD(path1x, path1y, sourceX, sourceY, targetX, targetY) + ((path1x - targetX) ^ 2 + (path1y - targetY) ^ 2) ^ 0.5
     If (dist < lowestDIST) Then
        lowestDIST = dist
        distID = path1
        foundX = path1x
        foundY = path1y
     End If
 End If
 

 If path2 <> 99999999 And path2 <> prevID Then
     dist = getAD(path2x, path2y, sourceX, sourceY, targetX, targetY) + ((path2x - targetX) ^ 2 + (path2y - targetY) ^ 2) ^ 0.5
     If (dist < lowestDIST) Then
        lowestDIST = dist
        distID = path2
        foundX = path2x
        foundY = path2y
     End If
 End If
 
 If path3 <> 99999999 And path3 <> prevID Then
   dist = getAD(path3x, path3y, sourceX, sourceY, targetX, targetY) + ((path3x - targetX) ^ 2 + (path3y - targetY) ^ 2) ^ 0.5
     If (dist < lowestDIST) Then
        lowestDIST = dist
        distID = path3
        foundX = path3x
        foundY = path3y
     End If
 End If
 
 If path4 <> 99999999 And path4 <> prevID Then
   dist = getAD(path4x, path4y, sourceX, sourceY, targetX, targetY) + ((path4x - targetX) ^ 2 + (path4y - targetY) ^ 2) ^ 0.5
     If (dist < lowestDIST) Then
        lowestDIST = dist
        distID = path4
        foundX = path4x
        foundY = path4y
     End If
 End If
 
 If path5 <> 99999999 And path5 <> prevID Then
   dist = getAD(path5x, path5y, sourceX, sourceY, targetX, targetY) + ((path5x - targetX) ^ 2 + (path5y - targetY) ^ 2) ^ 0.5
    If (dist < lowestDIST) Then
        lowestDIST = dist
        distID = path5
        foundX = path5x
        foundY = path5y
     End If
 End If
 
 If path6 <> 99999999 And path6 <> prevID Then
   dist = getAD(path6x, path6y, sourceX, sourceY, targetX, targetY) + ((path6x - targetX) ^ 2 + (path6y - targetY) ^ 2) ^ 0.5
     If (dist < lowestDIST) Then
        lowestDIST = dist
        distID = path6
        foundX = path6x
        foundY = path6y
     End If
 End If
   
  counter = counter + 1

If path1 = targetID Or path2 = targetID Or _
   path3 = targetID Or path4 = targetID Or _
   path5 = targetID Or path6 = targetID Then
        Get #1, targetID, NodesXYZ
                   foundX = NodesXYZ.cx
                   foundY = NodesXYZ.cy
   Exit Sub
End If


 
 If distID = targetID Then ' Or counter > 10 Then
     Exit Sub
  Else
    counter = 0
    prevID = startID
    
   ' If assistID = 1 Then
   '     Print #250, Format(distID, "000000") + ", 0, " + _
   '            Format(startX, "0.0") + ", " + Format(startY, "0.0") + ", 0, " + _
   '            Format(foundX, "0.0") + ", " + Format(foundY, "0.0") + ", 0"
   '
   ' End If
   
   ' Print #50, Format(distID, "000000") + ", " + Format(masterHEX.ave100, "0.0"); " , "; _
   '            Format(startX, "0.0") + ", " + Format(startY, "0.0") + ", 0, " + _
   '            Format(foundX, "0.0") + ", " + Format(foundY, "0.0") + ", 0"
 ' Print #50, ""
 '   MsgBox start

    
  If distID <> 0 Then Call findBack(distID)
  End If
  



End Sub



Public Sub z_FillInside()

   Close #1:   lengthXYZ = Len(NodesXYZ):  Open workspaceBASE + "00_" + fileBase + "_NodesXYZ.bin" For Random As #1 Len = lengthXYZ
   Close #2:   lengthFT = Len(NodesFT):    Open workspaceBASE + "00_" + fileBase + "_NodesFT.bin" For Random As #2 Len = lengthFT
   Close #3:   lengthADJ = Len(NodesADJ):  Open workspaceBASE + "00_" + fileBase + "_NodesADJ.bin" For Random As #3 Len = lengthADJ
   Close #4:   lengthAAT = Len(NodesAAT):  Open workspaceBASE + "00_" + fileBase + "_NodesAAT.bin" For Random As #4 Len = lengthAAT

             totalLAST = FileLen(workspaceBASE + "00_" + fileBase + "_NodesXYZ.bin") / lengthXYZ

'   Close #400
'   Close #333
   
 '  Open workspaceBASE + "00_" + fileBase + "_masterHEX.bin" For Random As #400 Len = masterLEN
 '  Set fso = CreateObject("Scripting.FileSystemObject")
 '  fso.CopyFile workspaceBASE + "03_" + fileBase + "_masterCOR.bin", workspaceBASE + "03_" + fileBase + "_masterCOR2.bin"
 '  masterBYTES = FileLen(workspaceBASE + "03_" + fileBase + "_masterCOR2.bin")
 '  Open workspaceBASE + "03_" + fileBase + "_masterCOR2.bin" For Random As #333 Len = masterCEN
 '  totalLAST = masterBYTES / masterCEN
   
   j = 0
   Call UpdateLog("... FillInside 1 initialize rings")
   
   For i = 1 To totalLAST
      Get #4, i, NodesAAT
                 NodesAAT.ring = 0
                 If NodesAAT.assist <> 0 Then
                    j = j + 1
                    NodesAAT.ring = 10
                    NodesAAT.corridor = 1
                    nodeSET(j) = NodesAAT.nodeID
                    Put #4, i, NodesAAT
                 End If
      Put #4, i, NodesAAT
   Next i
   totalNODES = j


   Call UpdateLog("... FillInside 2 process first ring")

   'find all the 3's that have any null n1..n6 ... make them ring 1
   ring = 11
  ' counter = 0
   j = 0
   
   For i = 1 To totalNODES
   
     Get #3, nodeSET(i), NodesADJ
     Get #4, nodeSET(i), NodesAAT
     
     If NodesADJ.nodeID <> 0 And NodesAAT.ring = 10 Then  ' 3=centre line
     
       node1 = NodesADJ.n1:  node2 = NodesADJ.n2:  node3 = NodesADJ.n3:  node4 = NodesADJ.n4:  node5 = NodesADJ.n5:  node6 = NodesADJ.n6
       Call z_FillModule(node1)
       Call z_FillModule(node2)
       Call z_FillModule(node3)
       Call z_FillModule(node4)
       Call z_FillModule(node5)
       Call z_FillModule(node6)
      End If
   Next i
   totalNODES = j


   Call UpdateLog("... FillInside 3 process all rings")

nextRing:

Erase nodeSET()
For j = 1 To totalNODES
  nodeSET(j) = nodeSETout(j)
Next j

Erase nodeSETout()

j = 0
'counter = 0
ring = ring + 1

  For i = 1 To totalNODES
  
     Get #3, nodeSET(i), NodesADJ
     Get #4, nodeSET(i), NodesAAT
     
     If NodesADJ.nodeID <> 0 And NodesAAT.ring = ring - 1 Then
     
       node1 = NodesADJ.n1:  node2 = NodesADJ.n2:  node3 = NodesADJ.n3:  node4 = NodesADJ.n4:  node5 = NodesADJ.n5:  node6 = NodesADJ.n6
       Call z_FillModule(node1)
       Call z_FillModule(node2)
       Call z_FillModule(node3)
       Call z_FillModule(node4)
       Call z_FillModule(node5)
       Call z_FillModule(node6)
       'counter = counter + 1
       
     End If
   Next i
   totalNODES = j

    '' Call UpdateLog("... FillInside counter = " + Format(counter, "0") + "   ring = " + Format(ring, "0"))

    '' If counter > 40 Then GoTo nextRing  ' use to find all the rings



      If ring < 40 Then GoTo nextRing  ' use to find corridor

skip1:

Close #333
Close #400

   Call UpdateLog("... fill inside rings = " + Format(ring, "0"))





End Sub

Public Sub z_FillModule(nodeID)

  
  'set a new sub to update node
     
     If nodeID <> 0 And nodeID <> 99999999 Then
     
'
       Get #4, nodeID, NodesAAT

         If NodesAAT.assist = 0 And NodesAAT.ring = 0 Then
         
            NodesAAT.ring = ring
            NodesAAT.corridor = 1
             j = j + 1
            nodeSETout(j) = nodeID
            
            Put #4, nodeID, NodesAAT
           
         End If
     End If
     


End Sub

Public Sub MakeDOM()

   utmxMin = 99999999
   utmxMax = 0
   utmyMin = 99999999
   utmyMax = 0

   
   Call UpdateLog("... MakeDOM section 1: prep DOM edge pts ...")
  ' Close #400
  ' masterBYTES = FileLen(workspaceBASE + "03_" + fileBase + "_masterCor2.bin")
  ' Open workspaceBASE + "03_" + fileBase + "_mastercor2.bin" For Random As #400 Len = masterCEN
  ' totalLAST = masterBYTES / masterCEN

   'find the dom edge for every cell set as the highest drop in ave100 of the adjacent 6 cells.
   ' update the sx sy dom values in masterHEX
   ' create a QC3
   ' create a 2pt shape file

   ' need an array of only the valide masterCOR points as "i" below
   
   Erase nodeSET()
   j = 0
   
   For i = 1 To totalLAST
     Get #4, i, NodesAAT
     If NodesAAT.corridor = 1 Then
        j = j + 1
        nodeSET(j) = NodesAAT.nodeID
     End If
   Next i
   totalNODES = j
   
   

  Call UpdateLog("... MakeDOM section 2: create 2pt TargetLIST ... nodes = " + Format(totalNODES, "0"))
   

   For i = 1 To totalNODES

     Get #3, nodeSET(i), NodesADJ
     Get #4, nodeSET(i), NodesAAT



  If NodesAAT.corridor = 1 Then
  
   '  List66.Clear
          
     nn1 = NodesADJ.n1
     nn2 = NodesADJ.n2
     nn3 = NodesADJ.n3
     nn4 = NodesADJ.n4
     nn5 = NodesADJ.n5
     nn6 = NodesADJ.n6
     
     
     If nn1 = 0 Or nn2 = 0 Or nn3 = 0 Or nn4 = 0 Or nn5 = 0 Or nn6 = 0 Then GoTo skipNode
     
     
     TargetTN = nn1
     Get #1, nn1, NodesXYZ
     TargetELEV = NodesXYZ.ave100
     DomEdge = 1
     
           Get #1, nn2, NodesXYZ
     If NodesXYZ.ave100 < TargetELEV Then
        TargetELEV = NodesXYZ.ave100
        TargetTN = nn2
           DomEdge = 2
     End If
     
           Get #1, nn3, NodesXYZ
     If NodesXYZ.ave100 < TargetELEV Then
        TargetELEV = NodesXYZ.ave100
        TargetTN = nn3
           DomEdge = 3
     End If
     
           Get #1, nn4, NodesXYZ
     If NodesXYZ.ave100 < TargetELEV Then
        TargetELEV = NodesXYZ.ave100
        TargetTN = nn4
           DomEdge = 4
     End If
     
           Get #1, nn5, NodesXYZ
     If NodesXYZ.ave100 < TargetELEV Then
        TargetELEV = NodesXYZ.ave100
        TargetTN = nn5
           DomEdge = 5
     End If
     
           Get #1, nn6, NodesXYZ
     If NodesXYZ.ave100 < TargetELEV Then
        TargetELEV = NodesXYZ.ave100
        TargetTN = nn6
           DomEdge = 6
     End If


     Get #1, nodeSET(i), NodesXYZ
     Get #4, nodeSET(i), NodesAAT
     
     Select Case DomEdge
       Case Is = 1
           NodesXYZ.dom = 202
           NodesXYZ.sX = NodesXYZ.cx + hexPTS(1).offX
           NodesXYZ.sY = NodesXYZ.cy + hexPTS(1).offY
           TargetTN = nn1
           
       Case Is = 2
           NodesXYZ.dom = 207
           NodesXYZ.sX = NodesXYZ.cx + hexPTS(2).offX
           NodesXYZ.sY = NodesXYZ.cy + hexPTS(2).offY
           TargetTN = nn2
               
       Case Is = 3
           NodesXYZ.dom = 212
           NodesXYZ.sX = NodesXYZ.cx + hexPTS(3).offX
           NodesXYZ.sY = NodesXYZ.cy + hexPTS(3).offY
           TargetTN = nn3
                
       Case Is = 4
           NodesXYZ.dom = 211
           NodesXYZ.sX = NodesXYZ.cx + hexPTS(4).offX
           NodesXYZ.sY = NodesXYZ.cy + hexPTS(4).offY
           TargetTN = nn4

       Case Is = 5
           NodesXYZ.dom = 206
           NodesXYZ.sX = NodesXYZ.cx + hexPTS(5).offX
           NodesXYZ.sY = NodesXYZ.cy + hexPTS(5).offY
           TargetTN = nn5
           
       Case Is = 6
           NodesXYZ.dom = 201
           NodesXYZ.sX = NodesXYZ.cx + hexPTS(6).offX
           NodesXYZ.sY = NodesXYZ.cy + hexPTS(6).offY
           TargetTN = nn6
      
       End Select
       
       NodesAAT.TargetTN = TargetTN
       
       Put #1, nodeSET(i), NodesXYZ
       Put #4, nodeSET(i), NodesAAT
     
       'Print #27, Format(NodesAAT.nodeID, "00000000")
       
       '; ", "; Format(NodesAAT.TargetTN, "00000000"); ", "; Format(nodeSET(i), "00000000"); ", "; _
       '           Format(NodesXYZ.cX, "0000.00"); ", "; Format(NodesXYZ.cY, "0000.00"); ", "; _
       '           Format(NodesXYZ.sX, "0000.00"); ", "; Format(NodesXYZ.sY, "0000.00"); ", "; _
       '           Format(NodesXYZ.ave100, "0000.0000"); ", "; Format(NodesXYZ.dom, "000")

skipNode:

      
   End If
   


   
   Next i
        
      
   Close #27
   Open workspaceBASE + "05_" + fileBase + "_DOMlist.csv" For Output As #27
   Print #27, "FromNode, Fx, Fy, ave100, dom, ToNode, Tx, Ty, Tz, n1, n2, n3, n4, n5, n6"

   Call UpdateLog("... MakeDOM section 3: create domLIST ...")


   totalNODESout = 0
   
   For i = 1 To totalNODES



     Get #1, nodeSET(i), NodesXYZ
     Get #2, nodeSET(i), NodesFT
     Get #4, nodeSET(i), NodesAAT
     
     If NodesAAT.TargetTN <> 0 Then
     
        Get #4, NodesAAT.TargetTN, NodesAAT
        
        
        If NodesXYZ.sX > 0 Then
        
           If NodesXYZ.sX > utmxMax Then utmxMax = NodesXYZ.sX
           If NodesXYZ.sY > utmyMax Then utmyMax = NodesXYZ.sY
           If NodesXYZ.sX < utmxMin Then utmxMin = NodesXYZ.sX
           If NodesXYZ.sY < utmyMin Then utmyMin = NodesXYZ.sY
        
           InsideCELL = 0
           
           'find the rings that at near the core
           ''If masterCOR.status > 25 Then Call FindInside(masterCOR.sX, masterCOR.sY)

             Get #4, nodeSET(i), NodesAAT
  
             If (NodesAAT.TargetTN > 0 And NodesAAT.TargetTN < 99999999) Then
                Print #27, Format(nodeSET(i), "00000000"); ", "; Format(NodesXYZ.sX, "0000.00"); ", "; Format(NodesXYZ.sY, "0000.00"); ", "; _
                         Format(NodesXYZ.ave100, "0000.0000"); ", "; Format(NodesXYZ.dom, "000"); ", "; Format(NodesAAT.TargetTN, "00000000"); ", ";
              
                
                NodesFT.nodeID = nodeSET(i)
                NodesFT.nodeTO = NodesAAT.TargetTN
                Put #2, nodeSET(i), NodesFT
                
                Get #1, NodesAAT.TargetTN, NodesXYZ
                Get #3, NodesAAT.TargetTN, NodesADJ
                
                Print #27, Format(NodesXYZ.sX, "0000.00"); ", "; Format(NodesXYZ.sY, "0000.00"); ", "; Format(NodesXYZ.ave100, "0000.0000"); ", "; _
                           Format(NodesADJ.n1, "00000000"); ", "; Format(NodesADJ.n2, "00000000"); ", "; Format(NodesADJ.n3, "00000000"); ", "; _
                           Format(NodesADJ.n4, "00000000"); ", "; Format(NodesADJ.n5, "00000000"); ", "; Format(NodesADJ.n6, "00000000")
                
                totalNODESout = totalNODESout + 1
             End If
           
        End If  'sxsy <>0
      End If   ' targetTN <>0
   
   
   
   
   Next i
   
   Close #27
   
   Call UpdateLog("... total masterCOR final ..." + Format(totalNODESout, "0"))

 Close #400
End Sub
Public Sub Create2ptShape(iD)

   utmxMin = 99999999
   utmxMax = 0
   utmyMin = 99999999
   utmyMax = 0
  
  ' totalNODES = totalNODESout
  
  If iD = 1 Then
   f3 = workspaceMAIN + "05_" + fileBase + "_2ptx.dbf"
   f4 = workspaceMAIN + "05_" + fileBase + "_2ptx.shp"
   f5 = workspaceMAIN + "05_" + fileBase + "_2ptx.shx"
   f6 = workspaceMAIN + "05_" + fileBase + "_2ptx.prj"
   totalNODES = 0
   Open workspaceBASE + "05_" + fileBase + "_DOMlist.csv" For Input As #27
      Line Input #27, tempACC
       Do Until EOF(27)
             Input #27, nodeID, xx, yy, zz, dom, nodeID, tX, tY, tZ, nn1, nn2, nn3, nn4, nn5, nn6
             totalNODES = totalNODES + 1
             
           If xx > utmxMax Then utmxMax = xx
           If yy > utmyMax Then utmyMax = yy
           If xx < utmxMin Then utmxMin = xx
           If yy < utmyMin Then utmyMin = yy
             
       Loop
       Close #27
  Else
  
     totalNODES = 0
   Open workspaceBASE + "05_" + fileBase + "_Circ_FT.csv" For Input As #27
      Line Input #27, tempACC
       Do Until EOF(27)
             Input #27, nodeID, xx, yy, tNode, tX, tY  ', dom
             totalNODES = totalNODES + 1
             
           If xx > utmxMax Then utmxMax = xx
           If yy > utmyMax Then utmyMax = yy
           If xx < utmxMin Then utmxMin = xx
           If yy < utmyMin Then utmyMin = yy
             
       Loop
       Close #27

  
  
  
   f3 = workspaceMAIN + "05_" + fileBase + "_2pt.dbf"
   f4 = workspaceMAIN + "05_" + fileBase + "_2pt.shp"
   f5 = workspaceMAIN + "05_" + fileBase + "_2pt.shx"
   f6 = workspaceMAIN + "05_" + fileBase + "_2pt.prj"
  End If


  Call UpdateLog("... Create2ptShape  n=" + Format(totalNODES, "0"))  ' = 680154

   Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f3) Then fso.deleteFile (f3)
   Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f4) Then fso.deleteFile (f4)
   Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f5) Then fso.deleteFile (f5)
   Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f6) Then fso.deleteFile (f6)

   Open f3 For Binary As #13 'dbf file
   Open f4 For Binary As #14 'shp file
   Open f5 For Binary As #15 'shx file
   
   ' copy albers.prj to CA prj in CA folder.
   Set fso = CreateObject("Scripting.FileSystemObject")
   fso.CopyFile "C:\Albers10k2m\required\albers.prj", f6
   
   Open f6 For Append As #331
   Print #331, " "
   Close #331
              
                       
      vertices = 2
      
     ' *********************************
      ' dBASE header
      
      Dim dbfHeaderO As dbaseHeader
      Dim dbfFieldO As dbaseField
      Dim dbfByteO As dbaseEnd
      Dim dbfDataO As dbaseDataARC
      
      dbfHeaderO.hd1 = (3)
      dbfHeaderO.dt1 = (102)
      dbfHeaderO.dt2 = (1)
      dbfHeaderO.dt3 = (1)
      
      dbfHeaderO.rc1 = totalNODES 'totalSEGMENTs
      dbfHeaderO.hb1 = 6 * 32 + 33  'number of variables ie 4
      dbfHeaderO.rb1 = 30 + 29         'sum of field widths + 1
      Put #13, 1, dbfHeaderO
      
      dbfFieldO.nm1 = "NodeID" + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0)
      dbfFieldO.ty1 = "N"
      dbfFieldO.fw1 = 9
      dbfFieldO.dc1 = 0
      Put #13, , dbfFieldO
      
      dbfFieldO.nm1 = "FromX" + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0)
      dbfFieldO.ty1 = "N"
      dbfFieldO.fw1 = 10
      dbfFieldO.dc1 = 2
      Put #13, , dbfFieldO
      
      dbfFieldO.nm1 = "FromY" + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0)
      dbfFieldO.ty1 = "N"
      dbfFieldO.fw1 = 10
      dbfFieldO.dc1 = 2
      Put #13, , dbfFieldO
      
      
      dbfFieldO.nm1 = "tNode" + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0)
      dbfFieldO.ty1 = "N"
      dbfFieldO.fw1 = 9
      dbfFieldO.dc1 = 0
      Put #13, , dbfFieldO
      
      dbfFieldO.nm1 = "tX" + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0)
      dbfFieldO.ty1 = "N"
      dbfFieldO.fw1 = 10
      dbfFieldO.dc1 = 2
      Put #13, , dbfFieldO
      
      dbfFieldO.nm1 = "tY" + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0)
      dbfFieldO.ty1 = "N"
      dbfFieldO.fw1 = 10
      dbfFieldO.dc1 = 2
      Put #13, , dbfFieldO
            
      dbfByteO.bb1 = Chr$(13)
      Put #13, , dbfByteO
       
      If iD = 1 Then
         Open workspaceBASE + "05_" + fileBase + "_DOMlist.csv" For Input As #27
      Else
         Open workspaceBASE + "05_" + fileBase + "_Circ_FT.csv" For Input As #27
      End If
      
      
      Line Input #27, tempACC
       
      For i = 1 To totalNODES
      
          If iD = 1 Then
             Input #27, nodeID, xx, yy, zz, dom, nodeID, tX, tY, tZ, nn1, nn2, nn3, nn4, nn5, nn6
          Else
             Input #27, nodeID, xx, yy, tNode, tX, tY  ', dom
          End If
          
          
          
          dbfDataO.dff5 = Chr$(32)
          dbfDataO.nodeID = nodeID
          dbfDataO.FromX = xx
          dbfDataO.FromY = yy
          
          dbfDataO.tNode = tNode
          dbfDataO.tX = tX
          dbfDataO.tY = tY
          
          Put #13, , dbfDataO
     
      Next i

      dbfByteO.bb1 = Chr$(26)
      Put #13, , dbfByteO
     
      Close #13
      Close #27

     ' *********************************
     ' PUT X Ys into .shp file

      Dim shpHeaderO As shpHeader
      Dim shpFlipO As endian
      Dim shpPointsX As shpPointsARCs
      Dim shpPointsV As shpPointsVERTs  'points

      shpHeaderO.header = Chr$(0) + Chr$(0) + Chr$(39) + Chr$(10) + Chr$(0) + Chr$(0) _
                        + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) _
                        + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) _
                        + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0)

      shpHeaderO.filelen1 = (100 + totalNODES * 88) / 2
      
      shpHeaderO.version = 1000
      shpHeaderO.ShapeType = 3
      shpHeaderO.boxMinX = utmxMin - 20
      shpHeaderO.boxMinY = utmyMin - 20
      shpHeaderO.boxMaxX = utmxMax + 20
      shpHeaderO.boxMaxY = utmyMax + 20
      shpHeaderO.boxMinZ = 0
      shpHeaderO.boxMaxZ = 0
      shpHeaderO.boxMinM = 0
      shpHeaderO.boxMaxM = 0
      Put #14, 1, shpHeaderO  ' 100 bytes  SHP
      
      Get #14, 25, shpFlipO  'SHP file len
           temp1 = shpFlipO.p1: temp2 = shpFlipO.p2: temp3 = shpFlipO.p3: temp4 = shpFlipO.p4
           shpFlipO.p1 = temp4: shpFlipO.p2 = temp3: shpFlipO.p3 = temp2: shpFlipO.p4 = temp1
      Put #14, 25, shpFlipO
        
       ppxStart = 101
       
      
      If iD = 1 Then
         Open workspaceBASE + "05_" + fileBase + "_DOMlist.csv" For Input As #27
      Else
         Open workspaceBASE + "05_" + fileBase + "_Circ_FT.csv" For Input As #27
      End If
            
      Line Input #27, tempACC
            
       
 For j = 1 To totalNODES
 
          If iD = 1 Then
             Input #27, nodeID, xx, yy, zz, dom, nodeID, tX, tY, tZ, nn1, nn2, nn3, nn4, nn5, nn6
          Else
             Input #27, nodeID, xx, yy, tNode, tX, tY    ', dom
          End If
          
          ppx = ppxStart
          c2 = j
          tag9hex = LTrim$(Trim$(Hex(c2)))
        
          If Len(tag9hex) = 5 Then tag9hex = "000" + tag9hex
          If Len(tag9hex) = 4 Then tag9hex = "0000" + tag9hex
          If Len(tag9hex) = 3 Then tag9hex = "00000" + tag9hex
          If Len(tag9hex) = 2 Then tag9hex = "000000" + tag9hex
          If Len(tag9hex) = 1 Then tag9hex = "0000000" + tag9hex
          tag9hex1 = Val("&H" + Mid$(tag9hex, 1, 2))
          tag9hex2 = Val("&H" + Mid$(tag9hex, 3, 2))
          tag9hex3 = Val("&H" + Mid$(tag9hex, 5, 2))
          tag9hex4 = Val("&H" + Mid$(tag9hex, 7, 2))
        
          shpPointsX.recNum = Chr$(tag9hex1) + Chr$(tag9hex2) + Chr$(tag9hex3) + Chr$(tag9hex4)
          shpPointsX.contentLen = Chr$(0) + Chr$(0) + Chr$(0) + Chr$(40)

          shpPointsX.ShapeType = 3
          shpPointsX.boxX1 = xx - 10  'utmxMin
          shpPointsX.boxY1 = yy - 10  'utmyMin
          shpPointsX.boxX2 = xx + 10 'utmxMax
          shpPointsX.boxY2 = yy + 10  'utmyMax
          
          shpPointsX.NumParts = 1 'Counter
          shpPointsX.NumPoints = 2 'vertices
          Put #14, ppx, shpPointsX   ' sh

          ppx = ppx + 56    '157 ' start point for x,y pairs
       
          shpPointsV.boxX1 = xx
          shpPointsV.boxY1 = yy
      
          Put #14, ppx, shpPointsV
          ppx = ppx + 16
       
          shpPointsV.boxX1 = tX
          shpPointsV.boxY1 = tY
          
          Put #14, ppx, shpPointsV
          ppx = ppx + 16
          ppxStart = ppx
   
      

   Next j
     Close #27

      
   ' *********************************
   ' .shx file
      
     Dim shxHeaderO As shxHeaderVERTS
      
     shpHeaderO.header = Chr$(0) + Chr$(0) + Chr$(39) + Chr$(10) + Chr$(0) + Chr$(0) _
                       + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) _
                       + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) _
                       + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0) + Chr$(0)
     shpHeaderO.filelen1 = (100 + totalNODES * 8) / 2
     
     'shpHeaderO.filelen1 = (100 + 2 * 8) / 2
     shpHeaderO.version = 1000
     shpHeaderO.ShapeType = 3
     shpHeaderO.boxMinX = utmxMin
     shpHeaderO.boxMinY = utmyMin
     shpHeaderO.boxMaxX = utmxMax
     shpHeaderO.boxMaxY = utmyMax

     shpHeaderO.boxMinZ = 0
     shpHeaderO.boxMaxZ = 0
     shpHeaderO.boxMinM = 0
     shpHeaderO.boxMaxM = 0
     
     Put #15, 1, shpHeaderO  ' 100 bytes  SHX
     
     Get #15, 25, shpFlipO  'SHP
         temp1 = shpFlipO.p1: temp2 = shpFlipO.p2: temp3 = shpFlipO.p3: temp4 = shpFlipO.p4
         shpFlipO.p1 = temp4: shpFlipO.p2 = temp3: shpFlipO.p3 = temp2: shpFlipO.p4 = temp1
     Put #15, 25, shpFlipO
   
     ppy = 101
     

     For i = 1 To totalNODES ' totallast
         
         c2 = 50 + (i - 1) * 44
         tag9hex = Trim$(Hex(c2))
         
         If Len(tag9hex) = 8 Then tag9hex = "" + tag9hex
         If Len(tag9hex) = 7 Then tag9hex = "0" + tag9hex
         If Len(tag9hex) = 6 Then tag9hex = "00" + tag9hex
         If Len(tag9hex) = 5 Then tag9hex = "000" + tag9hex
         If Len(tag9hex) = 4 Then tag9hex = "0000" + tag9hex
         If Len(tag9hex) = 3 Then tag9hex = "00000" + tag9hex
         If Len(tag9hex) = 2 Then tag9hex = "000000" + tag9hex
         tag9hex1 = Val("&H" + Mid$(tag9hex, 1, 2))
         tag9hex2 = Val("&H" + Mid$(tag9hex, 3, 2))
         tag9hex3 = Val("&H" + Mid$(tag9hex, 5, 2))
         tag9hex4 = Val("&H" + Mid$(tag9hex, 7, 2))
         
         shxHeaderO.Offset = Chr$(tag9hex1) + Chr$(tag9hex2) + Chr$(tag9hex3) + Chr$(tag9hex4)

       
       c2 = 40
       tag9hex = Trim$(Hex(c2))
         If Len(tag9hex) = 6 Then tag9hex = "" + tag9hex
         If Len(tag9hex) = 5 Then tag9hex = "0" + tag9hex
         If Len(tag9hex) = 4 Then tag9hex = "00" + tag9hex
         If Len(tag9hex) = 3 Then tag9hex = "000" + tag9hex
         If Len(tag9hex) = 2 Then tag9hex = "0000" + tag9hex
         tag9hex1 = Val("&H" + Mid$(tag9hex, 1, 2))
         tag9hex2 = Val("&H" + Mid$(tag9hex, 3, 2))
         tag9hex3 = Val("&H" + Mid$(tag9hex, 5, 2))
         shxHeaderO.content = Chr$(0) + Chr$(tag9hex1) + Chr$(tag9hex2) + Chr$(tag9hex3)
       Put #15, ppy, shxHeaderO
       ppy = ppy + 8
     Next i
     
   Close #13
   Close #14
   Close #15
   

End Sub



Public Sub z_Load_Boundaries()


'' ***********************************************************
'' load the v0 boundary vertices into a rivers() array

   shapefile1 = workspaceMAIN + fileBase + "_v0_outside.shp"
   shapefile2 = workspaceMAIN + fileBase + "_v0_inside.shp"
   shapefile3 = workspaceSHED + fileBase + "_v0.shp"
   vertexID = 1

   Call LoadShapeBoundary(3)
   Call UpdateLog("... total boundary points ..." + Format(totalRIVER, "0"))
   totalLAST = totalcells

   assistID = 0
   
   
'' ***********************************************************
'' Slice up the totalcells into 10 smaller arrays to make the cell finds quicker
   
   ReDim hlist00(Int(totalLAST / 8)) As hexs
   ReDim hlist01(Int(totalLAST / 8)) As hexs
   ReDim hlist02(Int(totalLAST / 8)) As hexs
   ReDim hlist03(Int(totalLAST / 8)) As hexs
   ReDim hlist04(Int(totalLAST / 8)) As hexs
   ReDim hlist05(Int(totalLAST / 8)) As hexs
   ReDim hlist06(Int(totalLAST / 8)) As hexs
   ReDim hlist07(Int(totalLAST / 8)) As hexs
   ReDim hlist08(Int(totalLAST / 8)) As hexs
   ReDim hlist09(Int(totalLAST / 6)) As hexs
   
 
'' ***********************************************************
'' For every 10th x,y point in the boundary, find the hexID
'' by using the hex16ID to lessen the searching
  
   
   Open workspaceBASE + "03_" + fileBase + "_Cell_List.csv" For Output As #200
   Print #200, "AssitID, vertex, nodeID, Hex16, cx, cy"

   For i = 1 To totalLAST
     
     Get #4, i, NodesAAT
     
     Select Case Mid$(NodesAAT.hexID16, 16, 1)
        Case Is = "0": hcount00 = hcount00 + 1: hlist00(hcount00).NodeID_From = NodesAAT.nodeID:  hlist00(hcount00).hexID16x = NodesAAT.hexID16
        Case Is = "1": hcount01 = hcount01 + 1: hlist01(hcount01).NodeID_From = NodesAAT.nodeID:  hlist01(hcount01).hexID16x = NodesAAT.hexID16
        Case Is = "2": hcount02 = hcount02 + 1: hlist02(hcount02).NodeID_From = NodesAAT.nodeID:  hlist02(hcount02).hexID16x = NodesAAT.hexID16
        Case Is = "3": hcount03 = hcount03 + 1: hlist03(hcount03).NodeID_From = NodesAAT.nodeID:  hlist03(hcount03).hexID16x = NodesAAT.hexID16
        Case Is = "4": hcount04 = hcount04 + 1: hlist04(hcount04).NodeID_From = NodesAAT.nodeID:  hlist04(hcount04).hexID16x = NodesAAT.hexID16
        Case Is = "5": hcount05 = hcount05 + 1: hlist05(hcount05).NodeID_From = NodesAAT.nodeID:  hlist05(hcount05).hexID16x = NodesAAT.hexID16
        Case Is = "6": hcount06 = hcount06 + 1: hlist06(hcount06).NodeID_From = NodesAAT.nodeID:  hlist06(hcount06).hexID16x = NodesAAT.hexID16
        Case Is = "7": hcount07 = hcount07 + 1: hlist07(hcount07).NodeID_From = NodesAAT.nodeID:  hlist07(hcount07).hexID16x = NodesAAT.hexID16
        Case Is = "8": hcount08 = hcount08 + 1: hlist08(hcount08).NodeID_From = NodesAAT.nodeID:  hlist08(hcount08).hexID16x = NodesAAT.hexID16
        Case Is = "9": hcount09 = hcount09 + 1: hlist09(hcount09).NodeID_From = NodesAAT.nodeID:  hlist09(hcount09).hexID16x = NodesAAT.hexID16
     End Select
   Next i

 ' Call UpdateLog(" ... hcount00 = " + Format(hcount00, "0"))
 ' Call UpdateLog(" ... hcount01 = " + Format(hcount01, "0"))
 ' Call UpdateLog(" ... hcount02 = " + Format(hcount02, "0"))
 ' Call UpdateLog(" ... hcount03 = " + Format(hcount03, "0"))
 ' Call UpdateLog(" ... hcount04 = " + Format(hcount04, "0"))
 ' Call UpdateLog(" ... hcount05 = " + Format(hcount05, "0"))
 ' Call UpdateLog(" ... hcount06 = " + Format(hcount06, "0"))
 ' Call UpdateLog(" ... hcount07 = " + Format(hcount07, "0"))
 ' Call UpdateLog(" ... hcount08 = " + Format(hcount08, "0"))
 ' Call UpdateLog(" ... hcount09 = " + Format(hcount09, "0"))




   Call UpdateLog("... FindHex cells along the geometry of the boundary points ...")
 
  Call UpdateLog("... totalRIVER = " + Format(totalRIVER, "0"))
 
  For k = 1 To totalRIVER Step 1
 
  
 
    Call FindHex(river(k).pointx, river(k).pointy)
   
    Select Case Mid$(hexID16xx, 16, 1)

        Case Is = "0"
              For i = 1 To hcount00
             If hexID16xx = hlist00(i).hexID16x Then
                    HexID = hlist00(i).NodeID_From
               GoTo nextR
             End If
           Next i
           
        Case Is = "1"
              For i = 1 To hcount01
             If hexID16xx = hlist01(i).hexID16x Then
                    HexID = hlist01(i).NodeID_From
                 GoTo nextR
             End If
             Next i
             
        Case Is = "2"
              For i = 1 To hcount02
             If hexID16xx = hlist02(i).hexID16x Then
                    HexID = hlist02(i).NodeID_From
                 GoTo nextR
             End If
             Next i
             
        Case Is = "3"
              For i = 1 To hcount03
             If hexID16xx = hlist03(i).hexID16x Then
                    HexID = hlist03(i).NodeID_From
                 GoTo nextR
             End If
             Next i
             
        Case Is = "4"
              For i = 1 To hcount04
             If hexID16xx = hlist04(i).hexID16x Then
                    HexID = hlist04(i).NodeID_From
                 GoTo nextR
             End If
             Next i
             
        Case Is = "5"
              For i = 1 To hcount05
             If hexID16xx = hlist05(i).hexID16x Then
                    HexID = hlist05(i).NodeID_From
                 GoTo nextR
             End If
             Next i
             
        Case Is = "6"
              For i = 1 To hcount06
             If hexID16xx = hlist06(i).hexID16x Then
                    HexID = hlist06(i).NodeID_From
                 GoTo nextR
             End If
             Next i
             
        Case Is = "7"
              For i = 1 To hcount07
             If hexID16xx = hlist07(i).hexID16x Then
                    HexID = hlist07(i).NodeID_From
                 GoTo nextR
             End If
             Next i
        Case Is = "8"
              For i = 1 To hcount08
             If hexID16xx = hlist08(i).hexID16x Then
                    HexID = hlist08(i).NodeID_From
                 GoTo nextR
             End If
             Next i
        Case Is = "9"
              For i = 1 To hcount09
             If hexID16xx = hlist09(i).hexID16x Then
                    HexID = hlist09(i).NodeID_From
                 GoTo nextR
             End If
             Next i
             
        End Select
 
nextR:
     '   Call UpdateLog(" ... k = " + Format(k, "0 ") + Format(HexID, "0 ") + hexID16xx)

             river(k).hexID16x = hexID16xx
             river(k).HexID = HexID
             
   Next k
   

   
   centerx = (utmxMax + utmxMin) / 2
   centery = (utmyMax + utmyMin) / 2
   
   Call FindHex(centerx, centery)
   
    Select Case Mid$(hexID16xx, 16, 1)
        
        Case Is = "0"
              For i = 1 To hcount00
             If hexID16xx = hlist00(i).hexID16x Then
                    HexID = hlist00(i).NodeID_From
               GoTo nextRx
             End If
           Next i
        Case Is = "1"
              For i = 1 To hcount01
             If hexID16xx = hlist01(i).hexID16x Then
                    HexID = hlist01(i).NodeID_From
                 GoTo nextRx
             End If
             Next i
        Case Is = "2"
              For i = 1 To hcount02
             If hexID16xx = hlist02(i).hexID16x Then
                    HexID = hlist02(i).NodeID_From
                 GoTo nextRx
             End If
             Next i
        Case Is = "3"
              For i = 1 To hcount03
             If hexID16xx = hlist03(i).hexID16x Then
                    HexID = hlist03(i).NodeID_From
                 GoTo nextRx
             End If
             Next i
        Case Is = "4"
              For i = 1 To hcount04
             If hexID16xx = hlist04(i).hexID16x Then
                    HexID = hlist04(i).NodeID_From
                 GoTo nextRx
             End If
             Next i
        Case Is = "5"
              For i = 1 To hcount05
             If hexID16xx = hlist05(i).hexID16x Then
                    HexID = hlist05(i).NodeID_From
                 GoTo nextRx
             End If
             Next i
        Case Is = "6"
              For i = 1 To hcount06
             If hexID16xx = hlist06(i).hexID16x Then
                    HexID = hlist06(i).NodeID_From
                 GoTo nextRx
             End If
             Next i
        Case Is = "7"
              For i = 1 To hcount07
             If hexID16xx = hlist07(i).hexID16x Then
                    HexID = hlist07(i).NodeID_From
                 GoTo nextRx
             End If
             Next i
        Case Is = "8"
              For i = 1 To hcount08
             If hexID16xx = hlist08(i).hexID16x Then
                    HexID = hlist08(i).NodeID_From
                 GoTo nextRx
             End If
             Next i
        Case Is = "9"
              For i = 1 To hcount09
             If hexID16xx = hlist09(i).hexID16x Then
                    HexID = hlist09(i).NodeID_From
                 GoTo nextRx
             End If
             Next i
        End Select
 
nextRx:
      
  
    Call UpdateLog("... center  xy ... " + Format(centerx, "0.0") + ", " + Format(centery, "0.0"))
    Call UpdateLog("... center cell ... " + Format(HexID, "00000000"))
   
        adjfile = workspaceBASE + "_" + fileBase + "_Meta.csv"
        Open adjfile For Append As #277
        Print #277, "CEN " + Format(HexID, "00000000")
        Close #277
        

  j = 0
  For k = 1 To totalRIVER Step 1
      
    ' If river(k).HexID <> 0 Then
      
       '' Call findSourceHEX(k, river(k).HexID)
        
        
      Get #1, river(k).HexID, NodesXYZ
      Get #4, river(k).HexID, NodesAAT

          river(k).HexID = NodesAAT.nodeID
       river(k).hexID16x = NodesAAT.hexID16
      river(k).FromNodeX = NodesXYZ.cx
      river(k).FromNodeY = NodesXYZ.cy
        
        
        If river(k).HexID <> river(k - 1).HexID Then
           j = j + 1
           Print #200, Format(river(k).assistID, "0"); ", "; Format(j, "00000"); ", "; Format(river(k).HexID, "00000000"); ", "; river(k).hexID16x; ", "; Format(river(k).FromNodeX, "0.0000"); ", "; Format(river(k).FromNodeY, "0.0000")
        Else
           j = j + 1
           Print #200, Format(river(k).assistID, "  0"); ", "; Format(j, "00000"); ", "; Format(river(k).HexID, "00000000"); ", "; river(k).hexID16x; ", "; Format(river(k).FromNodeX, "0.0000"); ", "; Format(river(k).FromNodeY, "0.0000")
        
        End If
        
    '  End If
  Next k
  
  Call UpdateLog("... processed boundary cells ... " + Format(j, "0"))
 

End Sub

Private Sub ShedSelect_Click()



    AOIfile = Trim(ShedSelect.FileName)
    fileBase = Mid$(AOIfile, 1, 4)
    hectares = 400

    
  workspace = "C:\Albers10k2m\SFM_" + fileBase

  workspaceBASE = workspace + "\0_Base\"
  workspaceMAIN = workspace + "\1_Main\"
    

   logFILE = workspaceBASE + "_" + fileBase + "_Log.csv"
    
    Open logFILE For Append As #177
    Print #177, ""
    Close #177
    
   Call UpdateLog("Boundary for: " + AOIfile)




End Sub
Public Sub LoadShapeBoundary(assistID)

   utmxMin = 99999999
   utmxMax = 0
   utmyMin = 99999999
   utmyMax = 0
     
    Close #10
    
    If assistID = 1 Then
      Open shapefile1 For Binary As #10  ' outside
      Call UpdateLog("... boundary ..." + Mid$(shapefile1, 30, 15))
    End If
    
    If assistID = 2 Then
      Open shapefile2 For Binary As #10  ' inside
      Call UpdateLog("... boundary ..." + Mid$(shapefile2, 30, 15))
    End If
    
    If assistID = 3 Then
      Open shapefile3 For Binary As #10  ' center
      Call UpdateLog("... boundary ..." + Mid$(shapefile3, 30, 15))
    End If
  
    
    Get #10, , aa1
    filelen_a = Asc(Mid$(aa1.filelen1, 4, 1)) + Asc(Mid$(aa1.filelen1, 3, 1)) * CLng(256) + Asc(Mid$(aa1.filelen1, 2, 1)) * CLng(65536) + Asc(Mid$(aa1.filelen1, 1, 1)) * CLng(16777216)
    'pnt = 0
River1:
     're-read shape to Draw lines
      Get #10, , pp1
      Get #10, , ff1
        numparts1 = ff1.NumParts
        numpoints1 = ff1.NumPoints
        
   
        ''Print #30, Format(assistID, "00") + ", "; Format(numpoints1, "000") + ", 99, 99"
        
         If numpoints1 > 50000 Or numparts1 > 50000 Then
           GoTo ReadRivers
         End If
         
         For j = 1 To numparts1
           Get #10, , gg1
         Next j
           
         For k = 1 To numpoints1
           Get #10, , hh1
             pnt = pnt + 1
             river(pnt).pointx = hh1.pointx
             river(pnt).pointy = hh1.pointy
             river(pnt).assistID = assistID
             river(pnt).vertexID = vertexID
        
             vertexID = vertexID + 1
             ''Print #30, Format(river(pnt).assistID, "00") + ", "; Format(river(pnt).vertexID, "0000") + ", " + Format(river(pnt).pointx, "0.0") + ", " + Format(river(pnt).pointy, "0.0")
          
             If river(pnt).pointx > utmxMax Then utmxMax = river(pnt).pointx
             If river(pnt).pointy > utmyMax Then utmyMax = river(pnt).pointy
             If river(pnt).pointx < utmxMin Then utmxMin = river(pnt).pointx
             If river(pnt).pointy < utmyMin Then utmyMin = river(pnt).pointy

          
          Next k
          
      filepos = Seek(10)
        
      If filepos + 2 < filelen_a * 2 Then
        GoTo River1
      End If
      
      Close #10
       
ReadRivers:
      totalRIVER = pnt
      
' find hex for the first point in river


End Sub


Private Sub UpdateLog(task$)

  Open logFILE For Append As #177
    
      Print #177, Format(Now, "YYYY-MM-DD HH:MM:SS  "); "SFM_pt04 BoundCirc "; version; " "; fileBase + "_" + Format(hectares, "000") + Format(Timer - LastTime, " 000.00  "); task$
    
    LastTime = Timer
   
  Close #177


End Sub



Private Sub findSourceHEX(RivPT, HexID)

'distID = 9999999
'lowestDIST = 99999


      Get #1, HexID, NodesXYZ
     '' Get #2, HexID, NodesFT
     '' Get #3, HexID, NodesADJ
      Get #4, HexID, NodesAAT

          river(RivPT).HexID = NodesAAT.nodeID
       river(RivPT).hexID16x = NodesAAT.hexID16
      river(RivPT).FromNodeX = NodesXYZ.cx
      river(RivPT).FromNodeY = NodesXYZ.cy
   '     river(RivPT).NodeID1 = NodesADJ.n1
   '     river(RivPT).NodeID2 = NodesADJ.n2
   '     river(RivPT).NodeID3 = NodesADJ.n3
   '     river(RivPT).NodeID4 = NodesADJ.n4
   '     river(RivPT).NodeID5 = NodesADJ.n5
   '     river(RivPT).NodeID6 = NodesADJ.n6


End Sub

Private Function getAD(pt1x, pt1y, pt2x, pt2y, pt3x, pt3y)

If (pt2x - pt3x = 0 And pt2y - pt3y = 0) Then
  getAD = 0
Else
  getAD = Abs(((pt1x * (pt2y - pt3y) + pt2x * (pt3y - pt1y) + pt3x * (pt1y - pt2y))) / (((pt2x - pt3x) ^ 2 + (pt2y - pt3y) ^ 2) ^ 0.5))
End If


End Function


     
Sub Albers2Geog(albXtemp#, albY#)
    

    'BC Albers
    angle1# = 50# * pi# / 180#     'parallel 1
    angle2# = 58.5 * pi# / 180#    'parallel 2
    angle3# = 45# * pi# / 180#     'parallel origin
    angle4# = -126#               'longitude origin
   
    
    a# = 6378137#
    e2# = 2# * (1# / 298.257223563) - (1# / 298.257223563) ^ 2#   ' wgs84
    e1# = e2# ^ 0.5   'e1# = 0.081819218048345
    albX# = albXtemp# - 1000000


    m1# = Cos(angle1#) / ((1# - e2# * (Sin(angle1#) ^ 2#)) ^ 0.5)
    m2# = Cos(angle2#) / ((1# - e2# * (Sin(angle2#) ^ 2#)) ^ 0.5)
    q1# = (1# - e2#) * (Sin(angle1#) / (1# - e2# * Sin(angle1#) ^ 2#) - ((1# / (2# * e1#)) * Log((1# - e1# * Sin(angle1#)) / (1# + e1# * Sin(angle1#)))))
    q2# = (1# - e2#) * (Sin(angle2#) / (1# - e2# * Sin(angle2#) ^ 2#) - ((1# / (2# * e1#)) * Log((1# - e1# * Sin(angle2#)) / (1# + e1# * Sin(angle2#)))))
    q0# = (1# - e2#) * (Sin(angle3#) / (1# - e2# * Sin(angle3#) ^ 2#) - ((1# / (2# * e1#)) * Log((1# - e1# * Sin(angle3#)) / (1# + e1# * Sin(angle3#)))))
    n# = (m1# ^ 2# - m2# ^ 2#) / (q2# - q1#)
    c# = m1# ^ 2# + n# * q1#
    p0# = (a# * ((c# - n# * q0#)) ^ 0.5) / n#

    p# = (albX# ^ 2# + (p0# - albY#) ^ 2#) ^ 0.5
    q# = (c# - p# ^ 2# * n# ^ 2# / a# ^ 2#) / n#
    theta# = Atn(albX# / (p0# - albY#)) * 180# / pi#
    
    NewLong = angle4# + theta# / n#
    
    Xm# = q# / (1# - ((1# - e2#) / (2# * e1#)) * Log((1# - e1#) / (1# + e1#)))
    Ba# = Atn(Xm# / (-Xm# * Xm# + 1#) ^ 0.5) * 180# / pi#
    series1# = ((e2# / 3# + 31# * e2# * e2# / 180# + 517# * e2# * e2# * e2# / 5040#) * Sin(2# * Ba# * pi# / 180#) + _
                         (23# * e2# * e2# / 360# + 251# * e2# * e2# * e2# / 3780#) * Sin(4# * Ba# * pi# / 180#)) * 180# / pi#
    NewLat = Ba# + series1#
   

End Sub

Public Sub Albers(al#, tt#) ' required for opti

'999610.609467443

    laty# = tt#
    lonx# = al#
    a# = 6378137#
    e2# = 2# * (1# / 298.257) - (1# / 298.257) ^ 2# ' nad83
    ep2# = e2# / (1# - e2#)

    ' BC Albers settings
    angle1# = 50# * pi# / 180#  'parallel 1
    angle2# = 58.5 * pi# / 180#   'parallel 2
    angle3# = 45 * pi# / 180#     'parallel origin
    angle4# = -126      'longitude origin
    offsetX = 1000000
    offsety = 0
  
    laty# = laty# * pi# / 180#  ' convert to rad
    m1# = Cos(angle1#) / ((1# - e2# * (Sin(angle1#) ^ 2#)) ^ 0.5)
    m2# = Cos(angle2#) / ((1# - e2# * (Sin(angle2#) ^ 2#)) ^ 0.5)
    q1# = (1# - e2#) * (Sin(angle1#) / (1# - e2# * Sin(angle1#) ^ 2#) - ((1# / (2# * e#)) * Log((1# - e# * Sin(angle1#)) / (1# + e# * Sin(angle1#)))))
    q2# = (1# - e2#) * (Sin(angle2#) / (1# - e2# * Sin(angle2#) ^ 2#) - ((1# / (2# * e#)) * Log((1# - e# * Sin(angle2#)) / (1# + e# * Sin(angle2#)))))
    q0# = (1# - e2#) * (Sin(angle3#) / (1# - e2# * Sin(angle3#) ^ 2#) - ((1# / (2# * e#)) * Log((1# - e# * Sin(angle3#)) / (1# + e# * Sin(angle3#)))))
    n# = (m1# ^ 2# - m2# ^ 2#) / (q2# - q1#)
    c# = m1# ^ 2# + n# * q1#
    p0# = (a# * ((c# - n# * q0#)) ^ 0.5) / n#
    q# = (1# - e2#) * (Sin(laty#) / (1# - e2# * Sin(laty#) ^ 2#) - ((1# / (2# * e#)) * Log((1# - e# * Sin(laty#)) / (1# + e# * Sin(laty#)))))
    p# = (a# * ((c# - n# * q#)) ^ 0.5) / n#
    theta# = n# * (lonx# - angle4#) * pi# / 180#
    albersX = p# * Sin(theta#) + offsetX
    albersY = (p0# - p# * Cos(theta#)) + offsety
End Sub


Private Sub ExitApp_Click()

If Len(logFILE) > 0 Then
   Call UpdateLog("Exit ... time = " + Format(Timer - StartTime, "000.0") + " sec [" + Format((Timer - StartTime) / 60, "0.0") + " min]")
End If

Close
End
End Sub



Public Sub FindInside(queryX, queryY)

         albersX# = queryX
         albersY# = queryY
          found = 0
          
          For jj = 1 To totalRIVER - 1
            If intersect(centerx, centery, albersX#, albersY#, river(jj).pointx, river(jj).pointy, river(jj + 1).pointx, river(jj + 1).pointy) = True Then
              found = found + 1
            End If
          Next jj

          If found = 1 Or found = 3 Or found = 5 Or found = 7 Or found = 9 Or found = 11 Then
             InsideCELL = 0
          Else
             InsideCELL = 1
          End If

End Sub

Function intersect(x10#, y10#, x20#, y20#, x30#, y30#, x40#, y40#)

  If x10 = x20 Then x10 = x10 + 0.1  'trap for near vertical line in calcs
  If x40 = x30 Then x30 = x30 + 0.1  'trap for near vertical line in calcs  v4.05  and 0# added

  m10 = (y20 - y10) / (x20 - x10)
  b10 = y10 - (m10 * x10)

  m20 = (y40 - y30) / (x40 - x30)
  b20 = y30 - (m20 * x30)

  If m10 - m20 <> 0# Then  ' two or the same lines
    x50 = (b20 - b10) / (m10 - m20)
    y50 = m10 * x50 + b10
  Else
    x50 = 0#
    y50 = m10 * x50 + b10
  End If

  If ((x50 >= x30 And x50 <= x40) Or (x50 >= x40 And x50 <= x30)) And ((x50 >= x10 And x50 <= x20) Or (x50 >= x20 And x50 <= x10)) Then
    intersect = True
  Else
    intersect = False
  End If

skiptest:


End Function




Function FindHex(albersX0new, albersY0new)

sizex = 1
sizey = 1
gridID = 0

Erase Hexagons()

  Call Albers(startX, startY)
  AlbersX0 = albersX
  AlbersY0 = albersY

   deltaX = albersX0new - AlbersX0
   deltaY = albersY0new - AlbersY0
   ticX = (Int(deltaX / xWidth2))
   ticY = (Int(deltaY / yheight2))
     
   If (ticY / 2) = Int(ticY / 2) Then
      ticY = ticY
   Else
      ticY = ticY - 1#
   End If
 
   ticXlow = ticX - 2  '8# * sizeX
   ticXhigh = ticX + 4  '8# * sizeX
   
 ' ticYlow = -3# * sizey
 '  ticYhigh = 5# * sizey
 
   
  If ticY > 0 Then
      ticYlow = -2# * sizey
      ticYhigh = 6# * sizey
   Else
      ticYlow = -4# * sizey
      ticYhigh = 4# * sizey
   End If

AlbersX0 = AlbersX0 + ticX * radiusI
AlbersY0 = AlbersY0 + ticY * yheight2

    For iy = ticYlow To ticYhigh Step 2
      For ix = ticXlow To ticXhigh Step 2
        tempx = AlbersX0 + (ix * radiusI)
        tempy = AlbersY0 + (iy * yheight2)
        gridID = gridID + 1
         Hexagons(gridID).HexID = gridID
         Hexagons(gridID).xAlb0 = tempx
         Hexagons(gridID).yAlb0 = tempy
      '   Call Albers2Geog(tempx, tempy)
      '   Hexagons(gridID).xLon0 = NewLong
      '   Hexagons(gridID).yLat0 = NewLat
       Next ix
     Next iy
  
     For iy = ticYlow + 1 To ticYhigh Step 2
       For ix = ticXlow - 1 To ticXhigh Step 2
         tempx = AlbersX0 + (ix * radiusI)
         tempy = AlbersY0 + (iy * yheight2)
         gridID = gridID + 1
         Hexagons(gridID).HexID = gridID
         Hexagons(gridID).xAlb0 = tempx
         Hexagons(gridID).yAlb0 = tempy
      '   Call Albers2Geog(tempx, tempy)
      '   Hexagons(gridID).xLon0 = NewLong
      '   Hexagons(gridID).yLat0 = NewLat
       Next ix
     Next iy


  
j = 0
 
jj = 0

dist = 99999
totalHEX = gridID

For j = 1 To totalHEX
     Hexagons(j).dist = ((Hexagons(j).xAlb0 - albersX0new) ^ 2 + (Hexagons(j).yAlb0 - albersY0new) ^ 2) ^ 0.5
     
     If Hexagons(j).dist < dist Then
        lowestID = j
        dist = Hexagons(j).dist
     End If
     
 Next j
 
      Call Albers2Geog(Hexagons(lowestID).xAlb0, Hexagons(lowestID).yAlb0)
     Hexagons(lowestID).xLon0 = NewLong
     Hexagons(lowestID).yLat0 = NewLat
 
     part1x = Mid$(Str(Hexagons(lowestID).yLat0), 2, 2) + Mid$(Str(Hexagons(lowestID).yLat0), 5, 6)
     part2x = Mid$(Str(Hexagons(lowestID).xLon0), 3, 2) + Mid$(Str(Hexagons(lowestID).xLon0), 6, 6)
     Hexagons(lowestID).hexID16x = part1x + part2x
 
     hexID16xx = Hexagons(lowestID).hexID16x

 
done:
 
 

End Function


