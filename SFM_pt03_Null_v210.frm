VERSION 5.00
Begin VB.Form Form1 
   ClientHeight    =   5295
   ClientLeft      =   120
   ClientTop       =   570
   ClientWidth     =   8130
   LinkTopic       =   "Form1"
   ScaleHeight     =   5295
   ScaleWidth      =   8130
   Visible         =   0   'False
   Begin VB.CommandButton Command2 
      BackColor       =   &H0080FF80&
      Caption         =   "Exit"
      Height          =   615
      Left            =   1560
      Style           =   1  'Graphical
      TabIndex        =   3
      Top             =   4320
      Width           =   1095
   End
   Begin VB.CommandButton RunAll 
      BackColor       =   &H0080FF80&
      Caption         =   "Run"
      Height          =   615
      Left            =   360
      Style           =   1  'Graphical
      TabIndex        =   2
      Top             =   4320
      Width           =   1095
   End
   Begin VB.FileListBox ShedSelect 
      Appearance      =   0  'Flat
      Height          =   3150
      Left            =   360
      Pattern         =   "*.shp"
      TabIndex        =   1
      Top             =   960
      Width           =   2295
   End
   Begin VB.Frame Frame1 
      Caption         =   "Meta file findings "
      BeginProperty Font 
         Name            =   "MS Sans Serif"
         Size            =   8.25
         Charset         =   0
         Weight          =   700
         Underline       =   0   'False
         Italic          =   0   'False
         Strikethrough   =   0   'False
      EndProperty
      ForeColor       =   &H00008000&
      Height          =   3975
      Left            =   2880
      TabIndex        =   0
      Top             =   960
      Width           =   4815
      Begin VB.CheckBox Check1 
         Caption         =   "Fill all Nulls with TRIM"
         Height          =   375
         Left            =   360
         TabIndex        =   5
         Top             =   480
         Width           =   3495
      End
   End
   Begin VB.Label Label1 
      Alignment       =   2  'Center
      BackColor       =   &H00C0E0FF&
      Caption         =   "< xyzw >"
      BeginProperty Font 
         Name            =   "MS Sans Serif"
         Size            =   13.5
         Charset         =   0
         Weight          =   400
         Underline       =   0   'False
         Italic          =   0   'False
         Strikethrough   =   0   'False
      EndProperty
      Height          =   495
      Left            =   240
      TabIndex        =   4
      Top             =   240
      Width           =   7455
   End
End
Attribute VB_Name = "Form1"
Attribute VB_GlobalNameSpace = False
Attribute VB_Creatable = False
Attribute VB_PredeclaredId = True
Attribute VB_Exposed = False
Option Explicit

Private Sub Form_Load()

' v202 ... read meta
' v203 ... add trim read for the range trim
' v204 ... Null fills override with TRIM
' v208 ... commandline / annotated

' v209 ... SFM pt3 Null Fills  Aug 23 / OCt 4  All Nodes BIN done
'      ... LDR not confirmed on BRID
' v210 ... final clean up prior to Python conversion / Dec 09 2026

  Randomize Timer:   starttime = Timer: lasttime = Timer

'*****************************************************************************************
'*****************************************************************************************
'*****************************************************************************************
'*****************************************************************************************
'**
'** This application populates the NodesXYZ bin with elevations from TRIM or old LIDAR
'** The MasterHEX.bin (created in part 2) carries over just to populate the NodesXXX files.
'** The .BAS and .FRM have been cleaned up to only keep the relavent content.



'** IMPORTANT pt2 change pleae :)
'** The masterHEX bin procduced in PT2 contains 119 bytes (as per type masterHEX2).
'** It needs to change in PT2 to the masterHEXshort content (83 bytes)


