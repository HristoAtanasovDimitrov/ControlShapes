# Control Shapes

[![Release](https://img.shields.io/github/v/release/HristoAtanasovDimitrov/ControlShapes)](https://github.com/HristoAtanasovDimitrov/ControlShapes/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/HristoAtanasovDimitrov/ControlShapes/total)](https://github.com/HristoAtanasovDimitrov/ControlShapes/releases)
[![License: MIT](https://img.shields.io/github/license/HristoAtanasovDimitrov/ControlShapes)](LICENSE)
![3ds Max 2027](https://img.shields.io/badge/3ds%20Max-2027-0696D7)
![MAXScript](https://img.shields.io/badge/language-MAXScript-1f8a70)
![Windows](https://img.shields.io/badge/platform-Windows-555555)
![49 shape types](https://img.shields.io/badge/shape%20types-49-8a4fff)

A scripted shape plugin for 3ds Max 2027 that adds one object, Control Shape, for building rig controls. The object is a real spline shape, so it works with Link, constraints, wire color and Edit Spline. It ships with 49 shape types, and you add more by editing a data file.

![All 49 Control Shape types in a 3ds Max viewport](docs/types.png)

## Files

| File | Purpose |
|---|---|
| `ControlShapes.ms` | The plugin class, its parameters and its rollout |
| `ControlShapes_Data.ms` | The shape tables, one entry per type |
| `install.ms` | Copies the two files above to your user startup scripts folder |
| `test_ControlShapes.ms` | Test script. It resets the scene, so save first |
| `LICENSE` | MIT license |
| `docs\` | Screenshots used on this page |

## Install

1. Download the zip from the [latest release](https://github.com/HristoAtanasovDimitrov/ControlShapes/releases/latest) and unzip it.
2. In 3ds Max, choose Scripting > Run Script and pick `install.ms`.
3. Click OK on the confirmation box.

The plugin loads straight away and again on every start. The files go to the folder that `getDir #userStartupScripts` returns, which is normally `%LOCALAPPDATA%\Autodesk\3dsMax\2027 - 64bit\ENU\scripts\startup`.

To try it without installing, run `ControlShapes.ms` directly. Keep `ControlShapes_Data.ms` in the same folder.

To uninstall, delete `ControlShapes.ms` and `ControlShapes_Data.ms` from the startup scripts folder. Scenes that contain Control Shape objects need the plugin to open correctly.

## Usage

1. Open the Create panel and click Shapes.
2. Pick "Control Shapes" in the category dropdown.
3. Click "Control Shape", then click and drag in a viewport. The drag sets Size.
4. Open the Modify panel to change the type and the other settings.

From MAXScript:

```maxscript
c = ControlShape shapeType:"Arrow Cross" size:25 wirecolor:yellow
c.orientation = 1      -- 1 = X, 2 = Y, 3 = Z
c.offsetZ = 10
```

### Parameters

<table>
<tr>
<td valign="top"><img src="docs/ui.png" alt="The Control Shape rollout in the Modify panel" width="178"><br><sub>Control&nbsp;Shape&nbsp;rollout,&nbsp;Modify&nbsp;panel</sub></td>
<td valign="top">

| Parameter | MAXScript name | Notes |
|---|---|---|
| Type | `shapeType` | Stored as the type name.<br>Not animatable |
| Wire color | node `wirecolor` | The swatch sets the color<br>of the object's node |
| Size | `size` | Overall size. A size of 20 gives<br>a shape 20 units across |
| Length<br>Width<br>Height | `lengthMult`<br>`widthMult`<br>`heightMult` | Multipliers along Y, X and Z<br>of the shape |
| Orientation | `orientation` | The axis the shape normal<br>points along:<br>1 = X, 2 = Y, 3 = Z |
| Offset X, Y, Z | `offsetX`<br>`offsetY`<br>`offsetZ` | Moves the shape away<br>from the pivot |
| Rotation X, Y, Z | `rotX`<br>`rotY`<br>`rotZ` | Degrees. Rotates the shape<br>around its own center |
| Mirror X, Y, Z | `mirrorX`<br>`mirrorY`<br>`mirrorZ` | Flips the shape about the pivot |
| Symmetry X, Y, Z | `symmetryX`<br>`symmetryY`<br>`symmetryZ` | Keeps the shape and adds<br>its mirror image |

Everything except Type can be animated.

</td>
</tr>
</table>

The pivot never moves. Offset, rotation, mirror and symmetry change only the drawn shape, so the pivot can stay on the joint.

The settings are applied in this order: multipliers and size, rotation, orientation, offset, mirror. Mirror comes last, so it also flips the offset. A left and a right control can therefore share the same settings apart from one Mirror checkbox.

Symmetry is applied after all of that. Each ticked axis adds a mirrored copy across the pivot, inside the same object: one axis draws the shape twice, two axes four times, all three eight times. Give the shape an Offset first, otherwise the copies land on top of each other. Use Mirror to flip a shape and Symmetry to get both sides at once.

### Types

Arrow, Arrow Arc, Arrow Circle, Arrow Circle Double, Arrow Cross, Arrow Cross Circle, Arrow Cross Square, Arrow Cylinder, Arrow Double, Arrow Mixed, Arrow Move Rotate, Arrow Rotate, Arrow Rotate Double, AxisTripod, Box, Character, Circle, Circle Half, Circle Pointy, Cone, Cross, Cross Asterisk, Cross Diagonal, Cross Flat, Cylinder, Donut, Drop, Eye, Face, Foot, Four Arrows, Four Pyramids, Four Triangles, Gear, Hand, IK, Lips, None, Nose, Peanut, Rectangle, Shoe, Sphere, Sphere Geo, Sphere Hemi, Sphere Icosa, Star, Star Smooth, Triangle.

"None" draws nothing. The object stays valid and you can still select it by name.

The 3D types (Box, Cone, Cylinder, Arrow Cylinder, AxisTripod, Four Pyramids, the Sphere types and the three Cross types) are wireframes made of several splines. They are not meshes.

### What is not included

There is no Thickness setting. The only line thickness a spline shape offers is its Rendering rollout, which builds real geometry in the viewport. That rollout is still available on the object if you want it. It is off by default.

## How to add a type

Open `ControlShapes_Data.ms` and add an entry to the `ControlShapes_Data` array. You do not need to touch `ControlShapes.ms`.

```maxscript
#("Diamond", #(
    #(true, #(
        #(#corner, [0.5,0,0]), #(#corner, [0,0.5,0]), #(#corner, [-0.5,0,0]), #(#corner, [0,-0.5,0])
    ))
)),
```

The format is:

- A type is `#("<name>", #(<spline>, <spline>, ...))`.
- A spline is `#(<closed>, #(<knot>, <knot>, ...))`, where `<closed>` is `true` or `false`.
- A knot is one of:
  - `#(#corner, [x,y,z])`
  - `#(#smooth, [x,y,z])`
  - `#(#bezier, [x,y,z], [inVec], [outVec])`
  - `#(#bezierCorner, [x,y,z], [inVec], [outVec])`

Rules for the coordinates:

- Draw the shape at unit size, between -0.5 and 0.5, centered on the origin.
- X is width, Y is length and Z is height. Draw flat shapes in the XY plane.
- `inVec` and `outVec` are absolute positions, in the same space as the knot. They are not offsets from it.

After saving the file, run `ControlShapes.ms` again or restart 3ds Max. The new type appears in the Type dropdown at the position it has in the array.

### Keeping old scenes working

Scenes store the type by name, so you can add a type anywhere in the array and reorder the array without breaking saved scenes. If you rename a type that scenes already use, add the old name to `ControlShapes_Aliases` at the bottom of the data file, as `#("<old name>", "<current name>")`, and those scenes keep loading. IKFK was renamed to IK this way. If a scene refers to a name that is neither in the table nor in the alias list, the object loads, draws nothing, and still shows that name in the Type dropdown. A message in the MAXScript Listener names the missing type.

## Test

Run `test_ControlShapes.ms` after loading the plugin. It resets the scene, creates one object of every type, changes every parameter, saves and reloads the scene, and prints PASS or FAIL for each type in the Listener. It writes the scene to `test_ControlShapes_scene.max` beside the script.

## How it builds the shape

The plugin is a single `plugin simpleSpline` class with an `on buildShape` handler. The 3ds Max 2027 MAXScript help lists `simpleSpline` only as a superclass used by Max Creation Graph and gives no handler or example. The regular MAXScript spline functions (`addNewSpline`, `addKnot`) do not accept the `bezierShape` value the handler receives.

The handler therefore fills the shape through `Autodesk.Max.MaxPlus.BezierShape` in `MaxPlusDotNet.dll`, which ships in the 3ds Max root folder. This is the method the Max Creation Graph spline template uses. It needs no extra files, but it is undocumented, so check the plugin again when you move to a newer 3ds Max version. `test_ControlShapes.ms` is the quickest check.

## License

MIT. See `LICENSE`.
