import unittest
from unittest.mock import Mock
from production import apple, play, validate


class ReleaseTest(unittest.TestCase):
    def test_confirmation(self):
        for store in ("ios", "android"):
            args = store, "1.0.7", "23"
            self.assertFalse(validate(*args, "", ""))
            self.assertTrue(validate(*args, f"RELEASE {store} 1.0.7 23", "Updated"))
            with self.assertRaises(SystemExit):
                validate(*args, f"RELEASE {store} 1.0.7 22", "Updated")

    def android(self, submit=False, code="23", live=None):
        self.api = Mock(side_effect=[{"id": "edit"}, {"releases": [
            dict(status="completed", versionCodes=[code])]}, {"releases": live or []},
            {"defaultLanguage": "ar"}, {}, {}, {}])
        play(self.api, "1.0.7", "23", "Updated", submit)

    def test_play_check(self):
        self.android()
        self.api.assert_called_with("DELETE", "edits/edit")

    def test_play_reject(self):
        for args in (dict(code="22"), dict(live=[dict(status="inProgress")]),
                     dict(live=[dict(status="completed", versionCodes=["24"])])):
            with self.assertRaises(SystemExit):
                self.android(True, **args)
            self.api.assert_called_with("DELETE", "edits/edit")

    def test_play_commit(self):
        self.android(True)
        release = self.api.call_args_list[4].kwargs["json"]["releases"][0]
        self.assertEqual(release["versionCodes"], ["23"])
        self.api.assert_called_with("POST", "edits/edit:commit")

    def ios(self, submit=False, attached=None, new=False):
        build = dict(id="b", attributes=dict(version="23", processingState="VALID", expired=False),
                     relationships=dict(preReleaseVersion=dict(data=dict(id="v"))))
        version = dict(type="preReleaseVersions", id="v", attributes=dict(version="1.0.7", platform="IOS"))
        draft = dict(id="d", attributes=dict(appStoreState="PREPARE_FOR_SUBMISSION"))
        self.api = Mock(side_effect=[dict(data=[build], included=[version]),
            dict(data=[] if new else [draft]), dict(data=draft if new else attached),
            dict(data=[dict(type="appStoreVersionLocalizations", id="l", attributes={})]),
            {}, dict(data=dict(id="review")), {}, {}])
        apple(self.api, "1.0.7", "23", "Updated", submit)

    def test_apple_check(self):
        self.ios()
        self.assertTrue(all(c.args[0] == "GET" for c in self.api.call_args_list))

    def test_conflict(self):
        with self.assertRaises(SystemExit):
            self.ios(True, dict(id="other"))
        self.assertTrue(all(c.args[0] == "GET" for c in self.api.call_args_list))

    def test_new_version(self):
        self.ios(True, new=True)
        self.assertEqual(self.api.call_args.args, ("PATCH", "reviewSubmissions/review"))
        self.assertTrue(self.api.call_args.kwargs["json"]["data"]["attributes"]["submitted"])
