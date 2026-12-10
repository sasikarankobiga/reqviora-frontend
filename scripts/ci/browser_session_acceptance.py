"""Exercise real cookies, simultaneous reloads and restart on isolated Chrome."""

import json
import os
import re
import ssl
from functools import partial
from http.server import ThreadingHTTPServer
from pathlib import Path
from tempfile import TemporaryDirectory
from threading import Thread
from time import sleep
from urllib.parse import parse_qs, urlparse
from urllib.request import urlopen

from playwright.sync_api import sync_playwright
from release_browser_smoke import ReleaseHandler


ORIGIN = "https://127.0.0.1:3011"
API = "https://127.0.0.1:5266"
MAILPIT = "http://127.0.0.1:8025/api/v1"
ADDRESS = "browser-session@example.test"
PASSWORD = "IsolatedBrowserSession123!"
PROJECT_NAME = "Isolated session project"
CHANNEL = "reqviora-browser-session-v1"
ACCOUNT_ROUTES = ("/projects", "/projects/new", "/account", "/settings", "/privacy",
                  "/security/mfa", "/ai-jobs", "/project-invitations/respond")
ADMIN_ROUTES = ("/admin", "/admin/mcp-grants", "/admin/export-diagnostics",
                "/administration", "/administration/validation-health",
                "/administration/ai-queue", "/administration/settings-incidents",
                "/administration/profile-sessions", "/administration/billing",
                "/administration/privacy", "/administration/ai-usage",
                "/administration/reconciliation", "/administration/storage-review")
PROJECT_ROUTES = ("overview", "studio/input", "studio/settings", "billing",
                  "ai-usage", "sources", "review-input", "preview",
                  *(f"{route}/{step}" for route in ("studio", "builder") for step in range(1, 9)))
FRAME_HOOK = """window.addEventListener('flutter-first-frame',
    () => { window.reqvioraPainted = true; }, {once: true});"""


class SessionHandler(ReleaseHandler):
    def do_GET(self):
        path = urlparse(self.path).path
        project_path = re.fullmatch(r"/projects/[0-9a-f-]{36}/(.+)", path)
        if (path in ACCOUNT_ROUTES or path in ADMIN_ROUTES or
                (project_path and project_path[1] in PROJECT_ROUTES)):
            self.path = "/index.html"
        super().do_GET()


def mailbox(subject, address, previous_message=None):
    for _ in range(45):
        with urlopen(f"{MAILPIT}/messages", timeout=5) as response:
            messages = json.load(response)["messages"]
        for message in messages:
            if message["Subject"] != subject or not any(
                recipient["Address"] == address for recipient in message["To"]
            ):
                continue
            message_id = message["ID"]
            if message_id == previous_message:
                continue
            if not re.fullmatch(r"[A-Za-z0-9_-]+", message_id):
                raise RuntimeError("Invalid fixture message identifier")
            with urlopen(f"{MAILPIT}/message/{message_id}", timeout=5) as response:
                return message_id, json.load(response)["Text"].strip()
        sleep(1)
    raise RuntimeError("Fixture email was not delivered")


def request(page, path, expected, data=None, bearer=None, csrf=None):
    result = page.evaluate(
        """async ({origin, path, expected, data, bearer, csrf}) => {
          const headers = {Accept: 'application/json'};
          if (data !== null) headers['Content-Type'] = 'application/json';
          if (bearer) headers.Authorization = 'Bearer ' + bearer;
          if (csrf) headers['X-CSRF-Token'] = csrf;
          const response = await fetch(origin + path, {
            credentials: 'include',
            method: data === null ? 'GET' : 'POST',
            body: data === null ? null : JSON.stringify(data),
            headers
          });
          if (!expected.includes(response.status)) {
            throw Error(path + ' returned HTTP ' + response.status);
          }
          return response.ok && response.status !== 204 ? response.json() : null;
        }""",
        dict(origin=API, path=path, expected=expected, data=data, bearer=bearer, csrf=csrf),
    )
    return result


def signal(page, value):
    page.evaluate(
        """([name, value]) => {
          const channel = new BroadcastChannel(name);
          channel.postMessage(value);
          channel.close();
        }""",
        [CHANNEL, value],
    )


