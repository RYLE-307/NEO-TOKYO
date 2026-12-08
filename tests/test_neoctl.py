import importlib.machinery
import io
import json
import pathlib
import os
import tarfile
import tempfile
import unittest
from contextlib import redirect_stdout
from unittest import mock

MODULE = importlib.machinery.SourceFileLoader(
    "neoctl", str(pathlib.Path(__file__).parents[1] / "bin" / "neoctl")
).load_module()


class NeoctlTests(unittest.TestCase):
    def test_status_reads_backlight_percentage(self):
        outputs = {("nmcli", "-t", "-f", "TYPE,STATE,NAME", "connection", "show", "--active"): "",
                   ("wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"): "Volume: 0.50",
                   ("brightnessctl", "-m"): "intel_backlight,backlight,500,1000,50%"}
        with mock.patch.object(MODULE.shutil, "which", return_value="/usr/bin/tool"), \
             mock.patch.object(MODULE, "command", side_effect=lambda *args: outputs[args]), redirect_stdout(io.StringIO()) as output:
            MODULE.status()
            self.assertEqual(json.loads(output.getvalue())["brightness"], "50%")

    def test_media_status_and_actions_use_playerctl_arguments(self):
        outputs = {("playerctl", "status"): "Playing", ("playerctl", "metadata", "title"): "Track", ("playerctl", "metadata", "artist"): "Artist"}
        with mock.patch.object(MODULE.shutil, "which", return_value="/usr/bin/playerctl"), \
             mock.patch.object(MODULE, "command", side_effect=lambda *args: outputs.get(args, "")) as command:
            output = io.StringIO()
            with redirect_stdout(output):
                MODULE.media()
                MODULE.media_action("next")
            self.assertEqual(json.loads(output.getvalue().splitlines()[0])["title"], "Track")
            command.assert_any_call("playerctl", "next")
            with self.assertRaises(ValueError):
                MODULE.media_action("next; rm -rf ~")
        def partial_metadata(*args):
            if args == ("playerctl", "status"):
                return "Paused"
            raise RuntimeError("no metadata")
        with mock.patch.object(MODULE.shutil, "which", return_value="/usr/bin/playerctl"), \
             mock.patch.object(MODULE, "command", side_effect=partial_metadata), redirect_stdout(io.StringIO()) as output:
            MODULE.media()
            self.assertTrue(json.loads(output.getvalue())["available"])

    def test_tasks_are_persistent_and_due_date_is_validated(self):
        with tempfile.TemporaryDirectory() as temporary, mock.patch.object(MODULE, "STATE", pathlib.Path(temporary)):
            output = io.StringIO()
            with redirect_stdout(output):
                MODULE.task_add("Review desktop", "2026-12-09")
            item = json.loads(output.getvalue())
            self.assertEqual(MODULE.tasks()[0]["due"], "2026-12-09")
            with redirect_stdout(io.StringIO()):
                MODULE.task_action("toggle", item["id"])
            self.assertTrue(MODULE.tasks()[0]["done"])
            self.assertEqual((pathlib.Path(temporary) / "tasks.json").stat().st_mode & 0o777, 0o600)
            with self.assertRaises(ValueError):
                MODULE.task_add("Bad", "2026-02-31")
            with self.assertRaises(ValueError):
                MODULE.task_action("remove", "../../other")
    def test_gpu_and_network_metrics_report_real_sysfs_values(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = pathlib.Path(temporary)
            device = root / "drm/card0/device"
            device.mkdir(parents=True)
            (device / "gpu_busy_percent").write_text("43")
            (device / "mem_info_vram_used").write_text(str(512 * 1024 ** 2))
            (device / "mem_info_vram_total").write_text(str(2048 * 1024 ** 2))
            self.assertEqual(MODULE.gpu_metrics(root / "drm")["vramUsedMiB"], 512)
            self.assertEqual(MODULE.gpu_metrics(root / "drm")["busyPercent"], 43)
            interface = root / "net/eth0"
            (interface / "statistics").mkdir(parents=True)
            (interface / "operstate").write_text("up")
            (interface / "statistics/rx_bytes").write_text(str(10 * 1024 ** 2))
            (interface / "statistics/tx_bytes").write_text(str(3 * 1024 ** 2))
            self.assertEqual(MODULE.network_metrics(root / "net"), [{"name": "eth0", "rxMiB": 10.0, "txMiB": 3.0}])

    def test_pins_persist_and_reject_invalid_entries(self):
        with tempfile.TemporaryDirectory() as temporary, mock.patch.object(MODULE, "STATE", pathlib.Path(temporary)):
            self.assertIn("firefox", MODULE.pins())
            with redirect_stdout(io.StringIO()):
                MODULE.toggle_pin("firefox")
                MODULE.toggle_pin("example")
            self.assertNotIn("firefox", MODULE.pins())
            self.assertIn("example", MODULE.pins())
            self.assertEqual((pathlib.Path(temporary) / "pins.json").stat().st_mode & 0o777, 0o600)
            (pathlib.Path(temporary) / "pins.json").write_text('["legacy.desktop"]')
            self.assertEqual(MODULE.pins(), ["legacy"])
            with self.assertRaises(ValueError):
                MODULE.toggle_pin("../../secret")

    def test_windows_and_minimize_restore(self):
        client = {"address": "0xabc", "title": "Browser", "class": "firefox", "mapped": True,
                  "workspace": {"id": 2, "name": "2"}}
        with mock.patch.object(MODULE, "json_command", side_effect=lambda *args: [client] if args[1] == "clients" else {"id": 2}), \
             mock.patch.object(MODULE, "command") as command:
            output = io.StringIO()
            with redirect_stdout(output):
                MODULE.windows()
            self.assertEqual(json.loads(output.getvalue())["windows"][0]["app"], "firefox")
            MODULE.window_action("minimize", "0xabc")
            command.assert_called_with("hyprctl", "dispatch", 'hl.dsp.window.move({ workspace = "special:neo-min", window = "address:0xabc", follow = false })')
            MODULE.window_action("restore", "0xabc")
            self.assertIn(mock.call("hyprctl", "dispatch", 'hl.dsp.window.move({ workspace = "2", window = "address:0xabc", follow = false })'), command.call_args_list)
            with self.assertRaises(ValueError):
                MODULE.window_action("close", "0xabc; rm -rf ~")

    def test_profile_and_journal_are_local(self):
        with tempfile.TemporaryDirectory() as temporary, mock.patch.object(MODULE, "CONFIG", pathlib.Path(temporary)), \
             mock.patch.object(MODULE, "STATE", pathlib.Path(temporary)), mock.patch.object(MODULE, "command") as command:
            for name in ("Beauty", "Balanced", "Performance"):
                (pathlib.Path(temporary) / f"profile-{name}.json").write_text(json.dumps({"name": name}))
            with redirect_stdout(io.StringIO()):
                for name in ("Beauty", "Balanced", "Performance"):
                    MODULE.profile(name)
                MODULE.journal("Sakura entry")
            self.assertEqual(MODULE.current_profile(), "Performance")
            effects = [call.args[2] for call in command.call_args_list]
            self.assertEqual(len(set(effects)), 3)
            self.assertIn("rounding = 16", effects[0])
            self.assertIn("blur = { enabled = true }", effects[0])
            self.assertIn("blur = { enabled = false }", effects[1])
            self.assertIn("animations = { enabled = false }", effects[2])
            self.assertEqual(json.loads((pathlib.Path(temporary) / "journal.jsonl").read_text())["text"], "Sakura entry")
            with self.assertRaises(ValueError):
                MODULE.profile("../secrets")

    def test_connections_do_not_store_credentials_or_run_shell(self):
        with tempfile.TemporaryDirectory() as temporary, mock.patch.object(MODULE, "STATE", pathlib.Path(temporary)), \
             mock.patch.object(MODULE.subprocess, "Popen") as launch:
            output = io.StringIO()
            with redirect_stdout(output):
                MODULE.save_connection("ssh", "Lab", "admin@example.test", "Servers")
            item = json.loads(output.getvalue())
            self.assertEqual(MODULE.connections()[0]["target"], "admin@example.test")
            with redirect_stdout(io.StringIO()):
                MODULE.connection_action("open", item["id"])
            launch.assert_called_with(["kitty", "-e", "ssh", "admin@example.test"], start_new_session=True)
            self.assertTrue(MODULE.connections()[0]["lastUsed"])
            with self.assertRaises(ValueError):
                MODULE.save_connection("ssh", "Bad", "host;echo secret", "Servers")

    def test_vpn_lifecycle_records_name_without_target(self):
        with tempfile.TemporaryDirectory() as temporary, mock.patch.object(MODULE, "STATE", pathlib.Path(temporary)), \
             mock.patch.object(MODULE, "command") as command:
            output = io.StringIO()
            with redirect_stdout(output):
                MODULE.save_connection("vpn", "Office", "private-vpn", "Work")
            item = json.loads(output.getvalue())
            with redirect_stdout(io.StringIO()):
                MODULE.connection_action("open", item["id"])
                MODULE.connection_action("disconnect", item["id"])
            command.assert_called_with("nmcli", "connection", "down", "id", "private-vpn")
            self.assertEqual([event["action"] for event in MODULE.connection_history()], ["disconnect", "open"])
            self.assertNotIn("private-vpn", (pathlib.Path(temporary) / "connection-history.jsonl").read_text())
            self.assertEqual((pathlib.Path(temporary) / "connection-history.jsonl").stat().st_mode & 0o777, 0o600)

    def test_guardian_backup_contains_only_desktop_configs(self):
        with tempfile.TemporaryDirectory() as temporary, mock.patch.object(MODULE, "STATE", pathlib.Path(temporary) / "state"), \
             mock.patch.dict(os.environ, {"XDG_CONFIG_HOME": str(pathlib.Path(temporary) / "config")}):
            config = pathlib.Path(temporary) / "config"
            (config / "hypr").mkdir(parents=True)
            (config / "hypr" / "hyprland.lua").write_text("return true")
            (config / "unrelated").mkdir()
            (config / "unrelated" / "secret").write_text("not in backup")
            output = io.StringIO()
            with redirect_stdout(output):
                MODULE.guardian_backup()
            path = pathlib.Path(json.loads(output.getvalue())["backup"])
            with tarfile.open(path) as archive:
                self.assertIn("hypr/hyprland.lua", archive.getnames())
                self.assertNotIn("unrelated/secret", archive.getnames())
            self.assertEqual(path.stat().st_mode & 0o777, 0o600)

    def test_guardian_restore_validates_archive_and_recovers_failed_replace(self):
        with tempfile.TemporaryDirectory() as temporary, mock.patch.object(MODULE, "STATE", pathlib.Path(temporary) / "state"), \
             mock.patch.dict(os.environ, {"XDG_CONFIG_HOME": str(pathlib.Path(temporary) / "config")}):
            config = pathlib.Path(temporary) / "config"
            (config / "hypr").mkdir(parents=True)
            setting = config / "hypr" / "hyprland.lua"
            setting.write_text("original")
            with redirect_stdout(io.StringIO()) as output:
                MODULE.guardian_backup()
            archive = pathlib.Path(json.loads(output.getvalue())["backup"])
            setting.write_text("changed")
            real_replace = os.replace
            def fail_stage(source, target):
                if pathlib.Path(source).parent.name == "stage":
                    raise OSError("injected restore failure")
                return real_replace(source, target)
            with mock.patch.object(MODULE.os, "replace", side_effect=fail_stage), self.assertRaises(OSError):
                MODULE.guardian_restore(archive.name)
            self.assertEqual(setting.read_text(), "changed")
            with redirect_stdout(io.StringIO()) as restored_output:
                MODULE.guardian_restore(archive.name)
            self.assertEqual(setting.read_text(), "original")
            before = json.loads(restored_output.getvalue())["before"]
            with tarfile.open(before) as saved_current:
                self.assertEqual(saved_current.extractfile("hypr/hyprland.lua").read(), b"changed")
            with self.assertRaises(ValueError):
                MODULE.guardian_restore("../../secret.tar.gz")
            malicious = archive.with_name("20261208T120000-deadbeef.tar.gz")
            with tarfile.open(malicious, "w:gz") as payload:
                info = tarfile.TarInfo("hypr/../../escape")
                data = b"unsafe"
                info.size = len(data)
                payload.addfile(info, io.BytesIO(data))
            with self.assertRaises(ValueError):
                MODULE.guardian_restore(malicious.name)


if __name__ == "__main__":
    unittest.main()
