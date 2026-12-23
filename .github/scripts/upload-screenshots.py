#!/usr/bin/env python3
"""Put the App Store screenshots on the version being prepared in App Store Connect.

Replaces the pictures of every localization of that version (Japanese pictures for ja, English ones for
the others). Each picture goes into the app's asset library once and is then placed on every localization that
shows it. The pictures shown before stay in the library. It never submits anything, and fails if there is no version that can still be edited.

Usage: upload-screenshots.py <bundle ID> <directory with screenshots-<display>-<language>/*.png>
Environment: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8 (contents of the .p8 file)
Needs only Python's standard library and the openssl command.
"""

import base64
import json
import os
import pathlib
import struct
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.request

API = "https://api.appstoreconnect.apple.com"
DISPLAYS = ("medium", "large")
PLACEMENT_TYPE = "APP_SCREENSHOT"
EDITABLE = {"PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY"}


def b64url(data):
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()


def raw_signature(der):
    """openssl writes the ES256 signature as DER; a JWT needs r and s, 32 bytes each."""
    numbers, at = [], 2
    for _ in range(2):
        length = der[at + 1]
        numbers.append(int.from_bytes(der[at + 2 : at + 2 + length], "big").to_bytes(32, "big"))
        at += 2 + length
    return b"".join(numbers)


def make_token():
    now = int(time.time())
    header = {"alg": "ES256", "kid": os.environ["ASC_KEY_ID"], "typ": "JWT"}
    claims = {"iss": os.environ["ASC_ISSUER_ID"], "iat": now, "exp": now + 19 * 60, "aud": "appstoreconnect-v1"}
    signed = ".".join(b64url(json.dumps(part).encode()) for part in (header, claims))
    with tempfile.NamedTemporaryFile("w", suffix=".p8") as key:  # Created readable by this user only
        key.write(os.environ["ASC_KEY_P8"].strip() + "\n")
        key.flush()
        der = subprocess.run(
            ["openssl", "dgst", "-sha256", "-sign", key.name], input=signed.encode(), stdout=subprocess.PIPE, check=True
        ).stdout
    return signed + "." + b64url(raw_signature(der))


def call(method, path, body=None):
    request = urllib.request.Request(
        API + path,
        method=method,
        data=None if body is None else json.dumps(body).encode(),
        headers={"Authorization": "Bearer " + TOKEN, "Content-Type": "application/json"},
    )
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            text = response.read()
    except urllib.error.HTTPError as error:
        sys.exit(f"::error::{method} {path}: {error.code} {error.read().decode(errors='replace')[:1000]}")
    return json.loads(text) if text else {}


def relation(name, kind, identifier):
    return {name: {"data": {"type": kind, "id": identifier}}}


def size_of(picture):
    """Width and height from the PNG header."""
    header = picture.read_bytes()[:24]
    if header[:8] != b"\x89PNG\r\n\x1a\n":
        sys.exit(f"::error::{picture} is not a PNG file")
    return struct.unpack(">II", header[16:24])


def placement_groups():
    """The placement group ("iPhone with Dynamic Island, large" and so on) for each size of screenshot."""
    catalog = call("GET", "/v1/appAssetLibraryRefData")["data"][0]["attributes"]
    sizes = {
        spec["specId"]: (spec["dimensions"]["minWidth"], spec["dimensions"]["minHeight"])
        for spec in catalog["imageSpecs"]
    }
    kind = next(t for t in catalog["placementTypes"] if t["placementTypeId"] == PLACEMENT_TYPE)
    return {
        sizes[spec]: mapping["placementGroupId"]
        for mapping in kind["specMappings"]
        if mapping["placementGroupId"].startswith("IPHONE_")
        for spec in mapping["specs"]
        if spec in sizes
    }


def upload(library_id, picture, name):
    data = picture.read_bytes()
    image = call("POST", "/v1/appAssetLibraryImages", {"data": {
        "type": "appAssetLibraryImages",
        "attributes": {
            "fileName": name + ".png",
            "fileSize": len(data),
            "category": "APP_SCREENSHOTS_AND_PREVIEWS",
            "referenceName": name,
        },
        "relationships": relation("assetLibrary", "appAssetLibraries", library_id),
    }})["data"]
    for part in image["attributes"]["uploadOperations"]:
        request = urllib.request.Request(
            part["url"],
            method=part["method"],
            data=data[part["offset"] : part["offset"] + part["length"]],
            headers={header["name"]: header["value"] for header in part["requestHeaders"]},
        )
        urllib.request.urlopen(request, timeout=120).close()
    call("PATCH", f"/v1/appAssetLibraryImages/{image['id']}", {"data": {
        "type": "appAssetLibraryImages",
        "id": image["id"],
        "attributes": {"uploaded": True},
    }})
    return image["id"]


