#!/bin/bash
# CODICE AZUL - Audio Assets Download Script
# Downloads free CC0/CC-BY audio files from various sources
#
# Usage: ./scripts/download_audio.sh
#
# Requirements: curl, wget, or similar download tool

set -e  # Exit on error

# Colors for output
GREEN='\033[0.32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Base directories
AUDIO_DIR="audio"
MUSIC_DIR="$AUDIO_DIR/music"
SFX_DIR="$AUDIO_DIR/sfx"
TEMP_DIR="/tmp/codice_azul_audio"

echo -e "${BLUE}================================================${NC}"
echo -e "${BLUE}  CODICE AZUL - Audio Assets Downloader${NC}"
echo -e "${BLUE}================================================${NC}\n"

# Create directories
echo -e "${GREEN}Creating directory structure...${NC}"
mkdir -p "$MUSIC_DIR" "$SFX_DIR" "$TEMP_DIR"

# Check for download tool
if command -v wget &> /dev/null; then
    DOWNLOAD_CMD="wget -q --show-progress -O"
elif command -v curl &> /dev/null; then
    DOWNLOAD_CMD="curl -L -o"
else
    echo -e "${RED}Error: Neither wget nor curl found. Please install one of them.${NC}"
    exit 1
fi

echo -e "${GREEN}Using download command: $DOWNLOAD_CMD${NC}\n"

# ========================================
# SOUND EFFECTS (CC0 from Freesound)
# ========================================

echo -e "${BLUE}Downloading Sound Effects (CC0)...${NC}\n"

# Note: Direct downloads from Freesound require authentication
# This script provides URLs - you'll need to download manually or use Freesound API

echo -e "${YELLOW}⚠️  FREESOUND DOWNLOADS REQUIRE MANUAL DOWNLOAD OR API KEY${NC}"
echo -e "${YELLOW}Please download these manually from Freesound.org:${NC}\n"

cat << EOF
1. Door Open/Close (CC0):
   https://freesound.org/s/344360/
   Save as: $SFX_DIR/door_open.wav

2. Button Click (CC0) - Pack:
   https://freesound.org/people/Breviceps/sounds/448086/
   Save as: $SFX_DIR/button_click.wav

3. Footsteps Pack (CC0):
   https://opengameart.org/content/fantozzis-footsteps-grasssand-stone
   Extract to: $SFX_DIR/

4. UI Sounds Pack (CC0):
   https://opengameart.org/content/51-ui-sound-effects-buttons-switches-and-clicks
   Extract relevant files to: $SFX_DIR/
EOF

echo -e "\n${GREEN}For automated Freesound downloads, you can:${NC}"
echo -e "1. Get an API key from https://freesound.org/apiv2/apply/"
echo -e "2. Use the Freesound Python API: pip install freesound-python"
echo -e "3. Download manually (recommended for now)\n"

# ========================================
# MUSIC (Kevin MacLeod - Incompetech)
# ========================================

echo -e "${BLUE}Downloading Music Tracks...${NC}\n"

echo -e "${YELLOW}⚠️  KEVIN MACLEOD MUSIC REQUIRES MANUAL DOWNLOAD${NC}"
echo -e "${YELLOW}Please download these from Incompetech.com:${NC}\n"

cat << EOF
Kevin MacLeod's website: https://incompetech.com/music/royalty-free/music.html

Recommended tracks (CC-BY 4.0):

1. Delta de los Primeros Pasos:
   Track: "Deliberate Thought" or "Allemande"
   Search: https://incompetech.com/music/royalty-free/index.html?keywords=deliberate+thought
   Save as: $MUSIC_DIR/delta_hopeful.ogg

2. Cataratas del Silencio:
   Track: "Meditation Impromptu 02"
   Search: https://incompetech.com/music/royalty-free/index.html?keywords=meditation
   Save as: $MUSIC_DIR/waterfalls_silent.ogg

3. Pantano de las Cartas Sin Enviar:
   Track: "Ossuary 1 - A Beautiful Eulogy" or "Decline"
   Search: https://incompetech.com/music/royalty-free/index.html?keywords=ossuary
   Save as: $MUSIC_DIR/swamp_regretful.ogg

