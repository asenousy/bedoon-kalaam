"""Submit an existing store build. A blank confirmation only checks it."""
import base64
import json
import os
import re
import time

APPLE_APP = "6761558086"
PACKAGE = "com.asenousy.bedoonkalaam.game"


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def validate(store, version, build, confirmation, notes):
    require(store in ("ios", "android"), "Unknown store")
    require(re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version), "Invalid version")
    require(re.fullmatch(r"[1-9][0-9]{0,9}", build), "Invalid build")
    if not confirmation:
        return False
    require(confirmation == f"RELEASE {store} {version} {build}", "Confirmation mismatch")
    require(0 < len(notes.strip()) <= 500, "Supply release notes of 1–500 characters")
    return True


def client(store):
    import requests
    if store == "ios":
        import jwt
        for name in ("ASC_API_KEY_ID", "ASC_API_ISSUER_ID", "ASC_API_KEY_P8_BASE64"):
            require(os.environ.get(name), f"Missing {name} in app-store-production secrets")
        session = requests.Session()
        now = int(time.time())
        token = jwt.encode(
            dict(iss=os.environ["ASC_API_ISSUER_ID"], iat=now, exp=now + 900,
                 aud="appstoreconnect-v1"),
            base64.b64decode(os.environ["ASC_API_KEY_P8_BASE64"]),
            algorithm="ES256", headers={"kid": os.environ["ASC_API_KEY_ID"]})
        session.headers["Authorization"] = "Bearer " + token
        root = "https://api.appstoreconnect.apple.com/v1/"
    else:
        from google.auth.transport.requests import AuthorizedSession
        from google.oauth2.service_account import Credentials
        require(os.environ.get("PLAY_KEY"),
                "Missing GOOGLE_PLAY_SERVICE_ACCOUNT_JSON in play-production secrets")
        key = json.loads(os.environ["PLAY_KEY"])
        require(key["token_uri"] == "https://oauth2.googleapis.com/token", "Unexpected token endpoint")
        session = AuthorizedSession(Credentials.from_service_account_info(
            key, scopes=["https://www.googleapis.com/auth/androidpublisher"]))
        root = f"https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{PACKAGE}/"

    def call(method, path, **kwargs):
        response = session.request(method, root + path, timeout=60, **kwargs)
        if not response.ok:
            print(f"{method} {path}: HTTP {response.status_code}")
            try:
                body = response.json()
                for error in body.get("errors", [body.get("error", {})]):
                    print("Store response:", error.get("detail", error.get("message", ""))[:500])
            except ValueError:
                pass
            if response.status_code == 403:
                if store == "ios":
                    raise SystemExit(
                        "Apple denied the production request. The App Store Connect API key "
                        "needs App Manager (or Admin) access; a Developer upload key cannot submit."
                    )
                raise SystemExit(
                    "Google Play denied the production request. Grant the production service "
                    "account app-level Release to production permission for Bedoon Kalaam."
                )
            raise SystemExit("Store rejected request. Check permissions and store state before retrying.")
        return response.json() if response.content else {}
    return call


def play(api, version, build, notes, submit):
    edit = "edits/" + api("POST", "edits", json={})["id"]
    committed = False
    try:
        internal = api("GET", edit + "/tracks/internal")
        releases = [r for r in internal.get("releases", [])
                    if r["status"] == "completed" and r["versionCodes"] == [build]]
        require(len(releases) == 1, "Expected one completed internal release with only this code")
        track = edit + "/tracks/production"
        live = api("GET", track).get("releases", [])
        require(all(r["status"] == "completed" for r in live),
                "Production has a draft or staged rollout. Review it in Play Console.")
        require(all(int(code) < int(build) for r in live for code in r["versionCodes"]),
                "Production already contains this or a newer version code")
        print("Verified internal version code", build, "release name", releases[0].get("name"))
        if not submit:
            return
        language = api("GET", edit + "/details")["defaultLanguage"]
        release = dict(name=f"{version} ({build})", versionCodes=[build], status="completed",
                       releaseNotes=[dict(language=language, text=notes)])
        api("PUT", track, json=dict(track="production", releases=[release]))
        api("POST", edit + ":validate")
        api("POST", edit + ":commit")
        committed = True
    finally:
        if not committed:
            api("DELETE", edit)


