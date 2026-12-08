"""Generate API.md directly from FastAPI's OpenAPI document."""
from __future__ import annotations

import sys
from pathlib import Path

from main import app

OUTPUT = Path(__file__).parent / "API.md"


def render() -> str:
    spec = app.openapi()
    lines = [
        "# ZanNext API Reference",
        "",
        "**Local base URL:** `http://localhost:8000` (configure the deployed HTTPS origin per environment)",
        "",
        "**Authentication:** JWT bearer token in `Authorization: Bearer <token>` for protected routes.",
        "",
        "**Interactive reference:** `/docs` (Swagger UI) and `/redoc` (ReDoc) on the running API.",
        "",
        "This file is generated from the active FastAPI OpenAPI schema. Do not edit the endpoint table manually.",
        "",
        "| Method | Path | Tag | Access | Summary |",
        "|---|---|---|---|---|",
    ]
    methods = {"get", "post", "put", "patch", "delete", "options", "head"}
    operation_count = 0
    for path, path_item in sorted(spec.get("paths", {}).items()):
        for method, operation in sorted(path_item.items()):
            if method.lower() not in methods or not isinstance(operation, dict):
                continue
            operation_count += 1
            tags = ", ".join(operation.get("tags", [])) or "general"
            access = "JWT" if operation.get("security") else "Public"
            summary = (operation.get("summary") or operation.get("operationId") or "").replace("|", "\\|").replace("\n", " ")
            lines.append(f"| `{method.upper()}` | `{path}` | {tags} | {access} | {summary} |")
    lines.extend([
        "",
        f"**Total:** {len(spec.get('paths', {}))} unique paths, {operation_count} operations.",
        "",
        "## Status codes",
        "",
        "Common responses include 200 OK, 201 Created, 400 Bad Request, 401 Unauthorized, 403 Forbidden, 404 Not Found, 409 Conflict, 422 Validation Error, and 429 Rate Limited. Route-specific schemas and response details are available in `/docs`.",
        "",
    ])
    return "\n".join(lines)


def main() -> int:
    generated = render()
    if "--check" in sys.argv:
        current = OUTPUT.read_text() if OUTPUT.exists() else ""
        if current != generated:
            print("API.md is stale. Run: python generate_api_reference.py")
            return 1
        print("API.md matches the active OpenAPI schema.")
        return 0
    OUTPUT.write_text(generated)
    print(f"Generated {OUTPUT} from {len(app.openapi()['paths'])} paths.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