'Dim sCommandLine() As String
'  sCommandLine = Split(Command$)
'  fileBase = sCommandLine(0)

 '' fileBase = "BRID"
 '' fileBase = "WOLF"
 '' fileBase = "LSIK"

    fileBase = "CARP"

  hectares = 400
  version = "v210"

  workspace = "C:\Albers10k2m\SFM_" + fileBase
  workspaceBASE = workspace + "\0_Base\"
  workspaceMAIN = workspace + "\1_Main\"
  workspaceTEMP = workspace + "\9_Temp\"
  
  workspaceROOT = "C:\Albers10k2m\"
  workspaceSHED = "C:\Albers10k2m\FWA_Watersheds\"
  workspaceREQ = workspaceROOT + "required\"
  workspaceDEMS = workspace + "\_NEW\"
  workspaceOLD = workspace + "\_OLD\"
  workspaceTRM = workspace + "\_TRM\"
  
  logFILE = workspaceBASE + "_" + fileBase + "_Log.csv"
    Open logFILE For Append As #177
    Print #177, ""
    Close #177
    Call UpdateLog("Fill Nulls " + fileBase)
  

  Call MakeBINs    ' create and popuated the 4 NODES bins from MasterHEX'

  Call MakeLists   ' read in MapListFULL and meta to determin what and where filling is required
  
  Call ProcessMaps ' 5 sections to push through all the data
  

  Call UpdateLog("... Clean temp/old files")
  
  f3 = workspaceBASE + "04_" + fileBase + "_MasterNULL.bin": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f3) Then fso.deleteFile (f3)
  f3 = workspaceBASE + "04_" + fileBase + "_MasterFILLED.csv": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f3) Then fso.deleteFile (f3)
  f3 = workspaceBASE + "04_" + fileBase + "_MasterNEW.bin": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f3) Then fso.deleteFile (f3)
  f3 = workspaceBASE + "04_" + fileBase + "_MasterNEW.csv": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f3) Then fso.deleteFile (f3)
  f3 = workspaceBASE + "04_" + fileBase + "_MasterLIDAR_L.csv": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f3) Then fso.deleteFile (f3)
  f3 = workspaceBASE + "04_" + fileBase + "_MasterLIDAR_T.csv": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f3) Then fso.deleteFile (f3)
  f3 = workspaceBASE + "04_" + fileBase + "_MasterLIDAR_L_out.csv": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f3) Then fso.deleteFile (f3)
  f3 = workspaceBASE + "04_" + fileBase + "_MasterLIDAR_T_out.csv": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f3) Then fso.deleteFile (f3)
  f3 = workspaceBASE + "02_" + fileBase + "_Master4infill.csv": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f3) Then fso.deleteFile (f3)
  f3 = workspaceBASE + "00_" + fileBase + "_NodesTEMP.bin": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f3) Then fso.deleteFile (f3)

  f3 = workspaceBASE + "05_" + fileBase + "_DOMlist.csv"
  f4 = workspaceTEMP + "05_" + fileBase + "_DOMlist.csv"
  Set fso = CreateObject("Scripting.FileSystemObject")
  If fso.fileexists(f3) Then fso.moveFile f3, f4
  
  f3 = workspaceBASE + "02_" + fileBase + "_MasterNULL.csv"
  f4 = workspaceTEMP + "02_" + fileBase + "_MasterNULL.csv"
  Set fso = CreateObject("Scripting.FileSystemObject")
  If fso.fileexists(f3) Then fso.moveFile f3, f4

  f3 = workspaceBASE + "02_" + fileBase + "_MasterEDGE.csv"
  f4 = workspaceTEMP + "02_" + fileBase + "_MasterEDGE.csv"
  Set fso = CreateObject("Scripting.FileSystemObject")
  If fso.fileexists(f3) Then fso.moveFile f3, f4

  
  Call ExitApp
  
  
End Sub


Public Sub ProcessMaps()

  lengthXYZ = Len(NodesXYZ)
  totalCELLs = FileLen(workspaceBASE + "00_" + fileBase + "_NodesXYZ.bin") / lengthXYZ
  
  Close #1:   lengthXYZ = Len(NodesXYZ):  Open workspaceBASE + "00_" + fileBase + "_NodesXYZ.bin" For Random As #1 Len = lengthXYZ
  Close #2:   lengthFT = Len(NodesFT):    Open workspaceBASE + "00_" + fileBase + "_NodesFT.bin" For Random As #2 Len = lengthFT
  Close #3:   lengthADJ = Len(NodesADJ):  Open workspaceBASE + "00_" + fileBase + "_NodesADJ.bin" For Random As #3 Len = lengthADJ
  Close #4:   lengthAAT = Len(NodesAAT):  Open workspaceBASE + "00_" + fileBase + "_NodesAAT.bin" For Random As #4 Len = lengthAAT

  ' QC file ... not required
  ' Open workspaceTEMP + "02_" + fileBase + "_NewZ_Section0.csv" For Output As #44
  '  Print #44, "ID, x, y, z"
  '  For i = 1 To totalCELLs Step 100
  '      Get #1, i, NodesXYZ
  '      Print #44, Format(NodesXYZ.nodeID, "000000000"); ", "; Format(NodesXYZ.cX, "0.0000"); ", "; Format(NodesXYZ.cY, "0.0000"); ", "; Format(NodesXYZ.ave100, "0.0000")
  '  Next i
  '  Call UpdateLog("... NewZ_Section0")
  '  Close #44

'*************************************************************************
'*************************************************************************
'*************************************************************************
'*************************************************************************
'**
'** Section 1:  Run an TRIM infill first on any blocks in
'**             the maplist sets as DEMIO=3
'**

  For i = 1 To totalMaps
    If maps(i).demIO = 3 Then
     Call ProcessFillTrimMap(i)
    End If
  Next i

  ' QC file ... not required
  ' Open workspaceTEMP + "02_" + fileBase + "_NewZ_Section1.csv" For Output As #44
  '   Print #44, "ID, x, y, z"
  '   For i = 1 To totalCELLs Step 100
  '       Get #1, i, NodesXYZ
  '       Print #44, Format(NodesXYZ.nodeID, "000000000"); ", "; Format(NodesXYZ.cX, "0.0000"); ", "; Format(NodesXYZ.cY, "0.0000"); ", "; Format(NodesXYZ.ave100, "0.0000")
  '   Next i
  '   Close #44
  '   Call UpdateLog("... NewZ_Section1 ... fill TRIM full=3")


'*************************************************************************
'*************************************************************************
'*************************************************************************
'*************************************************************************
'**
'** Section 2:  Read in NULL and Edge csv files into the Nulls array
'**
'**

