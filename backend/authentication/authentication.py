from rest_framework.exceptions import AuthenticationFailed
from rest_framework_simplejwt.authentication import JWTAuthentication


class ActiveUserJWTAuthentication(JWTAuthentication):
    """JWT auth that also rejects users suspended after their token was issued."""

    def get_user(self, validated_token):
        user = super().get_user(validated_token)
        profile = getattr(user, "profile", None)
        if profile is not None and profile.is_suspended:
            raise AuthenticationFailed(
                "This account has been suspended by an administrator.",
                code="account_suspended",
            )
        return user
