# squirrel(1) — Squirrel Data Package Utilities

## Synopsis

```
squirrel <command> [options] [arguments]
```

## Description

`squirrel` is a command-line tool for creating, inspecting, and modifying **squirrel data packages** (`.sqrl` files). A squirrel package is a self-contained archive that stores neuroimaging and associated data — subjects, studies, imaging series, analyses, pipelines, observations, interventions, experiments, and data dictionaries — together with a JSON manifest.

The following commands are available:

| Command | Description |
|---|---|
| `convert` | Convert a DICOM or BIDS directory into a squirrel package |
| `info` | Display information about a package or its contents |
| `explore` | Interactively browse a package in a shell |
| `merge` | Merge two or more packages into one output package |
| `modify` | Add, remove, or update objects within a package |
| `extract` | Extract objects from a package to disk |
| `validate` | Check whether a package is valid and readable |

---

## Commands

### convert

Convert an input dataset (DICOM or BIDS) into a squirrel package.

```
squirrel convert <inputdirectory> <package> --inputformat <format> [options]
```

**Arguments**

| Argument | Description |
|---|---|
| `inputdirectory` | Path to the input data directory (DICOM or BIDS) |
| `package` | Path to the output squirrel package |

**Options**

| Option | Description |
|---|---|
| `-d`, `--debug` | Enable debug logging |
| `-q`, `--quiet` | Suppress header and progress output |
| `--inputformat <format>` | Input data format: `dicom` or `bids` (required) |
| `--outputformat <format>` | Output data format: `squirrel`. Default: `squirrel` |
| `--dataformat <format>` | Output data format for DICOM input (see below). Ignored for BIDS input. Default: `nifti4dgz` |
| `--dirformat <format>` | Directory naming within the package. `orig` uses original subject IDs; `seq` uses sequential numbers. Default: `orig` |
| `--overwrite` | Overwrite an existing package at the output path |
| `--debugsql` | Log all SQL statements (for troubleshooting) |

**Input formats** (`--inputformat`)

| Value | Description |
|---|---|
| `dicom` | A directory of DICOM files |
| `bids` | A BIDS-formatted directory |

**Output formats** (`--outputformat`)

| Value | Description |
|---|---|
| `squirrel` | A squirrel package *(default)* |

**Data formats** (`--dataformat`, DICOM input only)

| Value | Description |
|---|---|
| `anon` | Anonymized DICOM |
| `nifti4d` | NIfTI 4D |
| `nifti4dgz` | NIfTI 4D gzip-compressed *(default)* |
| `nifti3d` | NIfTI 3D |
| `nifti3dgz` | NIfTI 3D gzip-compressed |
| `orig` | Original DICOM files, unmodified |

**Examples**

```
# Convert a DICOM directory
squirrel convert /data/dicoms /output/study.sqrl --inputformat dicom
squirrel convert /data/dicoms /output/study.sqrl --inputformat dicom --dataformat nifti4d --dirformat orig
squirrel convert /data/dicoms /output/study.sqrl --inputformat dicom --dataformat anon -q

# Convert a BIDS directory
squirrel convert /data/bids_study /output/study.sqrl --inputformat bids
squirrel convert /data/bids_study /output/study.sqrl --inputformat bids --overwrite
```

---

### info

Display information about a package or its contents.

```
squirrel info <package> [options]
```

**Arguments**

| Argument | Description |
|---|---|
| `package` | Path to the squirrel package |

**Options**

| Option | Description |
|---|---|
| `-d`, `--debug` | Enable debug logging |
| `--object <type>` | Object type to display (see below). Default: `package` |
| `--subjectid <id>` | Filter by subject ID |
| `--studynum <num>` | Filter by study number (requires `--subjectid`) |
| `--dataset <type>` | Amount of detail: `id`, `basic`, or `full`. Default: `full` |
| `--format <format>` | Output format: `list` or `csv`. Default: `list` |

**Object types** (`--object`)

`all`  `package`  `subject`  `study`  `series`  `observation`  `intervention`  `experiment`  `analysis`  `pipeline`  `groupanalysis`  `datadictionary`

**Examples**