Section2:

 Close #33
 Open workspaceTEMP + "02_" + fileBase + "_MasterNULL.csv" For Input As #33
 Line Input #33, tempACC
  
  ' QC file ... not required
  ' Open workspaceTEMP + "02_" + fileBase + "_Master4infill.csv" For Output As #5
  ' Print #5, "Mapfile, type, NodeID, cX, cY, aver100"
  
   Do Until EOF(33)  '' type - 0
      Input #33, mapfile, nodeID, localID, inside, k, tempACC, cX, cY, n1, n2, n3, n4, n5, n6, ave100
      
      mapNo = Val(Mid$(mapfile, 5, 3) + Mid$(mapfile, 9, 3))

      If maps(mapNo).demIO = 1 Then

         totalNulls = totalNulls + 1
      
         NullsID(nodeID).nodeID = nodeID
         NullsID(nodeID).NewZ = 0
         NullsID(nodeID).ringID = 0
         NullsID(nodeID).null = 1
       
         NullsADJ(nodeID).nodeID = nodeID
         NullsADJ(nodeID).n1 = n1
         NullsADJ(nodeID).n2 = n2
         NullsADJ(nodeID).n3 = n3
         NullsADJ(nodeID).n4 = n4
         NullsADJ(nodeID).n5 = n5
         NullsADJ(nodeID).n6 = n6

         Nulls(totalNulls) = nodeID
       
         Get #4, nodeID, NodesAAT
           NodesAAT.nodeID = nodeID
           NodesAAT.ring = 0
           NodesAAT.null = 1
           NodesAAT.mapfile = mapfile
           NodesAAT.assist = 0
           NodesAAT.corridor = 0
         Put #4, nodeID, NodesAAT

         If nodeID > HighestCellID Then HighestCellID = nodeID
       
         
     End If

  Loop
  

  Close #33
  
  
  Open workspaceTEMP + "02_" + fileBase + "_MasterEDGE.csv" For Input As #33
   Line Input #33, tempACC
  
  Do Until EOF(33)   '' type = 1
    Input #33, mapfile, nodeID, localID, inside, k, tempACC, cX, cY, n1, n2, n3, n4, n5, n6, ave100
      
      mapNo = Val(Mid$(mapfile, 5, 3) + Mid$(mapfile, 9, 3))

      If maps(mapNo).demIO = 1 Then

         totalNulls = totalNulls + 1
      
         NullsID(nodeID).nodeID = nodeID
         NullsID(nodeID).NewZ = ave100
         NullsID(nodeID).ringID = 1
         NullsID(nodeID).null = 0
       
         NullsADJ(nodeID).nodeID = nodeID
         NullsADJ(nodeID).n1 = n1
         NullsADJ(nodeID).n2 = n2
         NullsADJ(nodeID).n3 = n3
         NullsADJ(nodeID).n4 = n4
         NullsADJ(nodeID).n5 = n5
         NullsADJ(nodeID).n6 = n6

         Nulls(totalNulls) = nodeID
       
          Get #4, nodeID, NodesAAT
           NodesAAT.nodeID = nodeID
           NodesAAT.ring = 1
           NodesAAT.null = 0
           NodesAAT.mapfile = mapfile
           NodesAAT.assist = 0
           NodesAAT.corridor = 0
           
         Put #4, nodeID, NodesAAT
       
         If nodeID > HighestCellID Then HighestCellID = nodeID

      End If
   
   Loop

  ' QC file ... not required
  ' Open workspaceTEMP + "02_" + fileBase + "_NewZ_Section2.csv" For Output As #44
  '    Print #44, "ID, x, y, z, ring, NewZcopy"
  '    For i = 1 To totalCELLs Step 100
  '        Get #1, i, NodesXYZ
  '        Get #4, i, NodesAAT
  '        Print #44, Format(NodesXYZ.nodeID, "000000000"); ", "; Format(NodesXYZ.cX, "0.0000"); ", "; _
  '                   Format(NodesXYZ.cY, "0.0000"); ", "; Format(NodesXYZ.ave100, "0.0000"); ", "; Format(NodesAAT.ring, "0"); ", "; Format(NullsID(i).NewZ, "0.0000")
  '   Next i
  '    Close #44
'     Call UpdateLog("... NewZ_Section2 .. Ring: NULL=0 /EDGE=1 ... Only FULL = 1")


  Close #33
  Call UpdateLog("... Cell count  = " + Format(HighestCellID, "0"))
  Call UpdateLog("... Total nulls = " + Format(totalNulls, "0"))
  

'*************************************************************************
'*************************************************************************
'*************************************************************************
'*************************************************************************
'**
'** Section 3:  Infill all the remaining NULL cells
'**
'**
   
  
   lowTHRESH = 1
   ring = 1

