# Proposal: a command that checks the markers of a manuscript against its flow

## Why

Whether the markers of a manuscript are in form, name positions the flow holds, name each once and stand in the
order of the flow needs no reader, and a reader can miss a line in a long manuscript (#191).

## What Changes

- `propositions flow markers <directory> --tex <main file> [--ideas <first>-<last>]` reports marker problems, the
  fewest positions out of order, positions without a marker and the text outside the flow. It writes nothing.

## Choices

- The lines have the form of the agreement report of `propositions:flow-agreement-checker`, so that the two read alike.
- A marker is set aside as a whole and the number of positions is made smallest, as a comment on #191 works out, with
  its three examples as tests. The choice among equals is the one the agent's instructions name.
- Text outside the flow is listed and is no problem: an article has a preamble, headings and an abstract.
- The files are those of the input tree from the main file on, as in the other commands. A command that names a file
  outside that tree, such as `\subfile{two}` or `\input` without braces, is a problem, since the markers of that file
  are then missing. It is found with the reader of `propositions placeholders`.
- A line that TeX passes over holds no marker and no text, as `propositions paragraphs` reads a manuscript; the format
  document says so too.

## Impact

- New specification `flow-markers`; `flow-file` says that a line TeX passes over holds no marker. Affected code: `FlowMarkers.swift`, `CLI.swift`, `ReadingOrder.swift`.
- No skill calls the command: it comes with binary 0.9.0, which is not released (#184).
