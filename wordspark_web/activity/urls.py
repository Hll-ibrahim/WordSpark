from . import views
from django.urls import path
from .views import (
    activity_detail_view,
    favorites_view,
    progress_view,
    save_progress_view,
)
app_name='activity'

urlpatterns = [
    path('aktivite-detayi/<int:activity_id>/', activity_detail_view, name='activity_detail'),
    path('favorites/', favorites_view, name='favorites'),
    path('ilerleme/', progress_view, name='progress'),
    path('deck/card/<int:card_id>/progress/', save_progress_view, name='save_progress'),
]