Section3:

  lowNulls = 0

  '' Continuously process the Null set (ring =0) using any adjance cells of higher ring values to average the elevations

   For i = 1 To HighestCellID

      If NullsID(i).nodeID > 0 And NullsID(i).ringID = 0 Then

        lowCOUNT = 0
        lowSUM = 0
        lowNulls = lowNulls + 1
        
                     If NullsADJ(i).n1 > 0 And NullsADJ(i).n1 < 99999999 Then
                         If NullsID(NullsADJ(i).n1).ringID >= ring Then
          lowSUM = lowSUM + NullsID(NullsADJ(i).n1).NewZ
              lowCOUNT = lowCOUNT + 1
          End If
        End If

                     If NullsADJ(i).n2 > 0 And NullsADJ(i).n2 < 99999999 Then
                         If NullsID(NullsADJ(i).n2).ringID >= ring Then
          lowSUM = lowSUM + NullsID(NullsADJ(i).n2).NewZ
              lowCOUNT = lowCOUNT + 1
          End If
        End If
  
                     If NullsADJ(i).n3 > 0 And NullsADJ(i).n3 < 99999999 Then
                         If NullsID(NullsADJ(i).n3).ringID >= ring Then
          lowSUM = lowSUM + NullsID(NullsADJ(i).n3).NewZ
              lowCOUNT = lowCOUNT + 1
          End If
        End If
        
                     If NullsADJ(i).n4 > 0 And NullsADJ(i).n4 < 99999999 Then
                         If NullsID(NullsADJ(i).n4).ringID >= ring Then
          lowSUM = lowSUM + NullsID(NullsADJ(i).n4).NewZ
              lowCOUNT = lowCOUNT + 1
          End If
        End If
  
                     If NullsADJ(i).n5 > 0 And NullsADJ(i).n5 < 99999999 Then
                         If NullsID(NullsADJ(i).n5).ringID >= ring Then
          lowSUM = lowSUM + NullsID(NullsADJ(i).n5).NewZ
              lowCOUNT = lowCOUNT + 1
          End If
        End If
        
                     If NullsADJ(i).n6 > 0 And NullsADJ(i).n6 < 99999999 Then
                         If NullsID(NullsADJ(i).n6).ringID >= ring Then
          lowSUM = lowSUM + NullsID(NullsADJ(i).n6).NewZ
              lowCOUNT = lowCOUNT + 1
          End If
        End If
     
      '' determine a new average if 1 or more adjacent cells exist
      '' update the NodesXYZ and NodeAAT binaries
      '' lowcount ranges from 1 to 6
     
      If lowCOUNT > lowTHRESH Then
        
         Get #1, NullsID(i).nodeID, NodesXYZ
                 NullsID(i).NewZ = lowSUM / lowCOUNT
                 NodesXYZ.ave100 = NullsID(i).NewZ
         Put #1, NullsID(i).nodeID, NodesXYZ
        
                 NullsID(i).ringID = ring + 1
         
      End If
   End If

  Next i
  
  
    If ring = Int(ring / 15) * 15 Then
     Call UpdateLog("... Ring = " + Format(ring, "0") + "... Nulls remaining = " + Format(lowNulls, "0"))
    End If
    
   
   ring = ring + 1
   
   If Abs(lowNulls - lowNullsPrev) < 10 Then GoTo FinishNulls
   
   lowNullsPrev = lowNulls
   GoTo Section3
    
    
FinishNulls:
Close #44


  ' QC file ... not required
  ' Open workspaceTEMP + "02_" + fileBase + "_NewZ_Section3.csv" For Output As #44
  '    Print #44, "ID, x, y, z, ring, NewZcopy"
  '    For i = 1 To totalCELLs Step 100
  '        Get #1, i, NodesXYZ
  '        Get #4, i, NodesAAT
  '        Print #44, Format(NodesXYZ.nodeID, "000000000"); ", "; Format(NodesXYZ.cX, "0.0000"); ", "; _
  '                   Format(NodesXYZ.cY, "0.0000"); ", "; Format(NodesXYZ.ave100, "0.0000"); ", "; Format(NullsID(i).ringID, "0"); ", "; Format(NullsID(i).NewZ, "0.0000")
  '   Next i
  '    Close #44
  '    Call UpdateLog("... NewZ_Section3 - Ring fills")
  '  Exit Sub

'*************************************************************************
'*************************************************************************
'*************************************************************************
'*************************************************************************
'**
'** Section 4:  Fill TRIM meta is any exist
'**             ProcessQueue finds all the cells and dumps to "source file"
'**             then does the DEM x100 extraction
    
