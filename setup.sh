#!/bin/sh

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
alias_dir="$script_dir/aliases"
alias_file="${ALIAS_FILE:-$HOME/.aliases}"

if [ ! -d "$alias_dir" ]; then
    echo "Error: alias template directory not found: $alias_dir" >&2
    exit 1
fi

total=0
for f in "$alias_dir"/*.txt; do
    [ -f "$f" ] || continue
    total=$((total + 1))
done

if [ "$total" -eq 0 ]; then
    echo "Error: no alias template files (*.txt) found in $alias_dir" >&2
    exit 1
fi

echo "Available alias templates:"
i=0
for f in "$alias_dir"/*.txt; do
    [ -f "$f" ] || continue
    i=$((i + 1))
    name=$(basename "$f" .txt)
    echo "  $i) $name"
done
echo ""
printf "Select template(s) by number (e.g. 1, or '1 2', or 'all', or 'q' to quit): "
read -r choice

if [ "$choice" = "q" ] || [ -z "$choice" ]; then
    echo "Cancelled."
    exit 0
fi

selected_file=$(mktemp)
pending_file=$(mktemp)
trap 'rm -f "$selected_file" "$pending_file"' EXIT

if [ "$choice" = "all" ]; then
    for f in "$alias_dir"/*.txt; do
        [ -f "$f" ] || continue
        printf '%s\n' "$f" >> "$selected_file"
    done
else
    tokens_file=$(mktemp)
    printf '%s\n' "$choice" | tr ' \t' '\n' > "$tokens_file"
    while IFS= read -r token; do
        [ -z "$token" ] && continue
        case "$token" in
            *[!0-9]*)
                echo "Error: invalid selection '$token'" >&2
                rm -f "$tokens_file"
                exit 1
                ;;
        esac
        if [ "$token" -lt 1 ] || [ "$token" -gt "$total" ]; then
            echo "Error: invalid selection '$token'" >&2
            rm -f "$tokens_file"
            exit 1
        fi
        idx=0
        for f in "$alias_dir"/*.txt; do
            [ -f "$f" ] || continue
            idx=$((idx + 1))
            if [ "$idx" -eq "$token" ]; then
                printf '%s\n' "$f" >> "$selected_file"
                break
            fi
        done
    done < "$tokens_file"
    rm -f "$tokens_file"
fi

# Create the target file if it doesn't exist yet so grep doesn't fail
touch "$alias_file"

total_added=0
total_skipped=0

while IFS= read -r filename; do
    [ -z "$filename" ] && continue
    count=0
    skipped=0
    : > "$pending_file"

    while IFS= read -r line || [ -n "$line" ]; do
        # Skip blank lines
        case "$line" in
            *[![:space:]]*) ;;
            *) continue ;;
        esac

        # Buffer comment lines so they are only written when a new alias follows
        trimmed="${line#"${line%%[![:space:]]*}"}"
        case "$trimmed" in
            \#*)
                printf '%s\n' "$line" >> "$pending_file"
                continue
                ;;
        esac

        # Extract the alias prefix (everything up to and including '=')
        alias_prefix="${line%%=*}="

        # Check if this alias definition already exists in the file
        if grep -qF "$alias_prefix" "$alias_file"; then
            skipped=$((skipped + 1))
            continue
        fi

        # Write buffered comments before the first newly added alias in this section
        if [ -s "$pending_file" ]; then
            [ -s "$alias_file" ] && echo "" >> "$alias_file"
            cat "$pending_file" >> "$alias_file"
            : > "$pending_file"
        fi

        count=$((count + 1))
        printf '%s\n' "$line" >> "$alias_file"
    done < "$filename"

    name=$(basename "$filename" .txt)
    echo "[$name] Added $count aliases (skipped $skipped existing)."
    total_added=$((total_added + count))
    total_skipped=$((total_skipped + skipped))
done < "$selected_file"

echo "Done. Total added: $total_added (skipped $total_skipped existing) in $alias_file."

# Ensure shell RC files source ~/.aliases
source_line="[ -f ~/.aliases ] && source ~/.aliases"
rc_list="${RC_FILES:-$HOME/.bashrc $HOME/.zshrc}"

printf '%s\n' "$rc_list" | tr ' ' '\n' | while IFS= read -r rc_file; do
    [ -z "$rc_file" ] && continue
    [ ! -f "$rc_file" ] && continue
    if grep -qF ".aliases" "$rc_file"; then
        echo "[$rc_file] Already sources .aliases."
    else
        {
            echo ""
            echo "# Load shared aliases"
            echo "$source_line"
        } >> "$rc_file"
        echo "[$rc_file] Added source line for ~/.aliases."
    fi
done

echo "Run 'source ~/.aliases' (or restart your shell) to load the aliases now."
