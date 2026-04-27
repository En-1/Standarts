from __future__ import annotations

import json
import os
import time
from pathlib import Path
from typing import Any
from urllib.parse import quote

import httpx
import yaml
from fastmcp import FastMCP


mcp = FastMCP("service-catalog")


def env(name: str, default: str = "") -> str:
    return os.getenv(name, default).strip()


GITLAB_URL = env("GITLAB_URL", "http://gitlab.local").rstrip("/")
GITLAB_API_URL = env("GITLAB_API_URL", f"{GITLAB_URL}/api/v4").rstrip("/")
GITLAB_TOKEN = env("GITLAB_PERSONAL_ACCESS_TOKEN")
CATALOG_GROUPS = [part.strip() for part in env("CATALOG_GROUPS").split(",") if part.strip()]
CATALOG_ENTRY_PATH = env("CATALOG_ENTRY_PATH", "docs/service-catalog-entry.yml")
CATALOG_DEFAULT_BRANCH = env("CATALOG_DEFAULT_BRANCH", "main")
CATALOG_CACHE_PATH = Path(env("CATALOG_CACHE_PATH", "/data/service-catalog-cache.json"))
CACHE_TTL_SECONDS = int(env("CATALOG_CACHE_TTL_SECONDS", "3600"))


def gitlab_headers() -> dict[str, str]:
    if not GITLAB_TOKEN:
        raise RuntimeError("GITLAB_PERSONAL_ACCESS_TOKEN is required")
    return {"PRIVATE-TOKEN": GITLAB_TOKEN}


def gitlab_get(path: str, params: dict[str, Any] | None = None) -> Any:
    url = f"{GITLAB_API_URL}{path}"
    with httpx.Client(timeout=30.0, headers=gitlab_headers(), follow_redirects=True) as client:
        response = client.get(url, params=params)
        response.raise_for_status()
        return response.json()


def gitlab_get_text(path: str, params: dict[str, Any] | None = None) -> str:
    url = f"{GITLAB_API_URL}{path}"
    with httpx.Client(timeout=30.0, headers=gitlab_headers(), follow_redirects=True) as client:
        response = client.get(url, params=params)
        response.raise_for_status()
        return response.content.decode("utf-8")


def project_web_url(project: dict[str, Any]) -> str:
    return str(project.get("web_url") or f"{GITLAB_URL}/{project.get('path_with_namespace', '')}")


def list_group_projects(group: str) -> list[dict[str, Any]]:
    encoded_group = quote(group, safe="")
    projects: list[dict[str, Any]] = []
    page = 1
    while True:
        batch = gitlab_get(
            f"/groups/{encoded_group}/projects",
            {
                "include_subgroups": "true",
                "archived": "false",
                "simple": "true",
                "per_page": 100,
                "page": page,
            },
        )
        if not batch:
            break
        projects.extend(batch)
        page += 1
    return projects


def fetch_catalog_entry(project_id: int | str) -> dict[str, Any] | None:
    encoded_path = quote(CATALOG_ENTRY_PATH, safe="")
    refs = [CATALOG_DEFAULT_BRANCH, "main", "master"]
    for ref in dict.fromkeys(refs):
        try:
            file_info = gitlab_get_text(
                f"/projects/{project_id}/repository/files/{encoded_path}/raw",
                {"ref": ref},
            )
            return yaml.safe_load(file_info) or {}
        except httpx.HTTPStatusError as error:
            if error.response.status_code in {404, 400}:
                continue
            raise
    return None


def normalize_entry(project: dict[str, Any], entry: dict[str, Any]) -> dict[str, Any]:
    project_path = str(project.get("path_with_namespace") or project.get("name") or project.get("id"))
    service_id = str(entry.get("id") or project_path)
    capabilities = entry.get("capabilities") or entry.get("capabilities_provided") or []
    keywords = entry.get("keywords") or []
    tags = entry.get("tags") or {}
    if isinstance(tags, list):
        tags = {str(item): "true" for item in tags}
    return {
        "id": service_id,
        "name": entry.get("name") or project.get("name") or service_id,
        "description": entry.get("description") or "",
        "status": entry.get("status") or "active",
        "project_id": project.get("id"),
        "project_path": project_path,
        "web_url": project_web_url(project),
        "capabilities": capabilities if isinstance(capabilities, list) else [capabilities],
        "keywords": keywords if isinstance(keywords, list) else [keywords],
        "tags": tags if isinstance(tags, dict) else {},
        "api_contract": entry.get("api_contract"),
        "spec": entry.get("spec"),
        "raw": entry,
    }


