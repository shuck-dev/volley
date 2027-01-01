"""Send one GraphQL request to Linear and return its data, raising RuntimeError on any failure.
No error it raises holds the API key, as a traceback reaches a public log."""

import http.client
import json
import urllib.error
import urllib.request

LINEAR_URL = "https://api.linear.app/graphql"
# A cut-off answer is no OSError, and an unusable header or undecodable body is a ValueError.
TRANSPORT_ERRORS = (OSError, http.client.HTTPException, ValueError)


def read_error_body(error):
    try:
        return error.read().decode()
    except TRANSPORT_ERRORS:
        return ""


def without_key(text, api_key):
    return text.replace(api_key, "[redacted]") if api_key else text


def describe_failure(error, api_key):
    """Return the error's type, with its message only
    when that cannot hold the key in escaped form."""

    name = type(error).__name__

    # Some classes are an OSError and one of these too, so these are ruled out first.
    if isinstance(error, (ValueError, http.client.HTTPException)):
        return name

    return f"{name} {without_key(str(error), api_key)}"


def post_graphql(api_key, query, variables):
    request = urllib.request.Request(
        LINEAR_URL,
        data=json.dumps({"query": query, "variables": variables}).encode(),
        headers={"Authorization": api_key, "Content-Type": "application/json"},
    )
    # No cause is chained and every echo is redacted, as a traceback reaches a public log.
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            body = response.read().decode()
    except urllib.error.HTTPError as error:
        answer = without_key(f"{error} {read_error_body(error)}", api_key)
        raise RuntimeError(f"Linear request failed: {answer}") from None
    except TRANSPORT_ERRORS as error:
        raise RuntimeError(f"Linear request failed: {describe_failure(error, api_key)}") from None

    body = without_key(body, api_key)

    try:
        payload = json.loads(body)
    except json.JSONDecodeError:
        raise RuntimeError(f"Linear returned unreadable JSON: {body!r}") from None

    if isinstance(payload, dict) and payload.get("errors"):
        raise RuntimeError(f"Linear returned errors: {body}")

    if not isinstance(payload, dict) or payload.get("data") is None:
        raise RuntimeError("Linear returned an unusable response")

    return payload["data"]
