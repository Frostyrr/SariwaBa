from rest_framework.throttling import SimpleRateThrottle


class _IdentScopedThrottle(SimpleRateThrottle):
    """Per-user (or per-IP for guests) throttle with a fixed scope."""

    def get_cache_key(self, request, view):
        if request.user and request.user.is_authenticated:
            ident = f"user-{request.user.pk}"
        else:
            ident = self.get_ident(request)
        return self.cache_format % {"scope": self.scope, "ident": ident}


class AuthRateThrottle(_IdentScopedThrottle):
    scope = "auth"


class ClassifyRateThrottle(_IdentScopedThrottle):
    scope = "classify"


class LiveFrameRateThrottle(_IdentScopedThrottle):
    scope = "live_frame"
