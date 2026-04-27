from __future__ import annotations

import json
import os
import sys
import threading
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
CACHE_TTL_SECONDS = int(env("CATALOG_CACHE_TTL_SECONDS", "1800"))
REFRESH_INTERVAL_SECONDS = int(env("CATALOG_REFRESH_INTERVAL_SECONDS", "1800"))
REFRESH_LOCK = threading.Lock()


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


def fetch_catalog_entry(project: dict[str, Any]) -> dict[str, Any] | None:
    project_id = project["id"]
    encoded_path = quote(CATALOG_ENTRY_PATH, safe="")
    refs = [project.get("default_branch"), CATALOG_DEFAULT_BRANCH, "main", "master", "develop"]
    for ref in dict.fromkeys(refs):
        if not ref:
            continue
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
        "business_value": entry.get("business_value") or "",
        "audience": as_list(entry.get("audience")),
        "use_cases": as_list(entry.get("use_cases")),
        "functional_scope": as_list(entry.get("functional_scope")),
        "out_of_scope": as_list(entry.get("out_of_scope")),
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

    with REFRESH_LOCK:
        entries: list[dict[str, Any]] = []
        seen_projects: set[int] = set()
        for group in CATALOG_GROUPS:
            for project in list_group_projects(group):
                project_id = int(project["id"])
                if project_id in seen_projects:
                    continue
                seen_projects.add(project_id)
                entry = fetch_catalog_entry(project)
                if entry:
                    entries.append(normalize_entry(project, entry))

        save_cache(entries)
        return entries


def refresh_loop() -> None:
    if REFRESH_INTERVAL_SECONDS <= 0:
        print("Service Catalog auto-refresh is disabled", file=sys.stderr, flush=True)
        return

    print(
        f"Service Catalog auto-refresh interval: {REFRESH_INTERVAL_SECONDS}s",
        file=sys.stderr,
        flush=True,
    )
    while True:
        time.sleep(REFRESH_INTERVAL_SECONDS)
        try:
            entries = refresh_entries()
            print(
                f"Service Catalog auto-refresh complete: {len(entries)} entries",
                file=sys.stderr,
                flush=True,
            )
        except Exception as error:
            print(
                f"Service Catalog auto-refresh failed: {error}",
                file=sys.stderr,
                flush=True,
            )


def start_refresh_loop() -> None:
    thread = threading.Thread(target=refresh_loop, name="catalog-refresh-loop", daemon=True)
    thread.start()


def get_entries(refresh: bool = False) -> list[dict[str, Any]]:
    updated_at, entries = read_cache()
    if refresh or not entries or time.time() - updated_at > CACHE_TTL_SECONDS:
        return refresh_entries()
    return entries


def text_match(needle: str, values: list[Any]) -> bool:
    normalized_needle = needle.lower()
    return any(normalized_needle in str(value).lower() for value in values)


def as_list(value: Any) -> list[Any]:
    if value is None or value == "":
        return []
    if isinstance(value, list):
        return value
    return [value]


def clean_text(value: Any) -> str:
    return " ".join(str(value or "").split())


def sentence_fragment(value: Any) -> str:
    return clean_text(value).rstrip(".")


def bullet_list(values: list[Any], empty: str = "не указано") -> str:
    normalized = [clean_text(value) for value in values if clean_text(value)]
    if not normalized:
        return f"- {empty}"
    return "\n".join(f"- {value}" for value in normalized)


def format_tags(tags: dict[str, Any]) -> str:
    if not tags:
        return "не указано"
    return ", ".join(f"{key}={value}" for key, value in tags.items())