def wait_until_processed(identifiers):
    waiting = list(identifiers)
    for _ in range(60):
        still = []
        for identifier in waiting:
            attributes = call("GET", f"/v1/appAssetLibraryImages/{identifier}")["data"]["attributes"]
            if attributes["state"] == "FAILED":
                sys.exit(f"::error::App Store Connect rejected {attributes['fileName']}: {attributes['stateDetails']}")
            if attributes["state"] in ("AWAITING_UPLOAD", "UPLOAD_COMPLETE"):
                still.append(identifier)
        waiting = still
        if not waiting:
            return
        time.sleep(5)
    sys.exit(f"::error::{len(waiting)} screenshots are still being processed")


def place(localization_id, group, images):
    """Show these images, in this order, in place of the ones shown so far."""
    on_page = relation("appStoreVersionLocalization", "appStoreVersionLocalizations", localization_id)
    shown = f"/v1/appStoreVersionLocalizations/{localization_id}/placements" \
        f"?filter[placementType]={PLACEMENT_TYPE}&filter[placementGroup]={group}&sort=placementGroupPosition"
    for old in call("GET", shown)["data"]:
        call("DELETE", f"/v1/appAssetLibraryPlacements/{old['id']}")
    placements = [
        call("POST", "/v1/appAssetLibraryPlacements", {"data": {
            "type": "appAssetLibraryPlacements",
            "attributes": {"placementType": PLACEMENT_TYPE, "placementGroup": group},
            "relationships": relation("image", "appAssetLibraryImages", image) | on_page,
        }})["data"]["id"]
        for image in images
    ]
    call("POST", "/v1/appAssetLibraryPlacementOrderingRequests", {"data": {
        "type": "appAssetLibraryPlacementOrderingRequests",
        "attributes": {"placementGroup": group},
        "relationships": {
            "orderedPlacements": {"data": [{"type": "appAssetLibraryPlacements", "id": i} for i in placements]}
        } | on_page,
    }})
    if [placement["id"] for placement in call("GET", shown)["data"]] != placements:
        sys.exit(f"::error::{group} does not show the new screenshots in order")


def main(bundle_id, directory):
    # Look at all files first, so that nothing is replaced when some are missing
    pictures = {}
    for display in DISPLAYS:
        for language in ("ja", "en"):
            found = sorted(directory.glob(f"screenshots-{display}-{language}/0*.png"))
            if not found:
                sys.exit(f"::error::No pictures for {display}, {language}")
            pictures[display, language] = found

    apps = call("GET", f"/v1/apps?filter[bundleId]={bundle_id}")["data"]
    app = next((a for a in apps if a["attributes"]["bundleId"] == bundle_id), None)
    if app is None:
        sys.exit(f"::error::No app with the bundle ID {bundle_id}")
    versions = call("GET", f"/v1/apps/{app['id']}/appStoreVersions?filter[platform]=IOS&limit=10")["data"]
    version = next((v for v in versions if v["attributes"]["appVersionState"] in EDITABLE), None)
    if version is None:
        sys.exit("::error::No version that can be edited")
    number = version["attributes"]["versionString"]
    print("Version", number)

    groups = placement_groups()
    library = call("GET", f"/v1/apps/{app['id']}/assetLibrary")["data"]["id"]
    images = {}
    for (display, language), files in pictures.items():
        for picture in files:
            group = groups.get(size_of(picture))
            if group is None:
                sys.exit(f"::error::{picture} has no size that the App Store takes for an iPhone")
            name = f"{number} {display} {language} {picture.stem}"
            images.setdefault((language, group), []).append(upload(library, picture, name))
    wait_until_processed(i for group in images.values() for i in group)
    print(sum(map(len, images.values())), "images processed")

    for localization in call("GET", f"/v1/appStoreVersions/{version['id']}/appStoreVersionLocalizations")["data"]:
        locale = localization["attributes"]["locale"]
        for (language, group), identifiers in images.items():
            if (language == "ja") == (locale == "ja"):
                place(localization["id"], group, identifiers)
                print(f"{locale}: {len(identifiers)} in {group}")


if __name__ == "__main__":
    TOKEN = make_token()
    main(sys.argv[1], pathlib.Path(sys.argv[2]))
