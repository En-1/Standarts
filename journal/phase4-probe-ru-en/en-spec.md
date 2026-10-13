# Feature Specification: csv-json-export

**Feature Branch**: `001-csv-json-export`

**Created**: 2026-10-13

**Status**: Draft

**Input**: User description: "csv-json-export — a one-shot CSV to JSON converter: a small internal utility that converts a plan summary file from CSV to JSON for loading into an adjacent web tool."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Convert a Plan Summary to JSON (Priority: P1)

As an internal planner, I point the utility at one plan summary CSV file and receive a JSON document that loads into the adjacent web tool, so that plan data reaches the web tool without any manual reformatting. The utility then finishes; converting another file means running it again.

**Why this priority**: This is the entire reason the utility exists — a successful, loadable conversion of a valid file is the minimum viable slice; without it nothing else matters.

**Independent Test**: Can be fully tested by converting a valid reference plan summary CSV and loading the result into the adjacent web tool; delivers the core value of moving plan data into the tool with zero manual editing.

**Acceptance Scenarios**:

1. **Given** a valid plan summary CSV with one header row and several data rows, **When** the user runs the utility specifying that file, **Then** exactly one JSON document is produced containing every data row and every column, and it loads into the adjacent web tool without manual editing.
2. **Given** a plan summary CSV containing only a header row and no data rows, **When** the user runs the utility on it, **Then** a valid JSON document representing zero records is produced and reported as a success.
3. **Given** a completed conversion, **When** the output has been written, **Then** the utility finishes and returns control to the user, taking no further action on its own.

---

### User Story 2 - Preserve Real-World Data Exactly (Priority: P2)

Values in plan summaries are not always clean: descriptions contain commas, quotes, and line breaks; files arrive with semicolon delimiters or in different encodings; numbers must stay numbers. The utility preserves all of this exactly, so the web tool sees the same data the planner sees in the CSV.

**Why this priority**: Lossless fidelity is what makes the conversion trustworthy — without it the output may load but show mangled or missing data.

**Independent Test**: Can be fully tested by converting reference CSVs containing commas/quotes/line breaks in values, semicolon delimiters, Cyrillic text in UTF-8 and Windows-1251, and numeric columns, then comparing every value in the loaded result against the source.

**Acceptance Scenarios**:

1. **Given** cell values containing commas, semicolons, quotation marks, or line breaks, **When** the file is converted, **Then** those values appear in the output exactly as in the source, with no truncation or field misalignment.
2. **Given** a plan summary that uses semicolons as the field delimiter, **When** the file is converted, **Then** it is parsed as correctly as a comma-delimited one, without any user configuration.
3. **Given** a plan summary containing Cyrillic text saved in UTF-8 or Windows-1251, **When** the file is converted, **Then** the text is preserved character-for-character.
4. **Given** a column of numeric values, **When** the file is converted, **Then** those values are represented as numbers rather than text in the output (subject to the FR-008 clarification).

---

### User Story 3 - Fail Safely and Clearly (Priority: P3)

When something is wrong with the input — the file is missing, unreadable, not valid CSV, or rows do not line up with the header — the utility stops with a plain-language error and leaves nothing broken behind, so the planner immediately understands what to fix.

**Why this priority**: Predictable failure protects the workflow from silent data corruption; valuable, but secondary to producing a correct output.

**Independent Test**: Can be fully tested by running the utility against a set of malformed inputs (missing file, invalid CSV, rows with extra or missing fields, unsupported encoding) and checking the error messages and the absence of output files.

**Acceptance Scenarios**:

1. **Given** a file that cannot be read or is not valid CSV, **When** the utility is run on it, **Then** it stops and reports a plain-language error identifying the file and the problem.
2. **Given** a CSV whose data rows have more or fewer fields than the header row, **When** the utility is run on it, **Then** the file is rejected with a clear error instead of silently dropping, padding, or misaligning data.
3. **Given** any failed conversion, **When** the utility has finished, **Then** no partial output file has been created or left behind.

---

### User Story 4 - Repeat Use Without Surprises (Priority: P4)

The planner converts plan summaries regularly. Every run behaves the same way: the output lands next to the input under a predictable name, and converting the next file simply means running the utility again.

**Why this priority**: Convenience and predictability for routine use; the core value is already delivered by the earlier stories.

**Independent Test**: Can be tested by converting the same file twice and different files in sequence, checking that outputs are placed and named predictably and that re-running replaces the previous output.

**Acceptance Scenarios**:

1. **Given** an existing file with the same name as the output about to be written, **When** the conversion succeeds, **Then** the existing file is replaced by the new output.
2. **Given** the same input file converted twice, **When** both outputs are compared, **Then** they are identical.
3. **Given** a second plan summary to convert after the first, **When** the user runs the utility again on it, **Then** the second conversion completes independently, with no residue from or dependence on the first.

### Edge Cases

- Headers-only file (no data rows) → valid empty output, reported as success (US-1, Scenario 2).
- Empty file or file with no header row → rejected with a clear error.
- Data row with more or fewer fields than the header → entire file rejected, no silent fix-up (FR-009).
- Duplicate column names in the header → rejected with a clear error, since records could otherwise silently lose data (FR-010).
- Leading/trailing spaces and empty cells → preserved exactly as in the source; an empty cell becomes an empty value in the output.
- File saved in an encoding other than UTF-8 or Windows-1251 → rejected with a plain-language error naming the problem.
- Large plan summary (up to 5,000 data rows) → converted within the performance target (SC-003).
- Output name collision with an existing file → the existing file is overwritten (FR-012).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The utility MUST accept the location of one plan summary CSV file provided by the user at invocation and process exactly one file per run.
- **FR-002**: The utility MUST perform a single conversion per invocation and then finish, requiring no interactive session and taking no further action on its own.
- **FR-003**: For a valid input file, the utility MUST produce exactly one JSON document containing every data row and every column of the plan summary.
- **FR-004**: Each CSV data row MUST map to one JSON record, with the header row supplying the record's field names, in the structure expected by the adjacent web tool [NEEDS CLARIFICATION: does the web tool expect a plain array of records keyed by header names (assumed default), or a specific schema such as a wrapper object with metadata? A wrong mapping makes the output unloadable].
- **FR-005**: Every cell value MUST be carried into the output unchanged, including values containing commas, semicolons, quotation marks, line breaks, leading/trailing spaces, and non-ASCII characters.
- **FR-006**: The utility MUST correctly parse files using either comma or semicolon as the field delimiter, determining the delimiter from the file itself without user configuration.
- **FR-007**: The utility MUST correctly read plan summary files saved in UTF-8 or Windows-1251 encoding and preserve non-ASCII characters exactly.
- **FR-008**: Numeric values in the source MUST be represented as numbers (not text) in the output; dates and all other values MUST be preserved as text exactly as written in the source [NEEDS CLARIFICATION: does the adjacent web tool expect numbers as JSON numbers (assumed default) or as strings, and does it require a specific date text format?].
- **FR-009**: If any data row contains more or fewer fields than the header row, the utility MUST reject the entire file with a clear error rather than silently dropping, padding, or misaligning data.
- **FR-010**: If the header row contains duplicate column names, the utility MUST reject the file with a clear error.
- **FR-011**: If the input cannot be read or parsed, the utility MUST stop and report a plain-language error identifying the file and the nature of the problem, and MUST NOT create or leave a partial output file.
- **FR-012**: The output MUST be written next to the input file under the same base name with a `.json` extension, replacing any existing file of that name.
- **FR-013**: The produced JSON document MUST load into the adjacent web tool through its existing import/load capability without manual editing.

### Key Entities *(include if feature involves data)*

- **Plan Summary File (CSV, input)**: A single file with one header row and zero or more data rows; its columns are plan summary attributes (e.g., item, period, quantities) and may vary between files.
- **Plan Record**: One data row of the plan summary — one value per column, identified in the output by the header names.
- **Plan Summary Export (JSON, output)**: The converted document produced by the utility; the artifact consumed by the adjacent web tool.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: For a set of reference plan summary files, 100% of rows, columns, and cell values present in the CSV are present and unchanged in the JSON output.
- **SC-002**: Every reference file converted by the utility loads into the adjacent web tool on the first attempt, without manual editing of the JSON.
- **SC-003**: Converting a typical plan summary of up to 5,000 data rows completes without user intervention in under 10 seconds.
- **SC-004**: In 100% of tested malformed-input cases, the utility reports an understandable error identifying the problem and leaves no partial output file.

## Assumptions

- Every plan summary CSV contains exactly one header row followed by data rows; a file without a header row is invalid input.
- The plan summary column set may vary between files; the utility derives field names from the header row and does not hardcode specific plan columns.
- Unless the adjacent web tool documents otherwise, the output is a plain array of records keyed by header names (default behind FR-004).
- Numbers are emitted as JSON numbers and dates remain source text (default behind FR-008).
- The adjacent web tool already provides a way to load/import a JSON document; this feature does not change that tool (dependency).
- The utility runs locally on the user's workstation; no network access is required.
- The tool is for internal, single-team use: no authentication, multi-user, or audit-logging requirements.
- Overwriting an existing output file of the same name is acceptable (FR-012).