def ref(kind, identifier):
    return {"data": {"type": kind, "id": identifier}}


def apple(api, version, build, notes, submit):
    app = ref("apps", APPLE_APP)
    result = api("GET", "builds", params={"filter[app]": APPLE_APP, "filter[version]": build,
                                         "include": "preReleaseVersion"})
    versions = {v["id"] for v in result.get("included", [])
                if v["type"] == "preReleaseVersions" and v["attributes"]["version"] == version
                and v["attributes"]["platform"] == "IOS"}
    builds = [b for b in result["data"] if b["attributes"]["processingState"] == "VALID"
              and b["attributes"]["version"] == build and not b["attributes"]["expired"]
              and b["relationships"]["preReleaseVersion"]["data"]["id"] in versions]
    require(len(builds) == 1, "No unique valid iOS build for that app version")
    target = ref("builds", builds[0]["id"])
    matches = api("GET", f"apps/{APPLE_APP}/appStoreVersions", params={
        "filter[platform]": "IOS", "filter[versionString]": version})["data"]
    require(len(matches) <= 1, "Multiple store versions")
    if matches:
        attrs = matches[0]["attributes"]
        require(attrs["appStoreState"] == "PREPARE_FOR_SUBMISSION", "Version is not editable")
        path = "appStoreVersions/" + matches[0]["id"]
        current = api("GET", path + "/relationships/build")["data"]
        require(not current or current["id"] == builds[0]["id"], "Another build is attached")
    print("Verified processed iOS build", version, build, "existing draft:", bool(matches))
    if not submit:
        return
    if not matches:
        data = dict(type="appStoreVersions", attributes=dict(
            platform="IOS", versionString=version, releaseType="AFTER_APPROVAL"),
            relationships=dict(app=app, build=target))
        draft = api("POST", "appStoreVersions", json=dict(data=data))["data"]
        path = "appStoreVersions/" + draft["id"]
    else:
        draft = matches[0]
        if not current:
            api("PATCH", path + "/relationships/build", json=target)
    locales = api("GET", path + "/appStoreVersionLocalizations", params={"limit": 50})
    require(locales["data"] and not locales.get("links", {}).get("next"), "Check localizations")
    for loc in locales["data"]:
        if not loc["attributes"].get("whatsNew"):
            data = dict(type=loc["type"], id=loc["id"], attributes=dict(whatsNew=notes))
            api("PATCH", loc["type"] + "/" + loc["id"], json=dict(data=data))
    data = dict(type="reviewSubmissions", attributes=dict(platform="IOS"), relationships=dict(app=app))
    review = api("POST", "reviewSubmissions", json=dict(data=data))["data"]
    links = dict(reviewSubmission=ref("reviewSubmissions", review["id"]),
                 appStoreVersion=ref("appStoreVersions", draft["id"]))
    api("POST", "reviewSubmissionItems", json=dict(data=dict(
        type="reviewSubmissionItems", relationships=links)))
    api("PATCH", "reviewSubmissions/" + review["id"], json=dict(data=dict(
        type="reviewSubmissions", id=review["id"], attributes=dict(submitted=True))))


if __name__ == "__main__":
    store, version, build, confirmation, notes = (
        os.environ[k] for k in ("STORE", "VERSION", "BUILD", "CONFIRMATION", "NOTES"))
    submit = validate(store, version, build, confirmation, notes)
    (apple if store == "ios" else play)(client(store), version, build, notes, submit)
    print("Production submission accepted" if submit else
          "Read-only checks passed. Production write permission was not verified; no release submitted.")
