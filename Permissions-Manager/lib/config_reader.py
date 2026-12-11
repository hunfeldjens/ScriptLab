#!/usr/bin/env python3
from __future__ import annotations

import argparse
import grp
import os
from pathlib import Path
import pwd
import re
import sys
from typing import Any

import yaml
from yaml.constructor import ConstructorError


MAX_CONFIG_BYTES = 1024 * 1024
NAME_PATTERN = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$")


class UniqueKeyLoader(yaml.SafeLoader):
    pass


def construct_unique_mapping(
    loader: UniqueKeyLoader, node: yaml.nodes.MappingNode, deep: bool = False
) -> dict[Any, Any]:
    mapping: dict[Any, Any] = {}
    for key_node, value_node in node.value:
        key = loader.construct_object(key_node, deep=deep)
        if key in mapping:
            raise ConstructorError(
                "while constructing a mapping",
                node.start_mark,
                f"duplicate key: {key!r}",
                key_node.start_mark,
            )
        mapping[key] = loader.construct_object(value_node, deep=deep)
    return mapping


UniqueKeyLoader.add_constructor(
    yaml.resolver.BaseResolver.DEFAULT_MAPPING_TAG, construct_unique_mapping
)


class ConfigurationError(ValueError):
    pass


def require_mapping(value: Any, context: str) -> dict[str, Any]:
    if not isinstance(value, dict):
        raise ConfigurationError(f"{context} muss ein YAML-Objekt sein.")
    if not all(isinstance(key, str) for key in value):
        raise ConfigurationError(f"{context} darf nur Textschlüssel enthalten.")
    return value


def reject_unknown_keys(
    mapping: dict[str, Any], allowed: set[str], context: str
) -> None:
    unknown = sorted(set(mapping) - allowed)
    if unknown:
        raise ConfigurationError(
            f"{context} enthält unbekannte Schlüssel: {', '.join(unknown)}"
        )


def require_integer(
    value: Any, context: str, minimum: int, maximum: int
) -> int:
    if isinstance(value, bool) or not isinstance(value, int):
        raise ConfigurationError(f"{context} muss eine Ganzzahl sein.")
    if not minimum <= value <= maximum:
        raise ConfigurationError(
            f"{context} muss zwischen {minimum} und {maximum} liegen."
        )
    return value


def require_bool(value: Any, context: str) -> bool:
    if not isinstance(value, bool):
        raise ConfigurationError(f"{context} muss true oder false sein.")
    return value


def require_safe_text(value: Any, context: str) -> str:
    if not isinstance(value, str) or not value:
        raise ConfigurationError(f"{context} muss ein nicht leerer Text sein.")
    if any(character in value for character in ("\x00", "\n", "\r", "\t")):
        raise ConfigurationError(f"{context} enthält unzulässige Steuerzeichen.")
    return value


def resolve_directory(value: Any, context: str) -> Path:
    raw = require_safe_text(value, context)
    path = Path(raw)
    if not path.is_absolute():
        raise ConfigurationError(f"{context} muss ein absoluter Pfad sein.")
    if path.is_symlink():
        raise ConfigurationError(f"{context} darf kein symbolischer Link sein.")
    try:
        resolved = path.resolve(strict=True)
    except (FileNotFoundError, RuntimeError) as error:
        raise ConfigurationError(f"{context} existiert nicht: {raw}") from error
    if not resolved.is_dir():
        raise ConfigurationError(f"{context} ist kein Verzeichnis: {resolved}")
    if resolved == Path("/"):
        raise ConfigurationError(f"{context} darf nicht das Wurzelverzeichnis sein.")
    return resolved


