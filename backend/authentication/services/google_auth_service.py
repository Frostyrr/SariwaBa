import json
import logging
import os
import urllib.parse
import urllib.request

from google.auth.transport import requests
from google.oauth2 import id_token

logger = logging.getLogger(__name__)


def verify_google_token(token):
    google_client_id = os.getenv("GOOGLE_CLIENT_ID")
    if not google_client_id:
        logger.error("GOOGLE_CLIENT_ID is not configured in environment variables.")
        return None

    try:
        user_info = id_token.verify_oauth2_token(
            token,
            requests.Request(),
            google_client_id,
            clock_skew_in_seconds=300,
        )

        return {
            "google_id": user_info.get("sub"),
            "email": user_info.get("email"),
            "name": user_info.get("name"),
            "picture": user_info.get("picture"),
            "email_verified": user_info.get("email_verified"),
        }

    except Exception as error:
        logger.warning("Google ID token verification failed: %s", error)
        return None


def _allowed_client_ids():
    ids = {os.getenv("GOOGLE_CLIENT_ID", "").strip()}
    extra = os.getenv("GOOGLE_ALLOWED_CLIENT_IDS", "")
    ids.update(i.strip() for i in extra.split(","))
    return {i for i in ids if i}


def _access_token_audience_ok(access_token):
    """Reject access tokens issued to other OAuth clients (token substitution)."""
    allowed = _allowed_client_ids()
    if not allowed:
        logger.error("GOOGLE_CLIENT_ID is not configured in environment variables.")
        return False
    query = urllib.parse.urlencode({"access_token": access_token})
    with urllib.request.urlopen(
        f"https://oauth2.googleapis.com/tokeninfo?{query}", timeout=10
    ) as resp:
        info = json.loads(resp.read().decode("utf-8"))
    return info.get("aud") in allowed or info.get("azp") in allowed


def verify_google_access_token(access_token):
    try:
        if not access_token or not isinstance(access_token, str):
            return None
        if not _access_token_audience_ok(access_token):
            logger.warning("Google access token rejected: audience mismatch.")
            return None
        req = urllib.request.Request(
            "https://www.googleapis.com/oauth2/v3/userinfo",
            headers={"Authorization": f"Bearer {access_token}"},
        )
        with urllib.request.urlopen(req, timeout=10) as resp:
            user_info = json.loads(resp.read().decode("utf-8"))
        return {
            "google_id": user_info.get("sub"),
            "email": user_info.get("email"),
            "name": user_info.get("name"),
            "picture": user_info.get("picture"),
            "email_verified": user_info.get("email_verified"),
        }
    except Exception as error:
        logger.warning("Google access token verification failed: %s", error)
        return None