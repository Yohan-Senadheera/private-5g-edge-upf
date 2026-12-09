#!/usr/bin/env python3
"""Set one value in a YAML file.

Usage: yamlset.py FILE PATH VALUE
  PATH  dotted keys with optional list indexes, e.g. upf.pfcp.server[0].address
  VALUE parsed as JSON when valid (lists, numbers), otherwise kept as a string

Missing dicts and list items on the path are created. Comments in the file
are not kept, so the scripts keep a copy of the original next to it.
"""
import json
import re
import sys

import yaml

TOKEN = re.compile(r"([^.\[\]]+)|\[(\d+)\]")


def parse_path(path):
    parts = []
    for key, index in TOKEN.findall(path):
        parts.append(int(index) if index else key)
    return parts


def empty_for(next_part):
    return [] if isinstance(next_part, int) else {}


def set_value(root, parts, value):
    node = root
    for i, part in enumerate(parts[:-1]):
        nxt = parts[i + 1]
        if isinstance(part, int):
            while len(node) <= part:
                node.append(empty_for(nxt))
            if node[part] is None:
                node[part] = empty_for(nxt)
            node = node[part]
        else:
            if node.get(part) is None:
                node[part] = empty_for(nxt)
            node = node[part]
    last = parts[-1]
    if isinstance(last, int):
        while len(node) <= last:
            node.append(None)
    node[last] = value


def main():
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    path_file, dotted, raw = sys.argv[1:]
    try:
        value = json.loads(raw)
    except ValueError:
        value = raw
    with open(path_file) as f:
        data = yaml.safe_load(f) or {}
    set_value(data, parse_path(dotted), value)
    with open(path_file, "w") as f:
        yaml.safe_dump(data, f, sort_keys=False, default_flow_style=False)


if __name__ == "__main__":
    main()