def load_configuration(config_path: Path) -> dict[str, Any]:
    try:
        file_size = config_path.stat().st_size
    except FileNotFoundError as error:
        raise ConfigurationError(
            f"Konfigurationsdatei fehlt: {config_path}"
        ) from error
    if file_size > MAX_CONFIG_BYTES:
        raise ConfigurationError(
            f"Konfigurationsdatei ist größer als {MAX_CONFIG_BYTES} Byte."
        )

    try:
        with config_path.open("r", encoding="utf-8") as handle:
            document = yaml.load(handle, Loader=UniqueKeyLoader)
    except (OSError, UnicodeError, yaml.YAMLError) as error:
        raise ConfigurationError(f"YAML konnte nicht gelesen werden: {error}") from error

    root = require_mapping(document, "Konfiguration")
    reject_unknown_keys(
        root, {"version", "settings", "allowed_roots", "targets"}, "Konfiguration"
    )
    if root.get("version") != 1:
        raise ConfigurationError("version muss exakt 1 sein.")

    settings = require_mapping(root.get("settings"), "settings")
    reject_unknown_keys(
        settings,
        {"log_retention_days", "full_reapply_interval_hours"},
        "settings",
    )
    parsed_settings = {
        "log_retention_days": require_integer(
            settings.get("log_retention_days"),
            "settings.log_retention_days",
            1,
            365,
        ),
        "full_reapply_interval_hours": require_integer(
            settings.get("full_reapply_interval_hours"),
            "settings.full_reapply_interval_hours",
            1,
            720,
        ),
    }

    allowed_roots_value = root.get("allowed_roots")
    if not isinstance(allowed_roots_value, list) or not allowed_roots_value:
        raise ConfigurationError("allowed_roots muss eine nicht leere Liste sein.")
    allowed_roots = [
        resolve_directory(value, f"allowed_roots[{index}]")
        for index, value in enumerate(allowed_roots_value)
    ]

    targets_value = root.get("targets")
    if not isinstance(targets_value, list) or not targets_value:
        raise ConfigurationError("targets muss eine nicht leere Liste sein.")

    parsed_targets: list[dict[str, Any]] = []
    seen_names: set[str] = set()
    seen_paths: set[Path] = set()
    for index, target_value in enumerate(targets_value):
        context = f"targets[{index}]"
        target = require_mapping(target_value, context)
        reject_unknown_keys(
            target,
            {
                "name",
                "path",
                "owner",
                "group",
                "enabled",
                "top_level_shell_scripts_executable",
            },
            context,
        )

        name = require_safe_text(target.get("name"), f"{context}.name")
        if not NAME_PATTERN.fullmatch(name):
            raise ConfigurationError(
                f"{context}.name enthält unzulässige Zeichen oder ist zu lang."
            )
        if name in seen_names:
            raise ConfigurationError(f"Zielname ist doppelt vorhanden: {name}")
        seen_names.add(name)

        path = resolve_directory(target.get("path"), f"{context}.path")
        if path in seen_paths:
            raise ConfigurationError(f"Zielpfad ist doppelt vorhanden: {path}")
        seen_paths.add(path)
        if not any(path == root_path or path.is_relative_to(root_path) for root_path in allowed_roots):
            raise ConfigurationError(
                f"Zielpfad liegt außerhalb von allowed_roots: {path}"
            )

        owner = require_safe_text(target.get("owner"), f"{context}.owner")
        group = require_safe_text(target.get("group"), f"{context}.group")
        try:
            pwd.getpwnam(owner)
        except KeyError as error:
            raise ConfigurationError(f"Linux-Benutzer existiert nicht: {owner}") from error
        try:
            grp.getgrnam(group)
        except KeyError as error:
            raise ConfigurationError(f"Linux-Gruppe existiert nicht: {group}") from error

        parsed_targets.append(
            {
                "name": name,
                "path": str(path),
                "owner": owner,
                "group": group,
                "enabled": require_bool(target.get("enabled"), f"{context}.enabled"),
                "top_level_shell_scripts_executable": require_bool(
                    target.get("top_level_shell_scripts_executable"),
                    f"{context}.top_level_shell_scripts_executable",
                ),
            }
        )

    if not any(target["enabled"] for target in parsed_targets):
        raise ConfigurationError("Mindestens ein Ziel muss aktiviert sein.")

    return {"settings": parsed_settings, "targets": parsed_targets}


def main() -> int:
    argument_parser = argparse.ArgumentParser()
    argument_parser.add_argument("command", choices=("check", "settings", "targets"))
    argument_parser.add_argument("config", type=Path)
    arguments = argument_parser.parse_args()

    try:
        configuration = load_configuration(arguments.config)
    except ConfigurationError as error:
        print(f"FEHLER: {error}", file=sys.stderr)
        return 2

    if arguments.command == "check":
        return 0
    if arguments.command == "settings":
        settings = configuration["settings"]
        print(
            f"{settings['log_retention_days']}\t"
            f"{settings['full_reapply_interval_hours']}"
        )
        return 0

    for target in configuration["targets"]:
        print(
            "\t".join(
                (
                    "1" if target["enabled"] else "0",
                    target["name"],
                    target["path"],
                    target["owner"],
                    target["group"],
                    "1" if target["top_level_shell_scripts_executable"] else "0",
                )
            )
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

