"""Offline smoke test for the Table 1 page. Pass a local Chromium executable."""

import json
import subprocess
import sys
from pathlib import Path
from tempfile import TemporaryDirectory

from playwright.sync_api import sync_playwright
from verify import HERE, check


def exercise(page, tmp):
    errors = []
    page.on("pageerror", lambda e: errors.append(str(e)))
    page.goto((HERE / "replay.html").as_uri())
    page.set_default_timeout(10000)
    check("0.391118" in page.inner_text("#proof"), "Missing certificate")
    files = [
        dict(name="final_info.json", mimeType="application/json", buffer=b.encode())
        for b in reversed(page.evaluate("embedded"))
    ]
    changed = {**files[0], "buffer": files[0]["buffer"] + b" "}
    for batch, message in [
        (files[:-1], "Select exactly"),
        (files[:-1] + files[:1], "An input"),
        ([changed, *files[1:]], "An input"),
        (files, "Verified"),
    ]:
        page.set_input_files("#files", batch)
        page.wait_for_function(
            '!document.querySelector("#notice").textContent.startsWith("Checking")'
        )
        check(page.inner_text("#notice").startswith(message), "Wrong file validation outcome")
    report = tmp / "record.json"
    command = [sys.executable, str(HERE / "verify.py"), "--report", str(report)]
    for k in range(1, 7):
        page.select_option("#run", str(k))
        page.click("#best")
        check(
            page.inner_text("#verdict").startswith("Baseline fits."),
            "Optimizer missed the baseline",
        )
        with page.expect_download() as download:
            page.click("#save")
        download.value.save_as(report)
        subprocess.run(command, check=True, stdout=subprocess.DEVNULL)
    obj = json.loads(report.read_bytes())
    for key, value in [
        ("revision", "other"),
        ("selection", 4),
        ("proof", {}),
        ("normalizedWeights", [0] * 4),
        ("weightedKL", [0, 0]),
        ("conditionalRange", [0, 0]),
    ]:
        report.write_text(json.dumps({**obj, key: value}), encoding="utf-8")
        check(
            subprocess.run(command, capture_output=True).returncode == 2, f"Accepted altered {key}"
        )
    page.click("#restore")
    for i in range(4):
        page.locator(f"#w{i}").press("Home")
    check("NaN" not in page.inner_text("body"), "Undefined weights")
    for width in [320, 375, 768, 1280]:
        page.set_viewport_size(dict(width=width, height=820))
        check(page.evaluate("document.documentElement.scrollWidth") <= width, "Layout overflow")
    check(not errors, str(errors))


if __name__ == "__main__":
    with sync_playwright() as playwright, TemporaryDirectory() as work:
        browser = playwright.chromium.launch(executable_path=sys.argv[1])
        try:
            page = browser.new_page()
            page.context.set_offline(True)
            exercise(page, Path(work))
        finally:
            browser.close()
    print("Offline browser checks passed")