```
squirrel info study.sqrl
squirrel info study.sqrl --object subject --dataset full --format csv
squirrel info study.sqrl --object study --subjectid S1234
squirrel info study.sqrl --object series --subjectid S1234 --studynum 1
```

---

### explore

Interactively browse a package's contents in a full-screen shell. The package's metadata manifest is read once at startup — the large data files are not extracted — so navigation is instant.

```
squirrel explore <package>
```

**Arguments**

| Argument | Description |
|---|---|
| `package` | Path to the squirrel package to open |

**Shell commands**

| Command | Description |
|---|---|
| `ls` | List all subjects |
| `ls <subjectID>` | List studies for a subject |
| `ls <subjectID> <studyNum>` | List series for a study |
| `info` | Show package summary |
| `info <subjectID>` | Show subject detail |
| `info <subjectID> <studyNum>` | Show study detail |
| `info <subjectID> <studyNum> <seriesNum>` | Show series detail |
| `tree` | Switch to an interactive subject → study → series tree view |
| `help` | Show the command list |
| `quit`, `exit` | Leave the shell (Ctrl-D also works) |

Command history is available with the Up/Down arrow keys; the transcript pane can be scrolled with the mouse wheel, Ctrl+Up/Down, or PageUp/PageDown.

**Tree view** (`tree`)

The `tree` command switches the shell into a full-screen, navigable tree of the package's subjects, studies, and series:

| Key | Action |
|---|---|
| Up / Down | Move the selection |
| PageUp / PageDown, mouse wheel | Scroll |
| Enter | Expand/collapse a subject or study; on a series, open its details |
| `i` | Open a details popup for the selected subject, study, or series |
| `q`, Esc | Return to the command shell (Enter/Esc/`q` closes an open details popup) |