def save_cache(entries: list[dict[str, Any]]) -> None:
    CATALOG_CACHE_PATH.parent.mkdir(parents=True, exist_ok=True)
    payload = {"updated_at": int(time.time()), "entries": entries}
    CATALOG_CACHE_PATH.write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8")


def read_cache() -> tuple[int, list[dict[str, Any]]]:
    if not CATALOG_CACHE_PATH.exists():
        return 0, []
    payload = json.loads(CATALOG_CACHE_PATH.read_text(encoding="utf-8"))
    return int(payload.get("updated_at") or 0), list(payload.get("entries") or [])


def refresh_entries() -> list[dict[str, Any]]:
    if not CATALOG_GROUPS:
        raise RuntimeError("CATALOG_GROUPS must contain at least one GitLab group path")

    entries: list[dict[str, Any]] = []
    seen_projects: set[int] = set()
    for group in CATALOG_GROUPS:
        for project in list_group_projects(group):
            project_id = int(project["id"])
            if project_id in seen_projects:
                continue
            seen_projects.add(project_id)
            entry = fetch_catalog_entry(project_id)
            if entry:
                entries.append(normalize_entry(project, entry))

    save_cache(entries)
    return entries


def get_entries(refresh: bool = False) -> list[dict[str, Any]]:
    updated_at, entries = read_cache()
    if refresh or not entries or time.time() - updated_at > CACHE_TTL_SECONDS:
        return refresh_entries()
    return entries


def text_match(needle: str, values: list[Any]) -> bool:
    normalized_needle = needle.lower()
    return any(normalized_needle in str(value).lower() for value in values)


@mcp.tool()
def refresh_catalog() -> dict[str, Any]:
    """Refresh service catalog entries from GitLab."""
    entries = refresh_entries()
    return {"count": len(entries), "entries": entries}


@mcp.tool()
def search_by_capability(capability: str, limit: int = 20, refresh: bool = False) -> list[dict[str, Any]]:
    """Search services by provided capability."""
    entries = get_entries(refresh=refresh)
    matches = [
        entry
        for entry in entries
        if text_match(capability, entry.get("capabilities", []))
        or text_match(capability, [entry.get("name"), entry.get("description")])
    ]
    return matches[:limit]


@mcp.tool()
def search_by_keywords(query: str, limit: int = 20, refresh: bool = False) -> list[dict[str, Any]]:
    """Search services by keywords, name, description, capabilities, and tags."""
    entries = get_entries(refresh=refresh)
    matches = []
    for entry in entries:
        searchable = [
            entry.get("name"),
            entry.get("description"),
            *entry.get("keywords", []),
            *entry.get("capabilities", []),
            *entry.get("tags", {}).keys(),
            *entry.get("tags", {}).values(),
        ]
        if text_match(query, searchable):
            matches.append(entry)
    return matches[:limit]


@mcp.tool()
def list_services_by_tag(tag_key: str, tag_value: str = "", limit: int = 50, refresh: bool = False) -> list[dict[str, Any]]:
    """List services by tag key and optional tag value."""
    entries = get_entries(refresh=refresh)
    matches = []
    for entry in entries:
        tags = entry.get("tags", {})
        if tag_key in tags and (not tag_value or str(tags[tag_key]).lower() == tag_value.lower()):
            matches.append(entry)
    return matches[:limit]


@mcp.tool()
def get_service_details(service_id: str, refresh: bool = False) -> dict[str, Any] | None:
    """Return full service catalog entry by id or project path."""
    entries = get_entries(refresh=refresh)
    for entry in entries:
        if service_id in {entry.get("id"), entry.get("project_path"), entry.get("name")}:
            return entry
    return None


if __name__ == "__main__":
    mcp.run()
