#!/bin/bash

# Simple script to convert JSON files to YAML
# Usage: ./json2yaml.sh input.json [output.yaml]

if [ $# -eq 0 ]; then
    echo "Usage: $0 input.json [output.yaml]"
    echo "If no output file is specified, will create .yaml version of input file"
    exit 1
fi

INPUT_FILE="$1"

# Check if input file exists
if [ ! -f "$INPUT_FILE" ]; then
    echo "Error: Input file '$INPUT_FILE' not found"
    exit 1
fi

# Determine output filename
if [ $# -eq 2 ]; then
    OUTPUT_FILE="$2"
else
    # Replace .json extension with .yaml, or add .yaml if no extension
    OUTPUT_FILE="${INPUT_FILE%.json}.yaml"
fi

# Convert JSON to YAML using yq
echo "Converting $INPUT_FILE to $OUTPUT_FILE..."
yq --output-format yaml '.' "$INPUT_FILE" > "$OUTPUT_FILE"

if [ $? -eq 0 ]; then
    echo "Successfully converted to $OUTPUT_FILE"
else
    echo "Error: Conversion failed"
    exit 1
fi