4. Isla del Debug:
   Track: "Cipher" or "Mysterioso March"
   Search: https://incompetech.com/music/royalty-free/index.html?keywords=cipher
   Save as: $MUSIC_DIR/debug_glitch.ogg

5. Presa Protocolo 47:
   Track: "Killers" or "Dark Times"
   Search: https://incompetech.com/music/royalty-free/index.html?keywords=killers
   Save as: $MUSIC_DIR/dam_threatening.ogg

IMPORTANT: Download in OGG or MP3 format. If MP3, convert to OGG using:
  ffmpeg -i input.mp3 -c:a libvorbis -q:a 4 output.ogg
EOF

# ========================================
# CREATE PLACEHOLDER FILES (OPTIONAL)
# ========================================

echo -e "\n${BLUE}================================================${NC}"
echo -e "${BLUE}  Creating Placeholder Files (Optional)${NC}"
echo -e "${BLUE}================================================${NC}\n"

read -p "Create silent placeholder files for testing? (y/n): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]
then
    echo -e "${GREEN}Creating placeholder audio files...${NC}"

    # Check if ffmpeg is installed
    if ! command -v ffmpeg &> /dev/null; then
        echo -e "${RED}ffmpeg not found. Skipping placeholder creation.${NC}"
        echo -e "${YELLOW}Install ffmpeg to create placeholders: sudo apt install ffmpeg${NC}"
    else
        # Create silent OGG files for music (5 seconds each)
        ffmpeg -f lavfi -i anullsrc=r=44100:cl=stereo -t 5 -c:a libvorbis -y "$MUSIC_DIR/delta_hopeful.ogg" 2>/dev/null
        ffmpeg -f lavfi -i anullsrc=r=44100:cl=stereo -t 5 -c:a libvorbis -y "$MUSIC_DIR/waterfalls_silent.ogg" 2>/dev/null
        ffmpeg -f lavfi -i anullsrc=r=44100:cl=stereo -t 5 -c:a libvorbis -y "$MUSIC_DIR/swamp_regretful.ogg" 2>/dev/null
        ffmpeg -f lavfi -i anullsrc=r=44100:cl=stereo -t 5 -c:a libvorbis -y "$MUSIC_DIR/debug_glitch.ogg" 2>/dev/null
        ffmpeg -f lavfi -i anullsrc=r=44100:cl=stereo -t 5 -c:a libvorbis -y "$MUSIC_DIR/dam_threatening.ogg" 2>/dev/null

        # Create silent WAV files for SFX (0.5 seconds each)
        ffmpeg -f lavfi -i anullsrc=r=44100:cl=mono -t 0.5 -y "$SFX_DIR/button_click.wav" 2>/dev/null
        ffmpeg -f lavfi -i anullsrc=r=44100:cl=mono -t 0.5 -y "$SFX_DIR/door_open.wav" 2>/dev/null
        ffmpeg -f lavfi -i anullsrc=r=44100:cl=mono -t 0.3 -y "$SFX_DIR/footstep_grass.wav" 2>/dev/null
        ffmpeg -f lavfi -i anullsrc=r=44100:cl=mono -t 0.3 -y "$SFX_DIR/footstep_wood.wav" 2>/dev/null
        ffmpeg -f lavfi -i anullsrc=r=44100:cl=mono -t 1.0 -y "$SFX_DIR/typing.wav" 2>/dev/null
        ffmpeg -f lavfi -i anullsrc=r=44100:cl=mono -t 0.5 -y "$SFX_DIR/letter_open.wav" 2>/dev/null
        ffmpeg -f lavfi -i anullsrc=r=44100:cl=mono -t 0.5 -y "$SFX_DIR/letter_close.wav" 2>/dev/null
        ffmpeg -f lavfi -i anullsrc=r=44100:cl=mono -t 0.3 -y "$SFX_DIR/glitch.wav" 2>/dev/null
        ffmpeg -f lavfi -i anullsrc=r=44100:cl=mono -t 0.5 -y "$SFX_DIR/deletion.wav" 2>/dev/null
        ffmpeg -f lavfi -i anullsrc=r=44100:cl=mono -t 0.5 -y "$SFX_DIR/warning.wav" 2>/dev/null
        ffmpeg -f lavfi -i anullsrc=r=44100:cl=mono -t 0.5 -y "$SFX_DIR/override_success.wav" 2>/dev/null
        ffmpeg -f lavfi -i anullsrc=r=44100:cl=mono -t 0.5 -y "$SFX_DIR/override_fail.wav" 2>/dev/null
        ffmpeg -f lavfi -i anullsrc=r=44100:cl=stereo -t 3.0 -y "$SFX_DIR/water_ambient.wav" 2>/dev/null
        ffmpeg -f lavfi -i anullsrc=r=44100:cl=mono -t 1.0 -y "$SFX_DIR/bridge_cross.wav" 2>/dev/null
        ffmpeg -f lavfi -i anullsrc=r=44100:cl=mono -t 0.5 -y "$SFX_DIR/npc_appear.wav" 2>/dev/null
        ffmpeg -f lavfi -i anullsrc=r=44100:cl=mono -t 0.2 -y "$SFX_DIR/npc_speak.wav" 2>/dev/null

        echo -e "${GREEN}✓ Placeholder files created successfully!${NC}"
        echo -e "${YELLOW}⚠️  Remember to replace these with real audio files later!${NC}"
    fi
