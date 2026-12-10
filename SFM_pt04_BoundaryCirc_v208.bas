Attribute VB_Name = "Module1"
Option Base 0


Type dbaseHeader
   hd1 As Byte     '03
   dt1 As Byte     'year
   dt2 As Byte     'month
   dt3 As Byte     'day
   rc1 As Long     'total bytes
   hb1 As Integer  'header bytes
   rb1 As Integer  'record bytes
   rs1 As String * 20
End Type

Type dbaseField
   nm1 As String * 11
   ty1 As String * 1
   rs2 As Long
   fw1 As Byte
   dc1 As Byte
   rs3 As String * 14
End Type

Type dbaseEnd
   bb1 As String * 1
End Type

Type dbaseDataARC  ' baseline arcs
   dff5 As String * 1
   nodeID As String * 9
   FromX As String * 10
   FromY As String * 10
   
   tNode As String * 9
   tX As String * 10
   tY As String * 10
   
   
  '' Inside As String * 1
End Type

Type dbaseDataPATH  '
   dff5 As String * 1
   Shed_ID As String * 6
   vertices As String * 6
End Type



'Four SHP ARRAYS

Type shpHeader  ' 100 bytes  aa1
   header As String * 24
   filelen1 As Long  'String * 4
   version As Long
   ShapeType As Long
   boxMinX As Double
   boxMinY As Double
   boxMaxX As Double
   boxMaxY As Double
   boxMinZ As Double
   boxMaxZ As Double
   boxMinM As Double
   boxMaxM As Double
End Type

Type endian
   p1 As Byte
   p2 As Byte
   p3 As Byte
   p4 As Byte
End Type

Type shpPointsARCs   '28 bytes per record
   recNum As String * 4
   contentLen As String * 4
   ShapeType As Long
   boxX1 As Double    '8
   boxY1 As Double    '8
   boxX2 As Double    '8
   boxY2 As Double    '8
   NumParts As Long
   NumPoints As Long
   Parts As Integer
   Points As Double
End Type

Type shpPointsVERTs   '28 bytes per record
   boxX1 As Double    '8
   boxY1 As Double    '8
End Type


'One SHX ARRAYS

Type shxHeaderVERTS   'hh
   Offset As String * 4
   content As String * 4
End Type

'hotspot shp data

Type shpPointsPoints   '28 bytes per record
   recNum As String * 4
   contentLen As String * 4
   ShapeType As Long
   pointx As Double    '8
   pointy As Double    '8
End Type



Type RiverLineShpHeader  ' 100 bytes  aa1
  header As String * 24
  filelen1 As String * 4
  version As Long
  ShapeType As Long
  boxMinX As Double
  boxMinY As Double
  boxMaxX As Double
  boxMaxY As Double
  boxMinZ As Double
  boxMaxZ As Double
  boxMinM As Double
  boxMaxM As Double
End Type

Type RiverLineShpRecord ' 8 bytes
  recNum As String * 4
  contentLen As String * 4
End Type

Type RiverLineineShpVertices
  ShapeType As Long
  boxMinX As Double
  boxMinY As Double
  boxMaxX As Double
  boxMaxY As Double
  NumParts As Long
  NumPoints As Long
End Type

Type RiverLineineShpParts
  Parts As Long
End Type

Type RiverLineineShpPoints
  pointx As Double
  pointy As Double
End Type

Type rivers
  pointx As Double
  pointy As Double
  assistID As Integer
  vertexID As Integer
  HexID As Long
  hexID16x As String * 16
  FromNodeX As Double
  FromNodeY As Double
  NodeID1 As Long
  NodeID2 As Long
  NodeID3 As Long
  NodeID4 As Long
  NodeID5 As Long
  NodeID6 As Long

End Type

Type path
   assistID As Integer
   HexID As Long
   pointx As Double
   pointy As Double
   Freq As Integer
   n1 As Long
   n2 As Long
   n3 As Long
   n4 As Long
   n5 As Long
   n6 As Long
   keep As Integer
End Type