def service_card(entry: dict[str, Any]) -> str:
    raw = entry.get("raw") or {}
    environments = raw.get("environments") or {}
    local_environment = environments.get("local") if isinstance(environments, dict) else {}
    if not isinstance(local_environment, dict):
        local_environment = {}

    endpoint_lines = [
        f"- {key}: {value}"
        for key, value in local_environment.items()
        if clean_text(value)
    ]
    if not endpoint_lines:
        endpoint_lines = ["- не указано"]

    return "\n".join(
        [
            f"# {entry.get('name') or entry.get('id')}",
            "",
            f"**ID:** {entry.get('id')}",
            f"**Статус:** {entry.get('status')}",
            f"**Владелец:** {raw.get('owner') or 'не указан'}",
            f"**Репозиторий:** {entry.get('web_url') or raw.get('repository') or 'не указан'}",
            "",
            "## Назначение",
            clean_text(entry.get("description")) or "не указано",
            "",
            "## Бизнес-ценность",
            clean_text(entry.get("business_value")) or "не указано",
            "",
            "## Для кого",
            bullet_list(entry.get("audience", [])),
            "",
            "## Типовые сценарии",
            bullet_list(entry.get("use_cases", [])),
            "",
            "## Функциональный охват",
            bullet_list(entry.get("functional_scope", [])),
            "",
            "## Не входит в ответственность",
            bullet_list(entry.get("out_of_scope", [])),
            "",
            "## Capabilities",
            bullet_list(entry.get("capabilities", [])),
            "",
            "## Endpoint'ы",
            "\n".join(endpoint_lines),
            "",
            "## Ссылки",
            f"- spec: {entry.get('spec') or 'не указано'}",
            f"- api_contract: {entry.get('api_contract') or 'не указано'}",
            f"- tags: {format_tags(entry.get('tags', {}))}",
        ]
    )


def short_service_summary(entry: dict[str, Any]) -> str:
    description = sentence_fragment(entry.get("description")) or str(entry.get("name") or entry.get("id"))
    business_value = sentence_fragment(entry.get("business_value")) or "ценность не указана"
    capabilities = ", ".join(str(item) for item in entry.get("capabilities", [])[:5])
    if len(entry.get("capabilities", [])) > 5:
        capabilities += ", ..."
    return (
        f"- {entry.get('id')} ({entry.get('status')}) — "
        f"{description}. "
        f"Ценность: {business_value}. "
        f"Capabilities: {capabilities or 'не указано'}. "
        f"Репозиторий: {entry.get('web_url') or 'не указан'}"
    )


def searchable_values(entry: dict[str, Any]) -> list[Any]:
    return [
        entry.get("id"),
        entry.get("name"),
        entry.get("description"),
        entry.get("business_value"),
        *entry.get("audience", []),
        *entry.get("use_cases", []),
        *entry.get("functional_scope", []),
        *entry.get("keywords", []),
        *entry.get("capabilities", []),
        *entry.get("tags", {}).keys(),
        *entry.get("tags", {}).values(),
    ]


def find_service_entry(service_id: str, refresh: bool = False) -> dict[str, Any] | None:
    entries = get_entries(refresh=refresh)
    for entry in entries:
        if service_id in {entry.get("id"), entry.get("project_path"), entry.get("name")}:
            return entry
    return None


@mcp.tool()
def refresh_catalog() -> dict[str, Any]:
    """Refresh service catalog entries from GitLab."""
    entries = refresh_entries()
    return {"count": len(entries), "entries": entries}


@mcp.tool()
def catalog_overview(refresh: bool = False, limit: int = 20) -> str:
    """Return a human-readable overview of services known to Service Catalog MCP."""
    entries = get_entries(refresh=refresh)[:limit]
    if not entries:
        return "Каталог сервисов пуст: записи docs/service-catalog-entry.yml не найдены."

    lines = [
        "# Сервисы в каталоге",
        "",
        "Service Catalog MCP видит следующие сервисы. Это человекочитаемая сводка: назначение, бизнес-ценность, capabilities и ссылка на репозиторий.",
        "",
    ]
    lines.extend(short_service_summary(entry) for entry in entries)
    return "\n".join(lines)


@mcp.tool()
def explain_service(service_id: str, refresh: bool = False) -> str:
    """Return a human-readable service card with purpose, business value, capabilities, links, and endpoints."""
    entry = find_service_entry(service_id, refresh=refresh)
    if not entry:
        return f"Сервис `{service_id}` не найден в каталоге."
    return service_card(entry)


@mcp.tool()
def search_services(query: str, limit: int = 10, refresh: bool = False) -> str:
    """Search services and return a human-readable summary focused on business value and reuse."""
    entries = get_entries(refresh=refresh)
    matches = [entry for entry in entries if text_match(query, searchable_values(entry))]
    if not matches:
        return f"По запросу `{query}` сервисы не найдены."

    lines = [
        f"# Найденные сервисы по запросу: {query}",
        "",
    ]
    lines.extend(short_service_summary(entry) for entry in matches[:limit])
    return "\n".join(lines)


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
        if text_match(query, searchable_values(entry)):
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
    return find_service_entry(service_id, refresh=refresh)


if __name__ == "__main__":
    start_refresh_loop()
    mcp.run()
