from django.urls import path
from rest_framework.routers import DefaultRouter
from .api_views import FavoriteDeckViewSet, FavoriteCardViewSet,UserDeckProgressViewSet, UserCardProgressViewSet,LearningActivityViewSet, StudySessionViewSet,ProgressSummaryAPIView
app_name = 'activity_api'

router = DefaultRouter()

router.register(
    r'favorite-decks',
    FavoriteDeckViewSet,
    basename='favorite-deck'
)
router.register(
    r'favorite-cards',
    FavoriteCardViewSet,
    basename='favorite-card'
)

router.register(r'deck-progress', UserDeckProgressViewSet, basename='deck-progress')
router.register(r'card-progress', UserCardProgressViewSet, basename='card-progress')
router.register(r'learning-activities', LearningActivityViewSet, basename='learning-activity')
router.register(r'study-sessions', StudySessionViewSet, basename='study-session')
# APIView'lar için URL listesini router ile birleştiriyoruz
urlpatterns = [
    path('progress-summary/', ProgressSummaryAPIView.as_view(), name='progress-summary'),
] + router.urls