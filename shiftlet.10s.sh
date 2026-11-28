#!/bin/bash
# <swiftbar.title>Shiftlet</swiftbar.title>
# <swiftbar.desc>Keep several Claude desktop accounts signed in and switch with one click.</swiftbar.desc>
# <swiftbar.hideAbout>true</swiftbar.hideAbout>
# <swiftbar.hideRunInTerminal>true</swiftbar.hideRunInTerminal>
# <swiftbar.hideLastUpdated>true</swiftbar.hideLastUpdated>
# <swiftbar.hideDisablePlugin>true</swiftbar.hideDisablePlugin>
# <swiftbar.hideSwiftBar>true</swiftbar.hideSwiftBar>
#
# Shiftlet menu bar plugin for SwiftBar. Calls the shiftlet script (~/.local/bin/shiftlet).

CS="${SHIFTLET_BIN:-$HOME/.local/bin/shiftlet}"
STORE="${SHIFTLET_STORE:-$HOME/Library/Application Support/Shiftlet}"
run="bash=$CS param1=--menu terminal=false refresh=true"

if [ ! -x "$CS" ]; then
  echo " | sfimage=person.crop.square.badge.exclamationmark"
  echo "---"
  echo "Shiftlet isn't installed | color=#C0392B"
  exit 0
fi

# A fixed-width space (U+2002) between a badge and its name; SwiftBar adds almost none.
GAP="$(printf '\342\200\202')"

# Badge for an account: its photo, or its letter on a rounded square in its color.
badge() {
  info="$("$CS" badge-info "$1")"
  case "$info" in
    photo\ *|image\ *) printf 'image=%s width=18 height=18' "$(base64 < "${info#* }" | tr -d '\n')" ;;
    *) printf 'sfimage=person.crop.square.fill sfcolor=%s' "${info#color }" ;;
  esac
}

# While a switch runs, the menu bar shows a spinner and what's happening.
st="$("$CS" status 2>/dev/null)"
case "$st" in
  switch*)
    f="$(perl -MTime::HiRes=time -e 'print int(time()*5)%4' 2>/dev/null || echo 0)"
    set -- circle.lefthalf.filled circle.tophalf.filled circle.righthalf.filled circle.bottomhalf.filled
    shift "$f"
    echo "${st#switch	} | sfimage=$1"
    echo "---"
    echo "Switching accounts… | color=#808080"
    exit 0 ;;
  done*)
    echo "${st#done	} | sfimage=checkmark.circle.fill sfcolor=#34C759"
    exit 0 ;;
esac

"$CS" doctor --quick >/dev/null 2>&1   # quietly repairs interrupted switches and leftovers
cur="$("$CS" current)"

# First run
if [ -z "$cur" ]; then
  echo "Shiftlet | sfimage=person.crop.square.badge.plus"
  echo "---"
  echo "Welcome to Shiftlet | size=13"
  echo "Keep every Claude account signed in. Switch in one click. | size=12 color=#808080"
  echo "---"
  echo "Set up: name the account Claude is using… | $run param2=init sfimage=1.circle"
  echo "Then: sign in to another account | color=#808080 sfimage=2.circle"
  echo "---"
  echo "How it works | $run param2=help sfimage=questionmark.circle"
  echo "Uninstall Shiftlet… | $run param2=uninstall sfimage=trash"
  exit 0
fi

echo "${GAP}${cur} | $(badge "$cur")"
echo "---"
det="$("$CS" detect 2>/dev/null)"
if [ -n "$det" ] && [ "$det" != "$cur" ]; then
  echo "Claude is actually signed in to “${det}” | sfimage=exclamationmark.triangle sfcolor=#E8A33D"
  echo "Fix it: mark Claude as “${det}” | $run param2=set-current param3=$det param4=--keep-older sfimage=wrench.and.screwdriver"
  echo "---"
fi
echo "Claude is using “${cur}” | size=12 color=#808080"
echo "${GAP}${cur} | checked=true $(badge "$cur")"
"$CS" list | while IFS= read -r line; do
  case "$line" in "* "*|"") continue ;; esac
  name="${line#  }"
  echo "${GAP}${name} | $run param2=switch param3=$name $(badge "$name")"
done
echo "---"
echo "Sign in to another account… | $run param2=add sfimage=plus.circle"
echo "Rename “${cur}”… | $run param2=rename sfimage=pencil"
echo "Change badge for “${cur}”… | $run param2=badge sfimage=photo"
echo "Remove an account… | $run param2=remove sfimage=minus.circle"
[ -n "$("$CS" removed 2>/dev/null)" ] && echo "Restore a removed account… | $run param2=restore sfimage=arrow.uturn.backward.circle"
echo "---"
echo "How it works | $run param2=help sfimage=questionmark.circle"
echo "Show saved accounts in Finder | bash=/usr/bin/open param1=\"$STORE\" terminal=false sfimage=folder"
echo "Uninstall Shiftlet… | $run param2=uninstall sfimage=trash"
