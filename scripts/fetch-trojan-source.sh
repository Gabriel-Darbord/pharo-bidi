#!/bin/sh
# Downloads the examples of https://github.com/nickboucher/trojan-source at one
# commit into data/trojan-source/, with their licence. The bytes stay as they
# are: the examples are about characters that nobody sees.
#
#   scripts/fetch-trojan-source.sh e3dc153fcf465f4a84424ea874ff39be29adb1f7
set -eu

commit=${1:?"usage: $0 <commit>"}
target="$(cd "$(dirname "$0")/.." && pwd)/data/trojan-source"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

curl --fail --silent --show-error --location --output "$work/source.tar.gz" \
	"https://codeload.github.com/nickboucher/trojan-source/tar.gz/$commit"
tar -xzf "$work/source.tar.gz" -C "$work"
rm -rf "$target"
mkdir -p "$target"
cd "$work/trojan-source-$commit"
cp LICENSE "$target/LICENSE"
echo "https://github.com/nickboucher/trojan-source at commit $commit" >"$target/SOURCE.txt"
# The examples have one of these names, in one folder for each language.
for file in */*; do
	case $(basename "$file" | tr 'A-Z' 'a-z' | tr -d '-') in
	commentingout.* | earlyreturn.* | stretchedstring.* | invisiblefunction.* | homoglyphfunction.*)
		mkdir -p "$target/$(dirname "$file")"
		cp "$file" "$target/$file"
		;;
	esac
done