def logout(page):
    # A page restoring a shared session can rotate the CSRF cookie between
    # requests. Use the same lock as the Flutter application's logout.
    page.evaluate(
        """([name, origin]) => navigator.locks.request(name, async () => {
          const auth = origin + '/api/auth/browser/';
          const challenge = await fetch(auth + 'csrf', {credentials: 'include'});
          if (challenge.status !== 200) throw Error('Browser CSRF returned HTTP ' + challenge.status);
          const {csrfToken} = await challenge.json();
          const result = await fetch(auth + 'logout', {
            method: 'POST',
            credentials: 'include',
            headers: {'X-CSRF-Token': csrfToken},
          });
          if (result.status !== 204) throw Error('Browser logout returned HTTP ' + result.status);
          const channel = new BroadcastChannel(name);
          channel.postMessage('logout');
          channel.close();
        })""",
        [CHANNEL, API],
    )


def wait_route(page, path):
    page.wait_for_url(lambda url: urlparse(url).path == path, timeout=45000)
    page.wait_for_function("window.reqvioraPainted === true", timeout=45000)


def open_page(context, path):
    page = context.new_page()
    page.add_init_script(FRAME_HOOK)
    page.goto(ORIGIN + path, wait_until="domcontentloaded")
    return page


def authenticate(page, address):
    login = dict(email=address, password=PASSWORD)
    registration = request(page, "/api/auth/register", [201, 200],
                           dict(login, displayName="Isolated browser session"))
    if not registration["verificationEmailSent"]:
        raise RuntimeError("Fixture registration email was not accepted")
    _, link = mailbox("Verify your REQVIORA email", address)
    token = parse_qs(urlparse(link).query)["token"][0]
    request(page, "/api/account-security/email-verification/confirm", [204], {"token": token})
    return sign_in(page, login)


def sign_in(page, login, previous_message=None):
    challenge = request(page, "/api/auth/login/challenge", [200, 202], login)
    message_id, otp = mailbox("REQVIORA login verification", login["email"], previous_message)
    session = request(page, "/api/auth/browser/login/challenge/verify", [200],
                      dict(login, challengeId=challenge["challengeId"], otpCode=otp))
    return session, message_id


def create_project(page, session):
    project = request(page, "/api/projects", [200, 201],
                      {"name": PROJECT_NAME, "description": "Session fixture"},
                      bearer=session["accessToken"])
    return project["id"]


def check_authenticated_reloads(page, project):
    routes = (*ACCOUNT_ROUTES, *(f"/projects/{project}/{route}" for route in PROJECT_ROUTES),
              *ADMIN_ROUTES)
    # Each cold start makes two authenticated-cookie endpoint requests. Keep
    # the real limit and let its window renew between batches.
    for index, route in enumerate(routes):
        if index % 4 == 0:
            sleep(61)
        page.evaluate("path => history.replaceState(null, '', path)", route)
        with page.expect_response(
            lambda response: urlparse(response.url).path == "/api/auth/browser/refresh",
            timeout=45000,
        ) as refresh:
            page.reload(wait_until="domcontentloaded")
        if refresh.value.status != 200:
            raise RuntimeError(f"Browser refresh at {route} returned HTTP {refresh.value.status}")
        wait_route(page, route)
    print(f"{len(routes)} physical route reloads preserved an ordinary-user session", flush=True)


def check_cookie_security(page):
    cookies = {cookie["name"]: cookie for cookie in page.context.cookies(API)}
    for name in ("__Host-reqviora.refresh", "__Host-reqviora.csrf"):
        cookie = cookies.get(name)
        if not cookie or not cookie["secure"] or not cookie["httpOnly"] or cookie["sameSite"] != "Lax":
            raise RuntimeError("The HTTPS browser session cookie has incorrect security attributes")
    request(page, "/api/auth/browser/refresh", [401], {})
    print("Chrome accepted the trusted HTTPS origin and protected cookies; refresh without CSRF was denied",
          flush=True)


def check_project_isolation(page, project, owner_id):
    session, _ = authenticate(page, "browser-session-second@example.test")
    if session["userId"] == owner_id:
        raise RuntimeError("Project isolation requires two distinct accounts")
    path = f"/api/projects/{project}"
    overview = f"/projects/{project}/overview"
    with page.expect_response(
        lambda response: urlparse(response.url).path == path and response.request.method == "GET",
        timeout=45000,
    ) as project_read:
        page.goto(ORIGIN + overview, wait_until="domcontentloaded")
    denied = project_read.value
    if denied.status != 404 or PROJECT_NAME in denied.text():
        raise RuntimeError(f"Second account did not receive a private project denial (HTTP {denied.status})")
    wait_route(page, overview)
    print("U06 PASS: second verified account opened the first account's project; HTTP 404 with no project name",
          flush=True)


