from rest_framework.routers import DefaultRouter
from .views import (
    CategoryViewSet,
    DeckViewSet,
    CardViewSet,
    FavoriteDeckViewSet,
    QuizViewSet,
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

urlpatterns = router.urls 
