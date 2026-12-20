#!/usr/bin/env bash

# $# - number of arguments = flags * 2
if [ "$#" -ne 12 ]; then
    echo "Usage: $0 -i <title> -s <slug> -u <url> -t <tags> -d <description> -f <format>"
    exit 1
fi

while getopts i:s:u:t:d:f: flag
do
    case "${flag}" in
        i) title=${OPTARG};;
        s) slug=${OPTARG};;
        u) url=${OPTARG};;
        t) tags=${OPTARG};;
        d) desc=${OPTARG};;
        f) format=${OPTARG};;
    esac
done

echo "args:"
for i; do 
   echo $i 
done

hugo new links/$slug.md
export FILE="content/links/$slug.md"
export SITE=$(echo $url | awk -F/ '{print $3}')

# Escape a string for use inside a double-quoted YAML scalar.
yaml_escape() {
    local s="$1"
    s=${s//\\/\\\\}   # backslash -> \\
    s=${s//\"/\\\"}   # double quote -> \"
    printf '%s' "$s"
}

# Replace the first frontmatter line for <field> with `field: <value>` in place.
# Unlike sed, this preserves all special characters in value (/ & \ " etc.).
set_frontmatter_field() {
    local field="$1" value="$2" file="$3"
    local tmp="${file}.tmp"
    local replaced=0
    while IFS= read -r line || [ -n "$line" ]; do
        if [[ $replaced -eq 0 && $line == "${field}:"* ]]; then
            printf '%s: %s\n' "$field" "$value"
            replaced=1
        else
            printf '%s\n' "$line"
        fi
    done < "$file" > "$tmp" && mv "$tmp" "$file"
}

# Properly format tags as a YAML array with quoted values
format_tags() {
    local raw="$1"
    if [ -z "$raw" ]; then
        echo "[]"
        return
    fi
    
    # Split by comma, trim whitespace, quote each tag, and join
    IFS=',' read -ra tags_array <<< "$raw"
    formatted=""
    for tag in "${tags_array[@]}"; do
        # trim leading/trailing whitespace (xargs would mangle quotes)
        tag="${tag#"${tag%%[![:space:]]*}"}"
        tag="${tag%"${tag##*[![:space:]]}"}"
        if [ -n "$tag" ]; then
            tag=$(yaml_escape "$tag")
            if [ "$formatted" = "" ]; then
                formatted="\"${tag}\""
            else
                formatted="${formatted}, \"${tag}\""
            fi
        fi
    done
    
    echo "[${formatted}]"
}

export TAGS_ARRAY=$(format_tags "$tags")

set_frontmatter_field "title" "\"$(yaml_escape "$title")\"" "$FILE"
sed -i -E "s/site: $/site: $SITE/" $FILE
set_frontmatter_field "link_tags" "${TAGS_ARRAY}" "$FILE"
sed -i -E "s/formats: .+$/formats: $format/" $FILE

printf '\n%s\n%s' "$url" "$desc" >> $FILE
cat $FILE