def exercise(playwright, profile):
    def launch():
        return playwright.chromium.launch_persistent_context(
            profile, channel="chrome", locale="en-US", service_workers="block",
            args=["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"],
        )

    with launch() as context:
        first = open_page(context, "/login")
        second = open_page(context, "/login")
        wait_route(first, "/login")
        wait_route(second, "/login")
        owner, first_message = authenticate(first, ADDRESS)
        project = create_project(first, owner)
        check_cookie_security(first)
        # Start the second tab's restore in its own unchanged auth budget.
        sleep(61)
        auth_outcomes = []

        def record_restore(response):
            path = urlparse(response.url).path
            if path in ("/api/auth/browser/csrf", "/api/auth/browser/refresh"):
                auth_outcomes.append(f"{response.request.method} {path} HTTP {response.status}")

        second.on("response", record_restore)
        try:
            signal(first, "login")
            wait_route(second, "/projects")
        finally:
            second.remove_listener("response", record_restore)
            print(f"Peer browser restore outcomes: {', '.join(auth_outcomes) or 'no auth response'}", flush=True)
        sleep(61)
        review = f"/projects/{project}/studio/8"
        builder = f"/projects/{project}/studio/2"
        first.goto(ORIGIN + review)
        wait_route(first, review)
        second.goto(ORIGIN + builder)
        wait_route(second, builder)
        print("Shared HttpOnly cookies restored the project routes after login", flush=True)

        # Leave the unchanged authentication rate-limit window before exercising
        # simultaneous renewal and the persistent browser profile.
        for page in (first, second):
            page.evaluate("window.reqvioraPainted = false; setTimeout(() => location.reload(), 150)")
        wait_route(first, review)
        wait_route(second, builder)
        print("Two physical reloads preserved separate Builder steps", flush=True)
        sleep(61)

    with launch() as context:
        reopened = context.new_page()
        reopened.add_init_script(FRAME_HOOK)
        with reopened.expect_response(
            lambda response: urlparse(response.url).path == f"/api/projects/{project}"
            and response.request.method == "GET",
            timeout=45000,
        ) as project_response:
            reopened.goto(ORIGIN + review, wait_until="domcontentloaded")
        saved_project = project_response.value
        if saved_project.status != 200 or saved_project.json().get("name") != PROJECT_NAME:
            raise RuntimeError("Browser restart did not retrieve the saved project")
        wait_route(reopened, review)
        peer = open_page(context, builder)
        wait_route(peer, builder)
        check_authenticated_reloads(reopened, project)
        # Preserve the current cookie budget for the real logout.
        sleep(61)
        logout(reopened)
        wait_route(peer, "/login")
        peer.goto(ORIGIN + builder)
        wait_route(peer, "/login")
        if parse_qs(urlparse(peer.url).query).get("from") != [builder]:
            raise RuntimeError("Logout did not preserve the protected destination")
        print("Browser restart restored the project, and logout invalidated the other tab", flush=True)
        sleep(61)
        signed_back_in, _ = sign_in(peer, dict(email=ADDRESS, password=PASSWORD), first_message)
        if signed_back_in["userId"] != owner["userId"]:
            raise RuntimeError("Signing in again did not restore the original user")
        result = request(peer, f"/api/projects/{project}", [200], bearer=signed_back_in["accessToken"])
        if result["name"] != PROJECT_NAME:
            raise RuntimeError("Signing in again did not restore access to the saved project")
        logout(peer)
        print("Same-account re-login required a fresh emailed OTP and restored the saved project", flush=True)
        sleep(61)
        check_project_isolation(peer, project, owner["userId"])


if __name__ == "__main__":
    tls_directory = Path(os.environ["REQVIORA_BROWSER_TLS_DIR"])
    tls = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    tls.minimum_version = ssl.TLSVersion.TLSv1_2
    tls.load_cert_chain(tls_directory / "server.crt", tls_directory / "server.key")
    with ThreadingHTTPServer(
        ("127.0.0.1", 3011), partial(SessionHandler, directory=Path("build/browser-session"))
    ) as server, TemporaryDirectory(prefix="reqviora-browser-session-") as profile:
        server.socket = tls.wrap_socket(server.socket, server_side=True)
        server_thread = Thread(target=server.serve_forever)
        server_thread.start()
        try:
            with sync_playwright() as playwright:
                exercise(playwright, profile)
        finally:
            server.shutdown()
            server_thread.join()
