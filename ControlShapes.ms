/*
    ControlShapes.ms
    "Control Shapes" - customizable rig-control spline objects for 3ds Max 2027.

    Create panel > Shapes > Control Shapes > Control Shape

    The shapes themselves live in ControlShapes_Data.ms (same folder). This
    file only reads that table and applies the object's parameters, so a new
    type needs no change here.

    The build handler fills the shape through Autodesk.Max.MaxPlus
    (MaxPlusDotNet.dll, shipped in the 3ds Max root folder). That is the same
    route the Max Creation Graph spline template uses; the regular MAXScript
    spline functions do not accept the simpleSpline bezierShape value.
*/

global ControlShapes_Data
global ControlShapes_Aliases

(
    local dataFile = (getFilenamePath (getThisScriptFilename())) + "ControlShapes_Data.ms"
    if doesFileExist dataFile then fileIn dataFile
    else if ControlShapes_Data == undefined do
        format "Control Shapes: data file not found: %\n" dataFile
)

plugin simpleSpline ControlShape
    name:"Control Shape"
    classID:#(0x6c3a51e7, 0x2b9d40f3)
    category:"Control Shapes"
    version:1
(
    local shapeWrap                 -- MaxPlus wrapper around the bezierShape pointer
    local knotCorner, knotBezier, knotBezierCorner, knotAuto
    local lineLine, lineCurve
    local lastWarning = ""

    parameters main rollout:params
    (
        -- Saved by name, never by dropdown index, so scenes survive new types.
        shapeType   type:#string     default:"Circle"

        size        type:#worldUnits default:10  ui:spSize
        lengthMult  type:#float      default:1   ui:spLength
        widthMult   type:#float      default:1   ui:spWidth
        heightMult  type:#float      default:1   ui:spHeight

        -- 1 = X, 2 = Y, 3 = Z (axis the shape normal points along)
        orientation type:#integer    default:3   ui:rbAxis

        offsetX     type:#worldUnits default:0   ui:spOffX
        offsetY     type:#worldUnits default:0   ui:spOffY
        offsetZ     type:#worldUnits default:0   ui:spOffZ

        rotX        type:#float      default:0   ui:spRotX
        rotY        type:#float      default:0   ui:spRotY
        rotZ        type:#float      default:0   ui:spRotZ

        mirrorX     type:#boolean    default:false ui:cbMirX
        mirrorY     type:#boolean    default:false ui:cbMirY
        mirrorZ     type:#boolean    default:false ui:cbMirZ

        -- Symmetry keeps the shape and adds its mirror image across the pivot.
        symmetryX   type:#boolean    default:false ui:cbSymX
        symmetryY   type:#boolean    default:false ui:cbSymY
        symmetryZ   type:#boolean    default:false ui:cbSymZ
    )

    fn typeNames =
    (
        if classOf ControlShapes_Data == Array then (for e in ControlShapes_Data collect e[1]) else #()
    )

    -- Maps a renamed type's old name to its current one; other names pass through.
    fn currentName typeName =
    (
        local result = typeName
        if classOf ControlShapes_Aliases == Array do
            for a in ControlShapes_Aliases do
                if (stricmp a[1] typeName) == 0 do result = a[2]
        result
    )

    -- Returns the spline list for a type name, or undefined when the name is unknown.
    fn findShape typeName =
    (
        local found = undefined
        local wanted = currentName typeName
        if classOf ControlShapes_Data == Array do
            for e in ControlShapes_Data while found == undefined do
                if (stricmp e[1] wanted) == 0 do found = e[2]
        found
    )

    fn initBridge =
    (
        dotnet.loadAssembly ((getDir #maxroot) + "MaxPlusDotNet.dll")
        shapeWrap = (dotNetClass "Autodesk.Max.MaxPlus.BezierShape")._CreateWrapper undefined
        local kt = dotNetClass "Autodesk.Max.MaxPlus.SplineKnot+KnotType"
        local lt = dotNetClass "Autodesk.Max.MaxPlus.SplineKnot+LineType"
        knotCorner       = kt.CornerKnot
        knotBezier       = kt.BezierKnot
        knotBezierCorner = kt.BezierCornerKnot
        knotAuto         = kt.AutoKnot
        lineLine         = lt.LineLineType
        lineCurve        = lt.CurveLineType
    )

    fn toP3 p = dotNetObject "Autodesk.Max.MaxPlus.Point3" p.x p.y p.z

    -- Unit shape -> object space. Order: multipliers and size, rotation,
    -- orientation axis, offset, then mirror about the pivot. Symmetry copies
    -- are added afterwards, see symmetryTMs.
    fn shapeTM =
    (
        local tm = scaleMatrix ([widthMult, lengthMult, heightMult] * size)
        tm = tm * ((eulerAngles rotX rotY rotZ) as matrix3)
        case orientation of
        (
            1: tm = tm * (rotateYMatrix 90)
            2: tm = tm * (rotateXMatrix -90)
        )
        tm = tm * (transMatrix [offsetX, offsetY, offsetZ])
        tm * (scaleMatrix [(if mirrorX then -1 else 1), (if mirrorY then -1 else 1), (if mirrorZ then -1 else 1)])
    )

    -- One matrix per copy to draw. Without symmetry that is the identity
    -- alone; every ticked axis doubles the list with a mirrored set.
    fn symmetryTMs =
    (
        local tms = #(matrix3 1)
        local flips = #()
        if symmetryX do append flips [-1, 1, 1]
        if symmetryY do append flips [1, -1, 1]
        if symmetryZ do append flips [1, 1, -1]
        for f in flips do
        (
            local mirrored = for m in tms collect (m * (scaleMatrix f))
            join tms mirrored
        )
        tms
    )

    fn addSpline splineDef tm =
    (
        local knots = splineDef[2]
        if knots.count > 0 do
        (
            local sp = shapeWrap.NewSpline()
            for i = 1 to knots.count do
            (
                local k = knots[i]
                local nextK = knots[(if i == knots.count then 1 else i + 1)]
                local p = k[2] * tm
                local hasVecs = k.count >= 4 and (k[1] == #bezier or k[1] == #bezierCorner)
                local pIn  = if hasVecs then k[3] * tm else p
                local pOut = if hasVecs then k[4] * tm else p
                local kType = case k[1] of
                (
                    #bezier:       knotBezier
                    #bezierCorner: knotBezierCorner
                    #smooth:       knotAuto
                    default:       knotCorner
                )
                local lType = if k[1] == #corner and nextK[1] == #corner then lineLine else lineCurve
                sp.AddKnot (dotNetObject "Autodesk.Max.MaxPlus.SplineKnot" kType lType (toP3 p) (toP3 pIn) (toP3 pOut))
            )
            if splineDef[1] then sp.SetClosed() else sp.SetOpen()
            sp.ComputeBezPoints()
        )
    )

    fn warnOnce msg =
    (
        if msg != lastWarning do
        (
            lastWarning = msg
            format "Control Shapes: %\n" msg
        )
    )

    on buildShape do
    (
        if shapeWrap == undefined do initBridge()
        try
        (
            shapeWrap._SetValue bezierShape
            shapeWrap.NewShape()
            local splines = findShape shapeType
            if splines == undefined then
                warnOnce ("unknown type \"" + shapeType + "\"; drawing nothing.")
            else
            (
                local baseTM = shapeTM()
                for symTM in symmetryTMs() do
                (
                    local tm = baseTM * symTM
                    for s in splines do addSpline s tm
                )
            )
            shapeWrap.UpdateSels()
            shapeWrap.InvalidateGeomCache()
        )
        catch
        (
            warnOnce ("build failed for type \"" + shapeType + "\": " + (getCurrentException()))
        )
        shapeWrap._SetValue undefined
    )

    rollout params "Control Shape"
    (
        dropdownlist ddType "Type:" items:#() height:44
        colorpicker cpWire "Wire color: " color:[0,255,0] modal:false align:#left

        group "Size"
        (
            spinner spSize   "Size: "   type:#worldunits range:[0, 1e9, 10]
            spinner spLength "Length: " type:#float range:[0, 1e6, 1] scale:0.01
            spinner spWidth  "Width: "  type:#float range:[0, 1e6, 1] scale:0.01
            spinner spHeight "Height: " type:#float range:[0, 1e6, 1] scale:0.01
        )
        group "Orientation"
        (
            radiobuttons rbAxis labels:#("X", "Y", "Z") columns:3 default:3
        )
        group "Offset"
        (
            spinner spOffX "X: " type:#worldunits range:[-1e9, 1e9, 0]
            spinner spOffY "Y: " type:#worldunits range:[-1e9, 1e9, 0]
            spinner spOffZ "Z: " type:#worldunits range:[-1e9, 1e9, 0]
        )
        group "Rotation"
        (
            spinner spRotX "X: " type:#float range:[-1e6, 1e6, 0]
            spinner spRotY "Y: " type:#float range:[-1e6, 1e6, 0]
            spinner spRotZ "Z: " type:#float range:[-1e6, 1e6, 0]
        )
        group "Mirror"
        (
            checkbox cbMirX "X" across:3
            checkbox cbMirY "Y"
            checkbox cbMirZ "Z"
        )
        group "Symmetry"
        (
            checkbox cbSymX "X" across:3
            checkbox cbSymY "Y"
            checkbox cbSymZ "Z"
        )

        fn ownerNodes = (refs.dependentNodes this)

        on params open do
        (
            local names = typeNames()
            local idx = 0
            local wanted = currentName shapeType
            for i = 1 to names.count while idx == 0 do
                if (stricmp names[i] wanted) == 0 do idx = i
            -- A type that is missing from the data file stays listed, so
            -- opening the panel never rewrites what the scene stored.
            if idx == 0 do
            (
                append names shapeType
                idx = names.count
            )
            ddType.items = names
            ddType.selection = idx

            local nodes = ownerNodes()
            if nodes.count > 0 do cpWire.color = nodes[1].wirecolor
        )

        on ddType selected i do shapeType = ddType.items[i]

        on cpWire changed c do
        (
            for n in ownerNodes() do n.wirecolor = c
        )
    )

    tool create
    (
        on mousePoint click do case click of
        (
            1: (
                nodeTM.translation = gridPoint
                size = 0
            )
            2: #stop
        )
        on mouseMove click do
        (
            if click == 2 do size = 2 * (length gridDist)
        )
    )
)
