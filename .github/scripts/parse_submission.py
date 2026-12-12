#!/usr/bin/env python3
"""从 Issue Form 生成的 markdown 里解析字段，写进 $GITHUB_OUTPUT。"""
import json
import os
import re
import sys


def parse(body: str) -> dict:
    fields = {}
    cur = None
    for raw in body.splitlines():
        line = raw.rstrip()
        m = re.match(r"^###\s+(.+?)\s*$", line)
        if m:
            cur = m.group(1).strip()
            fields[cur] = ""
            continue
        if cur is None:
            continue
        if line.strip() in ("", "No response", "_No response_"):
            continue
        fields[cur] = (fields[cur] + "\n" + line.strip()).strip() if fields[cur] else line.strip()
    return fields


def main() -> int:
    body = sys.argv[1] if len(sys.argv) > 1 else ""
    f = parse(body)

    def get(*keys):
        for k in keys:
            for name, val in f.items():
                if k in name:
                    return val.strip()
        return ""

    student_id = get("学号")
    name = get("姓名")
    username = get("GitHub 用户名", "用户名").lstrip("@").strip("/")
    repo = get("仓库链接", "仓库").strip()

    errors = []
    if not re.fullmatch(r"\d{6,12}", student_id):
        errors.append("学号要填 6–12 位数字")
    if not name:
        errors.append("姓名没填")
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9-]{0,38}", username):
        errors.append("GitHub 用户名格式不对（只能是字母、数字和 -）")
    if repo and not re.fullmatch(r"https://github\.com/[^/\s]+/[^/\s]+/?", repo):
        errors.append("仓库链接要形如 https://github.com/用户名/仓库名（没有就留空）")

    repo = repo.rstrip("/")
    needs_repo = not repo
    out = {
        "student_id": student_id,
        "name": name,
        "username": username,
        "repo": repo,
        "needs_repo": needs_repo,
        "errors": errors,
        "ok": not errors,
        "name_has_id": bool(student_id and repo and student_id in repo),
    }

    outfile = os.environ.get("GITHUB_OUTPUT", "")
    if outfile:
        with open(outfile, "a", encoding="utf-8") as fh:
            for k, v in out.items():
                if isinstance(v, str):
                    fh.write(f"{k}={v.replace(chr(10), ' ')}\n")
                elif isinstance(v, bool):
                    fh.write(f"{k}={'true' if v else 'false'}\n")
                else:
                    fh.write(f"{k}={json.dumps(v, ensure_ascii=False)}\n")
    print(json.dumps(out, ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
