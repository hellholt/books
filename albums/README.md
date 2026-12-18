# Albums

A collection of YAML lists containing albums in my listening queue.

## Structure

Each YAML file contains an array of album objects with the following metadata:

- **Basic Info**: title, artist, release date, release type
- **Rating Data**: average rating, rating count, review count  
- **Genres**: primary and secondary genre classifications
- **Descriptors**: mood, style, and thematic tags

## Files

- `1.yaml` - Initial collection of curated albums
- `2.yaml` - Second batch of album recommendations  
- `3.yaml` - Third collection
- `4.yaml` - Fourth batch
- `5.yaml` - Fifth collection

## Tools

- `json2yaml.sh` - Script to convert JSON album data to YAML format
- `CLAUDE.md` - Documentation for Claude Code integration

## Usage

To convert JSON files to YAML:

```bash
./json2yaml.sh input.json [output.yaml]
```

If no output file is specified, creates a `.yaml` version of the input file.