Section4:
    
     Close #5
     Close #55
     Call UpdateLog("... Find TRIM source cells ")
    
     source = "T"

     Open workspaceBASE + "04_" + fileBase + "_MasterLIDAR_" + "T_out.csv" For Output As #55
     Print #55, "OldLiDAR, type, NodeID_From, cx, cy, ave100"
    
  
     For i = 1 To totalinfills
     
       If fills(i).source = "TRM" Then
  
         Call UpdateLog("... Process TRIM source cells for " + Format(fills(i).CellId, "00000000"))
  
         target = fills(i).CellId
         Close #5
         Open workspaceBASE + "04_" + fileBase + "_MasterLIDAR_" + source + ".csv" For Output As #5
         Print #5, "Mapfile, Null, NodeID_From, cx, cy, ave100"
  

        ' for the tartget, get the 6ADJ cells
        ' loop .. if n1..n6 are in the NULL list ... add to #5
        ' 'find ajacecents ..
        ' continue through NULL csv ...
     
        Get #3, target, NodesADJ
        Get #1, target, NodesXYZ
        Get #4, target, NodesAAT
               Print #5, NodesAAT.mapfile; ", "; Format(NodesAAT.null, "0"); ", "; Format(target, "00000000"); ", "; _
                         Format(NodesXYZ.cX, "0.0000"); ", "; Format(NodesXYZ.cY, "0.0000"); ", "; Format(NodesXYZ.ave100, "0000.0000")
       
        Queue(1) = NodesADJ.n1:   Queue(2) = NodesADJ.n2:  Queue(3) = NodesADJ.n3:  Queue(4) = NodesADJ.n4:  Queue(5) = NodesADJ.n5:  Queue(6) = NodesADJ.n6
        k = 6
      ' put the initial 6 adj into an open array
    
      ' call process array
      ' if any of the 6 are null = 1 then add to the array

        Call ProcessQueueTRM
 

       End If
       
  Next i
  Close #55 '_MasterLIDAR_" + "T_out.csv"
  
  

  ' QC file ... not required
  ' Open workspaceTEMP + "02_" + fileBase + "_NewZ_Section4.csv" For Output As #44
  '   Print #44, "ID, x, y, z, ring, NewZcopy"
  '   For i = 1 To totalCELLs Step 100
  '       Get #1, i, NodesXYZ
  '       Get #4, i, NodesAAT
  '       Print #44, Format(NodesXYZ.nodeID, "000000000"); ", "; Format(NodesXYZ.cX, "0.0000"); ", "; _
  '                  Format(NodesXYZ.cY, "0.0000"); ", "; Format(NodesXYZ.ave100, "0.0000"); ", "; Format(NullsID(i).ringID, "0"); ", "; Format(NullsID(i).NewZ, "0.0000")
  '  Next i
  '   Close #44
  '   Call UpdateLog("... NewZ_Section4 - TRM fills")
  
  
  
'*************************************************************************
'*************************************************************************
'*************************************************************************
'*************************************************************************
'**
'** Section 5:  Fill LIDAR meta is any exist
'**             ProcessQueue fins all the cells and dumps to "source file"
'**             Fill_LT_Cells_Trim reads "source" and does the DEM x100 extraction
    
Section5:

     Close #5
     Close #55
     Call UpdateLog("... Find LIDAR source cells ")
    
     source = "L"

     Open workspaceBASE + "04_" + fileBase + "_MasterLIDAR_" + "L_out.csv" For Output As #55
     Print #55, "OldLiDAR, type, NodeID_From, cx, cy, ave100"
    
  
     For i = 1 To totalinfills
     
       If fills(i).source = "LDR" Then
  
       Call UpdateLog("... Process LIDAR source cells for " + Format(fills(i).CellId, "00000000"))
  
       target = fills(i).CellId
       Close #5
       Open workspaceBASE + "04_" + fileBase + "_MasterLIDAR_" + source + ".csv" For Output As #5
       Print #5, "Mapfile, Null, NodeID_From, cx, cy, ave100"
  

    ' for the tartget, get the 6ADJ cells
    ' loop .. if n1..n6 are in the NULL list ... add to #5
    ' 'find ajacecents ..
    ' continue through NULL csv ...
     

      Get #3, target, NodesADJ
      Get #1, target, NodesXYZ
      Get #4, target, NodesAAT
            Print #5, NodesAAT.mapfile; ", "; Format(NodesAAT.null, "0"); ", "; Format(target, "00000000"); ", "; _
                      Format(NodesXYZ.cX, "0.0000"); ", "; Format(NodesXYZ.cY, "0.0000"); ", "; Format(NodesXYZ.ave100, "0000.0000")
       
       
      Queue(1) = NodesADJ.n1:   Queue(2) = NodesADJ.n2:  Queue(3) = NodesADJ.n3:  Queue(4) = NodesADJ.n4:  Queue(5) = NodesADJ.n5:  Queue(6) = NodesADJ.n6
      k = 6
      ' put the initial 6 adj into an open array
    
      ' call process array
      ' if any of the 6 are null = 1 then add to the array

      Call ProcessQueueLDR
 

       End If
       
     Next i


Close #5
Close #55




End Sub

Public Sub ProcessQueueLDR()

ProcessL:

