"""Rewrite only an exact bot co-author trailer in an isolated bare repository."""
import argparse
import json
import pathlib
import subprocess

BOT = b"Co-Authored-By: Devin <158243242+devin-ai-integration[bot]@users.noreply.github.com>"


def git(repo, *args, data=None):
    return subprocess.run(["git", "-C", str(repo), *args], input=data,
                          stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=True).stdout


def transform(raw, mapping):
    header, message = raw.split(b"\n\n", 1)
    lines = header.split(b"\n")
    result = []
    for line in lines:
        if line.startswith(b"parent "):
            parent = line[7:].decode("ascii")
            line = b"parent " + mapping[parent].encode("ascii")
        result.append(line)
    cleaned = b"".join(line for line in message.splitlines(keepends=True)
                       if line.rstrip(b"\r\n") != BOT)
    rewritten = b"\n".join(result) + b"\n\n" + cleaned
    if rewritten != raw and (b"\ngpgsig " in b"\n" + header or b"\nmergetag " in b"\n" + header):
        raise RuntimeError("Signed commit/tag requires a separate explicit handling plan")
    return rewritten, message.count(BOT)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("repo", type=pathlib.Path)
    parser.add_argument("report", type=pathlib.Path)
    parser.add_argument("--verify", action="store_true")
    args = parser.parse_args()
    if args.verify:
        report = json.loads(args.report.read_text(encoding="utf-8"))
        mapping = report["mapping"]
        count = 0
        for old, new in mapping.items():
            original = git(args.repo, "cat-file", "commit", old)
            expected, removed = transform(original, mapping)
            actual = git(args.repo, "cat-file", "commit", new)
            if actual != expected:
                raise RuntimeError(f"Commit metadata/message mismatch: {old}")
            if original.splitlines()[0] != actual.splitlines()[0]:
                raise RuntimeError(f"Tree changed: {old}")
            count += removed
        current = git(args.repo, "rev-parse", "refs/heads/main").decode().strip()
        assert current == report["new_head"]
        assert count == report["removed_trailers"] == 2
        messages = git(args.repo, "log", "main", "--format=%B")
        assert BOT not in messages
        git(args.repo, "fsck", "--full", "--no-reflogs")
        print(f"PASS: {len(mapping)} commit trees and raw metadata verified; two bot trailers removed")
        return
    assert git(args.repo, "rev-parse", "--is-bare-repository").strip() == b"true"
    old_head = git(args.repo, "rev-parse", "refs/heads/main").decode().strip()
    commits = git(args.repo, "rev-list", "--reverse", "--topo-order", "main").decode().splitlines()
    mapping = {}
    removed = 0
    for old in commits:
        raw = git(args.repo, "cat-file", "commit", old)
        rewritten, count = transform(raw, mapping)
        removed += count
        new = git(args.repo, "hash-object", "-t", "commit", "-w", "--stdin", data=rewritten).decode().strip()
        mapping[old] = new
    assert removed == 2, f"Expected two bot trailers, found {removed}"
    new_head = mapping[old_head]
    report = {"old_head": old_head, "new_head": new_head, "removed_trailers": removed,
              "mapping": mapping, "rewritten_commits": sum(k != v for k, v in mapping.items())}
    args.report.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    git(args.repo, "update-ref", "refs/heads/main", new_head, old_head)
    print(json.dumps({k: v for k, v in report.items() if k != "mapping"}))


if __name__ == "__main__":
    main()
