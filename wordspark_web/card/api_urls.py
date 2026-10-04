from rest_framework.routers import DefaultRouter
from django.urls import path
from .api_views import QuizViewSet, CategoryViewSet, DeckViewSet, CardViewSet, DashboardAPIView, UserProfileAPIView

app_name = 'card_api'

router = DefaultRouter()

router.register(
    r'quizzes',
    QuizViewSet,
    basename='quiz'
)
router.register(
    r'categories',
    CategoryViewSet,
    basename='category'
)

router.register(
    r'decks',
    DeckViewSet,
    basename='deck'
)

router.register(
    r'cards',
    CardViewSet,
    basename='card'
)

urlpatterns = [
    path('dashboard/', DashboardAPIView.as_view(), name='api-dashboard'),
    path('profile/me/', UserProfileAPIView.as_view(), name='api-profile-me'),
] + router.urls