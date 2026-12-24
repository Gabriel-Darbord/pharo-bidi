#!/bin/sh
# Downloads the files of the Unicode Character Database that this repository
# keeps, for one Unicode version, into data/<version>/. Only a change of
# Unicode version needs it.
#
#   scripts/fetch-unicode-data.sh 18.0.0
set -eu

version=${1:?"usage: $0 <Unicode version, such as 18.0.0>"}
cd "$(dirname "$0")/.."

for file in \
	ReadMe.txt \
	BidiBrackets.txt \
	BidiCharacterTest.txt \
	BidiMirroring.txt \
	BidiTest.txt \
	DerivedCoreProperties.txt \
	extracted/DerivedBidiClass.txt \
	extracted/DerivedBinaryProperties.txt
do
	mkdir -p "data/$version/$(dirname "$file")"
	curl --fail --silent --show-error --location \
		--output "data/$version/$file" \
		"https://www.unicode.org/Public/$version/ucd/$file"
done
curl --fail --silent --show-error --location \
	--output data/LICENSE.txt https://www.unicode.org/license.txt