queueCount = k
k = 0


       For j = 1 To queueCount
       
       If Queue(j) <> 0 And Queue(j) <> 99999999 Then
  
         Get #1, Queue(j), NodesXYZ
         Get #3, Queue(j), NodesADJ
         Get #4, Queue(j), NodesAAT
         
         If NodesAAT.null = 1 Then
           Print #5, NodesAAT.mapfile; ", "; Format(NodesAAT.null, "0"); ", "; Format(NodesXYZ.nodeID, "00000000"); ", "; Format(NodesXYZ.cX, "0.0000"); ", "; Format(NodesXYZ.cY, "0.0000"); ", "; Format(NodesXYZ.ave100, "0000.0000")
           Get #4, Queue(j), NodesAAT
           NodesAAT.null = 2
           Put #4, Queue(j), NodesAAT
             k = k + 1
             Queue2(k) = NodesADJ.n1: k = k + 1
             Queue2(k) = NodesADJ.n2: k = k + 1
             Queue2(k) = NodesADJ.n3: k = k + 1
             Queue2(k) = NodesADJ.n4: k = k + 1
             Queue2(k) = NodesADJ.n5: k = k + 1
             Queue2(k) = NodesADJ.n6: k = k + 1

         End If
        End If
       Next j
       
       
   Erase Queue()
   For jj = 1 To k
     Queue(jj) = Queue2(jj)
   Next jj
   Erase Queue2()
   
   If k > 5 Then GoTo ProcessL
   
   

   Close #5 ' input TRIM locations


   Open workspaceBASE + "04_" + fileBase + "_MasterLIDAR_L.csv" For Input As #5
   Line Input #5, tempACC

   Do Until EOF(5)
      Input #5, mapfile, celltype, CellId, cX, cY, ave100
  
        mapfile = "dem_" + Mid$(mapfile, 5, 7) + ".tif"
      If mapfile <> MAPfilePREV Then
          Open workspaceOLD + mapfile For Binary As #105
          Get #105, 1001, demL
          Close #105
          ''Call UpdateLog("... Lidar from = " + mapfile)

      End If
  
        pp = Val(Mid$(mapfile, 5, 3)) * 10000
        ww = Val(Mid$(mapfile, 9, 3)) * 10000

        ncols = 5000 ' width
        nrows = 5000 ' height
        cell = 2#
        xUL = pp
        yUL = ww
        MAPfilePREV = mapfile
  
  
        Erase lows()
         ave100 = 0
         tempx = cX
         tempy = cY
         k = 0
             
         For ix = tempx - 9.5 To tempx + 9.5 Step 2
            For jy = tempy - 9.5 To tempy + 9.5 Step 2
                
                xdist = Int(((ix - xUL)) / cell)
                ypos = Int((yUL - (jy)) / cell)
                total9 = (ypos * ncols) + xdist + 1
         
               If total9 > 0 And total9 < 25000000 Then
                  ElevPT = demL(total9)
               End If
                
               If (ix > pp And ix < pp + 10000) And (jy < ww And jy > ww - 10000) Then
                    If ElevPT > 0 Then
                       k = k + 1
                       lows(k) = ElevPT
                       ave100 = ave100 + ElevPT
                    End If
                  End If

            Next jy
         Next ix
         
         ave100 = ave100 / 100

  
      Print #55, mapfile; ", "; Format(celltype, "0"); ", "; Format(CellId, "00000000"); ", "; Format(cX, "0.00"); ", "; Format(cY, "0.00"); ", "; Format(ave100, "0000.0000")

      Get #1, CellId, NodesXYZ
                      NodesXYZ.ave100 = ave100
      Put #1, CellId, NodesXYZ

Loop
        

   
   
End Sub

Public Sub ProcessQueueTRM()

ProcessQ:

queueCount = k
k = 0


       For j = 1 To queueCount
       
       If Queue(j) <> 0 And Queue(j) <> 99999999 Then
  
         Get #1, Queue(j), NodesXYZ
         Get #3, Queue(j), NodesADJ
         Get #4, Queue(j), NodesAAT
         
         If NodesAAT.null = 1 Then
           Print #5, NodesAAT.mapfile; ", "; Format(NodesAAT.null, "0"); ", "; Format(NodesXYZ.nodeID, "00000000"); ", "; Format(NodesXYZ.cX, "0.0000"); ", "; Format(NodesXYZ.cY, "0.0000"); ", "; Format(NodesXYZ.ave100, "0000.0000")
           
           Get #4, Queue(j), NodesAAT
           NodesAAT.null = 2
           Put #4, Queue(j), NodesAAT
             k = k + 1
             Queue2(k) = NodesADJ.n1: k = k + 1
             Queue2(k) = NodesADJ.n2: k = k + 1
             Queue2(k) = NodesADJ.n3: k = k + 1
             Queue2(k) = NodesADJ.n4: k = k + 1
             Queue2(k) = NodesADJ.n5: k = k + 1
             Queue2(k) = NodesADJ.n6: k = k + 1

         End If
        End If
       Next j
       
       
   Erase Queue()
   For jj = 1 To k
     Queue(jj) = Queue2(jj)
   Next jj
   Erase Queue2()
   
   If k > 5 Then GoTo ProcessQ
   
   

   Close #5 ' input TRIM locations
   Close #105
   
   Open workspaceTRM + fileBase + "_trim.tif" For Random As #105 Len = 4
   ncols = hullWidth / 25
   nrows = hullheight / 25
   cell = 25
   xUL = xULtrim
   yUL = yULtrim

   Open workspaceBASE + "04_" + fileBase + "_MasterLIDAR_T.csv" For Input As #5
   Line Input #5, tempACC

   Do Until EOF(5)
      Input #5, mapfile, celltype, CellId, cX, cY, ave100
  
        Erase lows()
         ave100 = 0
         tempx = cX
         tempy = cY
         'k = 0
             
         For ix = tempx - 9# To tempx + 9# Step 3
            For jy = tempy - 9# To tempy + 9# Step 3
            
                xdist = Int(((ix - xUL)) / cell)
                ypos = Int((yUL - (jy)) / cell)
                total9 = Abs((ypos * ncols)) + xdist + 1 + 250
                
                If total9 > 0 Then
                Get #105, total9, masterDEM
                   ElevPT = masterDEM.zz
                   'k = k + 1
                   'lows(k) = ElevPT
                   ave100 = ave100 + ElevPT
                End If
            Next jy
         Next ix
         
         ave100 = ave100 / 49

  
      Print #55, mapfile; ", "; Format(celltype, "0"); ", "; Format(CellId, "00000000"); ", "; Format(cX, "0.00"); ", "; Format(cY, "0.00"); ", "; Format(ave100, "0000.0000")

      Get #1, CellId, NodesXYZ
                      NodesXYZ.ave100 = ave100
      Put #1, CellId, NodesXYZ