Type xadjTable
  NodeID0 As Long
  AlbersX0 As Double
  AlbersY0  As Double
  sink As Integer
  NodeID1 As Long
  NodeID2 As Long
  NodeID3 As Long
  NodeID4 As Long
  NodeID5 As Long
  NodeID6 As Long
  exclude As Integer
  Elev0 As Double
  elev1 As Double
  Elev2 As Double
  Elev3 As Double
  Elev4 As Double
  Elev5 As Double
  Elev6 As Double

End Type

Type SegFlow
  NodeID_From As Long
  NodeID_to As Long
  SlopePCT As Single
  FromNodeX As Double
  FromNodeY As Double
  FromNodeZ As Double
  ToNodeX As Double
  ToNodeY As Double
  ToNodeZ As Double
  assistType As Integer
  assistID As Integer
End Type


Type hexTable
  nodeID As Long
  HexID As Double
  hexID16x As String * 16
  inBC As Integer
  xLon0 As Double
  yLat0 As Double
  xAlb0 As Double
  yAlb0 As Double
  dist As Double
End Type

Type hexs
  NodeID_From As Long     '4
  hexID16x As String * 16
End Type


Type masterHEX
  map As String * 11      '11
  Inside As Integer       ' 2
  dem As Integer          ' 2  '15  39+50
  NodeID_From As Long     ' 4
  LocalID As Long         ' 4
  hexID16x As String * 16  '16  '24
  cx As Double          ' 8
  cy As Double          ' 8
'  sX As Double          ' 8
'  sY As Double          ' 8
  ave100 As Single        ' 8
  n1 As Long              '24  '40
  n2 As Long
  n3 As Long
  n4 As Long
  n5 As Long
  n6 As Long
'  dom As Integer          '02  '10
'  rc As Integer           '02
'  Strahler As Integer     '02
'  Acc As Long             '04
  
'  edge  As Integer
'  done  As Integer
'  status As Integer      ' sum 119

End Type

Type masterCOR
  NodeID_From As Long     ' 4
  hexID16x As String * 16  '16  '24
  demX As Double          ' 8
  demY As Double          ' 8
  sX As Double          ' 8
  sY As Double          ' 8
   ave100 As Double        ' 8
  n1 As Long              '24  '40
  n2 As Long
  n3 As Long
  n4 As Long
  n5 As Long
  n6 As Long
   dom As Integer          '02  '10
   status As Integer
   assistID As Integer
   Inside  As Integer
   TargetTN As Long
   ring As Integer
   
End Type


 Type MapPTS  ''hexRules ??
    HexID As Integer
    RuleX As String * 10
    RuleY As String * 10
    ptX As Double
    ptY As Double
    offX As Double
    offY As Double
    absX As Double
    absY As Double
 End Type



Type FLOarray
  NodeID_From As Long
  NodeID_to As Long
  Pair As Integer        ' 2
  pairID As Integer
  n1 As Long       '
  n2 As Long       ' 4
  n3 As Long       ' 4
  n4 As Long       ' 4
  n5 As Long       ' 4
  n6 As Long       ' 4
  cx As Double     '8
  cy As Double     '8
  cz As Single     '8
  domsec As Integer
  count As Integer
  sX As Double     '8
  sY As Double     '8
  sZ As Single
  tX As Double     '8
  tY As Double     '8
  tZ As Single
  
  primaryAB As Integer
  sectoredge As Integer
  exclude1 As Integer
  Lowest As Single
  exclude2 As Integer
  keep As Integer
  keepK As Integer
  ring  As String * 1
  ringX  As String * 1
End Type

  
Type domFT
  NodeID_From As Long
  NodeID_to As Long
  exclude As Integer
End Type


Type domshort
  nodeID As Long
  sX As Single     '8
  sY As Single     '8
  dom As Integer
End Type
  
Type conflictArray
  conflictID As Integer
  NodeID_From As Long
  cType As Integer
  ringA As String * 1
  sX As Double     '8
  sY As Double     '8
  sZ As Single     '8
  DomA As Integer
  
  tNode As Long
  ringB As String * 1
  tX As Double     '8
  tY As Double     '8
  tZ As Single     '8
  DomB As Integer
   
  n1 As Long              '24  '40
  n2 As Long
  n3 As Long
  n4 As Long
  n5 As Long
  n6 As Long
  e1 As Single
  e2 As Single
  e3 As Single
  e4 As Single
  e5 As Single
  e6 As Single
  
  DomOLD As Integer
  ring As String * 1
  