Subjects and studies show a `[+]`/`[-]` marker and a child count; opening the details popup on any node reuses the same fields shown by `info` (the popup's title bar already names the object type, so the `----- OBJECT -----` header `info` prints is left out here). The subject popup also shows the subject's observation and intervention counts.

While the popup is open, Up/Down step to the previous/next sibling of the same type under the same parent (e.g. cycling through the series of one study) and refresh the popup in place; the tree's selection follows along, so it lands on whichever sibling was last viewed once the popup is closed.

**Examples**

```
squirrel explore study.sqrl
```

---

### merge

Merge two or more squirrel packages into a single output package. Imaging data (series files) is extracted from each source archive and re-packaged. Non-subject object collisions (studies, series, experiments, pipelines, etc.) are resolved by first-package-wins.

```
squirrel merge <package1> <package2> [<package3> ...] --output <outputpackage> [options]
```

**Arguments**

| Argument | Description |
|---|---|
| `package1 package2 ...` | Two or more input squirrel packages to merge |

**Options**

| Option | Description |
|---|---|
| `--output <path>` | Path for the merged output package (required unless `--test` is used) |
| `--test` | Detect and display collisions without writing any output |
| `--renumbersubjects` | Sort all subjects globally across all input packages and assign new sequential IDs starting at `0001`. The original ID is prepended to the subject's AlternateIDs list |
| `--digits <n>` | Number of digits for renumbered subject IDs (e.g. `4` → `0001`…`9999`). Auto-sized to fit the total subject count if omitted or too small |

**Subject collision behavior**

If the same subject ID appears in more than one input package and `--renumbersubjects` is **not** specified, the merge aborts with an error and no output is written.

If `--renumbersubjects` is specified, all subjects from all packages are sorted together by their original ID, then assigned new sequential IDs. The digit width is auto-sized to fit the total number of subjects (e.g. 50 subjects → 2-digit IDs: `01`…`50`) unless overridden with `--digits`.

**Non-subject collision behavior**

For all other objects (studies, series, analyses, observations, interventions, experiments, pipelines, group analyses, data dictionaries), collisions are silently resolved by **first-package-wins**: the object from the first input package listed on the command line is kept.

**Examples**

```
# Merge two packages; abort on any subject ID collision
squirrel merge cohort_a.sqrl cohort_b.sqrl --output merged.sqrl

# Preview collisions without writing output
squirrel merge cohort_a.sqrl cohort_b.sqrl --output merged.sqrl --test

# Merge three packages, renumbering all subjects globally
squirrel merge site1.sqrl site2.sqrl site3.sqrl --output combined.sqrl --renumbersubjects

# Merge and force 6-digit subject IDs
squirrel merge site1.sqrl site2.sqrl --output combined.sqrl --renumbersubjects --digits 6
```

---

### modify

Add, remove, update, or otherwise transform objects within an existing package.

```
squirrel modify <package> --operation <op> --object <type> [options]
```

**Arguments**

| Argument | Description |
|---|---|
| `package` | Path to the squirrel package |

**Options**

| Option | Description |
|---|---|
| `-d`, `--debug` | Enable debug logging |
| `-q`, `--quiet` | Suppress header and progress output |
| `--operation <op>` | Operation to perform (see below) |
| `--object <type>` | Object type to operate on (see below) |
| `--datapath <path>` | Path to data for the new object. May be a directory, a single file, or a glob pattern (e.g. `/path/*.dcm`) |
| `--recursive` | Search the `--datapath` directory recursively for files |
| `--objectid <id>` | ID, name, or number of the existing object to modify or remove |
| `--subjectid <id>` | Parent subject ID. Required when adding or removing a study, series, observation, intervention, or analysis |
| `--studynum <num>` | Parent study number. Required when adding or removing a series or analysis (`--subjectid` also required) |
| `--seriesnum <num>` | Parent series number. Required when updating a series (`--subjectid` and `--studynum` also required) |
| `--objectdata <string>` | URL-encoded key=value string specifying object metadata (e.g. `SubjectID=S1234&Sex=M`) |
| `--variablelist <type>` | Print all settable variable names for the given object type and exit |
| `--digits <num>` | Number of digits in the renumbered ID (e.g. `4` → `0001`…`9999`). Default: auto-sized to fit the largest generated number. Used with `renumber` |
| `--startnum <num>` | Starting number for renumbering. Default: `1`. Used with `renumber` |
| `--prefix <string>` | Prefix prepended to renumbered IDs (e.g. `sub` → `sub0001`, `sub0002`). Used with `renumber` |
| `--random` | Randomly assign new IDs instead of sorting subjects ascending before renumbering. Used with `renumber` |
| `--phidates <year\|remove>` | What `removephi` does to patient dates: `year` (default) keeps only the year and drops the time; `remove` blanks them |

**Operations** (`--operation`)

| Value | Description |
|---|---|
| `add` | Add a new object to the package |
| `remove` | Remove an existing object (and its children) from the package |
| `update` | Update fields of an existing object |
| `splitbymodality` | Split the package into separate packages, one per imaging modality |
| `removephi` | Remove Protected Health Information: patient dates keep only their year (or are blanked with `--phidates remove`). See [Dates](#dates) |
| `renumber` | Reassign subject IDs sequentially (1–N); original ID is moved to AlternateIDs |
| `embeddb` | Backfill the embedded `squirrel.db` read cache into a package written before it was kept in sync automatically |

**Object types** (`--object`)

`package`  `subject`  `study`  `series`  `analysis`  `intervention`  `observation`  `experiment`  `pipeline`  `groupanalysis`  `datadictionary`

**The `squirrel.db` read cache** (`embeddb`)

Every package also carries a `squirrel.db` entry alongside `squirrel.json`: a ready-to-use copy of the package's database that lets `Read()` skip straight to the data instead of parsing JSON and re-inserting every row — a large win on packages with hundreds of thousands of rows. `squirrel.json` remains the package's human-readable record; `squirrel.db` is purely a derived cache and is kept in sync automatically by `convert`, `modify`, and `merge`.

The `embeddb` operation exists only to backfill `squirrel.db` into a package written by an older version of `squirrel`, before this existed. It takes no other options, and running it on a package that already has an up-to-date `squirrel.db` is harmless (it just rewrites the same cache).

**Object data format** (`--objectdata`)

Metadata is passed as a URL-encoded string of `key=value` pairs joined by `&`. The available keys depend on the object type; use `--variablelist <type>` to see them.

```
SubjectID=S1234&DateOfBirth=1999-12-31&Sex=M&Gender=M
StudyNumber=1&Modality=MR&Description=Baseline
```

**Examples**

```
# Update subject demographics
squirrel modify study.sqrl --operation update --object subject \
    --objectid S1234 --objectdata 'DateOfBirth=1999-12-31&Sex=M'

# Add a new subject
squirrel modify study.sqrl --operation add --object subject \
    --objectdata 'SubjectID=S9999&Sex=F&DateOfBirth=1985-06-15'

# Add an experiment, recursively collecting files from a directory
squirrel modify study.sqrl --operation add --object experiment \
    --objectid MyExperiment --datapath /path/to/files/ --recursive

# Remove a series
squirrel modify study.sqrl --operation remove --object series \
    --subjectid S1234 --studynum 1 --objectid 3

# Split package by imaging modality
squirrel modify study.sqrl --operation splitbymodality

# Remove PHI: patient dates keep only the year (HIPAA Safe Harbor)
squirrel modify study.sqrl --operation removephi

# Remove PHI: blank patient dates entirely
squirrel modify study.sqrl --operation removephi --phidates remove

# Renumber subjects 1–N (sorted ascending, auto-sized IDs)
squirrel modify study.sqrl --operation renumber

# Renumber with 4-digit IDs starting at 1001 and a prefix
squirrel modify study.sqrl --operation renumber --digits 4 --startnum 1001 --prefix sub

# Renumber with random assignment
squirrel modify study.sqrl --operation renumber --random

# Backfill the squirrel.db read cache into an older package
squirrel modify study.sqrl --operation embeddb

# List settable variables for the study object
squirrel modify study.sqrl --variablelist study
```

---

### extract

Extract one or more objects from a package to a directory on disk.

```
squirrel extract <package> --object <type> --objectid <id> [options]
```

**Arguments**

| Argument | Description |
|---|---|
| `package` | Path to the squirrel package |

**Options**

| Option | Description |
|---|---|
| `-d`, `--debug` | Enable debug logging |
| `-q`, `--quiet` | Suppress header and progress output |
| `--object <type>` | Object type to extract (see below) |
| `--outdir <path>` | Destination directory for extracted files |
| `--objectid <id>` | ID, name, or number of the object to extract |
| `--objectdate <datetime>` | DateStart of the observation or intervention to extract. Required for those types (`--objectid` is its name) |
| `--subjectid <id>` | Parent subject ID. Required when extracting a study, series, analysis, observation, or intervention |
| `--studynum <num>` | Parent study number. Required when extracting a series or analysis (`--subjectid` also required) |

**Object types** (`--object`)

`subject`  `study`  `series`  `analysis`  `observation`  `intervention`  `experiment`  `pipeline`  `groupanalysis`  `datadictionary`

Observations and interventions have no files in the package, so only their JSON (`observation.json` or `intervention.json`) is written.

**Examples**

```
# Extract a subject
squirrel extract study.sqrl --object subject --objectid S1234ABC --outdir /tmp/out

# Extract a specific series
squirrel extract study.sqrl --object series --objectid 1 \
    --subjectid S1234ABC --studynum 1 --outdir /tmp/out

# Extract an experiment
squirrel extract study.sqrl --object experiment --objectid MyExperiment --outdir /tmp/out

# Extract an observation
squirrel extract study.sqrl --object observation --objectid MoCA \
    --subjectid S1234ABC --objectdate '2024-01-15 09:30:00' --outdir /tmp/out
```

---

### validate

Check whether a squirrel package is readable and structurally valid.

```
squirrel validate <package>
```

**Arguments**

| Argument | Description |
|---|---|
| `package` | Path to the squirrel package to validate |

**Examples**

```
squirrel validate study.sqrl
```

---

## Global Options

These options are available for all commands.

| Option | Description |
|---|---|
| `-h`, `--help` | Show help text and exit |
| `--version` | Show version information and exit |

---

## Object Hierarchy

A squirrel package organizes data in the following hierarchy:

```
package
├── subject
│   ├── study
│   │   ├── series
│   │   └── analysis
│   ├── observation
│   └── intervention
├── experiment
├── pipeline
├── group-analysis
└── data-dictionary
```

---

## Author

Gregory A Book &lt;gregory.book@hhchealth.org&gt;  
Olin Neuropsychiatry Research Center, Hartford Hospital
