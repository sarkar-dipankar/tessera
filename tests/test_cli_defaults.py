"""CLI defaults: loopback binding and MQTT password handling."""

import argparse
import sys
from unittest import mock

from tessera.cli import main as main_cli
from tessera.cli import node as node_cli


def _captured_node_args(monkeypatch, argv):
    captured = {}
    monkeypatch.setattr(sys, "argv", argv)
    monkeypatch.setattr(
        main_cli, "handle_node_mode", lambda args: captured.setdefault("args", args)
    )
    main_cli.main()
    return captured["args"]


def test_node_start_binds_loopback_by_default(monkeypatch):
    monkeypatch.delenv("TESSERA_HOST", raising=False)
    args = _captured_node_args(
        monkeypatch, ["tessera", "node", "start", "-t", "core", "-i", "n1"]
    )
    assert args.host == "127.0.0.1"


def test_node_start_host_can_be_overridden(monkeypatch):
    monkeypatch.setenv("TESSERA_HOST", "0.0.0.0")
    args = _captured_node_args(
        monkeypatch, ["tessera", "node", "start", "-t", "core", "-i", "n1"]
    )
    assert args.host == "0.0.0.0"
    monkeypatch.delenv("TESSERA_HOST")
    args = _captured_node_args(
        monkeypatch,
        ["tessera", "node", "start", "-t", "core", "-i", "n1", "--host", "10.0.0.5"],
    )
    assert args.host == "10.0.0.5"


def test_node_module_cli_binds_loopback_by_default(monkeypatch):
    monkeypatch.delenv("TESSERA_HOST", raising=False)
    captured = {}

    async def fake_start(args):
        captured["args"] = args

    monkeypatch.setattr(
        sys, "argv", ["tessera-node", "start", "-t", "core", "-i", "n1"]
    )
    monkeypatch.setattr(node_cli, "handle_start_command", fake_start)
    node_cli.main()
    assert captured["args"].host == "127.0.0.1"


def _ns(**kw):
    base = {"mqtt_user": None, "mqtt_pass": None}
    base.update(kw)
    return argparse.Namespace(**base)


def test_mqtt_password_from_env_preferred(capsys):
    pw = main_cli.resolve_mqtt_password(
        _ns(mqtt_user="u"),
        environ={"TESSERA_MQTT_PASSWORD": "from-env"},
        stdin_isatty=lambda: False,
    )
    assert pw == "from-env"
    assert "Warning" not in capsys.readouterr().err


def test_mqtt_password_flag_still_works_but_warns(capsys):
    pw = main_cli.resolve_mqtt_password(
        _ns(mqtt_user="u", mqtt_pass="flag"), environ={}, stdin_isatty=lambda: False
    )
    assert pw == "flag"
    assert "TESSERA_MQTT_PASSWORD" in capsys.readouterr().err


def test_mqtt_password_prompted_when_user_set():
    prompt = mock.Mock(return_value="typed")
    pw = main_cli.resolve_mqtt_password(
        _ns(mqtt_user="u"), environ={}, prompt=prompt, stdin_isatty=lambda: True
    )
    assert pw == "typed"
    prompt.assert_called_once()


def test_mqtt_no_password_without_user():
    prompt = mock.Mock()
    assert (
        main_cli.resolve_mqtt_password(
            _ns(), environ={}, prompt=prompt, stdin_isatty=lambda: True
        )
        is None
    )
    prompt.assert_not_called()