End Type
  
Type FLOlight
  ring  As String * 1
  NodeID_From As Long
End Type

Type FLOring2
  NodeID_From As Long
  NodeID_to As Long
  n1 As Long       ' 4
  n2 As Long       ' 4
  n3 As Long       ' 4
  n4 As Long       ' 4
  n5 As Long       ' 4
  n6 As Long       ' 4
  e1 As Single
  e2 As Single
  e3 As Single
  e4 As Single
  e5 As Single
  e6 As Single
  domsec As Integer
  sX As Double     '8
  sY As Double     '8
  sZ As Single
  keep As Integer
  ring  As String * 1
End Type







Type NodeCoords    '' 80  file #1
  nodeID As Long     ' 4
  cx As Double       ' 8
  cy As Double       ' 8
  sX As Double       ' 8
  sY As Double       ' 8
  ave100 As Single       ' 4
  dom As Integer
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


Type NodeAAT      '' file #4
  mapfile As String * 11
  nodeID As Long     ' 4
  ring As Integer
  null As Integer   ' set as 1 for all in the NULL csv
  hexID16 As String * 16
  assist As Integer
  corridor As Integer
  TargetTN As Long
End Type





Type NodeTEMP     '' file #5
  nodeID As Long     ' 4

  count As Integer
  
  
End Type



Type FLOring
  NodeID_From As Long
  NodeID_to As Long
  n1 As Long       ' 4
  n2 As Long       ' 4
  n3 As Long       ' 4
  n4 As Long       ' 4
  n5 As Long       ' 4
  n6 As Long       ' 4
'  e1 As Single
'  e2 As Single
'  e3 As Single
'  e4 As Single
'  e5 As Single
'  e6 As Single
  
  domsec As Integer
  sX As Double     '8
  sY As Double     '8
  sZ As Single
  keep As Integer
  ring  As String * 1
   
End Type



  Public NodesXYZ As NodeCoords
  Public NodesFT As NodeFromTo
  Public NodesADJ As Node6adj
  Public NodesAAT As NodeAAT
  Public NodesTEMP As NodeTEMP
   
  Public lengthXYZ As Long
  Public lengthFT As Long
  Public lengthADJ As Long
  Public lengthAAT As Long
  Public lengthTEMP As Long

  Public totalcells As Long

  Public FLOW(2000000) As Long
  Public FLO As FLOring
  Public floTEMP(13000000) As Long

  Public DOMxy(13000000) As domFT
  Public fNODExy(13000000) As domshort
  Public tNODExy(13000000) As domshort












Public Const pi# = 3.14159265358979
Public Const b# = 6378137#
Public Const k0# = 0.9996
Public Const k1# = 0.9992
Public Const e# = 0.081819218048345
Public Const e271# = 2.718281828459

'circulars

 Public LENmasterFLO As Integer
  Public LENmasterHEX As Integer

  Public FLO4(70) As FLOarray
  Public FLO4bin As FLOarray


  Public tempLINE As String

   Public conflictID As Integer
  Public dom As Integer

  Public fnodeA As Long
  Public tnodeA As Long
   
  Public sX As Double
  Public sY As Double
  Public sZ As Double
  Public totalCONFLICTS As Integer
  Public conflict(50000) As conflictArray
  Public CircID(44) As FLOlight
    Public Circ2(44) As FLOring2
   Public solution As Integer
    Public sourceNode As Long
   Public target As Integer
   
   Public iD As Long
   
   
   
'boundary
Public ii As String

     Public AveDEM(20000000) As Single
    Public nodeSET(10000000) As Long
 Public nodeSETout(10000000) As Long
 
Public hlist() As hexs
 Public hexPTS(6) As MapPTS

Public fwa As String
Public Inside As Integer

