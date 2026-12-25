## MODIFIED Requirements

### Requirement: Every idea states one point

Every idea line SHALL be followed immediately by one point line. The point SHALL be one proposition that the positions of the idea support, limit or yield, and SHALL add no claim, number, condition or citation that the positions lack. An idea that has a function and no proposition SHALL write `> point: — (function: road map)` or `> point: — (function: data availability)`; these two functions are the only exceptions, and each is written exactly so. A point line whose text begins with an em dash, or, spaces and dashes at its beginning aside, with `(function:`, is a function point; one that is not one of the two SHALL be reported as a format problem. A point that holds the word `function` elsewhere is a proposition.

#### Scenario: An idea without a point is a format problem

- **WHEN** an idea line is followed by a position line
- **THEN** a skill that checks the format of the file reports the idea as having no point

##### Example: the line after an idea line

| Line after `## K3 Why the timetable changed` | Result |
| -------------------------------------------- | ------ |
| `> point: The timetable changed because the second ferry was withdrawn.` | no problem |
| `- K3.1 \| question \| Why did the timetable change?` | the idea has no point |
| a blank line, then the point line | the idea has no point: the point line is the line immediately after |

#### Scenario: A function idea uses one of the two forms

- **WHEN** an idea only tells the reader the order of the sections
- **THEN** its point line is `> point: — (function: road map)`

#### Scenario: Another function is a format problem

- **WHEN** a point line reads `> point: — (function: summary)`
- **THEN** a skill or a command that checks the format of the file reports the line as a format problem