fi

# ========================================
# CREATE CREDITS FILE
# ========================================

echo -e "\n${GREEN}Creating audio credits file...${NC}"

cat > "$AUDIO_DIR/CREDITS.txt" << 'EOF'
CODICE AZUL - Audio Credits
===========================

MUSIC:
------
All music by Kevin MacLeod (incompetech.com)
Licensed under Creative Commons: By Attribution 4.0 License
http://creativecommons.org/licenses/by/4.0/

Tracks used:
- "Deliberate Thought" - Delta de los Primeros Pasos
- "Meditation Impromptu 02" - Cataratas del Silencio
- "Ossuary 1 - A Beautiful Eulogy" - Pantano de las Cartas Sin Enviar
- "Cipher" - Isla del Debug
- "Killers" - Presa Protocolo 47

SOUND EFFECTS:
--------------
CC0 (Public Domain) sounds from:
- Freesound.org (various contributors)
  * Door sounds by amholma
  * UI clicks by Breviceps

- OpenGameArt.org (various contributors)
  * Footsteps pack by Fantozzi
  * UI sound effects pack

For detailed individual credits, see:
https://freesound.org/ and https://opengameart.org/

All CC0 sounds are in the Public Domain and require no attribution,
but we thank the creators for their generous contributions!

PLACEHOLDER SOUNDS:
-------------------
Some sounds may be silent placeholders generated with ffmpeg.
These should be replaced with real audio assets before final release.
EOF

echo -e "${GREEN}✓ Credits file created at $AUDIO_DIR/CREDITS.txt${NC}"

# ========================================
# SUMMARY
# ========================================

echo -e "\n${BLUE}================================================${NC}"
echo -e "${BLUE}  Download Summary${NC}"
echo -e "${BLUE}================================================${NC}\n"

echo -e "${GREEN}Directory structure created:${NC}"
echo -e "  📁 $MUSIC_DIR/"
echo -e "  📁 $SFX_DIR/"
echo -e "  📄 $AUDIO_DIR/CREDITS.txt"

echo -e "\n${YELLOW}Next steps:${NC}"
echo -e "1. Download music from: ${BLUE}https://incompetech.com${NC}"
echo -e "2. Download SFX from: ${BLUE}https://freesound.org${NC} and ${BLUE}https://opengameart.org${NC}"
echo -e "3. Place files in the appropriate directories"
echo -e "4. Run the game to test audio integration"
echo -e "5. Update AudioManager.gd to load real files (uncomment TODO lines)"

echo -e "\n${GREEN}For more details, see: AUDIO_RESOURCES.md${NC}"

echo -e "\n${BLUE}================================================${NC}"
echo -e "${GREEN}Script completed successfully!${NC}"
echo -e "${BLUE}================================================${NC}\n"