Public hcount00 As Long
Public hcount01 As Long
Public hcount02 As Long
Public hcount03 As Long
Public hcount04 As Long
Public hcount05 As Long
Public hcount06 As Long
Public hcount07 As Long
Public hcount08 As Long
Public hcount09 As Long

  Public river(100000) As rivers
  Public cells(10000) As rivers
  
  Public InsideCELL As Integer
 Public found As Integer
 
 Public totalNODES As Long
 Public totalNODESout As Long
  
 Public elev1 As Double
 Public DomEdge As Integer
 Public tX As Double
 Public tY As Double
 Public tZ As Double
 Public tNode As Long
 
  Public centerx As Double
 Public centery As Double
 
Public node1 As Long
Public node2 As Long
Public node3 As Long
Public node4 As Long
Public node5 As Long
Public node6 As Long
  
Public nn1 As Long
Public nn2 As Long
Public nn3 As Long
Public nn4 As Long
Public nn5 As Long
Public nn6 As Long
  
Public Lastrecord As String * 22
Public LLtarget As Integer
Public currentEval As Long
Public CellVol As Double
Public CellVolTN As Double
Public TargetTN As Long
Public nodeID As Long

Public TargetELEV As Double

Public ring As Integer
  Public HighNode As Long
  
  Public rings As Integer
  Public jjj As Long
  
  Public datum As Single
  
 Public logFILE As String
 
  Public version As String * 4
Public centreFILE As String

Public rlist(5000) As hexs

Public hcount1 As Long
Public hcount2 As Long
Public NodeID_From As Long
Public hexID16x As String * 16

Public i As Long
Public totalR As Integer

Public ticXlow As Double
Public ticXhigh As Double
Public ticYlow As Double
Public ticYhigh As Double
Public j As Long
Public jj As Long
Public deltaX As Double
Public deltaY As Double
Public ticX As Long
Public ticY As Long
Public AlbersX0 As Double
Public AlbersY0 As Double
Public albersX0new As Double
Public albersY0new As Double
   Public r3 As Double
   Public radiusO As Double
   Public radiusI As Double
   Public yheight As Double
   Public yheight2 As Double
   Public xWidth2 As Double

  Public sizex As Double
  Public sizey As Double
  Public CenterLong As Double
  Public CenterLat As Double
   Public ix As Double
   Public iy As Double
   Public tempx As Double
   Public tempy As Double
 Public Hexagons(360) As hexTable     ' setup
Public NewLong As Double, NewLat As Double
   Public BCHexID As Double
   Public part1x As String
   Public part2x As String
   Public lowestID As Long
   Public albersX As Double
   Public albersY As Double
