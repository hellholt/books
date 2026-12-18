# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository Purpose
This repository contains YAML files with curated lists of albums for listening queues. Each album entry includes comprehensive metadata such as ratings, genres, release information, and descriptive tags.

## File Structure
- YAML files (e.g., `1.yaml`) contain arrays of album objects
- Each album includes:
  - Basic info: title, artist, releaseDate, releaseType
  - Rating data: averageRating, ratingCount, reviewCount  
  - Genre classification: primary and secondary genres
  - Descriptive tags: mood, style, and thematic descriptors

## Data Schema
Albums follow this structure:
```yaml
- title: "Album Name"
  artist: "Artist Name"
  releaseDate: "DD Month YYYY"
  releaseType: "Album"
  averageRating: "X.XX" 
  ratingCount: "XXk"
  reviewCount: "XXX"
  genres:
    primary:
    - "Genre 1"
    - "Genre 2"
    secondary:
    - "Genre 3"
    - "Genre 4"
  descriptors:
  - "descriptor1"
  - "descriptor2"
```

## Common Tasks
- Validate YAML syntax when adding new entries
- Maintain consistent formatting and data types
- Preserve the array structure when modifying files
- Keep genre and descriptor vocabularies consistent across entries