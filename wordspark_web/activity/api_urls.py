from rest_framework.routers import DefaultRouter
from .views import FavoriteDeckViewSet, FavoriteCardViewSet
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
urlpatterns = router.urls