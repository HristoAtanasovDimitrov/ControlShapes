/*
    install.ms
    Installs the "Control Shapes" plugin for the current user.

    Run it from Scripting > Run Script, or drag it into a viewport. It copies
    ControlShapes.ms and ControlShapes_Data.ms from this folder to the user
    startup scripts folder, replacing any earlier copy, and loads the plugin
    so it is usable without restarting 3ds Max.
*/

(
    local srcDir = getFilenamePath (getThisScriptFilename())
    -- getDir returns the folder without a trailing slash
    local dstDir = (getDir #userStartupScripts) + "\\"
    local files = #("ControlShapes.ms", "ControlShapes_Data.ms")
    local ok = true

    for f in files do
    (
        local src = srcDir + f
        local dst = dstDir + f
        if not (doesFileExist src) then
        (
            format "Control Shapes install: missing %\n" src
            ok = false
        )
        else
        (
            if doesFileExist dst do deleteFile dst      -- copyFile does not overwrite
            if not (copyFile src dst) do
            (
                format "Control Shapes install: could not copy % to %\n" f dstDir
                ok = false
            )
        )
    )

    if ok then
    (
        fileIn (dstDir + "ControlShapes.ms")
        local msg = "Control Shapes installed to:\n" + dstDir + \
            "\n\nCreate panel > Shapes > Control Shapes > Control Shape"
        format "%\n" msg
        messageBox msg title:"Control Shapes"
    )
    else
        messageBox "Control Shapes was not installed. See the MAXScript Listener for details." title:"Control Shapes"
)
