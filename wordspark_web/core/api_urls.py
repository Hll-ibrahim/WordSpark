from rest_framework.routers import DefaultRouter
from django.urls import path
from .views import (
    CategoryViewSet,
    DeckViewSet,
    CardViewSet,
    FavoriteDeckViewSet,
    QuizViewSet,
    DashboardView,
)

router = DefaultRouter()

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

router.register(
    r'favorite-decks',
    FavoriteDeckViewSet,
    basename='favorite-deck'
)
router.register(
    r'quizzes',
    QuizViewSet,
    basename='quiz'
)

urlpatterns = router.urls + [
    path(
        'dashboard/',
        DashboardView.as_view(),
        name='dashboard'
    ),
]