Public laty As Double
Public lonx As Double
   Public hexID16xx As String * 16
   Public HexID As Long
   Public mapfile As String
     Public StartTime As Double
   Public LastTime As Double
  Public tempACC As String
  Public workspaceROOT As String
  Public workspaceBASE As String
  Public workspaceMAIN As String
  
  Public workspaceADJUSTS As String
  
   
  Public workspacePROF As String
  Public workspaceDEMS As String
  Public workspaceAOI As String
  Public workspaceSHED As String
  Public workspaceDATA As String
  Public workspaceSHED6 As String
  Public workspaceSHED7 As String
  Public workspaceSHED8 As String
  Public workspaceEXTRA As String
  Public workspaceFLO As String
  Public timestamp As String
  
  Public AOIfile As String '* 11
  Public adjfile As String '* 11
  Public fileBase As String
  Public LetterBlock As String

  Public vertexID As Integer
  Public counter As Long
  Public masterCEN As Long
  Public masterLEN As Long
  Public masterBYTES As Long
  Public masterHEX As masterHEX
  Public masterCOR As masterCOR
  
  Public totalLAST As Long
  Public totalRIVER As Long
  Public distID  As Long
  Public prevID As Long
  Public gridID As Long
  
  Public lowestDIST As Double
  Public dist As Double
  Public sourceID As Long
  Public targetID As Long
  Public path1 As Long
  Public path2 As Long
  Public path3 As Long
  Public path4 As Long
  Public path5 As Long
  Public path6 As Long

  Public pt1x As Double
  Public pt1y As Double
  Public pt2x As Double
  Public pt2y As Double
  Public pt3x As Double
  Public pt3y As Double
  
  
  Public path1x As Double
  Public path2x As Double
  Public path3x As Double
  Public path4x As Double
  Public path5x As Double
  Public path6x As Double
  
  Public path1y As Double
  Public path2y As Double
  Public path3y As Double
  Public path4y As Double
  Public path5y As Double
  Public path6y As Double
  
  Public targetX  As Double
  Public sourceX As Double
 
  Public targetY As Double
  Public sourceY As Double
  
  Public startX As Double
  Public startY As Double
  Public foundX  As Double
  Public foundY As Double
  Public startID As Long
  Public assistID As Integer
   
  ''changed aug 11th
  Public filelen_a As Long
  Public filepos As Long
  Public pnt, numparts1, numpoints1
  Public k As Long
  

  Public aa1 As RiverLineShpHeader    ' 100 byte header
  Public pp1 As RiverLineShpRecord
  Public ff1 As RiverLineineShpVertices
  Public gg1 As RiverLineineShpParts
  Public hh1 As RiverLineineShpPoints


  Public paths(40000) As path
  Public paths2(40000) As path
  Public Acc(40000) As SegFlow
  
  Public unique As Boolean
  


  Public hectares As Double
  

  Public totalHEX As Long
  Public dist1 As Double
  Public distSMALL As Double
  Public DistHEX As Long
  Public HexValue As Long
  Public increment As Long
  Public nodeprev As Long
  Public temp As String * 60
  Public workspace As String
  Public shapefile As String
  
  Public shapefile1 As String
  Public shapefile2 As String
  Public shapefile3 As String
  
  Public output1 As String
  Public output2 As String

  Public HighFreq As Integer

  Public LineID As Integer
  Public StartRec As Integer
  
  Public f3 As String
  Public f4 As String
  Public f5 As String
  Public f6 As String
  Public fso As Variant
 
  Public f13 As String
  Public f14 As String
  Public f15 As String
  Public f16 As String
  
  Public utmxMax, utmxMin, utmyMax, utmyMin As Double
  Public vertices As Integer
  Public ppx As Long
  Public tag9hex As String
  Public ppy, c2, ppxStart As Long
  Public tag9hex1 As String
  Public tag9hex2 As String
  Public tag9hex3 As String
  Public tag9hex4 As String
 Public temp1 As Byte
 Public temp2 As Byte
 Public temp3 As Byte
 Public temp4 As Byte

'  projection variables

   Public angle1 As Double
   Public angle2 As Double
   Public angle3 As Double
   Public angle4 As Double
   Public xx As Double
   Public yy As Double
   Public zz As Double
   Public a As Double
   Public e1 As Double
   Public e2 As Double
   Public ep2 As Double
   Public offsetX As Double
   Public offsety As Double
   Public m1 As Double
   Public m2 As Double
   Public q1 As Double
   Public q2 As Double
   Public q3 As Double
   Public q0 As Double
   Public n As Double
   Public c As Double
   Public p0 As Double
   Public q As Double
   Public p As Double
   Public theta As Double
   Public angleP As Double
   Public t As Double
   Public m As Double
   Public albX As Double
   Public Xm As Double
   Public Ba As Double
   Public series1 As Double
   Public u As Double
   Public op As Double
   Public c1 As Double
   Public n1 As Double
   Public t1 As Double
   Public r1 As Double
   Public d1 As Double
   Public w1 As Double
   Public w2 As Double
   Public w3 As Double
   Public w4 As Double
   Public w5 As Double
   Public g1 As Double
   Public g2 As Double
   Public g3 As Double
   Public lat As Double


'  Intersect
   
   Public m10 As Double
   Public b10 As Double
   Public m20 As Double
   Public b20 As Double
   Public x10 As Double
   Public y10 As Double
   Public x20 As Double
   Public y20 As Double
   Public x30 As Double
   Public y30 As Double
   Public x40 As Double
   Public y40 As Double
   Public x50 As Double
   Public y50 As Double
  ' Public d As Integer
  ' Public found As Integer


