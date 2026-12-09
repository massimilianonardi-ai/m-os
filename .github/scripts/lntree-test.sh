#!/bin/sh
set -eu

# Pass the command pathname; default to the system command in the checkout.
command_path=${1:-$(dirname "$0")/../../sys/bin/lntree}
case $command_path in /*) ;; *) command_path=$PWD/$command_path ;; esac
work=${TMPDIR:-/tmp}/lntree-test.$$
(umask 077; mkdir "$work")
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
cd "$work"
mkdir -p src/tree/sub src/tree/empty other
printf '%s\n' data > src/file
printf '%s\n' nested > src/tree/sub/item
printf '%s\n' hidden > src/tree/.hidden
printf '%s\n' two > src/tree/..two
printf '%s\n' spaced > 'src/with space'
ln -s sub src/tree/dirlink
ln -s missing src/tree/dangling
ln -s tree src/alias
newline_name='end
'
printf '%s\n' newline > "src/$newline_name"

"$command_path" -a absolute src/file src/tree src/alias
[ -L absolute/file ] && [ -L absolute/tree ] && [ -L absolute/alias ]
[ "$(cat absolute/file)" = data ]
[ "$(cat absolute/tree/sub/item)" = nested ]
"$command_path" -r relative/deep src/file src/tree "src/$newline_name"
[ -L relative/deep/file ] && [ -L relative/deep/tree ]
[ "$(cat relative/deep/file)" = data ]
[ "$(cat "relative/deep/$newline_name")" = newline ]
"$command_path" -h hard src/file src/tree 'src/with space' "src/$newline_name"
[ ! -L hard/tree ] && [ -d hard/tree/empty ]
[ -L hard/tree/dirlink ] && [ -L hard/tree/dangling ]
[ "$(cat hard/tree/.hidden)" = hidden ]
[ "$(cat hard/tree/..two)" = two ]
[ "$(cat 'hard/with space')" = spaced ]
[ "$(cat "hard/$newline_name")" = newline ]
printf '%s\n' changed > hard/file
[ "$(cat src/file)" = changed ]
printf '%s\n' changed > hard/tree/sub/item
[ "$(cat src/tree/sub/item)" = changed ]
mkdir other/file
if "$command_path" -a other src/file; then exit 1; fi
[ -d other/file ] && [ ! -e other/file/file ]
if "$command_path" -h hard src/file; then exit 1; fi
if "$command_path" -h src/tree/inside src/tree; then exit 1; fi
# Exactly one mode is required; the former -s interface is rejected.
for options in -hr -ha -ar -rh -ah -ra -aa -hh -rr -s -sr; do
  status=0
  "$command_path" "$options" invalid src/file || status=$?
  [ "$status" -eq 2 ]
  [ ! -e invalid ]
done
status=0
"$command_path" invalid src/file || status=$?
[ "$status" -eq 2 ] && [ ! -e invalid ]
if "$command_path" -a missing src/no-such-file; then exit 1; fi
printf '%s\n' 'lntree tests: PASS'
