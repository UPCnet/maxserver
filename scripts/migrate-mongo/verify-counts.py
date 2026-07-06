#!/usr/bin/env python3
"""Comptes pre/post restore per coleccions crítiques — RF-2."""
from __future__ import annotations

import argparse
import json
import sys

MAX_COLLECTIONS = (
    "users",
    "activity",
    "contexts",
    "conversations",
    "messages",
    "tokens",
)

OSIRIS_COLLECTIONS = ("tokens",)


def get_client(args):
    try:
        from pymongo import MongoClient
    except ImportError as exc:
        raise SystemExit(
            "cal pymongo: pip install pymongo>=4.10 (o entorn max-platform .venv)"
        ) from exc

    uri = args.uri
    if not uri:
        auth = ""
        if args.username:
            auth = f"{args.username}:{args.password}@"
        uri = f"mongodb://{auth}{args.host}:{args.port}/?authSource={args.authdb}"

    return MongoClient(uri, serverSelectionTimeoutMS=5000)


def count_db(client, db_name: str, collections: tuple[str, ...]) -> dict[str, int]:
    db = client[db_name]
    out: dict[str, int] = {}
    existing = set(db.list_collection_names())
    for name in collections:
        if name in existing:
            out[name] = db[name].estimated_document_count()
        else:
            out[name] = -1
    return out


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--host", default="localhost")
    parser.add_argument("--port", type=int, default=27017)
    parser.add_argument("--username")
    parser.add_argument("--password", default="")
    parser.add_argument("--authdb", default="admin")
    parser.add_argument("--uri", help="MongoDB URI (override host/port/auth)")
    parser.add_argument("--instance", required=True, help="Tenant, p.ex. unite")
    parser.add_argument(
        "--baseline",
        help="JSON de sortida anterior per comparar (verify-counts baseline.json)",
    )
    parser.add_argument("--json-out", help="Escriu comptes a fitxer JSON")
    args = parser.parse_args()

    client = get_client(args)
    instance = args.instance
    report = {
        "instance": instance,
        "max": count_db(client, f"max_{instance}", MAX_COLLECTIONS),
        "osiris": count_db(client, f"osiris_{instance}", OSIRIS_COLLECTIONS),
    }

    if args.json_out:
        with open(args.json_out, "w", encoding="utf-8") as fh:
            json.dump(report, fh, indent=2, sort_keys=True)
        print(f"Wrote {args.json_out}")

    print(json.dumps(report, indent=2, sort_keys=True))

    if args.baseline:
        with open(args.baseline, encoding="utf-8") as fh:
            base = json.load(fh)
        diffs = []
        for scope in ("max", "osiris"):
            for coll, count in report[scope].items():
                prev = base.get(scope, {}).get(coll)
                if prev is not None and prev != count:
                    diffs.append(f"{scope}.{coll}: {prev} → {count}")
        if diffs:
            print("DIFF:", file=sys.stderr)
            for line in diffs:
                print(f"  {line}", file=sys.stderr)
            return 1
        print("OK — comptes coincideixen amb baseline")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