Loop

   
End Sub



Public Sub ProcessFillTrimMap(i)

   Call UpdateLog("... process full TRIM for map " + maps(i).Map)

     
   Open workspaceTRM + fileBase + "_trim.tif" For Random As #105 Len = 4
   ncols = hullWidth / 25
   nrows = hullheight / 25
   cell = 25
   xUL = xULtrim
   yUL = yULtrim


   'find the extents of the maps sheet
   ' Run the cell IDs listed in mapsheet FULL low/high
   
For j = maps(i).RangeLow To maps(i).RangeHigh
      
      Get #1, j, NodesXYZ
      
         Erase lows()
         ave100 = 0
         tempx = NodesXYZ.cX
         tempy = NodesXYZ.cY
         sites = 0
         
         For ix = tempx - 9.5 To tempx + 9.5 Step 2
            For jy = tempy - 9.5 To tempy + 9.5 Step 2
            
                xdist = Int(((ix - xUL)) / cell)
                ypos = Int((yUL - (jy)) / cell)
                total9 = (ypos * ncols) + xdist + 1 + 250
                If total9 > 0 Then
                  Get #105, total9, masterDEM
                  ElevPT = masterDEM.zz
                  ave100 = ave100 + ElevPT
                  sites = sites + 1
                Else
                  sites = sites 'unchanged
                End If
            Next jy
         Next ix
         
         ave100 = ave100 / sites
         NodesXYZ.ave100 = ave100
         Put #1, j, NodesXYZ
Next j

Close #105


End Sub

Public Sub MakeLists()

  Call UpdateLog("Start MakeLists")

'****************************************************************
'****************************************************************
'* Convert the maplist full to an array using the map number as the index
'* Lowest map is Map_026_173 = 26173 and the highest Map_187_054 = 187054



'****************************************************************
'****************************************************************
'* Read the full map list ...
'* Use the hull dimensions to set up the TRIM DEM read (if necessary)
'' Add the Map converted to mapNo into array with the DEM souce added

' demIO = 0  Completed ignore this mapsheet in all processing
' demIO = 1  Use New DEM with LakeInFill processing
' demIO = 2  Use Old Lidar on the entire sheet ... no LakeInFill requred
' demIO = 3  Use TRIM 25 DEM for the entire mapsheet ... no LakeInFill requred
' demIO = 4  reserved
' The Meta file LDR and TRM are still used with NULL/EDGE on gaps within the watershed




   maxX = 0: minX = 99999999: maxY = 0: minY = 99999999
   Close #1
   Open workspaceBASE + "_" + fileBase + "_MapList_FULL.csv" For Input As #1
   Line Input #1, tempACC
   i = 0
   Do Until EOF(1)
   i = i + 1
   
   'map number converted to a 6 digit long to find xy extent
   
   Input #1, maps(i).Map, Sx0, Sy0, maps(i).demIO, maps(i).inside, maps(i).RangeLow, maps(i).RangeHigh
             If Sx0 >= maxX Then maxX = Sx0
             If Sy0 >= maxY Then maxY = Sy0
             If Sx0 <= minX Then minX = Sx0
             If Sy0 <= minY Then minY = Sy0
             
             mapNo = Val(Mid$(maps(i).Map, 5, 3) + Mid$(maps(i).Map, 9, 3))
             
             maps(mapNo).Map = maps(i).Map
             maps(mapNo).mapNo = mapNo
             maps(mapNo).demIO = maps(i).demIO
             
             ''MsgBox maps(mapNo).Map + " " + Str$(maps(mapNo).mapNo) + " " + Str$(maps(mapNo).demIO)
   Loop

   maxX = maxX + 10000
   minY = minY - 10000
   hullWidth = (maxX - minX)
   hullheight = (maxY - minY)
   xULtrim = minX  ' pp
   yULtrim = maxY  ' ww
   Close #1

   totalMaps = i
   

'****************************************************************
'****************************************************************
'* Read the meta file to process Old LiDAR or Trim for infills
        
    Open workspaceBASE + "_" + fileBase + "_Meta.csv" For Input As #277
    totalinfills = 0
     Do Until EOF(277)
       Line Input #277, tempACC
       
       If Mid$(tempACC, 1, 3) = "LDR" Then
           totalinfills = totalinfills + 1
           fills(totalinfills).source = "LDR"
           fills(totalinfills).CellId = Val(Mid$(tempACC, 5, 8))
       End If
       
       If Mid$(tempACC, 1, 3) = "TRM" Then
           totalinfills = totalinfills + 1
           fills(totalinfills).source = "TRM"
           fills(totalinfills).CellId = Val(Mid$(tempACC, 5, 8))
       End If
     Loop
   
     If totalinfills = 0 Then
        Call UpdateLog("... No infile sources listed in the Meta file ...")
     Else
        For i = 1 To totalinfills
          Call UpdateLog("... meta: " + fills(i).source + Format(fills(i).CellId, " 00000000"))
        Next i
     End If
   
   


