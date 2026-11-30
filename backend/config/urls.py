"""
URL configuration for SariwaBa project.

The `urlpatterns` list routes URLs to views. For more information please see:
    https://docs.djangoproject.com/en/6.1/topics/http/urls/
Examples:
Function views
    1. Add an import:  from my_app import views
    2. Add a URL to urlpatterns:  path('', views.home, name='home')
Class-based views
    1. Add an import:  from other_app.views import Home
    2. Add a URL to urlpatterns:  path('', Home.as_view(), name='home')
Including another URLconf
    1. Import the include() function: from django.urls import include, path
    2. Add a URL to urlpatterns:  path('blog/', include('blog.urls'))
"""


import json
from pathlib import Path

from django.conf import settings
from django.conf.urls.static import static
from django.contrib import admin
from django.urls import path, include
from django.http import JsonResponse

from drf_spectacular.views import (SpectacularAPIView, SpectacularSwaggerView,)

from authentication.views import profile

from classification.views import list_history, history_detail, bulk_delete_history, clear_all_history

def health_check(request):
    return JsonResponse({
        "status": "ok"
    })


def latest_android_release(request):
    """Serve metadata for the latest self-hosted Android APK in media/apk/."""
    apk_dir = Path(settings.MEDIA_ROOT) / "apk"
    apk_file = apk_dir / "app-release.apk"
    version_file = apk_dir / "version.json"

    if not apk_file.is_file() or not version_file.is_file():
        return JsonResponse({"available": False})

    try:
        meta = json.loads(version_file.read_text(encoding="utf-8"))
        version_code = int(meta.get("version_code", 0))
        version_name = str(meta.get("version_name", "1.0.0"))
        notes = str(meta.get("notes", ""))
    except Exception:
        return JsonResponse({"available": False})

    if version_code <= 0:
        return JsonResponse({"available": False})

    return JsonResponse({
        "available": True,
        "version_code": version_code,
        "version_name": version_name,
        "notes": notes,
        "apk_url": f"{settings.MEDIA_URL}apk/app-release.apk",
    })

urlpatterns = [
    path('admin/', admin.site.urls),

    # Health Check
    path('health/', health_check, name='health-check'),
    path('api/v1/app/latest/', latest_android_release, name='app-latest-release'),



    # Authentication & User Profile routes (/api/v1/auth/...)
    path('api/v1/auth/', include('authentication.urls')),
    path('api/v1/admin/', include('authentication.admin_urls')),
    path('api/v1/profile/', profile, name='profile'),

    # Fish Classification routes (/api/v1/classify/...)
    path('api/v1/classify/', include('classification.urls')),

    # Direct History routes (/api/v1/history/...)
    path('api/v1/history/', list_history, name='history-list-root'),
    path('api/v1/history/bulk/', bulk_delete_history, name='history-bulk-delete-root'),
    path('api/v1/history/clear/', clear_all_history, name='history-clear-root'),
    path('api/v1/history/<int:scan_id>/', history_detail, name='history-detail-root'),
]



if settings.DEBUG:
    # API docs are only exposed in local development.
    urlpatterns += [
        path('api/schema/', SpectacularAPIView.as_view(), name='schema',),
        path('docs/', SpectacularSwaggerView.as_view(url_name='schema'), name='swagger-ui'),
    ]
    urlpatterns += static(
        settings.MEDIA_URL,
        document_root=settings.MEDIA_ROOT
    )

