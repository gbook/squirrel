# squirrel-gui

A desktop viewer for squirrel packages, built with Qt Widgets for Linux and Windows.
It started as a viewer (plus **Extract to…**, which copies objects out of a package without
changing it). Editing is being added: so far the package information, subjects, studies and
series can be edited.

## Running

```bash
squirrel-gui                      # start screen: drop a .sqrl file, Open…, recent packages
squirrel-gui study.sqrl           # open a package (several files open several windows)
```

Each window holds one package. Opening another package from a window that already has
one opens a new window.

## What it shows

- **Package tree.** Subjects → studies → series, plus Experiments, Pipelines, Group analyses
  and Data dictionary. The toolbar filter searches the tree. Right-click any node for
  **Extract to…**, **Show image** (series), **Copy name**, **Copy path in package**, and
  expand/collapse.
- **Details.** Breadcrumb, title, an **Extract to…** button, and tabs for the selection:

  | Selection | Tabs |
  |---|---|
  | Package | Overview, README, Changes, Notes |
  | Subject | Overview (studies), Observations, Interventions |
  | Study | Overview (series), Analyses |
  | Series | Overview, Image, Parameters (`params.json`), Files |
  | Experiment, pipeline, group analysis, data dictionary | Overview |

- **Image tab (DICOM).** One image at a time.
  - Mouse: left-drag uses the selected tool (window/level, pan or zoom), right-drag always
    adjusts window/level, middle-drag always pans. The wheel steps through images, Ctrl+wheel
    zooms, and double-click fits the image to the window.
  - Window presets: From file, Auto (min–max), Full range. Invert. Playback.
  - Overlay text in the corners, with orientation letters.
  - DICOM header panel for the image on screen.
  - The Axial/Coronal/Sagittal buttons and the Volume slider are placeholders for NIfTI
    (3D/4D), which is planned.
- **Log panel** (View › Log) shows the library log. **Validate** checks the package.
- **Theme:** View › Theme › Follow system / Light / Dark.

## Edit package information

**Edit › Edit package information…**, the **Edit…** button in the package's details header,
or right-click the package node. The dialog edits the same fields as
`squirrel modify --operation update --object package`: name, description, license, README,
changes and notes. The name cannot be empty. Notes is usually JSON; the dialog says when it
is not, but saves it either way.

Saving runs `WriteUpdate()` on the worker, which rewrites `squirrel.json` (and the embedded
`squirrel.db`) inside the archive and sets the package date to the time of the save. A save
cannot be cancelled, and the window will not close until it finishes. If it fails, the
package is left as it was. Read-only package files cannot be edited.

## Edit subjects, studies and series

Select the object and press **F2** (Edit › Edit selected…), click **Edit…** in its details
header, or right-click it in the tree. The dialog groups the fields the library stores for
that object, with the same variable set as `squirrel modify --operation update` (run
`squirrel modify --variablelist subject` to see them):

- **Subject:** ID, alternate IDs, GUID, sex, gender, date of birth, ethnicity, race,
  enrollment group and status, notes.
- **Study:** number, date/time, modality, description, equipment, study UID, age, height,
  weight, visit type, day number, time point, notes.
- **Series:** number, date/time, description, protocol, run, series UID, experiment, and the
  BIDS fields.

Changed fields are shown in bold, and only those are saved. The dialog checks values as you
type: the ID or number is required and must not be used by another subject (or by another
study in the subject, or another series in the study), numbers and dates must parse, and
Save stays disabled until everything is valid. Dates may be partial: `1990` or `1990-05` for
a date of birth or a date of service known only to the year or month (stored as `1990-00-00`
and `1990-05-00`), and the time of a datetime is optional. The details pane shows partial
dates in their short form.

The save goes through `modify::UpdateObjectInPackage()`, the same code the CLI uses. Changing
a subject ID, study number or series number renames the folder inside the archive and moves
the files, which takes longer on a big package. After the save the tree is rebuilt: expanded
nodes and the selection are kept, and the edited object stays selected under its new name.
If the save fails, the package is read again from disk so the window shows what the file
actually holds.

## Extract to…

Works on any node, whole groups included. The library's `ExtractObject()` writes the
object's files (with their folder path inside the package) plus a `<type>.json`. For a group,
the GUI runs it once per item, each into its own folder. The package node uses `Extract()`
to unpack everything. The dialog can put the result in a new folder named after the object.

## Building

The GUI builds as part of `src/CMakeLists.txt` (target `squirrel-gui`, output
`<build>/squirrel-gui/squirrel-gui`) whenever Qt 6 Widgets is found. If it is missing, CMake
prints a warning and skips the GUI. `-DSQUIRREL_BUILD_GUI=OFF` turns it off. In Qt Creator,
open `src/CMakeLists.txt` and run the `squirrel-gui` target.

## Code layout (`src/squirrel-gui/`)

| File | Role |
|---|---|
| `packageworker.*` | Owns the `squirrel` object on its own thread and runs every library call (read, validate, extract, file listing, extracting a series' images to a temp folder, saving edits). |
| `packagesnapshot.*` | Plain copied structs describing the package for the GUI thread. The GUI never holds library objects. |
| `mainwindow.*` | Menus, toolbar, tree, log panel, status bar, drag and drop, wiring to the worker. |
| `detailspane.*`, `propertygrid.*` | The details header and tabs. |
| `imageviewer.*`, `imageview.*` | Image tab: controls, series list, header panel; the viewport (zoom, pan, overlay). |
| `dicomslice.*` | DCMTK: sorts a series' images, decodes one image with window/level, lists header tags. |
| `startpage.*`, `loadingdialog.*`, `extractdialog.*`, `editpackagedialog.*`, `objecteditdialog.*` | Start screen and dialogs (the loading dialog also shows save progress). |
| `objectedit.*` | The editable fields of a subject, study or series, loaded on the worker thread, and the `--objectdata` string sent back to the library. |
| `theme.*`, `icons.*`, `settings.*` | Fusion light/dark palettes, drawn line icons, QSettings. |

Threading follows the rules in [library-usage.md](library-usage.md#threading-rules): the
`squirrel` object stays on the worker thread for its whole life, and the GUI polls
`GetLogBuffer()` (thread-safe) to show progress.
