# Fast, read-only survey join screen

Use installed PyQGIS to check survey-site centrelines before choosing which
junction to author. It projects 25 junctions and 52 crossing reservations
onto all 166 of their declared road/path legs. On QGIS 3.40.6 this took 7.7 s
including initial import on the development host. For example, J01 sits
within 0.2 mm of the N01 centreline and 3.946 m from the R401 centreline.
The latter verifies the survey's documented 3.95 m throat offset; it is not
a failed seam or a reason to snap the survey data.

From the repository root, on a host with PyQGIS available to system Python:

```sh
/usr/bin/python3 -B tools/breakwater_qa/qgis_survey_join_screen.py > /tmp/breakwater-survey-sites.json
/usr/bin/python3 -B -m unittest discover -s tools/breakwater_qa -p test_qgis_survey_join_screen.py
```

Inspect the projected points and offsets against the register and site
context. For crossings, a centreline offset may be intentional. This is
an authoring screen only: it does not test widths, grades, barriers,
rider contact, native geometry or route connectivity. It never alters
the survey, map, or QA ledgers and requires no game dependency.
