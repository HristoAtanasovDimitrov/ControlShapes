/*
    test_ControlShapes.ms
    Test for the "Control Shapes" plugin. Run it from Scripting > Run Script.

    WARNING: this resets the current scene. Save your work first.

    What it does:
      1. Creates one Control Shape of every type in a grid.
      2. Checks each object's spline and knot count and its size against the
         data table.
      3. Changes every parameter once and checks the first knot lands where
         the documented transform order says it should.
         Then ticks Symmetry and checks the spline count doubles per axis.
      4. Checks Link, Position Constraint, wire color, animation and Edit Spline.
      5. Saves the scene, resets, reloads, and checks every object again.
      6. Inserts a dummy type at the top of the table to prove objects are
         stored by name and not by dropdown index.
      7. Switches one object through every type.

    Prints PASS/FAIL per type to the Listener. The full report is also kept
    in the global string ControlShapes_TestReport.
*/

global ControlShapes_TestReport = ""

(
    local scriptDir = getFilenamePath (getThisScriptFilename())
    local sceneFile = scriptDir + "test_ControlShapes_scene.max"
    local report = stringStream ""

    fn say msg = (format "%\n" msg; format "%\n" msg to:report)

    -- Grid layout, one row per array.
    local grid = #(
        #("Cross", "Cross Diagonal", "Cross Asterisk", "AxisTripod", "Circle", "Circle Half", "Circle Pointy", "Donut"),
        #("Sphere", "Sphere Hemi", "Rectangle", "Box", "Triangle", "Cone", "Cylinder", "Arrow"),
        #("Arrow Double", "Arrow Circle", "Arrow Cylinder", "Arrow Cross", "Arrow Mixed", "Cross Flat", "Drop", "Star"),
        #("Star Smooth", "Peanut", "Gear", "Character", "Eye", "Lips", "Hand", "Foot"),
        #("Shoe", "Four Arrows", "Four Pyramids", "Four Triangles", "IK", "Sphere Icosa", "Sphere Geo", "Face"),
        #("Nose", "None", "Arrow Arc", "Arrow Circle Double", "Arrow Rotate", "Arrow Rotate Double",
            "Arrow Cross Circle", "Arrow Cross Square", "Arrow Move Rotate")
    )
    local expectedOrder = #("Arrow", "Arrow Arc", "Arrow Circle", "Arrow Circle Double", "Arrow Cross",
        "Arrow Cross Circle", "Arrow Cross Square", "Arrow Cylinder",
        "Arrow Double", "Arrow Mixed", "Arrow Move Rotate", "Arrow Rotate", "Arrow Rotate Double",
        "AxisTripod", "Box", "Character", "Circle", "Circle Half", "Circle Pointy", "Cone", "Cross", "Cross Asterisk",
        "Cross Diagonal", "Cross Flat", "Cylinder", "Donut", "Drop", "Eye", "Face", "Foot", "Four Arrows",
        "Four Pyramids", "Four Triangles", "Gear", "Hand", "IK", "Lips", "None", "Nose", "Peanut", "Rectangle",
        "Shoe", "Sphere", "Sphere Geo", "Sphere Hemi", "Sphere Icosa", "Star", "Star Smooth", "Triangle")

    local spacing = 28.0
    local baseSize = 20.0

    -- Values every parameter is changed to.
    local newSize = 30.0
    local newMult = [0.8, 1.5, 1.2]          -- width, length, height
    local newOrient = 1
    local newOffset = [5, -4, 3]
    local newRot = [10, 20, 30]

    fn dataFor typeName =
    (
        local found = undefined
        for e in ControlShapes_Data while found == undefined do
            if (stricmp e[1] typeName) == 0 do found = e[2]
        found
    )

    fn expectedCounts typeName =
    (
        local ns = 0, nk = 0
        for s in (dataFor typeName) where s[2].count > 0 do (ns += 1; nk += s[2].count)
        #(ns, nk)
    )

    -- Collapses a copy and returns #(splines, knots, curve extents, first knot in object space)
    fn measureShape node =
    (
        local c = copy node
        convertToSplineShape c
        local ns = numSplines c
        local nk = 0
        for s = 1 to ns do nk += numKnots c s
        local first = if ns > 0 then ((getKnotPoint c 1 1) * (inverse node.transform)) else undefined
        -- Size of the curve itself. The node bounding box is no use here
        -- because it also encloses the bezier handles.
        local lo = [1e9, 1e9, 1e9], hi = [-1e9, -1e9, -1e9]
        for s = 1 to ns do for seg = 1 to (numSegments c s) do for i = 0 to 16 do
        (
            local p = interpBezier3D c s seg (i / 16.0)
            lo = [amin lo.x p.x, amin lo.y p.y, amin lo.z p.z]
            hi = [amax hi.x p.x, amax hi.y p.y, amax hi.z p.z]
        )
        local res = #(ns, nk, (if ns > 0 then hi - lo else [0,0,0]), first)
        delete c
        res
    )

    -- Independent copy of the documented transform order.
    fn expectedFirstKnot typeName =
    (
        local p = undefined
        for s in (dataFor typeName) while p == undefined do
            if s[2].count > 0 do p = s[2][1][2]
        if p != undefined do
        (
            local tm = scaleMatrix ([newMult.x, newMult.y, newMult.z] * newSize)
            tm = tm * ((eulerAngles newRot.x newRot.y newRot.z) as matrix3)
            tm = tm * (rotateYMatrix 90)                -- orientation X
            tm = tm * (transMatrix newOffset)
            tm = tm * (scaleMatrix [-1, -1, -1])        -- mirror X, Y, Z
            p = p * tm
        )
        p
    )

    fn changeAll node =
    (
        node.size = newSize
        node.widthMult = newMult.x
        node.lengthMult = newMult.y
        node.heightMult = newMult.z
        node.orientation = newOrient
        node.offsetX = newOffset.x
        node.offsetY = newOffset.y
        node.offsetZ = newOffset.z
        node.rotX = newRot.x
        node.rotY = newRot.y
        node.rotZ = newRot.z
        node.mirrorX = true
        node.mirrorY = true
        node.mirrorZ = true
    )

    fn paramsMatch node =
    (
        (abs (node.size - newSize)) < 0.001 and \
        (abs (node.widthMult - newMult.x)) < 0.001 and (abs (node.lengthMult - newMult.y)) < 0.001 and \
        (abs (node.heightMult - newMult.z)) < 0.001 and node.orientation == newOrient and \
        (distance [node.offsetX, node.offsetY, node.offsetZ] newOffset) < 0.001 and \
        (distance [node.rotX, node.rotY, node.rotZ] newRot) < 0.001 and \
        node.mirrorX and node.mirrorY and node.mirrorZ
    )

    fn nodeName typeName = "CS_" + typeName

    local allTypes = #()
    for row in grid do join allTypes row
    local results = #()         -- #(typeName, #(failure strings))
    local globalFails = #()

    fn failsFor typeName =
    (
        local r = undefined
        for e in results while r == undefined do if e[1] == typeName do r = e[2]
        r
    )

    if not (checkForSave()) then
        say "Control Shapes test cancelled: scene not saved."
    else if classOf ControlShapes_Data != Array or ControlShape == undefined then
        say "Control Shapes test: plugin not loaded. Run ControlShapes.ms first."
    else
    (
        resetMaxFile #noPrompt
        say "=== Control Shapes test ==="

        -- Table checks
        local tableNames = for e in ControlShapes_Data collect e[1]
        if tableNames.count != expectedOrder.count do append globalFails ("table has " + tableNames.count as string + " types, expected " + expectedOrder.count as string)
        for i = 1 to expectedOrder.count do
            if tableNames[i] != expectedOrder[i] do
                append globalFails ("dropdown position " + i as string + " is \"" + tableNames[i] as string + "\", expected \"" + expectedOrder[i] + "\"")
        for t in expectedOrder where (findItem allTypes t) == 0 do append globalFails ("type missing from test grid: " + t)

        -- 1-3. Create, measureShape, change parameters
        for r = 1 to grid.count do for c = 1 to grid[r].count do
        (
            local t = grid[r][c]
            local fails = #()
            append results #(t, fails)
            try
            (
                local n = ControlShape name:(nodeName t) shapeType:t size:baseSize \
                    pos:[(c - 1) * spacing, -(r - 1) * spacing, 0] wirecolor:(color 255 200 0)
                if classOf n != ControlShape do append fails "wrong class"
                if superClassOf n != shape do append fails "not a shape"
                if (getNodeByName (nodeName t)) != n do append fails "not selectable by name"

                local want = expectedCounts t
                local got = measureShape n
                if got[1] != want[1] do append fails ("splines " + got[1] as string + " != " + want[1] as string)
                if got[2] != want[2] do append fails ("knots " + got[2] as string + " != " + want[2] as string)
                if want[1] > 0 do
                (
                    local maxDim = amax #(got[3].x, got[3].y, got[3].z)
                    if (abs (maxDim - baseSize)) > 0.02 * baseSize do
                        append fails ("size " + maxDim as string + " != " + baseSize as string)
                )

                changeAll n
                if not (paramsMatch n) do append fails "parameter readback"
                local got2 = measureShape n
                if got2[1] != want[1] or got2[2] != want[2] do append fails "counts changed after parameter edit"
                local wantKnot = expectedFirstKnot t
                if wantKnot != undefined do
                    if (distance got2[4] wantKnot) > 0.01 do
                        append fails ("first knot " + got2[4] as string + " != " + wantKnot as string)

                -- Symmetry: each ticked axis doubles the splines; the first copy stays put.
                n.symmetryX = true
                local sym1 = measureShape n
                n.symmetryY = true
                n.symmetryZ = true
                local sym3 = measureShape n
                if sym1[1] != want[1] * 2 or sym1[2] != want[2] * 2 do append fails "symmetry X: counts not doubled"
                if sym3[1] != want[1] * 8 or sym3[2] != want[2] * 8 do append fails "symmetry XYZ: counts not times 8"
                if wantKnot != undefined do
                    if (distance sym3[4] wantKnot) > 0.01 do append fails "symmetry moved the original shape"
                if want[1] > 0 do
                (
                    -- the X copy must be the mirror image: extents symmetric about the pivot
                    local c = copy n
                    convertToSplineShape c
                    local firstCopy = (getKnotPoint c (want[1] + 1) 1) * (inverse n.transform)
                    delete c
                    if (distance firstCopy [-wantKnot.x, wantKnot.y, wantKnot.z]) > 0.01 do
                        append fails "symmetry X: copy is not the mirror image"
                )
                n.symmetryY = false
                n.symmetryZ = false
            )
            catch (append fails ("exception: " + (getCurrentException())))
        )

        -- 4. Rigging behaviour, on the Circle
        try
        (
            local n = getNodeByName (nodeName "Circle")
            local startPos = n.pos
            local p = Point name:"CS_TestParent" pos:[0, 0, 50]
            n.parent = p
            p.pos = [0, 0, 80]
            if (distance n.pos (startPos + [0, 0, 30])) > 0.001 do append globalFails "Link: child did not follow parent"
            n.parent = undefined
            n.pos = startPos

            local pc = Position_Constraint()
            n.pos.controller = pc
            pc.appendTarget p 100
            if (distance n.pos p.pos) > 0.001 do append globalFails "Position Constraint: did not snap to target"
            n.pos.controller = Position_XYZ()
            n.pos = startPos
            delete p

            n.wirecolor = color 10 200 30
            if n.wirecolor != (color 10 200 30) do append globalFails "wire color not applied"

            with animate on (at time 10 n.size = 60)
            if (abs ((at time 10 n.size) - 60)) > 0.001 or (abs ((at time 0 n.size) - newSize)) > 0.001 do
                append globalFails "Size animation"
            deleteKeys n #allKeys
            n.size = newSize

            addModifier n (Edit_Spline())
            if classOf n != SplineShape do append globalFails "Edit Spline: result is not a SplineShape"
            deleteModifier n 1

            local m = getNodeByName (nodeName "None")
            if not (isValidNode m) do append globalFails "None: node is not valid"
        )
        catch (append globalFails ("rigging checks exception: " + (getCurrentException())))

        -- 5. Save, reset, reload
        local reloaded = false
        try
        (
            if not (saveMaxFile sceneFile quiet:true) do append globalFails "saveMaxFile failed"
            resetMaxFile #noPrompt
            if objects.count != 0 do append globalFails "reset left objects behind"
            reloaded = loadMaxFile sceneFile quiet:true
            if not reloaded do append globalFails "loadMaxFile failed"
        )
        catch (append globalFails ("save/reload exception: " + (getCurrentException())))

        if reloaded do for t in allTypes do
        (
            local fails = failsFor t
            try
            (
                local n = getNodeByName (nodeName t)
                if n == undefined then append fails "missing after reload"
                else
                (
                    if classOf n != ControlShape do append fails "reload: wrong class"
                    if n.shapeType != t do append fails ("reload: type is \"" + n.shapeType + "\"")
                    if not (paramsMatch n) do append fails "reload: parameters changed"
                    if not n.symmetryX or n.symmetryY or n.symmetryZ do append fails "reload: symmetry changed"
                    local want = expectedCounts t      -- Symmetry X is still on, so two copies
                    local got = measureShape n
                    if got[1] != want[1] * 2 or got[2] != want[2] * 2 do append fails "reload: counts differ"
                    local wantKnot = expectedFirstKnot t
                    if wantKnot != undefined do
                        if (distance got[4] wantKnot) > 0.01 do append fails "reload: first knot moved"
                )
            )
            catch (append fails ("reload exception: " + (getCurrentException())))
        )

        -- 6. A new type inserted at the top must not disturb existing objects
        if reloaded do
        (
            insertItem #("__TestInserted", #(#(false, #(#(#corner, [0,0,0]), #(#corner, [0.5,0,0]))))) ControlShapes_Data 1
            try
            (
                for t in allTypes do
                (
                    local n = getNodeByName (nodeName t)
                    if n != undefined do
                    (
                        n.offsetX += 1          -- forces a rebuild against the shifted table
                        n.offsetX -= 1
                        local want = expectedCounts t
                        local got = measureShape n
                        if n.shapeType != t or got[1] != want[1] * 2 or got[2] != want[2] * 2 do
                            append (failsFor t) "changed when a new type was inserted"
                    )
                )
            )
            catch (append globalFails ("insert-type exception: " + (getCurrentException())))
            deleteItem ControlShapes_Data 1
        )

        -- 7. One object through every type, then an unknown one
        try
        (
            local sw = ControlShape name:"CS_TypeSwitch" size:baseSize pos:[0, spacing * 2, 0]
            for t in expectedOrder do
            (
                sw.shapeType = t
                local want = expectedCounts t
                local got = measureShape sw
                if got[1] != want[1] or got[2] != want[2] do append (failsFor t) "type switch: counts differ"
            )
            -- a renamed type must still build from its old name
            sw.shapeType = "IKFK"
            local wantIK = expectedCounts "IK"
            local gotIK = measureShape sw
            if gotIK[1] != wantIK[1] or gotIK[2] != wantIK[2] do append globalFails "alias: old name IKFK does not build IK"
            sw.shapeType = "__NoSuchType"
            local got = measureShape sw
            if got[1] != 0 or not (isValidNode sw) do append globalFails "unknown type: object should be empty but valid"
            delete sw
        )
        catch (append globalFails ("type switch exception: " + (getCurrentException())))

        -- Report
        local passCount = 0
        say "Type                 Result"
        say "-------------------  ------"
        for t in expectedOrder do
        (
            local fails = failsFor t
            local label = t
            while label.count < 19 do label += " "
            if fails == undefined then say (label + "  FAIL  (not tested)")
            else if fails.count == 0 then (passCount += 1; say (label + "  PASS"))
            else
            (
                local msg = ""
                for f in fails do msg += (if msg == "" then "" else "; ") + f
                say (label + "  FAIL  " + msg)
            )
        )
        say "-------------------  ------"
        if globalFails.count == 0 then say "General checks       PASS"
        else for g in globalFails do say ("General checks       FAIL  " + g)
        say ("RESULT: " + passCount as string + " of " + expectedOrder.count as string + " types PASS, " + \
            globalFails.count as string + " general failure(s)")
        say ("Scene saved to: " + sceneFile)
    )

    ControlShapes_TestReport = report as string
)
