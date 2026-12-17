#!/usr/bin/env python3
"""Validate one full MoUI inspect report and retain compact evidence.

The runtime view tree is preorder, so depth + child_count are enough to
reconstruct parentage. A frame that leaves the root viewport is allowed only
when one of its ancestors is a real MoUI Scroll node.
"""

import argparse
import json
from pathlib import Path


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser()
    parser.add_argument("inspect_json", type=Path)
    parser.add_argument("--semantics-out", type=Path, required=True)
    parser.add_argument("--summary-out", type=Path)
    parser.add_argument("--width", type=float, required=True)
    parser.add_argument("--height", type=float, required=True)
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    envelope = json.loads(args.inspect_json.read_text())
    report = envelope["report"]
    view_nodes = report["view_tree"]["nodes"]
    layout = report["layout"]
    root = layout["root_frame"]
    width = root["size"]["width"]
    height = root["size"]["height"]

    parents: dict[int, int | None] = {}
    kinds: dict[int, str] = {}
    stack: list[dict] = []
    for node in view_nodes:
        depth = node["depth"]
        while stack and stack[-1]["depth"] >= depth:
            stack.pop()
        parents[node["element_id"]] = stack[-1]["element_id"] if stack else None
        kinds[node["element_id"]] = node["kind"]
        stack.append(node)

    def under_scroll(element_id: int) -> bool:
        current: int | None = element_id
        while current is not None:
            if kinds.get(current) == "Scroll":
                return True
            current = parents.get(current)
        return False

    non_scroll_out = []
    scroll_out = 0
    for node in layout["bounds"]:
        frame = node["frame"]
        x = frame["origin"]["x"]
        y = frame["origin"]["y"]
        node_width = frame["size"]["width"]
        node_height = frame["size"]["height"]
        outside = (
            x < -0.01
            or y < -0.01
            or x + node_width > width + 0.01
            or y + node_height > height + 0.01
        )
        if not outside:
            continue
        if under_scroll(node["element_id"]):
            scroll_out += 1
        else:
            non_scroll_out.append(
                {
                    "element_id": node["element_id"],
                    "kind": kinds.get(node["element_id"], ""),
                    "frame": frame,
                }
            )

    dimensions_ok = abs(width - args.width) < 0.01 and abs(height - args.height) < 0.01
    diagnostics = envelope.get("diagnostics", [])
    summary = {
        "ok": bool(envelope.get("ok")),
        "renderer": "skia",
        "logical_size": {"width": width, "height": height},
        "expected_size": {"width": args.width, "height": args.height},
        "dimensions_ok": dimensions_ok,
        "diagnostics": diagnostics,
        "view_nodes": len(view_nodes),
        "layout_nodes": len(layout["bounds"]),
        "scroll_descendant_out_of_root": scroll_out,
        "non_scroll_out_of_root": len(non_scroll_out),
        "non_scroll_out_nodes": non_scroll_out,
        "edges": len(non_scroll_out),
        "semantics": {
            "nodes": report["semantics"]["node_count"],
            "focusable": report["semantics"]["focusable_count"],
            "actions": report["semantics"]["action_count"],
            "scroll_views": sum(
                1
                for node in report["semantics"]["nodes"]
                if node["role"] == "ScrollView"
            ),
        },
    }

    compact = {
        "schemaVersion": envelope["schemaVersion"],
        "ok": summary["ok"] and dimensions_ok and not diagnostics
        and not non_scroll_out,
        "tool": envelope["tool"],
        "toolVersion": envelope["toolVersion"],
        "project": envelope["project"],
        "report": {"semantics": report["semantics"]},
        "diagnostics": diagnostics,
    }
    args.semantics_out.parent.mkdir(parents=True, exist_ok=True)
    args.semantics_out.write_text(
        json.dumps(compact, ensure_ascii=False, separators=(",", ":"))
    )
    if args.summary_out:
        args.summary_out.parent.mkdir(parents=True, exist_ok=True)
        args.summary_out.write_text(json.dumps(summary, ensure_ascii=False, indent=2))

    print(
        f"nodes={summary['view_nodes']} "
        f"edges={summary['edges']} scroll_out={scroll_out} "
        f"non_scroll_out={len(non_scroll_out)} "
        f"diagnostics={len(diagnostics)} dimensions_ok={dimensions_ok}"
    )
    return 0 if compact["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
