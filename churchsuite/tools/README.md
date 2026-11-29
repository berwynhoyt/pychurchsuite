# Command line tools

`attenders` – finds people in ChurchSuite by how often they attend on Sundays, and by their tags and flows.
It can then add those people to tags or flows, or remove them.

Typical uses:

* Find newcomers who attend regularly but are not yet members, and add them to a follow-up flow.
* Find members who have not come for a while, so that someone can check on them.
* Move people from one flow stage to another, or tidy up a tag.

To automate all this, say, once a week, you can re-use this [example web app](https://github.com/berwynhoyt/stgiles), built for an example church.

## Installation

First [install uv](https://docs.astral.sh/uv/getting-started/installation/), then install the tools with it:

```sh
$ uv tool install pychurchsuite
```

Then give it [your ChurchSuite API keys](https://developer.churchsuite.com/auth).
Set environment variables `CHURCHSUITE_CLIENT_ID` and `CHURCHSUITE_CLIENT_SECRET`.
Or put them in a `config.py` file (in `~/.config/churchsuite/` or on Windows, `%APPDATA%\churchsuite\`):

```python
USER_CLIENT_ID = "your-client-id"
USER_CLIENT_SECRET = "your-client-secret"
```

The API user needs appropriate permissions in ChurchSuite, e.g. `attendance.read`, `addressbook.read` and `addressbook.write`.

## Quick Examples

Find regulars who came to at least 4 of the last 8 Sundays, but are not members and not already in follow-up.
Add them to the first stage of the `Followup` flow:

```sh
$ attenders --attendance 4/8 --in=-Members,-Followup --add-to-flow Followup
Examining 8 sunday attendances recorded in the past 8 weeks.
2 people added to flow 'Followup': Jane Citizen, John Smith
```

Find members who came to fewer than 2 of the last 8 Sundays, skipping anyone shut in or already in follow-up:

```sh
$ attenders --attendance "<2/8" --in=Members,-Followup,-ShutIn --add-to-flow Followup
```

Without `--attendance`, people are chosen by tag or flow alone:

```sh
$ attenders --in TrainingExpired --add-to-flow FollowupTraining
```

Without any `--add-to-*` or `--remove-from-*` option, `attenders` only lists the people it identifies.
It changes nothing in ChurchSuite, so it is wise to run a command first without those options, to check who it selects.

## Usage

The following provides succinct command line help. This is explained in detail below.

```sh
$ attenders --help
usage: attenders [--help] [options]

Select people who are regular or irregular and/or people who are in a tag or flow.
Optionally add them to a tag/flow.

Examples:
  attenders --attendance   4/8  --in=-Members,-Followup          --add-to-flow Followup
  attenders --attendance "<2/8"  --in=Members,-Followup,-ShutIn  --add-to-flow Followup
  attenders --in TrainingExpired --add-to-flow FollowupTraining

options:
  -h, --help            show this help message and exit
  --module {addressbook,children,bookings,giving}
                        Select people from which module (default=addressbook)
  --attendance ATTENDANCE
                        Select attendance frequency: e.g. 3/8 selects regulars: those who attend at least 3 of 8 weeks; but "<3/8" selects irregulars: those who attend less than
                        that.
  --in flow,-flow,tag,-tag,...
                        Include regulars or irregulars only if they are also in ANY of the specified list of flows or tags, and NOT in any of the -flows or -tags. A typical use
                        would be finding newcomers who aren't members and aren't in a flow: regulars 4/8 --in=-Members,-Followup. Another example to find members who haven't come
                        for a while: irregulars 1/8 --in=Members,-Followup. Note: Flow/tag names that contain spaces must be enclose in quotes.
  --add-to-tag ADD_TO_TAG
                        Add to the specified comma-spearated list of tags any people identified as regulars/irregulars.
  --remove-from-tag REMOVE_FROM_TAG
                        Remove from the comma-separated list of tags any people identified as regulars/irregulars.
  --add-to-flow ADD_TO_FLOW
                        Add to the specified comma-separated list of flow/stage any people identified as regulars/irregulars. Each flow may be followed by /stage (default=first). To
                        move someone to a different stage in the flow, you can specify both --remove-from-flow and --add-to-flow on the same command line.
  --remove-from-flow REMOVE_FROM_FLOW
                        Remove from the comma-separated list of flows any people identified as regulars/irregulars.
  -v, --verbose         Increase verbosity level (e.g., -vv); -v prints all regulars and irregulars found before filtering by --in; -vv also enables debug logging.
  --version             Print version number of this script and exit.
```



## How People Are Selected

`attenders` starts with every active person in the module, then applies each filter in turn.

### Attendance: `--attendance n/m`

This counts how many of the last `m` weeks of Sunday attendance records include each person.

* `n/m` selects *regulars*: people who attended at least `n` of those Sundays, e.g. `4/8`.
* `<n/m` selects *irregulars*: people who attended fewer than `n`, e.g. `"<2/8"`.

Put quotes around `<n/m` so that your shell does not treat `<` as a file redirect.
'Irregulars' include people who never attended at all.
Attendance only works with the address book, since ChurchSuite records attendance only for contacts. Other tag/flow filters also work with other modules

### Tags and flows: `--in`

`--in` takes a comma-separated list of flow and tag names.

* A plain name, e.g. `Members`, keeps people who are in it.
  When several plain names are given, people in ANY of them are kept.
* A name prefixed with `-` (e.g. `-Followup`) drops people who are in it.
  People in ANY of the `-` names are dropped.

Each name is looked up as a flow first, and then as a tag.
Names must match exactly, although case does not matter.
Put quotes around names that contain spaces, e.g. `--in="Home Group,-Followup"`.

## Changing Tags and Flows

Each of these options takes a comma-separated list, and acts on every person identified:

* `--add-to-tag TAG,...` adds them to each tag.
* `--remove-from-tag TAG,...` removes them from each tag.
* `--add-to-flow FLOW[/STAGE],...` adds them to each flow, at the named stage or else the first stage.
* `--remove-from-flow FLOW,...` removes them from each flow.

Removals happen before additions.
So you can move people to a new flow stage by removing and re-adding them in one command:

```sh
$ attenders --in Followup --remove-from-flow Followup --add-to-flow Followup/Visited
```

People already in a tag or flow are skipped by the matching `--add-to-*` option, and listed with `-v`.
Likewise, people not in a tag or flow are skipped by the matching `--remove-from-*` option.

## Other Options

* `--module MODULE` selects people from `addressbook` (the default), `children`, `bookings` or `giving`.
  Tags and flows are then looked up in that module too.
* `-v` also lists every regular and irregular found, grouped by how many Sundays they attended.
  This list comes before any `--in` filtering.
  It also reports each flow and tag that `--in` includes or excludes.
* `-vv` also turns on debug logging.
* `--version` prints the version number and exits.
* `--help` lists all options.

If a tag, flow or stage cannot be found, `attenders` stops with an error message.
It cannot see tags or flows that are hidden from the API user.

## Using Attenders From a Web App

Scripts and web apps can import `attenders` and run it from Python without starting a new process.
Pass the same options as the command line to `parse_args()`, then give the result to `run()`:

```python
import io
from churchsuite.tools import attenders

out = io.StringIO()
args = attenders.parse_args(['--attendance', '4/8', '--in=-Members,-Followup'])
attenders.run(args, out=out)
print(out.getvalue())
```

`run()` takes two optional arguments:

* `cs` is the ChurchSuite connection to use, e.g. a `ChurchsuiteApp` in a Flask web app.
  By default, it logs in with the API keys described in [Installation](#installation).
* `out` is the stream that receives its printed report. By default, that is `sys.stdout`.

A web app needs the right scopes when it logs in.
`attenders.module_scope('addressbook')` returns them, ready to pass as `ChurchsuiteApp(app, scope=...)`.

On failure, `run()` raises `attenders.AttendersError` or `churchsuite.ChurchError`.
Invalid options make `parse_args()` print a usage message and raise `SystemExit`.

For finer control, create an `attenders.Attenders(args, cs, out)` object.
Its `filter_by_attendance()` and `filter_by_flow_tag()` methods can filter your own lists of people.
