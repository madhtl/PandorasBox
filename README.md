# Pandora's Box - Prolog logical Recreation
recreation of the 1986 ZX Spectrum text-based adventure game "Pandora's Box" by Marcin Borkowski
## Overview
This recreation demonstrates Prolog programming techniques including dynamic predicate manipulation, complex rule-based movement logic, and state management systems while maintaining fidelity to the original 1986 gameplay experience through systematic reverse engineering methodology.

## Technical Architecture

The implementation consists of two main components: a Python-based map extraction tool that processes the original game's visual assets using computer vision techniques to automatically generate terrain data, and a Prolog game engine that manages player state, world interactions, and game rules through dynamic predicate assertions and retractions.

## Requirements

- SWI-Prolog 8.0+
- Python 3.x with PIL/Pillow and NumPy (for map extraction)
- Original game assets: `map.png`
- To actually play the game-> usage of Emulator eg Fuse

Since the game is text-based when we come across a different terrain we should get such notification thus -> Map Generation
The Python component analyzes the original game's visual map using HSV color classification and morphological operations to automatically detect terrain boundaries, classify terrain types (meadow, forest, desert, mountain, water depths, rocks, magnetic fields), and generate corresponding Prolog location facts with precise coordinate mapping.