Attribute VB_Name = "Module1"
Option Base 1
Public Declare Sub Sleep Lib "kernel32" (ByVal dwMilliseconds As Long)


  Type masterHEXshort
                                                                      
   Map As String * 11      '11
   inside As Integer       ' 2
   dem As Integer          ' 2
   NodeID_From As Long     ' 4
   localID As Long         ' 4
   hexID16 As String * 16  '16
   cX As Double            ' 8
   cY As Double            ' 8
 '  sX As Double            ' 8
 '  sY As Double            ' 8
   ave100 As Single        ' 4
   n1 As Long              ' 4
   n2 As Long              ' 4
   n3 As Long              ' 4
   n4 As Long              ' 4
   n5 As Long              ' 4
   n6 As Long              ' 4
 '  DOM As Integer          ' 2
 '  RC As Integer           ' 2
 '  Strahler As Integer     ' 2
 '  Acc As Long             ' 4
 '  edge  As Integer        ' 2
 '  done  As Integer        ' 2
 '  status As Integer       ' 2
 End Type            'sum  119
                                                                      
                                                                      
 Type masterHEX2
                                                                      
   Map As String * 11      '11
   inside As Integer       ' 2
   dem As Integer          ' 2
   NodeID_From As Long     ' 4
   localID As Long         ' 4
   hexID16 As String * 16  '16
   cX As Double            ' 8
   cY As Double            ' 8
 sX As Double              ' 8
 sY As Double              ' 8
 ave100 As Double          ' 8
   n1 As Long              ' 4
   n2 As Long              ' 4
   n3 As Long              ' 4
   n4 As Long              ' 4
   n5 As Long              ' 4
   n6 As Long              ' 4
 DOM As Integer            ' 2
 RC As Integer             ' 2
 Strahler As Integer       ' 2
 Acc As Long               ' 4
 edge  As Integer          ' 2
 done  As Integer          ' 2
 status As Integer         ' 2
                                                                      
 End Type
                                                                                
                                                                      
Type NodeCoords    '' 80  file #1
  nodeID As Long     ' 4
  cX As Double       ' 8
  cY As Double       ' 8
  sX As Double       ' 8
  sY As Double       ' 8
  ave100 As Single       ' 4
  DOM As Integer     ' 2
End Type
                                                                      
Type NodeFromTo     ''14  file #2
  nodeID As Long      ' 4
  nodeTO As Long      ' 4
 ' source As Integer  ' 2
 ' rclass As Integer  ' 2
 ' lake As Integer    ' 2
 ' visits As Integer       '02
 ' cX As Double       ' 8
 ' cY As Double       ' 8
 ' tX As Double       ' 8
 ' tY As Double       ' 8
End Type
                                                                      
                                                                      
Type Node6adj      '' file #3
  nodeID As Long     ' 4
  n1 As Long         ' 4 '50
  n2 As Long         ' 4
  n3 As Long         ' 4
  n4 As Long         ' 4
  n5 As Long         ' 4
  n6 As Long         ' 4 '70
End Type
                                                                      
                                                                      
Type NodeAAT      '' file #5
  mapfile As String * 11
  nodeID As Long     ' 4
  ring As Integer
  null As Integer   ' set as 1 for all in the NULL csv
  hexID16 As String * 16
  assist As Integer
  corridor As Integer
  TargetTN As Long
End Type
                                                                      
                                                                      
Type maplist
  Map As String * 11
  mapNo As Long
  demIO As Integer
  inside As Integer
  ULx As Double
  ULy As Double
  RangeLow As Long
  RangeHigh As Long
End Type

 Type nullsElev
   nodeID As Long
   ringID As Integer
   NewZ As Single
   null As Integer
End Type

Type NullRings
  nodeID As Long
  n1 As Long   ' 4 '50
  n2 As Long   ' 4
  n3 As Long   ' 4
  n4 As Long   ' 4
  n5 As Long   ' 4
  n6 As Long   ' 4 '70
End Type
          
Type Infills
   source As String * 3
   CellId As Long
