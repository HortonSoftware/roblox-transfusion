#!/bin/sh
# Puts transfusion into this user's own folder and on their PATH, on a Mac. No administrator, nothing else.
#   curl -fsSL https://hortonsoftware.github.io/roblox-transfusion/install.sh | sh
# The words behind it are handed to transfusion, so that one line begins a game as well:
#   curl -fsSL https://hortonsoftware.github.io/roblox-transfusion/install.sh | sh -s begin mygame

stop() { echo "$1" >&2; exit 1; }

# a function, so that nothing of it runs when only half of this file has come
install() {
    from=https://github.com/HortonSoftware/roblox-transfusion/releases/latest/download/roblox-transfusion-macos-arm64.zip
    dir=$HOME/.local/share/roblox-transfusion
    # a shell for Intel says x86_64 on Apple's chip too
    if [ "$(uname -s)" != Darwin ] || [ "$(sysctl -n hw.optional.arm64 2>/dev/null)" != 1 ]; then
        stop 'This is for a Mac with Apple'\''s chip. For Windows: https://github.com/HortonSoftware/roblox-transfusion#begin-a-game'
    fi
    new=$dir/new.$$
    trap 'rm -rf "$new" "$new.zip"' EXIT
    mkdir -p "$new" || stop "Could not make the folder $dir."
    curl -fsSL "$from" -o "$new.zip" && tar -xf "$new.zip" -C "$new" && [ -x "$new/transfusion" ] ||
        stop "Could not install transfusion. It comes from $from
Run the same line again when that address can be reached."
    # a new file in place of the old one: macOS ends a program whose file is written over
    for f in "$new"/*; do rm -rf "$dir/${f##*/}" && mv "$f" "$dir/" || stop "Could not write into $dir."; done
    # without words it says how it is used, and answers 2
    (cd "$dir" && ./transfusion >/dev/null 2>&1 </dev/null)
    code=$?
    [ $code = 2 ] || stop "$dir/transfusion does not start here ($code). It needs macOS 26 or newer."

    # what a shell reads that begins anew; bash reads only the first of these that is there
    line='export PATH="$HOME/.local/share/roblox-transfusion:$PATH"'
    case ${SHELL##*/} in
        zsh) file=${ZDOTDIR:-$HOME}/.zshenv ;;
        bash) for file in "$HOME/.bash_profile" "$HOME/.bash_login" "$HOME/.profile"; do [ -e "$file" ] && break; done ;;
        *) file= ;;
    esac
    case :$PATH: in
        *":$dir:"*) known=yes ;;
        *) known= ;;
    esac
    if [ -n "$file" ] && ! grep -qsF "$line" "$file"; then
        # behind what stands there, also where its last line has no end
        printf '\n# Roblox Transfusion\n%s\n' "$line" >> "$file" || stop "Could not write into $file. Put this line there: $line"
    fi

    # without Apple's tools, the git of a Mac is only a program that asks for them
    git=$(command -v git)
    if [ -z "$git" ] || { [ "$git" = /usr/bin/git ] && ! xcode-select -p >/dev/null 2>&1; }; then
        git=
        echo 'It needs git: xcode-select --install'
        [ $# = 0 ] || echo "Then run the same line again."
    fi
    code=0
    if [ $# != 0 ]; then
        # what is left to read belongs to the shell that reads this file
        [ -n "$git" ] && "$dir/transfusion" "$@" </dev/null
        code=$?
    fi
    # also when the words were wrong: then somebody types them again, in this window
    echo "transfusion is in $dir.$([ $# = 0 ] && echo ' Begin a game: transfusion begin mygame')"
    if [ -z "$known" ]; then
        [ -n "$file" ] && echo 'A new window knows it. In this one, first:' || echo "Your shell has to know it; for most of them:"
        echo "  $line"
    fi
    exit $code
}
install "$@"
