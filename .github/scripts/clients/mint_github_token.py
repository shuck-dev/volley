"""Mint a GitHub App installation token from the App's id and private key.
Tokens are masked in the run's log with mask_in_log."""

import base64
import json
import os
import subprocess
import tempfile
import time

from call_github import github_api


def base64url(raw: bytes) -> str:
    return base64.urlsafe_b64encode(raw).decode().rstrip("=")


def jwt_signing_input(app_id: str) -> str:
    now = int(time.time())
    header = base64url(json.dumps({"alg": "RS256", "typ": "JWT"}).encode())
    claims = {"iat": now - 10, "exp": now + 300, "iss": app_id}

    return f"{header}.{base64url(json.dumps(claims).encode())}"


def write_private_key(private_key: str) -> str:
    # mkstemp creates the file private to us.
    key_descriptor, key_path = tempfile.mkstemp()

    with os.fdopen(key_descriptor, "w") as key_file:
        key_file.write(private_key)

    return key_path


def sign_with_openssl(signing_input: str, private_key: str) -> bytes:
    # The standard library has no RSA, so openssl does the signing.
    key_path = write_private_key(private_key)

    try:
        return subprocess.run(
            ["openssl", "dgst", "-sha256", "-sign", key_path, "-binary"],
            input=signing_input.encode(),
            capture_output=True,
            check=True,
        ).stdout
    finally:
        os.remove(key_path)


def sign_app_jwt(app_id: str, private_key: str) -> str:
    signing_input = jwt_signing_input(app_id)
    signature = sign_with_openssl(signing_input, private_key)

    return f"{signing_input}.{base64url(signature)}"


def mask_in_log(secret: str) -> None:
    print(f"::add-mask::{secret}", flush=True)


def find_installation_id(app_jwt: str, repo: str) -> int:
    installation = github_api(app_jwt, f"repos/{repo}/installation", bearer=True)

    return installation["id"]


def create_installation_token(app_jwt: str, installation_id: int) -> str:
    minted = github_api(
        app_jwt,
        "--method",
        "POST",
        f"app/installations/{installation_id}/access_tokens",
        bearer=True,
    )

    return minted["token"]


def mint_installation_token(app_id: str, private_key: str, repo: str) -> str:
    app_jwt = sign_app_jwt(app_id, private_key)
    # Masked before the first gh call, so a failure cannot leak it.
    mask_in_log(app_jwt)

    installation_id = find_installation_id(app_jwt, repo)

    return create_installation_token(app_jwt, installation_id)