End Type
 
 Type DEMdat
     zz As Single
End Type

 Public maps(200000) As maplist
 Public NullsADJ(13000000) As NullRings
 Public Nulls(5000000) As Long
 Public fills(20) As Infills
 Public NullsID(13000000) As nullsElev
 Public demL(25000000) As Single
 Public demT(16000000) As Single
 Public lows(100) As Double
 
  Public Queue2(10000) As Long
  Public queueCount2 As Integer
     ''Public masterNEW As masterHEX
                                                                      
  Public masterHEX As masterHEX2
                                                                      
  Public Const pi# = 3.14159265358979
  Public Const b# = 6378137#
  Public Const k0# = 0.9996
  Public Const k1# = 0.9992
  Public Const e# = 0.081819218048345
  Public Const e271# = 2.718281828459
                                                 
  Public lasttime As Double
  Public starttime As Double
  Public target As Long
  
  Public logFILE As String
  Public adjFILE As String
  Public AOIfile As String '* 11
  Public fileBase As String
  Public hectares As Double
  
  Public version As String * 4
  
  Public workspace As String
  Public workspaceROOT As String
  Public workspaceBASE As String
  Public workspaceMAIN As String
  Public workspacePROF As String
  Public workspaceAOI As String
  Public workspaceSHED As String
  Public workspaceDATA As String
  Public workspaceEXTRA As String
  Public workspaceDELVR As String
  Public workspaceREQ As String
  Public workspaceREM As String
  Public workspaceTEMP As String
                                                                      
                                                                      
  Public workspaceDEMS As String
  Public workspaceHEX As String
  Public workspaceCODE As String
  Public workspaceCATCH As String
  Public workspaceLOW As String
  Public workspaceOLD As String
  Public workspaceTRM As String
  Public workspaceBEC As String

  Public NodesXYZ As NodeCoords
  Public NodesFT As NodeFromTo
  Public NodesADJ As Node6adj
  Public NodesAAT As NodeAAT
  Public NodeType As Integer
  Public EDGEType As Integer
                              
  Public lengthXYZ As Long
  Public lengthFT As Long
  Public lengthADJ As Long
  Public lengthAAT As Long

 Public f3 As String
 Public f4 As String
 Public f5 As String
 Public f6 As String
 Public fso As Variant


  Public CellId As Long
  Public celltype As Integer
   Public MAPfilePREV As String
  
  Public totalCELLs As Long
Public totalMaps As Integer
  Public tempACC As String
  Public i As Long
  Public j As Long
    Public jj As Long

   Public ave100 As Double
  Public mapfile As String
  Public k As Long
Public nodeID As Long
  Public mapNo As Long
Public totalNulls As Long

Public lowTHRESH As Integer
Public ring As Integer
Public HighestCellID As Long
Public xULtrim As Double
Public yULtrim As Double

Public masterDEM As DEMdat
Public masterLEN As Long
  Public cX As Double
  Public cY As Double
  Public localID As Long
  Public inside As Integer
  Public n1 As Long
  Public n2 As Long
  Public n3 As Long
  Public n4 As Long
  Public n5 As Long
  Public n6 As Long

Public lowSUM As Double
Public lowCOUNT As Integer
Public lowNulls As Long
Public lowNullsPrev As Long
Public source As String * 1

Public totalinfills As Integer
  Public Queue(10000) As Long
  Public queueCount As Integer
  Public ElevPT As Double
 
Public sites As Integer
  Public maxX As Double
  Public maxY As Double
  Public minX As Double
  Public minY As Double
  
    Public Sx0 As Double
  Public Sy0 As Double
  
  Public pp As Double
  Public ww As Double
  Public total9 As Long
  Public cell As Double
  Public ncols As Long
  Public nrows As Long
  Public xUL As Double
  Public yUL As Double
  Public xdist As Double
  Public ypos As Double
           
  Public tempx As Double
  Public tempy As Double
  Public hullWidth As Double
  Public hullheight As Double
  Public ix As Double
  Public jy As Double

Public FoundNull As Integer