End Sub

Public Sub MakeBINs()

  '' Read in the MasterHEX and dump it to a NODExyx #1, ToFrom #2, and ADJ #3 bin file
  '' These
  
   f3 = workspaceBASE + "00_" + fileBase + "_NodesXYZ.bin": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f3) Then fso.deleteFile (f3)
   f3 = workspaceBASE + "00_" + fileBase + "_NodesFT.bin": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f3) Then fso.deleteFile (f3)
   f3 = workspaceBASE + "00_" + fileBase + "_NodesADJ.bin": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f3) Then fso.deleteFile (f3)
   f3 = workspaceBASE + "00_" + fileBase + "_NodesAAT.bin": Set fso = CreateObject("Scripting.FileSystemObject"): If fso.fileexists(f3) Then fso.deleteFile (f3)
  

      
  masterLEN = Len(masterHEX)
  totalCELLs = FileLen(workspaceBASE + "00_" + fileBase + "_MasterHEX.bin") / masterLEN
                  Open workspaceBASE + "00_" + fileBase + "_MasterHEX.bin" For Random As #264 Len = masterLEN

  lengthXYZ = Len(NodesXYZ)
                  Open workspaceBASE + "00_" + fileBase + "_NodesXYZ.bin" For Random As #1 Len = lengthXYZ
                 ' Put #1, totalCELLs, NodesXYZ
                 Sleep (1000)
  lengthFT = Len(NodesFT)
                  Open workspaceBASE + "00_" + fileBase + "_NodesFT.bin" For Random As #2 Len = lengthFT
                 ' Put #2, totalCELLs, NodesFT
                  Sleep (1000)
  lengthADJ = Len(NodesADJ)
                  Open workspaceBASE + "00_" + fileBase + "_NodesADJ.bin" For Random As #3 Len = lengthADJ
                 ' Put #3, totalCELLs, NodesADJ
                 Sleep (1000)
  lengthAAT = Len(NodesAAT)
                  Open workspaceBASE + "00_" + fileBase + "_NodesAAT.bin" For Random As #4 Len = lengthAAT
                 ' Put #4, totalCELLs, NodesAAT
                  Sleep (1000)

  Call UpdateLog("Transfer HEX to node bin files ... ")
  
  For i = 1 To totalCELLs
  
     Get #264, i, masterHEX
  
       NodesXYZ.nodeID = masterHEX.NodeID_From
       NodesXYZ.cX = masterHEX.cX
       NodesXYZ.cY = masterHEX.cY
       NodesXYZ.ave100 = masterHEX.ave100
       NodesXYZ.sX = 0
       NodesXYZ.sY = 0
       NodesXYZ.DOM = 0
       
       NodesFT.nodeID = masterHEX.NodeID_From
       NodesFT.nodeTO = 99999999              ' not known at this point
       
       NodesADJ.nodeID = masterHEX.NodeID_From
       NodesADJ.n1 = masterHEX.n1
       NodesADJ.n2 = masterHEX.n2
       NodesADJ.n3 = masterHEX.n3
       NodesADJ.n4 = masterHEX.n4
       NodesADJ.n5 = masterHEX.n5
       NodesADJ.n6 = masterHEX.n6
  
       NodesAAT.nodeID = masterHEX.NodeID_From
       NodesAAT.ring = 0
       NodesAAT.hexID16 = masterHEX.hexID16
       NodesAAT.corridor = 0
       NodesAAT.assist = 0
       NodesAAT.TargetTN = 0
       
       Put #1, i, NodesXYZ
       Put #2, i, NodesFT
       Put #3, i, NodesADJ
       Put #4, i, NodesAAT
  
  Next i


Close #264

Call UpdateLog("... totalCELLs = " + Format(totalCELLs, "0"))


End Sub

 Public Sub aa_getMergedT(Sx0, Sy0)  ' module not used ...

         xdist = Int(((Sx0 - xUL)) / cell)
         ypos = Int((yUL - (Sy0)) / cell)
         total9 = (ypos * ncols) + xdist + 1
         
         If total9 > 0 And total9 < 25806400 Then
           ElevPT = demL(total9)
           If ElevPT = -9999 Then
             FoundNull = 1
           End If
         End If

End Sub
Private Sub UpdateLog(task$)

  Open logFILE For Append As #177
    
     Print #177, Format(Now, "YYYY-MM-DD HH:MM:SS  "); "SFM_pt03 Null      "; version; " "; fileBase + "_" + Format(hectares, "000") + Format(Timer - lasttime, " 000.00  "); task$
     lasttime = Timer
     Close #177

End Sub
Private Sub ExitApp()

  If Len(logFILE) > 0 Then
     Call UpdateLog("Exit ... time = " + Format(Timer - starttime, "000.0") + " sec [" + Format((Timer - starttime) / 60, "0.0") + " min]")
  End If

  Close
  End

End Sub
