#!/bin/bash

# Convert all webp images to png in place; does not update HTML, CSS or SCSS
# Usage: toPng directory|imageFileName
# Example: toPng .  # convert images in current directory tree
# Example: toPng images/blah.webp   # just convert 1 specific image
#
# SPDX-License-Identifier: Apache-2.0

shopt -s extglob

export CMD="dwebp"

function help {
  [[ "$1" ]] && >&2 printf "Error: $1\n\n";
  >&2 printf "$( basename $0 ) - Convert all images to webp files in place and update HTML, CSS and SCSS to suit

Usage: $( basename $0 ) directory|imageFileName

Example: $( basename $0 ) .  # convert images, html, scss & css in current directory tree

Example: $( basename $0 ) images/blah.jpg   # just convert 1 specific image
"
}

function checkDependencies {
  if [ -z "$(which dwebp)" ]; then
    echo "Installing webp"
    yes | sudo apt install webp
  fi
}

function listImages {
  find . -type f -iname '*.webp'
}

function convert {
  # See "Extended pattern" extglob for Bash
  # https://wiki.bash-hackers.org/syntax/pattern#extended_pattern_language
  cd "$1" || exit
  for F in $( listImages ); do
    TOF="${F%.*}.png"
    echo "Converting '$F' to '$TOF'"
    # Warning messages might be emitted, but don't worry
    $CMD "$F" -o "$TOF"
    if [ "$DELETE_OLD" ]; then rm "$F"; fi
  done
  cd - || exit
}


# Set cwd to project root
GIT_ROOT="$( git rev-parse --show-toplevel )"
cd "${GIT_ROOT}" || exit
[[ -f _bin/loadConfigEnvVars ]] && source _bin/loadConfigEnvVars;

unset DELETE_OLD   # TODO make this a command line option

checkDependencies

if [ -f "$1" ]; then   # just convert a single image to png
  F="$1"
  $CMD "$F" -o "${F%.*}.png"
  if [ "$DELETE_OLD" ]; then rm "$F"; fi
elif [ -d "$1" ]; then # process all images, css and scss in directory
  convert "$1"
else
  help "You must either specify a valid file or a directory."
fi

